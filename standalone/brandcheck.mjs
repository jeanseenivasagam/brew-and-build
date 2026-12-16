// Release gate: fails when the packed app still carries T3 branding, T3 addresses or upstream icons.
// usage: node brandcheck.mjs <win-unpacked dir> <upstream checkout with untouched assets> <node_modules with @electron/asar>
import { createHash } from "node:crypto";
import { execFileSync } from "node:child_process";
import { readdirSync, readFileSync, statSync } from "node:fs";
import { createRequire } from "node:module";
import { join, relative, resolve } from "node:path";

const [appDir, upstreamRepo, modules] = process.argv.slice(2);
const asar = createRequire(resolve(modules, "noop.js"))("@electron/asar");

const BANNED = [
  ["old name", /\bT3(?:-|\s+)(?:Code|Connect|Tools|Chat)\b(?![\w-])/g],
  ["encoded old name", /T3%20Code/g],
  ["T3 address", /\b(?:[a-z0-9-]+\.)*(?:t3\.codes|t3\.chat|t3tools\.com|ping\.gg)\b[^\s"'`)\\<]*/g],
  ["T3 logo shape", /M33\.4509\s*93V47\.56/g],
  ["analytics endpoint or key", /ingest\.t3[\w./-]*|\bphc_[A-Za-z0-9]{20,}|posthog\.com/g],
];
// The attribution the licence and the trademark policy ask for, plus internal names kept on purpose.
const ALLOWED = [
  /based\s+on\s+the\s+T3\s+Code\s+source\s+code/g,
  /maintained\s+by\s+T3\s+Tools,\s+Inc\./g,
  /(?:Portions )?Copyright(?: \(c\)| ©)? 2026 T3 Tools(?: Inc\.?)?/g,
  /fork of T3 Code/g,
  /T3 Code(?= \d+\.\d+\.\d+)/g,
  // The first-start prompt has to name the app whose data it offers to copy.
  /Copy your T3 Code data|Your T3 Code folder is not changed|Close T3 Code first|T3 Code is still running/g,
  /https:\/\/t3\.codes\/schema\/t3\.json/g,
  /https:\/\/app\.t3\.codes(?![\w./-])/g,
  // The id of upstream's GNOME extension, Linux only.
  /snap-shot@t3\.codes/g,
];

// Upstream icons, read from the commit so a rebranded working tree does not hide them.
const upstreamIcons = new Set(
  execFileSync("git", ["ls-tree", "-r", "--name-only", "HEAD", "assets/prod", "apps/web/public"], { cwd: upstreamRepo })
    .toString()
    .split("\n")
    .filter((file) => /\.(png|ico)$/.test(file) && !file.endsWith("beer-mug.png"))
    .map((file) => sha(execFileSync("git", ["show", `HEAD:${file}`], { cwd: upstreamRepo, maxBuffer: 1 << 26 }))),
);
function sha(buffer) {
  return createHash("sha256").update(buffer).digest("hex");
}

const findings = [];
let scanned = 0;
function scan(name, buffer) {
  scanned += 1;
  if (upstreamIcons.has(sha(buffer))) findings.push({ name, kind: "upstream icon", sample: "" });
  // Both encodings: Windows resources and some bundles hold UTF-16.
  for (const source of [buffer.toString("utf8"), buffer.toString("utf16le")]) {
    let text = source;
    for (const pattern of ALLOWED) text = text.replace(pattern, "");
    for (const [kind, pattern] of BANNED) {
      for (const match of text.matchAll(pattern)) {
        const sample = text.slice(Math.max(0, match.index - 50), match.index + match[0].length + 30);
        findings.push({ name, kind, sample: sample.replace(/\s+/g, " ") });
      }
    }
  }
}

function walk(dir) {
  for (const entry of readdirSync(dir)) {
    const path = join(dir, entry);
    const name = relative(appDir, path);
    if (statSync(path).isDirectory()) walk(path);
    else if (path.endsWith(".asar")) {
      for (const inner of asar.listPackage(path)) {
        const file = inner.replace(/^[\\/]/, "");
        const info = asar.statFile(path, file, false);
        // Third-party packages are not ours to rename.
        if ("files" in info || "link" in info || info.unpacked || /(^|[\\/])(node_modules|patches)[\\/]/.test(file)) continue;
        scan(`${name}:${file}`, asar.extractFile(path, file));
      }
    } else if (!/(^|[\\/])node_modules[\\/]|LICENSE|\.(pak|dat|bin|node|wasm|glb|woff2?|mp3)$/i.test(name)) {
      // Chromium's own files are skipped; the exe and dll strings are covered by their resources.
      scan(name, readFileSync(path));
    }
  }
}
walk(appDir);

const byKind = Map.groupBy(findings, (finding) => `${finding.kind} | ${finding.name}`);
for (const [key, list] of byKind) {
  console.log(`${key}  x${list.length}`);
  for (const finding of list.slice(0, 3)) if (finding.sample) console.log(`    ${finding.sample}`);
}
console.log(`brandcheck: ${scanned} files scanned, ${findings.length} findings`);
process.exit(findings.length === 0 && scanned > 0 ? 0 : 1);
