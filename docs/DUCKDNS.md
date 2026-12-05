# NOVA Task — DuckDNS sem encaminhar portas

Objetivo: `https://nova-task.duckdns.org`, sem abrir portas no roteador, usando uma ponte externa gratuita. O endereço ainda depende da publicação e da validação HTTPS; DNS sozinho não conclui a configuração.

## Caminho preparado

Celular → HTTPS no Render → HTTPS no ngrok → NOVA no PC.

O servidor do PC continua em `127.0.0.1:48676`. Contas, senhas derivadas e documentos permanecem no banco local existente; a ponte não grava contas, documentos, cookies ou conteúdo de solicitações em disco ou logs. Render e ngrok processam o tráfego HTTPS ao encaminhá-lo. Não há migração do banco para armazenamento temporário do Render.

## Publicar a ponte

1. Entre em https://dashboard.render.com com sua própria conta. Não envie senha ou token no chat.
2. Crie um **Blueprint** pelo repositório `https://github.com/debarrosgabriel14/NOVA-TASK`, usando o `render.yaml` da raiz. Ele define um único serviço Node **Free**, sem banco ou disco pago, e sem publicação automática em commits posteriores.
3. Confira **Free** antes de criar. Não adicione forma de pagamento para esta configuração. Se o serviço exigir cartão, upgrade ou plano pago, pare: essa etapa precisa de outra alternativa gratuita.
4. Aguarde o serviço e confira o endereço `onrender.com` mostrado no painel. Mantenha o NOVA e ngrok ligados no PC. Entre com a conta NOVA existente e confira a sincronização antes de mudar o DuckDNS.
5. Nas configurações do serviço, adicione exatamente **nova-task.duckdns.org** em **Custom Domains**. Confira as instruções e o tipo de domínio exibidos no painel. A lista pública de sufixos inclui `duckdns.org`, mas a classificação efetiva e a aceitação do domínio ainda precisam ser verificadas no Render.
6. Se o painel aceitar o registro A, coloque no DuckDNS o IPv4 indicado pelo Render (a documentação atual informa `216.24.57.1`). Não use o IP do seu PC. Remova um AAAA antigo apenas desse domínio se existir. Desative o atualizador automático **somente para nova-task**, para ele não voltar a apontar ao PC.
7. Se for exigido um CNAME ou outra validação que o DuckDNS não permita, não invente um IP nem mude outros domínios: a compatibilidade ainda não foi confirmada e será necessário ajustar a alternativa.
8. Use **Verify** no Render e aguarde o certificado HTTPS válido. Só depois atualize o endereço no celular.

Não use `Iniciar-com-HTTPS.cmd` nesta solução: esse é o modo legado de acesso direto. O teste Caddy foi encerrado e nenhuma regra do roteador foi alterada por esta configuração.

## Uso no PC e celular

No PC, abra ngrok para a porta 48676 e **Iniciar-com-ngrok.cmd**. Na ponte, `UPSTREAM_ORIGIN` deve corresponder à URL HTTPS atual do ngrok. Se ela mudar, atualize a variável no Render e publique novamente.

Depois de validar o domínio, use `https://nova-task.duckdns.org` no navegador e em **NOVA Connect → Servidor NOVA (HTTPS)**. Para Ollama, informe também esse endereço na conexão da NOVA IA. APK e IPA 0.6 já aceitam o campo de endereço; não é necessário recompilá-los.

O cadastro continua disponível somente em localhost no PC. Não há senha padrão. A ponte verifica o domínio e a origem antes de encaminhar login ou alterações, bloqueia cadastro remoto e encaminha apenas o cookie de sessão NOVA ao destino fixo configurado.

## Limites gratuitos e modo offline

O Render gratuito pode suspender o serviço após 15 minutos sem uso; a primeira abertura seguinte pode demorar cerca de um minuto. Há limites mensais de uso e tráfego. Sem forma de pagamento, exceder os limites pode suspender o serviço. Não há promessa de hospedagem gratuita ilimitada ou disponibilidade contínua.

O PC e o ngrok precisam estar ligados para login online, sincronização e Ollama. O app nativo e a cópia Web previamente preparada continuam funcionando localmente. No navegador, cada endereço tem seu próprio armazenamento: sincronize no endereço antigo antes de trocar, faça backup de mudanças ainda offline e não limpe os dados.

## Referências e validação

- Render gratuito e limites: https://render.com/docs/free e https://render.com/docs/faq
- Domínios e HTTPS: https://render.com/docs/custom-domains
- Registro A: https://render.com/docs/configure-other-dns
- DuckDNS: https://www.duckdns.org/spec.jsp

O código da ponte está em `hosting/bridge`. Testes: `node --test hosting/bridge/server.test.mjs`. Os testes locais não comprovam a publicação no Render nem a emissão do certificado para DuckDNS. Essas etapas devem ser verificadas no serviço real.
