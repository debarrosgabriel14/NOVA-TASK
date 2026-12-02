# NOVA Task 0.5 para Android e iOS

Esta atualização é para os aplicativos instalados no celular. O pacote Web 0.4 e as configurações do roteador permanecem como estavam.

## O que mudou

- Usuário e senha locais, com criação de perfil diretamente no aparelho, mesmo sem internet.
- Dados de cada perfil criptografados com AES-GCM e chave derivada da senha por PBKDF2-SHA256 (600 mil iterações). A derivação roda fora da interface para não congelar a tela. A senha não é salva.
- Botão Bloquear salva o trabalho antes de fechar o perfil. Ao reabrir o aplicativo depois de encerrá-lo, é necessário entrar novamente. Não há bloqueio automático por tempo de inatividade nesta versão.
- Na primeira criação de perfil, a opção “Trazer meus dados da versão anterior” transfere tarefas, notas, arquivos, calendário e foco. A cópia antiga só é removida após verificar a cópia criptografada. Exporte um backup na versão anterior antes de atualizar.
- NOVA IA com conversa de múltiplas mensagens, seleção de modelo, sugestões, contexto opcional de tarefas, nova conversa e salvar resposta em nota.
- Conexão autenticada ao servidor do PC pelo aplicativo. Senha e sessão do servidor ficam apenas na memória dessa janela; as requisições não seguem redirecionamentos nem aceitam certificado inválido.

## Começar

Instale a atualização mantendo o app anterior, quando o aparelho permitir. Abra o NOVA, crie um usuário local e uma senha com pelo menos 8 caracteres, confirme a senha e mantenha a opção de importar os dados antigos marcada se ela aparecer. As ferramentas locais funcionam sem PC e sem internet desde a primeira abertura.

A conta local pertence a este aparelho. Ela não cria uma conta no PC e não sincroniza os dados. Na NOVA IA → Modelo IA, informe o endereço HTTPS do servidor e a conta que você criou no servidor NOVA do PC. O endereço sugerido é `https://nova-ia.duckdns.org`. A conexão exige HTTPS válido, o PC ligado e um modelo Ollama instalado. O app não corrige o bloqueio externo das portas nem instala um modelo dentro do telefone.

Sem servidor, use NOVA IA → Comandos: `tarefa Revisar projeto`, `nota Minhas ideias`, `foco 25`, `resumo` e `abrir calendário`. Não há respostas generativas simuladas no modo offline.

Guarde a senha: não existe recuperação de senha neste MVP. Exporte backups pelo menu Dados e backup. Os arquivos de backup são JSON legível, não cofres criptografados. Remover o app ou limpar seus dados pode apagar os perfis. Se você optar por não importar a cópia antiga, ela será preservada no armazenamento anterior sem a nova criptografia.

## APK e IPA

Android: o identificador `dev.novatask.nova_task` foi mantido e o número da versão aumentou para 0.5.0, build 5. O APK usa a chave de desenvolvimento local, como as entregas anteriores; não é uma publicação na Play Store.

iOS: projeto compilável com macOS/Xcode e fluxo GitHub Actions incluído. O IPA pedido é **sem assinatura**. A instalação convencional em um iPhone ainda exige assinatura aceita pelo dispositivo; produzir o arquivo não remove essa exigência. Não foi testado em iPhone físico.

## Reproduzir

```sh
flutter pub get
flutter test
flutter build apk --release
```

No Mac com Xcode:

```sh
bash tool/ios_sem_assinatura.sh
```

A implementação usa Flutter 3.50.1/Dart 3.14.0 e cryptography 2.9.0. Preserve o pubspec.lock. Consulte docs/VALIDACAO.md para os resultados efetivamente verificados nesta entrega.
