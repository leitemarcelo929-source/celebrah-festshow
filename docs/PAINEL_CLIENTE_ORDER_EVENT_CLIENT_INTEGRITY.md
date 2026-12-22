# Integridade entre pedido, cliente e evento — proposta técnica

**Status:** proposta documental para revisão; não aprovada como migration.  
**Branch:** `feature/painel-cliente-mvp`  
**Base:** migrations atuais do núcleo, em especial `20261128150000_initial_core.sql` e `20261128190000_guard_order_items.sql`.  
**Sem alteração de banco:** nenhum SQL foi aplicado, nenhum dado remoto foi consultado ou modificado.

## 1. Problema confirmado

O schema atual possui:

- `events(tenant_id, client_id)` → FK composta para `clients(tenant_id, id)`; `events.client_id` aceita NULL.
- `orders(tenant_id, client_id)` → FK composta para `clients(tenant_id, id)`.
- `orders(tenant_id, event_id)` → FK composta para `events(tenant_id, id)`; `orders.event_id` aceita NULL.
- `orders(tenant_id, id)` é UNIQUE.
- Não existe constraint que compare `orders.client_id` com `events.client_id`.

Portanto, o banco impede misturar tenants, mas ainda permite que um pedido do cliente A seja associado a um evento do cliente B dentro do mesmo tenant. Também permite pedido sem evento. O segundo caso pode continuar válido para vendas que não dependam do Painel do Cliente, mas nunca pode ser provisionado como pedido de quota por evento.

## 2. Integridade pedido ↔ evento ↔ cliente

### Proposta preferencial para pedido vinculado a evento

Adicionar uma chave candidata em `events`:

```sql
UNIQUE (tenant_id, id, client_id)
```

E uma FK composta em `orders`:

```sql
FOREIGN KEY (tenant_id, event_id, client_id)
REFERENCES events (tenant_id, id, client_id)
```

A FK existente `(tenant_id, event_id) → events(tenant_id,id)` pode ser mantida ou substituída após análise de redundância e comportamento de migração.

**Efeito esperado:** para pedidos com `event_id` preenchido, o evento precisa pertencer ao mesmo tenant e ao mesmo `client_id` do pedido. Como `orders.client_id` é NOT NULL, a FK composta também exige que o evento relacionado tenha `client_id` correspondente não nulo. Pedidos sem evento continuam possíveis porque `event_id` é NULL e a FK composta, no comportamento padrão MATCH SIMPLE, não é aplicada nessa linha.

### Alternativa

Uma trigger de validação em `orders` pode comparar cliente e evento, mas é mais código próprio, exige cuidado com concorrência e mudanças futuras em `events.client_id`. Preferir FK declarativa se a regra comercial for: todo evento associado a pedido deve ter contratante definido.

### Regra de imutabilidade

A trigger atual `guard_order_lifecycle()` impede que pedido que saiu de draft volte a draft, mas não congela `client_id` e `event_id`. Proposta: depois que o pedido sair de `draft`, impedir alteração de `tenant_id`, `client_id` ou `event_id`. Se for necessário corrigir associação após isso, exigir fluxo administrativo auditado e explícito, não UPDATE comum.

Durante `draft`, a troca de associação pode ser permitida, desde que a FK composta valide o estado final. Deve ser confirmado se a regra comercial permite essa edição.

## 3. Integridade do snapshot de quota ↔ pedido/evento

O futuro `invite_quota_contracts` deve ter `tenant_id`, `order_id` e `event_id` NOT NULL. A tabela não deve aceitar um pedido sem evento.

Adicionar chave candidata em `orders`:

```sql
UNIQUE (tenant_id, id, event_id)
```

E FK do snapshot:

```sql
FOREIGN KEY (tenant_id, order_id, event_id)
REFERENCES orders (tenant_id, id, event_id)
```

Isso exige que o trio do snapshot corresponda exatamente ao trio do pedido. A chave composta é necessária mesmo que `orders(tenant_id,id)` já seja única: a unicidade de duas colunas não permite que a FK valide a terceira.

A unicidade de snapshot deve ser definida conforme a decisão de negócio: se for exatamente uma versão vigente por pedido, usar UNIQUE em `(tenant_id, order_id)` e histórico separado/versionado para aditivos; se houver revisões imutáveis na mesma tabela, usar número de revisão e uma regra clara para identificar a versão ativa. Não permitir múltiplos snapshots concorrentes tratados como vigentes.

## 4. Pré-condições e compatibilidade

Antes de qualquer migration em ambiente com dados:

1. Identificar pedidos com `event_id` preenchido cujo evento não tenha o mesmo `client_id`.
2. Identificar eventos com `client_id IS NULL` que estejam associados a pedidos.
3. Identificar pedidos sem evento; classificá-los como não elegíveis para quota até associação comercial válida.
4. Corrigir divergências por decisão humana/documentada; não escolher automaticamente qual cliente é o correto.
5. Verificar duplicidades que impeçam novas constraints.
6. Aplicar primeiro em banco local descartável com cópia sintética representativa; só depois avaliar ambiente dedicado e autorização separada.

Não executar UPDATE de correção automática nem inventar associação de cliente/evento.

## 5. Testes pgTAP necessários

### Devem passar

- Criar dois clientes distintos no mesmo tenant e eventos correspondentes.
- Criar pedido do cliente A vinculado ao evento do cliente A.
- Criar pedido sem evento, mantendo a possibilidade do fluxo comercial genérico.
- Criar snapshot de quota com o mesmo tenant, pedido e evento do pedido.
- Criar pedido e evento de tenants diferentes deve continuar sendo rejeitado pelas FKs existentes.

### Devem falhar

- Pedido do cliente A vinculado a evento do cliente B no mesmo tenant.
- Pedido vinculado a evento sem cliente definido, caso a FK composta seja adotada.
- Snapshot com `order_id` de um pedido e `event_id` de outro.
- Snapshot com tenant divergente do pedido.
- Snapshot com `event_id IS NULL`.
- Alteração de `client_id` ou `event_id` de pedido já confirmado/fora de draft.
- Provisionamento de quota para pedido sem evento.
- Provisionamento duplicado de snapshot vigente para o mesmo pedido.
- Tentativa de alterar associação por usuário sem capability interna apropriada.

Adicionar testes de concorrência para provisionamento duplicado e revisão de snapshot, além dos testes negativos de RLS já previstos.

## 6. Decisões ainda necessárias

A proposta depende de confirmação técnica/comercial para:

- Confirmar que todo pedido associado a evento deve obrigatoriamente ter evento com `client_id` preenchido.
- Confirmar se a associação cliente/evento pode mudar enquanto o pedido está em draft.
- Definir como aditivos comerciais revisam o snapshot: nova revisão imutável ou novo pedido/adicional.
- Definir se pedidos genéricos sem evento são permitidos fora do Painel do Cliente (a proposta preserva essa possibilidade).

Essas decisões não alteram D-01 nem liberam D-02 a D-06.

## 7. Recomendação

Adotar FK composta declarativa para pedido-evento-cliente e FK composta para snapshot-pedido-evento; manter pedido sem evento somente para fluxos que não provisionem o portal; congelar a associação depois que o pedido sair de draft; e validar todos os casos em pgTAP antes de criar a migration.

**Conclusão:** esta proposta fecha o risco de associar um pedido a evento de outro cliente sem introduzir uma trigger de integridade mais complexa. Ainda depende da confirmação das regras de evento sem contratante e de edição de pedido em draft. Nenhuma migration deve ser criada até a revisão em ambiente local seguro.


## 8. Decisão técnica aprovada — 22/12/2026

As quatro regras abaixo foram aprovadas pelo responsável da CELEBRAH para orientar a implementação:

1. **Pedido vinculado a evento:** o evento deve ter um cliente definido e esse cliente deve ser exatamente o mesmo cliente do pedido.
2. **Pedido sem evento:** continua permitido para fluxos comerciais genéricos que não utilizem o Painel do Cliente. Esses pedidos não podem receber quota nem provisionamento do portal.
3. **Pedido em draft:** a associação entre cliente e evento pode ser corrigida enquanto o pedido permanecer em `draft`, desde que o estado final satisfaça as FKs e constraints.
4. **Pedido fora de draft:** `tenant_id`, `client_id` e `event_id` ficam imutáveis por operações comuns. Correção excepcional exige fluxo administrativo explícito, autorizado e auditado; não será feita por UPDATE comum.

### Consequências para a implementação

- Adotar FK composta declarativa para validar `orders(tenant_id, event_id, client_id)` contra `events(tenant_id, id, client_id)`.
- Preservar a possibilidade de `event_id IS NULL` para pedidos genéricos, sem elegibilidade automática ao portal.
- Adicionar proteção de imutabilidade à trigger de ciclo de vida de pedidos, sem enfraquecer as regras atuais.
- Testar inserções e alterações válidas/inválidas, inclusive transições de `draft` para estados confirmados.
- Fazer pré-verificação de dados antes de adicionar constraints em qualquer banco com dados. Divergências devem ser apresentadas para decisão humana; não executar correção automática.

**Limite de execução:** decisão aprovada não equivale a migration aplicada. A migration e os testes correspondentes ainda dependem de checkout executável com Supabase CLI e Docker em ambiente local descartável. Nenhum banco remoto foi consultado ou alterado; nenhuma migration foi criada ou aplicada nesta etapa.
