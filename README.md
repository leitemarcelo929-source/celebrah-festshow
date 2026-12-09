# CELEBRAH FESTSHOW

Projeto independente de convites digitais e experiências para festas e eventos.

> **Status:** desenvolvimento interno. Não é uma loja nem um canal de contratação ativo. Não iniciar divulgação comercial antes da implementação e validação ponta a ponta.

## Repositório hoje

- `index.html`: página institucional estática e responsiva.
- `PACOTE_MESTRE_CONTINUIDADE.md`: instrução principal para transferência e retomada do projeto.
- `knowledge/DECISOES_E_HISTORICO.md`: base de conhecimento com decisões e histórico resumido; não é transcrição integral de conversas.
- `docs/BACKUP_INVENTORY_AND_GAPS.md`: inventário do que está versionado e das lacunas de backup, inclusive mídias externas.
- `docs/DISASTER_RECOVERY_RUNBOOK.md`: roteiro de recuperação em outro computador, instalação do ambiente local e retomada segura.
- `docs/ARCHITECTURE.md`: arquitetura inicial do produto e do modelo multiempresa.
- `docs/QA_PLAN.md`: critérios de validação, isolamento entre empresas e segurança.
- `docs/LOCAL_VALIDATION.md`: preparação de ambiente local isolado, sem vincular projetos hospedados.
- `docs/ADMIN_PANEL_SPEC.md`: escopo, fluxos e permissões do primeiro painel administrativo.
- `docs/STORAGE_SECURITY_SPEC.md`: desenho de segurança para arquivos por tenant; bucket e policies ainda não criados.
- `docs/DATA_LIFECYCLE_PRIVACY.md`: diretrizes documentais de minimização, proteção de dados de crianças, retenção e descarte; rotinas ainda não implementadas.
- `docs/SAFETY_BACKUP_2026-11-28.md`: registro do ponto de restauração e limites do backup.
- `docs/INDEX_REVIEW.md`: revisão estática dos índices de chaves estrangeiras e limites da análise de desempenho.
- `docs/PROVISIONING_SPEC.md`: contrato de provisionamento seguro de tenants e memberships; especificação, não implementação.
- `docs/SECURITY_REVIEW.md`: revisão estática dos controles existentes e riscos ainda abertos; não substitui testes executados.
- `docs/CATALOG_SPEC.md`: escopo de trabalho dos pacotes e adicionais, ainda sem preços e sem liberação comercial.
- `docs/PILOT_RUNBOOK.md`: roteiro operacional e critérios de aprovação do evento-piloto de março de 2027.
- `supabase/tests/001_core_security_contract.test.sql`: suíte estrutural — 28 verificações aprovadas.
- `supabase/tests/002_multi_tenant_rls.test.sql`: suíte comportamental de isolamento/permissões — 20 verificações aprovadas.
- `supabase/tests/003_constraints_integrity.test.sql`: suíte de integridade referencial/constraints — 15 verificações aprovadas.
- `supabase/tests/004_catalog_order_snapshot.test.sql`: catálogo ativo, snapshots e ciclo de vida dos pedidos — 16 verificações aprovadas.
- `supabase/tests/005_order_totals_reconciliation.test.sql`: reconciliação automática de subtotal, desconto e total — 11 verificações aprovadas.
- `supabase/tests/006_tenant_provisioning.test.sql`: contrato de acesso e provisionamento atômico — 12 verificações aprovadas no CI local isolado em 09/12/2026.
- `supabase/functions/provision-tenant/index.ts`: Edge Function para validar JWT, origem e e-mail confirmado e provisionar empresa/owner via RPC server-side restrito.
- `scripts/provisioning-http-e2e.ts`: harness de testes HTTP ponta a ponta contra Supabase local descartável.
- `supabase/migrations/20261128190000_guard_order_items.sql`: proteções de snapshots e ciclo de vida dos itens.
- `supabase/migrations/20261128200000_reconcile_order_totals.sql`: cálculo e validação dos totais a partir dos itens.
- `supabase/migrations/20261128170000_add_fk_indexes.sql`: índices adicionais para caminhos de chaves estrangeiras, aplicados e testados somente no Supabase local descartável; não implantados em projeto remoto.
- `supabase/migrations/20261128150000_initial_core.sql`: núcleo relacional inicial e políticas RLS, aplicados somente em Supabase local descartável no CI.

## Estado real

A página institucional foi construída e publicada no GitHub Pages; o deploy mais recente após a integração do PR #8 foi concluído com sucesso em 06/12/2026. A conferência visual pública em diferentes navegadores e dispositivos continua sendo uma etapa de QA.

Em 09/12/2026, seis suítes pgTAP foram executadas após as migrations em Supabase local descartável pelo GitHub Actions: **102/102 verificações aprovadas** (28 + 20 + 15 + 16 + 11 + 12), execução [48311293961](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48311293961). As migrations foram aplicadas somente nesse banco local temporário; não existe implantação remota/produção confirmada.

A plataforma operacional ainda não está implementada. A branch `feat/auth-provisioning-foundation` contém backend inicial de provisionamento e harness HTTP E2E. As execuções #161 e #162 aprovaram type-check Deno, migrations locais, 102/102 verificações pgTAP e 25/25 testes HTTP E2E. Depois disso, foi adicionada validação server-side obrigatória do Cloudflare Turnstile, com falha fechada e novos casos HTTP. A primeira execução (#165) encontrou erro de tipagem no campo `turnstile_token`; o tipo foi corrigido no commit `f45b9098`, e as execuções #166/#167 estão aguardando validação. O rate limiting distribuído ainda não foi implementado. A PR #13 continua aberta, em rascunho e não mesclada; nada foi implantado em ambiente remoto. Este repositório não deve ser interpretado como prova de que RSVP, lembretes, painéis, galeria, música, pagamentos ou outras integrações já funcionem.

## Critérios antes de abrir vendas

- [ ] Escopo, entregáveis, limites e custos de cada pacote definidos.
- [ ] Preços e margens validados.
- [ ] Modelos e biblioteca de materiais organizados.
- [ ] Fluxo de briefing, produção, revisão e entrega documentado.
- [ ] Banco multiempresa aplicado, testado e revisado.
- [ ] Auth, papéis, painéis e permissões implementados.
- [ ] RSVP, lembretes, galeria, música e demais integrações testados ponta a ponta quando fizerem parte da oferta.
- [ ] Atendimento comercial e meios de pagamento configurados.
- [ ] Testes de segurança, privacidade, acessibilidade e experiência mobile realizados.
- [ ] Evento-piloto completo validado antes da abertura comercial.
- [ ] Site e textos revisados para anunciar somente o que estiver efetivamente disponível.

## Regra de comunicação

Não anunciar, vender ou prometer funcionalidades que ainda não tenham sido implementadas e testadas. Atualizar esta documentação conforme cada etapa for concluída e validada.
