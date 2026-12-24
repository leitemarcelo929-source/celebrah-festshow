# Proposta de modelo físico — Painel do Cliente (v0.1)

**Status:** proposta para revisão; não é migration executável.  
**Branch:** `feature/painel-cliente-mvp`  
**Base:** schema core e migrations complementares revisados.  
**Regra de segurança:** não conceder ao contratante membership no tenant. O acesso do cliente deve ser separado do acesso da equipe CELEBRAH.

## 1. Decisões de modelagem

1. Reutilizar `tenants`, `clients`, `events`, `orders` e `guests`; não duplicar essas entidades.
2. O vínculo do contratante é por pedido/evento, com `auth.users.id`, e não por tenant.
3. A fonte de verdade do saldo é um ledger de concessões e ajustes; não um número editável no navegador.
4. A fonte de verdade do consumo é um histórico append-only de operações; o estado atual do convidado pode ser uma projeção controlada.
5. **D-02 aprovada em 23/12/2026:** a primeira geração do link pelo servidor consome uma unidade por convidado/grupo; `guests.party_size` conta pessoas, não convites. Abrir, consultar, copiar ou reutilizar o mesmo link válido não gera novo consumo. A aprovação comercial não substitui revisão técnica nem autorização de implementação.
6. Operações de consumo e ajustes são feitas por funções server-side autorizadas. O cliente não recebe INSERT/UPDATE/DELETE direto nas tabelas de ledger.
7. O marco comercial da liberação faseada está aprovado e descrito na seção 1B. O significado operacional de “enviado” e as demais decisões listadas na seção 11 ainda exigem fechamento antes da migration.

## 1A. Tabela proposta: `event_client_access`

Vincula uma identidade autenticada ao pedido e ao evento que ela pode administrar.

| Campo | Tipo proposto | Regra |
|---|---|---|
| `id` | uuid PK | gerado no banco |
| `tenant_id` | uuid NOT NULL | tenant dono dos dados |
| `order_id` | uuid NOT NULL | pedido que autoriza o painel |
| `event_id` | uuid NOT NULL | evento exato do painel |
| `user_id` | uuid NOT NULL | referência a `auth.users(id)` |
| `status` | text/enum | `active`, `suspended`, `revoked` |
| `provisioned_by` | uuid nullable | usuário interno responsável |
| `created_at`, `updated_at` | timestamptz | auditoria temporal |

**Constraints e índices:**
- FK composta `(tenant_id, order_id)` para `orders(tenant_id, id)`.
- FK composta `(tenant_id, event_id)` para `events(tenant_id, id)`.
- FK `user_id` para `auth.users(id)`.
- Constraint/trigger que valide que `orders.event_id = event_id` e que o pedido/evento pertencem ao mesmo tenant.
- Unicidade para evitar duplicar o mesmo vínculo ativo do usuário ao mesmo pedido/evento; decidir se reativação atualiza a linha ou cria histórico separado.
- Índices por `user_id, status` e por `tenant_id, event_id`.

**Autorização:** políticas de leitura devem exigir `auth.uid() = user_id` e status ativo. Toda consulta/mutação ainda valida o vínculo dentro do banco/função. Não criar policy que permita acesso a todos os registros do tenant.

## 1B. Liberação faseada da quota e confirmação administrativa de pagamento

A conta de quota deve distinguir o estágio comercial e a quantidade liberada. O sinal autoriza a produção, mas não libera a quota completa. Depois que convite e painel estiverem prontos, a equipe CELEBRAH provisiona a primeira tranche de 20. Ao consumir a tranche, o envio é bloqueado até a equipe registrar a quitação do saldo.

Campos lógicos de projeção a contemplar em `invite_quota_accounts` (nomes finais sujeitos à revisão SQL):
- `release_stage`: `production_authorized`, `trial_20_available`, `trial_exhausted`, `balance_paid`, `full_quota_available`;
- `trial_quota`: 20, concedida uma única vez por evento;
- `balance_payment_confirmed_at` e `balance_payment_confirmed_by`: projeções derivadas do evento financeiro confirmado, nunca campos editáveis diretamente;
- `full_quota_released_at` e `full_quota_released_by`: projeções de auditoria da liberação final.

A referência e os detalhes mínimos de cada pagamento pertencem à tabela append-only `order_payment_events` (seção 1C), que é a fonte histórica/autoritativa. Não duplicar `balance_payment_reference` na conta de quota.

A confirmação administrativa deve ser transacional e idempotente: validar papel interno com permissão financeira; validar pedido/evento e estado; registrar operador, timestamp e referência; conceder no ledger a parcela restante contratada com chave única; liberar a quota na mesma transação. Clique repetido não duplica a liberação. O cliente pode consultar etapa e saldo liberado, mas nunca alterar pagamento, estágio ou concessões. A cortesia de 20 é adicional aos 100 contratados na contratação inicial e integra o total de 120 do evento. Ela é concedida uma única vez por evento; pedidos posteriores de adicionais registram `welcome_gift_quantity = 0`.

## 2. Tabela proposta: `invite_quota_ledger`

Ledger append-only **exclusivo de concessões de quota efetivamente liberadas**. Não registrar nele consumo, compensação de consumo, reembolso financeiro ou correção de projeção. A reconciliação principal é por evento; cada concessão aponta para o snapshot contratual imutável que a originou. Quantidades contratadas ainda bloqueadas não entram no ledger.

| Campo | Tipo proposto | Regra |
|---|---|---|
| `id` | uuid PK | gerado no banco |
| `tenant_id`, `order_id`, `event_id` | uuid NOT NULL | escopo composto e coerente |
| `quota_contract_id` | uuid NOT NULL | FK tipada para snapshot do mesmo pedido/evento |
| `entry_type` | text/enum | somente `initial_release` ou `final_release` no escopo desta tabela |
| `quantity` | integer NOT NULL | quantidade positiva efetivamente liberada |
| `source_key` | text NOT NULL | origem determinística, única por evento/snapshot/marco |
| `payment_event_id` | uuid nullable | obrigatório para liberação final/adicional; deve apontar para quitação válida do mesmo pedido |
| `quota_release_decision_id` | uuid NOT NULL para `initial_release` | FK tipada para decisão CAP-06 que referencia sinal e ambas as evidências de prontidão; não usar uma evidência isolada como prova do gate completo |
| `created_by` | uuid nullable | ator interno responsável pela operação; identidade técnica não substitui o ator humano |
| `created_at` | timestamptz | timestamp do banco, imutável |

**Constraints e índices propostos:**
- FK composta para snapshot: `(tenant_id, order_id, event_id, quota_contract_id)` deve validar o mesmo pedido/evento/tenant.
- `quantity > 0`.
- Unicidade por evento e origem/marco para impedir concessão duplicada; a chave também deve ser vinculada ao snapshot correto.
- Para `final_release`, exigir `payment_event_id` de quitação confirmada para o mesmo pedido e snapshot elegível.
- Para `initial_release`, exigir evidência interna de sinal e prontidão válida; não inventar FK até a entidade de evidência ser definida.
- Proibir UPDATE/DELETE para papéis de aplicação; correções de concessão não são realizadas por edição manual.

**Fora do ledger de concessões:** compensação de consumo terá registro tipado próprio ligado ao evento de consumo original, caso D-03/D-04 sejam aprovadas. Ajuste comercial/adicional nasce de novo snapshot/pedido e usa o fluxo normal de quitação/liberação. Correção de projeção não cria quota nem lançamento de concessão.

A tranche inicial de 20 e a liberação final do pedido inicial são concessões distintas apontando para o snapshot inicial. Cada adicional aponta somente para seu próprio snapshot. O brinde único de 20 integra o snapshot inicial, mas não é uma concessão separada além da tranche inicial: a regra de liberação inicial permanece exatamente 20, e o saldo contratado do pacote inicial é liberado após quitação conforme D-01/D-02.

## 3. Conta estável de quota: `invite_quota_accounts`

Uma linha agregadora por combinação `tenant_id + event_id`, criada no provisionamento interno. Ela reúne os snapshots de todos os pedidos válidos daquele evento e é o ponto estável de serialização para operações que concedem, consomem ou ajustam créditos. Isso impede que uma compra adicional em novo pedido crie uma segunda cota independente ou um segundo brinde.

Campos propostos:
- `id` uuid PK;
- `tenant_id`, `event_id` uuid NOT NULL;
- relação auditável com todos os snapshots imutáveis `invite_quota_contracts` vinculados ao evento;
- não possui `order_id`, pois a conta agrega vários pedidos; cada snapshot e cada lançamento do ledger preserva seu próprio pedido;
- `contracted_total` projeção agregada de leitura, igual à soma das quantidades contratadas e do único brinde elegível em todos os pedidos do evento, não editável pelo cliente;
- `released_total` projeção reconciliável com o ledger;
- `status` (por exemplo `pending`, `active`, `suspended`, `closed`), sem conceder saldo por si só;
- `created_at`, `updated_at`.

Constraints: FK composta `(tenant_id, event_id)` para `events(tenant_id, id)`; provisionamento de cada snapshot exige `orders.event_id IS NOT NULL` e FK composta pedido/evento. Unicidade da conta `(tenant_id, event_id)`. Índices por evento e tenant.

A linha não é fonte contábil do saldo. A função transacional bloqueia-a com `SELECT ... FOR UPDATE` antes de consultar o ledger e gravar consumo/compensação. Toda função que mexer em quota deve respeitar a mesma ordem de locks. O contratante não recebe INSERT/UPDATE/DELETE direto nesta tabela.

## 4. Tabela proposta: `invite_delivery_events`

Histórico append-only de operações de compartilhamento/consumo associadas a um convidado.

| Campo | Tipo proposto | Regra |
|---|---|---|
| `id` | uuid PK | gerado no banco |
| `tenant_id`, `event_id`, `guest_id` | uuid NOT NULL | escopo do convidado |
| `operation` | text/enum | `link_generated`, `resend_requested`, `revoked` |
| `idempotency_key` | text NOT NULL | chave fornecida pela operação cliente, validada no servidor |
| `payload_hash` | text NOT NULL | hash canônico calculado no servidor sobre o escopo e payload sem campos voláteis |
| `actor_user_id` | uuid nullable | usuário autenticado ou ator de serviço |
| `related_event_id` | uuid nullable | operação anterior relacionada |
| `reason` | text nullable | obrigatório para revogação; compensação tem entidade própria |
| `metadata` | jsonb | somente dados não sensíveis necessários |
| `created_at` | timestamptz | imutável |

**Constraints e índices:**
- FK composta `(tenant_id, event_id, guest_id)` para `guests(tenant_id, event_id, id)`.
- `UNIQUE (tenant_id, event_id, id)` para permitir FKs compostas tipadas a partir de outras tabelas.
- Unicidade por escopo da chave de idempotência: `(tenant_id, event_id, idempotency_key)`; retry com hash igual retorna o evento existente e hash divergente retorna `IDEMPOTENCY_CONFLICT`.
- Índice único parcial em `(tenant_id, event_id, guest_id)` para `operation = 'link_generated'`, garantindo uma única geração inicial consumível por convidado/grupo no evento; eventual emissão após revogação não deve reutilizar esse tipo de operação e depende de D-03/D-04/D-05.
- A operação `link_generated` representa exatamente uma unidade consumida; `party_size` não multiplica o consumo.
- Índice `(tenant_id, event_id, guest_id, created_at)`.
- Operações devem validar transições permitidas e acesso ativo ao evento.
- A primeira operação `link_generated` válida consome uma unidade por convidado/grupo, conforme D-02 aprovada; chamadas concorrentes e retentativas devem ser idempotentes e não duplicar o consumo.
- `resend_requested` para o mesmo link válido não gera consumo adicional. A emissão de novo link após revogação depende de D-03/D-04/D-05.
- `revoked` registra revogação do link; qualquer compensação de consumo depende de D-03/D-04.
- Não registrar `refund` nesse histórico de entrega: estorno financeiro e compensação de consumo são domínios distintos. Compensação de consumo permanece bloqueada até D-03/D-04.

**Cuidado semântico:** `link_generated` registra que o servidor gerou/disponibilizou o link. Não prova que o usuário enviou a mensagem pelo WhatsApp, nem que ela foi entregue ou lida.

## 4.1 Tabela proposta: `invite_consumption_compensation_events`

Compensações ficam fora do ledger de concessões e fora do histórico de geração/entrega. Cada registro compensa **uma unidade inteira** de um evento original `link_generated`; não existe compensação fracionária de um convite individual ou familiar/grupo.

| Campo | Tipo proposto | Regra |
|---|---|---|
| `id` | uuid PK | gerado no banco |
| `tenant_id`, `event_id` | uuid NOT NULL | escopo do evento |
| `payload_hash` | text NOT NULL | hash canônico calculado no servidor |
| `operation` | enum/text | `compensation` ou `compensation_reversal` |
| `original_consumption_event_id` | uuid NOT NULL | FK tipada para o evento `link_generated` original |
| `reverses_compensation_id` | uuid nullable | preenchido somente em `compensation_reversal`; FK para a compensação original |
| `quantity` | integer NOT NULL | exatamente 1; uma unidade por convite/grupo |
| `idempotency_key` | text NOT NULL | única por tenant/evento/operação |
| `actor_user_id` | uuid NOT NULL | ator autenticado e autorizado |
| `reason` | text NOT NULL | justificativa obrigatória |
| `created_at` | timestamptz | timestamp do banco, imutável |
| `correlation_id` | uuid NOT NULL | correlação da operação |

**Constraints e invariantes propostos:**
- `UNIQUE (tenant_id, event_id, id)` para FKs compostas tipadas e consistência de escopo.
- FK composta de `(tenant_id, event_id, original_consumption_event_id)` para `invite_delivery_events(tenant_id, event_id, id)`; a função valida que a origem é `link_generated`.
- FK composta de `(tenant_id, event_id, reverses_compensation_id)` para `invite_consumption_compensation_events(tenant_id, event_id, id)`; a função valida que a origem referenciada é uma compensação e não uma reversão.
- FK de `reverses_compensation_id` para o evento de compensação que está sendo revertido, dentro do mesmo tenant/evento.
- `quantity = 1`; a unidade de consumo é indivisível. “Compensação parcial” significa compensar apenas alguns convites dentre vários consumos distintos, não devolver fração de um convite/grupo.
- Índice único parcial por `(tenant_id, event_id, original_consumption_event_id)` para `operation = 'compensation'`, impedindo dupla compensação da mesma unidade.
- Índice único parcial por `reverses_compensation_id` para `operation = 'compensation_reversal'`, impedindo reversão duplicada.
- Constraint de coerência: `compensation` exige `reverses_compensation_id IS NULL`; `compensation_reversal` exige referência à compensação revertida.
- Unicidade por escopo da chave `(tenant_id, event_id, idempotency_key)` e hash canônico no servidor; mesma chave/hash retorna resultado original e chave/hash divergente retorna conflito.
- A conta estável `invite_quota_accounts` é bloqueada antes de validar origem e inserir compensação/reversão; soma líquida nunca pode tornar consumo negativo ou devolver mais de uma unidade por origem.
- Ambos os tipos são append-only. Não atualizar nem apagar compensação original; reversão é um novo evento.
- D-03/D-04 definem se compensar ou reverter será permitido, quem autoriza e em quais condições. A existência desta proposta não concede permissão nem ativa a operação.

A compensação reduz `net_consumed_total`; não aumenta `released_total`, não altera snapshots contratuais e não é pagamento, reembolso financeiro ou compra adicional.

## 5. Estado atual do convidado

A tabela `guests` já guarda nome, telefone, RSVP e `party_size`. Duas opções:

- **Opção A — projeção em `guests`:** adicionar `delivery_status` e `first_shared_at`, atualizados somente pela função transacional. Mais simples para o painel.
- **Opção B — derivação do histórico:** calcular estado a partir de `invite_delivery_events`. Evita duplicar estado, mas torna consultas mais complexas.

**Recomendação provisória:** Opção A, desde que o histórico append-only seja a fonte auditável e a função transacional atualize histórico e projeção na mesma transação. Nenhum cliente pode alterar esses campos diretamente.

## 6. Funções server-side propostas

| Função lógica | Responsabilidade | Permissão |
|---|---|---|
| `client_event_context()` | retorna somente o evento/pedido autorizado do usuário | authenticated, leitura limitada |
| `client_upsert_guest(...)` | cria/edita nome, telefone, party_size no evento autorizado | authenticated via validação de vínculo |
| `client_generate_invite_link(...)` | especificação permitida após D-02; implementação sujeita à revisão técnica e autorização; valida vínculo, idempotência e cota liberada; gera link e grava consumo/histórico atomicamente | authenticated via função restrita, com validação server-side de identidade e escopo |
| `client_request_resend(...)` | reenvio do mesmo link válido não consome novamente; novo link após revogação depende de D-03/D-04/D-05 | authenticated via validação de vínculo e política de quota |
| `staff_revoke_share(...)` | operação proposta; efeitos sobre cota e reativação bloqueados até aprovação de D-03/D-05 | papel interno autorizado, conforme matriz final |
| `staff_compensate_invite_consumption(...)` (nome provisório) | operação bloqueada até D-03/D-04; se aprovada, compensa consumo original elegível fora do ledger de concessões | capability proposta `quota.compensate_consumption` (CAP-10); roles `owner/admin/operator` não concedem autorização implícita |

As funções que usarem `SECURITY DEFINER` devem ter `search_path` fixo, owner não-login, grants explícitos e validação interna de identidade/escopo. Não conceder execução ampla por padrão.

## 7. Cálculo e concorrência

- `granted = SUM(invite_quota_ledger.quantity)`.
- `consumed =` quantidade de convidados/grupos com primeira operação `link_generated` válida e ainda não compensada por estorno autorizado; **a regra comercial está aprovada; a fórmula só pode ser ativada após implementação e testes técnicos autorizados**.
- `remaining = granted - consumed`.
- Rascunhos não entram em `consumed`.
- Uma família com `party_size=4` representa 4 pessoas. D-02 aprovada determina que o primeiro link gerado para o grupo consome uma unidade, independentemente de `party_size`.
- A função de confirmação deve bloquear a linha estável de `invite_quota_accounts` dentro da transação antes de calcular saldo e registrar consumo. Se usar somente agregação de ledger, definir um mecanismo de lock estável por evento para evitar duas sessões consumirem a última unidade.
- Chave de idempotência e unicidade do primeiro consumo impedem duplo clique/retentativa de criar segundo consumo.
- Falha ao gravar auditoria deve reverter consumo e atualização de projeção.

## 8. Matriz inicial de acesso

| Recurso | Contratante do evento | Equipe CELEBRAH |
|---|---|---|
| Dados do próprio evento | leitura | conforme papel interno |
| Convidados do próprio evento | CRUD limitado | conforme papel interno |
| Evento/pedido de outro cliente | negado | conforme tenant/papel |
| Memberships internos | negado | fluxo administrativo |
| Ledger de cota | leitura de saldo agregado | leitura interna autorizada |
| Inserir/alterar ledger | negado | somente função interna |
| Histórico de compartilhamento | leitura limitada do próprio evento | leitura interna autorizada |
| Revogar/estornar | negado | função interna com autorização e motivo |

A política atual de equipe continua tenant-scoped; o novo caminho de cliente não pode ser adicionado a essas policies sem testes negativos específicos.

## 9. Decisões pendentes antes da migration

1. **Marco comercial da cota:** resolvido. Sinal autoriza produção; 20 convites iniciais são liberados quando convite e painel estiverem prontos; após consumo dos 20, a equipe registra a quitação do saldo e libera o restante contratado. Modelar explicitamente as duas etapas e auditar a confirmação.
2. **Marco de consumo:** D-02 aprovada — primeira geração do link pelo servidor. A interface deve dizer “link gerado/disponibilizado”, sem afirmar envio, entrega ou leitura pelo WhatsApp.
3. **Reativação de acesso:** reativar o mesmo vínculo ou encerrar e criar novo vínculo auditável.
4. **Correção de consumo:** definir quem pode autorizar estorno e em quais motivos/circunstâncias.
5. **Estado de envio em `guests`:** confirmar Opção A (projeção controlada) ou B (derivado do ledger).

## 10. Gate antes de implementar

Este desenho deve ser revisado contra os cenários `DB-01..DB-20`, `CON-01..CON-05` e `E2E-01..E2E-12`. Só depois deve virar migration e testes executáveis no Supabase local descartável. Nada neste documento autoriza projeto remoto, custo, publicação ou merge.


## 1C. Registro financeiro e projeção de liberação (proposta lógica; sem SQL)

A regra faseada exige separar três conceitos: **valor recebido**, **quota contratada** e **quota liberada**. Não os condensar em um único status de pedido.

### Entidade proposta: `order_payment_events` (histórico append-only)

| Campo lógico | Tipo | Regra |
|---|---|---|
| `id` | uuid PK | Gerado no banco |
| `tenant_id`, `order_id` | uuid NOT NULL | FK composta para o pedido |
| `payment_stage` | enum/text | `deposit_received` ou `balance_confirmed` |
| `amount_cents` | integer NOT NULL | Valor efetivamente recebido, em unidade mínima da moeda; deve ser maior que zero |
| `currency_code` | char(3) NOT NULL | Código ISO 4217 explícito; sem conversão implícita ou moeda presumida pelo payload |
| `payment_reference` | text nullable | Referência mínima, sem credenciais ou dados completos de cartão/conta |
| `recorded_by` | uuid NOT NULL | Identidade interna autenticada e autorizada |
| `recorded_at` | timestamptz NOT NULL | Timestamp gerado pelo banco |
| `idempotency_key` | text NOT NULL | Única por pedido e marco de pagamento |
| `notes` | text nullable | Observação operacional limitada e sem dados sensíveis |

**Constraint proposta:** exigir `amount_cents > 0`, código de moeda válido e pelo menos um dos campos `payment_reference` ou `notes` preenchido após normalização (não vazio/espaços). Assim, a referência textual não é obrigatória isoladamente, mas sempre existe uma referência/observação mínima, conforme D-01. Os valores monetários não podem ser enviados como autoridade pelo navegador; o servidor compara o valor confirmado com o esperado para o marco/pedido. A definição de pagamento parcial/divergente continua pendente de política comercial.

Não permitir UPDATE/DELETE por papéis de aplicação. Correção de recebimento financeiro deve ser novo evento financeiro tipado, com motivo, referência ao evento corrigido e autorização financeira; isso não cria nem compensa quota. A confirmação de saldo não pode ser registrada pelo contratante.

### Projeção de liberação na conta estável de quota

A linha `invite_quota_accounts` deverá expor projeções controladas pelo servidor, ao menos:
- quota total contratada/acumulada do evento, somando os snapshots de todos os pedidos válidos: 100 da contratação inicial +20 de brinde único + adicionais efetivamente comprados;
- quota liberada até o momento;
- quota consumida e saldo liberado;
- estágio: `awaiting_production`, `production_authorized`, `initial_20_available`, `initial_20_exhausted`, `balance_confirmed`, `full_quota_available`;
- timestamp/ator da liberação inicial e timestamp/ator da liberação final.

Esses campos são projeções para leitura/serialização; o ledger append-only continua sendo a fonte contábil das concessões e consumos. A liberação inicial deve criar concessão de exatamente 20 com `source_key` única, somente após marco interno de convite e painel prontos. A quitação do pedido inicial libera somente a parcela ainda não liberada do snapshot inicial (100 convites contratados no pacote padrão, após a tranche de 20). A quitação de cada pedido adicional libera somente a quantidade adicional daquele snapshot. O servidor valida pagamento por pedido e calcula a diferença ainda não liberada daquele pedido; o total agregado do evento serve para exibição e controle, nunca para liberar automaticamente pedidos ainda não pagos. Pedidos cuja quota total elegível seja inferior a 20 exigem bloqueio de validação comercial antes de provisionar a tranche inicial.

### Transação de confirmação do saldo

A rotina interna deve, na mesma transação: (a) bloquear a conta estável do evento; (b) verificar vínculo do pedido/evento e papel financeiro do ator; (c) validar a quitação do pedido específico; (d) inserir o evento financeiro com idempotência; (e) lançar no ledger somente a parcela ainda não liberada daquele snapshot, com chave única; (f) atualizar projeção de estágio/quantidades; (g) registrar auditoria mínima. Quitar o pedido inicial libera seus 100 restantes após o gate dos 20; quitar pedido adicional libera somente a quantidade daquele pedido. Qualquer falha reverte todos os passos. Uma repetição válida retorna o estado já confirmado, sem novo crédito.

### Observação sobre o schema existente

O enum atual `public.order_status` não representa sinal recebido e saldo pendente como marcos distintos. Não alterar ou reinterpretar os estados existentes por conveniência. A migration futura deverá adicionar o registro financeiro e as projeções necessárias de forma compatível, com revisão de transições, RLS, grants, funções privilegiadas e testes negativos.


## 1D. Precedência obrigatória da liberação faseada (consolidação)

Esta seção prevalece sobre qualquer trecho anterior que possa sugerir concessão imediata dos 100 contratados, do brinde único de 20 ou dos blocos adicionais.

- **Quota acumulada do evento** é a soma dos snapshots válidos de todos os pedidos: 100 contratados na contratação inicial +20 de brinde único por evento + blocos adicionais efetivamente contratados; pedidos adicionais não recebem novo brinde.
- **Quota liberada** é a parcela que o cliente pode consumir naquele estágio. Não é sinônimo de quota contratada.
- Na etapa inicial, o ledger recebe uma concessão de exatamente **20** com origem própria e chave idempotente, somente depois de a equipe marcar convite e painel como prontos.
- A parcela restante do pedido inicial é calculada no servidor a partir do snapshot inicial menos as concessões já liberadas para esse pedido; no pacote padrão, restam 100 após a tranche inicial de 20.
- Cada pedido adicional tem condição de pagamento própria: somente a quitação confirmada daquele pedido libera sua `additional_quantity`. Não incluir automaticamente compras adicionais ainda não pagas na liberação do pedido inicial.
- A projeção de saldo deve distinguir `contracted_total`, `released_total`, `consumed_total` e `available_to_send`. A fonte contábil continua sendo o ledger; projeções não podem ser editadas pelo cliente.
- Se o total contratado for menor que 20, bloquear a liberação inicial e exigir validação comercial; não conceder mais que o contratado.
- A função de consumo bloqueia quando `available_to_send = 0`, mesmo que exista quota contratada ainda não liberada.
- A confirmação do saldo do pedido inicial não pode conceder duas vezes os 100 restantes, inclusive sob chamadas concorrentes. A tranche de 20 usa chave única por evento. Cada pedido adicional usa chave de liberação própria vinculada ao pedido e brinde zero.
- O estado do pedido em `orders.status` não substitui os marcos financeiros e operacionais explícitos.

Este ajuste é de especificação. Nenhuma migration ou alteração de banco foi criada/aplicada por esta consolidação.


## 1E. Lacunas confirmadas no schema atual (inspeção das migrations existentes)

A revisão das migrations atuais confirma que o banco ainda não suporta o fluxo financeiro faseado:

- `public.orders.status` possui estados gerais (`draft`, `awaiting_payment`, `paid`, `in_production`, `delivered`, `cancelled`, `refunded`), mas não registra separadamente sinal recebido, prontidão do convite/painel e quitação do saldo.
- Não existe tabela estruturada de eventos de pagamento append-only.
- Não existem as tabelas `invite_quota_accounts` e `invite_quota_ledger` no conjunto atual de migrations inspecionado.
- As policies atuais de escrita em `orders` autorizam owner/admin/operator no escopo do tenant; não existe capacidade financeira granular para confirmação do saldo.
- O modelo atual de membership usa somente owner/admin/operator/viewer. Não se deve presumir que qualquer operador ou administrador tenha automaticamente autorização financeira.

**Consequência:** não adicionar campos financeiros diretamente a `orders` e não usar `orders.status='paid'` como única prova da quitação. A migration futura precisa criar trilha financeira própria, conta/ledger de quota, capacidade financeira explícita e funções transacionais com grants mínimos. Até lá, não existe botão de confirmação funcional nem liberação real de quota.


## 1F. Snapshot imutável da quota contratada e integridade de pedido/evento

A inspeção das migrations reais confirmou que `order_items.item_name_snapshot` é texto livre e não pode ser interpretado para descobrir quantidade de convites. Antes da conta/ledger, criar `invite_quota_contracts`, uma linha imutável por pedido/evento, com no mínimo:

- `tenant_id`, `order_id`, `event_id`;
- `base_quantity`, `welcome_gift_quantity`, `additional_quantity`, `contracted_total`;
- `commercial_rule_version`, `source_order_revision`, `created_by`, `created_at`.

Validar no servidor que `contracted_total = base_quantity + welcome_gift_quantity + additional_quantity`, que os componentes refletem o pedido realmente aprovado e que blocos adicionais foram contratados. `welcome_gift_quantity` só pode ser 20 no primeiro pedido elegível do evento e deve ser zero em todos os pedidos adicionais; a unicidade é garantida no escopo do evento. Alterações posteriores de contratação exigem aditivo/revisão auditável, não edição silenciosa do snapshot.

A conta estável `invite_quota_accounts` deve agregar os snapshots de todos os pedidos do evento e guardar somente projeções/estado de liberação necessários ao lock e à leitura. O ledger contém apenas concessões efetivamente liberadas e ajustes autorizados. Não lançar 100 base, +20 e blocos como crédito consumível antes da quitação.

Para garantir que um pedido e evento não sejam combinados incorretamente, a migration deve adicionar chave única adequada em `orders(tenant_id, id, event_id)` e usar FK composta `(tenant_id, order_id, event_id)` nas tabelas filhas. Provisionamento exige `orders.event_id IS NOT NULL`. Verificar a constraint em Supabase local antes de finalizar a migration.

### Gates de implementação

- `event_client_access`, snapshot contratual, `order_payment_events`, conta estável e ledger de concessões podem ser criados como fundação, com grants mínimos e policies negativas.
- D-02 está aprovada; a especificação de geração/consumo pode avançar. A implementação permanece condicionada à revisão técnica, idempotência, concorrência, saldo, isolamento e autorização.
- Compensação/estorno permanece bloqueada até D-03/D-04.
- Reativação permanece bloqueada até D-05.
- Convite de Auth e comunicação de primeiro acesso permanecem bloqueados até D-06.
- Nenhum dado do cliente deve ser inferido ou preenchido automaticamente; só usar informação fornecida ou confirmada.


## 12. Precedência das decisões e itens ainda não aprovados — revisão 22/12/2026

A regra D-01 da seção 1B é **aprovada e vigente**. Ela substitui qualquer formulação anterior que trate o marco de liberação como indefinido: sinal autoriza produção; prontidão do convite e painel libera exatamente 20; após o consumo dos 20, o compartilhamento bloqueia até confirmação administrativa da quitação; a quitação libera somente a parcela restante do pedido correspondente. Pedido adicional libera apenas sua própria quantidade após quitação própria. O brinde +20 é único por evento.

Os itens abaixo continuam como propostas, não decisões aprovadas:

1. A Opção A da seção 5 (projeção de estado em guests) é apenas recomendação de desenho. Não criar colunas de estado de compartilhamento nem rotinas de projeção até decisão técnica registrada; o histórico append-only será a trilha de auditoria caso o fluxo seja aprovado.
2. A unidade de consumo por destinatário/grupo e o tratamento de reenvio precisam ser aplicados conforme o registro de decisões. Não criar/ativar função, trigger, policy ou grant de consumo antes de concluir a revisão técnica e receber autorização de implementação, apesar de D-02 já estar aprovada.
3. Revogação, compensação de quota e reativação ficam bloqueadas até D-03, D-04 e D-05, respectivamente.
4. A tabela de capacidades internas e seu fluxo de concessão/revogação não estão aprovados. Não inferir permissões a partir de owner, admin ou operator; manter operações financeiras, liberação de quota, ajuste e provisionamento fechadas por padrão.
5. O primeiro acesso real do cliente permanece bloqueado até D-06, verificação de identidade, configuração segura do Auth e revisão do alerta de proteção contra senhas vazadas.

Em caso de conflito entre trechos deste documento e o registro de decisões, prevalecem D-01 aprovada e os bloqueios explícitos acima. Este texto não autoriza migration, alteração remota ou ativação de cliente real.


---

## 12. Consolidação de integridade — snapshots, pedido/evento/cliente e ledger (22/12/2026)

Esta seção consolida a revisão `PAINEL_CLIENTE_QUOTA_SNAPSHOT_LEDGER_REVIEW.md` e a revisão de integridade pedido/evento/cliente. Em caso de conflito, prevalecem as constraints desta seção para o desenho futuro; nenhuma delas foi aplicada ao banco.

### 12.1 Snapshot contratual imutável por pedido/evento

A tabela `invite_quota_contracts` representa o entitlement contratado em um pedido específico, não o saldo liberado. Deve conter, no mínimo:

- `tenant_id`, `order_id`, `event_id` não nulos;
- `contract_kind` explícito: `initial` ou `additional`;
- `base_quantity`, `welcome_gift_quantity`, `additional_quantity`, `contracted_total`;
- `commercial_rule_version`;
- ator e timestamp de criação.

Constraints propostas:

1. `UNIQUE (tenant_id, order_id, event_id)`;
2. `CHECK (base_quantity >= 0 AND welcome_gift_quantity >= 0 AND additional_quantity >= 0 AND contracted_total > 0)`;
3. `CHECK (contracted_total = base_quantity + welcome_gift_quantity + additional_quantity)`;
4. `CHECK (welcome_gift_quantity IN (0, 20))`;
5. `CHECK` de coerência: `initial` exige composição inicial aprovada; `additional` exige base zero e brinde zero, com quantidade adicional positiva;
6. índice único parcial em `(tenant_id, event_id)` para linhas com `welcome_gift_quantity = 20), impedindo dois snapshots com cortesia no mesmo evento.

A validação transacional também deve confirmar que o snapshot `initial` pertence ao primeiro pedido comercial elegível do evento. A constraint parcial é a barreira de concorrência contra dois brindes; a função verifica elegibilidade comercial. O snapshot não pode ser editado ou apagado por papéis de aplicação depois de confirmado. Mudanças comerciais futuras exigem aditivo/revisão auditável, nunca sobrescrita silenciosa.

### 12.2 Integridade pedido/evento/cliente

O schema core já protege tenant, mas precisa garantir que o cliente do pedido seja o mesmo cliente do evento. No desenho da migration:

- adicionar chave referenciável `UNIQUE (tenant_id, id, client_id)` em `events`;
- criar FK composta de `orders(tenant_id, event_id, client_id)` para `events(tenant_id, id, client_id)`, respeitando a semântica de `event_id` opcional para pedidos genéricos;
- criar `UNIQUE (tenant_id, id, event_id)` em `orders` para relações filhas que precisem provar a identidade exata do pedido/evento;
- snapshots, vínculos de acesso e concessões devem usar FKs compostas que mantenham tenant, pedido e evento coerentes;
- provisionamento de quota exige `orders.event_id IS NOT NULL` e evento com contratante válido.

Pré-check obrigatório antes de validar constraints: localizar pedidos associados a evento cujo `client_id` diverge, eventos sem cliente associados a pedidos e pedidos sem evento. Não corrigir divergências automaticamente; resolver comercialmente e com trilha de auditoria.

### 12.3 Ledger de concessões com origem contratual verificável

Para concessões de quota contratada, `invite_quota_ledger` deve identificar diretamente o snapshot que autoriza o crédito:

- `quota_contract_id NOT NULL` para `initial_release` e `final_release`;
- FK composta que valide tenant, evento e snapshot;
- manter `order_id` e `event_id` coerentes com o snapshot, por FK ou constraint composta;
- chave idempotente única por evento/origem, incluindo a tranche `initial-20`;
- compensações, quando aprovadas, devem referenciar o lançamento original em coluna própria e registrar motivo, ator e autorização. Não reutilizar um `reference_id` polimórfico opcional para representar indistintamente pedido, snapshot, pagamento e lançamento.

A tranche inicial de 20 e a parcela final do pedido inicial apontam para o snapshot inicial. Cada adicional aponta somente para seu próprio snapshot. O ledger registra apenas quantidades efetivamente liberadas; o contratado ainda bloqueado permanece fora dele.

### 12.4 Regras transacionais e invariantes

Toda função que conceder ou consumir quota deve bloquear primeiro a linha estável `invite_quota_accounts(tenant_id, event_id)` com `SELECT ... FOR UPDATE`, seguir a mesma ordem de locks e executar histórico, ledger, projeções e auditoria na mesma transação.

Invariantes:

- liberação de um pedido nunca excede a quantidade ainda não liberada do snapshot daquele pedido;
- quitação de um pedido não libera snapshot de outro pedido;
- soma das concessões por evento nunca excede a soma dos snapshots válidos;
- cortesia de 20 existe em no máximo um snapshot por evento e é liberada no máximo uma vez;
- repetição equivalente é idempotente; chave repetida com conteúdo divergente retorna conflito;
- falha em qualquer gravação obrigatória reverte a transação inteira;
- projeções da conta reconciliam com ledger e histórico de consumo; não são fonte contábil independente.

O consumo permanece em histórico próprio de geração de link; D-02 está aprovada, mas a ativação segue condicionada à revisão técnica e autorização. Revogação, compensação e reativação seguem bloqueadas por D-03/D-04/D-05. Auth e provisionamento real seguem bloqueados por D-06 e governança de capabilities.

### 12.5 Testes negativos adicionais obrigatórios

- segundo snapshot com brinde no mesmo evento é rejeitado;
- snapshot adicional com brinde é rejeitado;
- snapshot com total divergente da soma dos componentes é rejeitado;
- concessão sem snapshot ou com snapshot de outro pedido é rejeitada;
- quitação do pedido A não libera quota do pedido B;
- pedido/evento com clientes diferentes é rejeitado;
- duas concessões concorrentes da tranche inicial produzem exatamente um lançamento;
- soma liberada acima da contratação acumulada é rejeitada;
- falha na auditoria reverte pagamento, ledger e projeção;
- pedido sem evento não provisiona quota de evento.

### 12.6 Limites

Esta consolidação é especificação para futura migration local. Não cria SQL executável, não autoriza alteração de dados, grants, policies, Auth ou banco remoto, nem autoriza merge, deploy ou publicação.


### 12.7 Imutabilidade do vínculo comercial após sair de rascunho

A revisão das migrations `20261128190000_guard_order_items.sql` e do schema inicial confirmou que o trigger atual `guard_order_lifecycle()` impede retornar um pedido a `draft` e impede excluir pedido que já saiu de rascunho, mas não congela explicitamente `orders.tenant_id`, `orders.client_id` ou `orders.event_id` em atualizações posteriores.

**Requisito para a futura migration:**
- enquanto `OLD.status = 'draft'`, mudanças em `client_id` e `event_id` só podem ocorrer dentro das regras comerciais e constraints compostas;
- quando `OLD.status <> 'draft'`, rejeitar qualquer alteração de `tenant_id`, `client_id` ou `event_id`;
- mudanças de escopo após confirmação comercial exigem cancelamento/aditivo e novo pedido, com trilha de auditoria; não mover pedido confirmado para outro cliente ou evento;
- a regra deve ser imposta por trigger no banco, não somente por validação de RPC ou interface;
- considerar também transições concorrentes entre draft e estado confirmado, bloqueando a linha do pedido durante a validação.

**Testes negativos obrigatórios:**
1. pedido em draft pode alterar evento/cliente somente se as FKs e regra comercial permitirem;
2. pedido que saiu de draft não pode trocar `client_id`;
3. pedido que saiu de draft não pode trocar `event_id`;
4. pedido que saiu de draft não pode trocar `tenant_id`;
5. atualização concorrente não pode alterar escopo após confirmação;
6. cancelamento/refund não reabre a possibilidade de mover o pedido.

Esta proteção complementa, mas não substitui, a FK composta pedido/evento/cliente da seção 12.2.


## 1G. Reconciliação de campos financeiros — 22/12/2026

A especificação `PAINEL_CLIENTE_FINANCIAL_EVENT_EVIDENCE_SPEC.md` detalha os campos lógicos desta entidade. Para manter o modelo coerente: valor e moeda são obrigatórios em todo evento de recebimento confirmado; a referência externa pode ser nula se houver observação operacional não vazia, mas ao menos um dos dois deve estar presente; `amount_cents` deve ser positivo. A moeda é registrada explicitamente em código ISO 4217, sem presumir provedor nem conversão. Estes são requisitos propostos para revisão, não colunas existentes no banco.

## 1H. Distinção entre revogação de convite e revogação de acesso — 22/12/2026

A proposta D-05 registrada em `docs/PAINEL_CLIENTE_DECISOES_D02_D05_PROPOSTAS.md` trata da **reativação de convite revogado**, não da reativação do acesso do contratante ao painel.

- Revogação de convite altera o ciclo de vida do compartilhamento de um destinatário/grupo e seus efeitos sobre quota dependem de D-03/D-04.
- Revogação de acesso ao painel altera o vínculo `event_client_access` e impede novas operações do usuário naquele evento. Seu ciclo de vida deve ser tratado separadamente.
- Reenvio de convite válido, reemissão após revogação e reativação de acesso ao painel são três operações distintas.
- Não interpretar D-05 como autorização para reativar `event_client_access`, restaurar sessão ou permitir acesso após revogação.
- A matriz de testes e distinções está em `docs/PAINEL_CLIENTE_D02_D05_TECHNICAL_GATES_AND_TEST_MATRIX.md`.

Esta seção harmoniza a terminologia e não aprova a política de D-05 nem libera implementação.


## 13. Harmonização semântica do ledger — 22/12/2026

Esta seção resolve a divergência entre a definição inicial da seção 2 e a regra de origem contratual da seção 12.3:

1. `invite_quota_ledger` registra somente concessões efetivamente liberadas e nunca usa `reference_id` polimórfico.
2. Toda concessão contratual aponta por `quota_contract_id` ao snapshot imutável correto.
3. A evidência financeira de liberação final/adicional é tipada por `payment_event_id`; a tranche inicial exige evidência interna de sinal/prontidão, mas a entidade dessa evidência ainda precisa ser especificada.
4. Compensação de consumo não é `adjustment` nem `refund` dentro do ledger de concessões. Se aprovada, terá entidade/histórico próprio referenciando o evento de consumo original.
5. Compra adicional/aditivo comercial cria snapshot contratual próprio e segue quitação/liberação do pedido. Não é compensação.
6. Correção de projeção não cria entitlement, snapshot, concessão nem saldo novo.

Esta harmonização é documental. O desenho final das constraints/FKs depende da validação do schema completo e da definição da entidade de evidência de prontidão. D-03/D-04 e governança das capabilities permanecem pendentes.


## 14. Entidades propostas para evidência de prontidão e decisão CAP-06 — 22/12/2026

A especificação detalhada está em `docs/PAINEL_CLIENTE_INITIAL_RELEASE_READINESS_CONTRACT.md`. O modelo físico passa a distinguir duas entidades lógicas:

### 14.1 `event_readiness_evidence` — histórico append-only

Registra uma avaliação individual, com:
- escopo composto tenant/evento/pedido/snapshot;
- `milestone_code` restrito a `invitation_ready` ou `client_panel_ready`;
- resultado aprovado/reprovado;
- revisão e digest verificável do artefato;
- ambiente explicitamente identificado;
- para QA do painel, suíte/versão e referência do resultado;
- ator e capability derivados/validados no servidor;
- timestamp de banco, idempotência e correlação.

CAP-05 registra prontidão do convite; CAP-23 (proposta, ainda pendente D-07) registra QA do painel. Não aceitar `ready=true` como prova e não usar `production_tasks` isoladamente.

### 14.2 `quota_release_decisions` — decisão append-only da tranche inicial

Registra a decisão CAP-06 e referencia, por FKs tipadas:
- evento financeiro `deposit_received` do pedido inicial;
- evidência aprovada/vigente de convite;
- evidência QA aprovada/vigente do painel;
- snapshot inicial;
- ator CAP-06, timestamp, quantidade fixa 20 e chave idempotente.

A decisão e a concessão de 20 no ledger, projeções e auditoria devem ser atômicas. O ledger de concessões referencia a decisão por `quota_release_decision_id` para `initial_release`. A parcela final após quitação continua apontando para o snapshot e evento financeiro correspondentes.

**Pendências:** confirmar a escolha destas entidades e suas constraints; definir digest/revisão, suíte de testes e ambientes aceitos; aprovar D-07/CAP-23 e governança CAP-22/CAP-06. Não é schema aprovado e não autoriza migrations ou grants.
