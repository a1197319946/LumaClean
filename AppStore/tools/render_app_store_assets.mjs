import fs from "node:fs/promises";
import path from "node:path";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const sharp = require("sharp");

const workspace = path.resolve(path.dirname(new URL(import.meta.url).pathname), "../..");
const rawDirectory = path.join(workspace, "AppStore/zh-Hans/raw");
const previewDirectory = path.join(workspace, "AppStore/zh-Hans/previews");
const iconDirectory = path.join(workspace, "AppStore/icon");
const appIconSet = path.join(
  workspace,
  "LumaClean/Resources/Assets.xcassets/AppIcon.appiconset"
);
const iconSource = path.join(iconDirectory, "LumaClean-AppIcon-1024.png");

const canvas = { width: 2880, height: 1800 };
const screenshotFrame = { left: 350, top: 455, width: 2180 };

const previews = [
  {
    output: "01-smart-scan.png",
    source: "smart-scan-final-neutral.png",
    eyebrow: "智能扫描",
    headline: "一次扫描，全面了解你的 Mac",
    subheadline: "清理、安全、性能、应用与文件整理，在一个流程中完成",
    accent: "#0D63FA",
    badge: "本机处理 · 内容不上传",
  },
  {
    output: "02-cleanup-confidence.png",
    source: "cleanup-final-neutral.png",
    eyebrow: "安全清理",
    headline: "风险分级，清理更安心",
    subheadline: "只预选低风险缓存；所选内容统一移入系统废纸篓",
    accent: "#30B35E",
    badge: "低风险优先",
    redactPaths: true,
  },
  {
    output: "03-overview.png",
    source: "overview-final-neutral.png",
    eyebrow: "清晰概览",
    headline: "结果汇总，不重复扫描流程",
    subheadline: "存储健康、扫描建议与最近活动，在一处安静呈现",
    accent: "#8C59EB",
    badge: "一眼看懂空间状态",
    replaceFixtureLabels: true,
  },
  {
    output: "04-applications.png",
    source: "applications-rich-neutral.png",
    eyebrow: "应用管理",
    headline: "先检查，再决定如何处理",
    subheadline: "版本、来源与关联文件一目了然，应用不会被自动选择",
    accent: "#0D63FA",
    badge: "始终由你确认",
  },
  {
    output: "05-language-settings.png",
    source: "settings-neutral.png",
    eyebrow: "原生体验",
    headline: "中文、英文，随系统切换",
    subheadline: "统一的多语言文本、外观选项与菜单栏助手",
    accent: "#8C59EB",
    badge: "简体中文 · English",
  },
];

function escapeXML(value) {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&apos;");
}

function backgroundSVG(accent) {
  return Buffer.from(`
    <svg xmlns="http://www.w3.org/2000/svg" width="${canvas.width}" height="${canvas.height}">
      <defs>
        <linearGradient id="base" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stop-color="#FCFDFF"/>
          <stop offset="0.56" stop-color="#F7F9FD"/>
          <stop offset="1" stop-color="#F1F5FB"/>
        </linearGradient>
        <radialGradient id="glowA">
          <stop offset="0" stop-color="${accent}" stop-opacity="0.13"/>
          <stop offset="1" stop-color="${accent}" stop-opacity="0"/>
        </radialGradient>
        <radialGradient id="glowB">
          <stop offset="0" stop-color="#30B35E" stop-opacity="0.09"/>
          <stop offset="1" stop-color="#30B35E" stop-opacity="0"/>
        </radialGradient>
      </defs>
      <rect width="2880" height="1800" fill="url(#base)"/>
      <ellipse cx="2500" cy="120" rx="760" ry="570" fill="url(#glowA)"/>
      <ellipse cx="300" cy="1670" rx="620" ry="470" fill="url(#glowB)"/>
      <path d="M2220 0 C2420 280 2650 330 2880 305" fill="none" stroke="${accent}" stroke-opacity="0.08" stroke-width="3"/>
    </svg>
  `);
}

function textSVG(item) {
  const eyebrow = escapeXML(item.eyebrow);
  const headline = escapeXML(item.headline);
  const subheadline = escapeXML(item.subheadline);
  const badge = escapeXML(item.badge);
  return Buffer.from(`
    <svg xmlns="http://www.w3.org/2000/svg" width="${canvas.width}" height="430">
      <style>
        .ui { font-family: "SF Pro Display", "PingFang SC", "Hiragino Sans GB", sans-serif; }
      </style>
      <g class="ui">
        <rect x="350" y="137" width="18" height="18" rx="9" fill="${item.accent}"/>
        <text x="390" y="156" font-size="38" font-weight="650" letter-spacing="0.4" fill="#596273">${eyebrow}</text>
        <text x="350" y="284" font-size="108" font-weight="750" letter-spacing="-2.2" fill="#111827">${headline}</text>
        <text x="354" y="374" font-size="45" font-weight="430" fill="#697386">${subheadline}</text>
        <rect x="2150" y="66" width="380" height="68" rx="34" fill="#FFFFFF" fill-opacity="0.88" stroke="${item.accent}" stroke-opacity="0.18" stroke-width="2"/>
        <circle cx="2200" cy="100" r="8" fill="${item.accent}"/>
        <text x="2222" y="113" font-size="31" font-weight="580" fill="#4B5565">${badge}</text>
      </g>
    </svg>
  `);
}

async function sanitizedScreenshot(
  source,
  redactPaths = false,
  replaceFixtureLabels = false
) {
  const overlays = [
    {
      // Remove the cursor from the intentionally empty title-bar region.
      input: Buffer.from(
        '<svg width="176" height="74" xmlns="http://www.w3.org/2000/svg"><rect width="176" height="74" fill="#FFFFFF"/></svg>'
      ),
      left: 824,
      top: 0,
    },
  ];
  if (replaceFixtureLabels) {
    overlays.push(
      {
        input: Buffer.from(`
          <svg width="390" height="28" xmlns="http://www.w3.org/2000/svg">
            <rect width="390" height="28" fill="#FFFFFF"/>
            <text x="0" y="17" font-family="PingFang SC, sans-serif" font-size="13" fill="#777B84">上次智能扫描检查了 14 个文件。</text>
          </svg>
        `),
        left: 416,
        top: 267,
      },
      {
        input: Buffer.from(`
          <svg width="154" height="26" xmlns="http://www.w3.org/2000/svg">
            <rect width="154" height="26" fill="#FFFFFF"/>
            <text x="0" y="18" font-family="PingFang SC, sans-serif" font-size="14" font-weight="650" fill="#252832">示例文件夹</text>
          </svg>
        `),
        left: 286,
        top: 343,
      }
    );
  }
  let image = sharp(source)
    .composite(overlays)
    .png();

  if (redactPaths) {
    const base = await image.toBuffer();
    const redactions = [223, 296, 369, 442, 515, 588];
    const blurredRegions = [];
    for (const top of redactions) {
      const input = await sharp(base)
        .extract({ left: 315, top, width: 675, height: 18 })
        .blur(4.5)
        .png()
        .toBuffer();
      blurredRegions.push({ input, left: 315, top });
    }
    image = sharp(base).composite(blurredRegions).png();
  }

  return image.toBuffer();
}

async function roundedScreenshot(source, redactPaths, replaceFixtureLabels) {
  const clean = await sanitizedScreenshot(
    source,
    redactPaths,
    replaceFixtureLabels
  );
  const resized = await sharp(clean)
    .resize({ width: screenshotFrame.width, kernel: sharp.kernel.lanczos3 })
    .png()
    .toBuffer();
  const metadata = await sharp(resized).metadata();
  const mask = Buffer.from(`
    <svg xmlns="http://www.w3.org/2000/svg" width="${metadata.width}" height="${metadata.height}">
      <rect width="${metadata.width}" height="${metadata.height}" rx="34" fill="#FFFFFF"/>
    </svg>
  `);
  return sharp(resized)
    .composite([{ input: mask, blend: "dest-in" }])
    .png()
    .toBuffer();
}

async function screenshotShadow(width, height) {
  const shadowShape = Buffer.from(`
    <svg xmlns="http://www.w3.org/2000/svg" width="${width + 180}" height="${height + 180}">
      <rect x="90" y="74" width="${width}" height="${height}" rx="44" fill="#24324A" fill-opacity="0.28"/>
    </svg>
  `);
  return sharp(shadowShape).blur(34).png().toBuffer();
}

async function renderPreview(item) {
  const screenshot = await roundedScreenshot(
    path.join(rawDirectory, item.source),
    item.redactPaths,
    item.replaceFixtureLabels
  );
  const screenshotMetadata = await sharp(screenshot).metadata();
  const shadow = await screenshotShadow(
    screenshotMetadata.width,
    screenshotMetadata.height
  );
  const smallIcon = await sharp(iconSource)
    .resize(82, 82, { kernel: sharp.kernel.lanczos3 })
    .png()
    .toBuffer();

  const brand = Buffer.from(`
    <svg xmlns="http://www.w3.org/2000/svg" width="520" height="110">
      <text x="104" y="61" font-family="SF Pro Display, PingFang SC, sans-serif" font-size="42" font-weight="720" fill="#182033">LumaClean</text>
      <text x="106" y="96" font-family="SF Pro Text, PingFang SC, sans-serif" font-size="23" font-weight="520" letter-spacing="2" fill="#7C8799">QUIET PRECISION</text>
    </svg>
  `);

  await sharp(backgroundSVG(item.accent))
    .composite([
      { input: textSVG(item), left: 0, top: 0 },
      { input: shadow, left: screenshotFrame.left - 90, top: screenshotFrame.top - 74 },
      { input: screenshot, left: screenshotFrame.left, top: screenshotFrame.top },
      { input: smallIcon, left: 350, top: 14 },
      { input: brand, left: 335, top: 18 },
    ])
    .flatten({ background: "#F7F9FD" })
    .removeAlpha()
    .png({ compressionLevel: 9, adaptiveFiltering: true })
    .toFile(path.join(previewDirectory, item.output));
}

async function renderIcons() {
  const sizes = [16, 32, 64, 128, 256, 512, 1024];
  for (const size of sizes) {
    const output = await sharp(iconSource)
      .resize(size, size, {
        fit: "cover",
        kernel: sharp.kernel.lanczos3,
      })
      .flatten({ background: "#F8F7F3" })
      .removeAlpha()
      .png({ compressionLevel: 9, adaptiveFiltering: true })
      .toBuffer();
    await fs.writeFile(path.join(appIconSet, `icon-${size}.png`), output);
  }
}

await fs.mkdir(previewDirectory, { recursive: true });
await fs.mkdir(iconDirectory, { recursive: true });
await renderIcons();
for (const preview of previews) {
  await renderPreview(preview);
}

console.log(
  `Rendered ${previews.length} previews at ${canvas.width}×${canvas.height} and ${7} app-icon sizes.`
);
