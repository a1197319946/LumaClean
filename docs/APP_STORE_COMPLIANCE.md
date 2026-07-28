# App Store Compliance Checklist

## Implemented in the project

- Native macOS application target built with Xcode tooling.
- App Sandbox with user-selected read/write access only.
- No root escalation, setuid helper, kernel extension, downloaded code, or third-party installer.
- Separate security-scoped bookmarks for persisted Home and Applications access.
- StoreKit 2 products, entitlement refresh, restore purchases, and manage subscriptions link.
- Privacy policy and terms available from Settings and the paywall.
- No account system, advertising SDK, tracking, analytics, or remote file upload.
- Outgoing network access is used only by Software Updater to send Mac App Store bundle identifiers
  to Apple’s iTunes Lookup API for public version metadata. No filename, path, file content, hash,
  scan result, or cleanup history is sent.
- Privacy manifest included and App Store privacy answer drafted as “Data Not Collected.” Required-reason declarations cover UserDefaults (`CA92.1`), file timestamps (`3B52.1`, `DDA9.1`), and disk space (`85F4.1`).
- Move-to-Trash safety model; no permanent deletion.
- Accessibility labels, keyboard actions, Reduce Motion-aware transitions, and appearance controls.
- Export compliance set to no non-exempt encryption.
- Utilities category, version 1.0.0 (build 1), draft copyright, and localized Desktop/Documents/Downloads purpose strings.
- Shipping resources exclude the local `Products.storekit` development configuration.

## Verified release candidate

`Archives/LumaClean-1.0.0-release-candidate-v2.xcarchive` was archived and launched on an M1 Mac. Strict signature verification passed. The binary is universal arm64/x86_64, uses the hardened runtime, contains the privacy manifest and both localizations, and has only these entitlements:

- `com.apple.security.app-sandbox`
- `com.apple.security.files.bookmarks.app-scope`
- `com.apple.security.files.user-selected.read-write`

That historical archive predates the current Software Updater entitlement. The current project also
uses `com.apple.security.network.client`; rebuild and reverify the release archive before submission.
The archive currently uses the available Apple Development certificate. App Store distribution/export
must be repeated with the publisher's Apple Distribution/App Store provisioning access.

## App Store Connect work requiring the developer account

- Register the final bundle identifier and create the Mac App Store distribution profile.
- Create IAP products matching the identifiers in `Products.storekit` and localize their display names/descriptions.
- Host `docs/legal/privacy.html`, `terms.html`, and `support.html` on a public HTTPS domain; replace placeholder business/contact details.
- Complete pricing/tax/banking agreements and subscription review metadata.
- Upload final localized screenshots, 1024×1024 icon, description, keywords, support URL, marketing URL, and review notes.
- Answer App Privacy as no data collected only if the shipping binary still contains no analytics, support uploader, or third-party SDK that collects data.
- Complete age rating, content rights, export compliance, trader status, and regional regulatory disclosures in App Store Connect.
- Explain the one-time Home and Applications grant flow to App Review and that no Full Disk Access is required.
- Replace the draft `© 2026 LumaClean Team` identity if the publisher's legal name differs.
- Run sandbox purchase, cancellation, renewal, refund/revocation, and restore tests after App Store Connect products are available.

## Review notes draft

LumaClean is a sandboxed, on-device storage analysis utility. On first Smart Scan, macOS asks the reviewer to grant the current user's Home folder and `/Applications`; the panels are pre-positioned to those exact locations. LumaClean stores separate security-scoped bookmarks locally, so later scans start without another folder choice. Smart Scan classifies temporary files, large/old files, duplicates, and app bundles. “Move to Trash” uses `FileManager.trashItem`; it never permanently deletes data. No login, Full Disk Access, or external hardware is required. Software Updater sends only Mac App Store bundle identifiers to Apple’s iTunes Lookup API for public version metadata; no file or scan data is uploaded. StoreKit products can be exercised with the review account or restored from Settings.
