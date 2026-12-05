import http from 'node:http';
import https from 'node:https';
import { pathToFileURL } from 'node:url';

function origin(value) {
  const url = new URL(value);
  if (url.protocol !== 'https:' || url.username || url.password || url.pathname !== '/' || url.search || url.hash)
    throw new Error('Use somente uma origem HTTPS, sem caminho ou credenciais.');
  return url.origin;
}

export function settings(env) {
  const upstream = origin(env.UPSTREAM_ORIGIN || '');
  // This deployment is a bridge to one ngrok endpoint, never an open proxy.
  if (!new URL(upstream).hostname.endsWith('.ngrok-free.dev'))
    throw new Error('UPSTREAM_ORIGIN deve ser o túnel ngrok-free.dev do NOVA.');
  const canonicalOrigin = origin(env.PUBLIC_ORIGIN || 'https://nova-task.duckdns.org');
  const origins = new Set([canonicalOrigin]);
  if (env.RENDER_EXTERNAL_URL) origins.add(origin(env.RENDER_EXTERNAL_URL));
  return { upstream, origins, canonicalOrigin, maxBody: 8_000_000 };
}

export function createBridge(config, send = https.request) {
  return http.createServer(async (req, res) => {
    const reply = (status, message) => {
      if (res.headersSent) return res.destroy();
      res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8',
        'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff' });
      res.end(JSON.stringify({ error: message }));
    };
    // Health checks contain no account information and do not keep the PC busy.
    if (req.url === '/__nova_health' && req.method === 'GET') {
      res.writeHead(200, { 'Content-Type': 'text/plain', 'Cache-Control': 'no-store' });
      return res.end('NOVA bridge ready');
    }
    const publicOrigin = `https://${req.headers.host}`;
    if (!config.origins.has(publicOrigin)) return reply(421, 'Endereço não configurado.');
    if (!['GET', 'HEAD', 'POST'].includes(req.method)) return reply(405, 'Método não permitido.');
    if (!req.url?.startsWith('/') || req.url.startsWith('//') || req.url.includes('\\'))
      return reply(400, 'Caminho inválido.');
    const target = new URL(config.upstream);
    const incoming = new URL(req.url, publicOrigin);
    target.pathname = incoming.pathname;
    target.search = incoming.search;
    if (incoming.pathname === '/api/register') return reply(403, 'Crie a conta no próprio PC.');
    const suppliedOrigin = req.headers.origin;
    // Render's static-site rewrite preserves the browser Origin but changes Host
    // to this bridge's onrender.com host. Accept only our one canonical site.
    const validOrigin = suppliedOrigin === publicOrigin || suppliedOrigin === config.canonicalOrigin;
    if ((suppliedOrigin && !validOrigin) ||
        (req.method === 'POST' && !validOrigin) ||
        (incoming.pathname.startsWith('/api/') && req.headers['sec-fetch-site'] === 'cross-site'))
      return reply(403, 'Origem não permitida.');

    const headers = { 'ngrok-skip-browser-warning': '1', 'user-agent': 'NOVA-Task-Bridge/0.6',
      'accept-encoding': 'identity' };
    for (const name of ['accept', 'accept-language', 'content-type', 'range', 'if-none-match', 'if-modified-since'])
      if (req.headers[name]) headers[name] = req.headers[name];
    // Only forward NOVA's session, never hosting-platform/browser cookies.
    const session = req.headers.cookie?.split(';').map(s => s.trim())
      .find(s => /^nova_session=[A-Za-z0-9_-]+$/.test(s));
    if (session) headers.cookie = session;
    // Translate only after checking the original Host/Origin pair above.
    if (suppliedOrigin) headers.origin = config.upstream;
    if (req.headers['sec-fetch-site']) headers['sec-fetch-site'] = req.headers['sec-fetch-site'];
    const chunks = [];
    let size = 0;
    try {
      for await (const chunk of req) {
        size += chunk.length;
        if (size > config.maxBody) { reply(413, 'Conteúdo maior que o permitido.'); return; }
        chunks.push(chunk);
      }
    } catch { return reply(400, 'Envio interrompido.'); }
    if (size) headers['content-length'] = String(size);
    const outgoing = send(target, { method: req.method, headers }, upstream => {
      const output = {};
      for (const name of ['content-type', 'content-length', 'content-encoding', 'etag', 'last-modified',
        'accept-ranges', 'content-range', 'x-content-type-options', 'x-frame-options', 'referrer-policy'])
        if (upstream.headers[name]) output[name] = upstream.headers[name];
      // No shared cache may retain an account response, including login errors.
      output['cache-control'] = incoming.pathname.startsWith('/api/') ? 'no-store' : 'no-cache';
      const cookies = upstream.headers['set-cookie'] || [];
      const novaCookies = cookies.filter(c => c.startsWith('nova_session=') && !/;\s*domain=/i.test(c));
      if (novaCookies.length) output['set-cookie'] = novaCookies;
      if (upstream.headers.location) {
        const location = new URL(upstream.headers.location, config.upstream);
        if (location.origin !== config.upstream) {
          upstream.resume(); return reply(502, 'Redirecionamento inesperado do servidor.');
        }
        output.location = publicOrigin + location.pathname + location.search + location.hash;
      }
      res.writeHead(upstream.statusCode, output);
      upstream.on('error', () => res.destroy());
      upstream.pipe(res);
    });
    outgoing.setTimeout(210_000, () => outgoing.destroy(new Error('timeout')));
    outgoing.on('error', () => reply(503, 'PC indisponível. Mantenha o NOVA e o ngrok ligados.'));
    res.on('close', () => { if (!res.writableFinished) outgoing.destroy(); });
    outgoing.end(size ? Buffer.concat(chunks, size) : undefined);
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const server = createBridge(settings(process.env));
  server.requestTimeout = 30_000;
  server.headersTimeout = 15_000;
  server.listen(Number(process.env.PORT || 10000), '0.0.0.0', () => console.log('NOVA bridge ready'));
}
