# Brand

Masters for the Transmute mark and wordmark. The source of truth is the brand book linked from issue #3.

| File | What |
|---|---|
| `mark-mocha.svg`, `mark-latte.svg` | Mark A, the kettlebell crucible, on dark (Mocha) and light (Latte). 64×64. |
| `wordmark-mocha.svg`, `wordmark-latte.svg` | `transmute` in Geist ExtraBold, outlined, tracking −0.045em, with the mauve-filled u, the sparkles and the peach `_`. |
| `wordmark-bedrock-light.svg`, `wordmark-bedrock-dark.svg` | The same wordmark in Bedrock's colours: letters `text`, the filled u and the dot `primary`, the ring and the `_` `accent`. The product page uses these. |
| `icon/bell.svg`, `icon/pour.svg` | Bell, the app icon's two layers: a flat paper kettlebell, and the coral pour that fills its base. 1024×1024 SVG on a transparent canvas. The masters for the layers in `Apps/Shared/AppIcon.icon`. |
| `icon/preview-light.png`, `icon/preview-dark.png` | The layers on the icon's indigo and deep indigo fills, before Icon Composer adds Liquid Glass and the mask. Rendered by `scripts/render-brand.swift`. |

The Mark image and the Mocha and Latte wordmarks are still the earlier Catppuccin artwork; the app icon is Bell, in Bedrock's colours. `scripts/render-brand.swift` regenerates all four wordmarks, the icon previews, and the product page's social card, favicon and touch icon. It reads Bedrock's colours from `site/assets/bedrock/design.css`, so refresh that copy first when the Bedrock pin moves. Copy the two Bedrock wordmarks into `site/assets/` after rendering them.

```bash
swift scripts/render-brand.swift
cp Brand/wordmark-bedrock-*.svg site/assets/
```

Geist and Geist Mono live in `Resources/Fonts` under the SIL Open Font License (`Resources/Fonts/OFL.txt`).

## The app icon

The app icon is `Apps/Shared/AppIcon.icon`, an Icon Composer document: `icon.json` plus two flat SVG layers, `Assets/bell.svg` and `Assets/pour.svg`. It follows Apple's [app icon guidelines](https://developer.apple.com/design/human-interface-guidelines/app-icons): a few simple filled shapes with crisp edges, and no baked-in highlights, shadows or texture, because Liquid Glass supplies them. It covers iPhone, Mac and Apple Watch, with default, dark, tinted and clear appearances. Open it in Icon Composer (Xcode ▸ Open Developer Tool ▸ Icon Composer) to adjust it, or edit `icon.json` by hand.

- **Background.** Bedrock's `indigo-600` (`#3B4FD2`) by default and `indigo-800` (`#202F84`) in the dark appearance. The watch uses the default, so its icon is an indigo circle.
- **Groups.** "Pour" in front, translucent at 30%, and "Bell" behind it, each with a neutral system shadow at 50% and glass on. The layers are already sized and centred on the 1024 canvas, inside the watch's circle, so they sit at 100% scale and 0, 0.
- **Tinted and clear.** Derived by the system from the layer.
- **Platforms.** Squares for iOS and macOS, a circle for watchOS.

The name has to be `AppIcon` because that is `ASSETCATALOG_COMPILER_APPICON_NAME` in `project.yml`. Each app target lists the document there with `type: file`, so XcodeGen adds it as one resource and not as a folder of sources.

If a layer changes, edit the SVG in `Brand/icon/`, copy it over the one in `AppIcon.icon/Assets/`, and rerun `swift scripts/render-brand.swift` for the previews and the page's images. To see the result without opening Icon Composer, render it with `ictool`:

```bash
ictool="/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool"
"$ictool" Apps/Shared/AppIcon.icon --export-image --output-file icon.png \
  --platform iOS --rendition Default --width 1024 --height 1024 --scale 1
```

Platforms are `iOS`, `macOS` and `watchOS`. Renditions are `Default`, `Dark`, `TintedDark`, `TintedLight`, `ClearDark` and `ClearLight`.

The product page's favicon (`icon-64.png`) and Apple touch icon (`apple-touch-icon.png`) are `icon/preview-light.png` scaled down, and the social card shows it in a rounded square. `scripts/render-brand.swift` writes all three.
