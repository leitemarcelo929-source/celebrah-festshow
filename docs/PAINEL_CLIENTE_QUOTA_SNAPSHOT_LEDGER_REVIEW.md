# Revisão de consistência — snapshots, brinde e ledger de quota

**Data:** 22/12/2026  
**Branch:** `feature/painel-cliente-mvp`  
**Status:** revisão documental; não é migration e não autoriza alteração do Supabase remoto.

## 1. Escopo

Revisão cruzada de:
- `PAINEL_CLIENTE_PHYSICAL_DATA_MODEL.md`
- `PAINEL_CLIENTE_PAYMENT_QUOTA_TRANSACTION_DESIGN.md`
- `PAINEL_CLIENTE_SCHEMA_GAP_ANALYSIS.md`
- `PAINEL_CLIENTE_DECISION_REGISTER.md`
- `PAINEL_CLIENTE_ORDER_EVENT_CLIENT_INTEGRITY.md`

Objetivo: verificar se a contratação por pedido, o brinde único por evento, as liberações faseadas e a trilha contábil podem ser implementados sem duplicar ou liberar quota indevida.

## 2. Conclusões

O desenho conceitual está alinhado às regras comerciais aprovadas: 100 convites contratados +20 de cortesia uma única vez por evento; os 20 são liberados após convite e painel prontos; os 100 restantes do pedido inicial somente após quitação administrativa e consumo dos 20, conforme D-01; cada pedido adicional libera apenas sua própria quantidade após quitação própria e não recebe novo brinde.

Antes de transformar o desenho em migration, faltam garantias explícitas em constraints e relacionamentos.

## 3. Achados e correções necessárias

### QTA-01 — Unicidade do brinde no snapshot (alta)

A unicidade `(tenant_id, event_id, source_key)` no ledger protege a concessão de origem `initial-20`, mas não impede, por si só, dois registros em `invite_quota_contracts` com `welcome_gift_quantity = 20` para o mesmo evento.

**Correção proposta:**
- `CHECK (welcome_gift_quantity IN (0, 20))`;
- índice único parcial por `(tenant_id, event_id)` para snapshots com `welcome_gift_quantity = 20`;
- unicidade de um snapshot por pedido/evento: `UNIQUE (tenant_id, order_id, event_id)`;
- validar no servidor que o snapshot de brinde pertence à contratação inicial elegível, e que pedidos adicionais têm brinde zero;
- manter a chave idempotente do ledger como segunda barreira, independente da unicidade do snapshot.

A constraint parcial impede dois snapshots com brinde no mesmo evento mesmo sob chamadas concorrentes. A validação transacional continua necessária para verificar se aquele pedido é realmente o pedido inicial elegível.

### QTA-02 — Snapshot precisa identificar a natureza do pedido (alta)

Os campos base/brinde/adicional e o total são necessários, mas a regra de elegibilidade fica mais clara se o snapshot registrar também um tipo explícito, como `initial` ou `additional`, e a versão da regra comercial aplicada.

**Correção proposta:**
- registrar `contract_kind` e `commercial_rule_version`;
- validar coerência entre tipo e quantidades;
- para contratação inicial padrão, representar 100 base +20 brinde;
- para adicional, representar base zero, brinde zero e somente a quantidade adicional efetivamente contratada;
- impedir que o texto livre de `order_items.item_name_snapshot` seja usado como fonte de quantidade.

Os nomes e checks finais devem ser compatibilizados com os pedidos reais e com as regras comerciais versionadas antes do SQL.

### QTA-03 — Concessão deve apontar para snapshot tipado (alta)

O modelo diz que cada lançamento do ledger mantém referência ao snapshot, mas `reference_id` é opcional e genérico. Isso não garante que uma concessão normal tenha origem contratual verificável.

**Correção proposta:**
- adicionar `quota_contract_id NOT NULL` nas concessões que liberam quantidade contratada;
- FK composta que valide tenant, evento e snapshot/pedido;
- separar compensação de concessão: se D-03/D-04 autorizarem, a compensação aponta para o evento original `link_generated`, em entidade append-only própria, com motivo e capability verificados;
- não usar um único campo polimórfico para representar snapshot, pedido, lançamento e evento financeiro sem tipo e FK verificável.

A tranche inicial de 20 deve apontar para o snapshot inicial. A liberação dos 100 restantes deve apontar para o mesmo snapshot. Cada adicional deve apontar somente para seu próprio snapshot.

### QTA-04 — Pagamento precisa ser reconciliável com o pedido e sua quota (alta)

O registro financeiro é proposto por pedido, mas o vínculo explícito com o snapshot e o estágio liberado precisa ser preservado na operação transacional.

**Correção proposta:**
- evento financeiro deve referenciar o pedido e validar tenant/evento;
- a função de quitação deve localizar o snapshot imutável daquele pedido;
- uma confirmação do pedido inicial libera somente o saldo ainda não liberado daquele snapshot;
- uma confirmação de adicional libera somente a quantidade do snapshot adicional correspondente;
- a conta agregada do evento nunca deve servir como autorização para liberar pedidos diferentes;
- idempotência por pedido e marco financeiro, com rejeição de reutilização da chave quando o conteúdo divergir.

Não tratar `orders.status = 'paid'` isoladamente como prova suficiente de quitação.

### QTA-05 — Projeções e ledger precisam de reconciliação formal (média)

A conta por evento é corretamente proposta como ponto estável de lock, enquanto o ledger é fonte contábil de concessões. Falta transformar a reconciliação em invariantes testáveis.

**Invariantes obrigatórios:**
1. `released_total = SUM(invite_quota_ledger grants)`; compensação/reversão nunca altera concessões liberadas.
2. Nenhuma liberação de pedido pode exceder a quantidade elegível ainda não liberada do snapshot.
3. A soma das liberações de todos os pedidos não pode exceder a soma dos snapshots válidos do evento.
4. O brinde de 20 pode existir uma única vez por evento e só pode ser liberado uma vez.
5. Uma quitação não libera snapshots de outros pedidos.
6. A conta de quota é bloqueada antes de qualquer operação concorrente que conceda ou consuma saldo.
7. Falha em qualquer etapa reverte evento financeiro, lançamento, projeção e auditoria na mesma transação.
8. Repetição idempotente equivalente retorna o resultado anterior sem novo lançamento.
9. `net_consumed_total = COUNT(valid link_generated) - COUNT(valid compensation) + COUNT(valid compensation_reversal)`, com cada evento representando uma unidade indivisível e referências únicas.
10. `available_to_send = released_total - net_consumed_total`; o resultado nunca pode ser negativo.

Consumo deve continuar em histórico próprio de operações de compartilhamento, sem misturar concessões e consumos na mesma semântica de ledger.

### QTA-06 — Compensação e estorno continuam bloqueados (decisão pendente)

Não implementar devolução automática de cota em revogação, reenvio ou estorno enquanto D-03/D-04/D-05 não estiverem aprovadas. Preservar o consumo original e, se houver autorização comercial/técnica, registrar compensação/reversão em `invite_consumption_compensation_events`, fora do ledger de concessões.

## 4. Matriz mínima de testes antes da migration

| Caso | Resultado esperado |
|---|---|
| Dois snapshots iniciais com brinde no mesmo evento | segundo rejeitado pela constraint |
| Dois snapshots para o mesmo pedido/evento | segundo rejeitado |
| Snapshot adicional com brinde 20 | rejeitado |
| Snapshot inicial com composição incompatível | rejeitado |
| Concessão inicial sem snapshot | rejeitada |
| Concessão de pedido A usando snapshot do pedido B | rejeitada |
| Quitação do pedido inicial | libera somente saldo pendente do snapshot inicial |
| Quitação de adicional A | libera somente adicional A |
| Quitação repetida com mesma chave e mesmo conteúdo | idempotente, sem crédito duplicado |
| Mesma chave com conteúdo divergente | conflito de idempotência |
| Duas chamadas concorrentes tentando conceder brinde | somente uma concessão |
| Soma liberada acima do contratado | rejeitada |
| Falha ao gravar auditoria | transação inteira revertida |
| Pedido sem evento | não pode gerar snapshot nem quota de evento |
| Evento de outro cliente no mesmo tenant | associação rejeitada pela integridade pedido/evento/cliente |

## 5. Decisões comerciais que permanecem bloqueadoras

- D-02: resolvida em 23/12/2026 — a primeira geração do link pelo servidor consome uma unidade por convidado/grupo; reuso do mesmo link válido não consome novamente.
- D-03/D-04: revogação, estorno e compensação de quota.
- D-05: reativação e semântica de reenvio.
- D-06: Auth, onboarding e provisionamento real.
- Capabilities internas específicas para confirmação financeira e ajustes ainda precisam de governança aprovada.

Essas pendências não impedem documentar o modelo nem preparar testes de integridade; impedem ativar os fluxos comerciais correspondentes.

## 6. Próximo gate técnico

Antes de criar migration:
1. incorporar as constraints e FKs propostas neste documento ao modelo físico;
2. consolidar os nomes e a cardinalidade das tabelas de snapshot, pagamento, conta e ledger;
3. aplicar D-02 aprovada na especificação técnica do consumo; fechar D-03/D-04/D-05 que bloqueiam compensação e reativação;
4. obter checkout local e ambiente Supabase CLI + Docker;
5. gerar migration somente pela Supabase CLI em banco local descartável;
6. executar pgTAP, testes negativos, idempotência e concorrência;
7. manter Supabase remoto, Auth remoto, deploy, publicação e merge sem alterações até autorização explícita.

## 7. Limites desta revisão

Esta revisão é documental. Não criou SQL ou migration, não alterou tabelas, policies, grants, dados ou configurações do Supabase remoto, não publicou o portal e não mesclou PR.
