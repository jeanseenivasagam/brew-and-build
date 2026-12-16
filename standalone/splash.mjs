// Renders splash.html to the installer's splash image. Output is committed, so builds do not need this.
// usage: node splash.mjs <path to a node_modules dir containing playwright>
import { createRequire } from "node:module";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const { chromium } = createRequire(resolve(process.argv[2], "noop.js"))("playwright");
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 620, height: 360 } });
await page.goto(pathToFileURL(join(here, "splash.html")).href);
await page.evaluate(() => Promise.all([...document.images].map((image) => image.decode())));
await page.screenshot({ path: join(here, "assets", "splash.png") });
await browser.close();
