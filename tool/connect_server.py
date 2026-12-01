"""Servidor privado de um único espaço NOVA. Requer Python 3.10+."""
import argparse
import hashlib
import hmac
import json
import os
from pathlib import Path
import ssl
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

LOCK = threading.Lock()
LIMIT = 8_000_000

def etag(data):
    return '"' + hashlib.sha256(data).hexdigest() + '"'

def handler(file, token, origin):
    class Store(BaseHTTPRequestHandler):
        def respond(self, code, data=b'', tag=None):
            self.send_response(code)
            if self.headers.get('Origin') == origin and origin:
                self.send_header('Access-Control-Allow-Origin', origin)
                self.send_header('Vary', 'Origin')
            self.send_header('Access-Control-Allow-Methods', 'GET, PUT, OPTIONS')
            self.send_header('Access-Control-Allow-Headers', 'Authorization, Content-Type, If-Match, If-None-Match')
            self.send_header('Access-Control-Expose-Headers', 'ETag')
            self.send_header('Cache-Control', 'no-store')
            self.send_header('Content-Type', 'application/json')
            self.send_header('Content-Length', str(len(data)))
            if tag:
                self.send_header('ETag', tag)
            self.end_headers()
            self.wfile.write(data)

        def access(self):
            if self.path != '/workspace':
                self.respond(404)
                return False
            if not hmac.compare_digest(self.headers.get('Authorization','').encode(), ('Bearer '+token).encode()):
                self.respond(401)
                return False
            return True

        def do_OPTIONS(self):
            self.respond(204)

        def do_GET(self):
            if not self.access():
                return
            with LOCK:
                if not file.exists():
                    self.respond(404)
                    return
                data=file.read_bytes()
            self.respond(200,data,etag(data))

        def do_PUT(self):
            if not self.access():
                return
            try:
                n=int(self.headers.get('Content-Length','0'))
                if not 0<n<=LIMIT:
                    self.respond(413)
                    return
                data=self.rfile.read(n)
                obj=json.loads(data)
                if not isinstance(obj,dict) or obj.get('schemaVersion')!=1 or not all(isinstance(obj.get(k),list) for k in ['tasks','notes','events']) or not isinstance(obj.get('focus'),dict):
                    raise ValueError()
            except (ValueError,UnicodeError):
                self.respond(400)
                return
            with LOCK:
                current=etag(file.read_bytes()) if file.exists() else None
                if (current is None and self.headers.get('If-None-Match')!='*') or (current is not None and self.headers.get('If-Match')!=current):
                    self.respond(412)
                    return
                tmp=file.with_suffix('.upload.tmp')
                tmp.write_bytes(data)
                os.replace(tmp,file)
            self.respond(200,tag=etag(data))
    return Store

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--cert',required=True)
    p.add_argument('--key',required=True)
    p.add_argument('--data',required=True,type=Path)
    p.add_argument('--host',default='127.0.0.1')
    p.add_argument('--port',type=int,default=8443)
    p.add_argument('--origin',default='http://127.0.0.1:48673')
    a=p.parse_args()
    token=os.environ.get('NOVA_CONNECT_TOKEN','')
    if len(token)<24:
        p.error('Defina NOVA_CONNECT_TOKEN com pelo menos 24 caracteres.')
    server=ThreadingHTTPServer((a.host,a.port),handler(a.data,token,a.origin))
    ctx=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain(a.cert,a.key)
    server.socket=ctx.wrap_socket(server.socket,server_side=True)
    server.serve_forever()

