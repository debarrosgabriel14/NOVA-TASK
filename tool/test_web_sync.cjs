// Run only against a disposable test server/database, never the real account DB.
// NODE_PATH must point to a directory containing playwright-core if not installed locally.
const {chromium} = require('playwright-core');
const assert = require('node:assert/strict');
const url = process.env.NOVA_TEST_URL || 'http://127.0.0.1:48679/';
(async () => {
  const browser = await chromium.launch({
    executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe',
    headless: true,
  });
  const errors = [];
  const username = 'sync' + Date.now(), password = 'qa-only-sync-password';
  async function page(context) {
    const p = await context.newPage(); p.setDefaultTimeout(45000);
    p.on('pageerror', e => errors.push(e.message));
    await p.goto(url); return p;
  }
  async function enter(p, mode, name = username) {
    await p.locator('#username').fill('  ' + name.toUpperCase() + '  ');
    await p.locator('#password').fill(password);
    await p.locator('#' + mode).click();
    await p.waitForFunction(() => typeof window.novaFlush === 'function');
    const semantics = p.locator('flt-semantics-placeholder');
    await semantics.waitFor({state: 'attached'}); await semantics.evaluate(e => e.click());
  }
  async function add(p, title) {
    await p.getByRole('textbox', {name: 'Adicionar uma tarefa...'}).fill(title);
    await p.getByRole('button', {name: 'Adicionar tarefa', exact: true}).click();
    await has(p, title);
  }
  async function has(p, title) {
    await p.waitForFunction(async title => {
      const data = JSON.parse(await window.novaRead() || '{}');
      return data.tasks?.some(t => t.title === title);
    }, title, {timeout: 50000});
  }
  try {
    const a = await browser.newContext({viewport: {width: 1440, height: 1000}});
    const b = await browser.newContext({viewport: {width: 390, height: 844}});
    const pa = await page(a); await enter(pa, 'register');
    const pb = await page(b); await enter(pb, 'enter');
    await add(pa, 'Tarefa do computador');
    await has(pb, 'Tarefa do computador');
    await pb.waitForFunction(() => document.getElementById('offline-state').textContent.includes('pronto'));
    await b.setOffline(true);
    await pb.reload(); await enter(pb, 'local');
    await add(pb, 'Tarefa offline do celular');
    await add(pa, 'Outra tarefa no PC');
    await b.setOffline(false);
    await has(pa, 'Tarefa offline do celular');
    await has(pb, 'Outra tarefa no PC');
    assert.equal(await pb.evaluate(async () => JSON.parse(await window.novaRead()).tasks.length), 3);
    assert.equal(await pa.evaluate(() => Object.values(localStorage).some(v => v.includes('Tarefa do computador'))), false);
    const api = await pa.evaluate(async () => (await fetch('/api/workspace')).json());
    assert.equal(api.document.tasks.length, 3);
    assert.equal(api.username, username);
    assert.equal(api.document._sync, undefined);
    const c = await browser.newContext();
    const pc = await page(c); await enter(pc, 'register', username + 'b');
    await pc.waitForFunction(async () => JSON.parse(await window.novaRead() || '{}')._sync?.base);
    assert.equal(await pc.evaluate(async () => JSON.parse(await window.novaRead()).tasks.length), 0);
    const cached = await pa.evaluate(async () => {
      const keys = await caches.keys();
      const cache = await caches.open(keys.find(k => k.startsWith('nova-web-')));
      return (await cache.keys()).map(r => r.url);
    });
    assert(!cached.some(u => u.includes('/api/')));
    assert.deepEqual(errors, []);
    console.log('PASS: Web desktop/mobile, conta compartilhada, sincronização nos dois sentidos, recarga offline, retorno da conexão, isolamento de contas, armazenamento cifrado e cache sem API.');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exitCode = 1; });
