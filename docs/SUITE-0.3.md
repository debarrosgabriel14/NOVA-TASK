# NOVA Task 0.3

Use a barra lateral ou o botão de grade para abrir as ferramentas. O desktop mantém as funções da versão 0.2, incluindo Kanban, busca, agenda e estudos. Nas telas estreitas, a barra inferior alterna a janela ativa.

| Ferramenta | Uso nesta versão |
| --- | --- |
| NOVA Desktop | Arraste e redimensione as janelas, minimize, restaure ou divida duas ferramentas em uma tela larga. |
| NOVA AI | A aba Comandos executa ações locais, como `abrir docs e sheets`. A aba Modelo IA envia somente a pergunta digitada a um endpoint Ollama compatível com POST /api/generate e stream:false. Informe um modelo instalado nesse servidor. As respostas do modelo são exibidas como texto e não executam comandos. |
| NOVA Notes | Notas rápidas, modelos de reunião e estudo, contagem de palavras, modo leitura e conversão de linhas em tarefas. |
| NOVA Docs | Crie e edite documentos de texto. Para a prévia, use `# Título` e `- item`. O formato é texto UTF-8, não DOCX. |
| NOVA Sheets | Crie planilhas locais de 8 colunas por 30 linhas. Toque em uma célula, digite um número, texto ou fórmula como `=A1+B1*2`. Fórmulas encadeadas são recalculadas e ciclos são sinalizados. O formato .sheet armazena as células como JSON. Não importa XLSX. |
| NOVA Browser | Digite uma URL HTTPS. Android e iOS usam WebView; a Web usa um quadro isolado e alguns sites bloqueiam sua incorporação. Nos aplicativos nativos Windows/Linux há um leitor de texto, sem execução de scripts. As setas percorrem os endereços digitados. |
| NOVA Files | Gerencie documentos, planilhas e código do NOVA. Crie, importe texto UTF-8, renomeie, duplique, copie, exporte e exclua. As opções de salvar arquivos dependem do sistema. O backup JSON inclui todo o acervo. |
| NOVA Calendar | Calendário mensal e compromissos com horário opcional. A Agenda complementa a visão mensal. |
| NOVA Tasks | Lista de tarefas e prioridades, com etapas adicionais no Kanban. |
| NOVA Focus | Sessões ajustáveis, pausa, retomada e contagem de sessões concluídas. |
| NOVA Calc | Operações, parênteses, potências, porcentagens e funções sin, cos, tan (radianos), sqrt, ln, log e abs. Use pi ou e nas expressões. |
| NOVA Code | Editor monoespaçado com contagem de linhas, salvamento e importação de arquivos de código. Não executa programas. |
| NOVA Translate | Guia offline PT/EN/ES com expressões selecionáveis. Para texto livre, configure um endpoint LibreTranslate que aceite POST /translate sem chave no cliente e toque em Traduzir no servidor. |
| NOVA Connect | Sincronização manual do workspace inteiro entre dispositivos. Enviar e Receber usam HTTPS com controle de revisão. Receber exige confirmação. Não há mesclagem automática nem servidor hospedado nesta entrega. |

## Conectar dispositivos

O projeto inclui um servidor de referência em `tool/connect_server.py` para um único espaço privado. Você também pode usar um servidor HTTPS que aceite GET e PUT condicional, responda com ETag forte, rejeite revisões desatualizadas (HTTP 412) e permita o acesso apenas às pessoas autorizadas.

1. Na máquina que hospedará o servidor, use um certificado TLS confiável pelos clientes, com nome correspondente ao endereço do servidor. Defina uma senha aleatória de pelo menos 24 caracteres na variável de ambiente NOVA_CONNECT_TOKEN. A chave TLS e o token ficam fora do repositório.
2. Exemplo na máquina servidora: `python tool/connect_server.py --cert certificado.pem --key chave.pem --data workspace.json --host 0.0.0.0 --origin http://127.0.0.1:48673`. Use uma pasta privada para os dados. O parâmetro origin deve corresponder à origem Web do seu app. O servidor grava o arquivo sem criptografia em disco.
3. Abra NOVA Connect nos dois dispositivos. Use a mesma URL privada, por exemplo `https://seu-servidor:8443/workspace`, e o mesmo token. No primeiro dispositivo, envie a cópia inicial. No outro, receba-a e confirme a substituição.
4. Depois de editar, envie novamente da janela que recebeu a revisão. Em caso de conflito, guarde um backup local antes de receber a cópia remota. A revisão e o token só ficam na memória da janela; em uma nova sessão, receba a revisão atual antes de alterá-la.

Ollama, LibreTranslate e Connect precisam de servidores acessíveis pelo dispositivo. Na Web, o servidor deve autorizar a origem via CORS. O endereço localhost no iPhone aponta para o iPhone, não para o computador. Nenhum provedor de IA ou tradução vem autenticado. A rede só é usada nessas ferramentas quando você solicita uma ação.

