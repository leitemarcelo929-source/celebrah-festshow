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
