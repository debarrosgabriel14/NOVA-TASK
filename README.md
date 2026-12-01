# NOVA Task 0.3

Mini desktop em português para Android, iOS, Windows, Linux e Web. A lista das 14 ferramentas, exemplos de fórmulas e instruções para IA, tradução e sincronização estão no [guia da suíte](docs/SUITE-0.3.md). O [guia da versão 0.2](docs/NOVIDADES-0.2.md) cobre Kanban, busca, notas, agenda e estudos.

**Para abrir no Windows sem instalar Flutter**, extraia todo o pacote Web e execute Abrir-NOVA-Task.exe. O iniciador abre uma cópia local no navegador. Para manter seus dados, utilize o mesmo perfil do navegador e endereço. O menu Dados e backup exporta o espaço de trabalho completo, incluindo os novos arquivos. Os backups das versões 0.1 e 0.2 continuam legíveis nesta versão.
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

Com Chrome instalado:

```sh
flutter run -d chrome
```

Para compilar e servir uma versão de distribuição:

```sh
flutter build web --release --no-web-resources-cdn
cd build/web
python -m http.server 8080 --bind 127.0.0.1
```

Abra `http://localhost:8080` no navegador. Sirva a pasta por HTTP; abrir `index.html` diretamente com `file://` não é o fluxo suportado. Para hospedar em um subdiretório, ajuste `--base-href /seu-caminho/` na compilação. [Guia oficial Web](https://docs.flutter.dev/deployment/web).

Os dados ficam separados por origem do navegador: protocolo, endereço e porta. Acessar `localhost:8080` e `localhost:8081`, usar outro navegador ou limpar os dados do site resulta em armazenamentos diferentes. Esta versão não promete instalação como PWA nem reabertura offline do site sem um cache de aplicação verificado. As ferramentas locais não precisam de uma API depois que a aplicação foi carregada.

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

**Usando Windows e GitHub Actions:** coloque o conteúdo da pasta `nova_task` na raiz de um repositório seu, incluindo a pasta oculta `.github`, na branch padrão. Abra **Actions → IPA sem assinatura → Run workflow**. Quando a execução terminar com sucesso, baixe **NOVA-Task-iOS-sem-assinatura** em **Artifacts** e extraia o ZIP para obter o IPA. A compilação usa um Mac hospedado. Este fluxo foi preparado no Windows e ainda não foi executado no macOS. Para instalação normal em um iPhone, o app precisa de assinatura aceita pelo aparelho.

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


