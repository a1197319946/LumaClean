# Physical Mac Test Results — July 26, 2026

## Environment

- Hardware: MacBook Air (M1, 8-core CPU, 8 GB memory).
- OS: macOS 26.5, build 25F71.
- Toolchain: Xcode 26.5 (17F42), Apple Swift 6.3.2.
- Shipping target: macOS 12.0 or newer; macOS 12.7.4 still requires final VM or physical-device verification.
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
- Outgoing network is enabled only for Mac App Store version lookup. There is no incoming network,
  root, Full Disk Access, helper, or permanent-delete entitlement.
- Privacy manifest: present and valid; no collected data or tracking.
- App icon, asset catalog, English info strings, Simplified Chinese strings: present.
- StoreKit development configuration: intentionally absent from the shipping resources.
- Version/category/export: 1.0.0 (1), Utilities, no non-exempt encryption.

## External test blockers — not represented as passes

1. The XCTest UI runner could not initialize because macOS timed out while enabling automation mode. The captured failure is `Timed out while enabling automation mode` in `DerivedDataSigned/Logs/Test/Test-LumaClean-2026.07.18_12-35-25-+0800.xcresult`. System Accessibility/Developer Tools security settings were inspected but not changed without explicit user authorization. Equivalent primary flows were executed manually on the same physical Mac.
2. The StoreKit transaction integration test returned no local products in Xcode 26.5 (`Product.products` returned `[]`). The static configuration passed, but monthly/annual/lifetime purchase, cancellation, renewal, refund, and restore still require App Store Connect products plus a sandbox account or a repaired StoreKit test environment.
3. A native-speaker localization review and a dedicated VoiceOver session remain release gates.

## July 26 scan and performance regression

- The current Release configuration built successfully as a universal `x86_64 arm64` app. Strict
  signature verification passed; the development-signed local build contains App Sandbox,
  app-scoped bookmarks, user-selected read/write, outgoing network, and development
  `get-task-allow`. Re-archive with Apple Distribution before submission.
- 32 deterministic unit tests executed: 31 passed, one opt-in real-Home benchmark skipped because no
  Home folder security-scoped permission was granted to the test host, 0 failed.
- Cleanup fixture: 600 cache files plus Xcode, WeChat and npm aggregates, 0.143 seconds.
- Full Smart Scan fixture: all five modules, duplicate verification, nested app and five background
  agents, 0.233 seconds.
- Smart Scan UI fixture after removing continuous pulse/spinner and per-module page animations:
  8 files, 7 recommendations, 0.858 seconds of engine time; four selected cache items moved to
  system Trash, 0 failures.
- Space Map fixture: eight top-level directories and 800 files, 0.149 seconds.
- Menu bar companion idle benchmark: 15 one-second CPU samples averaged 0.41%, peaked at 1.8%,
  and used approximately 111–115 MB RSS.
- The real-Home benchmark now rejects fewer than 10 items or less than 1 GB before evaluating time,
  so a fast sandbox-container result cannot pass.
- CleanMyMac read-only comparison: cleanup 35.9 seconds/54.9 GB; startup-performance 18.4 seconds;
  applications 81.7 seconds/57 apps; Space Lens 91.1 seconds. Full details and safety differences are
  in `docs/CLEANMYMAC_COMPARISON.md`.

No open P0/P1 deterministic scanner, selection, cleanup, localization, or permission-boundary defect
was found. Real-Home LumaClean timings remain a release gate and require explicit folder authorization.

## July 27 system-scan authorization regression

- Replaced the single arbitrary-folder bookmark with independent, exact Home and `/Applications`
  security-scoped bookmarks. Partial authorization, restore, rejection of unrelated folders, and
  combined application discovery have deterministic coverage.
- 35 core deterministic tests executed after regeneration: 35 passed, 0 failed. The complete
  XCTest bundle reported 37 tests, 36 passed, one opt-in real-Home benchmark skipped, and 0 failed.
  The StoreKit test emitted the known daemon `Code=3`, so it does not close the live-transaction
  gate. The cleanup fixture completed in 0.113 seconds, the full five-module fixture in
  0.195 seconds, and Space Map in 0.128 seconds.
- Dynamic Smart Scan regression coverage now verifies that WeChat/DingTalk caches, Chrome/Edge
  cache roots and browser extensions remain consistent with Cleanup Center. Startup coverage also
  verifies that an authorized `/Applications` app can be resolved from a configured legacy login
  item without guessing from the installed-app list.
- Space Map now activates the same Home security-scoped bookmark for measurement and Trash moves;
  an explicitly chosen alternative folder keeps its own scope for drill-down and back navigation.
- The latest Debug build launched and exposed separate “Home Folder” and “Applications Folder”
  states in Settings. Both were initially ungranted on this build, confirming that no sandbox
  container result was being presented as a real Home scan.
- Attempts to run the real-Home benchmark inside the XCTest application host were rejected as
  evidence: that host did not own the required security-scoped bookmarks. Final product timings
  must be captured in the actual LumaClean process after the two one-time macOS grants.
- The latest signed UI-test attempt stopped before launch with `Timed out while enabling automation
  mode`; result bundle:
  `DerivedData/LumaClean-cynvdjjoewsvemeyfspsvfrbylok/Logs/Test/Test-LumaClean-2026.07.27_08-34-23-+0800.xcresult`.

## July 28 full-module CleanMyMac alignment

- Final arm64 Release Smart Scan completed in 40.555 seconds and indexed 620,725 files. The scan
  remained responsive, showed inline progress, and completed all five real module implementations:
  Cleanup 559 / 77.94 GB, Security 30 / 7.53 GB, Startup 8 / 1.35 GB, Applications 57 / 47.7 GB,
  and Organizer 281 / 11.16 GB. The low-risk default selection was 192 items / 16.15 GB.
- Quitting and relaunching the exact Release app preserved all five module totals, including all
  57 application entries. Category-plus-path deduplication fixed the previous restart regression
  that reduced the application result to 55.
- Opening Organizer from the completed Smart Scan now imports the shared result instead of showing
  an empty local state. The four review cards showed 20 reclaimable duplicate items / 334.5 MB,
  210 similar images / 341.2 MB, 26 large files / 9.82 GB, and 11 old files / 331.5 MB. Protected
  duplicate/reference items explain why the module total is larger than reclaimable card counts.
- Standalone physical-Mac timings captured during the same optimization cycle: Cleanup 17.9 seconds,
  Security 2.7 seconds, Startup 0.4 seconds, Applications 5.4 seconds, Organizer 12.7 seconds,
  Updater 3.7 seconds, Extensions 0.2 seconds, and Space Map 28.7 seconds. CleanMyMac reference
  timings were Cleanup 30.0 seconds, Startup 18.4 seconds, Applications 81.7 seconds, and Space
  Lens 91.1 seconds; coverage and safety differences are documented in
  `docs/CLEANMYMAC_COMPARISON.md`.
- Application comparison matched CleanMyMac's 7 unused applications (approximately 4.78 GB versus
  4.7 GB). LumaClean intentionally reported only one explicitly attributable leftover (171.2 MB)
  instead of CleanMyMac's 6.1 GB because generic current-vendor data cannot be labeled safe leftover
  without reliable uninstall history.
- The final deterministic bundle executed 46 tests with 0 failures and one opt-in read-only real-Home
  benchmark skipped. This includes cleanup-to-Trash, protected paths, five-module order/coverage,
  protected-container sizing fallback, category-scoped deduplication, application/extension scope,
  localization camelCase and bilingual completeness, StoreKit configuration, and menu metrics.
- Xcode's normal macOS test runner remained blocked in `waiting for workers to materialize` after
  its earlier UI automation-mode timeout. The same freshly built signed `LumaCleanTests.xctest`
  bundle was therefore executed directly with `xcrun xctest`; all deterministic tests passed.
  The UI-runner environment issue remains external and should not be recorded as a UI-test pass.
