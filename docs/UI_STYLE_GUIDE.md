# LumaClean UI Design Language

## Style name

**Quiet Precision — Premium Native macOS Utility**

This is a calm, high-trust native macOS productivity aesthetic: Apple-like system structure, editorial whitespace, restrained semantic color, and translucent live-status surfaces. It should feel precise and premium rather than decorative or game-like.

## Visual principles

- Native first: use SwiftUI/macOS controls, SF Symbols, SF Pro, system materials, native sidebar navigation, and platform-standard dialogs.
- One dominant message per screen: large rounded display type for the primary result, then concise explanatory copy and one clear action.
- Quiet confidence: generous whitespace, low visual noise, no gradients used as decoration, and no oversized illustrations.
- Color communicates state: cobalt for action, jade for safe/success, amber for review/warning, violet for active analysis.
- Trust is visible: show current work, progress, local-processing language, reversible actions, and exact success/failure outcomes.

## Tokens

| Token | Value | Use |
| --- | --- | --- |
| Cobalt | `#0D63FA` | Primary action, links, key metrics |
| Jade | `#30B35E` | Safe cleanup, success, privacy reassurance |
| Amber | `#F59E14` | Review required, non-blocking warning |
| Violet | `#8C59EB` | Scan/analysis activity |
| Canvas | `NSColor.windowBackgroundColor` | Main background in both modes |
| Sidebar | `NSColor.underPageBackgroundColor` | Native sidebar surface |
| Secondary surface | `NSColor.controlBackgroundColor` | Settings and content cards |
| Divider | `NSColor.separatorColor` | One-pixel structure |

Never hard-code light-only grays. Use semantic macOS colors so light, dark, and system modes remain equivalent.

## Layout and shape

- Sidebar: 230 pt ideal width; native selection treatment.
- Page: 54 pt horizontal padding; content width capped near 1180 pt.
- Section rhythm: 24–36 pt between major groups, 8–16 pt inside groups.
- Standard cards: 14 pt continuous corner radius.
- Floating live-activity card: 430 pt wide, 20 pt radius, `.regularMaterial`, 1 px low-opacity stroke, soft shadow (`radius 28`, `y 12`).
- Buttons: 46 pt minimum primary height; 10 pt continuous radius; avoid pill shapes unless the control is intrinsically compact.

## Typography

- Use SF Pro through SwiftUI system fonts.
- Hero value: 60 pt, bold, rounded design, numeric transition.
- Hero label: 38 pt, bold, rounded design.
- Page title: 34 pt, bold, rounded design.
- Body hierarchy: title3 → headline → body → subheadline → caption.
- File paths and changing counts: monospaced digits where useful; truncate paths in the middle.
- Uppercase micro-labels such as `CURRENT FILE`: caption2 bold with about 1.1 pt tracking.

## Motion and feedback

- Default transition: 220–240 ms ease-in-out.
- Use subtle move + opacity for floating activity cards.
- Use an indeterminate spinner for the active file and a determinate bar for aggregate progress.
- Use SF Symbol pulse only for ongoing analysis; do not animate decoration.
- Respect Reduce Motion and keep the UI operable throughout scanning.
- Fast operations may keep the status surface visible for roughly 700 ms to prevent a flash, but never add delay to genuinely long work.

## Live operations pattern

Every long operation should expose:

1. Stage name and privacy/reversibility reassurance.
2. Aggregate count and progress bar.
3. Current filename plus middle-truncated containing path.
4. For cleanup, up to four active files and three recent success/failure rows.
5. Exact completion summary, including partial failures.

## Accessibility

- Minimum interactive target around 44 × 44 pt where layout permits.
- Never rely on color alone; pair state colors with symbols and text.
- Keep progress containers and key actions addressable with stable accessibility identifiers.
- Use semantic labels such as “Moving [filename] to Trash”.
- Maintain readable contrast in both appearance modes and verify at increased text sizes.

## Prompt for another design agent

> Design a native macOS app using the **Quiet Precision — Premium Native macOS Utility** language. Use a 230 pt system sidebar, semantic macOS backgrounds, SF Pro and SF Symbols, generous editorial whitespace, 14 pt content-card corners, and restrained semantic accents: cobalt `#0D63FA` for action, jade `#30B35E` for success/safety, amber `#F59E14` for review, and violet `#8C59EB` for active analysis. Long operations must use a 430 pt floating `.regularMaterial` activity card with a 20 pt radius, subtle 1 px stroke and soft shadow, displaying stage, aggregate progress, current filename/path, and recent outcomes. Support light, dark, and follow-system appearances using semantic colors. Motion should be subtle 220–240 ms ease-in-out, respect Reduce Motion, and prioritize clarity, trust, reversibility, accessibility, and native macOS behavior over decoration.
