// Drive the web build like a phone: node tools/play.mjs '<steps json>'
// steps: [{"tap":[x,y]} (game units, 360-wide portrait), {"wait":ms}, {"shot":"name"}, {"key":"Escape"}]
// Screenshots go to build/shots/<name>.png. The browser profile in build/profile keeps the save between runs.
import { chromium, devices } from 'playwright';
import { createServer } from 'node:http';
import { readFile, mkdir } from 'node:fs/promises';
import { extname, join } from 'node:path';

const root = new URL('../build/web/', import.meta.url).pathname;
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream',
  '.png': 'image/png', '.json': 'application/json' };
const server = createServer(async (req, res) => {
  const path = join(root, decodeURIComponent(new URL(req.url, 'http://x').pathname).replace(/\/$/, '/index.html'));
  let body;
  try { body = await readFile(path); } catch { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'Content-Type': types[extname(path)] || 'application/octet-stream' });
  res.end(body);
}).listen(8765);
const shots = new URL('../build/shots/', import.meta.url).pathname;
const profile = new URL('../build/profile/', import.meta.url).pathname;
await mkdir(shots, { recursive: true });
const dev = devices['Pixel 7'];
const ctx = await chromium.launchPersistentContext(profile, { ...dev, headless: true });
const page = ctx.pages()[0] || await ctx.newPage();
const logs = [];
page.on('console', m => { if (!m.text().includes('GPU stall')) logs.push(`[${m.type()}] ${m.text()}`); });
await page.goto('http://localhost:8765/index.html');
await page.waitForTimeout(6000);
const scale = dev.viewport.width / 360;
for (const s of JSON.parse(process.argv[2] || '[]')) {
  if (s.tap) { await page.touchscreen.tap(s.tap[0] * scale, s.tap[1] * scale); await page.waitForTimeout(s.after ?? 700); }
  if (s.wait) await page.waitForTimeout(s.wait);
  if (s.key) { await page.keyboard.press(s.key); await page.waitForTimeout(500); }
  if (s.back) { await page.goBack().catch(() => {}); await page.waitForTimeout(800); }
  if (s.eval) { console.log('EVAL', JSON.stringify(await page.evaluate(s.eval))); }
  if (s.reload) { await page.reload(); await page.waitForTimeout(6000); }
  if (s.shot) await page.screenshot({ path: `${shots}${s.shot}.png` });
}
console.log(logs.filter(l => !l.startsWith('[warning] [.WebGL')).join('\n'));
await ctx.close(); server.close();
