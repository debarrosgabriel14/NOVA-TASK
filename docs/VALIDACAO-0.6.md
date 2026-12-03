# Validação 0.6 — 3 de dezembro de 2026

Implementação de login e sincronização em validação para a entrega. Este documento será atualizado com o resultado dos builds.

- Análise Dart: sem problemas.
- Suíte anterior e primeiros testes de sincronização: 68 testes passaram; dois casos adicionais verificam IDs únicos por aparelho e comparação independente da ordem visual.
- Servidor: 6 testes passaram, incluindo autenticação, isolamento por conta, revisão condicional, persistência SQLite e proteção de origem.
- Login no Chrome: maiúsculas e espaços nas pontas normalizados; nome inválido e senha curta mostram mensagens claras; cadastro, rejeição de senha errada, entrada online e entrada offline passaram.
- Testes de sincronização cobrem alterações concorrentes, exclusões, edição durante envio, dados remotos inválidos e recusa de vincular o mesmo perfil a outra conta.
- O acesso real ao domínio público por HTTPS e a instalação em aparelhos físicos ainda não foram verificados nesta versão.
