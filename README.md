# NOVA Task

Versão 0.2. Consulte a [lista das 20 novas funções](docs/NOVIDADES-0.2.md).

MVP de um mini desktop de produtividade em Flutter, em português, com ferramentas locais e janelas internas. Uma base de código atende Android, iOS, Windows, Linux e Web. Os resultados efetivamente verificados nesta entrega estão em [Validação](docs/VALIDACAO.md); projeto de plataforma incluído não significa binário testado naquela plataforma.

## O que o MVP faz

- Abre tarefas, notas, calculadora, calendário, foco e assistente dentro do próprio app.
- Em telas amplas, permite mover, redimensionar, minimizar, restaurar, fechar e organizar ferramentas lado a lado. Em telas pequenas, prioriza uma ferramenta por vez.
- Mantém tarefas, notas, compromissos e estado do foco em armazenamento local.
- Executa comandos internos definidos. O assistente local não usa IA generativa nem envia dados a uma API.

As janelas pertencem ao NOVA Task: ele não controla outros aplicativos do Android, iOS ou computador. Conta, sincronização, notificações do sistema, integração com calendários externos e publicação em lojas não fazem parte desta versão.

## Abrir a versão pronta

Extraia o pacote **NOVA-Task-Web.zip**. No Windows x64, abra **Abrir-NOVA-Task.exe**. Ele serve os arquivos da pasta `web` e abre o aplicativo no navegador padrão. Mantenha a janela do iniciador aberta durante o uso. Em outro sistema com Python 3, consulte o `LEIA-ME.txt` desse pacote. O endereço local fixo conserva o acesso aos dados no mesmo perfil do navegador.

Em **Dados e backup**, use **Copiar backup** para guardar uma cópia em um arquivo JSON. Para restaurá-la, selecione **Importar backup**, cole o conteúdo e confirme a substituição. Em telas pequenas, o botão de grade abre todas as ferramentas.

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

## Usar as ferramentas

Abra uma ferramenta pelo lançador/barra de ferramentas. No computador, arraste a barra de título e use o controle no canto para redimensionar. Minimizar mantém a ferramenta disponível para reabrir; fechar sua janela não apaga os dados da ferramenta. O modo de tela dividida depende de espaço suficiente para os dois painéis.

- **Tarefas:** crie atividades, marque como concluídas e remova o que não precisa mais.
- **Notas:** crie notas independentes e edite título/conteúdo com salvamento local.
- **Calendário:** selecione um dia para registrar compromissos. Não há recorrência nem sincronização com Google Calendar/Apple Calendar.
- **Calculadora:** use operações aritméticas e parênteses; expressões inválidas exibem erro. Não executa código.
- **Foco:** inicie, pause e reinicie uma sessão. O prazo permite recalcular o tempo ao voltar ao app; não é um serviço de alarme do sistema.
- **Assistente:** veja `ajuda` para os comandos reconhecidos. Respostas vêm de regras locais, não de um modelo de linguagem.

### Comandos do assistente

| Exemplo | Ação |
| --- | --- |
| `ajuda` | Mostra os comandos e os limites do assistente |
| `abrir tarefas` | Abre a ferramenta de tarefas |
| `abrir notas e calendário` | Abre as duas ferramentas |
| `dividir notas e calculadora` | Solicita duas ferramentas lado a lado quando há espaço |
| `tarefa Estudar matemática` | Cria uma tarefa com esse título |
| `nota Ideias para meu projeto` | Cria uma nota com esse conteúdo |
| `foco 25` | Inicia uma nova sessão de 25 minutos |
| `pausar foco` | Pausa a sessão em andamento |
| `continuar foco` | Retoma a sessão; após conclusão, inicia a duração selecionada |
| `calcular (12 + 8) * 3` | Calcula uma expressão aritmética |
| `resumo` | Conta tarefas pendentes, notas, compromissos e sessões concluídas |

Também pode abrir `calculadora`, `calendário`, `foco` e `assistente`. Os comandos de abertura aceitam nomes com ou sem acento. O timer aceita de 1 a 180 minutos; iniciar `foco N` reinicia o prazo. O comando `resumo` conta registros: não interpreta nem resume o conteúdo das notas. Solicitações fora dessas regras não são executadas.

## Dados, backup e privacidade

Os registros ficam no próprio dispositivo ou no armazenamento do navegador, usando `shared_preferences`. Não há conta, servidor de sincronização, telemetria do produto ou chave de API. O MVP não cifra esses registros e não deve ser tratado como um cofre de dados sensíveis.

`shared_preferences` foi escolhido para manter o protótipo pequeno e portátil. Não oferece as garantias de um banco de dados transacional; o próprio pacote desaconselha seu uso para dados críticos. Para uso real com histórico extenso, substitua a implementação de repositório por uma camada adequada, por exemplo SQLite nas plataformas nativas e uma estratégia Web compatível. [Limitações oficiais do armazenamento](https://pub.dev/packages/shared_preferences).

Desinstalar o app, limpar os dados ou usar navegação privada pode remover os registros. A exportação fornece um documento JSON com tarefas, notas, compromissos e foco. A importação valida o documento antes de substituir o conjunto atual; ela substitui, não mescla, os registros. Faça uma cópia de segurança antes de importar ou apagar dados. Veja [Arquitetura](docs/ARQUITETURA.md) para o contrato de armazenamento e a extensão futura do assistente.

## Organização e verificações

O código é dividido entre núcleo de dados, área de trabalho e ferramentas. Os testes focam regras determinísticas, armazenamento, foco e comportamento da interface. Use `flutter analyze` e `flutter test` ao alterar o projeto e consulte [Validação](docs/VALIDACAO.md) para separar testes executados de plataformas ainda pendentes.

MVP é uma base de desenvolvimento: ele ainda precisa de testes prolongados em aparelhos reais, acessibilidade com leitores de tela, revisão de distribuição/assinatura e estratégia de migração/backup antes de um lançamento público.


