// Use a disposable database, or a runner reserving and removing exact temporary
// account names. Never use existing account credentials or workspace data.
// NODE_PATH must point to a directory containing playwright-core if not installed locally.
const {chromium} = require('playwright-core');
const assert = require('node:assert/strict');
const url = process.env.NOVA_TEST_URL || 'http://127.0.0.1:48679/';
const registrationURL = process.env.NOVA_TEST_REGISTRATION_URL || url;
// ngrok documents a non-browser UA for automated clients; unlike page-only
// headers, this also covers the service-worker script fetch in a fresh context.
const networkOptions = process.env.NOVA_TEST_NGROK ? {
  userAgent: 'NOVA-Task-Integration-Test/0.6',
  extraHTTPHeaders: {'ngrok-skip-browser-warning': 'NOVA-test'},
} : {};
(async () => {
  const browser = await chromium.launch({
    executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe',
    headless: true,
    args: process.env.NOVA_TEST_NGROK ? ['--user-agent=NOVA-Task-Integration-Test/0.6'] : [],
  });
  const errors = [];
  const username = process.env.NOVA_TEST_USER || 'sync' + Date.now(), password = 'qa-only-sync-password';
  async function until(check, message) {
    const deadline = Date.now() + 50000;
    while (Date.now() < deadline) {
      if (await check()) return;
      await new Promise(resolve => setTimeout(resolve, 250));
    }
    throw Error(message);
  }
  async function page(context) {
    const p = await context.newPage(); p.setDefaultTimeout(45000);
    const tag = context.pages().length + '-' + Math.random().toString(36).slice(2, 6);
    p.on('response', async response => {
      if (new URL(response.url()).pathname !== '/api/workspace') return;
      try {
        const data = await response.json();
        console.log('Sync response', tag, response.request().method(), response.status(),
          {revision: data.revision, tasks: data.document?.tasks?.map(t => t.title), error: data.error});
      } catch (_) { console.log('Sync response was not JSON', tag, response.status()); }
    });
    p.on('pageerror', e => errors.push(e.message));
    const response = await p.goto(url);
    if (!(await p.locator('#username').count())) {
      throw Error(`Login page unavailable: HTTP ${response.status()} ${await p.locator('body').innerText()}`);
    }
    return p;
  }
  async function enter(p, mode, name = username) {
    if (mode === 'register' && registrationURL !== url) {
      const registration = await p.request.post(new URL('/api/register', registrationURL).href, {
        headers: {Origin: new URL(registrationURL).origin}, data: {username: name, password},
      });
      assert.equal(registration.status(), 200);
      mode = 'enter';
    }
    await p.locator('#username').fill('  ' + name.toUpperCase() + '  ');
    await p.locator('#password').fill(password);
    await p.locator('#' + mode).click();
    await p.waitForFunction(() => typeof window.novaFlush === 'function');
    const semantics = p.locator('flt-semantics-placeholder');
    await semantics.waitFor({state: 'attached'}); await semantics.evaluate(e => e.click());
  }
  async function add(p, title) {
    await p.bringToFront();
    await p.getByRole('textbox', {name: 'Adicionar uma tarefa...'}).last().click();
    // Flutter moves focus from its semantics proxy to the real text editor.
    // Confirm the text survived that handoff before submitting the field.
    await until(async () => {
      await p.keyboard.press('ControlOrMeta+A');
      await p.keyboard.type(title, {delay: 25});
      return p.evaluate(title => document.activeElement?.value === title, title);
    }, 'Task editor did not receive the requested text');
    await p.keyboard.press('Enter');
    try { await has(p, title); } catch (e) {
      console.log('Task UI after failure:', (await p.locator('body').innerText()).slice(-2500));
      throw e;
    }
  }
  async function has(p, title) {
    // waitForFunction treats a returned Promise as truthy in this Playwright
    // version. Await decryption explicitly before deciding whether to retry.
    await until(() => p.evaluate(async title => {
      const data = JSON.parse(await window.novaRead() || '{}');
      return data.tasks?.some(t => t.title === title);
    }, title), `Task did not persist/synchronize: ${title}`);
  }
  try {
    const a = await browser.newContext({...networkOptions, viewport: {width: 1440, height: 1000}});
    const b = await browser.newContext({...networkOptions, viewport: {width: 390, height: 844}});
    const pa = await page(a); await enter(pa, 'register');
    const pb = await page(b); await enter(pb, 'enter');
    console.log('Connected two isolated browser clients.');
    await add(pa, 'Tarefa do computador');
    await has(pb, 'Tarefa do computador');
    console.log('First task synchronized.');
    await pb.waitForFunction(() => document.getElementById('offline-state').textContent.includes('pronto'));
    await b.setOffline(true);
    await pb.reload(); await enter(pb, 'local');
    await add(pb, 'Tarefa offline do celular');
    console.log('Offline reload and edit persisted.');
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
    const c = await browser.newContext(networkOptions);
    const pc = await page(c); await enter(pc, 'register', username + 'b');
    await until(() => pc.evaluate(async () => Boolean(JSON.parse(await window.novaRead() || '{}')._sync?.base)), 'New account did not finish first sync');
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
