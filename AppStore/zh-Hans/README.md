# LumaClean App Store 中文交付包

- `APP_STORE_SUBMISSION_ZH.md`：完整的 App Store Connect 填写资料与顺序。
- `metadata.zh-Hans.json`：可复制的中文名称、副标题、宣传文本、描述、关键词和首发说明。
- `previews/`：5 张 2880×1800 中文产品页截图。
- `raw/`：从真实 Debug 构建截取的中文界面原图。
- `ASSET_NOTES.md`：截图来源、隐私处理与图标设计说明。
- `legal/`：中文隐私政策、支持页和服务条款草稿。
- `SUBMISSION_READINESS.md`：必须先修复的 P0 授权与发布阻断项。
- `../icon/`：新版图标、旧图标备份与生成说明。
- `../tools/`：预览图生成与提交规格校验脚本。

预览图和图标可以重新生成：

```sh
NODE_PATH=/path/to/node_modules node AppStore/tools/render_app_store_assets.mjs
node AppStore/tools/validate_submission.mjs
```

生成脚本依赖 `sharp`。不需要重新运行 `xcodegen`，因为本次没有添加或移动 Xcode 源文件。
