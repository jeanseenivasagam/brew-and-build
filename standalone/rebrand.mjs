// Turns a checked-out, mod-patched T3 Code tree into Brew & Build: user-facing names, links, icons
// and translation keys. Internal names (t3_* tools, t3/ branches, @t3tools packages) stay.
// Run once, on a throwaway checkout, right before the build. usage: node rebrand.mjs <repo root>
import { execFileSync, spawnSync } from "node:child_process";
import { copyFileSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(process.argv[2] ?? ".");
const assets = join(dirname(fileURLToPath(import.meta.url)), "assets");
const NAME = "Brew & Build";
const REPO = "jeanseenivasagam/brew-and-build";
const REPO_URL = `https://github.com/${REPO}`;

const read = (file) => readFileSync(join(root, file), "utf8");
const write = (file, text) => writeFileSync(join(root, file), text);

// Attribution that must keep the upstream names.
const KEEP = [
  /based\s+on\s+the\s+T3\s+Code\s+source\s+code/g,
  /maintained\s+by\s+T3\s+Tools,\s+Inc\./g,
  /(?:Portions )?Copyright \(c\) 2026 T3 Tools/g,
  /fork of T3 Code/g,
  // The upstream release this build is based on, shown in About.
  /T3 Code(?= \d+\.\d+\.\d+)/g,
  // Commit messages of checkpoints, which earlier installs wrote too.
  /`t3 checkpoint(?: turn start)? ref=/g,
  // A $schema address checked into people's repositories; an internal name like t3.json.
  /https:\/\/t3\.codes\/schema\/t3\.json/g,
];

const LINKS = [
  [/https:\/\/t3\.codes\/install\.(?:sh|ps1)/g, `${REPO_URL}/releases`],
  // Addresses named in prose. The full URL of the hosted app stays where code compares against it.
  [/(?<![\w/@.-])app\.t3\.codes\b/g, "the hosted web app"],
  [/(?<![\w/@.-])t3\.chat\b/g, "the linked chat site"],
  [/\bnoreply@t3\.codes\b/g, "noreply@brewandbuild.invalid"],
  [/https:\/\/t3\.codes\/(?:download|mobile)/g, `${REPO_URL}/releases/latest`],
  [/https:\/\/t3\.codes\/privacy-policy/g, `${REPO_URL}#privacy`],
  [/https:\/\/t3\.codes\/terms-of-service#liability/g, `${REPO_URL}/blob/main/LICENSE`],
  [/https:\/\/t3\.codes\/docs\/custom-frontends/g, `${REPO_URL}#readme`],
  [/https:\/\/t3\.codes(?![\w./-]*[\w-])\/?/g, REPO_URL],
  [/https:\/\/t3\.chat\/settings\/subscription/g, "https://hosted-app.invalid"],
];

function rename(text) {
  const kept = [];
  for (const pattern of KEEP) {
    text = text.replace(pattern, (match) => `\u0000${kept.push(match) - 1}\u0000`);
  }
  for (const [pattern, to] of LINKS) text = text.replace(pattern, to);
  text = text
    .replace(/T3%20Code/g, "Brew%20%26%20Build")
    // JSX text wraps, so the two words can be a line apart.
    .replace(/\bT3(?:-|\s+)Code\b/g, NAME)
    .replace(/\bT3\s+Connect\b/g, `${NAME} Connect`)
    .replace(/\bT3\s+Chat\b/g, "the linked chat service")
    .replace(/\bT3\s+Tools\b/g, "the upstream developers")
    .replace(
      /\bT3(?=(?:'s\b|\s+(?!extends\b)(?:[a-z]|MCP\b|OpenCode\b|Server\b|URLs\b)|-(?:owned|managed|launched|first)\b))/g,
      NAME,
    )
    .replace(/(?<=[a-z] )T3(?=[.,;:](?:\s|["'`<)]|$))/gm, NAME)
    // The command in PATH is `brewandbuild`; `t3/` branches and `t3_` tools do not match.
    .replace(/(\\?`)t3(?=(?: [a-z<$-]|\\?`))/g, "$1brewandbuild")
    .replace(/(<code className="font-mono">)t3(<\/code>)/g, "$1brewandbuild$2");
  // The command, named without backticks.
  text = text
    .replace(/\bt3(?= command\b)/g, "brewandbuild")
    .replace(/\b(Could not (?:install|remove|add)|Another) t3\b/g, "$1 brewandbuild");
  return text.replace(/\u0000(\d+)\u0000/g, (_, index) => kept[Number(index)]);
}

// Places the general rules get wrong. Each must still exist, so an upstream change stops the build.
function edit(file, from, to) {
  const text = read(file);
  const next = typeof from === "string" ? text.split(from).join(to) : text.replace(from, to);
  if (next === text) throw new Error(`rebrand: nothing to replace in ${file}: ${from}`);
  write(file, next);
}

// About says which T3 Code release this is, from the same file the build reads it from.
const upstream = JSON.parse(readFileSync(join(dirname(fileURLToPath(import.meta.url)), "upstream.json"), "utf8"));
edit("packages/shared/src/brandNotice.ts", "T3 Code 0.0.0", `T3 Code ${upstream.version}`);

// A theme named after the upstream chat site; the general rule would call it "the linked chat service".
edit("packages/shared/src/themePalettes.ts", 'label: "T3 Chat"', 'label: "Berry"');

// `&` is not allowed raw in the XML these two files write.
edit("apps/server/src/policy/policyTemplates.ts", /\bT3 Code\b/g, "Brew and Build");
edit("apps/server/src/cloud/bootService.ts", "<Description>T3 Code server</Description>", "<Description>Brew and Build server</Description>");
// A background service of our own, so it never replaces one a T3 Code install set up.
edit("apps/server/src/cloud/bootService.ts", 'BOOT_SERVICE_NAME = "t3code"', 'BOOT_SERVICE_NAME = "brewandbuild"');
edit("apps/server/src/cloud/bootService.ts", '"com.t3tools.t3code.service"', '"io.github.jeanseenivasagam.brewandbuild.service"');

edit("apps/server/src/cli/invocation.ts", 'resolveCommandPath("t3")', 'resolveCommandPath("brewandbuild")');

const pages = "apps/desktop/src/window/DesktopFrontendPages.ts";
edit(pages, "T3 Tools’ liability is limited.", "The software comes with no warranty.");
edit(pages, 'msg("Terms of Service")', 'msg("License")');

const installCommands = "apps/web/src/components/InstallT3Commands.tsx";
edit(
  installCommands,
  /<p className="text-xs text-muted-foreground">macOS, Linux<\/p>[\s\S]*?install\.ps1 \| iex" \/>/,
  '<p className="text-xs text-muted-foreground">Install Brew &amp; Build on that computer from its releases page.</p>',
);
edit("apps/server/src/cli/install.ts", /const script = windows\s*\? "irm [^"]*"\s*: "curl [^"]*";/, `const script = "${REPO_URL}/releases";`);
edit("apps/server/src/cli/install.ts", "Use \\`${script}\\`, or Settings", "See ${script}, or use Settings");
edit("apps/server/src/cloud/servicePreflight.ts", /install this exact CLI: \\`curl [^`]*sh\\`\./, "install this exact CLI version: ${version}.");

// Links that only make sense on our repository.
for (const file of [
  "apps/desktop/src/app/DesktopStartupRecovery.ts",
  "packages/client-runtime/src/githubStarPrompt.ts",
  "apps/web/src/components/desktopUpdate.logic.ts",
  "apps/web/src/lib/bootError.ts",
  "apps/server/src/triage/triagePrompt.ts",
]) {
  edit(file, "pingdotgg/t3code", REPO);
}
// The source a support session clones is still upstream: our repository holds only the changes.
edit("apps/server/src/triage/triagePrompt.ts", `${REPO_URL} <source-cache-dir>`, "https://github.com/pingdotgg/t3code <source-cache-dir>");
for (const file of [
  "apps/web/src/components/settings/MultipleAccountsNote.tsx",
  "apps/web/src/components/workflows/WorkflowInbox.tsx",
  "packages/contracts/src/environmentHttp.ts",
]) {
  // The upstream docs pages have no copy here, so point at the readme instead of a missing page.
  edit(file, /https:\/\/github\.com\/pingdotgg\/t3code\/blob\/main\/docs\/[^"'`]*/, `${REPO_URL}#readme`);
}

// Translations are keyed by a hash of the English text, so renaming English moves every key.
const APPS = ["apps/web", "apps/desktop"];
const catalogDir = (app) => `${app}/src/i18n/translations`;
const LOCALES = ["de", "es", "fr", "ja", "ko", "pl", "pt-BR", "ru", "sv", "zh"];
const json = (file) => JSON.parse(read(file));
const renameValue = (value, extra = (text) => text) =>
  typeof value === "string"
    ? extra(rename(value))
    : Array.isArray(value)
      ? value.map((item) => renameValue(item, extra))
      : value;
const before = new Map(
  APPS.map((app) => [
    app,
    Object.fromEntries(["en", ...LOCALES].map((locale) => [locale, json(`${catalogDir(app)}/${locale}.json`)])),
  ]),
);

const sources = execFileSync(
  "git",
  ["ls-files", "-z", "--cached", "--others", "--exclude-standard", "apps/web", "apps/desktop/src", "apps/desktop/resources", "apps/server/src", "packages"],
  { cwd: root, maxBuffer: 1 << 26 },
)
  .toString()
  .split("\0")
  .filter(
    (file) =>
      // The first-start prompt names the app it copies data from, on purpose.
      file !== "apps/desktop/src/standaloneImport.ts" &&
      /\.(tsx?|html|css|webmanifest|svg|nsh|xml)$/.test(file) &&
      !/\.(test|story)\.|\/(testkit|fixtures|story|translations|node_modules)\//.test(file) &&
      /^apps\/web\/(public\/|index\.html$)|^apps\/desktop\/resources\/|\/src\//.test(file),
  );
let changed = 0;
for (const file of sources) {
  const text = read(file);
  const next = rename(text);
  if (next !== text) {
    write(file, next);
    changed += 1;
  }
}
console.log(`rebrand: renamed text in ${changed} files`);

// In translated text a bare "T3" is still the product name ("T3-Home", "T3 ホーム").
const bareT3 = (text) => text.replace(/(?<![A-Za-z0-9_./])T3(?![A-Za-z0-9_])/g, NAME);
// A translation of a string that now names the command says it the old way.
const bareCommand = (text) => text.replace(/(?<![A-Za-z0-9_./@])t3(?![A-Za-z0-9_@])/g, "brewandbuild");
for (const app of APPS) {
  const run = spawnSync("vp exec gt generate", { cwd: join(root, app), shell: true, stdio: "inherit" });
  if (run.status !== 0) throw new Error(`rebrand: gt generate failed in ${app}`);
  const old = before.get(app);
  const english = json(`${catalogDir(app)}/en.json`);
  const oldHashByText = new Map(
    Object.entries(old.en).map(([hash, value]) => [JSON.stringify(renameValue(value)), hash]),
  );
  for (const locale of LOCALES) {
    const out = {};
    for (const [hash, value] of Object.entries(english)) {
      const oldHash = hash in old.en ? hash : oldHashByText.get(JSON.stringify(value));
      if (oldHash !== undefined && oldHash in old[locale]) {
        const named = JSON.stringify(value).includes("brewandbuild");
        out[hash] = renameValue(old[locale][oldHash], named ? (text) => bareCommand(bareT3(text)) : bareT3);
      }
    }
    write(`${catalogDir(app)}/${locale}.json`, `${JSON.stringify(out)}\n`);
  }
  const carried = Object.values(english).length;
  console.log(`rebrand: ${app}: ${carried} English strings, ${Object.keys(json(`${catalogDir(app)}/de.json`)).length} translated (de)`);
}

// Icons. Upstream file names stay so the build scripts need no changes.
const icons = {
  "mug.ico": ["assets/prod/t3-black-windows.ico"],
  "mug-favicon.ico": ["assets/prod/t3-black-web-favicon.ico", "apps/web/public/favicon.ico"],
  "mug-16.png": ["assets/prod/t3-black-web-favicon-16x16.png", "apps/web/public/favicon-16x16.png"],
  "mug-32.png": ["assets/prod/t3-black-web-favicon-32x32.png", "apps/web/public/favicon-32x32.png"],
  "mug-180.png": ["assets/prod/t3-black-web-apple-touch-180.png", "apps/web/public/apple-touch-icon.png"],
  "mug-192.png": ["assets/prod/t3-black-web-icon-192x192.png", "apps/web/public/icon-192x192.png"],
  "mug-512.png": ["assets/prod/t3-black-web-icon-512x512.png", "apps/web/public/icon-512x512.png"],
  "mug-1024.png": ["assets/prod/black-universal-1024.png", "assets/prod/black-macos-1024.png", "assets/prod/black-ios-1024.png"],
};
for (const [from, targets] of Object.entries(icons)) {
  for (const target of targets) copyFileSync(join(assets, from), join(root, target));
}

// The Mac installer backgrounds draw the wordmark, and every build packs them.
for (const channel of ["latest", "nightly"]) {
  edit(`apps/desktop/resources/dmg/dmg-background-${channel}.svg`, /<path\b[^>]*?M33\.4509[\s\S]*?\/>/g, "");
}

// The "T3" wordmark marks tool calls in the timeline; the mug takes its place.
write(
  "apps/web/src/components/T3Wordmark.tsx",
  `import type { SVGProps } from "react";

export function T3Wordmark(props: SVGProps<SVGSVGElement>) {
  return (
    <svg {...props} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinejoin="round" strokeLinecap="round" xmlns="http://www.w3.org/2000/svg">
      <path d="M6 9v10a2 2 0 0 0 2 2h6a2 2 0 0 0 2-2V9M16 11h1.5a2.5 2.5 0 0 1 2.5 2.5v2a2.5 2.5 0 0 1-2.5 2.5H16M10 12v5M13 12v5" />
      <path d="M6 9a2.5 2.5 0 0 1 .5-4.9A3.5 3.5 0 0 1 12.5 4a3 3 0 0 1 4 4.6Q15 10 13 9q-1.5 1-3 0-2 1.2-4 0Z" />
    </svg>
  );
}
`,
);
console.log("rebrand: done");
