# LumaClean Product Requirements

## Product promise

LumaClean helps ordinary Mac owners understand what uses their storage and reclaim space safely. Every recommendation explains what the file is, why it is surfaced, and what happens if it is removed. Analysis stays on the Mac and removal is reversible through Trash.

## Audience and job to be done

- Primary: global Mac users who see a low-storage warning but do not understand System Data, caches, duplicates, or app leftovers.
- Secondary: creators and developers who accumulate large, old, or duplicate files.
- Core job: “Show me the largest safe opportunities, let me review them, and recover space without breaking my Mac.”

## Version 1 scope

1. Permission onboarding using the native folder picker.
2. Smart Scan of the explicitly selected directory.
3. Safe junk classification for cache, log, and temporary files.
4. Large and old file discovery.
5. Byte-accurate duplicate detection with a protected keeper.
6. App bundle discovery and review before uninstall.
7. Storage overview and scan statistics.
8. Selection, protection list, reveal in Finder, and move to Trash.
9. Cleanup history stored locally.
10. StoreKit 2 monthly, annual, and lifetime products; restore and manage purchases.
11. System, light, and dark appearance choices.
12. VoiceOver labels, keyboard access, Reduce Motion, English and Simplified Chinese.
13. In-app Privacy Policy, Terms of Use, Support, and App Store disclosure content.

## Safety rules

- Never scan a directory without a user gesture or a persisted security-scoped bookmark.
- Never request root privileges or Full Disk Access.
- Never auto-select personal documents, Downloads, app bundles, or old/large files.
- Duplicate groups always keep at least one item protected.
- Removal uses the system Trash API. Permanent deletion is not exposed in version 1.
- Scan and hash data are transient. Cleanup history contains totals and dates, not file paths.

## Monetization

- Free: unlimited scans and result inspection, Finder reveal, first 2 GB cleanup, then 500 MB per month.
- Pro monthly: USD 3.99 reference price.
- Pro annual: USD 19.99 reference price with a 7-day introductory trial.
- Lifetime: USD 39.99 reference price.
- StoreKit provides localized prices. Paywalls must show renewal terms, restore, manage-subscription, Privacy Policy, and Terms links.

## Success metrics

- Activation: folder access granted and first scan completed.
- Value: median reclaimable bytes found and first cleanup completion rate.
- Trust: cleanup cancellation rate, error rate, restore-from-Trash support contacts, and permission abandonment.
- Conversion: first-clean-to-paywall view, trial start, annual selection, refund rate, and renewal.
- Quality: crash-free sessions, scan accuracy on test fixtures, VoiceOver completion, and App Review acceptance.

