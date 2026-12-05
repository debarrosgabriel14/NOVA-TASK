# NOVA Task 0.7 — a mesma conta no celular e no PC

Instale o APK sobre a versão anterior, preservando os dados. No iPhone, o IPA é sem assinatura e precisa ser assinado para instalação; mantenha o mesmo identificador do app e a mesma identidade de assinatura para preservar os dados e o acesso ao Keychain.

Na entrada, use https://nova-task.duckdns.org e a conta do PC. **Criar conta** registra o usuário no PC; o PC, o NOVA e o ngrok precisam estar ligados. Se falhar, o app não apresenta um perfil local como conta criada no servidor.

Deixe **Manter conectado neste aparelho** marcado. Ao reabrir, a cópia local é desbloqueada usando armazenamento protegido do Android/iOS, mesmo offline. A sessão do servidor volta automaticamente e a NOVA IA usa a mesma conta. Nenhuma senha é salva. A sessão online lembrada dura até 90 dias; quando expirar, entre em NOVA Connect novamente. Fechar o app não encerra a sessão; **Sair da conta** remove o acesso salvo e tenta revogar a sessão no PC, preservando os dados criptografados. Se o PC estiver offline, a revogação remota não pode ser confirmada, mas o acesso salvo no aparelho é removido.

## Dados de versões anteriores

Se a senha local antiga for diferente da conta do PC, escolha **Abrir perfil antigo ou usar offline**, use a senha local anterior e abra **NOVA Connect**. Entre com a conta do PC ou marque **Criar esta conta no PC**. Os dados são reunidos com preservação de conflitos; um perfil já vinculado a outra conta não é reatribuído. Faça um backup antes de desinstalar. Não é necessário desinstalar para atualizar o Android.

## Servidor e ponte

Atualize NOVA-Iniciar.exe e NOVA-Servidor.exe na pasta completa do pacote Web e execute Iniciar-com-ngrok.cmd. O iniciador usa --allow-registration apenas no modo ngrok; cadastro remoto requer HTTPS. O banco existente permanece em %LOCALAPPDATA%/NOVA-Task/server/users.sqlite3. A ponte Render também precisa da atualização que permite encaminhar /api/register, mantendo a validação de origem. O site estático atual continua compatível. Nenhuma porta do roteador é alterada.

## Limites

Sincronização funciona com o app aberto; o PC precisa estar ligado para cadastro, login online, sincronização e Ollama. A cópia local previamente preparada funciona offline. A ponte gratuita pode demorar cerca de um minuto para acordar. Não houve teste de instalação e armazenamento protegido em aparelhos físicos. O IPA é compilado em macOS sem assinatura; compilação iOS não pode ser feita neste Windows. A assinatura final deve manter os direitos de Keychain configurados no projeto. No Android, backup automático está desativado para evitar restaurar uma sessão sem a chave correspondente.

Compilação: Flutter 3.50.1; flutter pub get; flutter build apk --release. Para iOS no macOS com Xcode: bash tool/ios_sem_assinatura.sh. O workflow IPA sem assinatura reproduz esse processo. Os demais comandos de execução e plataformas estão no README do projeto.
