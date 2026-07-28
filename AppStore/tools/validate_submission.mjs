import fs from "node:fs/promises";
import path from "node:path";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const sharp = require("sharp");

const workspace = path.resolve(path.dirname(new URL(import.meta.url).pathname), "../..");
const packageDirectory = path.join(workspace, "AppStore/zh-Hans");
const metadataPath = path.join(packageDirectory, "metadata.zh-Hans.json");
const previewDirectory = path.join(packageDirectory, "previews");
const iconPath = path.join(workspace, "AppStore/icon/LumaClean-AppIcon-1024.png");
const appIconSet = path.join(
  workspace,
  "LumaClean/Resources/Assets.xcassets/AppIcon.appiconset"
);

const metadata = JSON.parse(await fs.readFile(metadataPath, "utf8"));
const failures = [];

function codePoints(value) {
  return [...value].length;
}

function check(label, actual, maximum) {
  if (actual > maximum) {
    failures.push(`${label}: ${actual}，超过上限 ${maximum}`);
  }
  console.log(`${label}: ${actual}/${maximum}`);
}

check("App 名称字符", codePoints(metadata.name), 30);
check("副标题字符", codePoints(metadata.subtitle), 30);
check("宣传文本字符", codePoints(metadata.promotionalText), 170);
check("描述字符", codePoints(metadata.description), 4000);
check("关键词 UTF-8 字节", Buffer.byteLength(metadata.keywords, "utf8"), 100);
check("此版本的新功能字符", codePoints(metadata.whatsNew), 4000);

const previewFiles = (await fs.readdir(previewDirectory))
  .filter((file) => file.endsWith(".png"))
  .sort();
if (previewFiles.length < 1 || previewFiles.length > 10) {
  failures.push(`截图数量 ${previewFiles.length} 不在 1–10 范围内`);
}

for (const file of previewFiles) {
  const info = await sharp(path.join(previewDirectory, file)).metadata();
  const validSize = info.width === 2880 && info.height === 1800;
  if (!validSize) failures.push(`${file}: 尺寸 ${info.width}×${info.height}`);
  if (info.hasAlpha) failures.push(`${file}: 不应包含 Alpha`);
  console.log(
    `${file}: ${info.width}×${info.height}, alpha=${Boolean(info.hasAlpha)}`
  );
}

const icon = await sharp(iconPath).metadata();
if (icon.width !== 1024 || icon.height !== 1024) {
  failures.push(`App 图标尺寸 ${icon.width}×${icon.height}`);
}
if (icon.hasAlpha) failures.push("App 图标不应包含 Alpha");
console.log(`App 图标: ${icon.width}×${icon.height}, alpha=${Boolean(icon.hasAlpha)}`);

for (const size of [16, 32, 64, 128, 256, 512, 1024]) {
  const file = `icon-${size}.png`;
  const info = await sharp(path.join(appIconSet, file)).metadata();
  if (info.width !== size || info.height !== size) {
    failures.push(`${file}: 尺寸 ${info.width}×${info.height}`);
  }
  if (info.hasAlpha) failures.push(`${file}: 不应包含 Alpha`);
  console.log(`${file}: ${info.width}×${info.height}, alpha=${Boolean(info.hasAlpha)}`);
}

if (failures.length) {
  console.error("\n校验失败：");
  for (const failure of failures) console.error(`- ${failure}`);
  process.exitCode = 1;
} else {
  console.log(`\n校验通过：${previewFiles.length} 张截图和 App 图标符合当前提交规格。`);
}
