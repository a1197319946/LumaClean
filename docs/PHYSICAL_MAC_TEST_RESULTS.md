# Physical Mac Test Results — July 18, 2026

## Environment

- Hardware: MacBook Air (M1, 8-core CPU, 8 GB memory).
- OS: macOS 26.5, build 25F71.
- Toolchain: Xcode 26.5 (17F42), Apple Swift 6.3.2.
- Shipping target: macOS 14.0 or newer.
- Final archive: `Archives/LumaClean-1.0.0-release-candidate-v2.xcarchive`.

## Automated core regression

Result: **12 passed, 0 failed, 0 skipped** on the physical arm64 Mac.

Evidence: `TestEvidence/CoreTestsFinal.xcresult`.

Covered behavior:

- Cache/log/temp safety classification.
- Personal `.log` outside cache/log/temp remains review-only.
- Large/old files, exact duplicates, protected duplicate keeper, and `.app` bundles.
- Byte-different equal-size files are not reported as duplicates.
- Scan progress reaches completion.
- Real `FileManager.trashItem` cleanup and protected-item refusal.
- System/light/dark persistence.
- Protected-list clear, history persistence/clear without paths, and free quota transition.
- Static StoreKit configuration includes all three shipping product identifiers.

## Manual full-flow test on physical hardware

| Flow | Evidence and result |
| --- | --- |
| Folder authorization | Passed. Native open panel selected `/tmp/LumaCleanManualFixture.4APF1q`; the app displayed the exact security-scoped folder. |
| Conservative scan | Passed. A 16 KB cache log was preselected; a 125.8 MB personal movie, 25 KB duplicate candidate, and `Demo.app` remained review-only. |
| Duplicate keeper | Passed. One identical file was protected and the other required review. |
| Finder reveal | Passed. The large movie was opened and selected in Finder. |
| Real cleanup | Passed. One cache log moved to system Trash; it disappeared from the source and was present in `~/.Trash`. |
| Cleanup confirmation/result | Passed. The app required confirmation and reported 1 item, 16 KB reclaimed, 0 failures. |
| Local history | Passed. History added the 16 KB / 1 item aggregate and exposed no file path. |
| Bookmark relaunch | Passed after a code fix. Relaunch restored the selected folder and automatically rescanned it. |
| Forget and cancel | Passed. Forget Access removed the root/bookmark; cancelling the next picker granted nothing. |
| Quota | Passed. The first cleanup allowance transitioned to the 500 MB monthly allowance in the fixture run. |
| Navigation/search | Passed. Overview, Smart Scan, Cleanup, Large Files, Duplicates, Apps, History, Pro, Settings, and search opened and reflected fixture data. |
| Appearance | Passed. Follow System, Light, and Dark changed immediately and persisted after relaunch. |
| Legal/support | Passed. Privacy Policy, Terms, and Support sheets opened in app in English/Simplified Chinese. |
| Paywall fallback | Passed. Missing App Store products displayed a retryable unavailable state without a crash. |
| Release launch | Passed. The exact archived universal Release application launched on the physical M1 Mac. |

## Release binary verification

- `codesign --verify --deep --strict`: passed.
- Architectures: x86_64 and arm64.
- Hardened runtime: present.
- Entitlements: App Sandbox, app-scoped bookmarks, and user-selected read/write only.
- No network, root, Full Disk Access, helper, or permanent-delete entitlement.
- Privacy manifest: present and valid; no collected data or tracking.
- App icon, asset catalog, English info strings, Simplified Chinese strings: present.
- StoreKit development configuration: intentionally absent from the shipping resources.
- Version/category/export: 1.0.0 (1), Utilities, no non-exempt encryption.

## External test blockers — not represented as passes

1. The XCTest UI runner could not initialize because macOS timed out while enabling automation mode. The captured failure is `Timed out while enabling automation mode` in `DerivedDataSigned/Logs/Test/Test-LumaClean-2026.07.18_12-35-25-+0800.xcresult`. System Accessibility/Developer Tools security settings were inspected but not changed without explicit user authorization. Equivalent primary flows were executed manually on the same physical Mac.
2. The StoreKit transaction integration test returned no local products in Xcode 26.5 (`Product.products` returned `[]`). The static configuration passed, but monthly/annual/lifetime purchase, cancellation, renewal, refund, and restore still require App Store Connect products plus a sandbox account or a repaired StoreKit test environment.
3. A native-speaker localization review and a dedicated VoiceOver session remain release gates.

No open P0/P1 scanner, selection, cleanup, appearance, persistence, privacy, or packaging defect was found. App Store submission is still blocked by the publisher/account items above and in `RELEASE_CHECKLIST.md`.

