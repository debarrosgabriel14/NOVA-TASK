# Validação NOVA Task 0.7.0+8

Testes e publicação em 5 de dezembro de 2026; entrega finalizada em 6 de dezembro de 2026.

## Conta e dados

- flutter analyze: nenhum problema encontrado.
- 19 testes Flutter passaram: cofre criptografado e isolamento, migração de perfil, entrada em tela compacta, falha do servidor sem criar falso perfil de conta, restauração offline da sessão, saída que remove o acesso salvo e preserva dados, sincronização e cliente de IA/conta.
- 10 testes do servidor Python e 3 testes do iniciador passaram.
- 9 testes da ponte Node passaram, incluindo encaminhamento de cadastro, origem exata, destino fixo e não encaminhamento de cookies alheios.
- Teste real HTTPS por nova-task.duckdns.org: cadastro remoto registrado no banco do PC, cookie Secure/HttpOnly com 90 dias, acesso posterior usando só a sessão, login da mesma conta em localhost, dados do celular recebidos no PC e alterações do PC recebidas pelo cliente remoto, recusa de origem externa e logout invalidando a sessão.
- A conta temporária foi removida pelo nome reservado exclusivamente para o teste. Havia 1 conta antes e 1 depois; nenhum usuário ou documento real foi lido ou alterado pelo teste.

## Publicação

Servidor NOVA/0.7 Python/3.14.10 em 127.0.0.1:48676, iniciado com --proxy e --allow-registration; banco existente preservado. A pasta web ausente no pacote local foi restaurada a partir do checkout do site estático publicado. As ferramentas locais incompletas do Android impediram a compilação neste Windows; o APK foi encaminhado ao workflow Ubuntu do GitHub. O domínio continua no site estático Render, com /api/* reescrito para a ponte. Nenhuma regra do roteador foi alterada.

Ponte Render: publicação dep-dca95abrjlhs7396n8i0, commit 8c5003bc4b483f4a0bb7314a8aeeeeaca5c3e6f9, confirmada Live. Interface Web estática existente permanece compatível; não houve nova compilação/publicação da interface Web nesta entrega.

## iOS

Compilado com sucesso em macOS no GitHub Actions, execução 47577975412, código 8c5003bc4b483f4a0bb7314a8aeeeeaca5c3e6f9. Arquivo ZIP íntegro, versão 0.7.0, build 8, identificador dev.novatask.novaTask, mínimo iOS 15.0. Plugin de armazenamento protegido presente. Executável Runner sem assinatura e sem perfil de provisionamento; instalar exige assinatura posterior. O workflow Android e os ajustes seguintes de documentação não alteram o código do app compilado para iOS.

## Android

Compilado com sucesso no GitHub Actions em Ubuntu, execução 47578888295, código ddcfab8d0587417e2b9779f6a31058c007f05554, usando Java 21. A tentativa anterior com Java 17 falhou no analisador Android e foi corrigida no workflow, sem desativar verificações.

APK assinado localmente com a mesma chave de desenvolvimento da versão 0.6.1. apksigner confirmou esquemas v2/v3 válidos e certificado SHA-256 57cce9cd8951ff48075764d47fb9181a9c6915dba5e838acac390a923258ebb2. Identificador dev.novatask.nova_task, versão 0.7.0, build 8, mínimo Android API 24, destino API 36; arquiteturas arm64-v8a, armeabi-v7a e x86_64. zipalign confirmou alinhamento, incluindo páginas nativas de 16 KB. A chave privada permaneceu neste PC e não foi enviada ao GitHub. O APK entregue foi assinado novamente no PC; não é o artefato com assinatura temporária do runner.

## Limites da verificação

Não houve instalação ou teste em Android/iPhone físicos, nem validação prática de Keychain/Keystore nesses aparelhos. As provas de reabertura e remoção de sessão no Flutter usam uma implementação de armazenamento em memória; o app real usa flutter_secure_storage com leitura após a gravação para confirmar persistência. A chave local e o token são protegidos pelo sistema; a senha não é salva. Assinar o IPA posteriormente precisa preservar o acesso ao Keychain. Builds nativos Windows e Linux não foram feitos nesta atualização.

O app precisa ser atualizado no celular para receber a nova entrada. A cópia local funciona offline após preparo; servidor e ngrok são necessários para cadastro e sincronização. A sessão online lembrada expira após 90 dias. Sair remove a cópia protegida e tenta revogar no PC; sem conexão, não é possível confirmar revogação remota. Não há sincronização com o aplicativo fechado.
