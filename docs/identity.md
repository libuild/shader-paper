# Visual identity

Shader Paper is a sheet with light under it. The icon, the colours, and the artwork all follow from that.

## Mark

<img src="icon.png" width="128" alt="The Shader Paper icon">

One sheet of satin silver lifts in a single curl, and the light underneath shows: teal, amber, violet. The sheet is the paper and the light is the shader. It has no lettering, border, or second object.

At 32 px it must still read as three things: the sheet, the bright edge of the curl, and the colour.

`Resources/AppIcon.png` is the square, full-bleed artwork. `scripts/make_icon.swift` masks it to the macOS icon body and adds the system drop shadow at build time, so the artwork stays reusable at any shape.

## Colour

| Name | sRGB | Use |
| --- | --- | --- |
| Silver | `#B7B7C1` | The sheet. Its highlight is `#E6E5EB`. |
| Amber | `#FEA801` | The light closest under the curl. |
| Teal | `#02818C` | The light, low and left. |
| Violet | `#7B1FAF` | The light, to the right. |
| Lamplight | `#995E21` in light mode, `#BA7833` in dark mode | The one interface accent: the selected wallpaper, the active check mark, links, and the primary button. |

Lamplight is the icon's amber taken deeper, so links keep their contrast on a pale window and the primary button stays readable under white text. It is `Color.lamplight` in `Sources/App/ShaderPaperApp.swift`. The wallpapers supply every other colour, so the interface stays neutral around them.

## Type

- The voice line is set in New York, the system serif, at medium weight: “A little space to think.”
- Everything else is San Francisco at system sizes.
- Counts and labels are 10 pt semibold capitals, tracked 2 pt.

## Voice

Short and plain. Say what the app does: “Moves while you’re away. Holds its place while you work.”

## Artwork

Each wallpaper is a material and light study: one subject, one light, real materials, slow motion.

- A brand mark can be the subject only as a made object. It is cast, struck, inlaid, or watermarked. It is never a logo placed on a background.
- Leave out glow, energy effects, weapons, and fantasy props.
- If a piece would not sit quietly behind a working desktop, it does not belong in the collection.
- Quiet is not the same as empty. Each piece needs one clear shape and enough contrast to hold as a gallery thumbnail.
