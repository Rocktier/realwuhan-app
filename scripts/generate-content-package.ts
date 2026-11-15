import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";
import { gzipSync } from "zlib";
import { createHash } from "crypto";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const websiteDir = path.resolve(__dirname, "..", "..", "武汉对外");
const appDir = path.resolve(__dirname, "..");
const outDir = path.join(appDir, "content", "v2026.08.08");
const outArticles = path.join(outDir, "articles");
const zipPath = path.join(outDir, "wuhan.zip");

// Clear only generated files; preserve manually-maintained guide files
const guideFiles = new Set([
  "metro.json",
  "phrases.json",
  "food-guide.json",
  "internet-guide.json",
  "weather-guide.json",
  "wuhan-core.pmtiles",
]);
fs.mkdirSync(outDir, { recursive: true });
for (const entry of fs.readdirSync(outDir)) {
  const entryPath = path.join(outDir, entry);
  const stat = fs.statSync(entryPath);
  if (stat.isDirectory()) {
    if (entry === "articles") {
      fs.rmSync(entryPath, { recursive: true, force: true });
    }
  } else if (!guideFiles.has(entry)) {
    fs.rmSync(entryPath, { force: true });
  }
}
fs.mkdirSync(outArticles, { recursive: true });

const postsDir = path.join(websiteDir, "src", "content", "posts");
const files = fs.readdirSync(postsDir).filter((file) => file.endsWith(".md"));
const articles: Article[] = [];
const now = new Date().toISOString();

for (const file of files) {
  const raw = fs.readFileSync(path.join(postsDir, file), "utf8");
  const { frontmatter, body } = parseMarkdownPost(raw);
  const slug = file.replace(/\.md$/, "");
  const canonicalURL = frontmatter.canonicalURL ?? `https://realwuhan.com/posts/${slug}.html`;
  const pubDate = frontmatter.pubDatetime ? new Date(frontmatter.pubDatetime).toISOString() : now;
  const modDate = frontmatter.modDatetime ? new Date(frontmatter.modDatetime).toISOString() : pubDate;
  const summary = frontmatter.description?.trim() ?? compactText(body, 180);

  const images = extractImages(body);
  const cleanBody = stripHtmlAndFences(body)
    .split("\n")
    .map((line) => line.trimEnd())
    .join("\n")
    .trim();

  const article: Article = {
    id: slug,
    slug,
    title: frontmatter.title ?? slug,
    summary,
    publishedAt: pubDate,
    updatedAt: modDate,
    tags: Array.isArray(frontmatter.tags) ? frontmatter.tags : [],
    offlineCapable: true,
    contentURL: canonicalURL,
    cityIds: ["wuhan"],
    canonicalURL,
    website: "https://realwuhan.com",
    images,
    bodyBlocks: [{ type: "text", value: cleanBody }],
  };

  fs.writeFileSync(path.join(outArticles, `${slug}.json`), JSON.stringify(article, null, 2));
  articles.push({
    id: slug,
    slug,
    title: article.title,
    summary: article.summary,
    publishedAt: article.publishedAt,
    updatedAt: article.updatedAt,
    tags: article.tags,
    offlineCapable: true,
    contentURL: canonicalURL,
    cityIds: ["wuhan"],
    canonicalURL,
    website: "https://realwuhan.com",
    images: article.images,
    bodyBlocks: article.bodyBlocks,
  });
}

const contentVersion = "20261115";
const manifest = {
  id: generateId(),
  appVersion: "0.4.0",
  contentVersion,
  generatedAt: now,
  cities: [
    {
      id: "wuhan",
      cityName: "Wuhan",
      version: contentVersion,
      sizeMB: Math.max(5, Math.round(articles.length * 0.18 + 2.4)),
      required: true,
      downloadURL: "https://realwuhan.com/city-packages/wuhan.zip",
      checksum: null,
      changelog: ["Synced from website markdown posts."],
    },
  ],
  latestArticles: articles,
};

fs.writeFileSync(path.join(outDir, "content-manifest.json"), JSON.stringify(manifest, null, 2));
fs.writeFileSync(path.join(outDir, "articles.json"), JSON.stringify({ contentVersion, items: articles }, null, 2));
fs.writeFileSync(path.join(outDir, "places.json"), JSON.stringify({ contentVersion, items: placesFromData().length ? placesFromData() : existingPlaces() }, null, 2));
fs.writeFileSync(path.join(outDir, "tips.json"), JSON.stringify({ contentVersion, items: existingTips() }, null, 2));

writeZipSync(outDir, zipPath);
const checksum = `sha256:${createHash("sha256").update(fs.readFileSync(zipPath)).digest("hex")}`;
const finalizedManifest = JSON.parse(fs.readFileSync(path.join(outDir, "content-manifest.json"), "utf8"));
finalizedManifest.checksum = checksum;
finalizedManifest.cities[0].checksum = checksum;
finalizedManifest.cities[0].sizeMB = Number((fs.statSync(zipPath).size / (1024 * 1024)).toFixed(1));
fs.writeFileSync(path.join(outDir, "content-manifest.json"), JSON.stringify(finalizedManifest, null, 2));

console.log("Generated content package", { articles: articles.length, outDir });

function parseMarkdownPost(raw: string) {
  const frontmatter: Record<string, string | string[] | boolean | undefined> = {};
  let body = raw;

  if (raw.startsWith("---")) {
    const end = raw.indexOf("\n---", 3);
    if (end !== -1) {
      const fmText = raw.slice(3, end).trim();
      const lines = fmText.split("\n");
      let index = 0;

      while (index < lines.length) {
        const line = lines[index];
        const match = line.match(/^([A-Za-z0-9_-]+):\s*(.*)$/);
        if (!match) {
          index += 1;
          continue;
        }
        const [, key, rawValue] = match;
        const trimmed = rawValue.trim();

        if (trimmed === "|" || trimmed === ">") {
          const linesAcc: string[] = [];
          index += 1;
          while (index < lines.length && lines[index].startsWith("  ")) {
            linesAcc.push(lines[index].trimStart());
            index += 1;
          }
          frontmatter[key] = linesAcc.join("\n");
          continue;
        }

        if (trimmed === "" && index + 1 < lines.length && /^\s*-\s+/.test(lines[index + 1])) {
          const items: string[] = [];
          index += 1;
          while (index < lines.length) {
            const itemLine = lines[index];
            const itemMatch = itemLine.match(/^\s*-\s+(.*)$/);
            if (!itemMatch) break;
            items.push(itemMatch[1].trim());
            index += 1;
          }
          frontmatter[key] = items;
          continue;
        }

        if (trimmed.startsWith("[") && !trimmed.startsWith("['") && !trimmed.startsWith('["')) {
          const linesAcc: string[] = [trimmed];
          index += 1;
          while (index < lines.length) {
            const nextLine = lines[index];
            if (!nextLine.trim().startsWith("-") && !nextLine.trim().startsWith("]")) {
              break;
            }
            linesAcc.push(nextLine);
            index += 1;
            if (nextLine.trim() === "]") break;
          }
          frontmatter[key] = parseFrontmatterValue(linesAcc.join("\n").trim());
          continue;
        }

        if ((trimmed.startsWith("'") || trimmed.startsWith('"')) && !trimmed.endsWith(trimmed[0])) {
          const quote = trimmed[0];
          let value = trimmed.slice(1);
          index += 1;
          while (index < lines.length) {
            const nextLine = lines[index];
            if (nextLine.includes(quote) && !nextLine.endsWith("\\")) {
              value += "\n" + nextLine.slice(0, nextLine.lastIndexOf(quote));
              index += 1;
              break;
            }
            value += "\n" + nextLine;
            index += 1;
          }
          frontmatter[key] = parseFrontmatterValue(quote + value + quote);
          continue;
        }

        frontmatter[key] = parseFrontmatterValue(trimmed);
        index += 1;
      }

      body = raw.slice(end + 4).trimStart();
    }
  }

  return { frontmatter, body };
}

function writeZipSync(rootDir: string, destination: string) {
  const paths: string[] = [];
  const walk = (directory: string) => {
    for (const entry of fs.readdirSync(directory)) {
      const entryPath = path.join(directory, entry);
      const stat = fs.statSync(entryPath);
      if (stat.isDirectory()) {
        walk(entryPath);
      } else if (entryPath !== destination) {
        paths.push(entryPath);
      }
    }
  };

  walk(rootDir);
  const chunks: Buffer[] = [];

  for (const filePath of paths.sort()) {
    const relative = path.relative(rootDir, filePath).split(path.sep).join("/");
    chunks.push(Buffer.from(`\n${relative}\n`));
    chunks.push(fs.readFileSync(filePath));
  }

  fs.writeFileSync(destination, gzipSync(Buffer.concat(chunks)));
}

function parseFrontmatterValue(raw: string): string | string[] | boolean | undefined {
  if (raw.startsWith("'") && raw.endsWith("'")) {
    return raw.slice(1, -1).replace(/''/g, "'");
  }
  if (raw.startsWith('"') && raw.endsWith('"')) {
    return raw.slice(1, -1);
  }
  if (raw === "true") return true;
  if (raw === "false") return false;
  if (!Number.isNaN(Number(raw)) && raw !== "") return Number(raw);
  if (raw.startsWith("[") || raw.startsWith("{")) {
    try {
      return JSON.parse(raw);
    } catch {
      return raw;
    }
  }
  return raw;
}


/// Keep the website's real photography: first ≤6 images per post, with alt text.
function extractImages(body: string): { src: string; alt: string }[] {
  const images: { src: string; alt: string }[] = [];
  const tagRe = /<img\b[^>]*>/gi;
  for (const tag of body.match(tagRe) ?? []) {
    const src = tag.match(/src="([^"]+)"/)?.[1];
    const alt = tag.match(/alt="([^"]*)"/)?.[1] ?? "";
    if (src && src.startsWith("/images/")) images.push({ src, alt });
    if (images.length >= 6) break;
  }
  for (const m of body.matchAll(/!\[([^\]]*)\]\((\/images\/[^)\s]+)\)/g)) {
    if (images.length >= 6) break;
    if (!images.some((i) => i.src === m[2])) images.push({ src: m[2], alt: m[1] });
  }
  return images;
}

function stripHtmlAndFences(markdown: string): string {
  let text = markdown
    .replace(/<figure[\s\S]*?<\/figure>/gi, "")
    .replace(/<script[\s\S]*?<\/script>/gi, "")
    .replace(/<style[\s\S]*?<\/style>/gi, "")
    .replace(/<\/?[^>]+(>|$)/g, "");

  const fences: string[] = [];
  text = text.replace(/```[\s\S]*?```/g, (block) => {
    fences.push(block);
    return `[Code block ${fences.length}]`;
  });

  return text.replace(/\n{3,}/g, "\n\n").trim();
}

function compactText(text: string, maxLength: number): string {
  return text.replace(/\s+/g, " ").trim().slice(0, maxLength);
}

// Minimal YAML subset parser for src/data/places.yaml.
// Supports the shapes this file uses: nested maps, block sequences, inline
// [a, b] arrays, quoted scalars, and comments. Not a general YAML parser.
function parseSimpleYaml(text: string): any {
  const lines = text.split("\n").filter((l) => !l.trim().startsWith("#"));
  let index = 0;

  function parseBlock(indent: number): any {
    // Decide list vs map by the first meaningful line at this indent.
    const probe = lines[index]?.match(/^(\s*)-(?:\s|$)/);
    const isList = probe && probe[1].length === indent;
    if (isList) {
      const items: any[] = [];
      while (index < lines.length) {
        const line = lines[index];
        const m = line.match(/^(\s*)-(?:\s+(.*))?$/);
        if (!m || m[1].length !== indent) break;
        index += 1;
        if (m[2] === undefined || m[2] === "") {
          items.push(parseBlock(indent + 1));
        } else if (/^[^:#]+:/.test(m[2]) && !m[2].startsWith("'") && !m[2].startsWith('"')) {
          // inline "- key: value" — parse as map with that first entry
          const obj: any = {};
          const kv = m[2].match(/^([^:]+):\s*(.*)$/)!;
          obj[kv[1].trim()] = scalar(kv[2]);
          while (index < lines.length) {
            const next = lines[index];
            if (next.trim() === "") { index += 1; continue; }
            const nm = next.match(/^(\s*)([A-Za-z0-9_-]+):\s*(.*)$/);
            if (!nm || nm[1].length <= indent) break;
            index += 1;
            if (nm[3] === "") obj[nm[2]] = parseBlock(nm[1].length + 1);
            else obj[nm[2]] = scalar(nm[3]);
          }
          items.push(obj);
        } else {
          items.push(scalar(m[2]));
        }
      }
      return items;
    }

    const obj: any = {};
    while (index < lines.length) {
      const line = lines[index];
      const m = line.match(/^(\s*)([A-Za-z0-9_-]+):\s*(.*)$/);
      if (!m || m[1].length !== indent) {
        if (line.trim() === "" ) { index += 1; continue; }
        break;
      }
      index += 1;
      if (m[3] === "") {
        obj[m[2]] = parseBlock(indent + 2);
      } else {
        obj[m[2]] = scalar(m[3]);
      }
    }
    return obj;
  }

  function scalar(raw: string): any {
    const v = raw.trim();
    if (v.startsWith("[") && v.endsWith("]")) {
      return v.slice(1, -1).split(",").map((s) => scalar(s)).filter((s) => s !== "");
    }
    if ((v.startsWith("'") && v.endsWith("'")) || (v.startsWith('"') && v.endsWith('"'))) {
      return v.slice(1, -1);
    }
    return v;
  }

  return parseBlock(0);
}

function loadWebsitePlaces(): any[] {
  const yamlPath = path.join(websiteDir, "src", "data", "places.yaml");
  if (!fs.existsSync(yamlPath)) return [];
  const parsed = parseSimpleYaml(fs.readFileSync(yamlPath, "utf8"));
  return Array.isArray(parsed?.places) ? parsed.places : [];
}

function placesFromData(): any[] {
  return loadWebsitePlaces().map((p: any) => ({
    id: p.id,
    name: p.name,
    category: p.category,
    district: p.district,
    tags: Array.isArray(p.tags) ? p.tags : [],
    coordinate: {
      id: generateId(),
      latitude: Number(p.latitude),
      longitude: Number(p.longitude),
    },
    address: p.address ?? "",
    hours: p.hours ?? null,
    ticket: p.ticket ?? null,
    metro: p.metro ?? null,
    timeNeeded: p.timeNeeded ?? null,
    paymentMethods: Array.isArray(p.paymentMethods) ? p.paymentMethods : [],
    englishFriendly: p.englishFriendly !== false,
    localTips: p.localTips ?? null,
    post: p.post ?? null,
    updatedAt: now,
    cityId: "wuhan",
    media: { id: generateId(), coverImage: null },
  }));
}

function existingPlaces() {
  return [
    {
      id: "place-hubei-museum",
      name: "Hubei Provincial Museum",
      category: "museum",
      district: "Wuchang",
      tags: ["history", "culture"],
      coordinate: { id: generateId(), latitude: 30.5613, longitude: 114.4122 },
      address: "156 Donghu Rd, Wuchang District, Wuhan",
      hours: "Tue-Sun 09:00-17:00",
      paymentMethods: ["Mobile pay", "Card", "Cash"],
      englishFriendly: true,
      localTips: "Bring passport/ID and arrive early for the bell exhibit.",
      updatedAt: now,
      cityId: "wuhan",
      media: { id: generateId(), coverImage: null },
    },
    {
      id: "place-east-lake",
      name: "East Lake",
      category: "park",
      district: "Hongshan",
      tags: ["nature", "cycling"],
      coordinate: { id: generateId(), latitude: 30.5488, longitude: 114.4121 },
      address: "East Lake Scenic Area, Hongshan District, Wuhan",
      hours: "Open 24 hours",
      paymentMethods: ["Card", "Cash"],
      englishFriendly: true,
      localTips: "Use the cycling path near Luojiashan entrance.",
      updatedAt: now,
      cityId: "wuhan",
      media: { id: generateId(), coverImage: null },
    },
    {
      id: "place-yellow-crane-tower",
      name: "Yellow Crane Tower",
      category: "landmark",
      district: "Wuchang",
      tags: ["history", "viewpoint"],
      coordinate: { id: generateId(), latitude: 30.5495, longitude: 114.3025 },
      address: "1 Snake Hill Rd, Wuchang District, Wuhan",
      hours: "08:30-17:00",
      paymentMethods: ["Card", "Mobile pay"],
      englishFriendly: true,
      localTips: "Buy tickets early and go at sunset for skyline views.",
      updatedAt: now,
      cityId: "wuhan",
      media: { id: generateId(), coverImage: null },
    },
    {
      id: "place-jianghan-road",
      name: "Jianghan Road and Bund",
      category: "neighborhood",
      district: "Jianghan",
      tags: ["shopping", "food", "walking"],
      coordinate: { id: generateId(), latitude: 30.5807, longitude: 114.2829 },
      address: "Jianghan Road Pedestrian Street, Jianghan District, Wuhan",
      hours: "Open 24 hours",
      paymentMethods: ["Cash", "Card", "Mobile pay"],
      englishFriendly: true,
      localTips: "Morning and evenings are quieter than midday.",
      updatedAt: now,
      cityId: "wuhan",
      media: { id: generateId(), coverImage: null },
    },
    {
      id: "place-wuhan-museum",
      name: "Wuhan Museum",
      category: "museum",
      district: "Qiaokou",
      tags: ["history", "culture"],
      coordinate: { id: generateId(), latitude: 30.5818, longitude: 114.2673 },
      address: "188 Qiaokou Rd, Qiaokou District, Wuhan",
      hours: "Tue-Sun 09:00-17:00",
      paymentMethods: ["Card", "Cash"],
      englishFriendly: true,
      localTips: "Use this as a quick overview of Hubei history before the provincial museum.",
      updatedAt: now,
      cityId: "wuhan",
      media: { id: generateId(), coverImage: null },
    },
    {
      id: "place-wuhan-marco-polo-hotel",
      name: "Wuhan Marco Polo",
      category: "hotel",
      district: "Jianghan",
      tags: ["hotel", "river-view", "bund"],
      coordinate: { id: generateId(), latitude: 30.5914, longitude: 114.2891 },
      address: "5 Wuhan Bund, Jianghan District, Wuhan",
      hours: "Check-in 14:00, check-out 12:00",
      paymentMethods: ["Mobile pay", "Card", "Cash"],
      englishFriendly: true,
      localTips: "Ask for a Yangtze-facing room for the Bund skyline view at dusk.",
      updatedAt: now,
      cityId: "wuhan",
      media: { id: generateId(), coverImage: null },
    },
  ];
}

function existingTips() {
  return [
    { id: "tip-transit", category: "transport", title: "Use metro first", body: "Metro is the easiest option for visitors; taxis work well too. Avoid buses if you cannot read route numbers.", priority: "high", offlineCapable: true, updatedAt: now, cityIds: ["wuhan"] },
    { id: "tip-payment", category: "payment", title: "Bring payment backup", body: "Keep UnionPay or Visa on hand and some cash; Alipay and WeChat Pay may still need a linked local ID.", priority: "high", offlineCapable: true, updatedAt: now, cityIds: ["wuhan"] },
    { id: "tip-network", category: "connectivity", title: "Prepare connectivity early", body: "Buy an eSIM, portable hotspot, or airport SIM before leaving the terminal; public WiFi often needs a local number.", priority: "high", offlineCapable: true, updatedAt: now, cityIds: ["wuhan"] },
    { id: "tip-language", category: "language", title: "Save key phrases", body: "Save ready phrases: hello Nǐ hǎo, thanks Xièxiè, how much Duōshǎo qián, this one Zhège.", priority: "high", offlineCapable: true, updatedAt: now, cityIds: ["wuhan"] },
    { id: "tip-emergency", category: "safety", title: "Keep emergency numbers", body: "Police 110, ambulance 120, fire 119. Save a screenshot of these numbers before you lose signal.", priority: "high", offlineCapable: true, updatedAt: now, cityIds: ["wuhan"] },
    { id: "tip-translation", category: "language", title: "Use offline translation", body: "Download offline translation packs before travel; live translation often fails with poor signal.", priority: "high", offlineCapable: true, updatedAt: now, cityIds: ["wuhan"] },
    { id: "tip-sim", category: "connectivity", title: "Pick a SIM option that fits your phone", body: "Check eSIM support before you fly; if your phone is locked or old, buy a physical SIM at the airport instead.", priority: "high", offlineCapable: true, updatedAt: now, cityIds: ["wuhan"] },
    { id: "tip-cash", category: "payment", title: "Withdraw cash for small vendors", body: "Many breakfast stalls and small shops still prefer cash. Use ATMs inside banks or metro stations.", priority: "medium", offlineCapable: true, updatedAt: now, cityIds: ["wuhan"] },
    { id: "tip-plug", category: "gear", title: "Bring the right plug adapter", body: "Wuhan uses 220V Chinese outlets. A compact universal adapter avoids charger problems at your hotel.", priority: "medium", offlineCapable: true, updatedAt: now, cityIds: ["wuhan"] },
    { id: "tip-restroom", category: "facilities", title: "Find restrooms early", body: "Malls, metro stations, and large malls usually have restrooms; smaller street areas may not show signs in English.", priority: "medium", offlineCapable: true, updatedAt: now, cityIds: ["wuhan"] },
    { id: "tip-water", category: "health", title: "Stay cool in summer", body: "Carry water, use air conditioning, and rest during midday in summer; Wuhan humidity rises quickly.", priority: "medium", offlineCapable: true, updatedAt: now, cityIds: ["wuhan"] },
    { id: "tip-hospital", category: "health", title: "Save a hospital route offline", body: "Save the address or screenshot of the nearest international clinic or major hospital before you need it.", priority: "medium", offlineCapable: true, updatedAt: now, cityIds: ["wuhan"] },
  ];
}

function generateId() {
  return "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, (char) => {
    const random = (Math.random() * 16) | 0;
    const value = char === "x" ? random : (random & 0x3) | 0x8;
    return value.toString(16);
  });
}

type Article = {
  id: string;
  slug: string;
  title: string;
  summary: string;
  publishedAt: string;
  updatedAt: string;
  tags: string[];
  offlineCapable: boolean;
  contentURL: string;
  cityIds: string[];
  canonicalURL: string;
  website: string;
  bodyBlocks: { type: string; value: string }[];
};

type Record<T> = { [key: string]: T };
