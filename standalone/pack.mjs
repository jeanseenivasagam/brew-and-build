// Makes the Velopack installer and update packages from an unpacked app.
// usage: node pack.mjs <win-unpacked dir> <version> <out dir> <repo root> [extra vpk options...]
// vpk is taken from $VPK, or from PATH.
import { spawnSync } from "node:child_process";
import { copyFileSync, existsSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const [appDir, version, outDir, repo, ...extra] = process.argv.slice(2).map((arg, i) => (i === 1 || i > 3 ? arg : resolve(arg)));

for (const required of [
  "BrewAndBuild.exe",
  "resources/app.asar",
  "resources/app-update.yml",
  "resources/resource-monitor/t3-resource-monitor.exe",
]) {
  if (!existsSync(join(appDir, required))) throw new Error(`pack: ${required} is missing from ${appDir}`);
}
// The licence of the code we build on, and who we are not, ship inside the app.
copyFileSync(join(repo, "LICENSE"), join(appDir, "resources", "LICENSE.txt"));
writeFileSync(
  join(appDir, "resources", "NOTICE.txt"),
  "Brew & Build is an unofficial fork based on the T3 Code source code. It is not affiliated with, endorsed by, or maintained by T3 Tools, Inc.\n",
);

// Electron names its notification shortcut after the exe's ProductName. Matching the installer's
// title makes it reuse that shortcut instead of adding a second one.
const store = join(repo, "node_modules", ".pnpm");
const resedit = readdirSync(store).find((name) => name.startsWith("resedit@"));
const ResEdit = createRequire(join(store, resedit, "node_modules", "resedit", "package.json"))("resedit");

/** Writes the "Details" tab of an exe. An exe with no version resource gets a new one. */
function stampExe(file, values) {
  const image = ResEdit.NtExecutable.from(readFileSync(file), { ignoreCert: true });
  const resources = ResEdit.NtExecutableResource.from(image);
  const [existing] = ResEdit.Resource.VersionInfo.fromEntries(resources.entries);
  const versionInfo = existing ?? ResEdit.Resource.VersionInfo.createEmpty();
  const languages = versionInfo.getAllLanguagesForStringValues();
  if (languages.length === 0) languages.push({ lang: 1033, codepage: 1200 });
  const { FileVersion, ProductVersion, ...strings } = values;
  for (const language of languages) {
    // These two set the numbers and write x.x.x.0 into the strings; the strings are then
    // overwritten with the plain version so both show the same text as the installer.
    versionInfo.setFileVersion(`${version}.0`, language.lang);
    versionInfo.setProductVersion(`${version}.0`, language.lang);
    versionInfo.setStringValues(language, { ...strings, FileVersion, ProductVersion });
  }
  versionInfo.outputToResourceEntries(resources.entries);
  resources.outputResource(image);
  writeFileSync(file, Buffer.from(image.generate()));
  return versionInfo.getStringValues(languages[0]);
}

const exe = join(appDir, "BrewAndBuild.exe");
const mainDetails = stampExe(exe, {
  ProductName: "Brew & Build",
  FileDescription: "Brew & Build",
  OriginalFilename: "BrewAndBuild.exe",
  FileVersion: version,
  ProductVersion: version,
});

// T3 Code's process monitor keeps its internal name (the app looks for that file), but it has no
// details at all, which makes it look anonymous to scanners and in Task Manager.
stampExe(join(appDir, "resources", "resource-monitor", "t3-resource-monitor.exe"), {
  ProductName: "Brew & Build",
  FileDescription: "Brew & Build resource monitor",
  CompanyName: "Brew & Build",
  InternalName: "t3-resource-monitor",
  OriginalFilename: "t3-resource-monitor.exe",
  LegalCopyright: mainDetails.LegalCopyright,
  FileVersion: version,
  ProductVersion: version,
});

// Left-overs that nothing runs in this app:
// - elevate.exe is only called by electron-updater's Windows installer path; Velopack replaces it.
// - The two copies of the process monitor inside app.asar.unpacked are build staging; the app
//   starts the one in resources/resource-monitor.
rmSync(join(appDir, "resources", "elevate.exe"), { force: true });
for (const staging of ["resources", "prod-resources"]) {
  rmSync(join(appDir, "resources", "app.asar.unpacked", "apps", "desktop", staging, "resource-monitor"), {
    recursive: true,
    force: true,
  });
}

const result = spawnSync(
  process.env.VPK ?? "vpk",
  [
    "pack",
    "--packId", "BrewAndBuild",
    // vpk writes these into XML without escaping them.
    "--packTitle", "Brew &amp; Build",
    "--packAuthors", "Brew &amp; Build",
    "--packVersion", version,
    "--packDir", appDir,
    "--runtime", "win-x64",
    "--mainExe", "BrewAndBuild.exe",
    "--icon", join(here, "assets", "mug.ico"),
    "--releaseNotes", join(here, "release-notes.md"),
    // What Setup.exe shows while it installs. Redraw it with splash.mjs.
    "--splashImage", join(here, "assets", "splash.png"),
    "--splashProgressColor", "#f59e0b",
    "--outputDir", outDir,
    ...extra,
  ],
  { stdio: "inherit" },
);
process.exit(result.status ?? 1);
