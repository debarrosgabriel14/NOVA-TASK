# NOVA Task 0.6.1 — verificação em 5 de dezembro de 2026

## Aplicativos

- Fonte móvel: revisão `725757e8bf11e0ec707e95331c7c6ef8c87b23ca`. Versão 0.6.1, build 7, endereço padrão `https://nova-task.duckdns.org` em NOVA Connect e NOVA IA. Não há senha ou token de serviço nos aplicativos.
- Android release compilado no Windows. Pacote `dev.novatask.nova_task`, Android mínimo API 24, target API 36. Assinatura APK verificada, mesma chave de desenvolvimento anterior: SHA-256 `57cce9cd8951ff48075764d47fb9181a9c6915dba5e838acac390a923258ebb2`.
- iOS release compilado sem assinatura no macOS pelo [workflow 47538159912](https://github.com/debarrosgabriel14/NOVA-TASK/actions/runs/47538159912). Arquivo IPA baixado, ZIP íntegro, versão 0.6.1/build 7, iOS mínimo 15. Executável principal sem comando de assinatura e sem perfil de provisionamento. Precisa de assinatura para instalação normal no iPhone.
- Os dois aplicativos foram compilados, mas não instalados nem testados em aparelhos físicos. O fonte empacotado também inclui a ponte e a documentação posteriores ao commit da compilação móvel; não houve outra alteração Dart.

## Domínio, contas e sincronização

- Interface estática já publicada pelo usuário no Render e domínio DuckDNS com HTTPS válido. Ponte `nova-task-bridge.onrender.com` publicada no plano Free, revisão `d99929c`.
- Regra salva no site estático: `/api/*` → `https://nova-task-bridge.onrender.com/api/*`, tipo Rewrite. Não foram criadas regras no roteador nem adicionada forma de pagamento.
- Resposta pública do site 200; API sem autenticação 401, `Cache-Control: no-store` e cache externo BYPASS.
- Teste integrado no Chrome pelo domínio DuckDNS com User-Agent comum: login em dois contextos isolados, tarefa do primeiro chegando ao segundo, recarga offline, tarefa offline, outra tarefa online, reconexão e reunião das três tarefas em ambos os clientes e no servidor.
- Uma conta separada permaneceu isolada. Armazenamento local cifrado, cache sem respostas da API e nenhuma falha JavaScript no cenário verificado. Teste em dimensões desktop e celular, não em aparelho físico.
- As duas contas temporárias e seus dados/sessões foram removidos ao final. A contagem de contas reais permaneceu 1 antes/depois; nenhuma credencial real foi usada.
- 12 testes Python do servidor/iniciador e 8 testes Node da ponte passaram. A ponte aceita somente destinos e origens configurados, mantém o cadastro no PC e encaminha apenas o cookie NOVA.

## Limites operacionais

A ponte gratuita pode adormecer após inatividade, atrasando a primeira conexão em aproximadamente um minuto. Se o login expirar, aguarde e tente novamente. Mantenha PC e ngrok ligados para contas online/sincronização; Ollama é necessário somente para as respostas da IA. O perfil local continua disponível offline. A hospedagem gratuita tem limites de uso e tráfego. Veja `DUCKDNS.md` para a configuração real e os links oficiais.
