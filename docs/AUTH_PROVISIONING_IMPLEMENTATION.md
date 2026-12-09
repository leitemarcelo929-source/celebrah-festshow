# Implementação inicial — autenticação e provisionamento

**Branch:** `feat/auth-provisioning-foundation`  
**Estado:** base de backend implementada e validada em CI até a execução #196 (120/120 pgTAP, 27/27 HTTP E2E, 4/4 rate limit concorrente, 1/1 fail-closed e rejeição de token Turnstile inválido). Aguarda revisão; PR #13 permanece draft e não mesclada. Não implantada em projeto remoto.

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

## Validação automatizada

GitHub Actions execução #196 — **sucesso integral**:
- #196 validou inicialização local, type-check Deno, migrations, sete suítes pgTAP (120/120), testes HTTP ponta a ponta (27/27), rate limit concorrente (4/4) e fail-closed (1/1).
- Supabase local inicializado.
- Type-check Deno da Edge Function aprovado.
- Todas as migrações aplicadas.
- Suíte pgTAP aprovada.
- Relatório disponível no artefato `celebrah-database-test-report`.

## Testes HTTP ponta a ponta

Execução #196 aprovada: 27/27 verificações. O workflow inicia a função local com JWT obrigatório, prepara usuários descartáveis pelo Auth local, testa preflight CORS, bloqueio de origem no POST, autenticação, e-mail não confirmado, validações, criação, duplicidade e tentativa de forjar identidade. Também consulta o banco local para verificar tenant, membership e auditoria. Relatório: artefato `celebrah-database-test-report` da [execução #196](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48421975242).

## Limites ainda pendentes

- Rate limiting por usuário, Turnstile no provisionamento e testes fail-closed estão implementados na branch e validados em CI; proteção por IP continua pendente conforme [PROVISIONING_ANTI_ABUSE_PLAN.md](./PROVISIONING_ANTI_ABUSE_PLAN.md).
- Integrar o widget Turnstile à futura interface de cadastro e ativar/testar CAPTCHA nativo do Supabase Auth (são proteções separadas).
- Configurar Auth (provedores, confirmação de e-mail, redirect URLs e recuperação de conta) no projeto dedicado.
- Definir domínio de produção e valor exato de `ALLOWED_ORIGIN`.
- Criar projeto Supabase exclusivo da CELEBRAH, com credenciais próprias, após autorização e revisão.
- Implementar telas de cadastro/login e rotas protegidas.
- Não reutilizar o projeto Supabase do convite Minecraft.
- Não fazer merge nem deploy antes da revisão e da conclusão dos gates acima.
