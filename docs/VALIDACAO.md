# Validação do NOVA Task 0.5 para celular — 3 de dezembro de 2026

- 62 testes automatizados passaram, incluindo criptografia e leitura do cofre, senha incorreta, isolamento de usuários, importação de dados antigos, detecção de adulteração, sessão móvel com cookies, recusa de login por HTTP e layout compacto. Análise Dart sem problemas.
- Android: APK release compilado, versão 0.5.0/build 5, identificador dev.novatask.nova_task. Assinatura v2 verificada; certificado de desenvolvimento igual ao APK 0.3, permitindo a atualização sobre a instalação anterior quando o sistema aceitar. Não é assinatura de loja.
- iOS: [compilação no Mac concluída com sucesso](https://github.com/debarrosgabriel14/NOVA-TASK/actions/runs/46979021095), versão 0.5.0, bundle dev.novatask.novaTask, executável ARM64 para iPhoneOS, mínimo iOS 15. Integridade ZIP e frameworks verificados. IPA sem perfil de provisionamento e sem assinatura de distribuição.
- O emulador Android disponível não concluiu a inicialização e foi encerrado. Não houve teste interativo do APK em emulador nem em aparelho físico. O IPA não foi instalado em iPhone físico.
- A autenticação móvel com o servidor foi verificada com servidor simulado nos testes. A conversa real com Ollama já foi exercitada na Web 0.4; a ponta móvel real não foi verificada porque o HTTPS público permanece inacessível. Não foi alterada a configuração do roteador nesta atualização.
- O pacote Web 0.4 não foi recompilado nem substituído. Esta entrega contém APK, IPA, fonte atualizado e guia do celular.

# Validação do NOVA Task 0.4 — 2 de dezembro de 2026

- Flutter/Dart: 57 testes passaram; análise estática sem problemas. Web release compilada com renderizador local e cache offline próprio.
- Servidor: 5 testes passaram para autenticação, logout, hash de senhas, limite de tentativas, origem/CSRF, isolamento da pasta pública, histórico enviado ao Ollama e recusa de cadastro pelo proxy público. Backend e iniciador Windows empacotados com PyInstaller.
- Chrome real: cadastro e entrada, senha errada recusada, dados criptografados no armazenamento, separação de dois usuários, abertura sem rede, criação de tarefa offline e persistência após recarregar. Respostas da API não são incluídas no cache. Desktop e viewport de celular inspecionados; nenhum aparelho físico foi usado.
- Ollama real 0.40.19, execução CPU, modelo qwen2.5:0.5b: conversa via interface Web autenticada, pergunta posterior retomando o nome de um projeto e resposta salva em nota. Nenhuma resposta simulada foi usada nessa verificação.
- Caddy 2.11.9: ZIP conferido com SHA512 oficial e configuração de nova-ia.duckdns.org validada. A revisão automática de permissões bloqueou a inicialização pública; certificado HTTPS e acesso externo não foram verificados. DNS A resolveu, mas HTTP público não respondeu no prazo de 10 segundos durante a checagem.
- Não foram recompilados APK, IPA ou desktop nativo nesta versão. Instalação da PWA no iPhone/Safari não verificada. Sincronização automática entre dispositivos e recuperação de senha não estão implementadas.

# Histórico: NOVA Task 0.3

- Flutter: 53 testes passaram na suíte de regressão e 2 testes adicionais passaram para a prévia de documentos e o guia de tradução. A análise estática do aplicativo terminou sem problemas.
- Chrome: criação de documento, acesso pelo gerenciador de arquivos, edição após recarregar a página e criação de planilha persistida no navegador.
- Connect: teste do protocolo com dois clientes e servidor local, verificando autorização, leitura, criação, atualização e recusa de uma revisão antiga. Não foi feito um teste com dois aparelhos físicos nem com um servidor público.
- Android: APK de desenvolvimento compilado, com assinatura verificada. Sem teste em aparelho físico. Web: compilação release com renderizador incluído e iniciador para Windows. Windows/Linux nativos: sem build verificado.
- iOS: [compilação para dispositivo, sem assinatura](https://github.com/debarrosgabriel14/NOVA-TASK/actions/runs/46733067583). Teste em iPhone físico não realizado.
- Rede: sem modelo Ollama ou serviço LibreTranslate provisionado pelo projeto. Não foram testadas respostas reais desses dois provedores neste ambiente.

# Validação do NOVA Task 0.2

- 36 testes automatizados passaram. Abrangem a abertura de um backup 0.1, a persistência de etapas e prioridades, o reagendamento e cálculos de estudo, além de layouts compactos com o texto ampliado.
- A análise do Dart terminou sem problemas. No Chrome foram exercitados a mudança de etapa no Kanban, a busca da tarefa e a média ponderada de duas notas.
- Web compilada em release. Android compilado como APK de desenvolvimento com assinatura verificada e identificação 0.2.0, build 2. O APK não foi executado em aparelho físico. Os builds nativos de Windows e Linux não foram testados.
- iOS: [execução da compilação sem assinatura](https://github.com/debarrosgabriel14/NOVA-TASK/actions/runs/46693494527). Execução em iPhone físico não verificada.

## Histórico da versão 0.1
Verificações realizadas em Windows x64, em 1 de dezembro de 2026.

| Verificação | Resultado |
| --- | --- |
| Ambiente | Flutter 3.50.1 estável e Dart 3.14.0 |
| Dependências | Versões resolvidas em pubspec.lock. O Windows reportou falta de suporte a links simbólicos para projetos com plugins. Os comandos Web e de teste rodaram com as dependências resolvidas e a opção --no-pub. |
| Análise do código Dart | Nenhum problema encontrado com dart analyze. |
| Testes automatizados | 26 passaram. Cobrem regras dos comandos, calculadora, recuperação do timer, gravações, importação inválida, mudança de tamanho, minimizar/restaurar e troca de ferramenta. Cada ferramenta foi montada com texto a 130% em duas dimensões de janela. |
| Web | Compilação release. Teste em Chrome com uma tarefa criada pela interface, recarga e recuperação do registro. O comando de dividir colocou Notas e Calculadora em posições distintas. Layout exercitado em 1280 × 820 e 390 × 800. |
| Android | APK de desenvolvimento 0.1.0 gerado. Assinatura v2 verificada com apksigner. Requer Android 7.0 (API 24) ou superior. Contém arm64-v8a, armeabi-v7a e x86_64. O emulador API 37 permaneceu offline em duas tentativas. Instalação e execução em Android permanecem sem teste. |
| Windows via navegador | Iniciador Dart x64 compilado e usado para servir o pacote no endereço local. |
| Windows nativo | Não compilado. O flutter doctor confirmou que Visual Studio com o compilador C++ não está instalado. |
| Linux nativo | Código e projeto CMake incluídos. Não compilado nem executado em Linux. |
| iOS nativo | Projeto Xcode incluído. Nenhuma IPA gerada ou testada. São necessários macOS, Xcode e assinatura apropriada para instalar em aparelho. |

## Roteiro de verificação manual

1. Abrir duas ferramentas, alternar foco, arrastar, redimensionar, minimizar, restaurar e fechar uma janela; confirmar que os dados continuam disponíveis.
2. Dividir duas ferramentas em tela ampla e reduzir a largura para celular; verificar que os campos continuam acessíveis e não há painéis fora da tela.
3. Criar/concluir uma tarefa, criar/editar uma nota e adicionar um compromisso; recarregar a aplicação e conferir a persistência.
4. Calcular `2 + 3 * 4`, `(2 + 3) * 4` e uma divisão por zero; conferir resultados e erro legível.
5. Iniciar foco, pausar, retomar e reiniciar; colocar o app em segundo plano e conferir o tempo ao retornar.
6. Enviar `ajuda`, abrir ferramentas pelo assistente, criar conteúdo e testar uma frase não reconhecida; confirmar que não há promessa de IA remota.
7. Exportar/importar uma cópia de segurança, conferir os dados e rejeitar conteúdo inválido sem apagar os dados atuais.

## Limites de interpretação

- Testes unitários e de widgets não substituem testes em todos os sistemas operacionais.
- Compilar Web não comprova que os plugins nativos funcionam em Android/iOS/desktop.
- Um APK compilado não equivale a teste físico nem a pacote pronto para Google Play.
- A responsividade em uma janela de navegador não comprova comportamento de teclado, acessibilidade e ciclo de vida em todos os aparelhos.
- Sem uma compilação e assinatura Apple, nenhum arquivo deve ser apresentado como IPA utilizável.




