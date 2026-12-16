// Renders the Brew & Build icons from the mug SVG. Output is committed, so builds do not need this.
// usage: node icons.mjs <path to a node_modules dir containing sharp> <beer.svg> <out dir>
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { createRequire } from "node:module";
import { join, resolve } from "node:path";

const [modules, svgPath, outDir] = process.argv.slice(2);
const sharp = createRequire(resolve(modules, "noop.js"))("sharp");
const svg = readFileSync(svgPath);
mkdirSync(outDir, { recursive: true });

const png = (size) =>
  sharp(svg, { density: (72 * size) / 96 }).resize(size, size).png({ compressionLevel: 9 }).toBuffer();

async function ico(sizes) {
  const images = await Promise.all(sizes.map(png));
  const header = Buffer.alloc(6 + 16 * sizes.length);
  header.writeUInt16LE(1, 2);
  header.writeUInt16LE(sizes.length, 4);
  let offset = header.length;
  sizes.forEach((size, i) => {
    const at = 6 + 16 * i;
    header.writeUInt8(size % 256, at);
    header.writeUInt8(size % 256, at + 1);
    header.writeUInt16LE(1, at + 4);
    header.writeUInt16LE(32, at + 6);
    header.writeUInt32LE(images[i].length, at + 8);
    header.writeUInt32LE(offset, at + 12);
    offset += images[i].length;
  });
  return Buffer.concat([header, ...images]);
}

for (const size of [16, 32, 180, 192, 512, 1024]) writeFileSync(join(outDir, `mug-${size}.png`), await png(size));
writeFileSync(join(outDir, "mug.ico"), await ico([16, 24, 32, 48, 64, 128, 256]));
writeFileSync(join(outDir, "mug-favicon.ico"), await ico([16, 32, 48]));
console.log("icons written to", outDir);
