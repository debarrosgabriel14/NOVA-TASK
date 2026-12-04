# NOVA Task 0.6 — Web e celular

Esta atualização corrige o aviso de login “Atenda ao formato solicitado” e acrescenta sincronização pela conta do servidor. Nas versões 0.4/0.5, os cofres do navegador e do celular eram separados; nomes iguais não sincronizavam dados.

O acesso pelo ngrok foi acrescentado depois desta entrega inicial. Para esse modo, siga o [guia ngrok](NGROK.md) e use o endereço HTTPS do túnel no lugar de DuckDNS.

## Atualizar e usar

1. No PC, feche o iniciador antigo do NOVA. Extraia o pacote Web 0.6 inteiro e abra `Iniciar-local.cmd` (acesso no PC) ou `Iniciar-com-HTTPS.cmd` (acesso pelo domínio, se o HTTPS estiver funcionando). Os dados da conta continuam em `%LOCALAPPDATA%\NOVA-Task\server`; não apague essa pasta.
2. Abra `http://localhost:48676` no PC. Na primeira utilização, escolha seu usuário e sua senha e clique em **Criar conta no PC**. A conta do roteador e o perfil local do aplicativo não criam essa conta automaticamente. O usuário aceita letras sem acento, números, ponto, hífen e sublinhado; maiúsculas e espaços nas pontas são ajustados. A senha continua sensível a maiúsculas e precisa ter 8–128 caracteres.
3. Se aparecer a interface antiga, abra o site com o PC ligado, aguarde a preparação da atualização, feche todas as abas do NOVA e abra de novo. Não limpe os dados do navegador: eles contêm sua cópia local. Use sempre o mesmo endereço para acessar o mesmo cofre local.
4. Instale o APK/IPA 0.6 mantendo os dados do aplicativo, quando o dispositivo permitir. Abra seu perfil local existente. Em **NOVA Connect**, informe `https://nova-ia.duckdns.org`, o usuário e a senha da conta criada no PC. Clique em **Conectar minha conta**. Não é necessário apagar o perfil local nem recriar suas tarefas.
5. Os dados locais e da conta são reunidos. No Web, a sincronização começa automaticamente após entrar. No celular, conecte pelo NOVA Connect a cada nova sessão após encerrar ou bloquear o app. As credenciais do servidor não são salvas. Pode usar **Sincronizar agora** para enviar antes de sair.

## O que sincroniza

Tarefas (incluindo etapas e prioridade), notas, calendário, documentos, planilhas e arquivos de código. A atualização ocorre a cada 15 segundos com o aplicativo aberto e conectado. O PC precisa estar ligado para intermediar a troca. O Ollama não precisa estar ativo para sincronizar; ele é necessário apenas para respostas da NOVA IA.

Sem conexão, as ferramentas continuam locais. Se a sessão ainda for válida, a sincronização retoma quando a conexão voltar. Se a sessão expirar, entre novamente. Não há serviço de sincronização com o app fechado ou suspenso. O timer de foco, layout de janelas, conversa temporária da IA e arquivos externos não são sincronizados.

Exclusões são propagadas quando o outro dispositivo não editou o item desde a última sincronização. Se houver edição simultânea do mesmo item, as duas versões são preservadas; uma aparece como “(outra versão)”. Uma edição concorrente com exclusão é preservada. Isso evita escolher silenciosamente uma versão e perder texto. Depois de conferir, você pode apagar a cópia que não quiser.

## Contas e armazenamento

O servidor guarda uma cópia por conta em SQLite e valida a revisão antes de aceitar uma atualização. A identidade do servidor é persistente. O perfil fica vinculado à primeira conta/servidor conectado para evitar enviar seus dados para outra conta por engano. Para usar outra conta, abra um perfil local separado.

As senhas são verificadas por PBKDF2; sessões não aparecem em logs nem no código. Os cofres do navegador e do celular continuam criptografados. A cópia sincronizada no banco do PC é legível por quem tem acesso a esse arquivo; não é criptografia de ponta a ponta. Proteja o acesso ao seu computador. Backups exportados pelo menu são JSON legível e não incluem a sessão ou a cópia interna de controle da sincronização.

## Limitação atual do endereço público

O aplicativo exige HTTPS confiável para acessar o PC pelo celular. Esta atualização não resolve, por si só, a falha externa de acesso/certificado de `nova-ia.duckdns.org` identificada anteriormente. Enquanto esse endereço não abrir em HTTPS no telefone, ele poderá usar os dados locais, mas não conectar ao servidor. A sincronização foi verificada em ambiente de teste; o acesso real entre este PC e o iPhone ainda depende dessa conexão.

## Compilar

Use Flutter 3.50.1 / Dart 3.14.0 e preserve `pubspec.lock`.

```sh
flutter pub get
flutter test
flutter build web --release --pwa-strategy=none --no-web-resources-cdn
python tool/prepare_web.py
python tool/web_server.py
flutter build apk --release
```

Para gerar o executável do servidor no Windows: `python -m PyInstaller --onefile --name NOVA-Servidor tool/web_server.py`. O pacote entregue já contém esse executável e o iniciador, além do Ollama/modelo do pacote anterior.

No macOS com Xcode, execute `bash tool/ios_sem_assinatura.sh`. O fluxo GitHub Actions também compila em macOS. O IPA é **sem assinatura**; a instalação convencional em iPhone exige uma assinatura aceita pelo dispositivo. Compilar um IPA não significa que ele foi instalado ou testado em um iPhone. Consulte `VALIDACAO-0.6.md` para os resultados desta versão.
