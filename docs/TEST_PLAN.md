# LumaClean Test Plan

## Release gate

A release is not complete because it compiles. It must pass automated unit and UI tests, a signed run on physical Mac hardware, destructive-action safety checks, both appearance modes, StoreKit purchase/restore scenarios, accessibility inspection, archive validation, and a final requirement audit.

## Automated tests

1. Scanner classification: safe cache/log/temp, large files, old files, exact duplicates, protected keeper, apps, and nonmatching files.
2. Scanner safety: a personal `.log` outside an explicit cache/log/temp directory is not marked safe.
3. Scanner progress and cancellation.
4. Cleanup: selected files move to system Trash; protected files remain.
5. Persistence: system/light/dark appearance, folder bookmark, protected list, quota, and history totals.
6. StoreKit: local product file contains all shipping IDs; Xcode IDE StoreKit test loads products, buys lifetime, and restores entitlement.
7. UI: fixture scan, navigation to every destination, system/light/dark switching, confirmation dialog, cleanup, success result, and history.

## Physical Mac matrix

| Area | Scenarios | Expected result |
| --- | --- | --- |
| Launch | Fresh install; relaunch | Window opens without crash; previous appearance and folder permission restore |
| Permission | Cancel picker; choose folder; forget access; stale bookmark | No scan without permission; understandable recovery path |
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

## Current execution status — July 18, 2026

- Core deterministic suite: 12 passed on a physical M1 Mac; evidence `TestEvidence/CoreTestsFinal.xcresult`.
- Full manual local-file flow: passed; evidence `docs/PHYSICAL_MAC_TEST_RESULTS.md`.
- XCTest UI suite: source is complete, but the runner is blocked by macOS automation authorization (`Timed out while enabling automation mode`). Enable Xcode/Terminal in the appropriate Developer Tools/Accessibility settings only with the Mac owner's approval, then rerun both UI tests.
- StoreKit transaction suite: local configuration identifiers pass; live transaction coverage remains pending a working Xcode StoreKit daemon or App Store sandbox products/account.
- Release archive signature/resources/entitlements: passed for `Archives/LumaClean-1.0.0-release-candidate-v2.xcarchive`.

## Evidence to retain

- Full `xcodebuild` logs and `.xcresult` bundles.
- Signed app and archive signature/entitlement output.
- Physical-Mac test log with OS, hardware, date, steps, and outcome.
- Light and dark screenshots at the same window size.
- Selected design reference and side-by-side visual QA image.
- `docs/design/design-qa.md` with final pass status.
