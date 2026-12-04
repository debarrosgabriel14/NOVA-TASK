# NOVA Task 0.6 · Web, Android e iOS

A versão 0.6 corrige a validação do login Web e conecta tarefas, notas, arquivos e calendário à conta do servidor do PC. Consulte o [guia de sincronização](docs/SINCRONIZACAO-0.6.md) e os [resultados de validação](docs/VALIDACAO-0.6.md).

No Web, os dados sincronizam após entrar; no celular, abra **NOVA Connect** e conecte a mesma conta do servidor. As ferramentas continuam locais sem internet. O PC precisa estar ligado e acessível por HTTPS para o celular sincronizar. A sincronização não exige Ollama; a conversa generativa da NOVA IA exige.

**No Windows, sem instalar Flutter:** extraia o pacote Web 0.6 inteiro e execute `Iniciar-local.cmd`. Crie a conta em `http://localhost:48676`. Para acesso pelo domínio, use `Iniciar-com-HTTPS.cmd` quando o HTTPS público estiver funcionando. Feche o iniciador anterior antes de abrir o novo. Os dados da conta permanecem na pasta local do NOVA.

Mini desktop em português para Android, iOS, Windows, Linux e Web. O [guia da suíte](docs/SUITE-0.3.md) descreve as ferramentas; a sincronização antiga por URL/token foi substituída pelo NOVA Connect autenticado. Os [recursos do celular 0.5](docs/CELULAR-0.5.md) continuam presentes.

Para usar o túnel ngrok já configurado no PC, abra `Iniciar-com-ngrok.cmd`. Consulte o [guia ngrok](docs/NGROK.md). O endereço HTTPS é detectado automaticamente e pode ser informado nos apps 0.6.

## Começar pelo código

Instale o [Flutter estável](https://docs.flutter.dev/install), adicione `flutter/bin` ao PATH e abra um terminal na pasta deste projeto, onde está `pubspec.yaml`. Confira a versão usada na entrega em [Validação](docs/VALIDACAO.md). Mantenha `pubspec.lock` para reproduzir as dependências.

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

Abra `http://localhost:48676` no navegador. O servidor Python fornece as contas e a ponte autenticada para Ollama. Não abra `index.html` diretamente nem use apenas um servidor de arquivos estáticos. A versão 0.4 deve ser servida na raiz do endereço.

Os dados ficam separados por conta e por origem do navegador (protocolo, endereço e porta). Depois da primeira entrada e do preparo do cache, o mesmo endereço abre offline. Ollama depende do PC ligado. Login não sincroniza dados entre dispositivos. HTTPS confiável é necessário no celular. Consulte os limites e passos no [guia Web](docs/WEB-0.4.md).

### Android

Prepare Android Studio, Android SDK, Command-line Tools e uma versão de Java compatível com o projeto; prefira o JDK fornecido pelo Android Studio. Instale pelo SDK Manager as versões de SDK/Build Tools solicitadas pelo Flutter e Gradle. Revise as licenças com `flutter doctor --android-licenses`. Conecte um aparelho com depuração USB ou inicie um emulador. [Preparação oficial Android](https://docs.flutter.dev/platform-integration/android/setup).

```sh
flutter devices
flutter run -d ID_DO_DISPOSITIVO
flutter build apk --debug
```

O APK de desenvolvimento é gerado em `build/app/outputs/flutter-apk/app-debug.apk`. Para testar a compilação otimizada:

```sh
flutter build apk --release
```

O arquivo correspondente é `build/app/outputs/flutter-apk/app-release.apk`. A configuração inicial pode usar a chave de desenvolvimento; um build `release` sozinho não representa assinatura de distribuição. Para publicar, configure seu identificador de aplicativo e sua própria assinatura, mantenha keystore e senhas fora do repositório e siga o [guia oficial de distribuição Android](https://docs.flutter.dev/deployment/android). O formato para Google Play normalmente será gerado por `flutter build appbundle` após essa configuração.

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
sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev libstdc++-12-dev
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


