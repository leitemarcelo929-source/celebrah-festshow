# Desenho transacional — pagamentos e liberação faseada de convites

**Status:** especificação técnica para revisão; não é migration nem autorização para alterar banco remoto.  
**Branch:** `feature/painel-cliente-mvp`  
**Escopo:** consolidar o comportamento transacional das três operações administrativas e do consumo pelo contratante.

## 1. Invariantes obrigatórios

1. Sinal recebido autoriza produção; não libera convites.
2. Depois de convite e painel prontos, uma pessoa da equipe CELEBRAH autorizada libera uma única tranche de 20 convites.
3. A contratação inicial é de 100 convites contratados +20 de brinde único por evento =120. O brinde é adicional aos 100 e integra o total do evento; compras adicionais não repetem a cortesia.
4. Ao consumir a tranche liberada, o compartilhamento bloqueia; rascunhos e convidados permanecem acessíveis.
5. Somente a confirmação administrativa da quitação do saldo libera a diferença entre quota contratada e quota já liberada.
6. O backend calcula quantidades. Nenhum total, saldo, ator, papel, pedido ou evento enviado pelo navegador é fonte de autoridade.
7. Pagamentos, concessões, consumos e compensações são registros auditáveis e não são apagados ou reescritos para corrigir histórico.
8. Uma falha em qualquer etapa da operação reverte toda a transação.
9. O status genérico de `orders` não substitui os marcos financeiros e de liberação.
10. Nenhuma destas especificações cria ou aplica migration.

## 2. Operações e pré-condições

| Operação | Ator autorizado | Pré-condições | Efeito |
|---|---|---|---|
| Registrar sinal e autorizar produção | equipe com permissão comercial/financeira definida | pedido/evento coerentes; sinal efetivamente recebido; referência mínima | grava evento financeiro; autoriza produção; não concede quota |
| Liberar tranche inicial | equipe de produção autorizada | sinal registrado; convite e painel efetivamente prontos; quota contratada >= 20 | concede exatamente 20 no ledger; marca etapa inicial |
| Confirmar saldo do pedido inicial e liberar restante | equipe com `payment.confirm_balance` | saldo do pedido inicial recebido; os 20 iniciais consumidos conforme D-02; snapshot inicial elegível | grava quitação e concede somente os 100 contratados ainda não liberados do pedido inicial |
| Confirmar pagamento de pedido adicional | equipe com permissão financeira específica | pagamento integral daquele pedido adicional recebido; snapshot adicional elegível | grava quitação vinculada ao pedido e concede somente sua `additional_quantity`; não repete o brinde |
| Gerar link de convite (primeira geração) | D-02 aprovada; implementação ainda bloqueada por gate técnico/autorização | contratante vinculado ao evento; evento ativo; cota liberada; lock estável; idempotência e unicidade por convidado/grupo | gera e registra link + consumo na mesma transação; reuso do mesmo link válido não consome novamente |
| Reenviar o mesmo link válido | sem novo consumo, conforme D-02; implementação sujeita à revisão técnica | vínculo ativo e link ainda válido | registra tentativa se necessário, sem novo consumo; novo link após revogação depende de D-03/D-04/D-05 |

## 3. Ordem de locks

Todas as rotinas que alteram pagamento ou quota devem adotar a mesma ordem de bloqueio para reduzir deadlocks:

1. Bloquear a conta estável de quota do pedido/evento (`invite_quota_accounts`) com `SELECT ... FOR UPDATE`.
2. Validar novamente tenant, pedido, evento e vínculo do ator dentro da transação.
3. Para consumo, bloquear/validar o registro do convidado ou usar constraint única de consumo; nunca confiar apenas em leitura prévia no frontend.
4. Inserir os eventos append-only de pagamento, concessão ou consumo.
5. Atualizar projeções controladas pelo servidor.
6. Confirmar a transação.

Se uma operação precisar bloquear mais de uma conta, adquirir os locks em ordem determinística de ID. Não fazer chamadas externas (WhatsApp, e-mail, gateways) enquanto mantém locks de banco. A confirmação do pagamento é um registro administrativo interno; não deve depender de uma chamada ao gateway dentro da transação.

## 4. Idempotência e unicidade

- Sinal: chave única por pedido e marco `deposit_received`.
- Brinde/liberação inicial: chave única por evento e origem `initial-20`; não pode ser criada novamente em pedido adicional.
- Quitação do saldo inicial: chave única por pedido e marco `balance_confirmed`; libera somente a parcela pendente do snapshot inicial.
- Pedido adicional: chave única por pedido e marco de pagamento integral; libera somente a quantidade adicional daquele snapshot. A conta do evento agrega o resultado, mas não autoriza liberar pedidos não pagos.
- Consumo: chave idempotente por operação e restrição que impeça um segundo consumo inicial do mesmo convidado/grupo no mesmo evento.
- Reenvio: evento próprio, sem criar novo consumo.
- Repetição com a mesma chave e mesmo conteúdo retorna o resultado já registrado.
- Reutilização da chave com conteúdo incompatível retorna `IDEMPOTENCY_CONFLICT`.
- Duas confirmações concorrentes de quitação devem resultar em um único evento financeiro e uma única concessão final.
- Não usar somente `ON CONFLICT DO NOTHING` sem conferir se o registro existente corresponde à mesma operação e ao mesmo escopo.

## 5. Fórmulas de quota

```text
event_contracted_total = SUM(order_quota_snapshots.base_quantity
                              + order_quota_snapshots.welcome_gift_quantity
                              + order_quota_snapshots.additional_quantity)
-- welcome_gift_quantity may be 20 only once for the event
initial_release = 20
initial_order_balance_release = initial_order_contracted_quantity - initial_order_released_quantity
additional_order_release = additional_order_quantity - additional_order_released_quantity
gross_consumed_total = COUNT(valid link_generated)
net_consumed_total = gross_consumed_total - COUNT(valid compensation) + COUNT(valid compensation_reversal)
available_to_send = released_total - net_consumed_total
```

Regras:
- `base_quantity = 100` somente no pedido de contratação inicial do evento; pedidos posteriores de adicionais usam base zero.
- `welcome_gift_quantity = 20` somente uma vez na contratação inicial do evento; todos os pedidos adicionais do mesmo evento usam zero.
- `additional_quantity` soma apenas blocos adicionais efetivamente contratados e autorizados (+30/+50/+100), inclusive quando registrados em novos pedidos para o mesmo evento. Não inferir nenhum componente de `order_items.item_name_snapshot`.
- A tranche inicial de 20 só pode ser criada uma única vez por evento e se o total agregado elegível for >=20. A restrição de unicidade deve usar o escopo do evento, não apenas o pedido.
- A liberação de cada pedido nunca pode ser negativa nem ultrapassar o respectivo snapshot; a soma de todas as liberações nunca pode ultrapassar o total contratado agregado do evento.
- Rascunhos não entram em consumo. A primeira geração de link registra uma unidade indivisível; `party_size` não altera a quantidade.
- Compensação/reversão, se D-03/D-04 autorizarem, é registrada fora do ledger de concessões, uma unidade por evento original, com FK tipada e append-only.
- Um grupo/família é um convite; `party_size` é número de pessoas e não multiplica o consumo.
- A fonte contábil é o ledger. Projeções são caches/visões controladas, reconciliáveis com o histórico. A conta bloqueável e a visão acumulada são por evento, mas a elegibilidade de cada liberação é validada por pedido/snapshot; quitar um pedido não libera outros pedidos ainda não pagos.

## 6. Autorização e RLS

- Contratante: leitura limitada ao próprio evento; CRUD limitado de convidados; execução das funções de cliente previstas.
- Operador de produção: pode registrar prontidão e liberar a tranche inicial se receber capacidade específica.
- Financeiro: pode registrar sinal/confirmar quitação somente com capacidades explícitas, incluindo `payment.confirm_balance`.
- Operador sem capacidade financeira: não confirma quitação.
- Cliente e usuário anônimo: não inserem/alteram eventos de pagamento, ledger, contas de quota ou registros de consumo.
- Não mapear automaticamente todas as roles `owner/admin/operator` para permissões financeiras.
- Funções privilegiadas: schema privado, `search_path` fixo, owner não-login, grants mínimos, checagem de identidade e escopo no servidor.
- RLS deve negar acesso cruzado entre eventos e tenants, inclusive por IDs adivinhados.

## 7. Auditoria mínima

Cada evento de pagamento ou concessão deve registrar:
- tenant, pedido e evento;
- tipo/marco da operação;
- ator interno autenticado;
- timestamp gerado pelo banco;
- chave de idempotência;
- referência mínima do pagamento ou justificativa operacional;
- quantidade concedida quando aplicável;
- referência ao evento anterior em caso de correção/compensação.

Não armazenar número completo de cartão, senha, token, credenciais bancárias ou dados de pagamento desnecessários. Logs de aplicação não devem reproduzir telefones e nomes completos de convidados sem necessidade.

## 8. Erros estáveis esperados

| Código | Quando |
|---|---|
| `AUTH_REQUIRED` | sessão ausente |
| `ACCESS_DENIED` | ator sem vínculo ou permissão |
| `ORDER_NOT_ELIGIBLE` | pedido/evento não atende pré-condições |
| `DEPOSIT_NOT_RECORDED` | tentativa de produção/liberação sem sinal registrado |
| `INVITATION_NOT_READY` | tentativa de tranche inicial antes da prontidão |
| `QUOTA_BELOW_MINIMUM` | total contratado inferior a 20 |
| `TRIAL_QUOTA_EXHAUSTED` | tranche inicial consumida |
| `BALANCE_PAYMENT_NOT_CONFIRMED` | tentativa de liberação final sem quitação |
| `PAYMENT_ALREADY_CONFIRMED` | quitação já registrada; retornar estado idempotente quando a chamada for equivalente |
| `QUOTA_EXHAUSTED` | nenhuma quota liberada disponível |
| `ALREADY_SHARED` | convidado/grupo já consumiu unidade |
| `IDEMPOTENCY_CONFLICT` | chave repetida com conteúdo divergente |

## 9. Testes de aceitação obrigatórios

1. Sinal registrado não cria crédito no ledger.
2. Prontidão do convite/painel libera exatamente 20, uma única vez.
3. Tentativa de liberar 20 antes da prontidão falha.
4. Pedido com quota contratada menor que 20 não recebe tranche.
5. Após consumo dos 20, novo compartilhamento falha e rascunho continua editável.
6. Cliente não consegue simular quitação alterando payload, status ou chamada direta.
7. Operador sem `payment.confirm_balance` não confirma saldo.
8. Financeiro autorizado confirma saldo e libera somente a parcela restante.
9. Repetição e concorrência de confirmação final não duplicam crédito.
10. Duas sessões disputando o último convite não ultrapassam a quota.
11. Reenvio não consome unidade adicional.
12. Cliente A não lê nem altera evento do cliente B.
13. Falha na gravação de auditoria reverte a concessão/consumo.
14. Projeções reconciliam com o ledger após cada operação.

## 10. Pontos comerciais ainda não fechados

Este documento não decide por conta própria:
- D-02 está resolvida: a primeira geração do link pelo servidor consome uma unidade por convidado/grupo; abertura/cópia/reenvio do mesmo link válido não consome novamente;
- política de estorno/compensação de convites;
- reativação de acesso revogado;
- canal de primeiro acesso/recuperação;
- formato/limites comerciais e técnicos de telefone e tamanho de grupo.

Esses pontos continuam no registro de decisões. A especificação técnica pode ser refinada sem transformar recomendações em decisões comerciais.

## 11. Próximo gate

Antes de escrever migrations:
1. fechar decisões comerciais pendentes;
2. criar e validar snapshot estruturado da quota contratada; revisar nomes e FKs compostas contra o schema real do branch;
3. converter invariantes em testes pgTAP;
4. implementar em Supabase local descartável;
5. validar RLS, grants, funções privilegiadas, concorrência e fluxo E2E;
6. manter remoto, deploy e merge bloqueados até autorização explícita.


## 12. Gate explícito de consumo e reenvio

A tabela de operações acima não autoriza implementar consumo/reenvio agora. D-02 está aprovada, mas a geração/consumo do link ainda exige revisão técnica e autorização específica; D-05 precisa definir reativação após revogação. Até lá:

- não criar função executável de consumo;
- não atualizar `guests` com estado de envio;
- não expor botão de compartilhar que altere saldo;
- não ativar reenvio ou revogação com efeitos de quota;
- manter o protótipo identificado como demonstração, sem alegar persistência real.

A fundação de contratos por pedido, pagamentos, conta de lock agregada por evento, ledger de concessões e vínculo de acesso pode ser construída separadamente, com testes de RLS e privilégios.


**Pré-condição de quitação final:** os 20 convites iniciais devem estar totalmente consumidos segundo D-02 (primeira geração do link pelo servidor). Enquanto a operação não estiver implementada, testada e autorizada, a confirmação de saldo não pode ser ativada.


---

## 12. Contrato transacional consolidado — revisão 22/12/2026

Esta seção torna explícitos os vínculos e invariantes definidos no modelo físico. É especificação, não implementação SQL.

### 12.1 Provisionamento do snapshot

A operação interna de provisionamento deve:

1. receber referência do pedido e regra comercial aprovada; não aceitar quantidades arbitrárias do navegador;
2. carregar o pedido e o evento no banco e validar tenant, cliente e `orders.event_id`;
3. rejeitar pedido sem evento para fins de quota de evento;
4. determinar se é contratação inicial elegível ou adicional a partir do histórico contratual validado;
5. montar snapshot imutável com tipo e versão da regra;
6. validar a composição e inserir o snapshot com unicidade por pedido/evento;
7. garantir que a cortesia +20 não exista em outro snapshot do mesmo evento;
8. registrar ator, timestamp e auditoria na mesma transação.

A criação concorrente de dois snapshots iniciais não pode resultar em dois brindes: a unicidade parcial no banco é a barreira definitiva; a função deve tratar conflito e retornar estado comercial claro.

### 12.2 Contrato de liberação inicial

A função de prontidão deve bloquear a conta do evento e:

- validar capacidade interna de produção;
- validar sinal recebido e pedido inicial elegível;
- validar convite e painel prontos por registros internos confiáveis;
- carregar o snapshot inicial;
- inserir uma única concessão de 20, vinculada ao snapshot inicial;
- atualizar projeção e auditoria na mesma transação.

Não aceitar `ready=true`, quantidade ou identidade de operador enviados pelo cliente. Se a contratação não comportar 20, interromper e encaminhar para revisão comercial.

### 12.3 Contrato de quitação e liberação final

A função financeira deve bloquear a conta do evento e:

1. validar capability financeira explícita do ator;
2. localizar o pedido, evento e snapshot exatos;
3. validar o evento financeiro de quitação para aquele pedido;
4. verificar os marcos comerciais exigidos pela D-01;
5. calcular no servidor a quantidade ainda não liberada daquele snapshot;
6. inserir o evento financeiro append-only com idempotência;
7. inserir concessão com FK direta para o snapshot e chave única;
8. atualizar projeção e auditoria;
9. confirmar tudo atomicamente.

Pedido inicial: após o gate dos 20, liberar somente os 100 contratados restantes do snapshot padrão. Pedido adicional: liberar somente a quantidade adicional daquele snapshot, após quitação daquele pedido. Nunca usar o total agregado do evento como valor de liberação de um pedido.

### 12.4 Chaves e referências

- snapshot: único por `tenant_id + order_id + event_id`;
- cortesia: no máximo um snapshot com `welcome_gift_quantity=20` por `tenant_id + event_id`;
- tranche inicial: chave de origem única por evento e concessão vinculada ao snapshot inicial;
- quitação: idempotência por pedido e marco de pagamento;
- liberação final: única por snapshot/marco, vinculada ao mesmo snapshot;
- adicional: chave de liberação vinculada ao próprio pedido/snapshot;
- compensação: bloqueada até política aprovada; quando autorizada, novo registro em `invite_consumption_compensation_events`, apontando para o evento original `link_generated`, com `quantity = 1`.

Repetição da mesma operação com o mesmo conteúdo retorna o resultado existente. Reutilização da mesma chave com pedido, evento, quantidade ou conteúdo divergente retorna `IDEMPOTENCY_CONFLICT`.

### 12.5 Reconciliação obrigatória

A rotina de QA deve comparar:
- soma dos snapshots válidos por evento;
- soma das concessões por evento e por snapshot;
- consumo líquido derivado do histórico autorizado;
- projeções da conta de quota.

Qualquer divergência bloqueia liberação e sinaliza inconsistência; não corrigir saldo por UPDATE manual. A correção de projeção não cria quota e deve ser reconciliada a partir das fontes históricas. Compensação de consumo, se aprovada em D-03/D-04, será registrada fora do ledger de concessões e vinculada ao evento de consumo original.

### 12.6 Testes transacionais concorrentes

Executar no banco local descartável, com duas ou mais sessões:

1. duas chamadas simultâneas para liberar os 20: exatamente uma concessão;
2. duas chamadas simultâneas de quitação do mesmo pedido: um evento financeiro e uma concessão;
3. quitação simultânea de dois adicionais: cada pedido libera somente seu snapshot;
4. tentativa de usar snapshot de outro pedido: rejeitada;
5. duas tentativas de provisionar brinde no mesmo evento: uma rejeitada;
6. falha simulada após inserir evento financeiro: rollback integral, sem concessão parcial;
7. falha simulada ao registrar auditoria: rollback integral;
8. repetição idempotente equivalente: sem duplicação;
9. chave idempotente repetida com conteúdo diferente: conflito;
10. reconciliação após cada cenário: projeções iguais às fontes históricas.

### 12.7 Bloqueios preservados

Este desenho não libera consumo, reenvio, revogação, restituição, reativação ou onboarding. D-02 está aprovada comercialmente, mas sua implementação permanece bloqueada até revisão técnica, testes e autorização específica. D-03 a D-06 e a governança de capabilities permanecem gates. Nenhuma migration deve ser gerada até o modelo estar consistente e o ambiente Supabase local descartável estar disponível.


### 12.8 Imutabilidade do pedido confirmado

O pré-requisito de qualquer operação financeira ou de quota é que o pedido mantenha seu escopo comercial estável. A futura migration deve rejeitar alteração de `tenant_id`, `client_id` e `event_id` quando o pedido já tiver saído de `draft`. A proteção precisa existir no banco por trigger e constraints compostas; a RPC deve bloquear e reler a linha do pedido antes de validar snapshot, pagamento e concessão.

Em draft, alteração só é permitida se as FKs compostas e as regras comerciais forem satisfeitas. Depois da confirmação, correção de cliente/evento deve ocorrer por fluxo auditável de cancelamento/aditivo e novo pedido, não por edição do escopo original.

Testes de transação devem tentar mudar cada um dos três campos após o pedido sair de draft e confirmar rejeição, inclusive em chamadas concorrentes com a mudança de estado.


## 12. Alinhamento do identificador da capability financeira — 22/12/2026

O identificador canônico conforme o catálogo interno é `payment.confirm_balance` (CAP-08), no singular. A notação anterior da capability neste documento foi normalizada para evitar divergência entre matriz, catálogo e contrato transacional. O nome da capability não concede grants nem altera a governança pendente.


## 13. Separação transacional de concessão, compensação e reconciliação — 22/12/2026

- CAP-08/CAP-09: confirmação de quitação e concessão correspondente do snapshot daquele pedido permanecem uma única transação idempotente.
- CAP-10 (proposta de renomeação para `quota.compensate_consumption`): se D-03/D-04 forem aprovadas, registra compensação append-only vinculada a consumo original. Não insere no ledger de concessões, não altera snapshots e não aumenta `released_total`.
- Compra adicional/aditivo: pedido e snapshot próprios; liberação após quitação daquele pedido pela sequência CAP-08/CAP-09. Não utiliza CAP-10.
- Correção de projeção: recalcular a partir das fontes históricas. Não cria quota, consumo ou concessão.
- Correção de recebimento financeiro: evento financeiro tipado que referencia o evento corrigido; não é compensação de consumo nem ajuste de quota.

O desenho documental de compensação está especificado em `PAINEL_CLIENTE_LEDGER_COMPENSATION_IDEMPOTENCY_REVIEW.md` e no modelo físico: entidade append-only tipada, unidade indivisível, unicidade por origem e reversão como novo evento. Isso não aprova D-03/D-04 ou CAP-10. Não criar migration/RPC até fechar decisões, entidades e governança.


## 14. Gate transacional de prontidão CAP-06 — 22/12/2026

A tranche inicial não deve ser liberada pela simples conclusão de tarefas. A transação CAP-06 deve consumir três fontes independentes e tipadas:

1. Evento `deposit_received` confirmado do pedido inicial, registrado por CAP-07.
2. Evidência append-only `invitation_ready`, vinculada à revisão/digest corrente do convite e registrada por CAP-05.
3. Evidência append-only `client_panel_ready`, vinculada à revisão/digest corrente do painel, ambiente e suíte/resultado QA, registrada por autoridade QA aprovada (CAP-23 proposta, pendente D-07).

Além disso, validar snapshot inicial elegível, escopo composto tenant/evento/pedido, quota suficiente para 20 e ausência de decisão/concessão inicial prévia.

**Transação proposta:**
- adquirir lock da conta estável do evento;
- reler pedido/snapshot e evento de sinal;
- validar grants, escopos, evidências vigentes e digests;
- inserir `quota_release_decisions` append-only com referências tipadas para as duas evidências, sinal e snapshot;
- inserir `initial_release` de exatamente 20 no ledger, referenciando a decisão;
- atualizar projeções e inserir auditoria;
- confirmar tudo atomicamente.

Qualquer falha aborta a transação integral. A decisão e a concessão devem ser únicas por evento; retry idempotente equivalente retorna resultado original e conteúdo divergente gera conflito. CAP-05/CAP-23 não executam CAP-06. `production_tasks`, `orders.status` e booleano de prontidão enviado pelo navegador não são evidência suficiente.

A modelagem detalhada está em `PAINEL_CLIENTE_INITIAL_RELEASE_READINESS_CONTRACT.md`. CAP-23, D-07, governança CAP-22/CAP-06 e regras de independência permanecem pendentes; não há autorização para implementação.
