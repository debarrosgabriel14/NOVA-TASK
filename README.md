# NOVA Task 0.7 · Web, Android e iOS

A versão 0.7 usa a conta do PC na entrada do celular. Criar conta registra o usuário no servidor; Manter conectado guarda a sessão e a chave da cópia local no armazenamento protegido do aparelho, sem salvar a senha. Ao reabrir, o app funciona offline e reconecta automaticamente quando o PC estiver disponível. A NOVA IA usa a mesma conta.

Consulte o [guia do celular 0.7](docs/CELULAR-0.7.md). Para um perfil de versões anteriores, escolha Abrir perfil antigo ou usar offline e vincule a conta em NOVA Connect. Dados locais não são apagados por Sair da conta.

**Endereço em uso:** https://nova-task.duckdns.org. O PC executa ngrok e Iniciar-com-ngrok.cmd; o site e a ponte gratuitos no Render encaminham a API até ele, sem abrir portas no roteador. Veja o [guia DuckDNS](docs/DUCKDNS.md) e o [guia ngrok](docs/NGROK.md). O modo Caddy é legado e não faz parte desta configuração.

O PC precisa estar ligado para cadastro, login online, sincronização e Ollama. Uma cópia local já preparada continua disponível offline. A sincronização funciona com o app aberto; o Ollama só é necessário para a conversa generativa.

Mini desktop em português para Android, iOS, Windows, Linux e Web. O [guia da suíte](docs/SUITE-0.3.md) descreve as ferramentas e o [guia de sincronização](docs/SINCRONIZACAO-0.6.md) documenta a reunião de dados e os conflitos. Instruções específicas de login 0.6 foram substituídas pelo guia 0.7.

## Começar pelo código

Instale o [Flutter](https://docs.flutter.dev/install) 3.50.1, adicione `flutter/bin` ao PATH e abra um terminal na pasta deste projeto, onde está `pubspec.yaml`. Confira a versão usada na entrega em [Validação](docs/VALIDACAO.md). Mantenha `pubspec.lock` para reproduzir as dependências.

```sh
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter devices
```

O primeiro preparo precisa de internet para baixar Flutter e dependências. Corrija no `flutter doctor` os requisitos da plataforma que deseja usar; não é necessário preparar todas para executar uma só.

### Web

Para compilar, preparar o cache offline e servir com login:

```sh
flutter build web --release --no-wasm-dry-run --no-web-resources-cdn
python tool/prepare_web.py
python tool/web_server.py
```

Abra `http://localhost:48676` no navegador. O servidor Python fornece as contas e a ponte autenticada para Ollama. Não abra `index.html` diretamente. Um site estático precisa encaminhar /api/* à ponte, como descrito no guia DuckDNS. Sirva a aplicação na raiz do endereço.

Os dados ficam separados por conta e por origem do navegador (protocolo, endereço e porta). Depois da primeira entrada e do preparo do cache, o mesmo endereço abre offline. Ollama depende do PC ligado. O login inicia a sincronização da conta entre dispositivos. HTTPS confiável é necessário no celular. Consulte os limites e passos no [guia Web](docs/WEB-0.4.md).

### Android

Prepare Android Studio, Android SDK, Command-line Tools e Java 21 ou superior compatível com o Gradle deste projeto; prefira o JDK fornecido pelo Android Studio. Instale pelo SDK Manager as versões de SDK/Build Tools solicitadas pelo Flutter e Gradle. Revise as licenças com `flutter doctor --android-licenses`. Conecte um aparelho com depuração USB ou inicie um emulador. [Preparação oficial Android](https://docs.flutter.dev/platform-integration/android/setup).

```sh
flutter devices
flutter run -d ID_DO_DISPOSITIVO
flutter build apk --debug
```

O APK de desenvolvimento é gerado em `build/app/outputs/flutter-apk/app-debug.apk`. Para testar a compilação otimizada:

```sh
flutter build apk --release
```

O arquivo correspondente é `build/app/outputs/flutter-apk/app-release.apk`. Sem SDK local, o workflow **APK Android** compila em Ubuntu no GitHub; esse artefato usa a chave temporária do runner e deve ser assinado com a chave original antes de atualizar uma instalação anterior. Nunca envie a chave privada ao repositório. A configuração inicial pode usar a chave de desenvolvimento; um build `release` sozinho não representa assinatura de distribuição. Para publicar, configure seu identificador de aplicativo e sua própria assinatura, mantenha keystore e senhas fora do repositório e siga o [guia oficial de distribuição Android](https://docs.flutter.dev/deployment/android). O formato para Google Play normalmente será gerado por `flutter build appbundle` após essa configuração.

### Windows

Se o Flutter pedir suporte a links simbólicos, ative o Modo de Desenvolvedor do Windows nas configurações do sistema. Compile em Windows com Visual Studio e a carga **Desenvolvimento para desktop com C++**, incluindo o Windows SDK. Visual Studio Code sozinho não fornece esse compilador. [Preparação oficial Windows](https://docs.flutter.dev/platform-integration/windows/setup).

```sh
flutter run -d windows
flutter build windows --release
```

O bundle fica em `build/windows/x64/runner/Release` para um destino x64. Execute `nova_task.exe` dessa pasta. Ao distribuir, mantenha juntos o executável, as DLLs e a pasta `data`; não copie apenas o `.exe`. Não há instalador MSIX nem publicação na Microsoft Store neste MVP.

### Linux

Compile em Linux. Em Ubuntu/Debian, instale as bibliotecas de desenvolvimento exigidas pelo Flutter; os nomes podem variar em outras distribuições. [Preparação oficial Linux](https://docs.flutter.dev/platform-integration/linux/setup).

```sh
sudo apt-get update
sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev libstdc++-12-dev libsecret-1-dev
flutter doctor -v
flutter run -d linux
flutter build linux --release
```

O bundle x64 fica em `build/linux/x64/release/bundle`; execute `nova_task` dentro dele. Distribua a pasta inteira. A máquina de destino precisa das bibliotecas compatíveis; não foi produzido pacote universal AppImage, Flatpak ou Snap.

### iOS

**Para gerar apenas o IPA sem assinatura**, execute `bash tool/ios_sem_assinatura.sh` em um Mac com Xcode e Flutter. O arquivo sai em `build/ios/NOVA-Task-sem-assinatura.ipa`. Esse caminho dispensa certificado e perfil de provisionamento.

**Usando Windows e GitHub Actions:** coloque o conteúdo da pasta `nova_task` na raiz de um repositório seu, incluindo `.github`. Abra **Actions → IPA sem assinatura → Run workflow**. Depois do sucesso, baixe **NOVA-Task-iOS-sem-assinatura** em **Artifacts**. O fluxo usa um Mac hospedado. Consulte a validação da versão para saber quais builds foram verificados. Para instalação normal em um iPhone, o app precisa de assinatura aceita pelo aparelho. A versão Web pode ser usada sem IPA.

O build nativo exige **um Mac com Xcode**, ferramentas de linha de comando, suporte iOS e, conforme os plugins/resolução usados, CocoaPods. Windows e Linux não compilam uma IPA utilizável por si só. [Preparação oficial iOS](https://docs.flutter.dev/platform-integration/ios/setup).

No Mac, instale as dependências, abra um simulador pelo Xcode e execute:

```sh
flutter pub get
flutter devices
flutter run -d ID_DO_SIMULADOR
flutter build ios --simulator
```

Para aparelho real, abra `ios/Runner.xcworkspace`, defina um Bundle Identifier próprio, selecione a equipe em **Signing & Capabilities** e configure a assinatura. A distribuição por TestFlight/App Store exige a conta e o provisionamento correspondentes. Depois:

```sh
flutter build ipa --release
```

Uma IPA sem assinatura/provisionamento adequado não é instalável de forma geral. Este projeto não inclui certificados Apple, perfis ou conta de publicação. Consulte o [guia oficial de distribuição iOS](https://docs.flutter.dev/deployment/ios).


