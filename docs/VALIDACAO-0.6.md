# Validação 0.6 — 3 de dezembro de 2026

## Código e testes

- Análise Dart: sem problemas.
- Suíte Flutter completa: 68 testes passaram. Depois dos ajustes finais, os 8 testes de sincronização (incluindo 2 novos) e os 12 testes centrais passaram novamente; 70 casos distintos verificados no total.
- Sincronização: dados nos dois sentidos entre instâncias Web/nativa do cliente, transporte de cookie nativo, reabertura preservando o histórico comum, alterações offline, rejeição/repetição após conflito de revisão, edição durante envio, conflito de notas preservando as duas versões, exclusão concorrente com edição, IDs distintos com o mesmo relógio, comparação independente da ordem visual, recusa de outra conta e rejeição de dados inválidos.
- Servidor Python: 6 testes passaram. Incluem isolamento entre contas, persistência SQLite em outra instância, revisão condicional, conteúdo acima de 100 KB, autenticação, proteção de origem e acesso ao Ollama simulado.
- Configuração do Caddy convertida sem erro: aceita 8.000.000 bytes; login/chat continuam limitados a 100 KB no servidor.

## Navegador

- Chrome com a compilação 0.6: formulário aceita maiúsculas e espaços externos; nomes inválidos e senhas curtas geram avisos claros; cadastro, rejeição de senha incorreta, login e abertura offline passaram.
- NOVA Connect abriu em telas de 1440×1000 e 390×844 sem erro JavaScript. Com o servidor antigo, mostrou corretamente a necessidade de atualizar o PC.
- O teste integrado de sincronização no navegador com o novo executável foi preparado em `tool/test_web_sync.cjs`, mas **não executado**: a revisão automática bloqueou a inicialização do executável de teste, informando apenas “blocked by policy”. Os testes Python validaram as rotas reais em um servidor de teste; os testes Dart validaram os clientes com transporte simulado. Isso não substitui uma prova completa entre aparelhos físicos.

## Builds

- Web release compilada, recursos locais e cache offline gerados.
- Servidor Windows `NOVA-Servidor.exe` gerado por PyInstaller. Inicialização deste novo binário não verificada devido ao bloqueio descrito acima.
- Android release compilado: `dev.novatask.nova_task`, versão 0.6.0, build 6, Android mínimo 24. Assinatura verificada com a mesma chave de desenvolvimento das entregas anteriores. Não instalado em aparelho físico.
- iOS: compilação sem assinatura solicitada no [GitHub Actions](https://github.com/debarrosgabriel14/NOVA-TASK/actions/runs/47140396704), revisão `41e7b37`. Ainda em fila ao registrar este resultado; o IPA 0.5 não deve ser confundido com um IPA 0.6.
- Aplicativos nativos Windows/Linux não recompilados. O pacote de PC usa a versão Web com servidor Windows.

## Acesso real

O login corrigido já foi aplicado aos arquivos estáticos do Web 0.4 que estavam em uso. O servidor antigo em execução não foi substituído: é necessário fechá-lo e iniciar o pacote 0.6 para ter a nova API. O pacote novo preserva a pasta de contas existente; não foi criada nem redefinida uma conta real durante os testes.

A conexão HTTPS pública de `nova-ia.duckdns.org` continua pendente. A troca real entre este PC e o celular não foi verificada. Sem HTTPS acessível no celular, as ferramentas continuam locais, mas não há sincronização remota.
