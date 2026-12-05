# NOVA Task — DuckDNS sem encaminhar portas

Configurado em 5 de dezembro de 2026: `https://nova-task.duckdns.org`, sem abrir portas no roteador. O usuário publicou a interface estática no Render e configurou o domínio; a ponte da API foi publicada e conectada depois. HTTPS válido e API autenticada verificados no endereço público.

## Caminho em uso

Celular → site estático Render → ponte Render → ngrok → NOVA no PC.

A interface estática pode carregar mesmo com o PC desligado. A API precisa do PC para entrar online, sincronizar e usar Ollama. O perfil local já preparado continua disponível offline.

O servidor do PC continua em `127.0.0.1:48676`. Contas, senhas derivadas e documentos permanecem no banco local existente; a ponte não grava contas, documentos, cookies ou conteúdo de solicitações em disco ou logs. Render e ngrok processam o tráfego HTTPS ao encaminhá-lo. Não há migração do banco para armazenamento temporário do Render.

## Configuração publicada

- Site estático: `NOVA-TASK-Web`, serviço `srv-dca2s3t9el5s7381gdn0`, repositório `debarrosgabriel14/NOVA-TASK-Web`. O domínio DuckDNS permanece nesse site.
- Ponte: `nova-task-bridge`, serviço `srv-dca34bmk1f9s738jvpdg`, plano **Free** confirmado no painel, código no repositório `debarrosgabriel14/NOVA-TASK`.
- Endereço da ponte: `https://nova-task-bridge.onrender.com`.
- Em **Redirects/Rewrites** do site estático: Source `/api/*`, Destination `https://nova-task-bridge.onrender.com/api/*`, Action **Rewrite**. Não use Redirect: os clientes devem continuar no domínio DuckDNS.
- `PUBLIC_ORIGIN=https://nova-task.duckdns.org` e `UPSTREAM_ORIGIN=https://lunchbox-resale-posture.ngrok-free.dev` na ponte. O Render fornece o endereço próprio do serviço por `RENDER_EXTERNAL_URL`.
- O backend do PC aceita a origem HTTPS exata do ngrok. A ponte valida a origem original DuckDNS antes de traduzir a solicitação. Nenhuma senha é colocada nessas variáveis.

Não é necessário criar outro serviço nem mover o domínio para a ponte. Evite um atualizador DuckDNS que volte a apontar `nova-task` para o IP residencial. Nenhuma forma de pagamento foi adicionada nesta configuração.

Não use `Iniciar-com-HTTPS.cmd` nesta solução: esse é o modo legado de acesso direto. O teste Caddy foi encerrado e nenhuma regra do roteador foi alterada por esta configuração.

## Uso no PC e celular

No PC, abra ngrok para a porta 48676 e **Iniciar-com-ngrok.cmd**. Na ponte, `UPSTREAM_ORIGIN` deve corresponder à URL HTTPS atual do ngrok. Se ela mudar, atualize a variável no Render e publique novamente.

Use `https://nova-task.duckdns.org` no navegador e na entrada do app 0.7. A mesma sessão conecta a sincronização e a NOVA IA. Perfis locais antigos podem ser vinculados pelo NOVA Connect.

Na versão 0.7, o iniciador no modo ngrok habilita cadastro remoto por HTTPS. Criar conta no celular registra a conta no banco do PC antes de abrir o perfil local. Não há senha padrão. A ponte verifica domínio e origem e encaminha apenas o cookie NOVA ao destino fixo. O backend exige a opção explícita --allow-registration para cadastro remoto; sem ela, só permite cadastro local.

## Limites gratuitos e modo offline

O Render gratuito pode suspender a ponte após 15 minutos sem uso; a primeira conexão seguinte pode demorar cerca de um minuto. Se a primeira tentativa de login expirar, aguarde um minuto e tente novamente. O site estático continua disponível. Há limites mensais de uso e tráfego. Sem forma de pagamento, exceder os limites pode suspender o serviço. Não há promessa de hospedagem gratuita ilimitada ou disponibilidade contínua.

O PC e o ngrok precisam estar ligados para login online, sincronização e Ollama. O app nativo e a cópia Web previamente preparada continuam funcionando localmente. No navegador, cada endereço tem seu próprio armazenamento: sincronize no endereço antigo antes de trocar, faça backup de mudanças ainda offline e não limpe os dados.

## Referências e validação

- Render gratuito e limites: https://render.com/docs/free e https://render.com/docs/faq
- Domínios e HTTPS: https://render.com/docs/custom-domains
- Registro A: https://render.com/docs/configure-other-dns
- DuckDNS: https://www.duckdns.org/spec.jsp

O código da ponte está em `hosting/bridge`. Testes: `node --test hosting/bridge/server.test.mjs` (9 casos). A interface pública respondeu 200; a API sem sessão respondeu 401 com `Cache-Control: no-store` e cache externo BYPASS. Login e sincronização devem sempre ser testados com contas descartáveis, preservando contas reais. Veja o relatório móvel 0.6.1 para o teste integrado.
