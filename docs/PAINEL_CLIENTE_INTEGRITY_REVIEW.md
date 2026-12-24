# Revisão de integridade — Painel do Cliente

**Data:** 22/12/2026  
**Branch:** `feature/painel-cliente-mvp`  
**Status:** revisão documental; não é SQL nem migration executável.  
**Escopo:** integridade referencial, unicidade, ledger, eventos financeiros, concorrência e autorização.

Esta revisão cruza o modelo físico, a análise de lacunas do schema, o desenho transacional e a matriz de permissões. Os itens abaixo são gates para a migration; não significam que as estruturas já existam.

## 1. Achados e ações necessárias

### INT-01 — Consistência obrigatória entre pedido e evento

**Risco:** uma FK isolada de `(tenant_id, order_id)` e outra de `(tenant_id, event_id)` prova que ambos pertencem ao mesmo tenant, mas não prova que o pedido aponta exatamente para aquele evento.

**Fechamento necessário:**
- Criar/confirmar uma chave única referenciável em `orders(tenant_id, id, event_id)`, depois de verificar nulabilidade e duplicidades.
- Nas tabelas filhas que carregam pedido e evento, usar FK composta para o trio, não apenas duas FKs independentes.
- Exigir `orders.event_id IS NOT NULL` no provisionamento de snapshot/acesso/quota.
- Testar tentativa de associar pedido A ao evento B do mesmo tenant: deve falhar.

**Estado:** requisito identificado; validação SQL e migration pendentes.

### INT-02 — Vínculo de acesso do contratante e histórico

**Risco:** “unicidade do vínculo ativo” não pode ser implementada como unicidade simples de usuário/pedido/evento se for necessário preservar vínculos revogados e permitir novo provisionamento auditável.

**Fechamento necessário:**
- Definir se reativação atualiza a linha existente ou cria novo vínculo/histórico (relacionado a D-06 e à política de ciclo de vida).
- Se histórico ficar na mesma tabela, avaliar índice único parcial para um único vínculo ativo por usuário/pedido/evento.
- Se houver tabela de histórico separada, definir qual registro é a autorização corrente.
- Garantir que suspensão/revogação retire acesso imediatamente, sem apagar a trilha.

**Estado:** depende de decisão de ciclo de vida; não escolher implicitamente.

### INT-03 — Cortesia única de +20 por evento

**Risco:** unicidade de `source_key` no ledger impede repetir a mesma chave, mas, sozinha, não impede que dois pedidos usem chaves diferentes para conceder o brinde duas vezes.

**Fechamento necessário:**
- Garantir no snapshot contratual que no máximo um pedido por evento tenha `welcome_gift_quantity = 20`; todos os adicionais devem ter zero.
- Aplicar constraint/índice apropriado para a elegibilidade única por evento, considerando o desenho final do snapshot.
- Fazer provisionamento e concessão inicial sob lock da conta estável do evento.
- Testar dois provisionamentos concorrentes para o mesmo evento: somente um pode registrar a cortesia.

**Estado:** regra comercial aprovada; constraint concreta ainda precisa ser projetada e testada.

### INT-04 — Semântica do ledger e compensações

**Risco original:** o modelo misturava concessão, consumo, compensação e estorno, com referência polimórfica e sem unicidade suficiente.

**Fechamento técnico proposto:**
- `invite_quota_ledger` registra somente concessões efetivamente liberadas, com origem contratual tipada; não contém consumo, `refund` ou ajuste genérico.
- `invite_delivery_events` registra geração/reuso/revogação do link; a primeira geração `link_generated` consome uma unidade indivisível por convidado/grupo/evento.
- `invite_consumption_compensation_events` registra compensação/reversão fora do ledger de concessões, com FK tipada para o consumo original, `quantity = 1`, ator, motivo, timestamp, idempotência e correlação.
- Índice único parcial impede compensar duas vezes a mesma origem; outro impede reverter duas vezes a mesma compensação.
- “Compensação parcial” significa selecionar alguns convites dentre vários consumos, não fracionar a unidade de um convite individual/familiar.
- Compensação/reversão são eventos append-only e não alteram o consumo original nem aumentam `released_total`; a projeção de consumo líquido é reconciliável e nunca negativa.
- Compra adicional/aditivo continua sendo novo snapshot e fluxo financeiro próprio, nunca compensação.

**Estado:** INT-04 está **tecnicamente especificado em documentação**, sujeito à validação contra o schema real e a testes locais. D-03/D-04 e governança de capability continuam bloqueando qualquer implementação/ativação de compensação. Não houve migration nem alteração de banco.


**Compatibilidade com o schema versionado — inspeção documental das migrations:**
- `guests` já possui `UNIQUE (tenant_id, event_id, id)` e `party_size > 0`; isso permite FK composta para o histórico de geração e confirma que o tamanho do grupo é atributo de pessoas, não de unidades de quota.
- `invite_delivery_events` e `invite_consumption_compensation_events` ainda não existem nas migrations versionadas. São entidades propostas, não tabelas ativas.
- A nova tabela `invite_delivery_events` deve declarar `UNIQUE (tenant_id, event_id, id)` e índice único parcial para a primeira operação `link_generated`; a tabela de compensação deve declarar a mesma chave composta para permitir FKs tipadas e escopo consistente.
- `orders` tem `UNIQUE (tenant_id, id)`; a migration de integridade existente acrescenta `UNIQUE (tenant_id, id, client_id)`, não `(tenant_id, id, event_id)`. Portanto, o vínculo composto de snapshot pedido/evento continua sendo gate INT-01 separado e não deve ser presumido resolvido por INT-04.
- Esta inspeção é do código SQL versionado. Não comprova aplicação em banco remoto nem cria um projeto Supabase para a CELEBRAH.

### INT-05 — Idempotência de eventos financeiros

**Risco:** uma chave idempotente única por pedido e marco pode impedir duplicação do mesmo estágio, mas precisa cobrir correções, múltiplas parcelas e referências a eventos anteriores sem sobrescrever a história.

**Fechamento necessário:**
- Definir se o produto aceita um único sinal e uma única quitação final por pedido ou múltiplos recebimentos parciais.
- Definir constraint única exata para a chave idempotente e para o estágio de pagamento.
- Exigir ator interno com capability financeira específica; nunca inferir autorização de `owner/admin/operator`.
- Vincular cada concessão liberada ao evento financeiro e snapshot que a justificam.
- Não usar apenas `orders.status='paid'` como prova de quitação.

**Estado:** regras de liberação por pedido aprovadas; granularidade de recebimentos e governança interna ainda precisam de fechamento.

### INT-06 — Conta agregadora e projeções reconciliáveis

**Risco:** `contracted_total`, `released_total`, `consumed_total` e `available_to_send` são projeções, não fontes independentes de verdade. Atualizações fora de transação podem divergir do ledger.

**Fechamento necessário:**
- Definir quais projeções serão colunas materializadas e quais serão calculadas em consulta.
- Se materializadas, atualizar somente por rotinas transacionais e incluir procedimento de reconciliação contra snapshots, ledger e eventos aprovados.
- Manter uma linha por `tenant_id + event_id` como lock estável.
- Definir e documentar uma única ordem de locks para todas as rotinas.
- Testar concorrência de liberação inicial, quitação, adicional e consumo quando este for aprovado.

**Estado:** conta estável e lock são diretrizes do desenho; projeções finais ainda não fechadas.

### INT-07 — Primeiro consumo único e idempotência de compartilhamento

**Risco:** unicidade genérica de `idempotency_key` impede repetição da mesma requisição, mas não necessariamente dois pedidos diferentes de consumo inicial para o mesmo convidado.

**Fechamento necessário:**
- D-02 foi aprovada em 23/12/2026: criar constraint que garanta no máximo uma geração/consumo inicial válido por convidado/evento, além da idempotência por requisição.
- Definir o ciclo de vida do consumo e sua relação com reenvio, revogação e estorno antes de criar índices parciais.
- Bloquear a conta do evento antes de calcular saldo e gravar o evento.
- Não implementar/ativar geração/consumo do link antes de revisão técnica e autorização específica; reenvio do mesmo link válido não consome novamente. Novo link após revogação depende de D-03/D-04/D-05.

**Estado:** D-02 aprovada comercialmente; implementação bloqueada por revisão técnica/autorização. D-05 também afeta emissão de novo link após revogação.

### INT-08 — Grants e RLS por evento

**Risco:** policies atuais baseadas em membership do tenant não são autorização segura do contratante. Uma policy ampla para `authenticated` pode expor registros de outros eventos.

**Fechamento necessário:**
- Definir policies específicas para cada tabela nova e para as tabelas existentes que o portal precisará consultar.
- Testar usuário sem vínculo, vínculo suspenso, vínculo revogado, usuário de outro evento do mesmo tenant e usuário de outro tenant.
- Revogar grants padrão desnecessários; negar escrita direta do cliente em ledger, pagamentos, conta de quota e eventos append-only.
- Funções administrativas exigem capabilities explícitas e validação server-side.
- Não conceder EXECUTE a `PUBLIC`; funções privilegiadas devem ficar em schema privado e passar por revisão de segurança.

**Estado:** matriz conceitual documentada; SQL de grants/policies e testes ainda pendentes.

## 2. Decisões comerciais e de governança que continuam bloqueando código

- **D-02:** aprovada em 23/12/2026; primeira geração do link pelo servidor consome uma unidade. Implementação sujeita a revisão técnica/autorização.
- **D-03:** se revogação devolve quota; bloqueia política de compensação.
- **D-04:** quem pode corrigir quota; bloqueia capability e rotina de ajuste.
- **D-05:** se convite revogado pode ser reativado; bloqueia reenvio/reativação.
- **D-06:** canal e fluxo seguro do primeiro acesso; bloqueia provisionamento/Auth real.
- **Governança interna:** catálogo, atribuição e auditoria das capabilities financeiras, de quota e provisionamento ainda precisam de aprovação.
- **Cancelamento/reembolso:** efeito sobre snapshots, saldo liberado e ledger ainda não definido.

D-01 permanece aprovada: 100 convites contratados +20 de brinde único na contratação inicial; 20 liberados quando convite e painel estiverem prontos; após consumo dos 20, a equipe confirma administrativamente a quitação e libera os 100 restantes; adicionais só liberam a quantidade do próprio pedido após quitação própria.

## 3. Sequência segura para a próxima fase

1. Confirmar as constraints reais das migrations existentes e a chave candidata de `orders(tenant_id, id, event_id)`.
2. Fechar o modelo dos snapshots contratuais e da unicidade do brinde por evento.
3. Resolver o ciclo de vida de `event_client_access` sem apagar histórico.
4. Validar o desenho técnico INT-04 (ledger de concessões, histórico de consumo e compensação tipada) contra o schema real; manter execução de compensação bloqueada até D-03/D-04.
5. Produzir matriz tabela-a-tabela de grants/RLS e testes negativos cross-event/cross-tenant.
6. Obter checkout local, Supabase CLI e Docker; se algum faltar, parar antes da migration.
7. Criar migration somente via Supabase CLI em banco local descartável e adicionar testes pgTAP de integridade, grants, RLS e concorrência.

## 4. Limites de execução

- Este documento é auditoria e lista de gates; não cria nem altera schema.
- Nenhuma migration foi criada ou aplicada.
- Nenhum banco remoto, Auth, Storage, deploy, publicação ou configuração paga foi alterado.
- A PR permanece draft e não deve ser mesclada sem autorização explícita.

## 5. Harmonização D-05 e fechamento adicional do ledger — 22/12/2026

A proposta D-05 atual refere-se à reativação de **convite revogado**. Trechos que mencionam “reativação de acesso” não devem ser usados para inferir autorização sobre `event_client_access`. A revogação do convite, a revogação do vínculo do contratante e a reativação de cada um precisam permanecer separadas.

O desenho técnico INT-04 foi especificado no documento `PAINEL_CLIENTE_LEDGER_COMPENSATION_IDEMPOTENCY_REVIEW.md`: concessão, consumo e compensação ficam em domínios separados; compensação é unitária, tipada, append-only e não duplicável. A validação no schema real e os testes locais continuam pendentes; D-03/D-04 bloqueiam sua ativação. O documento `docs/PAINEL_CLIENTE_D02_D05_TECHNICAL_GATES_AND_TEST_MATRIX.md` registra os invariantes e casos de QA propostos.

**Estado:** INT-04 está tecnicamente especificado em documentação; validação no schema real e testes locais pendentes; D-03/D-04/D-05 permanecem pendentes; nenhum SQL/migration foi criado.
