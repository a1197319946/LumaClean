# LumaClean 开发交接说明

> 最后更新：2026-08-08
> 目标读者：接手本项目的开发 agent、工程师和测试人员

## 1. 产品定位

LumaClean 是原生 SwiftUI macOS 存储分析与清理工具。产品遵循三个底线：

1. 系统扫描只分析用户通过 macOS 标准选择器一次性授权的个人文件夹与应用程序文件夹。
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
- 设置：语言、外观、系统扫描权限、保护列表、购买和法律文档。

## 3. 菜单栏常驻助手

菜单栏功能的唯一配置源是 `SettingsStore`。不要再为同一 key 增加独立
`@AppStorage`，也不要在 `MenuBarExtra(isInserted:)` 的 Binding 中重复写入
相同值；这会造成 App Scene 与菜单栏状态之间的刷新反馈循环。

当前实现：

- 菜单栏标签出现时才启动 `SystemMonitorService`，标签移除后立即停止。
- 每两秒在后台 actor 中采集一次摘要，主线程只接收有变化的结果。
- CPU、网络和磁盘速率均使用相邻采样的计数器增量，不使用开机累计值或占位数据。
- 只有菜单栏弹窗打开时才枚举高 CPU/内存进程，关闭后清空进程采样状态。
- 网络页只展示本机接口和本机地址，不请求外部服务获取公共 IP。
- 弹窗提供 CPU、内存、磁盘、电池和网络五个详情页；设置页可控制菜单栏标签显示的摘要项。
- 2026-07-26 在 M1/8 GB 真机开启菜单栏助手后的空闲基线：15 次一秒采样平均
  CPU 0.41%，峰值 1.8%；RSS 约 111–115 MB。后续修改采样频率或 Scene 状态同步后必须
  重新测量，不能只以“能启动”作为性能通过。

主要文件：

- `LumaClean/App/LumaCleanApp.swift`：`MenuBarExtra` 和防重复写入的插入状态 Binding。
- `LumaClean/Services/SystemMonitorService.swift`：生命周期、后台采样和增量计算。
- `LumaClean/Views/MenuBarCompanionLabelView.swift`：顶部菜单栏摘要。
- `LumaClean/Views/MenuBarCompanionView.swift`：五类详情弹窗。

## 4. 智能扫描行为

首次扫描会依次请求个人文件夹和 `/Applications` 的标准 macOS 文件夹权限，并分别
保存 app-scoped security bookmark。后续智能扫描、清理中心、启动项、应用、软件更新、
扩展和文件整理共用这两个授权位置，不得恢复“每次扫描临时选择一个文件夹”的旧流程。
用户取消第二个选择器时应保留第一个已经成功的授权，设置页必须分别显示两项状态。

`FileScanService` 对授权位置建立索引，并按固定顺序发布模块事件：

```text
Cleanup → Security → Performance → Applications → File Clutter
```

扫描期间：

- 当前模块以页面内的大卡片展开，实时显示文件和目录。
- 其余四个模块始终在同一页面可见。
- 加载状态属于页面内容，不允许恢复为弹窗或遮罩卡片。
- 扫描状态使用确定性进度条，不要恢复持续 `pulse`、无限旋转指示器或逐模块整页重排
  动画；这些效果曾让 RenderBox 持续占用主线程并拖慢扫描进度回调。
- 每个模块完成后立即显示结果；用户可以随时安全停止。

结果阶段：

- 清理模块可预选严格限定的低风险、可重建内容。
- 安全、启动项、应用、个人文件、相似图片必须由用户检查。
- 精确重复文件以大小预分组并用 SHA-256 验证，每组至少保护一份。
- 相似图片用 Vision 在本机聚类，最佳参考图自动保护，其他图片仅建议检查。
- 应用残留只有在明确授权根目录内、匹配已知应用标识且达到阈值时才展示。
- 清理模块优先聚合已知高价值目录（缓存、Xcode、包管理器、浏览器和聊天应用），
  不再逐文件生成数万行结果，也不使用任意数量上限截断后续目录。
- 目录测量最多并发 4 个任务，并通过不跟随符号链接、不中途跨卷的低层文件树遍历统计
  实际分配空间；性能成绩必须同时附带覆盖项目数和总字节，禁止把沙盒容器的假快结果
  当成真机成绩。
- 最终结果按“分类 + 标准化路径”去重。不要恢复仅按路径全局去重，否则同一应用兼具
  应用清单与登录项身份时会丢分类，重启后的应用数量也可能变化。
- 文件整理器会导入智能扫描的共享整理结果，并使用结果 ID 避免旧结果覆盖用户刚完成的
  本地操作。它必须同时提供重复文件、相似图片、大文件和旧文件四个入口。
- 受隐私保护的其他应用容器不得无限等待逐文件遍历；可以跳过不可读内容并复用可信的
  已知测量值。低层测量为空时必须保留逻辑枚举回退。

主要文件：

- `LumaClean/Services/FileScanService.swift`：索引、分类、五模块事件、重复文件。
- `LumaClean/Services/SimilarImageAnalysisService.swift`：Vision 相似图分析。
- `LumaClean/ViewModels/ScanViewModel.swift`：扫描状态、选择、清理和历史协调。
- `LumaClean/Views/SmartScanView.swift`：智能扫描页面和模块状态 UI。
- `LumaClean/Models/ScanModels.swift`：分类、模块、项目、进度与结果模型。

### 4.1 当前扫描范围与 CleanMyMac 对比

此处是截至 2026-07-28 的真实现状，不是目标方案：

- LumaClean 的智能扫描根目录只有当前用户主目录（本机为 `/Users/xiaodao`）和
  `/Applications`。定义位于 `PermissionStore.SystemScanLocation`，扫描开始时
  `ScanViewModel` 直接把 `systemAuthorization.authorizedRoots` 传给
  `FileScanService`。
- 因此当前版本不是“只扫描用户目录”，还会扫描 `/Applications`；但它也不是启动盘
  或整个系统范围扫描。
- `/Library`、`/System`、`/private`、`/usr`、其他用户目录和外接卷不属于当前智能扫描
  根目录。代码中即使列出了 `/Library/Caches`、`/Library/Logs`、系统级 LaunchAgents
  等候选，也会因为不在授权根目录内而被过滤。
- 文件整理的范围更窄，只处理当前用户的桌面、文稿、下载、影片、音乐和图片目录。
- 空间地图默认从已授权用户主目录开始，不等同于 CleanMyMac 的 Space Lens 启动盘视图。

本机安装的 Mac App Store 版 CleanMyMac 5 已通过界面和签名做只读检查：

- 主程序同样启用了应用沙盒、应用范围安全书签和用户选择的读写权限。
- “正在扫描”设置中包含“系统垃圾、邮件附件、废纸篓”等分类。
- “安全防护”的深度扫描模式明确描述为检查整个系统并深入每个文件和文件夹。
- 安装包包含 SystemJunkScanning、MailJunkScanning、SpaceLens、MalwareScanning、
  PrivilegedOperations 等独立框架，其扫描口径明显大于 LumaClean 当前的
  用户主目录 + `/Applications`。

结论：当前 LumaClean 在启动项数量、长期未用应用、应用清单、文件整理和部分清理结果
上已经接近或超过 CleanMyMac 的本机结果，但系统级扫描范围尚未对齐。不能因为 LumaClean
找到 77.94 GB，就宣称已经完成全系统扫描；这部分结果主要来自用户缓存、Xcode、包管理器、
浏览器和聊天应用缓存。

### 4.2 当前实机对比基线

同一台 MacBook Air M1 / 8 GB、macOS 26.5 上的只读结果：

| 模块 | CleanMyMac | LumaClean 发布版 | 当前判断 |
| --- | --- | --- | --- |
| 清理中心 | 55.3 GB，30.0 秒 | 559 项 / 77.94 GB，17.9 秒；默认建议 192 项 / 16.15 GB | 速度和用户目录覆盖已改善，但 LumaClean 尚未覆盖系统级 `/Library` 白名单 |
| 完整智能扫描 | 五模块联动，未获得可靠完整耗时 | 40.555 秒；索引 620,725 个文件；五模块为 559、30、8、57、281 项 | 五模块实现和页面体验已对齐，根目录范围未完全对齐 |
| 启动项 | 3 个登录项、5 个后台项，18.4 秒 | 3 个登录项、5 个后台项，0.4 秒 | 当前授权范围内数量一致 |
| 应用 | 57 个应用；7 个长期未用应用约 4.7 GB；残留 6.1 GB，81.7 秒 | 56 个已安装应用 + 1 个明确残留；7 个长期未用应用约 4.78 GB，5.4 秒 | 应用与长期未用结果高度接近；残留口径更保守 |
| 文件整理 | 5,685 个待整理文件；27 张相似图片；205 个桌面重复文件 | 281 项 / 11.16 GB，12.7 秒；包含重复、相似图片、大文件和旧文件 | 分类齐全，但阈值、聚类和范围不同，不能只比总项目数 |
| 空间地图 | 启动盘视图，91.1 秒 | 授权用户主目录范围，28.7 秒 | LumaClean 更快，但扫描范围不等价 |
| 安全 | 独立恶意软件引擎，105 秒后仍未完成 | 30 项 / 7.53 GB，2.7 秒 | 能力不等价；LumaClean 不是杀毒引擎 |

重启最终 Release 后，五模块结果和 57 个应用模块项目均完整恢复。文件整理页能够导入
智能扫描共享结果，不再显示 0；当前卡片为 20 个可回收重复项 / 334.5 MB、210 张相似
图片 / 341.2 MB、26 个大文件 / 9.82 GB、11 个旧文件 / 331.5 MB。

## 5. 文件安全契约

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

## 6. 多语言开发规则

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

## 7. 工程结构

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

## 8. 构建与测试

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
测试进程使用独立的 `app.lumaclean.mac.ui-tests` UserDefaults suite，并在每次夹具启动
时清空该 suite，避免把测试扫描记录、免费额度或设置写入用户的正常应用数据。

```sh
xcodebuild \
  -project LumaClean.xcodeproj \
  -scheme LumaClean \
  -destination 'platform=macOS,arch=arm64' \
  test \
  -only-testing:LumaCleanUITests
```

截至 2026-07-28 的交接基线：完整确定性 XCTest bundle 执行 46 项，45 通过、真实
Home 只读性能基准因未显式开启而跳过、0 失败。macOS testmanager 在此前 UI 自动化
超时后停在 `waiting for workers to materialize`，因此最终相同的已签名测试包通过
`xcrun xctest` 直接执行；这不等同于 UI 测试通过。StoreKit daemon 用例会输出已知
`Code=3` 日志，但确定性恢复逻辑通过，真实交易仍需在 App Store 沙盒环境验证。

最终 arm64 Release 真机智能扫描耗时 40.555 秒，索引 620,725 个文件，结果为：清理
559 项 / 77.94 GB、安全 30 项 / 7.53 GB、启动项 8 项 / 1.35 GB、应用 57 项 /
47.7 GB、文件整理 281 项 / 11.16 GB；低风险默认建议 192 项 / 16.15 GB。退出并重开
后所有模块及 57 个应用模块项目均完整恢复。文件整理详情为 20 个可回收重复项 / 334.5 MB、
210 张相似图片 / 341.2 MB、26 个大文件 / 9.82 GB、11 个旧文件 / 331.5 MB。
真机逐模块耗时和 CleanMyMac 对比见 `docs/CLEANMYMAC_COMPARISON.md`。

## 9. 当前能力边界

- 安全模块是本机规则与系统信号检查，不是杀毒引擎，不应宣称查杀恶意软件。
- 云存储只识别常见本机同步目录；不连接云端 API，也不删除仅在线项目。
- 启动项仅安全展示用户级信息和系统设置入口，不强行修改受保护服务。
- 软件更新只对 Mac App Store 可验证结果给出“最新/可更新”结论；第三方应用不会因
  查询失败被误报为最新。版本检查只把 Mac App Store 应用的 bundle identifier 发送给
  Apple iTunes Lookup API；文件名、路径、文件内容和扫描结果不上传。
- 扩展扫描与移除使用当前授权根目录和统一清理策略，只移动到系统废纸篓。
- 刷新 DNS、purge 内存、Spotlight 重建和 LaunchServices 重建需要特权辅助程序，
  当前 App Store 沙盒版本明确显示不可用，不得恢复“执行失败却显示完成”的实现。
- Docker 与 Time Machine 当前以空间提示和正确管理入口为主。
- 应用残留基于明确标识和保守阈值，不能将目录名相似直接等同于可删除。
- 未通过 Spotlight 获得可靠最后使用时间的应用，只有同时满足较大体积和长期未修改
  条件时才进入“长期未用”候选；不能把“无日期”等同于“从未使用”。
- 受 App Sandbox 限制，应用只能查看用户一次性授权的个人文件夹和应用程序文件夹；
  这是产品隐私承诺，不应绕过，也不应把普通扫描重新做成任意目录选择。

## 10. 后续迭代检查表

每次提交前至少确认：

- UI 仍使用现有 `LumaStyle`、卡片和间距体系。
- 扫描加载仍嵌入页面，没有弹窗式进度卡。
- 概览没有重新加入与智能扫描重复的主扫描流程。
- 首次完成 Home 与 Applications 授权后，普通扫描无需再次选择文件夹。
- 所有新增可见文本已进入 `AppText.swift`。
- 新 key 是英文 camelCase，且中英文齐全。
- 新扫描分类定义了风险等级、解释、默认选择策略和清理路径约束。
- 清理仍只移动到废纸篓，并通过临时夹具测试。
- `xcodegen generate`、build 和确定性单元测试通过。
- 没有复制 CleanMyMac 的品牌、素材、专有文案或视觉资产。
- `all` 分支保留完整系统清理能力，但同样以 macOS 12.0 为最低部署版本；macOS 12 使用兼容导航、空状态和静态符号。

## 11. 相关文档

- `README.md`：快速启动。
- `docs/UI_STYLE_GUIDE.md`：视觉规范。
- `docs/CLEANMYMAC_COMPARISON.md`：竞品实机结果、扫描耗时、差异边界和后续真机验收。
- `docs/PRD.md`：产品与商业范围。
- `docs/TEST_PLAN.md`：测试计划。
- `docs/APP_STORE_COMPLIANCE.md`：沙盒、隐私与商店要求。
- `docs/PHYSICAL_MAC_TEST_RESULTS.md`：已知环境问题与实机记录。
