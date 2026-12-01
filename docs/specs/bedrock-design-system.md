# Adopt the Bedrock design system

## Problem Statement

Transmute draws its look from its own Catppuccin palette (Mocha and Latte), its own type scale, and spacing and corner radii written as literal numbers in each view. Chris now keeps one design system for every project, Bedrock (github.com/xchrisbailey/bedrock): warm paper neutrals, one indigo primary, a few signal colours, a 4pt spacing grid, a fixed radius scale and eight type styles, published as a Swift package. Transmute looks and is built unlike his other apps, and every screen re-decides colours, sizes and gaps that Bedrock already decides.

## Solution

Every screen on iPhone, Mac and Apple Watch, and every widget, Live Activity and Shortcuts snippet, takes its colours, type, spacing and radii from Bedrock. The app reads as one of Chris's apps: paper canvas, cards on a surface with a hairline border, indigo for the one primary action, coral for "now", gold for personal records, and Geist throughout (system words with Geist Mono figures on the watch). The Appearance setting offers System, Light and Dark. Accessibility behaviour is unchanged: Dynamic Type, Bold Text, Reduce Motion and VoiceOver work as before.

## User Stories

1. As a lifter, I want the app to look like a calm paper notebook in light mode, so that it is easy to read in a bright gym.
2. As a lifter, I want a dark appearance built from the same design system, so that the app is comfortable at night.
3. As a lifter, I want the Appearance setting to say System, Light and Dark, so that I know what each choice does without knowing a palette name.
4. As a lifter who chose Mocha or Latte before, I want my choice carried over as Dark or Light, so that the app doesn't change appearance on me after an update.
5. As a lifter, I want the one primary action on each screen (Begin, Log set, Brew plan) in indigo, so that I always know what to tap next.
6. As a lifter, I want the current set, the rest timer and my streak shown in coral, so that "now" stands out from everything else.
7. As a lifter, I want a set that turns gold to show in gold, so that a personal record still feels like a reward.
8. As a lifter, I want finished sets shown in green, so that I can see progress through a session at a glance.
9. As a lifter, I want errors and destructive actions in red, so that I notice them and don't delete something by accident.
10. As a lifter, I want weights, reps, timers and volume in Geist Mono, so that columns of numbers line up.
11. As a lifter, I want titles, body text and labels on one consistent type scale, so that screens feel related.
12. As a lifter who uses larger text, I want every Bedrock type style to scale with Dynamic Type, so that I can read the app.
13. As a lifter who uses Bold Text, I want text to get heavier when I turn it on, so that the setting still works in Transmute.
14. As a lifter who uses Reduce Motion, I want the app's motion rules unchanged, so that nothing new slides or bounces.
15. As a VoiceOver user, I want labels and traits unchanged by the restyle, so that the app reads exactly as it did.
16. As a lifter on Apple Watch, I want a true-black screen, so that the watch saves power and matches other watch apps.
17. As a lifter on Apple Watch, I want words in the watch's system font and numbers in Geist Mono, so that the watch is legible at a glance.
18. As a lifter on Apple Watch, I want cards on the watch's dark platters, so that grouped content still reads as grouped.
19. As a lifter on Apple Watch, I want the one big number on a screen to stay big and glanceable, so that I can read it mid-set.
20. As a lifter, I want the Home Screen and Lock Screen widgets in the new design, so that they match the app.
21. As a lifter, I want the Live Activity in the new design, with the rest timer in coral, so that it matches the app on the Lock Screen and Dynamic Island.
22. As a lifter, I want the Apple Watch complications and Smart Stack widgets in the new design, so that they match the watch app.
23. As a Mac user, I want the Mac app and its desktop widgets in the new design, so that the Mac and iPhone apps look the same.
24. As a lifter, I want the Shortcuts and Siri snippets in the new design, so that they look like Transmute.
25. As a lifter, I want progress charts drawn from Bedrock's chart colours, so that charts are distinct but on brand.
26. As a lifter, I want lists and forms on the paper canvas with surface rows, so that Settings, Profile and History match the rest of the app.
27. As a lifter, I want spacing and corner radii to be consistent between screens, so that the app feels deliberate.
28. As a lifter whose Appearance is System, I want the launch screen background to match the app's canvas, so that opening the app doesn't flash a different colour.
29. As a lifter, I want controls tinted indigo everywhere (toggles, pickers, links), so that interactive things look interactive.
30. As Chris, I want app code to use only Bedrock tokens, so that a change to Bedrock restyles Transmute with no edits.
31. As Chris, I want the check gate to reject raw colours, literal font sizes, and numeric paddings or radii, so that the design system can't drift back.
32. As Chris, I want Transmute's own palette and type scale deleted once nothing uses them, so that there is one way to style a view.
33. As a coder agent, I want the mapping from Transmute's old roles to Bedrock tokens written down, so that each migrated screen comes out the same.

## Implementation Decisions

**Dependency.**

- TransmuteUI depends on the `Bedrock` Swift package from github.com/xchrisbailey/bedrock. Until Bedrock PR #4 (watchOS support, the `reward` colours, the `hero` style, `.numeric` type styles, `FontSet.monoOnly`, `Font.bedrock` and Bold Text) merges, the dependency is pinned to revision `b1905315780c91fc30381c0bcd17eb06a71c5abb` on its branch. Before this spec reaches `main`, the pin moves to a commit reachable from Bedrock's `main` (PR #4 merges with a merge commit, so the pinned commit stays reachable either way).
- Every app target and extension already reaches TransmuteUI, so none adds Bedrock directly.
- Bedrock is private on GitHub. Local builds resolve it with the developer's git credentials. Xcode Cloud needs access granted to `xchrisbailey/bedrock` too; that is a step for Chris, documented in `docs/TESTFLIGHT.md`.

**Font.**

- Font: Geist, already bundled (Geist and Geist Mono, SIL OFL) and registered per target.
- iPhone, Mac and their widgets use `.bedrockFontSet(.geist)`. Apple Watch and its widgets use `.bedrockFontSet(FontSet.geist.monoOnly)`: words in SF Compact, figures in Geist Mono.
- `FontSet.geist` asks for the families "Geist" and "Geist Mono" by weight, so every target registers every face its font set can request, including one step heavier for Bold Text: Geist Regular, Medium, SemiBold, Bold and ExtraBold, and the same five of Geist Mono. The bundle gains Geist Mono ExtraBold from the Geist release (SIL OFL). The watch and watch widgets register only the Geist Mono faces. A test reads each target's registered fonts from `project.yml` and fails when one is missing. This Mac has Geist installed system-wide, so only that test and simulator screenshots show a missing face; the Mac app can't.
- One `bedrockRoot()` modifier in TransmuteUI's DesignSystem applies the platform's font set and `.tint(Colors.primary)`. Every detached render root uses it: each scene (including the Mac Settings and debug windows), each widget's view, the Live Activity's Lock Screen view and each Dynamic Island region, the Control Center control, and each App Intent snippet view. The Dynamic Island is always dark, so its regions force the dark colour scheme.
- Where a view modifier can't reach (a run of an `AttributedString`, a chart's `AxisValueLabel`), use `Font.bedrock(_:fontSet:bold:)` with the environment's font set and Bold Text. Known sites: the glance figure in the shared widget parts, the About section, the progress chart axes.

**Role mapping.** Transmute's palette roles map onto Bedrock tokens as follows. App code uses the Bedrock token directly; there is no Transmute alias layer.

| Old role | Bedrock token | Notes |
| --- | --- | --- |
| `base` | `Colors.bg` | True black on the watch, from Bedrock. |
| `mantle` (cards) | `Colors.bgSurface` | Cards get a `Colors.border` hairline; no shadows. |
| `crust`, `surface0` | `Colors.bgSubtle` | Wells, input fills. |
| `surface1` | `Colors.bgMuted` or `Colors.border` | Fills use `bgMuted`; lines and outlines use `border`. |
| `overlay0`, `overlay1` | `Colors.borderStrong` or `Colors.textSubtle` | Control outlines vs. placeholder or disabled text. |
| `ink` | `Colors.text` | |
| `subtext` | `Colors.textMuted` | |
| `magic` (mauve) | Fill/icon `Colors.primary`; text `Colors.primaryText` | The one primary action per screen, and the app tint. |
| `now` (peach) | Fill/icon `Colors.accent`; **text `Colors.accentText`** | Current set, rest timer, streak. |
| `gold` (yellow) | Fill/icon `Colors.reward`; **text `Colors.rewardText`**; `Colors.onReward` on a gold fill | Personal records only. "Gold" stays the domain word for a record. |
| `done` (green) | Fill/icon `Colors.success`; text `Colors.successText` | A finished set. |
| `alert` (red), as errors | Fill/icon `Colors.danger`; text `Colors.dangerText` | Errors and destructive actions. |
| `alert` (red), as heart rate | Heart glyph `Palette.rose500`; the number `Colors.text` | Heart rate isn't an error state, so it doesn't use a signal colour. |
| `sparklePink`, `sparkleLavender` | `Palette.rose*`, `Palette.violet*` | Illustration only. |
| Chart series | `Palette` ramps | Charts are where ramps belong. |

Text is never coloured with `accent`, `reward`, `success`, `danger` or `primary`: those fail 4.5:1 against the canvas. Figures and words take the `*Text` token. A rest timer's digits are `accentText`; the ring behind them is `accent`.

**Type mapping.** Each old style maps to the nearest Bedrock style. Numbers use the `.numeric` variant of the style that matches their context.

| Old | Bedrock |
| --- | --- |
| `largeTitle` (Geist 28/800) | `.title1` |
| `exerciseTitle` (Geist 20/700) | `.title3` |
| `body` (Geist 15/400) | `.body` |
| `label` (Geist 13.5/500) | `.callout` for a row's secondary line; `.caption` for labels and metadata |
| `brandNumber` 11–13pt | `.caption.numeric` or `.code` |
| `brandNumber` 14–15pt | `.callout.numeric` or `.body.numeric` |
| `brandNumber` 17–18pt | `.title3.numeric` |
| `brandNumber` 20–24pt | `.title2.numeric` |
| `brandNumber` 28–30pt | `.title1.numeric` |
| `brandNumber` 34pt | `.display.numeric` |
| `brandBigNumber` (46pt), `brandNumber` 46pt | `.hero.numeric`, the one glanceable number on a screen |

System text styles map too:

| Old | Bedrock |
| --- | --- |
| `.largeTitle` | `.display` |
| `.title` | `.title1` |
| `.title2` | `.title2` |
| `.title3`, `.headline` | `.title3` |
| `.body` | `.body` |
| `.callout`, `.subheadline` | `.callout` |
| `.footnote`, `.caption`, `.caption2` | `.caption` |

A figure in any of these takes the `.numeric` variant. On the watch, words in Bedrock styles must be no smaller than they were; if a screenshot shows smaller words, the ticket reports it instead of shrinking them.

**Spacing and radii.** Literal paddings, stack spacings, insets and corner radii become `Space.*` and `Radius.*`, and so do named constants that hold them. Off-grid spacing rounds to the nearest step, and a tie rounds up (2 → `s1`, 6 → `s2`, 10 → `s3`, 14 → `s4`). Radii follow the element's role, not the old number: buttons and cards `Radius.md`, sheets and large panels `Radius.lg`, chips and inputs `Radius.sm`, badges and tags `Radius.xs`, pills and avatars `Radius.full`. Fixed frame sizes, such as a ring's diameter or a hit target, aren't spacing and stay as they are.

**Containers and controls.**

- `BrandList` and `BrandForm` move to a `DesignSystem` group in TransmuteUI: the paper canvas behind, `bgSurface` rows, `.scrollContentBackground(.hidden)`.
- The DesignSystem group also holds `bedrockRoot()` and a card surface (`bgSurface`, a `Colors.border` hairline, `Radius.md`, no shadow) with light and dark previews. The foundation ticket owns the group. Migration tickets use what's there and report a pattern they need rather than adding to it, so parallel work can't collide or diverge.
- Floating chrome follows Bedrock's Liquid Glass rules: the session bar, the finish and mirrored-session bars, and the Mac sidebar inset drop `.bar` and materials for system glass or `.glassEffect()`.
- `.tint(Colors.primary)` is set once at each app root. Per-view tints that only repeat the old mauve go.
- Buttons follow Bedrock B6: `.borderedProminent` for the one primary action, `.bordered` or `.plain` for the rest, `role: .destructive` for destructive ones.

**Appearance.**

- The setting's cases become `system`, `light` and `dark`, with display names System, Light and Dark.
- `Appearance(rawValue:)` maps the old `mocha` to `dark` and `latte` to `light`, so a saved choice survives the update. The app reads the setting through `@AppStorage`, which decodes with `init(rawValue:)`, so the mapping has to live there.
- The watch is always dark; Bedrock decides that.

**Asset catalogue.**

- The system reads some colours before SwiftUI runs: the global accent colour and the launch screen background. These colour sets carry Bedrock's `primary` and `bg` values, light and dark, and a watch variant with the dark value. They are the only place a Bedrock hex value is copied into Transmute, and a test compares them with Bedrock's tokens so a pin move can't leave them stale.
- The launch screen follows the system appearance, not the in-app setting, so it matches only when Appearance is System.
- Colour sets that only fed views are deleted in favour of `Colors`.

**Removal.**

- When nothing uses them, delete `BrandPalette` and `BrandColor` from TransmuteCore, and `Color.brand`, `Color.brandText`, the watch colours, `BrandTextStyle`, `Font.brand*` and the `brandFont`/`brandNumberFont` modifiers from TransmuteUI.
- Motion stays as it is: it already follows Bedrock B3 and Reduce Motion.

**Rules.**

- `AGENTS.md` becomes Bedrock's rules, with Transmute's own rules under `## Project`.
- `CLAUDE.md` holds `@AGENTS.md`.
- The SwiftUI Pro skill is installed at project scope.

## Testing Decisions

- **The check gate.** SwiftLint custom rules in the existing `.swiftlint.yml` are the main seam. `scripts/check.sh` runs SwiftLint, so the gate stays automatic. Prior art: the `use_make_test_container` custom rule. Each rule must reject the first column and accept the second:

  | Must fail | Must pass |
  | --- | --- |
  | `Color(red: 1, green: 0, blue: 0)`, `Color(.sRGB, red: …)` | `Colors.primary`, `Colors.text`, `Palette.teal500` |
  | `Color.blue`, `.foregroundStyle(.red)`, `.tint(.orange)`, `Color.white`, `Color.black`, `Color.gray` | `Color.clear`, `.foregroundStyle(.secondary)`, `.foregroundStyle(.primary)` (hierarchical styles, for widget rendering modes) |
  | `.font(.system(size: 17))`, `Font.custom("Geist Mono", size: 15)` outside DesignSystem | `.bedrockType(.body)`, `Font.bedrock(.caption.numeric, fontSet: fontSet)` |
  | `.padding(12)`, `.padding(.horizontal, 8)`, `spacing: 4`, `cornerRadius: 10`, `horizontalSpacing: 8`, `EdgeInsets(top: 4, …)`, `.contentMargins(16)`, `.safeAreaPadding(12)` | `.padding(Space.s3)`, `spacing: Space.s1`, `cornerRadius: Radius.md`, `.padding()`, `spacing: 0` |
  | `static let padding: CGFloat = 12` (a named spacing, padding, inset or radius literal) | `static let ringDiameter: CGFloat = 120` (a frame size) |
  | `BrandPalette`, `Color.brand(`, `brandFont(` | `ShortcutTileColor.purple` (a system enum) |

  None of these may match `Colors.primary`.
- **Appearance migration.** A unit test decodes stored `mocha`, `latte`, `system`, `light`, `dark` and junk through `Appearance(rawValue:)` and through `@AppStorage`, the path the app uses. Prior art: `AppearanceTests`.
- **Fonts.** A test reads `project.yml` and checks that each target registers every face its font set can request. Prior art: `BrandAssetsTests`, which reads repo files.
- **Copied colours.** A test compares the accent and launch colour sets with `Colors.primary` and `Colors.bg`, light and dark.
- **Contrast.** Bedrock's build checks contrast, so `BrandPaletteTests` goes with `BrandPalette`. Tests of copy and string catalogue keys are unaffected.
- **Visual verification.** Each ticket screenshots the screens it touched, light and dark on iPhone and the watch where relevant, using the `verify` skill (`-appearance light|dark` after the foundation ticket). A coder confirms a dark screenshot is actually dark before reporting it. Widgets, complications, the Live Activity, the Dynamic Island, the Control Center control, snippets and the Mac app can't be screenshotted from here; they go on the pull request as things to check on a device, and nothing visual is reported as done without a screenshot.
- Good tests here check behaviour (stored settings, the lint gate), not that a view uses a particular token.

## Out of Scope

- The app icon, the Mark image, the wordmark, `Brand/` and `site/`. They are Catppuccin artwork; the icon's gradient also conflicts with Bedrock B3 ("no gradients"). Redrawing them is a brand decision for Chris and a separate spec.
- New screens, layout changes, or behaviour changes beyond what the token swap needs.
- Copy changes, other than the Appearance setting's option names.
- Changes to Bedrock beyond PR #4. A missing token is reported, not invented.

## Further Notes

- Bedrock PR #4 (xchrisbailey/bedrock) adds what this spec relies on: watchOS builds with a true-black `bg`, `reward*` colours and the `gold` ramp, the `hero` style, `TypeStyle.numeric`, `FontSet.monoOnly`, `Font.bedrock`, Bold Text in `.bedrockType`, and Bedrock's Liquid Glass rules.
- Bedrock follow-up, not blocking: `accent` on `bg` is 2.98:1 in light, just under 3:1 for non-text fills such as the rest ring.
- Any role a screen needs that Bedrock lacks is named in the ticket's report so it can be added to Bedrock.
