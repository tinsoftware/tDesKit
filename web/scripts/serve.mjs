// tDesKit web – chạy thử trên máy không cần wrangler: node scripts/serve.mjs [cổng]
// Worker (src/worker.js) trả trang; đường dẫn khác lấy file trong public/ (giống binding ASSETS của Cloudflare).
import http from 'node:http';
import { readFile } from 'node:fs/promises';
import { extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';
import worker from '../src/worker.js';

const PUB = fileURLToPath(new URL('../public/', import.meta.url));
const TYPES = { '.js': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.svg': 'image/svg+xml', '.png': 'image/png', '.ico': 'image/x-icon', '.woff2': 'font/woff2' };
const port = +(process.argv[2] || process.env.PORT || 8787);

const ASSETS = {
  async fetch(req) {
    const p = normalize(decodeURIComponent(new URL(req.url).pathname)).replace(/^[/\\]+/, '');
    if (p.includes('..')) return new Response('Bad path', { status: 400 });
    try {
      const body = await readFile(join(PUB, p));
      return new Response(body, { headers: { 'Content-Type': TYPES[extname(p)] || 'application/octet-stream' } });
    } catch {
      return new Response('Not found', { status: 404 });
    }
  },
};

http.createServer(async (req, res) => {
  const r = await worker.fetch(new Request(`http://localhost:${port}${req.url}`, { method: req.method }), { ASSETS, TCC_SITE_API: '' });
  res.writeHead(r.status, Object.fromEntries(r.headers));
  res.end(Buffer.from(await r.arrayBuffer()));
}).listen(port, () => console.log(`tDesKit web: http://localhost:${port}`));
