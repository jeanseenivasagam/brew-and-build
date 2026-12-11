// Helper for t3-mod.ps1. Unofficial: not affiliated with, endorsed by, or maintained by T3 Tools, Inc.
//
//   node t3mod.cjs inspect <appDir>                     -> JSON about an installed T3 Code app
//   node t3mod.cjs overlay <stockAppDir> <outAppDir> <repoDir>
//                                                       -> copies the app and swaps in rebuilt bundles
"use strict";

const fs = require("node:fs");
const path = require("node:path");

// Public, build-time values the official client bakes in for T3 Connect sign-in and relay tracing.
// They are read from the user's own installed app and never stored in this repository.
// VITE_HTTP_URL and VITE_WS_URL are deliberately absent: baking an origin breaks remote access.
const PUBLIC_ENV_KEYS = [
  "VITE_CLERK_PUBLISHABLE_KEY",
  "VITE_CLERK_JWT_TEMPLATE",
  "VITE_CLERK_CLI_OAUTH_CLIENT_ID",
  "VITE_T3CODE_RELAY_URL",
  "VITE_RELAY_OTLP_TRACES_URL",
  "VITE_RELAY_OTLP_TRACES_DATASET",
  "VITE_RELAY_OTLP_TRACES_TOKEN",
];

// Electron's fuse wire: a sentinel, a version byte, a length byte, then one byte per fuse ("0"/"1").
const FUSE_SENTINEL = Buffer.from("dL7pKGdnNz796PbbjQWNKmHXBZaB9tsX");
const FUSE_NAMES = [
  "RunAsNode",
  "EnableCookieEncryption",
  "EnableNodeOptionsEnvironmentVariable",
  "EnableNodeCliInspectArguments",
  "EnableEmbeddedAsarIntegrityValidation",
  "OnlyLoadAppFromAsar",
  "LoadBrowserProcessSpecificV8Snapshot",
  "GrantFileProtocolExtraPrivileges",
];

// What each archive gets from the rebuilt checkout. Everything else stays byte-identical.
const OVERLAYS = [
  { archive: "app.asar", prefix: "apps/desktop/dist-electron" },
  { archive: "server.asar", prefix: "apps/server/dist" },
];

// Strings only the patched bundles contain, to prove the overlay carries the mod.
const MOD_MARKERS = ["Click again to clear", "Subscription quota"];

function fail(message) {
  process.stderr.write(`t3mod: ${message}\n`);
  process.exit(1);
}

function readAsarHeader(archive) {
  const fd = fs.openSync(archive, "r");
  try {
    const sizes = Buffer.alloc(8);
    fs.readSync(fd, sizes, 0, 8, 0);
    const headerSize = sizes.readUInt32LE(4);
    const pickle = Buffer.alloc(headerSize);
    fs.readSync(fd, pickle, 0, headerSize, 8);
    const jsonLength = pickle.readUInt32LE(4);
    return {
      header: JSON.parse(pickle.toString("utf8", 8, 8 + jsonLength)),
      dataOffset: 8 + headerSize,
    };
  } finally {
    fs.closeSync(fd);
  }
}

/** Every file in an archive as [posixPath, entry]. */
function listAsarFiles(header) {
  const files = [];
  const walk = (node, prefix) => {
    for (const [name, entry] of Object.entries(node.files ?? {})) {
      const full = prefix ? `${prefix}/${name}` : name;
      if (entry.files) walk(entry, full);
      else if (!entry.link) files.push([full, entry]);
    }
  };
  walk(header, "");
  return files;
}

function readAsarFile(archive, parsed, entry, posixPath) {
  if (entry.unpacked) {
    return fs.readFileSync(path.join(`${archive}.unpacked`, ...posixPath.split("/")));
  }
  const fd = fs.openSync(archive, "r");
  try {
    const buffer = Buffer.alloc(entry.size);
    fs.readSync(fd, buffer, 0, entry.size, parsed.dataOffset + Number(entry.offset));
    return buffer;
  } finally {
    fs.closeSync(fd);
  }
}

function findExecutable(appDir) {
  const matches = fs
    .readdirSync(appDir)
    .filter((name) => /^T3 Code.*\.exe$/i.test(name) && !/uninstall/i.test(name));
  if (matches.length !== 1) {
    fail(`expected one "T3 Code*.exe" in ${appDir}, found ${matches.length}`);
  }
  return matches[0];
}

function readFuses(exePath) {
  const binary = fs.readFileSync(exePath);
  const at = binary.indexOf(FUSE_SENTINEL);
  if (at < 0) return null;
  const length = binary[at + FUSE_SENTINEL.length + 1];
  const start = at + FUSE_SENTINEL.length + 2;
  const fuses = {};
  for (let i = 0; i < length && i < FUSE_NAMES.length; i += 1) {
    fuses[FUSE_NAMES[i]] = binary[start + i] === 0x31;
  }
  return fuses;
}

function fingerprintOf(appDir, exeName) {
  const parts = [exeName, "resources/app.asar", "resources/server.asar"].map((relative) => {
    const file = path.join(appDir, ...relative.split("/"));
    if (!fs.existsSync(file)) return `${relative}:missing`;
    const stat = fs.statSync(file);
    return `${relative}:${stat.size}:${Math.floor(stat.mtimeMs)}`;
  });
  return parts.join("|");
}

function readPublicEnv(resources) {
  const archive = fs.existsSync(path.join(resources, "server.asar"))
    ? path.join(resources, "server.asar")
    : path.join(resources, "app.asar");
  const parsed = readAsarHeader(archive);
  const values = {};
  for (const [file, entry] of listAsarFiles(parsed.header)) {
    if (!/\/dist\/client\/assets\/[^/]+\.js$/.test(file)) continue;
    const text = readAsarFile(archive, parsed, entry, file).toString("utf8");
    if (!text.includes("VITE_CLERK_PUBLISHABLE_KEY:")) continue;
    for (const match of text.matchAll(/(VITE_[A-Z0-9_]+):`([^`]*)`/g)) {
      if (PUBLIC_ENV_KEYS.includes(match[1]) && match[2].length > 0) values[match[1]] = match[2];
    }
    if (Object.keys(values).length > 0) break;
  }
  return values;
}

function inspect(appDir) {
  const resources = path.join(appDir, "resources");
  const appAsar = path.join(resources, "app.asar");
  if (!fs.existsSync(appAsar)) fail(`no resources\\app.asar in ${appDir}`);
  const exeName = findExecutable(appDir);
  const parsed = readAsarHeader(appAsar);
  const pkgEntry = parsed.header.files?.["package.json"];
  if (!pkgEntry) fail(`no package.json inside ${appAsar}`);
  const pkg = JSON.parse(readAsarFile(appAsar, parsed, pkgEntry, "package.json").toString("utf8"));
  const commit = typeof pkg.t3codeCommitHash === "string" ? pkg.t3codeCommitHash : null;
  if (!commit || !/^[0-9a-f]{7,40}$/.test(commit)) {
    fail(`${appAsar} has no t3codeCommitHash; is this an official T3 Code build?`);
  }
  return {
    appDir,
    exe: exeName,
    version: pkg.version,
    commit,
    hasServerAsar: fs.existsSync(path.join(resources, "server.asar")),
    fuses: readFuses(path.join(appDir, exeName)),
    fingerprint: fingerprintOf(appDir, exeName),
    publicEnv: readPublicEnv(resources),
  };
}

function walkFiles(root) {
  const out = [];
  const visit = (dir, prefix) => {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
      const relative = prefix ? `${prefix}/${entry.name}` : entry.name;
      if (entry.isDirectory()) visit(path.join(dir, entry.name), relative);
      else out.push(relative);
    }
  };
  visit(root, "");
  return out;
}

async function overlay(stockDir, outDir, repoDir, bundleDir = repoDir) {
  const info = inspect(stockDir);
  if (info.fuses?.EnableEmbeddedAsarIntegrityValidation) {
    fail(
      "this T3 Code build validates its asar archives, so an overlay would not start. " +
        "This mod does not patch executables; wait for a mod update.",
    );
  }
  if (!info.hasServerAsar) fail("this T3 Code build has no server.asar; the mod expects one");
  let asar;
  try {
    asar = require(
      require.resolve("@electron/asar", {
        paths: [path.join(bundleDir, "scripts"), path.join(repoDir, "scripts")],
      }),
    );
  } catch {
    fail(`could not load @electron/asar from ${repoDir}; run the dependency install first`);
  }

  fs.rmSync(outDir, { recursive: true, force: true });
  // app-update.yml stays: the mod's updater installs releases into the stock folder (NSIS uses
  // the install location it recorded), then t3-mod finish rebuilds this copy for them.
  fs.cpSync(stockDir, outDir, { recursive: true });

  const report = [];
  for (const { archive, prefix } of OVERLAYS) {
    const stockArchive = path.join(stockDir, "resources", archive);
    const outArchive = path.join(outDir, "resources", archive);
    const buildDir = path.join(bundleDir, ...prefix.split("/"));
    if (!fs.existsSync(buildDir)) fail(`missing build output ${buildDir}`);

    const stock = readAsarHeader(stockArchive);
    const stockFiles = new Map(listAsarFiles(stock.header));
    const unpacked = [...stockFiles].filter(([, entry]) => entry.unpacked).map(([file]) => file);
    if (unpacked.some((file) => file.startsWith(`${prefix}/`))) {
      fail(`${archive} unpacks files under ${prefix}; the overlay cannot replace them safely`);
    }

    const stage = `${outDir}.stage-${archive}`;
    fs.rmSync(stage, { recursive: true, force: true });
    asar.extractAll(stockArchive, stage);
    fs.rmSync(path.join(stage, ...prefix.split("/")), { recursive: true, force: true });
    // Stock ships no source maps; ours would add some 190 MB to copy and scan on every update.
    fs.cpSync(buildDir, path.join(stage, ...prefix.split("/")), {
      recursive: true,
      filter: (source) => !source.endsWith(".map"),
    });
    fs.rmSync(outArchive, { force: true });
    fs.rmSync(`${outArchive}.unpacked`, { recursive: true, force: true });
    // The same unpack globs the official build uses, so natives keep their real paths.
    const unpack = unpacked.length > 0 ? `{${unpacked.map((file) => `**/${file}`).join(",")}}` : undefined;
    await asar.createPackageWithOptions(stage, outArchive, unpack ? { unpack } : {});
    fs.rmSync(stage, { recursive: true, force: true });

    // Verify: untouched entries are identical, replaced entries match the build, natives stay unpacked.
    const rebuilt = new Map(listAsarFiles(readAsarHeader(outArchive).header));
    for (const [file, entry] of stockFiles) {
      if (file.startsWith(`${prefix}/`)) continue;
      const next = rebuilt.get(file);
      if (!next) fail(`${archive} lost ${file}`);
      if (Boolean(next.unpacked) !== Boolean(entry.unpacked)) fail(`${archive} moved ${file}`);
      if (entry.unpacked) {
        // Release builds sign unpacked natives after packing, so the stock header's size is stale.
        // Compare with the file that ships beside the archive instead.
        const shipped = path.join(`${stockArchive}.unpacked`, ...file.split("/"));
        if (next.size !== fs.statSync(shipped).size) fail(`${archive} changed native ${file}`);
        continue;
      }
      if (next.size !== entry.size) fail(`${archive} changed ${file}`);
      if (entry.integrity && next.integrity && entry.integrity.hash !== next.integrity.hash) {
        fail(`${archive} changed the contents of ${file}`);
      }
    }
    const built = walkFiles(buildDir).filter((file) => !file.endsWith(".map"));
    for (const file of built) {
      const next = rebuilt.get(`${prefix}/${file}`);
      const size = fs.statSync(path.join(buildDir, ...file.split("/"))).size;
      if (!next || next.size !== size) fail(`${archive} is missing rebuilt ${prefix}/${file}`);
    }
    report.push({ archive, replaced: prefix, files: built.length, unpacked: unpacked.length });
  }

  const server = path.join(outDir, "resources", "server.asar");
  const serverParsed = readAsarHeader(server);
  const found = new Set();
  for (const [file, entry] of listAsarFiles(serverParsed.header)) {
    if (!/^apps\/server\/dist\/client\/assets\/[^/]+\.js$/.test(file)) continue;
    const text = readAsarFile(server, serverParsed, entry, file).toString("utf8");
    for (const marker of MOD_MARKERS) if (text.includes(marker)) found.add(marker);
  }
  const missing = MOD_MARKERS.filter((marker) => !found.has(marker));
  if (missing.length > 0) fail(`the rebuilt client lacks the mod (missing: ${missing.join(", ")})`);

  return { stock: { version: info.version, commit: info.commit }, archives: report };
}

async function main() {
  const [command, ...args] = process.argv.slice(2);
  if (command === "inspect" && args.length === 1) {
    process.stdout.write(`${JSON.stringify(inspect(path.resolve(args[0])))}\n`);
    return;
  }
  if (command === "overlay" && (args.length === 3 || args.length === 4)) {
    const [stockDir, outDir, repoDir, bundleDir] = args.map((arg) => path.resolve(arg));
    process.stdout.write(`${JSON.stringify(await overlay(stockDir, outDir, repoDir, bundleDir))}\n`);
    return;
  }
  fail("usage: t3mod.cjs inspect <appDir> | overlay <stockAppDir> <outAppDir> <repoDir> [bundleDir]");
}

main().catch((error) => fail(error instanceof Error ? (error.stack ?? error.message) : String(error)));
