# Revisão técnica — referências tipadas, compensações e idempotência do ledger

**Data:** 22/12/2026  
**Status:** revisão documental e proposta técnica; não é decisão comercial, schema final, SQL ou migration.  
**Branch:** `feature/painel-cliente-mvp`

## 1. Objetivo e limites

Fechar os riscos documentados em INT-04/INT-05 relativos à semântica do ledger, origem contratual, compensações, ajustes e idempotência. Esta revisão não ativa consumo, revogação, compensação, reembolso ou ajuste de quota. D-02 foi aprovada em 23/12/2026; D-03/D-04 e a governança de capabilities continuam pendentes.

Não foram alterados banco remoto, Auth, policies, grants, RPCs, migrations, deploy, publicação ou estado de merge.

## 2. Achados de consistência documental

1. A seção 2 do modelo físico ainda descreve `reference_id uuid nullable` para apontar genericamente a pedido/bloco ou lançamento original.
2. A seção 12.3 do mesmo documento exige `quota_contract_id NOT NULL` nas concessões contratuais e referência própria para compensação. São contratos incompatíveis se a tabela for implementada literalmente sem harmonização.
3. O modelo físico lista `initial_release`, `final_release`, `adjustment` e `refund`, com `quantity > 0`, mas não define se `refund` significa crédito, débito, estorno de pagamento ou restituição de consumo. A especificação financeira, por outro lado, proíbe ativar tipos de estorno/reembolso enquanto não houver política aprovada.
4. A regra de reconciliação em QTA-05 usa “grants menos reversals”, enquanto o registro de decisões descreve compensação como crédito positivo que reduz consumo líquido. Não está definido se a compensação integra o ledger de concessões ou o histórico de consumo.
5. `quota.adjust` aparece como capability proposta para uma função que mistura concessão/ajuste e compensação. Isso mistura uma alteração comercial de entitlement com correção de um consumo já registrado.
6. As regras de idempotência definem escopos de alto nível, mas não definem payload canônico/hash, conflito de chave entre operações diferentes, retenção da chave nem comportamento completo após timeout.

Esses conflitos devem ser resolvidos no desenho consolidado; não escolher um significado financeiro por inferência.

## 3. Referências tipadas — proposta

### 3.1 Concessões originadas de contrato

Para `initial_release` e `final_release`, substituir a referência polimórfica por vínculo obrigatório e tipado ao snapshot:

- `quota_contract_id NOT NULL`;
- FK composta que valide tenant, evento e snapshot;
- pedido e evento do lançamento devem corresponder ao snapshot;
- tranche inicial de 20 e liberação dos 100 restantes apontam para o snapshot inicial;
- cada bloco adicional aponta exclusivamente para seu próprio snapshot.

O pagamento que autoriza a liberação também precisa de vínculo verificável ao pedido e ao evento financeiro de quitação correspondente. Recomenda-se uma referência tipada própria ao evento financeiro de pagamento para lançamentos de liberação final/adicional, sem reutilizar o campo do snapshot. A tranche inicial, que depende de prontidão e sinal, deve apontar para a evidência interna de prontidão/sinal definida no desenho de produção, sem inventar uma FK até essa entidade estar especificada.

### 3.2 Compensação de consumo

A compensação excepcional prevista em D-03 deve apontar diretamente para o evento original `link_generated`, por FK tipada em `invite_consumption_compensation_events`. Não usar o mesmo campo para apontar alternadamente para pedido, snapshot, pagamento ou lançamento.

A compensação deve preservar:
- evento de consumo original;
- evento de compensação novo e imutável;
- motivo e evidência mínima;
- ator autorizado e capability/escopo verificados no servidor;
- timestamp do banco;
- chave de idempotência e correlation ID;
- quantidade compensada;
- eventual vínculo com uma nova tentativa/registro de convite, se a política D-05 aprovar esse fluxo.

A compensação não deve editar nem apagar o evento de consumo. A relação com o lançamento de concessão que originalmente financiou o consumo pode ser obtida por alocação rastreável, mas não deve ser inferida por um UUID polimórfico.

### 3.3 Ajuste comercial

Compra adicional, aditivo ou concessão comercial não é compensação de consumo. Deve nascer de snapshot contratual/aditivo imutável e seguir o fluxo de pagamento/liberação do pedido correspondente. Não deve usar a operação de compensação nem a capability destinada a corrigir consumo.

Um ajuste administrativo de projeção ou correção de erro de dados também não deve criar quota livre sem origem contratual e aprovação. Se esse caso for necessário, precisa de operação e capability separadas, com motivo, evidência, limites e trilha próprios. Não aprovar `quota.adjust` como autorização genérica.

## 4. Compensação por unidade indivisível

D-02 define uma unidade de consumo por convidado/grupo na primeira geração do link. Portanto, cada evento original `link_generated` representa exatamente **uma unidade indivisível**. `party_size` representa pessoas vinculadas ao convite e nunca multiplica nem fraciona essa unidade.

A expressão “compensação parcial” deve ser interpretada no conjunto de convites de um evento/pedido: a CELEBRAH pode, se D-03/D-04 aprovarem, compensar alguns convites consumidos e manter outros consumidos. Não significa devolver 0,25 ou 0,5 de uma unidade nem compensar parcialmente um único convite familiar/grupo.

**Modelo técnico recomendado:**
1. `invite_consumption_compensation_events` é uma entidade append-only separada do ledger de concessões e de `invite_delivery_events`.
2. Cada operação `compensation` aponta por FK tipada para exatamente um `link_generated` original e tem `quantity = 1`.
3. Um índice único parcial por tenant/evento/consumo original impede compensar duas vezes a mesma unidade.
4. Uma eventual `compensation_reversal` é um novo evento append-only que referencia a compensação original; índice único parcial impede reverter a mesma compensação mais de uma vez.
5. A tabela guarda ator, justificativa, timestamp do banco, chave idempotente, hash canônico e correlation ID. O servidor valida capability e elegibilidade; o cliente não grava diretamente.
6. A conta estável do evento é bloqueada antes da validação e gravação. Compensação e reversão, quando autorizadas, são atômicas com histórico/auditoria e atualizam apenas projeções derivadas.
7. A reconciliação calcula consumo líquido por unidade: primeira geração válida menos compensações válidas mais reversões válidas. O resultado não pode ser negativo.
8. Uma compensação não altera o evento original, não cria concessão no ledger, não aumenta `released_total`, não altera snapshot contratual e não representa reembolso financeiro.
9. Nova geração de link após revogação não é tratada como reuso nem como compensação; depende das decisões D-03/D-04/D-05 e deve ter operação própria se autorizada.

**Decisões comerciais ainda necessárias:** D-03/D-04 devem definir se compensação é permitida, motivos/condições, autoridade e possibilidade de reversão. Até lá, as tabelas/funções podem permanecer apenas como proposta documental; nenhuma compensação pode ser executada.

## 5. Separação de semânticas e fontes de verdade

| Operação | Origem autorizadora | Efeito contábil | Estado |
|---|---|---|---|
| Liberação inicial de 20 | snapshot inicial + sinal + evidência de prontidão | concessão no ledger | Regra D-01 aprovada; fundação ainda não implementada |
| Liberação final do pedido inicial | snapshot inicial + quitação válida + gate de pagamento/capability | concessão no ledger | D-02 aprovada; ativação depende da fundação e capabilities |
| Liberação de adicional | snapshot adicional + quitação daquele pedido | concessão no ledger | Regra comercial aprovada; fundação ainda não implementada |
| Consumo de convite | primeira geração do link pelo servidor conforme D-02 | histórico de geração/consumo separado | D-02 aprovada; implementação sujeita a revisão técnica e autorização |
| Compensação de consumo | evento de consumo elegível + política D-03/D-04 | crédito/compensação rastreável no cálculo de consumo líquido | Bloqueada |
| Compra/aditivo comercial | novo snapshot/aditivo aprovado | aumenta contratado; só vira liberado após condição financeira | Não é compensação |
| Correção técnica de projeção | fontes históricas reconciliadas + autorização própria | corrige projeção; não cria entitlement | Operação ainda não especificada |

A fonte de verdade contratual é o conjunto de snapshots imutáveis. A fonte de verdade de concessões liberadas é o ledger. O consumo permanece em histórico separado. Compensações precisam de histórico tipado próprio ou de uma extensão explicitamente definida do histórico de consumo. Projeções são derivadas e reconciliáveis.

## 6. Reconciliação proposta

Para cada evento, reconciliar no mínimo:

- `contracted_total`: soma dos snapshots válidos, incluindo o brinde único;
- `released_total`: soma das concessões efetivas, deduplicadas por origem;
- `gross_consumed_total`: soma dos consumos válidos;
- `compensated_consumption_total`: soma das compensações válidas e autorizadas, sem ultrapassar cada consumo de origem;
- `net_consumed_total = gross_consumed_total - compensated_consumption_total`;
- `available_to_send = released_total - net_consumed_total`.

As fórmulas acima são uma proposta de reconciliação. D-02 está aprovada para o marco de consumo; a ativação depende de implementação/testes autorizados. Compensação depende de D-03/D-04. Não permitir valor negativo, concessão acima do contratado ou compensação acima do consumo elegível. Divergência bloqueia nova liberação/consumo e exige revisão auditável; nunca corrigir saldo com UPDATE manual.

**Importante:** compensação de consumo não deve aumentar `released_total`; ela reduz o consumo líquido elegível. Assim, não se confunde com uma nova concessão comercial.

## 7. Idempotência — contrato técnico proposto

Cada operação mutável deve ter chave idempotente estável, escopo documentado e conteúdo canônico.

### 7.1 Escopo

- Sinal/quitação: tenant + pedido + marco financeiro + chave.
- Concessão inicial: tenant + evento + origem `initial-20`.
- Liberação final/adicional: tenant + snapshot contratual + marco de liberação.
- Consumo: tenant + evento + convidado/grupo + primeira geração do link; unicidade de negócio por convidado/grupo/evento, além da chave idempotente da requisição.
- Compensação/reversão: tenant + evento + evento original de consumo (ou compensação revertida) + tipo da operação + chave idempotente.
- Compensação: tenant + evento + consumo original + chave da operação de compensação.
- Aditivo/compra adicional: pedido/snapshot próprio e marco de pagamento/liberação; não compartilhar chave com compensação.

A chave deve ser criada ou validada no servidor e nunca ser usada como substituto de autorização.

### 7.2 Hash de payload canônico

Associar à chave um hash calculado no servidor sobre representação canônica dos campos semanticamente relevantes: tipo de operação, tenant, pedido/evento/snapshot/consumo de origem, quantidade, marco, moeda/valor quando financeiro, referência normalizada e versão do contrato de operação. Excluir campos voláteis como timestamp do cliente, ordem de propriedades JSON e correlation ID.

O algoritmo e a serialização devem ser definidos na implementação. Não confiar em hash calculado pelo navegador.

### 7.3 Comportamento

- Mesma chave + mesmo escopo + mesmo hash: retornar resultado persistido original sem novo efeito.
- Mesma chave + escopo ou hash divergente: retornar `IDEMPOTENCY_CONFLICT`; não alterar o registro original.
- Chave nova para marco já concluído: retornar estado de negócio já concluído, sem criar segundo evento/concessão.
- Timeout após commit: retry consulta a chave e retorna o resultado persistido.
- Timeout antes de commit: retry pode executar a operação uma vez, respeitando constraints e locks.
- Falha antes do commit: não deixar chave órfã nem efeitos parciais.
- Falha na auditoria: rollback de todos os efeitos obrigatórios.
- Não usar `ON CONFLICT DO NOTHING` sem comparar escopo, hash e resultado anterior.
- A política de retenção de chaves deve cobrir todo o período em que retries/replays possam ocorrer; não definir prazo sem requisito operacional e de privacidade aprovado.

## 8. Gates de implementação e questões não resolvidas

Antes de qualquer migration ou RPC:

1. Harmonizar a definição inicial do ledger com a seção 12.3 do modelo físico, eliminando `reference_id` polimórfico para concessões contratuais.
2. Aprovar D-03/D-04: se haverá compensação, quais motivos/condições, quem autoriza e se a reversão será permitida. A unidade técnica é indivisível; compensação parcial significa selecionar alguns convites dentre vários, não fracionar um convite.
4. Definir a entidade/evidência interna de prontidão que autoriza a tranche inicial e seu vínculo tipado.
5. Definir granularidade de recebimentos financeiros (um sinal/uma quitação ou múltiplos recebimentos) e unicidade de cada marco.
6. Aprovar capabilities separadas para confirmação financeira, compensação e eventual ajuste técnico; D-07 a D-10 continuam pendentes.
7. Validar todos os vínculos contra o schema real antes de propor constraints finais.
8. Implementar e testar somente em banco local descartável após ambiente Supabase CLI + Docker disponível.

## 9. Novos cenários de QA propostos

Todos pendentes de implementação e execução:

- LEDGER-01: concessão inicial/final sem snapshot tipado é rejeitada.
- LEDGER-02: concessão vinculada a snapshot de outro pedido/evento é rejeitada.
- LEDGER-03: concessão final sem evento financeiro válido do mesmo pedido é rejeitada.
- LEDGER-04: compensação sem referência tipada a consumo original é rejeitada.
- LEDGER-05: compensação de um consumo original registra exatamente uma unidade; fração de convite/grupo é rejeitada.
- LEDGER-06: compensação de um convite/grupo não pode exceder a única unidade elegível daquela origem.
- LEDGER-07: duas compensações concorrentes não ultrapassam o consumo elegível.
- LEDGER-08: segunda compensação integral para a mesma origem é rejeitada/idempotente.
- LEDGER-09: compensação de um subconjunto de convites em um evento não afeta os convites não selecionados; cada origem pode ser compensada no máximo uma vez.
- LEDGER-10: compensação não aumenta `released_total`; reduz somente consumo líquido.
- LEDGER-11: compra/aditivo adicional não pode usar rota/capability de compensação.
- LEDGER-12: ajuste de projeção não cria quota contratada nem liberada.
- IDEMP-01: mesma chave e mesmo payload retorna resultado original.
- IDEMP-02: mesma chave com hash/payload divergente retorna `IDEMPOTENCY_CONFLICT`.
- IDEMP-03: retry após timeout/commit não duplica pagamento, concessão ou compensação.
- IDEMP-04: duas chaves distintas para a mesma origem não contornam unicidade de negócio.
- IDEMP-05: falha de auditoria reverte evento, concessão/compensação e projeções.
- RECON-01: projeções reconciliam com snapshots, concessões, consumos e compensações.
- RECON-02: divergência ou saldo negativo bloqueia nova operação mutável e gera alerta auditável.

## 10. Estado final desta revisão

INT-04 tem agora uma **proposta técnica harmonizada**: consumo unitário indivisível, compensação tipada append-only por evento original, unicidade por origem e reversão como novo evento. A ativação continua bloqueada por D-03/D-04 e pela governança de capabilities. INT-05 permanece **aberto** até definição do escopo/hash completo e cardinalidade de recebimentos. D-02 está aprovada; este documento não aprova D-03/D-04 nem concede capabilities. Não há implementação de banco nem alteração remota nesta entrega.


## 11. Resultado da harmonização documental — 22/12/2026

A definição inicial do modelo físico foi harmonizada:
- `invite_quota_ledger` contém somente concessões efetivamente liberadas, com `quota_contract_id` obrigatório; o `reference_id` polimórfico foi removido.
- Os tipos genéricos `adjustment` e `refund` foram removidos do ledger de concessões.
- Pagamento de quitação é referência tipada separada para liberação final/adicional; a evidência de prontidão/sinal da tranche inicial permanece dependência de desenho.
- Compensação de consumo fica fora do ledger de concessões e referencia o evento de consumo original.
- CAP-10 tem proposta de renomeação para `quota.compensate_consumption`; não é grant nem aprovação.
- Adicional comercial segue novo snapshot e CAP-08/CAP-09; reconciliação de projeção não cria quota.

A harmonização fecha a inconsistência documental da definição inicial do ledger. A entidade proposta `invite_consumption_compensation_events` resolve tecnicamente a separação, a referência tipada e a prevenção de dupla compensação; a unidade é indivisível e a compensação parcial é seleção de convites distintos. **INT-04 fica tecnicamente especificado, mas sua ativação permanece bloqueada** por D-03/D-04 e governança de CAP-10. **INT-05 permanece aberto** quanto à cardinalidade de recebimentos e contrato de idempotência completo.
