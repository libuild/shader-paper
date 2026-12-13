# Shader Paper

Metal wallpapers for macOS that move while you’re away and settle when you return.

![Light sweeping across the chrome Vercel X card](docs/previews/Vercel%20X.webp)

**Vercel X** · The [Cohort 00 membership card](https://vercel.com/x/apply) turns under studio lights.

[Download for Apple Silicon](https://github.com/shrekoverflow/shader-paper/releases/latest) · [Browse all wallpapers](docs/collection.md) · [Installation guide](docs/transfer.md)

Requires macOS 26 or later. Unzip the download, move **Shader Paper.app** to `~/Applications`, then open it and choose **Use as Wallpaper**.

## Bring your own shader

Choose **Import Shader** in the gallery, or choose **Shader Paper → Install Command Line Tool** and run these commands with `~/.local/bin` on your PATH.

```sh
shaderpaper new Aurora.shader
# Edit Aurora.shader, then apply it.
shaderpaper set Aurora.shader
```

[Custom shader guide](docs/custom-shaders.md) · [Build from source](docs/transfer.md#build-from-source-if-needed)

Shader Paper uses private macOS APIs and may break after a system update.

[Migration](docs/migration.md) · [Architecture](docs/architecture.md) · [Visual identity](docs/identity.md) · [Credits](NOTICE.md)
