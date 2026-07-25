# LumaClean Agent Instructions

开始开发前先完整阅读 `docs/APP_HANDOFF.md`。

必须遵守：

- 保持现有 Quiet Precision UI 风格和 `LumaStyle` 设计 token。
- 智能扫描加载状态必须融入页面；不得恢复弹窗式进度卡。
- 概览只做被动摘要，不得复制智能扫描主流程。
- 应用内可见文本只在 `LumaClean/Localization/AppText.swift` 维护。
- 多语言 key 必须是英文 camelCase，并同时提供英文和简体中文。
- 禁止新增 `Localizable.strings`、`String(localized:)`、`NSLocalizedString` 或裸 UI 文案。
- 只处理用户明确授权目录；个人文件和应用不得自动选择。
- 清理只移动到系统废纸篓，不提供永久删除。
- 添加或移动源文件后运行 `xcodegen generate`。
- 修改扫描、清理、安全策略或多语言后，运行确定性单元测试。

