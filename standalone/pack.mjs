// Makes the Velopack installer and update packages from an unpacked app.
// usage: node pack.mjs <win-unpacked dir> <version> <out dir> <repo root> [extra vpk options...]
// vpk is taken from $VPK, or from PATH.
import { spawnSync } from "node:child_process";
import { copyFileSync, existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const [appDir, version, outDir, repo, ...extra] = process.argv.slice(2).map((arg, i) => (i === 1 || i > 3 ? arg : resolve(arg)));

for (const required of ["BrewAndBuild.exe", "resources/app.asar", "resources/app-update.yml"]) {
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
const exe = join(appDir, "BrewAndBuild.exe");
const image = ResEdit.NtExecutable.from(readFileSync(exe), { ignoreCert: true });
const resources = ResEdit.NtExecutableResource.from(image);
const [versionInfo] = ResEdit.Resource.VersionInfo.fromEntries(resources.entries);
for (const language of versionInfo.getAllLanguagesForStringValues()) {
  versionInfo.setStringValues(language, { ProductName: "Brew & Build" });
}
versionInfo.outputToResourceEntries(resources.entries);
resources.outputResource(image);
writeFileSync(exe, Buffer.from(image.generate()));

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
