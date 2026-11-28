// Open build/web in a phone-sized browser (portrait) and save a screenshot.
// node tools/phone-shot.mjs [out.png] [wait-ms]
import { chromium, devices } from 'playwright';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { extname, join } from 'node:path';

const root = new URL('../build/web/', import.meta.url).pathname;
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream',
  '.png': 'image/png', '.json': 'application/json', '.webmanifest': 'application/manifest+json' };
const server = createServer(async (req, res) => {
  const path = join(root, decodeURIComponent(new URL(req.url, 'http://x').pathname).replace(/\/$/, '/index.html'));
  let body;
  try { body = await readFile(path); } catch { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'Content-Type': types[extname(path)] || 'application/octet-stream' });
  res.end(body);
}).listen(0);
const port = server.address().port;
const browser = await chromium.launch();
const page = await browser.newPage({ ...devices['Pixel 7'] });
const logs = [];
page.on('console', m => logs.push(`[${m.type()}] ${m.text()}`));
await page.goto(`http://localhost:${port}/index.html`);
await page.waitForTimeout(Number(process.argv[3] || 6000));
const out = process.argv[2] || 'build/phone.png';
await page.screenshot({ path: out });
console.log(logs.join('\n'));
console.log(`screenshot: ${out}`);
await browser.close(); server.close();
