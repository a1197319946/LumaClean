# LumaClean Mac App Store 中文提交资料

版本：`1.0.0 (1)`  
语言：简体中文 `zh-Hans`  
状态：资料与视觉资产已准备；必须先完成 `SUBMISSION_READINESS.md` 中的 P0 项，才可上传审核。

## 1. App 基本信息

| 字段 | 建议值 |
| --- | --- |
| App 名称 | `LumaClean` |
| 副标题 | `智能扫描与存储空间管理` |
| Bundle ID | `app.lumaclean.mac` |
| SKU | `LUMACLEAN-MAC-001` |
| 主分类 | 工具 |
| 次分类 | 效率 |
| 版本 / 构建号 | `1.0.0 / 1` |
| 最低系统 | macOS 12.0（包含 macOS 12.7.4） |
| 价格 | 免费，包含 App 内购买 |
| 年龄分级 | 按问卷选择最低适用分级；产品不包含用户生成内容、暴力、博彩或成人内容 |
| 版权 | `© 2026 [发布者法定名称]` |

名称、副标题、宣传文本、描述和关键词的可复制版本位于 `metadata.zh-Hans.json`。提交前应使用最终二进制再次核对所有功能表述。

## 2. 商店文案

### App 名称

`LumaClean`

### 副标题

`智能扫描与存储空间管理`

### 宣传文本

一次智能扫描，统一查看缓存、安全提示、启动项、应用与文件占用。所有分析都在 Mac 本机完成；个人文件和应用始终由你确认，所选内容只会移入系统废纸篓。

### 关键词

`磁盘,重复文件,大文件,旧文件,缓存,卸载,废纸篓,隐私,启动项`

关键词不重复 App 名称与副标题中的核心词，使用英文半角逗号，不加空格。

### 完整描述

以 `metadata.zh-Hans.json` 中的 `description` 为准。文案定位遵循三条原则：

1. 主卖点是“一次智能扫描 + 用户始终确认”，而不是夸大清理能力。
2. “安全检查”明确是本机风险提示，不描述为杀毒软件。
3. 只承诺移入系统废纸篓，不使用“彻底删除”“一键永久清除”等说法。

### 1.0 首发说明

首个版本通常不显示“此版本的新功能”，但已准备以下备用文本：

> LumaClean 首次发布：通过一次智能扫描集中查看清理、安全、性能、应用与文件整理建议；支持中英文、系统废纸篓清理和本机隐私保护。

## 3. 产品页视觉资产

Mac 截图统一为 `2880 × 1800` PNG、16:10、无 Alpha。建议按以下顺序上传：

| 顺序 | 文件 | 核心信息 |
| --- | --- | --- |
| 1 | `previews/01-smart-scan.png` | 一次扫描覆盖五个核心模块 |
| 2 | `previews/02-cleanup-confidence.png` | 风险分级、低风险预选、移入废纸篓 |
| 3 | `previews/03-overview.png` | 概览只汇总结果，不复制扫描流程 |
| 4 | `previews/04-applications.png` | 应用检查与逐项确认 |
| 5 | `previews/05-language-settings.png` | 中英文、外观与菜单栏助手 |

图标：

- 商店源图：`../icon/LumaClean-AppIcon-1024.png`
- 生成原图：`../icon/LumaClean-AppIcon-Source.png`
- 旧图标备份：`../icon/previous-app-icon-1024.png`
- 设计说明与生成提示词：`../icon/icon-generation-prompt.md`

App 预览视频不是首发必需项。建议首版先使用 5 张高质量静态截图，等功能与审核路径稳定后，再制作 15–30 秒的静音可读视频。

## 4. App 内购买

订阅组显示名：`LumaClean Pro`

| 产品 ID | 类型 | 中文显示名 | 中文描述 | 参考价格 |
| --- | --- | --- | --- | ---: |
| `app.lumaclean.pro.monthly` | 自动续期，1 个月 | `LumaClean Pro 月度版` | `按月解锁无限清理与全部 Pro 功能。` | US$3.99 |
| `app.lumaclean.pro.annual` | 自动续期，1 年 | `LumaClean Pro 年度版` | `按年解锁全部 Pro 功能，含 7 天免费试用。` | US$19.99 |
| `app.lumaclean.pro.lifetime` | 非消耗型 | `LumaClean Pro 买断版` | `一次购买，长期解锁当前版本的全部 Pro 功能。` | US$39.99 |

年度版建议作为默认推荐方案。所有价格必须来自 StoreKit，不得在 App 内写死。买断描述不承诺永久维护、永久兼容或所有未来服务。

提交订阅时还需：

- 为月度与年度产品上传订阅审核截图。
- 配置订阅组、可用地区、价格等级与年度 7 天介绍优惠。
- 填写隐私政策 URL 与服务条款 URL。
- 在沙盒中验证购买、续期、取消、退款/撤销与恢复购买。

## 5. URL 与联系信息

以下 URL 只有在发布者确实控制域名且公网 HTTPS 可访问时才可提交：

| 用途 | 建议 URL |
| --- | --- |
| 隐私政策 | `https://lumaclean.app/privacy` |
| 技术支持 | `https://lumaclean.app/support` |
| 营销网站 | `https://lumaclean.app` |
| 服务条款 | `https://lumaclean.app/terms` |

发布前替换：

- `[发布者法定名称]`
- 支持邮箱、隐私邮箱与法务邮箱
- App Store Connect 中的联系人姓名、电话、邮箱
- 若不控制 `lumaclean.app`，则替换全部域名与 App 内链接

中文法律与支持文案草稿位于 `legal/`。它们需要发布者或法律顾问确认，不能替代正式法律意见。

## 6. App 隐私

在最终二进制仍无分析、广告、跟踪、崩溃上传、云端扫描或第三方采集 SDK 的前提下，建议回答：

- 用于跟踪你的数据：否
- 与你关联的数据：无
- 不与你关联的数据：无
- 数据收集：不收集数据
- 跟踪域名：无

Apple 独立处理 App Store 购买。App 仅接收用于解锁权益的 StoreKit 验证结果时，不把购买信息声明为由 LumaClean 收集。软件更新页只向 Apple iTunes Lookup API 发送所选目录内 Mac App Store 应用的 bundle identifier，以查询公开版本信息；不发送文件名、路径、内容、哈希或扫描结果。任何后续新增的遥测、在线客服上传、其他更新服务或第三方 SDK 都必须重新评估隐私表单与隐私清单。

## 7. 出口合规、内容权利和地区信息

- 工程已设置 `ITSAppUsesNonExemptEncryption = false`。
- App 不实现自有或非豁免加密功能；HTTPS/StoreKit 等系统加密按 Apple 问卷如实回答。
- App 不包含需要额外授权的第三方媒体内容。
- 年龄分级问卷预计得到最低适用分级，但以 App Store Connect 实际问卷为准。
- 由发布者完成经营者身份、欧盟 DSA、韩国/中国等地区信息以及税务和银行协议。

## 8. App Review 审核备注

以下内容只应在 P0 授权问题修复并由最终构建验证后提交：

```text
LumaClean 是一款沙盒化、本机运行的 macOS 存储分析工具，无需登录或外部硬件。

测试步骤：
1. 启动 App，打开“智能扫描”。
2. 点击“选择文件夹并扫描”，通过标准 macOS 文件夹选择器选择一个可写测试文件夹。
3. 智能扫描会依次显示清理、安全、性能优化、应用程序和文件整理五个模块。
4. 只有测试文件夹中明确属于缓存、日志或临时目录的可重建项目可以被预选。个人文件、应用、启动项和相似图片需要审核员逐项选择；每组重复文件都会保护一份副本。
5. 点击“处理所选项目”并确认后，LumaClean 使用 macOS 系统废纸篓 API，不会永久删除内容。

建议测试文件夹：
- Library/Caches/review.log
- 两个内容相同且大于 4 KB 的文件
- 一个大于 100 MB 的文件
- 一个示例 .app 包

App 不包含分析、广告、跟踪或文件/扫描结果上传。软件更新页只向 Apple iTunes Lookup API 发送 Mac App Store 应用的 bundle identifier，用于查询公开版本信息。购买由 StoreKit 2 处理，可在“设置”中恢复购买。
```

不要在当前构建上直接使用“只访问用户选择的文件夹”或“不需要完全磁盘访问”的审核表述；`SUBMISSION_READINESS.md` 已记录与此相冲突的实现。

## 9. App Store Connect 填写顺序

1. 创建 App 记录并绑定 `app.lumaclean.mac`。
2. 填写 App 信息、分类、年龄分级、内容权利和加密合规。
3. 创建订阅组及三个 IAP 产品，完成价格、地区、本地化和审核截图。
4. 上传通过 Apple Distribution 签名的最终构建。
5. 填写 `zh-Hans` 产品页文案并按顺序上传 5 张截图。
6. 填写隐私问卷、URL、联系信息和审核备注。
7. 关联本次版本所需的 IAP，完成沙盒测试。
8. 选择手动发布，提交审核；审核通过后再决定发布时间。

## 10. 官方规格参考

- [App 截图规格](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
- [上传 App 预览与截图](https://developer.apple.com/help/app-store-connect/manage-app-information/upload-app-previews-and-screenshots)
- [App 信息字段](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information)
- [平台版本信息字段](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)
- [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- [App Store 产品页](https://developer.apple.com/app-store/product-page/)
