const path = require('node:path');
const sharp = require('sharp');

const outputDir = path.resolve(__dirname, '..');
const reference = path.resolve(outputDir, '../stash/E.png');
const variations = ['E1', 'E2', 'E3'];

async function renderIcon(source, output, size = 1024) {
  const ink = sharp(source);
  const metadata = await ink.metadata();
  if (metadata.format !== 'svg' || metadata.width !== 1024 || metadata.height !== 1024) {
    throw new Error(`Expected a 1024 × 1024 SVG in ${source}`);
  }
  if (!(await ink.stats()).isOpaque) {
    throw new Error(`Expected an opaque canvas in ${source}`);
  }

  const master = await ink.removeAlpha().png().toBuffer();
  await sharp(master).resize(size, size).withIccProfile('srgb').png().toFile(output);
}

async function renderContact() {
  const width = 1616;
  const height = 680;
  const tileSize = 356;
  const sampleSize = 60;
  const tileTop = 154;
  const sampleTop = 573;
  const margin = 60;
  const gap = 24;
  const inputs = [reference, ...variations.map(name => path.join(outputDir, `${name}.png`))];
  const tilePositions = inputs.map((_, index) => margin + index * (tileSize + gap));

  const surfaces = tilePositions.map(x => `
    <rect x="${x - 0.5}" y="${tileTop - 0.5}" width="${tileSize + 1}" height="${tileSize + 1}"/>
    <rect x="${x + (tileSize - sampleSize) / 2 - 0.5}" y="${sampleTop - 0.5}"
          width="${sampleSize + 1}" height="${sampleSize + 1}"/>`
  ).join('');

  const labels = ['E', ...variations].map((name, index) => `
    <text x="${tilePositions[index]}" y="132">${name}</text>`
  ).join('');

  const plate = Buffer.from(`
    <svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}">
      <rect width="100%" height="100%" fill="#efeeeb"/>
      <text x="${margin}" y="70" font-family="Georgia, serif" font-size="45" fill="#222426">Sleeve studies</text>
      <path d="M${margin} 96.5 H${width - margin} M${margin} 540.5 H${width - margin}" stroke="#cfccc5"/>
      <g fill="none" stroke="#d8d4cc">${surfaces}</g>
      <g font-family="Helvetica, sans-serif" font-size="20" font-weight="bold" fill="#222426">${labels}</g>
      <g font-family="Helvetica, sans-serif" font-size="16" fill="#635f58">
        <text x="84" y="132">Original</text>
        <text x="${margin}" y="609">60 px</text>
      </g>
    </svg>`);

  const tiles = await Promise.all(inputs.map(async (file, index) => {
    const [large, sample] = await Promise.all([tileSize, sampleSize].map(size =>
      sharp(file).resize(size, size).png().toBuffer()
    ));
    return [
      { input: large, left: tilePositions[index], top: tileTop },
      { input: sample, left: tilePositions[index] + (tileSize - sampleSize) / 2, top: sampleTop },
    ];
  }));

  await sharp(plate).composite(tiles.flat()).removeAlpha().withIccProfile('srgb').png()
    .toFile(path.join(outputDir, 'contact.png'));
}

async function main(args) {
  if (args.length > 0) {
    const [source, output, requestedSize = '1024'] = args;
    const size = Number(requestedSize);
    if (!output || !Number.isInteger(size) || size <= 0 || args.length > 3) {
      throw new Error('Usage: node render.cjs [input.svg output.png [size]]');
    }
    await renderIcon(source, output, size);
    return;
  }

  await Promise.all(variations.map(name => renderIcon(
    path.join(__dirname, `${name}.svg`),
    path.join(outputDir, `${name}.png`),
  )));
  await renderContact();
}

main(process.argv.slice(2)).catch(error => {
  console.error(error.message);
  process.exitCode = 1;
});
