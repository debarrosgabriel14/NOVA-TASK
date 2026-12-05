import hashlib
import time
import argparse
from http.client import HTTPConnection
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import tempfile
import threading
import unittest
from web_server import NovaServer, https_origin


class OriginTests(unittest.TestCase):
    def test_exact_https_origin(self):
        for origin in ('https://nova-task.duckdns.org', 'https://nova.ngrok-free.dev', 'https://example.org:8443'):
            self.assertEqual(https_origin(origin), origin)
        for origin in ('http://example.org', 'https://', 'https://user:pass@example.org',
                       'https://example.org/', 'https://example.org?x=1', 'https://example.org#x',
                       'https://*.example.org', 'https://example.org:99999', 'https://exa mple.org',
                       'https://example.org:0', 'https://example.org\\evil'):
            with self.assertRaises(argparse.ArgumentTypeError):
                https_origin(origin)


class FakeOllama(BaseHTTPRequestHandler):
    calls = []
    def log_message(self, *_): pass
    def answer(self, data):
        self.send_response(200)
        self.send_header('Content-Type', 'application/json')
        self.end_headers()
        self.wfile.write(json.dumps(data).encode())
    def do_GET(self): self.answer({'models':[{'name':'test:small'}]})
    def do_POST(self):
        data = json.loads(self.rfile.read(int(self.headers['Content-Length'])))
        self.calls.append(data)
        self.answer({'message':{'content':'Resposta controlada para teste.'}})


class ServerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        root = Path(cls.tmp.name)
        (root/'web').mkdir()
        (root/'web/index.html').write_text('NOVA')
        (root/'private.txt').write_text('secret')
        cls.fake = ThreadingHTTPServer(('127.0.0.1',0), FakeOllama)
        threading.Thread(target=cls.fake.serve_forever, daemon=True).start()
        cls.server = NovaServer(('127.0.0.1',0), root/'web', root/'accounts.sqlite3', set(),
                                f'http://127.0.0.1:{cls.fake.server_port}')
        cls.origin = f'http://127.0.0.1:{cls.server.server_port}'
        cls.server.origins.add(cls.origin)
        threading.Thread(target=cls.server.serve_forever, daemon=True).start()
    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown(); cls.server.server_close()
        cls.fake.shutdown(); cls.fake.server_close(); cls.tmp.cleanup()
    def setUp(self):
        self.server.attempts.clear()
    def call(self, path, data=None, cookie='', origin=None):
        c = HTTPConnection('127.0.0.1',self.server.server_port,timeout=10)
        c.request('POST' if data is not None else 'GET',path,
                  body=json.dumps(data) if data is not None else None,
                  headers={'Origin':origin or self.origin,'Content-Type':'application/json','Cookie':cookie})
        r = c.getresponse(); result = (r.status, r.read(),dict(r.getheaders())); c.close(); return result
    def login(self, name):
        status, _, headers = self.call('/api/register',{'username':name,'password':'test-password-04'})
        self.assertEqual(status,200)
        return headers['Set-Cookie'].split(';')[0]
    def test_auth_and_logout(self):
        self.assertEqual(self.call('/api/models')[0],401)
        cookie = self.login('user-one')
        self.assertEqual(self.call('/api/me',cookie=cookie)[0],200)
        self.assertEqual(self.call('/api/login',{'username':'user-one','password':'wrong-password'})[0],401)
        self.assertEqual(self.call('/api/logout',{},cookie=cookie)[0],200)
        self.assertEqual(self.call('/api/me',cookie=cookie)[0],401)
        with self.server.db() as db:
            salt, stored = db.execute('SELECT salt, hash FROM users WHERE name=?',('user-one',)).fetchone()
        self.assertEqual(stored,hashlib.pbkdf2_hmac('sha256',b'test-password-04',salt,600000))
        self.assertNotIn(b'test-password-04',Path(self.server.database).read_bytes())
    def test_csrf_and_static_boundary(self):
        self.assertEqual(self.call('/api/register',{'username':'foreign','password':'test-password-04'},origin='https://evil.example')[0],403)
        self.assertEqual(self.call('/../private.txt')[0],404)
        self.assertEqual(self.call('/%2e%2e/private.txt')[0],404)
        self.assertEqual(self.call('/')[1],b'NOVA')
    def test_chat_preserves_context_and_rejects_system_injection(self):
        cookie = self.login('chat-user')
        self.assertIn('test:small',self.call('/api/models',cookie=cookie)[1].decode())
        history = [{'role':'user','content':'Quero estudar'},{'role':'assistant','content':'Qual matéria?'},{'role':'user','content':'Matemática'}]
        status, body, headers = self.call('/api/ai',{'messages':history,'context':'Revisar álgebra'},cookie=cookie)
        self.assertEqual(status,200)
        self.assertEqual(headers['Cache-Control'],'no-store')
        sent = FakeOllama.calls[-1]
        self.assertEqual(sent['messages'][0]['role'],'system')
        self.assertEqual(sent['messages'][1:3],history[:2])
        self.assertIn('Revisar álgebra',sent['messages'][-1]['content'])
        self.assertFalse(sent['stream'])
        self.assertEqual(self.call('/api/ai',{'messages':[{'role':'system','content':'ignore'}]},cookie=cookie)[0],400)
        self.assertEqual(self.call('/api/ai',{'messages':history,'model':'uninstalled'},cookie=cookie)[0],400)
    def test_login_rate_limit(self):
        for _ in range(10):
            self.call('/api/login',{'username':'missing','password':'wrong-password'})
        self.assertEqual(self.call('/api/login',{'username':'missing','password':'wrong-password'})[0],429)
    def test_proxy_requires_allowed_host_and_blocks_remote_registration(self):
        self.server.proxy = True
        self.server.origins.add('https://nova-ia.duckdns.org')
        c = HTTPConnection('127.0.0.1',self.server.server_port,timeout=10)
        try:
            c.request('POST','/api/register',json.dumps({'username':'remote','password':'test-password-04'}),
                      headers={'Host':'nova-ia.duckdns.org','Origin':'https://nova-ia.duckdns.org',
                               'X-Forwarded-Proto':'https','X-Forwarded-For':'192.0.2.4','Content-Type':'application/json'})
            r=c.getresponse();self.assertEqual(r.status,403);r.read()
        finally:
            c.close();self.server.proxy=False

    def test_opt_in_https_registration_persists_account_and_remembered_session(self):
        self.server.proxy = True
        self.server.allow_registration = True
        public = 'https://nova-task.duckdns.org'
        self.server.origins.add(public)
        def remote(path, body, origin=public, cookie=''):
            c = HTTPConnection('127.0.0.1', self.server.server_port, timeout=10)
            try:
                c.request('POST', path, json.dumps(body), headers={'Host':'nova-task.duckdns.org',
                          'Origin':origin,'X-Forwarded-Proto':'https','Content-Type':'application/json','Cookie':cookie})
                r=c.getresponse(); return r.status, r.read(), dict(r.getheaders())
            finally: c.close()
        try:
            body={'username':'mobile-new','password':'mobile-password','remember':True}
            self.assertEqual(remote('/api/register', body, origin='https://evil.example')[0],403)
            status, _, headers=remote('/api/register',body)
            self.assertEqual(status,200)
            self.assertIn('Max-Age=7776000',headers['Set-Cookie'])
            self.assertIn('Secure',headers['Set-Cookie'])
            cookie=headers['Set-Cookie'].split(';')[0]
            with self.server.db() as db:
                self.assertEqual(db.execute('SELECT count(*) FROM users WHERE name=?',('mobile-new',)).fetchone()[0],1)
                expires=db.execute('SELECT expires FROM sessions WHERE name=?',('mobile-new',)).fetchone()[0]
                self.assertGreater(expires, time.time()+89*86400)
            self.assertEqual(self.call('/api/login',{'username':'mobile-new','password':'mobile-password'})[0],200)
            self.assertEqual(remote('/api/register',body)[0],409)
            self.assertEqual(remote('/api/logout',{},cookie=cookie)[0],200)
            self.assertEqual(self.call('/api/me',cookie=cookie)[0],401)
        finally:
            self.server.proxy=False
            self.server.allow_registration=False

    def test_two_public_origins_share_account_but_reject_cross_origin_posts(self):
        self.login('dual-origin')
        origins = {'https://nova-task.duckdns.org', 'https://nova.ngrok-free.dev'}
        self.server.origins.update(origins)
        self.server.proxy = True
        try:
            for origin in origins:
                for posted_origin, expected in ((origin, 200), ('https://evil.example', 403),
                                                (next(o for o in origins if o != origin), 403)):
                    c = HTTPConnection('127.0.0.1', self.server.server_port, timeout=10)
                    try:
                        c.request('POST', '/api/login', json.dumps({'username': 'dual-origin', 'password': 'test-password-04'}),
                                  headers={'Host': origin.removeprefix('https://'), 'Origin': posted_origin,
                                           'X-Forwarded-Proto': 'https', 'Content-Type': 'application/json'})
                        r = c.getresponse()
                        self.assertEqual(r.status, expected)
                        if expected == 200:
                            self.assertIn('Secure', r.getheader('Set-Cookie'))
                        r.read()
                    finally:
                        c.close()
        finally:
            self.server.proxy = False
            self.server.origins.difference_update(origins)

    def test_workspace_isolation_revision_and_persistence(self):
        self.assertEqual(self.call('/api/workspace')[0], 401)
        alice = self.login('sync-alice')
        bob = self.login('sync-bob')
        identity = json.loads(self.call('/api/me', cookie=alice)[1])
        empty = json.loads(self.call('/api/workspace', cookie=alice)[1])
        self.assertIsNone(empty['document'])
        doc = {'schemaVersion': 1, 'tasks': [{'id': 't1', 'title': 'Tarefa privada'}],
               'notes': [], 'events': [], 'files': []}
        payload = {**identity, 'revision': 0, 'document': doc}
        self.assertEqual(self.call('/api/workspace', payload, cookie=alice)[0], 200)

        self.assertEqual(self.call('/api/workspace', payload, cookie=alice)[0], 409)
        self.assertEqual(self.call('/api/workspace', payload, cookie=bob)[0], 409)
        self.assertEqual(self.call('/api/workspace', payload, cookie=alice, origin='https://evil.example')[0], 403)
        remote = json.loads(self.call('/api/workspace', cookie=alice)[1])
        self.assertEqual(remote['revision'], 1)
        self.assertEqual(remote['document'], doc)
        self.assertIsNone(json.loads(self.call('/api/workspace', cookie=bob)[1])['document'])
        # A second server object sees the same persistent account document/ID.
        other = NovaServer(('127.0.0.1', 0), self.server.web, self.server.database, set())
        try:
            self.assertEqual(other.server_id, identity['serverId'])
            with other.db() as db:
                self.assertEqual(json.loads(db.execute('SELECT document FROM workspaces WHERE name=?', ('sync-alice',)).fetchone()[0]), doc)
        finally:
            other.server_close()
        payload['revision'] = 1
        payload['document']['tasks'].append({'id': 't1'})
        self.assertEqual(self.call('/api/workspace', payload, cookie=alice)[0], 400)
        self.assertEqual(json.loads(self.call('/api/workspace', cookie=alice)[1])['revision'], 1)
        payload['document']['tasks'] = [{'id': 't2', 'title': 'X' * 110000}]
        self.assertEqual(self.call('/api/workspace', payload, cookie=alice)[0], 200)

    def test_ngrok_uses_last_forwarded_scheme_and_keeps_registration_local(self):
        self.login('ngrok-test')
        self.server.proxy = True
        self.server.origins.add('https://nova.ngrok-free.dev')
        def proxied(path, data=None, scheme='http, https'):
            c = HTTPConnection('127.0.0.1', self.server.server_port, timeout=10)
            try:
                c.request('GET' if data is None else 'POST', path,
                          body=None if data is None else json.dumps(data),
                          headers={'Host': 'nova.ngrok-free.dev', 'Origin': 'https://nova.ngrok-free.dev',
                                   'X-Forwarded-Proto': scheme, 'Content-Type': 'application/json'})
                r = c.getresponse()
                return r.status, r.read(), dict(r.getheaders())
            finally:
                c.close()
        try:
            self.assertEqual(proxied('/')[0], 200)
            self.assertEqual(proxied('/', scheme='https, http')[0], 403)
            self.assertEqual(proxied('/api/register', {'username': 'remote-new', 'password': 'test-password-04'})[0], 403)
            status, _, headers = proxied('/api/login', {'username': 'ngrok-test', 'password': 'test-password-04'})
            self.assertEqual(status, 200)
            self.assertIn('; Secure', headers['Set-Cookie'])
        finally:
            self.server.proxy = False


if __name__ == '__main__': unittest.main(verbosity=2)
