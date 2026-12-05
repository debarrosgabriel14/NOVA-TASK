import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { once } from 'node:events';
import { createBridge, settings } from './server.mjs';

const domain = 'https://nova-task.duckdns.org';
let backend, bridge, last, count = 0;
before(async () => {
  backend = http.createServer(async (req, res) => {
    count++;
    const parts = [];
    for await (const part of req) parts.push(part);
    last = { path: req.url, headers: req.headers, body: Buffer.concat(parts).toString() };
    if (req.url === '/redirect') {
      res.writeHead(302, { location: 'https://example.com/foreign' }); return res.end();
    }
    res.writeHead(200, { 'Content-Type': 'application/json', 'Cache-Control': 'public, max-age=900',
      'Set-Cookie': ['nova_session=abc123; Path=/; HttpOnly; Secure; SameSite=Strict', 'foreign=value'] });
    res.end(JSON.stringify({ ok: true }));
  }).listen(0, '127.0.0.1');
  await once(backend, 'listening');
  bridge = createBridge(settings({ UPSTREAM_ORIGIN: 'https://test.ngrok-free.dev',
    PUBLIC_ORIGIN: domain, RENDER_EXTERNAL_URL: 'https://nova-test.onrender.com' }),
  (target, options, callback) => http.request({ ...options, hostname: '127.0.0.1',
    port: backend.address().port, path: target.pathname + target.search }, callback))
    .listen(0, '127.0.0.1');
  await once(bridge, 'listening');
});
after(async () => { await Promise.all([new Promise(r => bridge.close(r)), new Promise(r => backend.close(r))]); });

function call(path, { host = 'nova-task.duckdns.org', origin, body, headers = {} } = {}) {
  return new Promise((resolve, reject) => {
    const req = http.request({ hostname: '127.0.0.1', port: bridge.address().port, path,
      method: body === undefined ? 'GET' : 'POST', headers: { host, ...headers, ...(origin ? { origin } : {}) } }, async res => {
      const chunks = []; for await (const chunk of res) chunks.push(chunk);
      resolve({ status: res.statusCode, headers: res.headers, body: Buffer.concat(chunks).toString() });
    });
    req.on('error', reject); req.end(body);
  });
}

test('accepts only a fixed HTTPS ngrok upstream', () => {
  for (const value of ['http://test.ngrok-free.dev', 'https://localhost', 'https://test.ngrok-free.dev.evil.test',
    'https://user:pass@test.ngrok-free.dev', 'https://test.ngrok-free.dev/path']) {
    assert.throws(() => settings({ UPSTREAM_ORIGIN: value }));
  }
});
test('forwards login only after exact origin validation and strips unrelated cookies', async () => {
  const response = await call('/api/login', { origin: domain, body: '{"username":"test"}',
    headers: { cookie: 'hosting_secret=private; nova_session=abc123; other=x', 'x-forwarded-proto': 'http' } });
  assert.equal(response.status, 200);
  assert.equal(last.headers.origin, 'https://test.ngrok-free.dev');
  assert.equal(last.headers.cookie, 'nova_session=abc123');
  assert.equal(last.headers['x-forwarded-proto'], undefined);
  assert.equal(last.headers['ngrok-skip-browser-warning'], '1');
  assert.equal(last.body, '{"username":"test"}');
  assert.equal(response.headers['set-cookie'].length, 1);
  assert.match(response.headers['set-cookie'][0], /HttpOnly; Secure; SameSite=Strict/);
  assert.equal(response.headers['cache-control'], 'no-store');
});
test('rejects other hosts, absent and foreign origins before upstream', async () => {
  const start = count;
  assert.equal((await call('/api/register', { origin: 'https://evil.example', body: '{}' })).status, 403);
  assert.equal((await call('/', { host: 'evil.example' })).status, 421);
  assert.equal((await call('/api/login', { body: '{}' })).status, 403);
  assert.equal((await call('/api/login', { origin: 'https://evil.example', body: '{}' })).status, 403);
  assert.equal((await call('/api/login', { origin: 'https://nova-test.onrender.com', body: '{}' })).status, 403);
  assert.equal((await call('/api/me', { headers: { 'sec-fetch-site': 'cross-site' } })).status, 403);
  assert.equal(count, start);
});
test('supports the Render address before moving DNS', async () => {
  assert.equal((await call('/api/login', { host: 'nova-test.onrender.com',
    origin: 'https://nova-test.onrender.com', body: '{}' })).status, 200);
});
test('accepts only the canonical website through the static-site rewrite', async () => {
  assert.equal((await call('/api/login', { host: 'nova-test.onrender.com', origin: domain, body: '{}' })).status, 200);
  const start = count;
  assert.equal((await call('/api/login', { host: 'nova-test.onrender.com', origin: 'https://foreign.onrender.com', body: '{}' })).status, 403);
  assert.equal(count, start);
});
test('health check never forwards a request to the PC', async () => {
  const start = count;
  assert.equal((await call('/__nova_health', { host: '127.0.0.1' })).status, 200);
  assert.equal(count, start);
});
test('cannot become an open proxy or redirect credentials to another service', async () => {
  const start = count;
  assert.equal((await call('//evil.example/path')).status, 400);
  assert.equal(count, start);
  assert.equal((await call('/redirect')).status, 502);
});
test('preserves a sync body larger than the login limit', async () => {
  const body = JSON.stringify({ document: { notes: [{ text: 'a'.repeat(110000) }] } });
  assert.equal((await call('/api/workspace', { origin: domain, body })).status, 200);
  assert.equal(last.body, body);
});
test('forwards authenticated-origin registration and remember choice to the PC', async () => {
  const body = JSON.stringify({username:'newuser',password:'test-only-password',remember:true});
  assert.equal((await call('/api/register', {origin:domain,body})).status,200);
  assert.equal(last.path,'/api/register');
  assert.equal(last.body,body);
});
