# Validação 0.6 — atualizada em 4 de dezembro de 2026

## Domínio nova-task.duckdns.org

- DNS público consultado: registro A corresponde ao IP público do PC; não havia registro AAAA.
- Caddy do pacote 0.6 validou a configuração e respondeu HTTP 308 em loopback com o Host solicitado. As regras de entrada do Windows incluem esse executável no perfil público ativo.
- As validações externas HTTP-01 (porta 80) e TLS-ALPN-01 (443) falharam por timeout de conexão. Certificado não emitido e acesso público DuckDNS não concluído. Caddy de teste encerrado; ngrok preservado.
- Após a orientação de não encaminhar portas, o novo iniciador de acesso direto foi retirado. Preparada ponte Node para o plano gratuito Render, usando o ngrok atual. O guia `DUCKDNS.md` descreve a publicação e as verificações ainda necessárias; Render e DuckDNS não estão declarados como publicados/validados.
- Suíte final do servidor/iniciador: 12 testes Python. Ponte: 7 testes Node passaram, cobrindo origem, cadastro remoto, destino fixo, cookies, cache de API e documentos maiores que 100 KB. O banco e as contas continuam no PC.

## Acesso pelo ngrok

- O iniciador reconheceu `https://lunchbox-resale-posture.ngrok-free.dev` apontando para `http://localhost:48676`. O servidor foi configurado com essa origem exata e permanece ligado somente a 127.0.0.1.
- O endereço público respondeu HTTP 200 com o formulário NOVA. A API sem sessão respondeu 401. A conta real existente foi preservada; nenhuma senha real foi solicitada, redefinida ou usada nos testes.
- Teste integrado no Chrome concluído pelo HTTPS público: login em dois contextos isolados, tarefa do primeiro cliente chegando ao segundo, recarga totalmente offline, nova tarefa offline, outra tarefa online, reconexão e reunião das três tarefas em ambos os clientes e no banco do servidor.
- Uma segunda conta de teste permaneceu vazia. Conteúdo local verificado como cifrado e cache offline sem respostas `/api/`. Nenhum erro JavaScript durante o cenário aprovado.
- As duas contas temporárias e suas sessões/documentos foram removidos ao terminar. A contagem de contas reais permaneceu 1 antes/depois.
- O teste usou telas 1440×1000 e 390×844, e um User-Agent de teste documentado pelo ngrok para evitar a tela inicial do plano gratuito na automação. No navegador comum, o visitante deve confirmar o próprio endereço na tela **Visit Site** antes de preparar o acesso offline.
- A espera do teste foi corrigida para aguardar efetivamente a descriptografia/persistência, em vez de tratar uma Promise como condição satisfeita. O teste também confirma o texto no editor antes de enviar, aguardando a transferência de foco da camada de acessibilidade do Flutter.
- O arquivo `tool/test_web_sync.cjs` reproduz o cenário. Use um banco descartável ou um executor que reserve e remova somente as contas temporárias exatas, nunca credenciais ou dados de uma conta real.

## Código e testes

- Análise Dart: sem problemas na entrega 0.6.
- Suíte Flutter completa: 68 testes passaram. Após os ajustes finais, passaram novamente os 8 testes de sincronização (2 novos) e os 12 testes centrais; 70 casos distintos verificados no total.
- Os testes de sincronização abrangem alterações concorrentes, exclusões, edição durante envio, versões conflitantes de notas, reabertura preservando a base comum, IDs por aparelho, outra conta e dados remotos inválidos.
- Servidor/iniciador: 10 testes Python passaram, incluindo isolamento, persistência, revisões condicionais, autenticação, origem, cadastro somente local, cookies seguros, último cabeçalho encaminhado pelo ngrok e detecção do túnel correto.
- Preparo offline reduzido de 41 para 26 arquivos, aproximadamente 18,4 MB. Mantidos os CanvasKit padrão e Chromium; mapas de depuração e renderizadores não usados por esta compilação foram excluídos do pré-carregamento.
- Caddy continua disponível como alternativa; configuração convertida sem erro e limite de 8.000.000 bytes para cópias grandes. Login/chat mantêm limite de 100 KB no servidor.

## Builds

- Web release compilada com recursos locais e cache offline. O teste integrado usou o servidor Windows compilado por PyInstaller, não somente um simulador.
- Android release: `dev.novatask.nova_task`, versão 0.6.0/build 6, Android mínimo 24; assinatura verificada com a mesma chave de desenvolvimento anterior. Não instalado em aparelho físico.
- iOS: [compilação em macOS concluída](https://github.com/debarrosgabriel14/NOVA-TASK/actions/runs/47140396704), revisão `41e7b37`. IPA baixado e verificado: versão 0.6.0/build 6, iPhoneOS, mínimo iOS 15, integridade ZIP íntegra. Executável principal sem assinatura; sem perfil de provisionamento. Não instalado em iPhone físico.
- O ajuste ngrok é no servidor/iniciador e na preparação Web. APK/IPA 0.6 já permitem informar o novo endereço; não exigem recompilação por causa da URL.
- Aplicativos nativos Windows/Linux não recompilados. O pacote de PC usa Web e servidor Windows.

## Limites da verificação

O acesso público pelo ngrok foi confirmado, mas a instalação e a troca de dados em um Android/iPhone físico ainda não foram verificadas. A tela móvel no teste é um navegador em dimensão de celular. A conexão direta por `nova-ia.duckdns.org` não foi reparada; use o endereço ngrok documentado em `NGROK.md`.

Os bloqueios anteriores à execução do novo binário foram superados na configuração posterior autorizada com ngrok. O executável atualizado e o teste integrado descrito acima rodaram com sucesso. O PC e o ngrok precisam continuar ligados; não há sincronização com o app fechado.
