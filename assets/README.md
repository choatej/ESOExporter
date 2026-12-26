# Logo

| File | Use |
|---|---|
| `logo.svg` | Logo with the name, for the README. The lettering is DejaVu Serif Bold as paths. |
| `icon.svg` | Without the name. The viewer inlines it when it is built. |
| `icon.png` | 512 px, transparent, for places that need a bitmap (the ESOUI listing). |
| `social-preview.png` | 1280 by 640, for GitHub's social preview (a repository setting). |

The add-on's `src/ESOExporter/Textures/icon.dds` is `icon.svg` at 128 px, saved as DXT5. Remake the
bitmaps when `icon.svg` changes.
