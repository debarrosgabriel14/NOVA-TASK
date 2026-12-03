'use strict';
(() => {
  const $ = id => document.getElementById(id);
  const enc = new TextEncoder(), dec = new TextDecoder(), PREFIX = 'nova.vault.v1.';
  let activeKey, activeName, releaseLock, pending = Promise.resolve();
  const to64 = bytes => {
    let s = ''; for (const v of new Uint8Array(bytes)) s += String.fromCharCode(v);
    return btoa(s);
  };
  const from64 = str => Uint8Array.from(atob(str), c => c.charCodeAt(0));
  async function derive(password, salt) {
    const base = await crypto.subtle.importKey('raw', enc.encode(password), 'PBKDF2', false, ['deriveKey']);
    return crypto.subtle.deriveKey({name:'PBKDF2', hash:'SHA-256', salt:from64(salt), iterations:600000}, base,
      {name:'AES-GCM', length:256}, false, ['encrypt','decrypt']);
  }
  async function seal(key, value) {
    const iv = crypto.getRandomValues(new Uint8Array(12));
    return {iv:to64(iv), data:to64(await crypto.subtle.encrypt({name:'AES-GCM',iv}, key, enc.encode(value)))};
  }
  async function open(key, value) {
    return dec.decode(await crypto.subtle.decrypt({name:'AES-GCM',iv:from64(value.iv)}, key, from64(value.data)));
  }
  async function request(route, data) {
    return fetch('/api/' + route, {method:data ? 'POST' : 'GET', credentials:'same-origin', cache:'no-store',
      headers:data ? {'Content-Type':'application/json'} : {}, body:data ? JSON.stringify(data) : undefined,
      signal:AbortSignal.timeout(8000)});
  }
  function busy(value) { for (const el of $('auth-form').elements) el.disabled = value; }
  async function enter(mode) {
    // Normalize before validation. Native pattern validation used to reject
    // uppercase/pasted names before the submit handler could normalize them.
    const name = $('username').value.trim().toLowerCase(), password = $('password').value;
    $('username').value = name;
    $('username').removeAttribute('aria-invalid');
    $('password').removeAttribute('aria-invalid');
    if (!/^[a-z0-9_.-]{3,32}$/.test(name)) {
      $('auth-message').textContent = 'No usuário, use de 3 a 32 letras sem acento, números, ponto, hífen ou _. Exemplo: gabriel14. Não use espaços entre as palavras.';
      $('username').setAttribute('aria-invalid', 'true'); $('username').focus(); return;
    }
    if (password.length < 8 || password.length > 128) {
      $('auth-message').textContent = 'A senha precisa ter de 8 a 128 caracteres. No primeiro acesso, escolha uma senha e clique em Criar conta no PC.';
      $('password').setAttribute('aria-invalid', 'true'); $('password').focus(); return;
    }
    if (!window.isSecureContext || !crypto.subtle) {
      $('auth-message').textContent = 'Abra em localhost no PC ou em HTTPS confiável no celular. Login e modo offline precisam de uma conexão segura.';
      return;
    }
    busy(true); $('auth-message').textContent = 'Abrindo seu espaço…';
    try {
      // One active desktop per browser origin prevents tabs from overwriting a vault
      // or sharing different users' server cookies during a conversation.
      if (!navigator.locks) throw Error('Atualize seu navegador para abrir o espaço local com segurança.');
      const acquired = await new Promise((resolve, reject) => {
        navigator.locks.request('nova-active-desktop', {ifAvailable:true}, async lock => {
          if (!lock) { resolve(false); return; }
          const held = new Promise(done => { releaseLock = done; });
          resolve(true); await held;
        }).catch(reject);
      });
      if (!acquired) throw Error('O NOVA já está aberto em outra aba. Bloqueie ou feche essa aba para continuar.');
      let online = false, local = localStorage.getItem(PREFIX + name);
      if (mode !== 'local') {
        let response;
        try { response = await request(mode === 'register' ? 'register' : 'login', {username:name,password}); }
        catch (_) {
          if (mode === 'register' || !local) throw Error('Servidor indisponível. Ligue o PC para a primeira entrada.');
        }
        if (response) {
          const data = await response.json();
          if (!response.ok) throw Error(data.error || 'Não foi possível entrar.');
          online = true;
        }
      }
      if (!local && !online) throw Error('Não existe uma cópia local desse usuário neste navegador. Entre uma vez com o PC ligado.');
      const vault = local ? JSON.parse(local) : {salt:to64(crypto.getRandomValues(new Uint8Array(16)))};
      const key = await derive(password, vault.salt);
      if (local) {
        try { if (await open(key, vault.check) !== 'NOVA:' + name) throw Error(); }
        catch (_) { throw Error('Senha local incorreta ou cópia danificada. Seus dados foram preservados.'); }
      } else {
        vault.check = await seal(key, 'NOVA:' + name);
        localStorage.setItem(PREFIX + name, JSON.stringify(vault));
      }
      activeKey = key; activeName = name; $('password').value = '';
      window.novaUsername = name;
      window.novaRead = async () => {
        await pending;
        const saved = JSON.parse(localStorage.getItem(PREFIX + activeName));
        return saved.workspace ? await open(activeKey, saved.workspace) : '';
      };
      window.novaWrite = value => {
        const next = pending.catch(() => {}).then(async () => {
          const saved = JSON.parse(localStorage.getItem(PREFIX + activeName));
          saved.workspace = await seal(activeKey, value);
          localStorage.setItem(PREFIX + activeName, JSON.stringify(saved));
        });
        pending = next; return next;
      };
      $('login').hidden = true; $('session').hidden = false; $('flutter-host').hidden = false;
      $('identity').textContent = 'NOVA · ' + name;
      $('connection').textContent = online ? 'Servidor conectado' : 'Modo local · IA por comandos';
      const script = document.createElement('script'); script.src = 'flutter_bootstrap.js';
      script.onerror = () => { $('connection').textContent = 'Falha ao abrir o app. Reconecte o servidor e recarregue.'; };
      document.body.append(script);
      const check = async () => {
        try {
          const r = await request('me'), me = await r.json();
          $('connection').textContent = r.ok && me.username === activeName ? 'Servidor conectado' : 'Modo local · entre novamente para usar IA';
        } catch (_) { $('connection').textContent = 'Modo local · IA por comandos'; }
      };
      setInterval(check, 30000); window.addEventListener('online', check); window.addEventListener('offline', check);
      if (navigator.storage && navigator.storage.persist) navigator.storage.persist().catch(() => {});
    } catch (e) {
      if (releaseLock) { releaseLock(); releaseLock = undefined; }
      $('auth-message').textContent = e.message || 'Não foi possível desbloquear os dados locais.';
    }
    finally { busy(false); }
  }
  $('auth-form').addEventListener('submit', e => { e.preventDefault(); enter('login'); });
  $('register').onclick = () => enter('register');
  $('local').onclick = () => enter('local');
  $('lock').onclick = async () => {
    $('lock').disabled = true;
    try {
      if (window.novaFlush) await window.novaFlush();
      await pending;
      try { await request('logout', {}); } catch (_) { /* Offline logout only locks this device. */ }
      location.reload();
    } catch (_) {
      $('connection').textContent = 'Não foi possível salvar. Exporte um backup antes de sair.';
      $('lock').disabled = false;
    }
  };
  if ('serviceWorker' in navigator && window.isSecureContext) {
    navigator.serviceWorker.register('nova-sw.js').then(async registration => {
      await navigator.serviceWorker.ready;
      $('offline-state').textContent = 'App pronto para abrir offline neste navegador. Entre uma vez para preparar seus dados.';
      registration.addEventListener('updatefound', () => {
        const worker = registration.installing;
        worker && worker.addEventListener('statechange', () => {
          if (worker.state === 'installed' && navigator.serviceWorker.controller)
            $('offline-state').textContent = 'Atualização preparada. Feche todas as abas do NOVA e abra novamente.';
        });
      });
    }).catch(() => { $('offline-state').textContent = 'Cópia offline ainda indisponível. Mantenha o PC ligado e recarregue.'; });
  } else $('offline-state').textContent = 'Modo offline requer HTTPS confiável ou localhost e um navegador compatível.';
})();
