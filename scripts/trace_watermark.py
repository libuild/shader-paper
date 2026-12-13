#!/usr/bin/env python3
"""Trace the Okta and Auth0 marks into the outline tables used by Watermark.

    python3 -I scripts/trace_watermark.py           rewrite the tables
    python3 -I scripts/trace_watermark.py --check   fail if they are stale

The path data below is copied unchanged from the logos in the header of
https://www.okta.com/ (viewed December 12, 2026):

    /content/dam/okta---digital/en_us/images/header/logos/okta.svg
    /content/dam/okta---digital/en_us/images/header/logos/auth0.svg

The Okta aura is eighteen copies of one stepped ray, so the shader keeps a
single ray and folds the plane into twenty-degree sectors. That symmetry is
measured here, and the script stops if the published outline ever drifts from
it. The Auth0 shield is drawn slightly differently on its two sides, so all
four pieces are kept. Curves are flattened to within a few thousandths of a
logo unit (AURA_FLATNESS and SHIELD_FLATNESS) of the original.

The tables replace the block between `// BEGIN traced outlines` and
`// END traced outlines` in Resources/shaders/Watermark.shader.
"""
import math
import re
import sys
from pathlib import Path

SHADER = Path(__file__).resolve().parent.parent / "Resources/shaders/Watermark.shader"
BEGIN, END = "// BEGIN traced outlines", "// END traced outlines"
AURA_FLATNESS = 0.004   # logo units; both marks are 33 units tall
SHIELD_FLATNESS = 0.012 # the countermark is drawn about a fifth of the aura's size
SYMMETRY = 0.01         # largest accepted departure between two rays

AURA = (
    "M18.1535 0.233786L17.4762 8.59222L17.4771 8.5932C17.1566 8.55399 16.8321 8.53194 16.5013 8.53194"
    "C16.0896 8.53194 15.6843 8.56331 15.2892 8.62359L14.9045 4.57033"
    "C14.8927 4.44388 14.9927 4.33312 15.1206 4.33508H15.8132L15.4794 0.234275"
    "C15.4681 0.108806 15.5676 0 15.6946 0H17.9384C18.0638 0 18.1633 0.108316 18.1535 0.234275"
    "V0.233786ZM12.4907 0.648914C12.4573 0.527365 12.327 0.459729 12.2083 0.503349L10.0998 1.27136"
    "C9.98123 1.31449 9.92487 1.45025 9.97731 1.56494L11.6927 5.30404L11.0414 5.53929"
    "C10.9218 5.58242 10.8644 5.72014 10.9198 5.83581L12.6676 9.51315"
    "C13.3018 9.16419 13.988 8.901 14.7124 8.73534L12.4907 0.649404V0.648914ZM7.31203 2.97647"
    "L12.1647 9.81408L12.1657 9.81506C11.5506 10.215 10.9938 10.6978 10.5115 11.2472L7.60905 8.38785"
    "C7.51739 8.29864 7.52474 8.14965 7.62228 8.06829L8.15308 7.62425L5.26283 4.69727"
    "C5.17461 4.60807 5.18147 4.46104 5.27803 4.37968L6.99639 2.93629"
    "C7.09393 2.85493 7.23851 2.87404 7.31203 2.97647ZM3.24108 6.93465"
    "C3.13767 6.86309 2.99406 6.89544 2.93035 7.00376L1.80895 8.94756"
    "C1.74572 9.05734 1.78983 9.19703 1.90354 9.25094L5.62062 11.0129L5.27313 11.6118"
    "C5.20892 11.7226 5.25401 11.8642 5.37066 11.9172L9.07402 13.6105"
    "C9.34211 12.9219 9.70088 12.2799 10.1391 11.7L3.24108 6.93416V6.93465ZM0.502776 12.2181"
    "C0.524831 12.0936 0.647361 12.0142 0.769892 12.0461L8.88091 14.1648"
    "C8.67065 14.85 8.55351 15.5749 8.53734 16.3258L4.47619 15.9998"
    "C4.34876 15.9895 4.25809 15.8719 4.28014 15.7464L4.40169 15.0652L0.306727 14.6814"
    "C0.181256 14.6692 0.0915636 14.5525 0.113619 14.428L0.502286 12.2176L0.502776 12.2181Z"
    "M0.19645 17.6956C0.0709786 17.7079 -0.0187137 17.8245 0.00334174 17.949L0.393479 20.1595"
    "C0.415534 20.2839 0.539045 20.3633 0.660595 20.3315L4.64038 19.2915L4.75899 19.9727"
    "C4.78105 20.0982 4.90652 20.1776 5.02954 20.1438L8.95492 19.0601"
    "C8.72358 18.3798 8.58096 17.6603 8.54273 16.9115L0.19694 17.6966L0.19645 17.6956ZM1.49478 23.504"
    "C1.43156 23.3942 1.47469 23.2545 1.58937 23.2001L9.16273 19.6091"
    "C9.45092 20.2884 9.83224 20.9186 10.288 21.4857L6.96895 23.8466"
    "C6.86553 23.9211 6.71947 23.8887 6.65625 23.7785L6.31169 23.1786L2.9279 25.5174"
    "C2.8235 25.5899 2.68087 25.5576 2.61716 25.4483L1.49478 23.5045V23.504ZM10.6708 21.9293"
    "L4.78007 27.8974C4.69184 27.9866 4.6987 28.1336 4.79526 28.215L6.5146 29.6574"
    "C6.61116 29.7388 6.75672 29.7197 6.83024 29.6172L9.20978 26.2624L9.7396 26.7089"
    "C9.83714 26.7912 9.98466 26.7711 10.0572 26.6667L12.3676 23.3148"
    "C11.7408 22.933 11.1708 22.4654 10.6723 21.9317L10.6713 21.9298L10.6708 21.9293ZM9.50728 31.5125"
    "C9.38867 31.4694 9.33231 31.3336 9.38475 31.2189H9.38573L12.8798 23.5966"
    "C13.5228 23.9255 14.2164 24.1706 14.9462 24.3151L13.9213 28.2562"
    "C13.889 28.3797 13.7576 28.4493 13.638 28.4052L12.9876 28.167L11.8981 32.134"
    "C11.8648 32.2555 11.7344 32.3232 11.6158 32.2795L9.50728 31.5125ZM15.5245 24.4068"
    "L14.8472 32.7657C14.8374 32.8912 14.9364 33 15.0623 33H17.3061"
    "C17.433 33 17.532 32.8912 17.5213 32.7657L17.1875 28.6649H17.88"
    "C18.0075 28.6669 18.1079 28.5561 18.0962 28.4297L17.7114 24.3764"
    "C17.3164 24.4367 16.9115 24.4676 16.4994 24.4676C16.169 24.4676 15.8446 24.4455 15.5245 24.4063"
    "V24.4068ZM23.6164 1.77912C23.6689 1.66443 23.6125 1.52867 23.4939 1.48554L21.3854 0.71851"
    "C21.2668 0.67538 21.1364 0.742526 21.1031 0.864075L20.0135 4.83107L19.3631 4.59288"
    "C19.2435 4.54877 19.1117 4.61787 19.0798 4.74138L18.055 8.68241"
    "C18.7848 8.82699 19.4778 9.07254 20.1214 9.40092L23.6164 1.77863V1.77912ZM28.2211 5.10113"
    "L22.3303 11.0693L22.3293 11.0673C21.8309 10.5336 21.2614 10.0665 20.634 9.6842L22.9445 6.3323"
    "C23.017 6.2279 23.1645 6.20781 23.2621 6.29015L23.7919 6.73615L26.1714 3.38131"
    "C26.2449 3.27888 26.3905 3.25976 26.487 3.34112L28.2064 4.78353"
    "C28.3029 4.86489 28.3098 5.01193 28.2216 5.10113H28.2211ZM31.4118 9.79791"
    "C31.5265 9.74351 31.5696 9.60382 31.5064 9.49453L30.384 7.55073"
    "C30.3208 7.44094 30.1782 7.40908 30.0733 7.48113L26.6895 9.81996L26.3449 9.22006"
    "C26.2817 9.1093 26.1361 9.07744 26.0322 9.15194L22.7131 11.5128"
    "C23.1694 12.0799 23.5502 12.7097 23.8389 13.3895L31.4118 9.7984V9.79791ZM32.6067 12.8401"
    "L32.9968 15.0505L32.9978 15.0515C33.0199 15.176 32.9307 15.2926 32.8047 15.3049L24.4579 16.089"
    "C24.4197 15.3401 24.2771 14.6207 24.0462 13.9404L27.9716 12.8567"
    "C28.0942 12.8224 28.2196 12.9018 28.2422 13.0278L28.3608 13.709L32.3406 12.669"
    "C32.4621 12.6367 32.5856 12.7161 32.6077 12.841L32.6067 12.8401ZM32.2298 20.952"
    "C32.3523 20.9843 32.4749 20.9049 32.4969 20.7799L32.8861 18.57"
    "C32.9081 18.4455 32.8189 18.3289 32.693 18.3166L28.598 17.9329L28.7195 17.2516"
    "C28.7416 17.1261 28.6514 17.0085 28.5235 16.9982L24.4628 16.6723"
    "C24.4467 17.4231 24.3281 18.148 24.1193 18.8332L32.2303 20.951V20.952H32.2298ZM30.0693 25.9943"
    "C30.0061 26.1031 29.8625 26.1349 29.7591 26.0634L29.7601 26.0624L22.8611 21.2975"
    "C23.2993 20.7177 23.6581 20.0756 23.9262 19.387L27.6295 21.0809"
    "C27.7462 21.1343 27.7913 21.2759 27.7271 21.3862L27.3791 21.9851L31.0966 23.7471"
    "C31.2103 23.8015 31.2545 23.9412 31.1912 24.0505L30.0698 25.9943H30.0693ZM20.835 23.184"
    "L25.6877 30.0225C25.7612 30.125 25.9058 30.1441 26.0033 30.0627L27.7217 28.6193"
    "C27.8182 28.538 27.8251 28.3909 27.7369 28.3017L24.8466 25.3753L25.3774 24.9312"
    "C25.4749 24.8499 25.4818 24.7009 25.3906 24.6117L22.4886 21.7523"
    "C22.0064 22.3022 21.4496 22.7845 20.8345 23.1844H20.8355L20.835 23.184ZM20.7928 32.4952"
    "C20.6742 32.5383 20.5433 32.4712 20.5105 32.3496L18.2888 24.2637"
    "C19.0132 24.098 19.6999 23.8343 20.3341 23.4859L22.0813 27.1632"
    "C22.1367 27.2789 22.0794 27.4166 21.9598 27.4597L21.3084 27.695L23.0239 31.4341"
    "C23.0763 31.5488 23.0199 31.6845 22.9013 31.7277L20.7928 32.4957V32.4952Z"
)
AURA_CENTRE = (16.5, 16.5)
AURA_RAYS = 18

# Top left, top right, bottom right, bottom left.
SHIELD = (
    "M1.63451 14.0936C6.71084 13.203 10.6893 8.96237 11.5253 3.55205L11.9321 0.921079"
    "C12.0102 0.412136 11.618 -0.036854 11.1352 0.00239496"
    "C7.27011 0.321131 3.62757 1.68492 1.6159 2.56393C0.638993 2.99135 0 4.0032 0 5.12934V13.4458"
    "C0 13.9349 0.410348 14.3071 0.863592 14.2278L1.63451 14.0936Z",
    "M13.9734 3.55168C14.8091 8.962 18.7879 13.2022 23.8643 14.0933L24.6352 14.2278"
    "C25.0884 14.3072 25.4988 13.935 25.4988 13.4459V5.1294"
    "C25.4988 4.00283 24.8598 2.99141 23.8829 2.56399"
    "C21.8712 1.68326 18.227 0.321188 14.3635 0.00245237"
    "C13.8808 -0.0372279 13.487 0.410469 13.5667 0.921137L13.9734 3.55168Z",
    "M23.8644 16.7011C18.788 17.5918 14.8096 21.8324 13.9735 27.2427L13.4665 32.3778"
    "C13.4199 32.8411 13.9031 33.1676 14.2669 32.9083C14.2706 32.9062 14.2726 32.9045 14.2762 32.9023"
    "C17.4599 30.6138 24.7223 24.6234 25.441 17.1406C25.4762 16.7723 25.1699 16.4717 24.8279 16.5307"
    "L23.8656 16.699L23.8644 16.7011Z",
    "M11.5268 27.2376C10.6911 21.8273 6.71227 17.5871 1.63593 16.696L0.60116 16.514"
    "C0.296434 16.4605 0.0236786 16.7296 0.0532204 17.0583"
    "C0.734705 24.5829 8.09749 30.6108 11.3091 32.9032"
    "C11.6417 33.1387 12.0816 32.8558 12.0391 32.4322L11.5268 27.2376Z",
)
SHIELD_CENTRE = (12.7494, 16.5)
SHIELD_HALF_HEIGHT = 16.5


def parse(d):
    """Absolute M L H V C Z. Returns closed subpaths as lists of segments."""
    tokens = re.findall(r"[A-Za-z]|-?\d*\.?\d+(?:[eE][-+]?\d+)?", d)
    subpaths, i, command, here, start, segments = [], 0, None, None, None, None

    def number():
        nonlocal i
        i += 1
        return float(tokens[i - 1])

    while i < len(tokens):
        if tokens[i].isalpha():
            command = tokens[i]
            i += 1
            if command not in "MLHVCZ":
                raise SystemExit(f"unsupported path command {command}")
            if command == "Z":
                if here != start:
                    segments.append((here, start))
                here = start
                continue
        if command == "M":
            here = start = (number(), number())
            segments = []
            subpaths.append(segments)
            command = "L"
        elif command == "L":
            there = (number(), number())
            segments.append((here, there))
            here = there
        elif command == "H":
            there = (number(), here[1])
            segments.append((here, there))
            here = there
        elif command == "V":
            there = (here[0], number())
            segments.append((here, there))
            here = there
        else:
            c1, c2, there = (number(), number()), (number(), number()), (number(), number())
            segments.append((here, c1, c2, there))
            here = there
    return subpaths


def flatten(p0, c1, c2, p1, flatness, out):
    """Append the curve after p0, subdividing until it lies within flatness of its chord."""
    def off(c):
        dx, dy = p1[0] - p0[0], p1[1] - p0[1]
        length = math.hypot(dx, dy)
        if length < 1e-9:
            return math.dist(c, p0)
        return abs((c[0] - p0[0]) * dy - (c[1] - p0[1]) * dx) / length

    if max(off(c1), off(c2)) <= flatness:
        out.append(p1)
        return
    mid = lambda a, b: ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
    a, b, c = mid(p0, c1), mid(c1, c2), mid(c2, p1)
    d, e = mid(a, b), mid(b, c)
    f = mid(d, e)
    flatten(p0, a, d, f, flatness, out)
    flatten(f, e, c, p1, flatness, out)


def polygon(segments, centre, scale, flatness):
    points = [segments[0][0]]
    for segment in segments:
        if len(segment) == 2:
            points.append(segment[1])
        else:
            flatten(*segment, flatness, points)
    # y up, centred, unit scale
    points = [((x - centre[0]) * scale, (centre[1] - y) * scale) for x, y in points]
    tidy = []
    for p in points:
        if not tidy or math.dist(p, tidy[-1]) > 1e-5:
            tidy.append(p)
    if math.dist(tidy[0], tidy[-1]) <= 1e-5:
        tidy.pop()
    # Drop points that sit on the line between their neighbours.
    changed = True
    while changed:
        changed = False
        for i in range(len(tidy)):
            a, b, c = tidy[i - 1], tidy[i], tidy[(i + 1) % len(tidy)]
            cross = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            if abs(cross) <= 2e-6 * max(math.dist(a, c), 1e-9):
                del tidy[i]
                changed = True
                break
    return tidy


def distance(p, poly):
    best = math.inf
    for i in range(len(poly)):
        a, b = poly[i - 1], poly[i]
        ex, ey = b[0] - a[0], b[1] - a[1]
        t = max(0.0, min(1.0, ((p[0] - a[0]) * ex + (p[1] - a[1]) * ey) / (ex * ex + ey * ey)))
        best = min(best, math.hypot(p[0] - a[0] - ex * t, p[1] - a[1] - ey * t))
    return best


def departure(a, b):
    """Largest distance from a vertex of either outline to the other outline."""
    return max(max(distance(p, b) for p in a), max(distance(p, a) for p in b))


def rotate(poly, angle):
    c, s = math.cos(angle), math.sin(angle)
    return [(c * x - s * y, s * x + c * y) for x, y in poly]


def heading(poly):
    return math.atan2(sum(p[1] for p in poly), sum(p[0] for p in poly))


def trace():
    rays = parse(AURA)
    if len(rays) != AURA_RAYS:
        raise SystemExit(f"expected {AURA_RAYS} rays, found {len(rays)}")
    raw = [polygon(ray, AURA_CENTRE, 1.0, AURA_FLATNESS) for ray in rays]
    outer = max(math.hypot(*p) for ray in raw for p in ray)
    sector = 2 * math.pi / AURA_RAYS
    phase = min((heading(ray) for ray in raw), key=abs)
    reference = next(ray for ray in raw if heading(ray) == phase)
    canonical = rotate(reference, -phase)
    seen = set()
    for ray in raw:
        k = round((heading(ray) - phase) / sector)
        seen.add(k % AURA_RAYS)
        drift = departure(rotate(ray, -phase - k * sector), canonical)
        if drift > SYMMETRY:
            raise SystemExit(f"ray {k} departs from the reference by {drift:.4f}")
    if len(seen) != AURA_RAYS:
        raise SystemExit("the rays do not fill eighteen sectors")
    canonical = [(x / outer, y / outer) for x, y in canonical]

    pieces = []
    for d in SHIELD:
        subpaths = parse(d)
        if len(subpaths) != 1:
            raise SystemExit("each shield piece must be one closed outline")
        pieces.append(polygon(subpaths[0], SHIELD_CENTRE, 1.0 / SHIELD_HALF_HEIGHT, SHIELD_FLATNESS))
    return phase, canonical, pieces


def table(name, poly):
    rows = []
    for i in range(0, len(poly), 4):
        rows.append("    " + ", ".join(f"float2({x:.5f}f, {y:.5f}f)" for x, y in poly[i:i + 4]))
    return (f"constant int {name}_COUNT = {len(poly)};\n"
            f"constant float2 {name}[{len(poly)}] = {{\n" + ",\n".join(rows) + "\n};")


def block():
    phase, ray, pieces = trace()
    names = ("SHIELD_TOP_LEFT", "SHIELD_TOP_RIGHT", "SHIELD_BOTTOM_RIGHT", "SHIELD_BOTTOM_LEFT")
    return "\n".join([
        BEGIN + " (python3 -I scripts/trace_watermark.py)",
        "// One ray of the aura pointing along +x, outer radius 1; the mark is this",
        "// ray repeated every AURA_SECTOR radians, starting at AURA_PHASE.",
        f"constant float AURA_PHASE = {phase:.6f}f;",
        f"constant float AURA_SECTOR = {2 * math.pi / AURA_RAYS:.7f}f;",
        table("AURA_RAY", ray),
        "// The four pieces of the shield, centred, half height 1.",
        *[table(name, piece) for name, piece in zip(names, pieces)],
        END,
    ])


def main():
    source = SHADER.read_text()
    start, end = source.index(BEGIN), source.index(END) + len(END)
    updated = source[:start] + block() + source[end:]
    if "--check" in sys.argv:
        if updated != source:
            raise SystemExit("Watermark.shader's traced outlines are stale")
        print("Watermark.shader's traced outlines are current")
        return
    SHADER.write_text(updated)
    print(f"Wrote the traced outlines to {SHADER}")


if __name__ == "__main__":
    main()
