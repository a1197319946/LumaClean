# LumaClean

LumaClean is a native, sandboxed macOS storage cleaner built with SwiftUI and StoreKit 2. Smart Scan runs Cleanup, Security, Performance, Applications, and File Clutter in one integrated page flow. It scans only a folder selected through the macOS open panel, explains every recommendation, never preselects personal files or applications, and moves selected items to the system Trash.

New agents should read `docs/APP_HANDOFF.md` before changing the app. It documents the current product architecture, Smart Scan lifecycle, cleanup safety contract, UI constraints, localization rules, known limitations, and verification commands.

## Open and run

1. Open `LumaClean.xcodeproj` in Xcode 26 or newer.
2. Select the `LumaClean` scheme and `My Mac` destination.
3. Run the app and choose a disposable folder for the first scan.

The project is generated from `project.yml` with XcodeGen. After changing project settings, regenerate it with:

```sh
xcodegen generate
```

## Core regression tests

The command below runs all deterministic scanner, cleanup, quota, settings, history, and StoreKit-configuration tests on the physical Mac. The StoreKit transaction integration case is intentionally separated because it requires a working StoreKit test daemon or App Store sandbox environment.

```sh
xcodebuild \
  -project LumaClean.xcodeproj \
  -scheme LumaClean \
  -destination 'platform=macOS,arch=arm64' \
  test \
  -only-testing:LumaCleanTests \
  -skip-testing:LumaCleanTests/StoreAndSettingsTests/testStoreKitConfigurationLoadsAndLifetimeEntitlementRestores
```

## Localization

All in-app text is defined in `LumaClean/Localization/AppText.swift`. The default follows the macOS language, and Settings can switch between Simplified Chinese and English. Localization keys must be English camelCase and every key must include both languages. `Resources/*/InfoPlist.strings` is reserved only for macOS-owned permission prompts.

## Release archive

The verified local candidate is `Archives/LumaClean-1.0.0-release-candidate-v2.xcarchive`. It is a universal arm64/x86_64 archive signed with the available Apple Development identity. App Store upload still requires the publisher's App Store Connect products, Apple Distribution signing access, hosted legal URLs, and sandbox purchase validation.

## Product and release documentation

- `docs/APP_HANDOFF.md` — canonical development handoff and mandatory implementation rules.
- `docs/PRD.md` — product scope and monetization.
- `docs/COMPETITIVE_ANALYSIS.md` — App Store competitor and pricing analysis.
- `docs/design/design-qa.md` — Product Design reference comparison and theme QA.
- `docs/PHYSICAL_MAC_TEST_RESULTS.md` — physical-device evidence and known external blockers.
- `docs/APP_STORE_COMPLIANCE.md` — binary and App Store Connect compliance.
- `docs/APP_STORE_METADATA.md` — English and Simplified Chinese listing copy.
- `docs/RELEASE_CHECKLIST.md` — final release gates.
