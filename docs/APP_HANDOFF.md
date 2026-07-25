# LumaClean 开发交接说明

> 最后更新：2026-07-25  
> 目标读者：接手本项目的开发 agent、工程师和测试人员

## 1. 产品定位

LumaClean 是原生 SwiftUI macOS 存储分析与清理工具。产品遵循三个底线：

1. 只分析用户通过 macOS 标准文件夹选择器明确授权的目录。
2. 不自动删除内容；清理前必须展示原因、风险和可回收空间。
3. 清理只移动到系统废纸篓，不提供永久删除。

当前 UI 方向是「Quiet Precision」：浅色磨砂背景、克制的蓝紫强调色、大圆角信息卡、清晰的层级和较少的装饰。后续开发应保持这套视觉语言，不得为了模仿竞品改成 CleanMyMac 的品牌、插画、图标或动效。

## 2. 当前信息架构

侧边栏与 `AppSection` 一致：

- 概览：只展示被动的磁盘健康、最近扫描结果、清理活动与快捷入口，不再承担扫描入口，避免和智能扫描重复。
- 智能扫描：一次运行清理、安全、性能、应用和文件杂乱五个模块。
- 清理中心：缓存、日志、安装包、构建数据、邮件附件等。
- 安全：隔离下载、浏览器扩展与本机隐私数据的保守检查。
- 启动项：登录项与用户级 LaunchAgent 检查。
- 应用：应用版本、来源、体积和疑似残留文件。
- 文件整理：大文件、旧文件、精确重复文件、相似图片。
- 空间地图：目录占用钻取与选中项清理。
- 云存储：检测本机同步目录；当前只分析已下载到本机且位于授权根目录内的内容。
- 工具：常用维护入口和系统设置入口。
- 活动：只保存扫描/清理汇总，不保存文件名和路径。
- 设置：语言、外观、文件夹权限、保护列表、购买和法律文档。

## 3. 智能扫描行为

`FileScanService` 对授权目录只做一次基础索引，再按固定顺序发布模块事件：

```text
Cleanup → Security → Performance → Applications → File Clutter
```

扫描期间：

- 当前模块以页面内的大卡片展开，实时显示文件和目录。
- 其余四个模块始终在同一页面可见。
- 加载状态属于页面内容，不允许恢复为弹窗或遮罩卡片。
- 每个模块完成后立即显示结果；用户可以随时安全停止。

结果阶段：

- 清理模块可预选严格限定的低风险、可重建内容。
- 安全、启动项、应用、个人文件、相似图片必须由用户检查。
- 精确重复文件以大小预分组并用 SHA-256 验证，每组至少保护一份。
- 相似图片用 Vision 在本机聚类，最佳参考图自动保护，其他图片仅建议检查。
- 应用残留只有在明确授权根目录内、匹配已知应用标识且达到阈值时才展示。

主要文件：

- `LumaClean/Services/FileScanService.swift`：索引、分类、五模块事件、重复文件。
- `LumaClean/Services/SimilarImageAnalysisService.swift`：Vision 相似图分析。
- `LumaClean/ViewModels/ScanViewModel.swift`：扫描状态、选择、清理和历史协调。
- `LumaClean/Views/SmartScanView.swift`：智能扫描页面和模块状态 UI。
- `LumaClean/Models/ScanModels.swift`：分类、模块、项目、进度与结果模型。

## 4. 文件安全契约

任何后续功能都必须满足：

- 目标必须与用户授权根目录相同，或是其真实后代路径。
- 不跟随或清理逃逸出授权目录的符号链接。
- 不处理 macOS 受保护路径、运行时管理数据和不明确的系统内容。
- Mac App Store 应用不由 LumaClean 直接移除，应引导用户使用访达或启动台。
- 登录项、后台服务、Docker 数据和 Time Machine 本地快照默认只展示说明或入口。
- 个人文件、应用包、应用残留、旧文件、大文件、隔离下载和相似图片不得自动选择。
- 每组重复文件/相似图片至少保留一个受保护项目。
- 只能调用系统废纸篓 API，不新增 `removeItem` 式永久删除路径。
- 测试清理只能使用专门创建的临时夹具，禁止拿用户真实目录做破坏性测试。

安全实现位于：

- `LumaClean/Services/CleanupPathPolicy.swift`
- `LumaClean/Services/CleanupService.swift`
- `LumaClean/Services/PermissionStore.swift`
- `LumaClean/Services/SettingsStore.swift`

## 5. 多语言开发规则

应用内所有可见文本只维护在：

`LumaClean/Localization/AppText.swift`

当前语言：

- `system`：默认值，跟随 macOS 首选语言；目前中文环境使用简体中文，其他环境回退英文。
- `simplifiedChinese`
- `english`

用户可在设置页即时切换，选择通过 `SettingsStore.language` 持久化。

新增文案必须执行以下步骤：

1. 在 `AppTextKey` 增加英文驼峰 key，例如 `scanCompletedSuccessfully`。
2. 在同一文件 `entries` 字典中同时填写 `english` 和 `simplifiedChinese`。
3. 普通文本使用 `AppText.text(.scanCompletedSuccessfully)`。
4. 含变量文本使用 `AppText.format(...)`，两种语言的占位符类型和数量必须一致；需要调整顺序时使用 `%1$@`、`%2$d`。
5. 业务模型若需要随语言切换而刷新，应保存 `AppTextKey`，不要在初始化时保存已经翻译的字符串。

禁止：

- 在 View、ViewModel 或 Service 中新增可见的裸字符串。
- 使用 `String(localized:)`、`NSLocalizedString` 或新增 `Localizable.strings`。
- 使用中文、下划线、短横线、空格或首字母大写的多语言 key。
- 只新增一种语言后依赖 key 或英文回退。

自动化测试会验证每个 `AppTextKey` 都满足 `^[a-z][A-Za-z0-9]*$`，并同时拥有中英文文本。

例外：`Resources/*/InfoPlist.strings` 是 macOS 在应用进程外显示系统权限提示时读取的系统资源，无法由运行时 `AppText` 替代。它不用于应用内 UI，也不会跟随应用内手动语言切换。

## 6. 工程结构

```text
LumaClean/
├── App/             App 入口和依赖注入
├── Localization/    单文件应用内多语言
├── Models/          导航、扫描与系统工具模型
├── Services/        扫描、清理、权限、购买、历史与设置
├── ViewModels/      页面状态和业务协调
├── Views/           SwiftUI 页面与设计 token
├── Config/          Info.plist 与 entitlements
└── Resources/       Assets、StoreKit、隐私清单、系统权限本地化
```

工程由 `project.yml` 通过 XcodeGen 生成。添加或移动 Swift 文件后应重新生成项目，避免手工修改 `project.pbxproj`。

## 7. 构建与测试

```sh
xcodegen generate

xcodebuild \
  -project LumaClean.xcodeproj \
  -scheme LumaClean \
  -destination 'platform=macOS,arch=arm64' \
  build

xcodebuild \
  -project LumaClean.xcodeproj \
  -scheme LumaClean \
  -destination 'platform=macOS,arch=arm64' \
  test \
  -only-testing:LumaCleanTests \
  -skip-testing:LumaCleanTests/StoreAndSettingsTests/testStoreKitConfigurationLoadsAndLifetimeEntitlementRestores
```

StoreKit 交易集成用例依赖 StoreKit test daemon 或 App Store 沙盒环境。CLI 环境中的守护进程不可用不代表产品逻辑失败；产品 ID 配置的确定性测试仍必须通过。

UI 测试使用 `--ui-test-fixture` 创建沙盒夹具，并通过
`--ui-test-language english` 固定断言语言；它们不应访问或清理用户数据：

```sh
xcodebuild \
  -project LumaClean.xcodeproj \
  -scheme LumaClean \
  -destination 'platform=macOS,arch=arm64' \
  test \
  -only-testing:LumaCleanUITests
```

截至 2026-07-25 的交接基线：20 项确定性单元测试通过；智能扫描清理闭环和全部主导航两项 UI 流程通过；已在实机设置页验证“跟随系统 → English → 跟随系统”即时切换。

## 8. 当前能力边界

- 安全模块是本机规则与系统信号检查，不是杀毒引擎，不应宣称查杀恶意软件。
- 云存储只识别常见本机同步目录；不连接云端 API，也不删除仅在线项目。
- 启动项仅安全展示用户级信息和系统设置入口，不强行修改受保护服务。
- Docker 与 Time Machine 当前以空间提示和正确管理入口为主。
- 应用残留基于明确标识和保守阈值，不能将目录名相似直接等同于可删除。
- 受 App Sandbox 限制，应用只能查看用户授权范围；这是产品隐私承诺，不应绕过。

## 9. 后续迭代检查表

每次提交前至少确认：

- UI 仍使用现有 `LumaStyle`、卡片和间距体系。
- 扫描加载仍嵌入页面，没有弹窗式进度卡。
- 概览没有重新加入与智能扫描重复的主扫描流程。
- 所有新增可见文本已进入 `AppText.swift`。
- 新 key 是英文 camelCase，且中英文齐全。
- 新扫描分类定义了风险等级、解释、默认选择策略和清理路径约束。
- 清理仍只移动到废纸篓，并通过临时夹具测试。
- `xcodegen generate`、build 和确定性单元测试通过。
- 没有复制 CleanMyMac 的品牌、素材、专有文案或视觉资产。

## 10. 相关文档

- `README.md`：快速启动。
- `docs/UI_STYLE_GUIDE.md`：视觉规范。
- `docs/PRD.md`：产品与商业范围。
- `docs/TEST_PLAN.md`：测试计划。
- `docs/APP_STORE_COMPLIANCE.md`：沙盒、隐私与商店要求。
- `docs/PHYSICAL_MAC_TEST_RESULTS.md`：已知环境问题与实机记录。
