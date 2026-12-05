# NOVA Task com ngrok

O iniciador `Iniciar-com-ngrok.cmd` usa o túnel HTTPS do ngrok já aberto para `http://localhost:48676`. Ele descobre a URL pela interface local do ngrok, configura somente essa origem no NOVA e mantém o servidor restrito ao próprio PC. Não precisa de token do ngrok no código, certificado Caddy ou portas abertas no roteador.

## Acesso configurado e verificado em 4 de dezembro de 2026

**https://lunchbox-resale-posture.ngrok-free.dev**

Esse é o endereço do túnel encontrado neste PC durante a configuração. No celular, abra esse endereço no navegador ou coloque-o no campo **Servidor NOVA (HTTPS)** do **NOVA Connect**. Para conversar com o Ollama, coloque o mesmo endereço na conexão da NOVA IA. Use a conta criada no servidor do PC, não a senha do ngrok ou do roteador.

## Nas próximas vezes

1. Abra o ngrok apontando para a porta **48676**. Se usar o terminal: `ngrok http 48676`.
2. Feche qualquer iniciador antigo do NOVA e abra **Iniciar-com-ngrok.cmd** na pasta completa do pacote Web 0.6.
3. O iniciador mostra a URL HTTPS encontrada. Mantenha o NOVA e o ngrok abertos enquanto quiser acesso pelo celular.
4. Com servidor 0.7, crie a conta na entrada do celular pelo HTTPS público ou em **http://localhost:48676** no PC. O modo ngrok habilita cadastro remoto seguro. As versões antigas do servidor bloqueiam esse cadastro.

Se o endereço do túnel mudar, reinicie o iniciador e atualize o campo de endereço no celular. Se estiver usando o Web, outro endereço tem seu próprio armazenamento local: sincronize os dados na conta antes de trocar de endereço e preserve um backup das alterações que ainda estiverem offline.

No navegador, o plano gratuito do ngrok pode mostrar uma página inicial própria antes de abrir o aplicativo. Confira se é o seu endereço correto e use **Visit Site** para continuar. Isso permite carregar também os arquivos que preparam a cópia offline; aguarde o aviso de que o app está pronto para abrir offline. O app nativo conecta diretamente à API. Não há necessidade de ignorar alertas de certificado.

## Funcionamento

- O PC desligado ou o ngrok encerrado interrompem o acesso remoto. O perfil local do celular e a cópia offline já preparada no navegador continuam disponíveis.
- O NOVA Connect sincroniza tarefas, notas, calendário e arquivos a cada 15 segundos enquanto aberto e conectado. No app 0.7, Manter conectado restaura a sessão ao reabrir; Sair da conta encerra o acesso salvo.
- O Ollama precisa estar ligado para a NOVA IA responder; não é necessário para sincronizar os dados.
- O modo ngrok não inicia Caddy nem altera o túnel criado pelo usuário. `Iniciar-com-HTTPS.cmd` continua destinado ao modo anterior com Caddy/DuckDNS.
- O ngrok encaminha o tráfego HTTPS até o PC. O NOVA continua exigindo autenticação e usa cookies seguros no acesso público. As senhas não são adicionadas aos scripts ou aos logs do NOVA.

## Reprodução pelo fonte

Com o ngrok aberto e a versão Web já compilada:

```sh
python tool/start_web.py --ngrok
```

O descobrimento usa somente `http://127.0.0.1:4040/api/tunnels`. A configuração aceita exatamente um túnel HTTPS apontado para a porta local 48676. A alteração não exige novo APK/IPA: a versão 0.6 permite informar o endereço na interface.

Referências: [API local do ngrok](https://ngrok.com/docs/gateway/agent/api) , [cabeçalhos encaminhados pelo ngrok](https://ngrok.com/docs/gateway/endpoints/http#upstream-headers) e [página inicial do plano gratuito](https://ngrok.com/docs/pricing-limits/free-plan-limits).
