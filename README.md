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
- `docs/QA_PLAN.md`: critérios de validação, resultados dos testes automatizados e testes ainda pendentes.
- `docs/LOCAL_VALIDATION.md`: preparação de ambiente local isolado, sem vincular projetos hospedados.
- `docs/ADMIN_PANEL_SPEC.md`: escopo, fluxos e permissões do primeiro painel administrativo.
- `docs/STORAGE_SECURITY_SPEC.md`: desenho de segurança para arquivos por tenant; bucket e policies ainda não criados.
- `docs/DATA_LIFECYCLE_PRIVACY.md`: diretrizes documentais de minimização, proteção de dados de crianças, retenção e descarte; rotinas ainda não implementadas.
- `docs/SAFETY_BACKUP_2026-11-28.md`: registro do ponto de restauração e limites do backup.
- `docs/INDEX_REVIEW.md`: revisão estática dos índices de chaves estrangeiras e limites da análise de desempenho.
- `docs/PROVISIONING_SPEC.md`: contrato de provisionamento seguro de tenants e memberships; especificação, não implementação.
- `docs/SECURITY_REVIEW.md`: revisão estática dos controles e resultados dos testes automatizados, com riscos ainda abertos.
- `docs/STATE_TRANSITIONS_SPEC.md`: especificação pendente para proteger mudanças de estado; não implementada.
- `docs/CATALOG_SPEC.md`: escopo de trabalho dos pacotes e adicionais, ainda sem preços e sem liberação comercial.
- `docs/PILOT_RUNBOOK.md`: roteiro operacional e critérios de aprovação do evento-piloto de março de 2027.
- `supabase/tests/001_core_security_contract.test.sql`: 28 verificações pgTAP de estrutura e privilégios.
- `supabase/tests/002_multi_tenant_rls.test.sql`: 20 verificações pgTAP comportamentais de isolamento e permissões.
- `supabase/tests/003_constraints_integrity.test.sql`: 15 verificações pgTAP de integridade e constraints.
- `supabase/tests/004_catalog_order_snapshot.test.sql`: 16 verificações pgTAP do catálogo, snapshots e ciclo de vida dos itens.
- `supabase/tests/005_order_totals_reconciliation.test.sql`: 11 verificações pgTAP da reconciliação dos totais dos pedidos.
- `supabase/migrations/20261128170000_add_fk_indexes.sql`: índices adicionais para caminhos de chaves estrangeiras.
- `supabase/migrations/20261128190000_guard_order_items.sql`: proteção de snapshots e ciclo de vida dos itens de pedido.
- `supabase/migrations/20261128200000_reconcile_order_totals.sql`: reconciliação automática de subtotal e total com os itens.
- `supabase/migrations/20261128150000_initial_core.sql`: primeiro desenho versionado do núcleo relacional e das políticas RLS.

## Estado real

A página institucional foi construída e há registro de deploy automatizado bem-sucedido no GitHub Pages. A validação visual da URL pública em navegador/dispositivos ainda está pendente. A correção de contraste WCAG AA está em um pull request separado e ainda não foi integrada à branch principal.

As cinco suítes pgTAP foram executadas com sucesso em 28/11/2026 em um stack Supabase local e isolado no GitHub Actions: **90/90 testes passaram**. A execução final aplicou as quatro migrations locais e cobriu os contratos estruturais/privilégios, isolamento multiempresa, constraints, snapshots/ciclo de vida dos itens e reconciliação dos totais dos pedidos. Evidências: [execução #39 — 75/75](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46181801814) [execução #46 — 84/84 (marco anterior)](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46183284199) e [execução #61 — 88/88 (marco anterior)](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46184546364) e [execução #72 — 88/88 (marco anterior)](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46185251337) e [execução #83 — 90/90 (validação mais recente)](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46186262270). Isso comprova somente os cenários automatizados nesta revisão do repositório; não representa aplicação em banco remoto, auditoria independente ou aprovação para produção. As alterações continuam em pull requests separados e não integrados.

A plataforma operacional ainda não está implementada. Este repositório não deve ser interpretado como prova de que Auth completo, provisionamento seguro, Storage, RSVP público, lembretes, painéis, galeria, música, pagamentos ou outras integrações já funcionem.

## Critérios antes de abrir vendas

- [ ] Escopo, entregáveis, limites e custos de cada pacote definidos.
- [ ] Preços e margens validados.
- [ ] Modelos e biblioteca de materiais organizados.
- [ ] Fluxo de briefing, produção, revisão e entrega documentado.
- [ ] Banco multiempresa aplicado em ambiente dedicado e testado; regressão local pgTAP concluída.
- [ ] Auth, provisionamento, papéis, painéis e permissões implementados.
- [ ] Storage privado e políticas por tenant/evento implementados e testados.
- [ ] RSVP, lembretes, galeria, música e demais integrações testados ponta a ponta quando fizerem parte da oferta.
- [ ] Atendimento comercial e meios de pagamento configurados.
- [ ] Testes de segurança, privacidade, acessibilidade e experiência mobile realizados.
- [ ] Evento-piloto completo validado antes da abertura comercial.
- [ ] Site e textos revisados para anunciar somente o que estiver efetivamente disponível.

## Regra de comunicação

Não anunciar, vender ou prometer funcionalidades que ainda não tenham sido implementadas e testadas. Atualizar esta documentação conforme cada etapa for concluída e validada.
