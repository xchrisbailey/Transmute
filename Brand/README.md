# Brand

Masters for the Transmute mark and wordmark. The source of truth is the brand book linked from issue #3.

| File | What |
|---|---|
| `mark-mocha.svg`, `mark-latte.svg` | Mark A, the kettlebell crucible, on dark (Mocha) and light (Latte). 64×64. |
| `wordmark-mocha.svg`, `wordmark-latte.svg` | `transmute` in Geist ExtraBold, outlined, tracking −0.045em, with the mauve-filled u, the sparkles and the peach `_`. |
| `wordmark-bedrock-light.svg`, `wordmark-bedrock-dark.svg` | The same wordmark in Bedrock's colours: letters `text`, the filled u and the dot `primary`, the ring and the `_` `accent`. The product page uses these. |
| `icon/crucible.png` | Crucible, the app icon's artwork: an indigo cast-iron kettlebell with a copper inlay, 1024px on a transparent background. The master for the layer in `Apps/Shared/AppIcon.icon`. |
| `icon/preview-light.png`, `icon/preview-dark.png` | The artwork on the icon's paper and graphite fills, before Icon Composer applies masks and effects. |

The Mark image and the Mocha and Latte wordmarks are still the earlier Catppuccin artwork; the app icon is Crucible, in Bedrock's colours. `scripts/render-brand.swift` regenerates all four wordmarks and the product page's social card, `site/assets/social.png`. It reads Bedrock's colours from `site/assets/bedrock/design.css`, so refresh that copy first when the Bedrock pin moves. Copy the two Bedrock wordmarks into `site/assets/` after rendering them.

```bash
swift scripts/render-brand.swift
cp Brand/wordmark-bedrock-*.svg site/assets/
```

Geist and Geist Mono live in `Resources/Fonts` under the SIL Open Font License (`Resources/Fonts/OFL.txt`).

## The app icon

The app icon is `Apps/Shared/AppIcon.icon`, an Icon Composer document: `icon.json` plus one layer, `Assets/crucible.png`. It covers iPhone, Mac and Apple Watch, with default, dark, tinted and clear appearances. Open it in Icon Composer (Xcode ▸ Open Developer Tool ▸ Icon Composer) to adjust it, or edit `icon.json` by hand.

- **Background.** Bedrock's paper (`#F2F1EC`, `paper50`) by default and graphite (`#1F1E1C`, `graphite900`) in the dark appearance. The watch always uses the default, so its icon is a paper circle.
- **Group.** "Crucible", one layer with a neutral system shadow at 35%. The artwork is already sized and centred on the 1024 canvas, so it sits at 100% scale and 0, 0.
- **Tinted and clear.** Derived by the system from the layer.
- **Platforms.** Squares for iOS and macOS, a circle for watchOS.

The name has to be `AppIcon` because that is `ASSETCATALOG_COMPILER_APPICON_NAME` in `project.yml`. Each app target lists the document there with `type: file`, so XcodeGen adds it as one resource and not as a folder of sources.

If the artwork changes, copy the new PNG over `Brand/icon/crucible.png` and `AppIcon.icon/Assets/crucible.png`. To see the result without opening Icon Composer, render it with `ictool`:

```bash
ictool="/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool"
"$ictool" Apps/Shared/AppIcon.icon --export-image --output-file icon.png \
  --platform iOS --rendition Default --width 1024 --height 1024 --scale 1
```

Platforms are `iOS`, `macOS` and `watchOS`. Renditions are `Default`, `Dark`, `TintedDark`, `TintedLight`, `ClearDark` and `ClearLight`.

The product page's favicon and Apple touch icon are the same render at 512 and 180px. Regenerate them when the icon changes:

```bash
for size in 512 180; do
  "$ictool" Apps/Shared/AppIcon.icon --export-image --output-file site/assets/icon-$size.png \
    --platform iOS --rendition Default --width $size --height $size --scale 1
done
```
