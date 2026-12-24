# Especificação de evidências e histórico financeiro — Painel CELEBRAH

**Data:** 22/12/2026  
**Status:** proposta técnica para revisão; não é migration nem autorização para alterar banco remoto.  
**Branch:** `feature/painel-cliente-mvp`  
**Relacionados:** `PAINEL_CLIENTE_PAYMENT_QUOTA_TRANSACTION_DESIGN.md`, `PAINEL_CLIENTE_PHYSICAL_DATA_MODEL.md`, `PAINEL_CLIENTE_DECISION_REGISTER.md`, `PAINEL_CLIENTE_OPERATION_AUTHORIZATION_MATRIX.md`, `INTERNAL_CAPABILITY_CATALOG_GOVERNANCE.md`.

## 1. Objetivo e limites

Definir um contrato auditável para registrar recebimentos associados a pedidos, com separação entre sinal e quitação, identificação mínima da evidência, idempotência e preservação do histórico.

Esta especificação:
- não escolhe banco, gateway, adquirente, Pix, boleto, cartão ou outro meio de pagamento;
- não presume integração automática nem confirmação por webhook;
- não define preços, parcelas, vencimentos, multas ou política de cobrança;
- não aprova cancelamento, estorno, reembolso, chargeback ou restituição de convites;
- não cria tabelas, funções, policies, grants ou migrations;
- não transforma um comprovante enviado ou uma observação digitada em prova automática de recebimento.

Os registros descritos são eventos internos de controle. A confirmação é uma declaração administrativa de que a CELEBRAH verificou o recebimento, sob responsabilidade de ator autorizado.

## 2. Regras já aprovadas que esta especificação deve respeitar

1. O sinal recebido autoriza iniciar a produção; não libera a cota completa.
2. Convite e painel prontos permitem à equipe autorizada liberar uma única tranche de 20 convites por evento.
3. Depois do consumo dos 20, novos compartilhamentos ficam bloqueados até a quitação ser confirmada administrativamente, preservados os bloqueios de D-02.
4. Somente equipe CELEBRAH autorizada confirma a quitação. O contratante não altera estado financeiro nem quota.
5. A quitação do pedido inicial libera somente a parcela restante do snapshot inicial (100 na contratação padrão 100 +20).
6. Pedido adicional libera somente sua própria quantidade, após quitação daquele pedido.
7. O brinde +20 é único por evento; adicionais não o repetem.
8. O ledger é append-only; correções não apagam nem reescrevem eventos anteriores.
9. `orders.status = 'paid'` isoladamente não comprova quitação e não pode disparar concessão.
10. CAP-09 (`quota.release_paid_order`) é system-only, consequência da CAP-08 na mesma transação; não é grant humano nem RPC manual.

## 3. Vocabulário e distinções obrigatórias

| Termo | Significado | Efeito |
|---|---|---|
| Evidência informada | Referência/observação apresentada à equipe | Nenhum efeito automático |
| Recebimento de sinal registrado | Evento interno confirmado por ator autorizado | Autoriza produção, sem liberar quota |
| Quitação confirmada | Evento interno que registra a verificação do pagamento integral do pedido | Dispara, na mesma transação, a liberação elegível daquele pedido |
| Pedido marcado como pago | Estado/projeção comercial genérica | Nunca é evidência suficiente por si só |
| Concessão de quota | Lançamento no ledger após os marcos aplicáveis | Aumenta a quota liberada |
| Compensação | Evento futuro de correção que referencia o evento original | Bloqueado até aprovação de D-03/D-04 e política financeira |

Não usar “comprovante anexado”, “cliente informou que pagou” ou “status pago” como sinônimos de recebimento confirmado.

## 4. Registro financeiro proposto

A tabela `order_payment_events` já aparece como entidade proposta no modelo físico. Os campos finais e tipos devem ser validados contra o schema real antes de qualquer migration. O registro deve ser append-only para a aplicação.

### 4.1 Campos lógicos mínimos

| Campo lógico | Obrigatoriedade | Finalidade |
|---|---|---|
| identificador do evento | Obrigatório | Identidade imutável do registro |
| tenant e pedido | Obrigatório | Escopo comercial exato |
| evento | Obrigatório quando o pedido estiver vinculado a evento | Reconciliação com a quota |
| marco financeiro | Obrigatório | Distinguir `deposit_received` de `balance_confirmed` |
| valor e moeda | Obrigatório para um recebimento confirmado | Registrar o valor efetivamente verificado, sem confiar em valor do navegador |
| referência mínima | Obrigatória conforme política interna | Identificar o recebimento sem guardar credenciais ou dados bancários sensíveis |
| ator confirmador | Obrigatório para confirmação administrativa | Identidade obtida no servidor, nunca aceita do payload |
| instante de confirmação | Obrigatório | Timestamp gerado pelo banco |
| chave de idempotência | Obrigatória | Impedir duplicação em repetição/concorrência |
| estado do evento | Obrigatório | Distinguir confirmado de eventual estado de revisão, se este vier a ser aprovado |
| observação/justificativa | Condicional | Contexto operacional mínimo, sem dados sensíveis |
| correlation ID | Recomendado | Relacionar chamada, auditoria e efeitos transacionais |
| referência de evento anterior | Condicional | Correção futura, somente após política aprovada |

**Proposta de armazenamento monetário:** usar inteiro em unidade mínima da moeda (centavos para BRL), evitando aritmética de ponto flutuante. A moeda e a precisão devem ser explícitas no registro. O sistema deve validar a moeda permitida pela operação comercial; não aceitar conversão implícita.

O valor esperado deve ser calculado no servidor a partir do snapshot/condições comerciais confirmadas. A confirmação não pode aceitar um valor arbitrário enviado pelo navegador como quitação integral. Para cada recebimento confirmado, `amount_cents` e `currency_code` devem ser obrigatórios; o valor deve ser positivo. A referência externa pode ser nula quando houver observação operacional não vazia, mas pelo menos um dos campos `payment_reference` ou `notes` deve conter informação mínima após normalização. Essa regra concilia a exigência de D-01 por referência/observação mínima com o modelo físico, sem exigir um identificador de provedor ainda não definido. Se houver pagamento parcial, diferença, tarifa ou divergência, a operação deve falhar e ir para revisão humana; não criar regra automática de saldo parcial nesta especificação.

### 4.2 Referência do pagamento

A referência deve ser suficiente para a equipe localizar a evidência em seu processo financeiro, mas não deve conter:
- número completo de cartão, CVV, senha, token ou credencial;
- senha bancária, chave privada ou código de autenticação;
- dados completos de conta bancária;
- dados pessoais desnecessários de terceiros.

A plataforma de pagamento, instituição, identificador externo ou comprovante poderão ser armazenados apenas se futuramente houver uma decisão e uma integração específicas. Até lá, manter referência textual curta e observação mínima, sem assumir um formato de provedor.

Não exigir upload de comprovante como requisito técnico nesta etapa. Se um dia houver arquivo, ele precisará de política própria de Storage, acesso, retenção, malware scanning e proteção de dados.

## 5. Operações financeiras

### 5.1 Registrar recebimento de sinal — CAP-07

A operação deve:
1. derivar ator de `auth.uid()`;
2. validar membership interno ativo e CAP-07 no escopo do pedido;
3. bloquear e reler o pedido, validando tenant, cliente, evento e estado;
4. validar referência e valor recebido conforme os critérios comerciais aprovados;
5. inserir evento `deposit_received` com chave idempotente;
6. registrar auditoria na mesma transação;
7. atualizar, se necessário, somente projeções derivadas e reconciliáveis;
8. confirmar a transação sem inserir concessão no ledger.

O evento de sinal autoriza a etapa de produção prevista em D-01, mas não concede os 20 iniciais por si só. A liberação dos 20 é uma operação separada, sujeita à prontidão verificável e CAP-06.

### 5.2 Confirmar quitação do pedido — CAP-08 + CAP-09 system-only

A operação deve:
1. derivar ator autenticado no servidor;
2. validar membership interno ativo, CAP-08 e escopo exato do pedido;
3. bloquear a conta de quota do evento e reler pedido/snapshot;
4. calcular no servidor o valor esperado e a quantidade ainda não liberada daquele snapshot;
5. validar a evidência e a declaração administrativa de recebimento integral;
6. inserir evento `balance_confirmed` append-only com idempotência;
7. inserir, na mesma transação, a concessão de quota correspondente ao pedido/snapshot, pela consequência system-only CAP-09;
8. atualizar projeções derivadas e inserir auditoria;
9. confirmar tudo atomicamente.

Se o pedido inicial seguir o padrão de 100 contratados +20 de brinde, os 20 iniciais já liberados não podem ser concedidos de novo; a quitação libera apenas os 100 contratados restantes. Para um adicional, liberar somente a quantidade daquele adicional, sem brinde.

Se qualquer etapa falhar — inclusive ledger, auditoria, constraint ou atualização de projeção — toda a transação deve sofrer rollback. Não deixar evento de quitação sem o efeito de quota correspondente, nem quota liberada sem o evento financeiro válido.

**Gate preservado:** D-02 foi aprovada comercialmente em 23/12/2026: o consumo ocorre na primeira geração do link pelo servidor, uma unidade por convite individual ou familiar/grupo. A pré-condição de consumo integral dos 20 iniciais depende, porém, da implementação dessa operação, com idempotência, concorrência, validação de quota e testes E2E aprovados. Enquanto a operação não estiver implementada, testada e autorizada, a confirmação/liberação final não pode ser ativada.

## 6. Idempotência e concorrência

A chave de idempotência deve ser única no escopo definido para cada pedido e marco financeiro. A chave deve ser criada/validada no servidor e vinculada ao conteúdo canônico da operação.

- Mesma chave + mesmo pedido, marco, valor, moeda e referência normalizada: retornar o resultado já registrado, sem novo evento nem nova concessão.
- Mesma chave + conteúdo divergente: retornar `IDEMPOTENCY_CONFLICT`.
- Nova chave para marco já confirmado: retornar estado já confirmado, sem duplicar evento ou ledger.
- Duas confirmações concorrentes: exatamente um evento financeiro confirmado e uma concessão elegível.
- Retry após timeout: consultar o resultado pela chave antes de tentar novo efeito.
- Não usar `ON CONFLICT DO NOTHING` sem comparar o registro existente com o conteúdo da operação.

Constraints únicas no banco são a barreira final; validação somente na aplicação não é suficiente. Todas as operações de pagamento/quota devem respeitar a ordem de locks definida em `PAINEL_CLIENTE_PAYMENT_QUOTA_TRANSACTION_DESIGN.md`.

## 7. Auditoria e imutabilidade

Cada confirmação deve permitir responder:
- qual tenant, pedido e evento foram afetados;
- se foi sinal ou quitação;
- qual valor/moeda foi confirmado;
- qual referência mínima foi registrada;
- quem confirmou e com qual capability/escopo;
- quando ocorreu, segundo timestamp do banco;
- qual chave idempotente/correlation ID identificou a operação;
- qual concessão de quota foi gerada como consequência, quando aplicável.

A trilha deve ser append-only para papéis da aplicação. Não permitir UPDATE/DELETE de eventos financeiros confirmados, concessões ou eventos de auditoria. Correções futuras devem ser novos eventos relacionados, sem sobrescrever o original.

Acesso de leitura deve seguir princípio do menor privilégio. Contratante pode receber apenas um resumo comercial/financeiro do próprio pedido, se isso vier a ser definido no produto; não recebe acesso irrestrito à referência interna, logs ou dados de outros pedidos.

## 8. Cancelamentos, estornos, reembolsos e chargebacks — fora do MVP

Nenhum fluxo de cancelamento, estorno, reembolso, chargeback, devolução de dinheiro ou restauração de quota está aprovado por este documento.

Até decisão comercial e financeira formal:
- não criar tipos de evento ativos que revertam pagamento ou quota;
- não apagar nem alterar confirmação anterior;
- não restaurar convites automaticamente;
- não inferir que reembolso cancela consumo;
- não permitir ajuste manual do ledger;
- encaminhar divergências para revisão humana fora do fluxo automatizado.

Uma decisão futura deverá especificar, no mínimo: autoridade e segregação de funções; evidência e motivo; relação com pedido e evento; tratamento de pagamento parcial; estado dos convites já compartilhados/consumidos; eventual saldo negativo; compensação append-only; prazo e comunicação ao cliente; tratamento de taxas e chargebacks; testes concorrentes e auditoria. D-03/D-04 e governança de capabilities permanecem gates.

## 9. Testes de aceitação adicionais

1. Registrar sinal válido não insere concessão no ledger.
2. Sinal não pode ser registrado por contratante, anon ou equipe sem CAP-07.
3. CAP-07 limitada ao pedido A não autoriza registrar sinal no pedido B.
4. Referência ausente ou conteúdo sensível proibido é rejeitado.
5. Valor/moeda incompatível com o snapshot não confirma quitação.
6. Um pedido com pagamento parcial não é tratado como integralmente quitado.
7. `orders.status='paid'` sem evento financeiro válido não libera quota.
8. Quitação sem CAP-08 é negada, inclusive por RPC direta.
9. CAP-08 para pedido A não libera snapshot do pedido B.
10. CAP-09 não pode ser concedida a usuário nem chamada como ação manual.
11. Confirmação válida gera evento financeiro, concessão e auditoria na mesma transação.
12. Falha ao inserir ledger ou auditoria reverte evento financeiro e projeções.
13. Mesma chave e conteúdo equivalente retorna o resultado original.
14. Mesma chave e conteúdo divergente retorna `IDEMPOTENCY_CONFLICT`.
15. Duas chamadas concorrentes não duplicam confirmação ou quota.
16. Retry após timeout não gera segundo lançamento.
17. O pedido inicial libera apenas a diferença ainda não liberada do seu snapshot.
18. Pedido adicional quitado libera apenas sua própria quantidade.
19. O brinde +20 não é criado em pedido adicional.
20. Eventos confirmados não podem ser atualizados/apagados por papéis da aplicação.
21. Cancelamento/reembolso não possui efeito automático enquanto não houver decisão aprovada.
22. Dados financeiros de um tenant/pedido não são visíveis a outro cliente ou equipe sem escopo.

## 10. Pendências e portões

Antes de qualquer implementação:
1. aprovar a governança de capabilities, inclusive quem recebe CAP-08, substituição e eventual dupla aprovação;
2. validar o esquema físico e nomes/tipos de campos contra o schema real;
3. definir critérios comerciais para valor esperado, pagamento parcial/divergência e referência mínima;
4. validar a implementação técnica de D-02 e fechar as demais decisões que bloqueiam a ativação da liberação final;
5. decidir formalmente se cancelamento/reembolso permanecerá fora do MVP ou terá política própria;
6. criar migrations apenas em banco local descartável, com Supabase CLI disponível;
7. testar RLS, grants, idempotência, concorrência, rollback e trilha de auditoria;
8. manter Supabase remoto, Auth real, deploy, merge e publicação sem alterações até autorização explícita.

## 11. Estado desta entrega

Documento proposto para revisão. Não houve alteração de schema, migration, função, policy, grant, Auth, Storage, dados ou configuração do Supabase remoto. Não houve merge, deploy ou publicação.


## 12. Reconciliação com o modelo físico — 22/12/2026

A entidade proposta `order_payment_events` deve registrar `amount_cents` positivo e `currency_code` explícito em todo recebimento confirmado. Pelo menos um entre `payment_reference` e `notes` deve ser não vazio; nenhum dos campos pode conter credenciais ou dados bancários sensíveis. O modelo físico deve refletir esses requisitos como constraints, após validação de schema. A capability CAP-08 usa o nome canônico `payment.confirm_balance`.
