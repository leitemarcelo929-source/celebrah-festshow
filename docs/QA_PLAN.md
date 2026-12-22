# Plano de validação — núcleo multiempresa

**Status:** cinco suítes automatizadas executadas com sucesso após quatro migrations em Supabase local descartável pelo GitHub Actions em 06/12/2026: **90/90 verificações aprovadas**. Isso valida somente os cenários cobertos pelas suítes; não significa que o núcleo esteja pronto para produção.

## Pré-requisitos
- Ambiente de desenvolvimento isolado, sem dados reais.
- Dois tenants de teste (A e B), com usuários owner/admin/operator/viewer separados.
- Chaves de teste; nunca usar service role no navegador.
- Dados sintéticos, sem telefones/e-mails reais.

## Matriz de testes

| ID | Cenário | Resultado obrigatório |
|---|---|---|
| DB-01 | Conferir criação das 13 tabelas operacionais | Todas existem |
| DB-02 | Conferir RLS nas 13 tabelas | RLS habilitada em todas |
| DB-03 | Consultar tabelas como anon | Nenhuma linha operacional acessível |
| SEC-01 | Usuário do tenant A consulta clientes/eventos do tenant B | Zero linhas |
| SEC-02 | Usuário do tenant A tenta inserir linha com tenant_id B | Bloqueado por RLS |
| SEC-03 | Usuário do tenant A tenta alterar tenant_id de A para B | Bloqueado por WITH CHECK |
| SEC-04 | Viewer tenta inserir/alterar/excluir cliente ou evento | Bloqueado |
| SEC-05 | Operator tenta gerir memberships ou activity_logs | Bloqueado |
| SEC-06 | Owner/Admin consultam activity_logs do próprio tenant | Permitido |
| FK-01 | Pedido de A referencia cliente de B | Rejeitado pela FK composta |
| FK-02 | Evento de A referencia cliente de B | Rejeitado pela FK composta |
| FK-03 | Lembrete de A referencia convidado de B (outro tenant) | Rejeitado pela FK composta |
| FK-04 | Lembrete do evento A referencia convidado do evento B, mesmo tenant | Rejeitado pela FK composta (tenant_id, event_id, guest_id) |
| CAT-01 | Consultar catálogo como authenticated | Somente itens active aparecem |
| CAT-02 | Alterar catálogo como authenticated | Bloqueado por ausência de política de escrita |
| CAT-03 | Criar pedido e alterar nome/preço no catálogo | Snapshot do item do pedido permanece igual |
| ORD-01 | Item com quantidade × preço unitário diferente do total | Rejeitado pela CHECK constraint |
| TOK-01 | Criar dois convites com o mesmo hash de token | Rejeitado pelo índice único |
| TOK-02 | Tentar RSVP via REST anon direto | Bloqueado; somente endpoint server-side poderá aceitar |
| OPS-01 | Excluir evento com arquivos associados | Registros de referência de mídia são removidos em cascata; validar limpeza dos objetos no Storage separadamente |
| STO-01 | Usuário A tenta ler objeto do tenant B | Bloqueado |
| STO-02 | Viewer tenta enviar ou excluir arquivo | Bloqueado |
| STO-03 | Operator tenta gravar objeto com caminho de tenant B | Bloqueado |
| STO-04 | Objeto sem registro `media_assets` correspondente | Não pode ser lido nem gravado |
| STO-05 | Bucket privado consultado por `anon` | Sem acesso |
| STO-06 | Upload com MIME type/tamanho fora da política | Rejeitado no bucket e no servidor |

| PRIV-01 | Convite público contém telefone, e-mail, endereço residencial ou escola sem necessidade | Revisão bloqueia publicação |
| PRIV-02 | Convite de evento infantil é publicado sem revisão específica de melhor interesse e autorização aplicável | Publicação bloqueada até revisão |
| PRIV-03 | Prazo de retenção de convidados/arquivos é atingido | Dados e objetos são eliminados ou anonimizados conforme política aprovada |
| PRIV-04 | Link público é despublicado ou revogado | Token deixa de permitir acesso e RSVP |
| PRIV-05 | Titular solicita acesso, correção ou eliminação | Solicitação é verificada, tratada e registrada com acesso restrito |
| PRIV-06 | Backup é restaurado após exclusão solicitada | Rotina reaplica exclusões/anonimizações pendentes |
| PRIV-07 | Exportação de dados é criada para suporte | Arquivo tem acesso limitado, prazo de expiração e descarte registrado |

## Observações de segurança

- A service role ignora RLS; qualquer função server-side que a utilize deve validar usuário, tenant, papel e escopo explicitamente.
- Tokens públicos devem ser gerados com entropia criptográfica, apresentados uma única vez e armazenados apenas como hash.
- Não registrar tokens, credenciais, conteúdo privado de convites ou dados pessoais completos nos logs.
- A política de Storage será criada conforme `docs/STORAGE_SECURITY_SPEC.md` e deve validar bucket, caminho completo, registro `media_assets` e membership; RLS das tabelas não protege automaticamente os arquivos.
- Testes de envio WhatsApp/e-mail devem usar sandbox ou destinatários controlados, nunca disparo real durante QA.


- Os casos PRIV-01 a PRIV-07 derivam de `docs/DATA_LIFECYCLE_PRIVACY.md`. São requisitos de QA futuros; não há rotinas de retenção, descarte, solicitações ou resposta a incidentes implementadas ainda.

## Testes comportamentais versionados

O arquivo `supabase/tests/002_multi_tenant_rls.test.sql` adiciona 20 verificações comportamentais com fixtures sintéticas:
- owner de A consulta somente os dados e vínculos de A;
- owner de A não insere dados em B;
- operator pode inserir cliente no próprio tenant, mas não consulta auditoria;
- viewer consulta, mas não insere;
- admin consulta auditoria, insere e atualiza no próprio tenant, mas não pode mover registros para outro tenant;
- owner de B não enxerga clientes ou memberships de A;
- owner não altera memberships diretamente pelo cliente.

A suíte foi executada em 06/12/2026 no workflow [47693207932](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/47693207932), com resultado **20/20 aprovados**. Foram acrescentados testes de tentativa de atualização e exclusão do próprio membership; o teste comprova somente os cenários exercitados com fixtures sintéticas e não substitui testes de Auth ponta a ponta, Storage ou funções server-side.

O arquivo `supabase/tests/003_constraints_integrity.test.sql` adiciona 15 verificações de integridade: FKs compostas entre tenants, relação evento/convidado em lembretes, constraints de descontos/totais/datas/quantidade e unicidade de hashes e slugs. A suíte foi executada em 06/12/2026 no workflow [47693207932](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/47693207932), com resultado **15/15 aprovados**.

Os arquivos `004_catalog_order_snapshot.test.sql` e `005_order_totals_reconciliation.test.sql` adicionam, respectivamente, 16 verificações de catálogo/snapshots/ciclo de vida e 11 verificações de reconciliação financeira. Ambas passaram no workflow [47693207932](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/47693207932).

## Gate de aprovação

As cinco suítes passaram: 001 (28/28), 002 (20/20), 003 (15/15), 004 (16/16) e 005 (11/11), totalizando **90/90** no workflow [47693207932](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/47693207932). O núcleo continua **não pronto para produção**: permanecem fora desta execução os testes de Auth ponta a ponta, Storage, Edge Functions, RSVP público, integrações de mensagens, privacidade operacional, provisionamento e fluxos completos.

## Verificação automatizada versionada

O arquivo `supabase/tests/001_core_security_contract.test.sql` contém 28 verificações pgTAP do contrato estrutural inicial:
- existência das 13 tabelas;
- RLS habilitada nas 13 tabelas;
- ausência de privilégio `SELECT` do papel `anon` nas 13 tabelas operacionais;
- presença dos dez índices adicionais de suporte às chaves estrangeiras.

Executar somente em ambiente local/de desenvolvimento isolado, depois de instalar a Supabase CLI e iniciar o stack local com Docker:
```bash
supabase test db
```

**Limite importante:** a suíte atual é um primeiro teste de contrato (estrutura e privilégios). A execução combinada também passou pelas suítes 002 e 003, que cobrem cenários comportamentais e constraints com fixtures sintéticas. Ainda não comprova Auth ponta a ponta, Storage, Edge Functions, RSVP público, integrações externas ou operação completa em produção; esses testes continuam obrigatórios.


## Testes adicionais propostos — capabilities e desligamento (22/12/2026)

O modelo de ameaças e o ciclo de vida de grants adicionam cenários que **não estão cobertos pelas 90 verificações históricas**. Não contar estes itens como executados nem como aprovados.

| Grupo | Cenários adicionais | Estado |
|---|---|---|
| AUTHZ-01 | Grant ausente/expirado/suspenso/revogado; escopo cross-tenant/cross-event/cross-order | Pendente de implementação |
| AUTHZ-02 | Autoelevação, autoaprovação e delegação acima da autoridade CAP-22 | Pendente de governança e implementação |
| AUTHZ-03 | Mudança de função, afastamento e desligamento com sessão/JWT preexistente | Pendente de implementação |
| AUTHZ-04 | Revogação concorrente com RPC sensível; idempotência de retries | Pendente de implementação |
| AUTHZ-05 | Falha forçada na escrita de auditoria/ledger causa rollback | Pendente de implementação |
| AUTHZ-06 | RPC direta, EXECUTE de PUBLIC/anon, SECURITY DEFINER e search_path | Pendente de implementação |
| AUTHZ-07 | Evidência QA vinculada a revisão antiga não libera CAP-06 | Pendente de implementação |
| AUTHZ-08 | Duas liberações iniciais concorrentes geram exatamente uma tranche de 20 | Pendente de implementação |
| AUTHZ-09 | Revogação de vínculo cliente bloqueia novas leituras/downloads em Storage | Pendente de implementação |

Referências: `docs/PAINEL_CLIENTE_CAPABILITY_THREAT_MODEL.md` e seção 15 de `docs/INTERNAL_CAPABILITY_GRANT_LIFECYCLE.md`.

**Gate:** esses testes somente podem ser implementados/executados após governança CAP-22/CAP-23 e decisões comerciais aplicáveis, em banco local descartável. Não usar a execução histórica 90/90 como evidência para esses cenários novos.

## Matriz adicional de QA — decisões D-02 a D-05 (22/12/2026)

Foi criada `docs/PAINEL_CLIENTE_D02_D05_TECHNICAL_GATES_AND_TEST_MATRIX.md` com casos D02-01..09, D03-01..06, D04-01..05 e D05-01..06 (26 cenários propostos). Todos estão **pendentes de implementação e execução**.

- D-02: cancelamento sem confirmação, confirmação explícita, consumo único, concorrência, última unidade, família/grupo, idempotência e rollback de auditoria.
- D-03/D-04: revogação sem crédito automático, compensação excepcional referenciada, prevenção de duplicidade/excesso, capability e escopo, motivo/evidência e grants inválidos.
- D-05: convite revogado não é reescrito, novo registro vinculado, proteção contra contorno de quota e distinção entre convite e acesso ao painel.

**Não somar estes 26 cenários aos 90 testes históricos aprovados.** Não foram implementados nem executados. Consumo, compensação e reativação continuam bloqueados pelas decisões comerciais correspondentes.


## Matriz complementar — ledger, compensação, idempotência e reconciliação (22/12/2026)

A revisão `docs/PAINEL_CLIENTE_LEDGER_COMPENSATION_IDEMPOTENCY_REVIEW.md` propôs 19 cenários adicionais: LEDGER-01..12, IDEMP-01..05 e RECON-01..02. Todos estão **pendentes de implementação e execução** e não integram os 90 testes históricos aprovados nem os 26 cenários D-02 a D-05.

- Concessões devem ter referência tipada ao snapshot; liberação final deve ter evidência financeira do mesmo pedido.
- Compensação deve referenciar consumo original, impedir excesso/duplicidade e não aumentar `released_total`.
- Compra/aditivo, compensação e correção de projeção são operações distintas.
- Idempotência deve validar escopo e hash canônico calculado no servidor, inclusive em retries após timeout.
- Reconciliação deve comparar snapshots, concessões, consumos, compensações e projeções.

Os cenários de compensação dependem de D-03/D-04; não autorizam implementação ou ativação. INT-04 e INT-05 permanecem abertos.


## Testes adicionais de separação de domínios — 22/12/2026

Propostos, ainda pendentes de implementação e execução; não integram os 90 históricos, 26 D-02/D-05 nem os 19 testes LEDGER/IDEMP/RECON:

- DOMAIN-01: tentativa de inserir `adjustment` ou `refund` no ledger de concessões é rejeitada.
- DOMAIN-02: concessão sem `quota_contract_id` tipado é rejeitada.
- DOMAIN-03: liberação final sem evento financeiro do mesmo pedido/snapshot é rejeitada.
- DOMAIN-04: compensação de consumo não aumenta `released_total` nem altera snapshot contratado.
- DOMAIN-05: adicional comercial exige snapshot/pedido próprio e não pode usar a rota de compensação.
- DOMAIN-06: correção de projeção não cria ledger, snapshot ou quota.
- DOMAIN-07: CAP-10 não autoriza compensação sem referência ao consumo original e sem D-03/D-04 aprovadas.
- DOMAIN-08: CAP-10 não pode ser usada para corrigir recebimento financeiro; correção financeira tem trilha própria.

Esses oito cenários são gates documentais e não autorizam implementação. A renomeação CAP-10 continua proposta.


## Matriz de prontidão e liberação inicial CAP-06 — 22/12/2026

A revisão de `PAINEL_CLIENTE_INITIAL_RELEASE_READINESS_CONTRACT.md` propôs 16 cenários adicionais READY-01..READY-16. Todos pendentes de implementação e execução, em banco local descartável, após governança CAP-22/CAP-23 e decisões aplicáveis.

Cobrem: insuficiência de tarefa genérica; sinal ausente; ausência de CAP-05/autoridade QA; escopo incorreto; digest/revisão obsoleta; suíte/ambiente de QA; imutabilidade de reprovação; reavaliação append-only; concorrência; rollback de decisão/ledger/auditoria; idempotência e conflitos.

Não somar estes 16 casos aos 90 testes históricos, aos 26 D-02/D-05, aos 19 LEDGER/IDEMP/RECON ou aos 8 DOMAIN. QA de protótipo não comprova produção real.


## Testes adicionais — ciclo operacional de produção e entrega (22/12/2026)

Os seguintes cenários PRODFLOW-01..20 foram propostos em `docs/PRODUCTION_LIFECYCLE_AND_DELIVERY_GATES.md`. Todos estão pendentes de implementação e execução em ambiente local descartável; não somar aos 90 testes históricos nem aos grupos adicionais anteriores.

| ID | Cenário | Resultado esperado |
|---|---|---|
| PRODFLOW-01 | Pedido sem briefing mínimo | Não avança para produção |
| PRODFLOW-02 | Pedido não contratado | Não é tratado como produção autorizada |
| PRODFLOW-03 | Sinal ausente | CAP-07 não habilita produção |
| PRODFLOW-04 | Sinal recebido | Autoriza produção, não quota integral |
| PRODFLOW-05 | Tarefa genérica concluída | Não aprova convite/painel |
| PRODFLOW-06 | Operador sem CAP-05 registra convite pronto | Negado |
| PRODFLOW-07 | QA painel sem autoridade aprovada | Negado |
| PRODFLOW-08 | Evidência de outro evento/pedido/tenant | Negado |
| PRODFLOW-09 | Revisão do convite alterada após QA | Evidência antiga não libera |
| PRODFLOW-10 | Revisão do painel alterada após QA | Evidência antiga não libera |
| PRODFLOW-11 | CAP-06 sem qualquer gate | Negado |
| PRODFLOW-12 | Duas liberações concorrentes | Uma decisão e 20 convites |
| PRODFLOW-13 | Falha ao gravar auditoria/ledger | Rollback integral |
| PRODFLOW-14 | Consumo dos 20 iniciais | Novos compartilhamentos bloqueados |
| PRODFLOW-15 | Saldo não quitado | Parcela restante não liberada |
| PRODFLOW-16 | Quitação de pedido adicional | Só libera o snapshot adicional correspondente |
| PRODFLOW-17 | Usuário sem capability altera estado interno | Negado |
| PRODFLOW-18 | Publicação de recurso não implementado/testado | Bloqueada |
| PRODFLOW-19 | Registro de entrega sem revisão/canal | Rejeitado ou marcado incompleto |
| PRODFLOW-20 | Cancelamento/reembolso com política pendente | Nenhum ajuste automático de quota |

Os testes 01..20 são requisitos novos propostos, não evidência de que o fluxo já funciona. D-02..D-10 e demais gates permanecem aplicáveis.


## Testes adicionais — Central de Projetos por Cliente (22/12/2026)

Os cenários abaixo foram propostos em `docs/CENTRAL_CLIENT_PROJECTS_SPEC.md`. Todos estão pendentes de implementação e execução em ambiente local descartável. Não integram os resultados históricos nem os grupos de testes anteriores.

| ID | Cenário | Resultado esperado |
|---|---|---|
| CP-01 | Mesmo cliente possui dois eventos | Briefing, arquivos, tarefas e versões permanecem separados |
| CP-02 | Dois contratantes no mesmo tenant | Nenhum contratante acessa o projeto do outro |
| CP-03 | Equipe de tenant diferente consulta projeto | Acesso negado |
| CP-04 | Cliente tenta alterar tenant/event/order no payload | Servidor ignora/rejeita escopo forjado |
| CP-05 | Upload sem registro autorizado em `media_assets` | Objeto não fica acessível |
| CP-06 | Nova versão de artefato é criada | Versão anterior permanece íntegra e identificável |
| CP-07 | Arquivo muda após aprovação | Aprovação antiga não vale para o novo digest |
| CP-08 | Comentário interno é consultado no portal | Nunca aparece para contratante |
| CP-09 | Tarefa genérica é concluída | Não altera QA, pagamento, quota ou entrega |
| CP-10 | Entrega sem referência de versão | Não é registrada como entrega concluída |
| CP-11 | Retry de criação de briefing/revisão/entrega | Não duplica registros |
| CP-12 | Template central é atualizado | Projetos já iniciados preservam a versão aplicada |
| CP-13 | Material pertence a outro evento do mesmo cliente | Não pode ser anexado/visualizado sem vínculo autorizado |
| CP-14 | Cliente tenta consultar auditoria interna/financeiro bruto | Acesso negado |
| CP-15 | Dado de briefing não foi fornecido | Campo permanece pendente, sem preenchimento presumido |

Esses 15 cenários são critérios propostos, não evidência de execução ou aprovação. A implementação depende de fechamento do escopo pedido–evento–cliente, Storage privado, modelo de acesso do contratante e decisões aplicáveis.


## Testes adicionais — modelo integrado da Central (22/12/2026)

Os cenários CPINT-01..18 estão definidos em `docs/CENTRAL_CLIENT_PROJECTS_INTEGRATED_DATA_MODEL.md`. Todos estão pendentes de implementação e execução local; não representam resultados de QA.

Cobrem integridade pedido–evento–cliente, pedido genérico inelegível para portal, imutabilidade de escopo após confirmação, múltiplos pedidos por evento, isolamento de briefing, tarefas gerais versus contratuais, integridade de revisão/asset, aprovação vinculada à versão, comentários internos, entrega com versão exata, idempotência, retenção sem cascade destrutivo, vínculo ativo do contratante, Storage privado e separação entre tarefa, QA, quota, pagamento e entrega.


## Integridade pedido–evento–cliente — testes aprovados como requisito (22/12/2026)

As regras de negócio correspondentes foram aprovadas e registradas em `docs/PAINEL_CLIENTE_ORDER_EVENT_CLIENT_INTEGRITY.md`. Os testes abaixo passam a ser critérios obrigatórios para a migration futura. **Ainda não foram implementados nem executados.**

| ID | Cenário | Resultado esperado |
|---|---|---|
| OEC-01 | Pedido do cliente A vinculado ao evento do cliente A | Inserção aceita |
| OEC-02 | Pedido do cliente A vinculado ao evento do cliente B, no mesmo tenant | Inserção rejeitada pela FK composta |
| OEC-03 | Pedido vinculado a evento cujo `client_id` é NULL | Inserção rejeitada |
| OEC-04 | Pedido sem `event_id` em fluxo comercial genérico | Inserção aceita |
| OEC-05 | Pedido sem evento tenta provisionar quota/portal | Operação rejeitada |
| OEC-06 | Pedido em `draft` troca para outro cliente/evento coerentes | Atualização aceita |
| OEC-07 | Pedido em `draft` troca para cliente/evento divergentes | Atualização rejeitada |
| OEC-08 | Pedido sai de `draft` e tenta alterar `client_id` | Atualização rejeitada |
| OEC-09 | Pedido sai de `draft` e tenta alterar `event_id` | Atualização rejeitada |
| OEC-10 | Pedido sai de `draft` e tenta alterar `tenant_id` | Atualização rejeitada |
| OEC-11 | Correção administrativa excepcional sem autorização/capability | Negada |
| OEC-12 | Correção excepcional autorizada, com motivo e auditoria | Somente pelo fluxo específico aprovado; histórico preservado |
| OEC-13 | Evento de outro tenant associado ao pedido | Rejeição mantida pelas FKs tenant-scoped |
| OEC-14 | Divergência preexistente detectada antes da constraint | Migration interrompe/é bloqueada; nenhuma correção automática |

Os cenários OEC-11 e OEC-12 dependem da definição e aprovação do fluxo administrativo e da capability correspondente; não autorizam criar grants ou bypass genérico nesta etapa. OEC-14 exige consulta de diagnóstico antes da migration em qualquer ambiente com dados. Dados conflitantes devem ser apresentados para decisão humana.
