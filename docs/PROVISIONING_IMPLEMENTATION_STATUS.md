# Implementação do provisionamento — estado em 09/12/2026

## Implementação versionada

Na branch `feat/provisionamento-tenant-owner`:

- `supabase/migrations/20261209010000_provision_tenant_owner.sql`: cria a função transacional de provisionamento.
- `supabase/migrations/20261209020000_harden_tenant_provisioning_schema.sql`: move a função privilegiada para o schema interno `private`, remove acesso de `PUBLIC` e `anon` e concede somente o necessário a `authenticated`.
- `supabase/tests/006_tenant_provisioning.test.sql`: 13 verificações pgTAP para criação, identidade, auditoria, isolamento e privilégios do schema privado.

A função usa exclusivamente `auth.uid()`, fixa o papel inicial como `owner`, valida nome/slug e cria tenant, membership e auditoria na mesma transação. Não aceita `user_id`, `tenant_id` ou `role` enviados pelo navegador. Usa `SECURITY DEFINER` com `search_path` vazio e fica em schema que não deve ser exposto pela Data API.

## Validação observada

- A primeira versão da migration passou no CI com 100/100 testes (execução 48228009493).
- Durante a revisão de segurança, a função foi movida para o schema privado conforme a especificação e a orientação atual de segurança do Supabase.
- **No encerramento de 09/12/2026, a execução 48228293687 estava em andamento**, ainda na inicialização do Supabase local, antes de aplicar migrations e executar pgTAP. Não considerar o teste anterior como validação da versão atualizada.

## Estado verdadeiro

- **IMPLEMENTADO/VERSIONADO:** migrations e suíte de testes atualizadas na branch.
- **PENDENTE:** CI da versão endurecida e revisão dos privilégios/resultado.
- **NÃO IMPLEMENTADO:** cadastro/login completo, confirmação de e-mail, recuperação de senha, sessão e interface Auth.
- **NÃO IMPLEMENTADO:** Edge Function HTTP de provisionamento e rate limit.
- **NÃO CONFIGURADO:** projeto Supabase remoto próprio da CELEBRAH FESTSHOW.
- **NÃO AUTORIZADO:** vincular ou alterar o projeto Supabase do convite Minecraft, criar infraestrutura paga ou aplicar migrations remotamente.

## Próxima sequência

1. Confirmar que o CI da versão endurecida passa e que os 13 testes da suíte 006 executam.
2. Revisar concorrência de slug, rollback e autenticação real com JWT.
3. Implementar Auth ponta a ponta em ambiente local isolado e só então desenhar a chamada server-side adequada.
4. Avaliar ambiente remoto dedicado apenas com autorização explícita e backup.

## Limites

A função SQL não equivale a cadastro de cliente pronto para uso. Não está publicada em serviço remoto e não deve ser chamada por uma interface de produção. O projeto permanece em desenvolvimento interno; não liberar vendas nem anunciar recursos com base nesta etapa.
