# Plano de validação — núcleo multiempresa

**Status:** as cinco suítes pgTAP foram executadas com sucesso em ambiente Supabase local isolado no GitHub Actions em 28/11/2026. Resultado mais recente: **90/90 testes aprovados**. Isso não equivale a implantação remota nem valida módulos ainda não implementados.

## Evidência da execução automatizada

- Execução inicial: [run #22 — 59/59](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46171175888).
- Validação intermediária após proteção dos itens: [run #39 — 75/75](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46181801814).
- Validação final após reconciliação dos totais: [run #46 — 84/84 (marco anterior)](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46183284199).
- Validação ampliada: [run #61 — 90/90](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46184546364), incluindo quatro asserts sobre tentativas de UPDATE/DELETE do próprio membership.
- Regressão após endurecimento da guarda de totais (sem bypass por profundidade de trigger): [run #72 — 88/88](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46185251337).
- Regressão adicional: [run #83 — 90/90](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46186262270), incluindo rejeição de atualização isolada do desconto sem consistência do total.
- Job: `Local Supabase migrations and pgTAP` — concluído com sucesso.
- Stack Supabase: iniciado localmente no runner; banco descartável em `127.0.0.1:54322`.
- Quatro migrations foram aplicadas com sucesso ao banco local, incluindo proteção do ciclo de vida dos itens e reconciliação automática dos totais dos pedidos.
- Cinco suítes executadas: `001_core_security_contract.test.sql`, `002_multi_tenant_rls.test.sql`, `003_constraints_integrity.test.sql`, `004_catalog_order_snapshot.test.sql` e `005_order_totals_reconciliation.test.sql`.
- Resultado final do comando: `Files=5, Tests=90`; `All tests successful`; `Result: PASS`.
- O relatório da execução #72 foi arquivado como artefato do workflow, com retenção temporária de 14 dias.

## Escopo coberto pelos 88 testes

| Suíte | Cobertura | Asserts |
|---|---|---:|
| 001 | Contrato estrutural e privilégios | 28 |
| 002 | Isolamento multiempresa e permissões | 20 |
| 003 | Constraints e integridade | 15 |
| 004 | Catálogo, snapshots e ciclo de vida dos itens | 16 |
| 005 | Reconciliação de totais dos pedidos | 11 |
| **Total** | **Cinco suítes pgTAP** | **90** |

- Existência das 13 tabelas operacionais.
- RLS habilitada nas 13 tabelas.
- Ausência de privilégio de leitura do papel `anon` nas tabelas operacionais.
- Presença dos índices adicionais de suporte às chaves estrangeiras.
- Cenários sintéticos de leitura e escrita por tenant e por papel (owner, admin, operator e viewer) cobertos pela suíte comportamental.
- Bloqueio de UPDATE/DELETE do próprio membership pelo cliente, com confirmação de que papel e associação permanecem inalterados.
- Integridade referencial entre tenants e entre evento/convidado.
- Constraints de valores, quantidades e totais.
- Imutabilidade dos snapshots comerciais dos itens de pedido e restrições de alteração/exclusão conforme o estado do pedido.
- Recalculo do subtotal/total a partir dos itens, validação do desconto, rejeição de adulteração direta, bloqueio de desconto isolado sem ajuste do total e proteção contra exclusão que deixaria desconto maior que subtotal.
- Unicidade de hashes de tokens e slugs nos cenários cobertos.

## Pré-requisitos para as próximas fases

- Ambiente de desenvolvimento isolado, sem dados reais.
- Dois tenants de teste (A e B), com usuários sintéticos e papéis separados.
- Chaves de teste; nunca usar service role no navegador.
- Para qualquer validação remota futura, criar um projeto Supabase dedicado à CELEBRAH FESTSHOW; não reutilizar o projeto do convite Minecraft.

## Matriz de validação complementar

| ID | Cenário | Estado |
|---|---|---|
| DB-01 a DB-03 | Estrutura das 13 tabelas, RLS e ausência de leitura anon | **Aprovado nas suítes locais** |
| SEC-01 a SEC-06 | Isolamento entre tenants e permissões por papel nos casos automatizados | **Aprovado nos cenários pgTAP** |
| FK-01 a FK-04 | Integridade referencial entre tenants/eventos/convidados | **Aprovado nos cenários pgTAP** |
| CAT-01 a CAT-03 | Leitura de itens ativos, rejeição de inclusão de pacote inativo, ausência de escrita pelo cliente e proteção de snapshot/ciclo de vida | **Aprovado nos cenários pgTAP cobertos** |
| ORD-01 | Consistência de quantidade × preço unitário × total | **Aprovado no cenário pgTAP** |
| ORD-02 | Subtotal/total derivados dos itens, desconto limitado ao subtotal e rejeição de adulteração direta | **Aprovado na suíte pgTAP 005** |
| ORD-03 | Alteração de desconto após o pedido sair de `draft` e regras de ajuste/estorno | **Pendente; regra comercial e guarda server-side ainda não definidas** |
| TOK-01 | Unicidade de hash de token | **Aprovado nos cenários pgTAP** |
| TOK-02 | RSVP público por endpoint server-side | **Pendente; endpoint ainda não implementado** |
| TEN-01 a TEN-10 | Provisionamento autenticado, papel owner fixo, atomicidade, auditoria, slug concorrente, payload forjado e rate limit | **Pendente; Edge Function/RPC ainda não implementadas** |
| STATE-01 a STATE-08 | Transições permitidas de eventos, convites, pedidos e lembretes; estados de publicação/pagamento/envio reservados ao servidor | **Pendente; guardas de estado ainda não implementadas** |
| TEAM-01 a TEAM-06 | Convites, mudanças de papel, prevenção de autoelevação e proteção do último owner | **Pendente; gestão de equipe ainda não implementada** |
| STO-01 a STO-06 | Isolamento, upload, MIME type, tamanho e acesso ao Storage | **Pendente; bucket/policies ainda não implementados** |
| PRIV-01 a PRIV-07 | Privacidade, retenção, descarte, solicitações e restauração | **Requisitos documentados; rotinas e testes pendentes** |
| OPS-01 | Exclusão de objetos associados a evento no Storage | **Pendente; Storage ainda não implementado** |

## Observações de segurança

- A service role ignora RLS; qualquer função server-side que a utilize deve validar usuário, tenant, papel e escopo explicitamente.
- Tokens públicos devem ser gerados com entropia criptográfica, apresentados uma única vez e armazenados apenas como hash.
- Não registrar tokens, credenciais, conteúdo privado de convites ou dados pessoais completos nos logs.
- A política de Storage será criada conforme `docs/STORAGE_SECURITY_SPEC.md` e deve validar bucket, caminho completo, registro `media_assets` e membership; RLS das tabelas não protege automaticamente os arquivos.
- Testes de envio WhatsApp/e-mail devem usar sandbox ou destinatários controlados, nunca disparo real durante QA.

## Gate de aprovação

O núcleo **não está aprovado para produção**. Os 88 testes locais validam os cenários automatizados de schema, RLS, integridade, ciclo de vida dos itens e reconciliação financeira; não substituem revisão independente, teste em ambiente dedicado, testes de Auth/Storage/Edge Functions, endpoints públicos, integrações, privacidade e regressão ponta a ponta. Corrigir defeitos encontrados e repetir a regressão antes de qualquer implantação.

## Próxima sequência

1. Fazer revisão visual da página institucional em navegador e viewport mobile; conferir URL pública real.
2. Concluir revisão de contraste e acessibilidade da página antes de integrar a correção.
3. Criar ambiente Supabase dedicado à CELEBRAH FESTSHOW somente quando houver autorização e plano de configuração; nunca usar o projeto do convite Minecraft.
4. Implementar provisionamento server-side de tenant/owner e Auth.
5. Implementar policies de Storage antes de qualquer upload.
6. Implementar CRUD de clientes, eventos e pedidos com autorização por papel.
7. Implementar convites públicos, RSVP e lembretes com endpoints server-side e testes ponta a ponta.
8. Reexecutar segurança, privacidade, acessibilidade e experiência mobile em todo fluxo que for incluído no piloto.


## Transições de estado (STATE) — pendente

Consultar [STATE_TRANSITIONS_SPEC.md](STATE_TRANSITIONS_SPEC.md). A cobertura obrigatória inclui bloqueio de escrita direta em `orders.status`, `events.status`, `invitations.status`, `reminder_jobs.status`, `orders.discount_cents` após rascunho e metadados reservados ao servidor; autorização por tenant/papel; máquina de estados aprovada; concorrência/idempotência; confirmação verificável de provedor; auditoria transacional e rollback. Não habilitar publicação, pagamentos ou envio real enquanto os critérios não forem implementados e aprovados.
