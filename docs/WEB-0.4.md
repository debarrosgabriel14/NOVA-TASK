# NOVA Task Web 0.4

## Abrir no PC

Extraia **todo** o pacote para uma pasta permanente. Execute `Iniciar-local.cmd` e mantenha a janela aberta. Acesse `http://localhost:48676`, escolha usuário e senha e clique em **Criar conta no PC**. Não há usuário ou senha padrão. A conta é criada no servidor deste PC; os dados do desktop ficam criptografados neste navegador.

O pacote completo para Windows inclui um Ollama portátil para CPU e um modelo pequeno. O iniciador usa um Ollama já aberto na porta 11434, se houver; nesse caso, os modelos são os dessa instalação. O modelo pequeno serve para uso básico e teste, pode errar e tem qualidade inferior à de modelos maiores. Em **Assistente → Modelo IA → Atualizar modelos**, escolha um modelo instalado. Não é usada uma API de IA paga nem uma chave embutida.

## Seu domínio e HTTPS

A configuração já usa **nova-ia.duckdns.org**. Para atender o celular:

1. Crie a conta no PC pelo endereço `http://localhost:48676`.
2. Encerre o iniciador local com Ctrl+C.
3. Execute `Iniciar-com-HTTPS.cmd`. Ele inicia o servidor local e o Caddy, que solicita e renova um certificado público e redireciona HTTP para HTTPS.
4. As portas TCP 80 e 443 do roteador precisam chegar a este PC; o domínio precisa apontar para o IP público atual. Se o Windows perguntar, permita ao Caddy receber conexões na rede desejada. Não abra a porta 11434 do Ollama nem a 48676 do servidor interno no roteador.
5. Abra `https://nova-ia.duckdns.org` no celular e entre com a conta criada no PC. Aguarde o preparo offline antes de desligar o PC.

O usuário informou que 80 e 443 já estão encaminhadas. A ativação pública automática foi bloqueada pela revisão de permissões desta sessão; **a emissão do certificado e o acesso público não foram verificados**. A configuração do Caddy passou na validação. Se o domínio não abrir, consulte `%LOCALAPPDATA%\NOVA-Task\logs\https.log`. Possíveis causas: encaminhamento para outro IP local, firewall, domínio desatualizado, outro servidor usando as portas ou CGNAT. Não ignore avisos de certificado.

HTTP remoto sozinho não oferece o contexto seguro exigido para criptografia e service worker. Por isso, esta versão pede HTTPS no domínio. `localhost` é a exceção para usar no próprio PC. Digitar `localhost` no celular apontaria para o celular, não para o PC.

## Usar com o PC desligado

Depois de entrar pelo menos uma vez nesse navegador e concluir o preparo offline, abra **o mesmo endereço**. Se o servidor não responder, a entrada tenta desbloquear a cópia local usando a senha. Também existe **Entrar localmente**. Tarefas, notas, documentos, planilhas, calendário, calculadora, foco e comandos internos continuam funcionando. Edições ficam salvas localmente.

**O Ollama do PC não responde com o PC desligado.** A aba Comandos funciona sem modelo; ela não simula respostas de IA. Navegação de sites, tradução remota e sincronização remota dependem da conexão e dos respectivos servidores. O foco usa o horário real, mas não há garantia de alarme do sistema com o navegador fechado.

No iPhone, abra o endereço HTTPS no Safari, entre e use **Compartilhar → Adicionar à Tela de Início**. Abra o atalho e confirme a entrada e o preparo offline também nele. Cache e dados dependem do navegador; o sistema pode removê-los. Esta versão não foi testada em um iPhone físico. Use **Dados e backup** regularmente; limpar dados do navegador remove o cofre local. Uma origem diferente (HTTP/HTTPS, domínio, porta ou localhost) possui outra cópia de dados.

## Contas e dados

- Senhas no servidor: PBKDF2-SHA256 com sal individual e 600 mil iterações. Sessões de 12 horas usam cookies HttpOnly/SameSite e Secure em HTTPS; tokens são armazenados como hashes. Há limite de tentativas e verificação de origem. Cadastro remoto é bloqueado.
- Cópia local: AES-GCM, chave derivada da senha com PBKDF2, sal e IV aleatórios. A senha e a chave não são persistidas em texto puro. Um usuário não abre o cofre de outro. Uma única aba ativa por navegador/origem evita sobrescritas e troca de sessão entre abas.
- **Sair / bloquear** salva antes de bloquear. Não existe recuperação ou troca de senha no MVP. Uma cópia offline já autorizada pode continuar sendo desbloqueada offline; ela não depende da validade da sessão remota.
- Os dados de produtividade não são enviados automaticamente ao servidor e **login não sincroniza dispositivos**. Para transferir dados, exporte/importе um backup ou configure NOVA Connect conforme o guia 0.3. Um backup exportado é um JSON legível; guarde-o em lugar privado.
- Dados antigos não são atribuídos silenciosamente à primeira conta criada. Exporte na versão anterior e importe em Dados e backup depois de entrar na nova conta.
- As contas ficam em `%LOCALAPPDATA%\NOVA-Task\server\users.sqlite3`; não estão no pacote nem no GitHub. Guarde também essa pasta se mudar o servidor de PC. Certificados do Caddy ficam na pasta de dados do próprio Caddy, fora do projeto.

## NOVA IA

A conversa usa o endpoint `/api/chat` do Ollama, pelo servidor autenticado do NOVA. O navegador nunca precisa alcançar a porta do Ollama. A interface mantém até 8 trocas anteriores (menos se os textos forem grandes), oferece sugestões, escolha do modelo, nova conversa e salvar resposta em nota. O histórico permanece apenas na memória dessa janela; use Salvar resposta para conservá-la.

Por padrão, somente a conversa é enviada. **Incluir minhas tarefas nesta pergunta** envia até 20 títulos, limitados a 4 mil caracteres. Notas, arquivos e senhas não são enviados automaticamente. As respostas são mostradas como texto, não executadas. A aba de comandos continua separada: `tarefa Revisar projeto`, `nota Ideias`, `foco 25`, `resumo`, `abrir calendário`.

## Executar pelo código

Requisitos: Flutter 3.50.1/Dart 3.14.0 usados nesta entrega, Python 3.10+ e Ollama opcional. O servidor usa apenas a biblioteca padrão Python.

```sh
flutter pub get
flutter test
flutter build web --release --no-wasm-dry-run --no-web-resources-cdn
python tool/prepare_web.py
python tool/web_server.py
```

`prepare_web.py` gera o service worker com todos os arquivos da compilação. Repita depois de **cada** build. Sirva a aplicação na raiz do endereço, não em uma subpasta. `flutter run -d chrome` sozinho não fornece a API de login: use o build com o servidor acima. Atualizações do cache passam a valer depois de fechar todas as abas do NOVA e abrir novamente.

Para o domínio, execute o backend com `--proxy --origin https://nova-ia.duckdns.org` e o Caddy com `caddy run --config tool/Caddyfile --adapter caddyfile`. O backend permanece em 127.0.0.1. A alternativa com certificado próprio é `--host 0.0.0.0 --cert certificado.pem --key chave.pem --origin https://nova-ia.duckdns.org:48676`; o certificado precisa ser confiável no dispositivo.

Para Ollama instalado separadamente:

```sh
ollama pull qwen2.5:0.5b
ollama serve
```

Não execute um segundo `ollama serve` se ele já estiver aberto. Para usar outro modelo, instale-o pelo Ollama e atualize a lista na interface. O build 0.4 verificado é Web; não foram gerados novos APK, IPA ou executáveis nativos Flutter para esta versão. Os projetos Android/iOS/Windows/Linux permanecem no fonte. Compilar iOS continua exigindo macOS e Xcode; usar o app Web dispensa IPA.

## Referências

- [Ollama: API de conversa](https://docs.ollama.com/api/chat)
- [Ollama no Windows](https://docs.ollama.com/windows)
- [Qwen2.5 0.5B](https://ollama.com/library/qwen2.5:0.5b)
- [Caddy: HTTPS automático e requisitos de portas/DNS](https://caddyserver.com/docs/automatic-https)
- [MDN: service workers e contexto seguro](https://developer.mozilla.org/en-US/docs/Web/API/Service_Worker_API/Using_Service_Workers)
