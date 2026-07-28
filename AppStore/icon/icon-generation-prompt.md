# LumaClean 图标生成说明

## 选定方向

最终方向采用“珍珠陶瓷 + 黑钛 Mac + 烟熏紫玻璃”。Mac 笔记本提供明确的产品属性；屏幕内从朦胧深色玻璃过渡到通透珍珠玻璃的弧形切面表达清理完成后的状态。清理动作被融合进屏幕材质，而不是额外叠加扫帚、垃圾桶、灰尘或彩色飘带，因此更接近高端硬件品牌。

## 最终生成提示词

```text
Use case: logo-brand
Asset type: flagship 1024×1024 macOS App Store icon for LumaClean
Primary request: create a distinctive premium brand mark that fuses a Mac computer screen with a cleaning gesture through one memorable geometric form
Scene/backdrop: a single warm pearl rounded-square tile with an almost invisible porcelain texture, no environment
Subject: one compact floating black-titanium laptop seen almost front-on, reduced to a bold screen-and-base silhouette, no Apple logo. Inside the smoked aubergine glass screen, a broad polished crescent-shaped wipe cuts through the haze and reveals pristine luminous pearl glass beneath; the crescent doubles as a subtle abstract cleaning path, not a letter. At the leading edge is one tiny platinum specular glint. No literal dirt and no separate cleaning tool.
Style/medium: ultra-refined native macOS 3D icon, luxury industrial design, sculptural minimalism, brand mark rather than illustration
Composition/framing: centered, bold and compact, strong silhouette, the screen and crescent are the only focal elements, readable at 16 px, generous padding
Lighting/mood: museum product lighting, soft warm rim, quiet, precise, expensive
Color palette: warm pearl, black titanium, smoked aubergine, platinum and a restrained rose-gold reflection; no blue and no green
Materials/textures: porcelain, PVD titanium, smoked optical glass, polished platinum
Constraints: no words, no letters, no Apple logo, no trademarks, no broom, no trash can, no recycling arrows, no shield, no spray bottle, no cloth, no dust particles, no colorful gradient, no neon, no mascot, no orbit, no busy detail, no watermark, original design, square 1:1
```

生成方式：OpenAI 内置 image generation。选定原图保存在本目录的 `LumaClean-AppIcon-Source.png`，提交源图为 `LumaClean-AppIcon-1024.png`，工程内的 AppIcon 图集由 `AppStore/tools/render_app_store_assets.mjs` 统一缩放生成。

历史方案使用版本化文件保留，仅用于设计追溯，不应提交。
