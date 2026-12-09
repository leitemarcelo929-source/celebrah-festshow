# CELEBRAH — estado da autenticação do painel

## Implementado na branch `feat/admin-frontend-shell`

- Cliente `@supabase/supabase-js` com versão fixa, criado apenas quando URL e chave pública estão configuradas.
- Tela de acesso, criação de conta e recuperação de senha.
- Proteção Cloudflare Turnstile no frontend: sem sitekey ou token válido, os formulários não enviam requisições.
- Token CAPTCHA encaminhado às chamadas Supabase Auth de cadastro, login e recuperação de senha.
- Estado de sessão acompanhado por `onAuthStateChange`.
- Após autenticar, o usuário permanece numa tela de espera. O painel operacional não é mostrado até a autorização do tenant ser implementada e validada.
- Prévia visual permanece disponível apenas por `/?preview=1` e está identificada como demonstração.
- Nenhuma chave secreta ou service_role é incluída no frontend.

## Duas proteções CAPTCHA distintas

1. **Supabase Auth CAPTCHA**: o widget no formulário e o token passado em `options.captchaToken` protegem cadastro, login e recuperação de senha.
2. **Turnstile do provisionamento**: a Edge Function `provision-tenant` continua exigindo seu próprio campo `turnstile_token`, validado no servidor.

Não presumir que o token de Auth possa ser reutilizado no provisionamento. Cada fluxo deve receber e validar seu token conforme sua finalidade.

## Ainda não liberado

- Não há projeto Supabase remoto dedicado à CELEBRAH conectado.
- Não configurar nem reutilizar o projeto Supabase do convite Minecraft.
- Não há link público de cadastro para clientes, pois a tela ainda não está publicada e o fluxo de vínculo/tenant não foi concluído.
- O cadastro de Auth, quando configurado, apenas cria a identidade. A criação e associação segura do tenant ainda precisam de formulário, regra de negócio e testes.
- Não existe autorização para mesclar, publicar, configurar domínio, ativar CAPTCHA em projeto hospedado ou criar infraestrutura paga.

## Próximas verificações

1. Validar os fluxos no Supabase local: cadastro, confirmação via Mailpit, login, logout e recuperação de senha.
2. Testar ausência, token inválido, token expirado e token válido do Auth CAPTCHA com as chaves oficiais de teste, somente no ambiente local.
3. Implementar provisionamento e associação ao tenant com dados de cadastro validados e controle de acesso.
4. Revisar RLS e autorizações antes de liberar qualquer módulo com dados.
5. Só depois, com autorização explícita, avaliar projeto dedicado e configurações hospedadas.

A interface não deve ser divulgada como painel operacional até todas as etapas acima serem aprovadas.

## Separação entre painel interno e portal do cliente

O login/cadastro desta pasta pertence ao painel administrativo interno. Ele **não é o link de acesso do cliente que contratou um convite**.

O portal do cliente precisa ser criado como fluxo separado e vinculado a um pedido/evento específico. A pessoa deve receber um convite individual, confirmar o e-mail e só então obter permissão para administrar a lista de convidados daquele evento. Não pode receber acesso a outros clientes, eventos ou ao painel administrativo.

A tabela `memberships` e a função `provision-tenant` representam vínculo de usuários a uma empresa (tenant); não devem ser usadas automaticamente como autorização de um contratante para editar convidados de uma festa. O portal precisará de vínculo próprio com pedido/evento, políticas RLS e testes de isolamento. Até essa implementação estar concluída, não enviar o cadastro desta tela a clientes.

## Testes Auth locais

O `supabase/config.toml` desta branch ativa o CAPTCHA nativo somente no Supabase local/CI com a chave dummy oficial da Cloudflare. O teste `scripts/auth-local-e2e.ts` verifica que login, cadastro e recuperação sem token são rejeitados, e que login/cadastro com o token de teste são aceitos. Essa chave não é credencial de produção e não deve ser copiada para ambiente hospedado.
