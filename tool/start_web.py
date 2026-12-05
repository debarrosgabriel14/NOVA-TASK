"""Start NOVA locally, through Caddy (--https), or an existing ngrok (--ngrok)."""
import argparse
import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import time
import webbrowser
import urllib.parse
import urllib.request


def select_ngrok_origin(data):
    origins = set()
    for tunnel in data.get('tunnels', []):
        try:
            origin = tunnel.get('public_url', '')
            public = urllib.parse.urlsplit(origin)
            target = tunnel.get('config', {}).get('addr', '')
            local = urllib.parse.urlsplit(target if '://' in target else 'http://' + target)
            if (tunnel.get('proto') == 'https' and public.scheme == 'https' and public.hostname
                    and not public.username and not public.password and not public.query
                    and not public.fragment and public.path in ('', '/')
                    and local.scheme == 'http' and local.hostname in ('localhost', '127.0.0.1', '::1')
                    and local.port == 48676 and not local.username and not local.password
                    and local.path in ('', '/') and not local.query and not local.fragment):
                origins.add(origin.rstrip('/'))
        except (AttributeError, TypeError, ValueError):
            continue
    if len(origins) != 1:
        raise RuntimeError('Deixe exatamente um túnel HTTPS do ngrok apontando para http://localhost:48676.')
    return origins.pop()


def ngrok_origin():
    try:
        opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
        with opener.open('http://127.0.0.1:4040/api/tunnels', timeout=4) as response:
            raw = response.read(1_000_001)
            if len(raw) > 1_000_000:
                raise ValueError()
            data = json.loads(raw)
            if not isinstance(data, dict) or not isinstance(data.get('tunnels'), list):
                raise ValueError()
        return select_ngrok_origin(data)
    except (OSError, ValueError):
        raise RuntimeError('Abra o ngrok para a porta 48676 antes deste iniciador. A inspeção local precisa estar disponível em 127.0.0.1:4040.') from None


def listening(port):
    try:
        with socket.create_connection(('127.0.0.1', port), timeout=.5):
            return True
    except OSError:
        return False


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--https', action='store_true', help='Ativar Caddy para nova-ia.duckdns.org')
    mode.add_argument('--ngrok', action='store_true', help='Usar o túnel HTTPS já aberto no ngrok para a porta 48676')
    parser.add_argument('--no-browser', action='store_true')
    args = parser.parse_args()
    bundled = getattr(sys, 'frozen', False)
    root = Path(sys.executable).resolve().parent if bundled else Path(__file__).resolve().parent.parent
    logs = Path(os.environ.get('LOCALAPPDATA', Path.home()/'.local/share'))/'NOVA-Task/logs'
    logs.mkdir(parents=True,exist_ok=True)
    children, handles = [], []
    flags = subprocess.CREATE_NO_WINDOW if os.name == 'nt' else 0

    def spawn(command, log, env=None):
        handle = (logs/log).open('a',encoding='utf-8')
        handles.append(handle)
        p = subprocess.Popen([str(c) for c in command],cwd=root,env=env,stdout=handle,stderr=handle,creationflags=flags)
        children.append(p)
        return p

    try:
        public_origin = ngrok_origin() if args.ngrok else None
        if listening(48676):
            print('NOVA já está usando a porta 48676. Feche o iniciador anterior para trocar o modo de acesso.')
            if not args.no_browser: webbrowser.open('http://localhost:48676')
            return
        if not listening(11434):
            portable = root/'ollama/ollama.exe'
            installed = Path(os.environ.get('LOCALAPPDATA',''))/'Programs/Ollama/ollama.exe'
            ollama = portable if portable.exists() else installed if installed.exists() else shutil.which('ollama')
            if ollama:
                env = os.environ.copy(); env['OLLAMA_HOST']='127.0.0.1:11434'
                if portable.exists(): env['OLLAMA_MODELS']=str(root/'models')
                spawn([ollama,'serve'],'ollama.log',env)
            else:
                print('Ollama não encontrado. O desktop e os comandos locais ainda funcionam.')
        command = [root/'NOVA-Servidor.exe'] if bundled else [sys.executable,root/'tool/web_server.py']
        command += ['--no-browser']
        if public_origin:
            command += ['--proxy', '--origin', public_origin, '--allow-registration']
        if args.https:
            caddy = root/'caddy.exe'
            if not caddy.exists():
                raise RuntimeError('Coloque caddy.exe ao lado do iniciador antes de ativar HTTPS.')
            if listening(80) or listening(443):
                raise RuntimeError('Porta 80 ou 443 em uso. Ajuste o servidor existente antes de iniciar HTTPS.')
            command += ['--proxy','--origin','https://nova-ia.duckdns.org']
        server = spawn(command,'servidor.log')
        for _ in range(40):
            if server.poll() is not None: raise RuntimeError('O servidor encerrou. Consulte servidor.log.')
            if listening(48676): break
            time.sleep(.25)
        else: raise RuntimeError('O servidor não abriu a porta 48676. Consulte os logs.')
        if args.https:
            config = root/'Caddyfile' if bundled else root/'tool/Caddyfile'
            spawn([caddy,'run','--config',config,'--adapter','caddyfile'],'https.log')
            print('HTTPS solicitado para https://nova-ia.duckdns.org. A emissão do certificado pode demorar.')
            print('Confira https.log se o domínio ainda não abrir. Não ignore alertas de certificado.')
        print('NOVA Task: http://localhost:48676\nCrie sua conta nesse endereço no PC. Depois use o domínio no celular.')
        if public_origin:
            print(f'Endereço HTTPS para o celular: {public_origin}\nMantenha o ngrok aberto. Se o endereço mudar, reinicie este iniciador.')
        print(f'Logs: {logs}\nMantenha esta janela aberta. Ctrl+C encerra os processos iniciados aqui.',flush=True)
        if not args.no_browser: webbrowser.open('http://localhost:48676')
        while server.poll() is None:
            if args.https and children[-1].poll() is not None:
                print('O processo HTTPS encerrou. Consulte https.log. Acesso local permanece disponível.',flush=True)
                args.https=False
            time.sleep(1)
    except KeyboardInterrupt:
        print('\nEncerrando NOVA…')
    except (OSError, RuntimeError) as error:
        print(str(error)); return 1
    finally:
        for child in reversed(children):
            if child.poll() is None:
                if os.name == 'nt':
                    subprocess.run(['taskkill','/PID',str(child.pid),'/T','/F'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,creationflags=flags)
                else:
                    child.terminate(); child.wait(timeout=10)
        for handle in handles: handle.close()
    return 0


if __name__=='__main__': sys.exit(main())
