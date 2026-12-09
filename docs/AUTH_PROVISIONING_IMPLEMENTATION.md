# Implementação inicial — autenticação e provisionamento

**Branch:** `feat/auth-provisioning-foundation`  
**Estado:** implementação preparada; aguarda CI e revisão antes de merge. Não implantada em projeto remoto.

## Fluxo implementado

1. A Edge Function recebe somente POST e exige Authorization Bearer.
2. O cliente Supabase com chave publishable valida a sessão por `auth.getUser()`.
3. O identificador do usuário é obtido exclusivamente do resultado validado pelo Auth; o corpo não aceita `user_id`, `role` ou `tenant_id`.
4. A Edge Function chama o RPC com cliente privilegiado server-side.
5. O RPC valida nome, slug e existência do usuário; serializa tentativas concorrentes para o mesmo slug.
6. Em uma transação única, cria tenant, membership com papel fixo `owner` e registro de auditoria.
7. A função SQL está em `public` para ser alcançada pelo RPC do PostgREST, mas EXECUTE é revogado de PUBLIC, anon e authenticated e concedido somente a service_role.

## Variáveis necessárias no ambiente da Edge Function

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY` (ou `SUPABASE_ANON_KEY` no ambiente local legado)
- `SUPABASE_SECRET_KEY` (ou `SUPABASE_SERVICE_ROLE_KEY` no ambiente local legado)
- `ALLOWED_ORIGIN` para restringir CORS ao domínio real do site

A chave privilegiada nunca deve ser colocada no frontend, no GitHub Pages ou em arquivos versionados.

## Validação automatizada preparada

- Migration aplicada pelo workflow local descartável.
- Suíte `006_tenant_provisioning.test.sql` cobre ACL, criação de tenant, papel owner, auditoria, slug inválido/duplicado e usuário inexistente.
- `deno check` verifica a Edge Function no CI.

## Limites ainda pendentes

- Executar e aprovar CI da branch.
- Testar a Edge Function HTTP ponta a ponta com JWTs sintéticos.
- Definir e implementar rate limiting/antiabuso antes de expor cadastro.
- Configurar Auth (provedores, confirmação de e-mail, redirect URLs e recuperação de conta) no projeto dedicado.
- Definir domínio de produção e valor exato de `ALLOWED_ORIGIN`.
- Criar projeto Supabase exclusivo da CELEBRAH, com credenciais próprias, após autorização e revisão.
- Implementar telas de cadastro/login e rotas protegidas.
- Não reutilizar o projeto Supabase do convite Minecraft.
