# Implementação do provisionamento — estado em 09/12/2026

## O que foi acrescentado

Na branch `feat/provisionamento-tenant-owner` foram versionados:

- `supabase/migrations/20261209010000_provision_tenant_owner.sql`: função SQL `public.provision_tenant(p_name, p_slug)`.
- `supabase/tests/006_tenant_provisioning.test.sql`: 10 verificações pgTAP para o fluxo de provisionamento.

A função usa exclusivamente `auth.uid()` como identidade, fixa o primeiro papel como `owner`, valida nome e slug, cria tenant + membership + auditoria na mesma transação e restringe EXECUTE ao papel `authenticated`. A função não recebe `user_id`, `tenant_id` ou `role` do navegador e fixa `search_path` vazio.

## Estado verdadeiro

- **IMPLEMENTADO/VERSIONADO:** migration SQL e suíte de testes adicionadas à branch.
- **AINDA NÃO TESTADO:** a suíte 006 ainda precisa executar no GitHub Actions/Supabase local descartável.
- **NÃO IMPLEMENTADO:** fluxo completo de cadastro/login, confirmação de e-mail, recuperação de senha, sessão e interface Auth.
- **NÃO IMPLEMENTADO:** Edge Function HTTP de provisionamento e rate limit no endpoint.
- **NÃO CONFIGURADO:** projeto Supabase remoto próprio da CELEBRAH FESTSHOW.
- **NÃO AUTORIZADO:** vincular ou alterar o projeto Supabase do convite Minecraft, criar infraestrutura paga ou aplicar migrations remotamente.

## Próxima sequência

1. Executar a suíte 006 no CI e corrigir qualquer falha antes de integrar à `main`.
2. Revisar a função e os privilégios, incluindo testes de autenticação real e concorrência de slug.
3. Planejar e implementar Auth ponta a ponta em ambiente local isolado.
4. Somente depois de haver projeto Supabase dedicado, autorização explícita e backup adequado, avaliar implantação remota.

## Limites

A função SQL versionada não equivale a cadastro de cliente pronto para uso. Ela é uma etapa de backend, não está publicada em serviço remoto e não deve ser chamada por uma interface de produção. O projeto permanece em desenvolvimento interno; não liberar vendas nem anunciar recursos com base nesta etapa.
