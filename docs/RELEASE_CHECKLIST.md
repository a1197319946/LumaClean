# Release Checklist

## Product and safety

- [x] All local-file PRD features work on physical Mac hardware.
- [x] Safe auto-selection is limited to recreatable cache/log/temp folders.
- [x] Personal files, applications, and nonkeeper duplicates require review.
- [x] Every duplicate group protects one copy.
- [x] Cleanup uses Trash and failure states identify what was not moved.
- [ ] Free quota passes; monthly/annual/lifetime transactions and restore still require StoreKit sandbox validation.

## Design and accessibility

- [x] Follow System, Light, and Dark persist across relaunch.
- [x] Light and dark visual QA pass at 1087×768 and the app's minimum 1080×720 target.
- [ ] AX labels, keyboard paths, Reduce Motion, and empty/loading/error states were inspected; complete a dedicated VoiceOver session before submission.
- [ ] English and Simplified Chinese UI and legal content have been reviewed by native speakers.

## App Store

- [ ] Publisher controls the final privacy, support, terms, and marketing HTTPS URLs.
- [ ] Legal entity, support email, copyright, and domain are final.
- [ ] Bundle ID and all three IAP products exist in App Store Connect.
- [ ] Agreements, tax, banking, pricing, intro offer, and subscription review screenshots are complete.
- [ ] Privacy answers match the final binary and privacy manifest.
- [ ] Age rating, export compliance, trader status, content rights, and regional requirements are complete.
- [ ] Final screenshots and localized metadata are uploaded.
- [ ] App Review notes and a working sandbox review account are supplied.

## Engineering release gate

- [x] Twelve deterministic unit/integration tests pass on My Mac.
- [ ] XCTest UI runner is blocked by macOS automation authorization; equivalent primary paths passed manually.
- [ ] StoreKit IDE or sandbox purchase and restore tests pass.
- [x] Release archive succeeds with the available Apple Development signing identity.
- [x] `codesign --verify --deep --strict` passes.
- [x] Entitlements contain sandbox, app-scoped bookmark, and user-selected read/write only; no root helper or unexpected network entitlement.
- [x] Privacy manifest is present under `Contents/Resources` and validates.
- [x] Requirement audit has no open code-level P0/P1 issue; external submission blockers are documented.

## Current submission blockers

- Publisher-owned HTTPS legal/support domain and final legal/contact identity.
- App Store Connect app, IAP products, subscription group, pricing/trial, agreements, tax, and banking.
- Apple Distribution/App Store export and upload access.
- Sandbox purchase/restore/revocation coverage and App Review account.
- Clean localized App Store screenshots without testing overlays.
- Native-speaker and dedicated VoiceOver review.
