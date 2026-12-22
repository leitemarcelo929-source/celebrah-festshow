# Contrato de dados e estados — Painel do Cliente

**Status:** especificação para revisão técnica; ainda não é migration nem implementação.  
**Branch:** `feature/painel-cliente-mvp`  
**Data:** 20/12/2026

## 1. Princípios que não podem ser violados

1. A cota é direito comercial derivado de pedido/contrato confirmado; nunca é informada ou alterada pelo navegador.
2. A unidade de consumo é um convite/grupo enviado. `party_size` conta pessoas e nunca reduz a cota.
3. Rascunhos não consomem cota.
4. O consumo e a trilha de auditoria devem ser gravados atomicamente no servidor.
5. Um contratante só acessa o evento/pedido explicitamente autorizado, mesmo que outros eventos estejam no mesmo tenant.
6. Não apagar ou reescrever silenciosamente histórico de envio/consumo.
7. Qualquer alteração de entitlement (bônus ou bloco adicional) precisa de origem e ator autorizados.

## 2. Conceitos e responsabilidades

### Pedido e entitlement (direito de uso)
O pedido confirmado é a fonte comercial. O entitlement do evento deve guardar uma fotografia da cota autorizada, sem depender do catálogo de preços que pode mudar no futuro.

Composição aprovada:
- Base do pacote: 100 convites.
- Brinde CELEBRAH +20: concessão única na contratação inicial por evento, registrada separadamente dos 100 convites contratados. Pedidos adicionais do mesmo evento recebem brinde zero.
- Blocos adicionais: +30, +50 ou +100, cumulativos e sem limite máximo; volumes fora desses blocos ou muito grandes exigem proposta personalizada.
- Preço dos adicionais: (preço do pacote inicial ÷ 100 convites contratados) × quantidade do bloco × fator: +30 = 100%; +50 = 85%; +100 = 70%. Os 20 de brinde não entram no divisor; cada compra adicional usa o fator do seu bloco e não recebe novo brinde.
- Saldo disponível = créditos concedidos e válidos menos consumos válidos.
- Cada concessão deve registrar tipo, quantidade, pedido/evento, motivo, referência comercial, ator, data e eventual estorno. Não aceitar valor arbitrário do frontend.

### Convite/grupo e pessoas
Um registro representa um destinatário individual ou uma família/grupo:
- Responsável/nome de exibição e telefone.
- `party_size`: número de pessoas representadas.
- RSVP do grupo.
- Estado de entrega do convite e histórico de eventos de entrega.
- Identidade do evento e do pedido/entitlement aplicável.

Não transformar cada acompanhante em um convite separado. Um grupo com quatro pessoas consome uma unidade quando enviado.

### Acesso do contratante
O vínculo do contratante deve apontar para um pedido/evento específico e para uma identidade autenticada. Não conceder membership geral no tenant para dar acesso ao painel. A equipe CELEBRAH continua usando memberships e papéis internos.

A primeira versão deve usar conta autenticada provisionada pela equipe CELEBRAH, com recuperação de senha pelo fluxo oficial de Auth. O cadastro público livre fica desabilitado. A forma de convite/entrega inicial de acesso será fechada antes da implementação de Auth e SMTP.

## 3. Estados de entrega

Estados recomendados:
- `draft`: cadastro ainda não enviado; não consome.
- `sent`: envio efetivamente confirmado pelo fluxo de compartilhamento controlado; consome uma unidade.
- `cancelled`: cancelado antes do envio; não consome.
- `revoked`: envio anterior invalidado por ação autorizada; não apaga o fato histórico de que houve envio.

Transições permitidas:
- `draft -> sent`: somente operação server-side autorizada, se houver saldo.
- `draft -> cancelled`: cliente autorizado ou equipe.
- `sent -> revoked`: somente equipe autorizada, com motivo obrigatório; a política comercial de devolver ou não a unidade deve ser explícita e auditada.
- `sent -> sent`: reenvio não cria novo consumo; registrar tentativa adicional separadamente.
- `revoked -> sent`: somente equipe, se reativação for permitida, com validação de saldo e novo evento de auditoria.
- Não permitir edição direta do estado pelo cliente nem transição arbitrária enviada em payload.

**Importante:** abrir o WhatsApp ou clicar em um link não prova que a mensagem foi entregue. Para o MVP, o produto deve definir com clareza o que significa “enviado”: a confirmação explícita de compartilhamento pelo usuário no fluxo do painel. Se houver integração oficial futura, substituir/estender a confirmação manual por retorno verificável do provedor. Não afirmar entrega técnica quando só houve abertura do WhatsApp.

## 4. Regra transacional de consumo

A operação `confirmar_envio` deve executar no servidor, em uma única transação:
1. Validar JWT e identidade por Auth.
2. Validar vínculo ativo do contratante com aquele evento/pedido, ou papel interno apropriado.
3. Carregar entitlement do evento e bloquear a linha/registro de saldo para serializar envios concorrentes.
4. Confirmar que o destinatário pertence ao evento autorizado e está em estado `draft`.
5. Calcular saldo usando concessões válidas menos consumos válidos; ignorar valores enviados pelo navegador.
6. Se saldo for zero, recusar sem alterar o convite.
7. Registrar o evento de envio/consumo com ator, timestamp, origem e chave de idempotência.
8. Alterar estado atual para `sent` e confirmar tudo junto.

A operação deve ser idempotente: repetição com a mesma chave não pode consumir duas unidades. Duas requisições concorrentes no último crédito só podem resultar em um envio confirmado. A outra deve receber erro controlado de cota insuficiente.

## 5. Ajustes, exclusões e estornos

- Editar nome/telefone/`party_size` não altera consumo.
- Excluir rascunho pode ser permitido ao contratante e não altera saldo.
- Excluir um registro enviado não pode apagar o histórico. Deve virar revogação/arquivamento auditável.
- Não devolver automaticamente cota por apagar ou revogar envio.
- Devolução de cota, correção de envio duplicado ou cortesia exige operação da equipe com motivo, referência ao consumo original e trilha de auditoria.
- Reenvio do mesmo convite não consome novamente.
- Alterar RSVP não altera cota.

## 6. Indicadores do painel

Exibir separadamente:
- Cota autorizada total.
- Convites em rascunho.
- Convites enviados (consumo atual).
- Saldo disponível.
- Pessoas cadastradas nos grupos.
- Pessoas confirmadas, calculadas a partir de `party_size` dos grupos enviados com RSVP confirmado.
- Respostas pendentes e recusas, contando convites/grupos e, se desejado, pessoas em indicador separado.

Não somar rascunhos no total de enviados nem confundir convites com pessoas.

## 6A. Liberação comercial em duas etapas (decisão aprovada em 22/12/2026)

- O sinal autoriza o início da produção; não libera a quota completa do painel.
- Quando o convite e o painel estiverem prontos, a CELEBRAH libera 20 convites iniciais.
- Ao consumir os 20, novos compartilhamentos ficam bloqueados automaticamente. Rascunhos e dados são preservados.
- A CELEBRAH registra a quitação do saldo em ação administrativa restrita. O registro guarda operador, data/hora, pedido/evento e referência mínima do pagamento, com auditoria.
- Somente após essa confirmação administrativa o sistema concede e libera o restante da quota contratada.
- O cliente não pode registrar quitação nem alterar saldo.
- Os 20 iniciais fazem parte da quota total. No pacote-base de 120, a primeira etapa libera 20 e a quitação libera os 100 restantes. Blocos adicionais contratados integram a parcela final, salvo regra específica no pedido.
- Sem saldo liberado, o sistema bloqueia compartilhamentos com aviso claro, sem apagar rascunhos, convidados ou histórico.

## 7. Estruturas lógicas a implementar (nomes consolidados para a próxima revisão SQL)

Não criar ainda; os nomes e normalização serão definidos no desenho SQL:
- **event_client_access**: identidade autenticada, pedido, evento, estado do acesso e datas.
- **invite_quota_contracts**: snapshot imutável da quantidade contratada em cada pedido/evento, separando base, brinde único e adicionais.\n- **invite_quota_ledger**: ledger append-only somente de concessões efetivamente liberadas e compensações autorizadas; cada lançamento preserva o pedido/evento de origem e chave idempotente.
- **invite_quota_accounts**: uma linha estável por evento (tenant + event), sem `order_id`, para agregar todos os pedidos e serializar operações concorrentes; não é fonte contábil do saldo. Elegibilidade de liberação é verificada por pedido.
- **invite_delivery_events**: histórico append-only de envio, reenvio, revogação e correção, com ator, motivo, idempotência.
- **guest delivery projection**: estado atual do destinatário/grupo, associado ao evento e ao entitlement.

As tabelas atuais `orders`, `order_items`, `events` e `guests` devem ser reaproveitadas onde fizer sentido; não duplicar cliente, pedido ou evento. Uma tabela nova só será criada se houver necessidade demonstrada e testes cobrindo sua integridade.

## 8. Matriz mínima de autorização

| Ator | Escopo | Ações |
|---|---|---|
| Sem sessão | Nenhum | Nenhum acesso ao painel/dados operacionais |
| Contratante autenticado | Somente evento/pedido vinculado | Ver painel, gerenciar rascunhos, confirmar envio no fluxo autorizado, editar dados permitidos e responder/acompanhar RSVP |
| Operador CELEBRAH | Tenant autorizado | Suporte operacional, conforme papel |
| Owner/admin CELEBRAH | Tenant autorizado | Conceder blocos, corrigir/revogar envios e administrar acessos, sempre auditado |
| Outro contratante | Outro evento | Nenhum acesso cruzado, inclusive por troca de UUID na URL ou payload |

O escopo do contratante não deve herdar permissões de `memberships`.

## 9. Testes de aceite a escrever antes da migration

### Cota e transações
- Pacote-base elegível gera 100 + bônus único de 20, sem duplicar o bônus em reprocessamento.
- Blocos +30/+50/+100 somam corretamente e somente após autorização comercial.
- Pedido não confirmado não libera cota.
- Criar/editar rascunho não consome.
- Confirmar envio consome exatamente 1.
- Família com quatro pessoas consome 1 e soma quatro pessoas.
- RSVP não altera saldo.
- Reenvio idempotente não consome de novo.
- Sem saldo, envio é recusado sem mutação.
- Duas chamadas simultâneas para o último crédito: exatamente uma vence.
- Revogação não apaga o evento original e não devolve crédito automaticamente.
- Devolução exige papel interno, motivo e referência ao consumo original.

### Isolamento e acesso
- Contratante A não lê, cria, altera, remove ou envia convite no evento B.
- Trocar UUID de evento/pedido no caminho ou payload não amplia acesso.
- Contratante não consegue ler outros pedidos do mesmo tenant.
- Usuário sem sessão é recusado.
- Contratante suspenso/permissão revogada perde acesso em nova operação.
- Papel/tenant/evento enviado pelo navegador não é confiável.
- Operador/owner só executa ações internas conforme papel e tenant.

### Auditoria e integridade
- Toda concessão/ajuste/consumo/revogação registra ator, data, motivo e origem.
- Cliente não pode inserir, atualizar ou apagar registros de ledger diretamente.
- Falha na auditoria reverte o consumo.
- IDs e tokens não substituem autorização server-side.
- Logs não armazenam senha, JWT, token em claro ou telefone completo sem necessidade.

## 10. Gates antes de produção

- Migration revisada e aplicada somente em ambiente local descartável.
- Testes pgTAP novos aprovados, incluindo concorrência e tentativas negativas.
- Auth E2E e recuperação de acesso aprovadas.
- Testes de isolamento por evento aprovados.
- Revisão de privacidade para dados de crianças e responsáveis.
- Nenhum segredo privilegiado no frontend.
- Revisão de advisors e policies.
- Aprovação explícita antes de criar/usar projeto remoto, incorrer em custo ou publicar.

## 11. Decisões ainda abertas antes da implementação

1. **Definição operacional de “enviado”:** no MVP será confirmação explícita de compartilhamento pelo cliente no painel, sem afirmar que o WhatsApp entregou a mensagem.
2. **Revogação e crédito:** proposta segura é não devolver cota automaticamente; somente equipe pode autorizar estorno auditado.
3. **Acesso inicial:** proposta é conta provisionada pela CELEBRAH, sem cadastro público. Fluxo de convite e recuperação depende de configuração segura de Auth/e-mail.

Estas decisões devem ser confirmadas no processo de homologação, antes de ativar as operações reais. A especificação não altera o banco nem habilita o painel.


## 6B. Auditoria de pagamento e liberação da quota

O estado de pagamento não deve ser representado apenas por um campo editável em `orders`. A regra faseada requer registrar fatos distintos e auditáveis:

- recebimento do sinal, que autoriza o início da produção;
- liberação da tranche inicial de 20 após confirmação interna de que convite e painel estão prontos;
- recebimento/confirmação do saldo restante por membro da equipe com permissão financeira;
- concessão idempotente da quota final, calculada pelo servidor a partir dos itens contratados.

O desenho físico deverá prever histórico append-only de eventos de pagamento/confirmação, ligado por FK ao pedido e ao tenant, com tipo de marco, referência mínima, valor/observação quando estritamente necessário, ator autenticado, timestamp e chave de idempotência. Não armazenar dados completos de cartão, credenciais bancárias ou comprovantes com dados sensíveis sem necessidade e política de retenção definida. O cliente recebe apenas um estado resumido e não pode inserir/editar esses eventos.

A concessão da tranche inicial e a confirmação do saldo devem ocorrer em transações idempotentes, sincronizadas com a conta estável de quota e o ledger. A confirmação financeira deve gravar auditoria e concessão final atomicamente; falha em qualquer etapa reverte tudo. A quota liberada deve ser distinta da quota total contratada para que o painel explique claramente o bloqueio temporário.

**Compatibilidade com o schema atual:** `orders.status` possui os estados gerais `draft`, `awaiting_payment`, `paid`, `in_production`, `delivered`, `cancelled` e `refunded`; não representa por si só sinal recebido, saldo pendente e tranche liberada. `payment_terms` é texto livre e não substitui um histórico financeiro estruturado. A próxima revisão SQL deve definir a modelagem sem reinterpretar silenciosamente os estados existentes.


## 6C. Precedência entre quota contratada e quota liberada

Para evitar que a cota total seja interpretada como saldo imediatamente utilizável, o contrato de dados deve expor conceitos separados:

- `contracted_total`: total contratado, calculado dos itens do pedido (100 base + Meta CELEBRAH +20 quando elegível + blocos adicionais).
- `released_total`: total já liberado pelo backend no estágio atual.
- `consumed_total`: convites com compartilhamento inicial confirmado e consumo válido.
- `available_to_send`: `released_total - consumed_total`, nunca negativo.

A primeira concessão é exatamente 20 quando a equipe confirma que convite e painel estão prontos. A parcela final do pedido inicial é calculada a partir do snapshot inicial menos o que já foi liberado (no pacote padrão, 100 restantes após a tranche de 20). Cada pedido adicional só libera sua própria quantidade quando o pagamento daquele pedido for confirmado pela equipe; quitar o pedido inicial não libera adicionais ainda não pagos. O frontend recebe os valores de leitura; não envia valores para conceder ou alterar quota.

**Precedência:** este contrato substitui qualquer leitura dos trechos anteriores que pudesse sugerir que base, bônus e blocos ficam integralmente disponíveis antes da confirmação administrativa do saldo. O total contratado pode ser exibido como informação, mas o indicador de saldo utilizável deve refletir apenas `available_to_send`.
