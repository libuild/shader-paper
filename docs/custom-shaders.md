# Custom shaders

Shader Paper 1.8 and later can import Metal wallpapers from the gallery or the bundled CLI. You can add and update shaders without rebuilding the app or checking out this repository.

## Set a wallpaper from Terminal

Move Shader Paper to its permanent location. In the app, choose **Shader Paper → Install Command Line Tool**. This creates a link at `~/.local/bin/shaderpaper` and leaves existing files alone. If that directory isn’t on your `PATH`, add `export PATH="$HOME/.local/bin:$PATH"` to your shell profile.

To apply a shader in one command, run

```sh
shaderpaper set "Linen.shader"
```

The command compiles the file, renders portrait and landscape previews, imports it into the gallery and selects that exact revision for the wallpaper and screen saver across all displays and Spaces. Run it again after edits. If compilation or rendering fails, the command exits with an error and leaves the previous import and wallpaper intact.

You can skip installation and call the bundled tool directly, even from an agent without a shell profile.

```sh
"$HOME/Applications/Shader Paper.app/Contents/MacOS/shaderpaper" set "Linen.shader"
```

## From an editor or coding agent

```sh
shaderpaper new "Linen.shader"
# Edit Linen.shader, then check its appearance.
shaderpaper preview "Linen.shader" "Linen.png"
shaderpaper import "Linen.shader"
shaderpaper list
```

These commands leave the wallpaper unchanged. Preview, import and set execute Metal code locally, so only use trusted files. The PNG shows a 640 × 400 frame at 18 seconds and local noon. Import prints a stable ID such as `local:Linen`. The filename without the extension supplies the title. A custom shader can share a title with a bundled one.

Use `shaderpaper set local:Linen` to select the imported copy, `shaderpaper set "Vercel X"` for a bundled wallpaper, and `shaderpaper restore` to restore the previous selection. Run `shaderpaper help` for all commands. The app’s original `--activate` and other double-dash commands still work.

## In the gallery

Choose **Import Shader** to add a file, then **Use as Wallpaper** to apply it. Custom items appear first in the app gallery. Switch back to the app after a command-line import to refresh it. System Settings lists only bundled artwork.

The active wallpaper is a snapshot. Editing the source, reimporting or removing a gallery item leaves it running. Apply again to switch to the revised version. **Remove** deletes the gallery copy and leaves your original file intact.

## Metal contract

Start with [Fold.shader](../examples/Fold.shader). Change the fragment function to try a different material or light study.

- Use one UTF-8 `.shader` or `.metal` file up to 128 KiB. Keep the title to 100 UTF-8 bytes or fewer, without slashes, colons or control characters.
- Draw a full-screen triangle in `vertex_main` using `vertex_id`. Return opaque color from `fragment_main`. The renderer uses a half-float intermediate and displays SDR.
- Optional fragment inputs are `constant float &time [[buffer(0)]]` in animation seconds and `constant float &hour [[buffer(1)]]` in local civil hours from 0 to 24, excluding 24. Animation time pauses while the wallpaper rests. Local hour continues to update about once a minute.
- Keep the shader single-pass. Sidecars, textures, meshes, samplers and other buffer bindings are unsupported. Avoid unbounded loops and expensive per-pixel work.

Imported snapshots live in `~/Library/Application Support/Shader Paper/Custom`. Selected source and thumbnail data also travel in the wallpaper configuration and may persist in local wallpaper backups. Keep private credentials out of shader files.
