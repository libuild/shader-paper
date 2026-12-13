"""Rebuild Vercel X lighting data with NumPy and Pillow (offline build is independent).

Usage: bake_vercel_x.py STUDIO.webp GEIST.woff2 /path/to/chrome-headless-shell
For the original rasterization use Chromium headless shell r1255 on macOS.
https://vercel.com/vc-ap-vercel-marketing/_next/static/immutable/media/07a39a8a4660cc7c.p.1v5bejj26fx9h.woff2
https://vercel.com/vc-ap-vercel-marketing/_next/static/immutable/media/studio-small-08.rgbe.2si10um_yvnxg.webp
"""
import base64
import hashlib
import subprocess
import tempfile
from pathlib import Path
import sys

import numpy as np
from PIL import Image


def studio(path):
    if hashlib.sha256(path.read_bytes()).hexdigest() != '25be15aed896272e26cb8dcc1ee076bdbc372c0adeffe35e748e47ac4773da28':
        raise ValueError('Expected Vercel X Studio Small 08 RGBE WebP')
    rgbe = np.asarray(Image.open(path), dtype=np.float32)
    rgb = np.ldexp(rgbe[:, :, :3], rgbe[:, :, 3:].astype(int) - 136)
    # The WebGPU fill pass bilinearly upsamples to 1024 x 512. Longitude wraps.
    for axis in (0, 1):
        p = np.arange(rgb.shape[axis] * 2) * 0.5 - 0.25
        i = np.floor(p).astype(int)
        w = (p - i).reshape((-1, 1, 1) if axis == 0 else (1, -1, 1))
        mode = 'wrap' if axis else 'clip'
        rgb = (1-w)*rgb.take(i, axis, mode=mode) + w*rgb.take(i+1, axis, mode=mode)
    for level in range(7):
        rgb = rgb.astype('<f2')
        yield np.pad(rgb, ((0, 0), (0, 0), (0, 1))).tobytes()
        # Four displaced bilinear samples give a 4 x 4 box at each reduction.
        if level < 6:
            h, w, _ = rgb.shape
            padded = np.pad(rgb.astype(np.float32), ((1, 1), (0, 0), (0, 0)), mode='edge')
            padded = np.pad(padded, ((0, 0), (1, 1), (0, 0)), mode='wrap')
            rgb = sum(padded[y:y+h:2, x:x+w:2] for y in range(4) for x in range(4)) / 16


def blur(mask, sigma):
    radius = int(np.ceil(sigma * 3))
    kernel = np.exp(-0.5 * (np.arange(-radius, radius+1) / sigma)**2)
    kernel /= kernel.sum()
    for axis in (0, 1):
        def convolve(row):
            return np.convolve(np.pad(row, radius, mode='edge'), kernel, 'valid')
        mask = np.apply_along_axis(convolve, axis, mask)
    return mask


def corner():
    # Symmetry and constant straight edges let one corner represent the full
    # 976 x 610 mask. Coordinates start 16 texels outside its 24 px radius.
    y, x = np.mgrid[:160, :160] + 0.5 - 16
    mask = np.zeros_like(x)
    for offset in np.arange(-0.4375, 0.5, 0.125):
        for dy in np.arange(-0.4375, 0.5, 0.125):
            mask += np.hypot(np.maximum(24-x-offset, 0), np.maximum(24-y-dy, 0)) <= 24
    mask /= 64
    edge = blur(mask, 1.8)
    inflated = 0.6*blur(edge, 16) + 0.4*blur(edge, 4)
    gy, gx = np.gradient(inflated*blur(mask, 3.5)*1024)
    field = np.stack((inflated*edge, gx, gy, np.zeros_like(x)), axis=-1)
    return field[:112, :112].astype('<f2').tobytes()


def lettering(font, chromium):
    """Rasterize the four Geist Mono labels at 2x, 4x and 8x CSS resolution."""
    source = font.read_bytes()
    if hashlib.sha256(source).hexdigest() != '5f3d6ad60f29d6cb708414ec6887163d63bf197377ef5417d2483ff31ace6c3b':
        raise ValueError('Expected Vercel X Geist Mono WOFF2')
    html = """<!doctype html><meta charset="utf-8"><style>
    @font-face {font-family:G;src:url(data:font/woff2;base64,FONT);font-weight:100 900}
    body {-webkit-font-smoothing:antialiased;margin:0;background:white;color:black;font:550 12px/16px G}
    main {width:394.65625px;height:246.65625px;padding:25px;box-sizing:border-box;
          display:flex;flex-direction:column;justify-content:space-between}
    section {display:flex;justify-content:space-between}
    </style><main><section><span>BUILD FROM −1</span><span>TO 0</span></section>
    <section><span>INAUGURAL MEMBER</span><span>COHORT 00</span></section></main>"""
    build = Path(__file__).resolve().parents[1] / 'build'
    build.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=build) as folder:
        page = Path(folder) / 'labels.html'
        page.write_text(html.replace('FONT', base64.b64encode(source).decode()), encoding='utf-8')
        for m in (1, 2, 4):
            png = page.with_suffix(f'.{m}.png')
            subprocess.run([chromium, '--headless', '--hide-scrollbars', '--window-size=395,247',
                            f'--force-device-scale-factor={2*m}', f'--screenshot={png}', page.as_uri()],
                           check=True)
            mask = 255 - np.asarray(Image.open(png))[:, :, 0]
            if mask.shape != (494*m, 790*m):
                raise ValueError('Unexpected label raster dimensions')
            # Align baselines across the three raster scales after font hinting.
            for y in ((50, 409) if m == 1 else (50*m + m//2, 410*m)):
                for x in (40, 494):
                    yield mask[y:y+32*m, m*x:m*(x+256)].tobytes()


if __name__ == '__main__':
    data = b''.join(studio(Path(sys.argv[1]))) + corner()
    data += b''.join(lettering(Path(sys.argv[2]), sys.argv[3]))
    target = Path(__file__).resolve().parents[1] / 'Resources/shaders/Vercel X.shaderdata'
    target.write_bytes(data)
    print(f'// shader-paper-data: {target.name} {len(data)} {hashlib.sha256(data).hexdigest()}')
