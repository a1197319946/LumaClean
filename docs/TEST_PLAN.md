# LumaClean Test Plan

## Release gate

A release is not complete because it compiles. It must pass automated unit and UI tests, a signed run on physical Mac hardware, destructive-action safety checks, both appearance modes, StoreKit purchase/restore scenarios, accessibility inspection, archive validation, and a final requirement audit.

## Automated tests

1. Scanner classification: safe cache/log/temp, large files, old files, exact duplicates, protected keeper, apps, and nonmatching files.
2. Scanner safety: a personal `.log` outside an explicit cache/log/temp directory is not marked safe.
3. Scanner progress and cancellation.
4. Cleanup: selected files move to system Trash; protected files remain.
5. Persistence: system/light/dark appearance, independent Home/Applications bookmarks, partial permission recovery, protected list, quota, and history totals.
6. StoreKit: local product file contains all shipping IDs; Xcode IDE StoreKit test loads products, buys lifetime, and restores entitlement.
7. UI: fixture scan, navigation to every destination, system/light/dark switching, confirmation dialog, cleanup, success result, and history.

## Physical Mac matrix

| Area | Scenarios | Expected result |
| --- | --- | --- |
| Launch | Fresh install; relaunch | Window opens without crash; previous appearance and folder permission restore |
| Permission | Cancel either picker; grant Home and Applications; relaunch; forget access; stale bookmark | Partial grants remain visible; both grants restore; no repeated picker during ordinary scans |
| Scan | Cache, personal log, 100 MB sparse file, old file, duplicate pair, `.app` bundle | Counts and categories match fixture; only cache is preselected |
| Duplicate safety | Two and three identical files | One newest copy is protected in every group |
| Cleanup | Confirm; cancel; move selected file; missing file; protected file | No action on cancel; system Trash used; failures reported; protected file remains |
| Quota | Within free allowance; over allowance; Pro | Correct cleanup or paywall behavior |
| Store | Product load; cancel purchase; monthly; annual trial; lifetime; restore | Localized price and terms; entitlement only after verified transaction |
| Appearance | Follow System, Light, Dark; relaunch each | Correct theme immediately and after relaunch; readable contrast |
| Navigation | All sidebar destinations and settings links | No dead controls or empty accidental routes |
| Accessibility | Keyboard-only; VoiceOver; Reduce Motion; 200% text where supported | Focus visible; labels meaningful; no required motion |
| Privacy | Offline scan; packet observation; local history inspection | No upload; history contains no file paths |
| Packaging | Signed Debug, signed Release archive, entitlements, privacy manifest | Valid signature; sandbox present; no unexpected network/root entitlement |

## StoreKit environment note

On Xcode 26.5, `SKTestSession` invoked through command-line `xcodebuild test` can fail with `SKInternalErrorDomain Code=3` because the CLI does not synchronize the local StoreKit configuration with `storekitd`. Run the transaction test from the Xcode IDE (`Product > Test`) or validate through a sandbox account on the physical Mac. Static configuration tests remain part of CLI CI.

## Current execution status — July 27, 2026

- Core deterministic suite: 35 executed, 35 passed, 0 failed. The complete XCTest bundle reported
  37 executed, 36 passed, one opt-in real-Home benchmark skipped, and 0 failed. StoreKit emitted
  `SKInternalErrorDomain Code=3`, so live transaction behavior remains a separate
  environment-dependent gate even though its static configuration assertions passed.
- Performance fixtures on the physical M1 Mac: cleanup 600 files in 0.113 seconds; full five-module
  scan in 0.195 seconds; space map 800 files in 0.128 seconds.
- Full manual local-file flow: passed; evidence `docs/PHYSICAL_MAC_TEST_RESULTS.md`.
- XCTest UI suite: navigation coverage includes software updater and extension manager; retain
  `app.windows.firstMatch` as the launch readiness assertion because a
  SwiftUI `NavigationSplitView` container identifier is not exposed as a window accessibility node.
  Smart Scan asserts both the engine-reported fixture duration and the end-to-end result UI remain
  under 8 seconds; the test gives the app a short no-polling window so repeated accessibility-tree
  snapshots do not become the dominant workload. The fixture uses an isolated UserDefaults suite.
  The July 27 signed rerun stopped before tests because macOS timed out while enabling automation
  mode; earlier focused reruns also remained at `waiting for workers to materialize`. Record either
  environment failure separately from an application test failure.
- StoreKit transaction suite: local configuration identifiers pass; live transaction coverage remains pending a working Xcode StoreKit daemon or App Store sandbox products/account.
- Current Release configuration: universal arm64/x86_64 build, strict signature check, privacy
  manifest, asset catalog, English/Simplified Chinese resources, and expected sandbox/network
  entitlements passed. The older archive remains historical evidence; create a new Apple
  Distribution archive before submission.

Time results are invalid unless the same run also records coverage. The opt-in real-Home benchmark
must run in the actual application process after Home and Applications bookmarks are granted; an
XCTest host without those bookmarks is not valid evidence. It must also fail when it finds fewer
than 10 items or less than 1 GB, preventing a sandbox-container scan from being reported as a
performance pass. CleanMyMac comparison targets and measured baselines are maintained in
`docs/CLEANMYMAC_COMPARISON.md`.

## Evidence to retain

- Full `xcodebuild` logs and `.xcresult` bundles.
- Signed app and archive signature/entitlement output.
- Physical-Mac test log with OS, hardware, date, steps, and outcome.
- Light and dark screenshots at the same window size.
- Selected design reference and side-by-side visual QA image.
- `docs/design/design-qa.md` with final pass status.
