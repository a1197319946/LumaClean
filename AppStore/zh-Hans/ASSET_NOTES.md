# App Store 视觉资产说明

## 预览图来源

5 张产品页图片的界面主体来自实际运行的 LumaClean Debug 构建，启动参数为简体中文和确定性 UI 测试目录。外层标题、背景、品牌标识和信息徽章是商店营销排版，不是 App 内 UI。

为保护开发机信息并移除测试痕迹，生成脚本只做了以下确定性处理：

- 删除位于纯白空白区域的鼠标指针。
- 模糊清理中心中包含本机用户名的完整路径。
- 将概览中的 `UITestFixture` 显示标签替换为“示例文件夹”。
- 使用圆角和阴影把真实 App 窗口嵌入 2880×1800 画布。

没有增加 App 不存在的按钮、功能状态或清理结果。

## 图标方向

新版图标使用黑钛 Mac 笔记本作为明确识别轮廓。屏幕中的烟熏紫玻璃被一道珍珠色弧形切面逐渐“擦亮”，把清理动作融合进材质变化，而不是使用扫帚、垃圾桶、灰尘或彩色飘带。珍珠陶瓷、PVD 黑钛与玫瑰金高光形成更克制的高级感。

原始 image generation 输出保留在 `../icon/LumaClean-AppIcon-Source.png`；提交源图为 `../icon/LumaClean-AppIcon-1024.png`。工程 AppIcon 图集由生成脚本使用 Lanczos 重采样生成。

## 可重复生成

运行：

```sh
NODE_PATH=/path/to/node_modules node AppStore/tools/render_app_store_assets.mjs
NODE_PATH=/path/to/node_modules node AppStore/tools/validate_submission.mjs
```

脚本依赖 `sharp`。更换截图或图标源图后必须重新运行校验。
