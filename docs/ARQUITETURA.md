# Arquitetura do NOVA Task

## Separação de responsabilidades

O MVP compartilha a aplicação Flutter entre as plataformas. As ferramentas são widgets independentes, inseridos pela área de trabalho em janelas internas ou em uma visualização compacta. O núcleo mantém os dados e as regras; a apresentação observa mudanças sem precisar acessar diretamente o armazenamento.

```text
Interface Flutter
  ├─ Área de trabalho / janelas / navegação compacta
  └─ Ferramentas: tarefas, notas, calendário, calculadora, foco, assistente
       ├─ NovaStore → repositório local → shared_preferences
       ├─ FocusController → estado persistido e relógio
       ├─ CalculatorEngine → parser aritmético
       └─ AssistantEngine → comandos definidos → ações internas
```

O armazenamento é uma implementação substituível. A versão inicial serializa um documento JSON local; um repositório futuro pode manter o mesmo contrato usando outro mecanismo. A camada de interface não deve conhecer detalhes de SQLite, arquivos ou serviços remotos.

| Arquivo/módulo | Responsabilidade |
| --- | --- |
| `lib/core/models.dart` | Modelos de tarefa, nota, compromisso e foco; serialização e validação |
| `lib/core/nova_store.dart` | Estado observável, alterações, fila de gravação, exportação/importação |
| `lib/core/local_repository.dart` | Contrato `LocalRepository`, adaptador `PreferencesRepository` e repositório em memória para testes |
| `lib/core/focus_controller.dart` | Prazo, pausa, retomada e reconciliação do timer |
| `lib/core/calculator_engine.dart` | Gramática de expressões aritméticas |
| `lib/core/assistant_engine.dart` | Contrato de assistente, interpretação local e resposta estruturada |
| `lib/core/tool_id.dart` | Identificadores das ferramentas |
| `lib/desktop/` | Estado e apresentação das janelas internas |
| `lib/features/` | Interface de cada ferramenta |

`PreferencesRepository` usa `SharedPreferencesAsync` com a chave `nova_task.workspace.v1`. O documento tem `schemaVersion: 1` e as coleções `tasks`, `notes`, `events`, além de `focus`. Os registros têm identificadores estáveis; títulos limitados e tipos são validados ao importar. Formatos desconhecidos e identificadores duplicados na mesma coleção são rejeitados. A importação substitui o workspace somente após validar todo o documento; não faz mesclagem.

As alterações notificam os widgets e agendam uma gravação após um pequeno intervalo, com fila para preservar a ordem. `flush()` permite aguardar a tentativa de persistência. Erros são expostos por `storageError`; uma leitura inválida preserva o documento original e impede sobrescrita automática até recuperação. Não confunda a atualização em memória com confirmação de escrita em disco.

## Assistente local

O assistente atual interpreta padrões de comandos explícitos e retorna uma resposta acompanhada de ações estruturadas, como abrir ferramentas ou dividir o espaço. Ele não faz solicitações de rede e não resume textos nem resolve solicitações abertas por inferência. Uma entrada não reconhecida apresenta ajuda ou limites, sem fabricar sucesso.

`AssistantService` é o ponto de extensão. `AssistantEngine` é a implementação local; `AssistantReply` contém texto, identificadores de ferramentas e uma solicitação de divisão. A área de trabalho aplica as ações de janela respeitando o tamanho da tela. A criação de conteúdo passa pelos mesmos métodos do `NovaStore` usados pelos formulários.

Os comandos não são executados como Dart, JavaScript, expressão de shell ou SQL. A calculadora usa uma gramática aritmética própria e rejeita conteúdo que não pertença à gramática.

## Extensão futura por API

A integração remota deve entrar atrás de uma interface própria, sem substituir silenciosamente as regras locais. O caminho recomendado é:

```text
App Flutter
  → autenticação de usuário / sessão
  → servidor próprio (proxy controlado)
  → provedor de IA
  → resposta estruturada validada
  → prévia da ação na interface
  → regras e métodos do NovaStore
```

As chaves do provedor ficam somente no servidor. Não embuta segredos em `lib/`, assets, JavaScript Web, `--dart-define`, arquivos `.env` empacotados ou código nativo: qualquer segredo entregue ao cliente pode ser extraído. Tokens de usuário precisam de armazenamento e ciclo de vida apropriados; não use `shared_preferences` como cofre de credenciais.

Uma futura implementação deve cuidar de autenticação, autorização, limites de uso, timeout, cancelamento, tratamento de falhas, consentimento para enviar conteúdo e validação rigorosa do formato de resposta. Conteúdo de notas ou respostas de modelos deve ser tratado como dado, nunca como autorização de execução. Mudanças destrutivas ou em serviços externos precisam de revisão explícita na interface. O fallback local deve continuar funcionando quando a rede falhar.

Neste MVP não há endpoint configurado, credenciais, SDK de IA, resposta generativa simulada, conta ou sincronização.

## Persistência e ciclo de vida

Salvar localmente e sincronizar entre dispositivos são recursos diferentes. Cada instalação/origem Web tem seus próprios dados. A implementação deve manter gravações em ordem e expor falhas, evitando apresentar como salvo um conteúdo cuja persistência falhou.

O foco é calculado a partir de um prazo, em vez de depender exclusivamente da contagem de callbacks. Sistemas móveis e navegadores podem suspender a aplicação em segundo plano; ao retornar, o relógio real deve corrigir o tempo restante. O MVP não registra alarmes nativos nem garante som/notificação quando está fechado.

Antes de ampliar o armazenamento, defina migrações de schema, política de retenção e backups. `shared_preferences` é suficiente para experimentar este conjunto pequeno de registros, mas não substitui banco transacional, criptografia ou backup externo.

## Fora do escopo desta versão

Sincronização, múltiplas contas, acesso a arquivos externos, gerenciador de processos do sistema, navegador embutido, edição de documentos/planilhas, extensões executáveis e automações remotas permanecem fora do MVP. A modularidade facilita adicioná-los depois, sem afirmar que já funcionam.
