# LumaClean — App Store Metadata

## Identity

- App name: LumaClean
- Subtitle (EN): Clear space. Keep control.
- Subtitle (ZH-Hans): 释放空间，始终由你掌控
- Primary category: Utilities
- Secondary category: Productivity
- Bundle ID: `app.lumaclean.mac`
- SKU suggestion: `LUMACLEAN-MAC-001`
- Copyright: `© 2026 LumaClean Team`
- Age rating: 4+
- Price: Free with In-App Purchases

## English listing

### Promotional text

See what is using your Mac’s storage, understand every recommendation, and move selected files to Trash with confidence. Everything stays on your Mac.

### Description

LumaClean is the Mac cleaner that explains every byte.

Grant one-time access to Home and Applications, then get a clear, on-device view of safe caches, large and old files, byte-for-byte duplicates, and application bundles whenever you scan. Nothing is removed automatically. Personal files and apps always require review, every duplicate group keeps one protected copy, and cleanup uses the system Trash so items remain recoverable until you empty it.

WHY LUMACLEAN

• Private by design — filenames, paths, hashes, contents, and scan results never leave your Mac.
• Clear recommendations — every item includes a plain-language reason and safety level.
• Conservative cleanup — only recreatable files in explicit cache, log, or temporary folders are preselected.
• Exact duplicates — files are grouped by size and verified with SHA-256, with one copy protected.
• Native Mac experience — fast SwiftUI interface, keyboard support, VoiceOver labels, and light, dark, or system appearance.
• Reversible removal — selected items move to macOS Trash; LumaClean offers no permanent-delete action.

FREE AND PRO

Scanning and review are free. The free plan includes a first cleanup up to 2 GB, followed by a 500 MB monthly allowance. LumaClean Pro unlocks unlimited cleanup and all Pro features. Monthly, annual, and one-time options are shown with localized App Store pricing before purchase.

LumaClean works within the Mac App Store sandbox. It never asks for root access or Full Disk Access. You explicitly grant Home and Applications once through standard macOS panels, and you can revoke both permissions in Settings.

### Keywords

cleaner,disk,storage,duplicate,large files,cache,trash,space,uninstall,privacy

## Simplified Chinese listing

### Promotional text

看清 Mac 空间被什么占用，理解每一条建议，再放心地将所选文件移入废纸篓。所有分析都在本机完成。

### Description

LumaClean 是一款会解释每一个字节的 Mac 清理工具。

一次性授权个人文件夹和应用程序文件夹后，每次扫描都能在本机查看可安全清理的缓存、大文件、旧文件、逐字节一致的重复文件，以及应用程序包。应用不会自动删除任何内容；个人文件和应用始终需要你确认，每组重复文件都会保留一份，清理使用系统废纸篓，在你清空废纸篓前仍可恢复。

为什么选择 LumaClean

• 隐私优先：文件名、路径、哈希、内容和扫描结果都不会离开你的 Mac。
• 建议清楚：每个项目都显示易懂的推荐原因和安全级别。
• 保守清理：只有明确位于缓存、日志或临时目录中的可重建文件会被预选。
• 精确查重：先按大小分组，再用 SHA-256 验证，并自动保护一份副本。
• 原生 Mac 体验：SwiftUI 界面、键盘操作、旁白标签，以及浅色、深色或跟随系统外观。
• 可恢复：所选项目会移入 macOS 废纸篓；LumaClean 不提供永久删除功能。

免费版与 Pro

扫描和检查永久免费。免费版首次最多可清理 2 GB，之后每月提供 500 MB 清理额度。LumaClean Pro 解锁无限清理和全部 Pro 功能。购买前，App Store 会显示月度、年度和买断方案的本地化价格与准确条款。

LumaClean 遵循 Mac App Store 沙盒规则，不需要 root 权限或“完全磁盘访问权限”。个人文件夹和应用程序文件夹都由你通过 macOS 标准面板逐项授权，并可随时在设置中撤销。

### Keywords

清理,磁盘,存储,重复文件,大文件,缓存,废纸篓,释放空间,卸载,隐私

## URLs

- Privacy Policy: `https://lumaclean.app/privacy`
- Support: `https://lumaclean.app/support`
- Marketing: `https://lumaclean.app`
- Terms: `https://lumaclean.app/terms`

The files in `docs/legal/` are the canonical drafts. Replace the domain or contact identity before submission if `lumaclean.app` is not controlled by the publisher.

## In-App Purchase metadata

| Product ID | Type | Reference price | English display name | Simplified Chinese display name |
| --- | --- | ---: | --- | --- |
| `app.lumaclean.pro.monthly` | Auto-renewable, 1 month | US$3.99 | Pro Monthly | Pro 月度版 |
| `app.lumaclean.pro.annual` | Auto-renewable, 1 year; 7-day free intro | US$19.99 | Pro Annual | Pro 年度版 |
| `app.lumaclean.pro.lifetime` | Non-consumable | US$39.99 | Pro Lifetime | Pro 买断版 |

Subscription group name: `LumaClean Pro`. Annual is the recommended plan. All displayed prices must come from StoreKit, not hardcoded UI copy.

## App Privacy answers

- Data used to track you: No
- Data linked to you: No
- Data not linked to you: No
- Data collection: No data collected
- Tracking domains: None

Reconfirm these answers after every dependency or telemetry change. Apple processes purchase information independently; the app receives verified entitlements and does not collect that data. Software Updater sends only Mac App Store bundle identifiers to Apple’s iTunes Lookup API to retrieve public version metadata; it sends no filenames, paths, contents, hashes, or scan results.

## App Review notes

LumaClean is a sandboxed, on-device storage analysis utility. It never requests root access or Full Disk Access. On the first Smart Scan, grant the current user's Home folder and `/Applications` in the two macOS panels. The panels are pre-positioned to the exact requested locations. The app persists separate security-scoped bookmarks locally, and future scans start without another folder choice.

Smart Scan classifies temporary files, large and old files, exact duplicates, and app bundles. Only recreatable files inside explicit cache, log, or temporary directories are selected automatically. Personal files and applications require reviewer selection. Duplicate groups always keep one protected copy. “Move to Trash” calls the system Trash API and never permanently deletes data.

No login, analytics, external hardware, or file/scan-result upload is used. Software Updater sends only Mac App Store bundle identifiers to Apple’s iTunes Lookup API to retrieve public version metadata. Use the supplied sandbox review account to exercise monthly, annual, and lifetime products, or use Restore Purchases in Settings.

For a production-like review, run Smart Scan after granting Home and Applications. To avoid moving real reviewer data, inspect the results without selecting personal files or applications; any cleanup test should use a disposable cache file and confirm that it moves only to the system Trash.
