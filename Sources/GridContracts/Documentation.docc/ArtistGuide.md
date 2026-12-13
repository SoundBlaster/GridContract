# Prepare artwork for an atlas

Give each tile a stable filename, consistent margins and a common pixel size.

## Deliver the source images

Use a flat folder with the same stem as the Swift file. For `FishSkins.atlas.swift`, deliver `FishSkins/kohaku.png` and `FishSkins/ogon.png` for the keys `kohaku` and `ogon`. Keep drafts outside the folder. The tool ignores hidden files and other extensions. An extra visible PNG fails the build.

| Check | Flower example | Reason |
| --- | --- | --- |
| File | `poppy.png` | Match the raw string exactly, including case and lowercase extension. |
| Canvas | 96 × 192 px | Every tile in this atlas uses this width and height, including transparent pixels. |
| Anchor | Stem centered at the bottom | Swapping a texture keeps the plant rooted at the same point. |
| Color | Single-frame PNG with alpha | The packer produces sRGB artwork with transparent space around the silhouette. |
| Orientation | Flower head at the top | Row zero of the packed texture is the top row. |

Different atlases may use different dimensions. A square road tile can live beside a portrait plant atlas in a separate folder. The packer rejects a combined width or height greater than 16,384 pixels. Check texture limits and memory on your target hardware too.

## Replace a drawing or add a species

To repaint an existing species, keep the canvas, filename and anchor. Rebuild and check the silhouette on both light and dark backgrounds. The sample cuts out pixels below an opacity threshold of 0.5.

To add a species, agree on its stable key with the developer, supply the PNG and append a matching case to the enum. Commit both changes together. The plugin reads declaration order, so alphabetical sorting in Finder has no effect. Renaming a key may require a save-data migration.

## Review a packed sheet

Check a corner tile, a second-row tile and the last occupied tile. Every stem should sit at the same baseline. The packer leaves unused slots transparent. Sampling the exact edge of a tile can mix colors from its neighbor. The demo samples half a texel inside each edge with one mip level. If you add mipmaps, plan gutters and generate each tile's mip chain separately.

## See Also

- <doc:Architecture>
- <doc:Troubleshooting>
