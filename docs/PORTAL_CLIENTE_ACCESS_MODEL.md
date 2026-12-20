# Portal do Contratante — modelo de acesso e controle de convites

**Status:** proposta técnica para revisão; não aplicada ao banco e não conectada ao portal.
**Objetivo:** permitir que cada contratante administre somente os convites do evento contratado, sem receber acesso de membro à operação interna CELEBRAH.

## 1. Decisão arquitetural obrigatória

Não cadastrar o contratante em `memberships`. Essa tabela concede acesso de equipe ao tenant e às áreas administrativas. O contratante deve receber uma autorização separada, limitada a um evento/pedido específico.

O navegador nunca decide:
- tenant, evento ou pedido autorizado;
- quantidade de convites contratada ou bônus;
- saldo disponível;
- se um convite foi efetivamente enviado;
- se uma revogação devolve crédito.

Essas regras são validadas no servidor e reforçadas por RLS.

## 2. Entidades existentes que serão reutilizadas

- `orders`: pedido/contrato e estado comercial.
- `events`: evento vinculado ao cliente e ao tenant.
- `guests`: registro individual ou familiar, com `party_size` separado do número de convites.
- `invitations`: peça/página do convite do evento; não representa, por si só, cada envio a uma família.
- `activity_logs`: auditoria interna; não deve expor dados pessoais desnecessários.

Não usar `memberships` para contratantes nem expor acesso direto anônimo às tabelas operacionais.

## 3. Estrutura adicional proposta

### 3.1 `event_customer_access`

Uma autorização por usuário autenticado, pedido e evento:
- `id`, `tenant_id`, `event_id`, `order_id`, `user_id`;
- `status`: `invited`, `active`, `revoked`;
- `created_at`, `activated_at`, `revoked_at`.

Restrições:
- FK composta para impedir cruzamento de tenant/evento/pedido;
- unicidade para evitar concessões duplicadas;
- acesso de leitura e escrita limitado ao evento autorizado;
- somente função server-side com autorização de equipe pode criar/revogar acesso;
- o usuário não pode conceder acesso a si mesmo nem alterar o próprio escopo.

### 3.2 `event_invitation_quota`

Entitlement calculado a partir do contrato confirmado, nunca enviado pelo browser:
- `tenant_id`, `event_id`, `order_id`;
- `base_quota`, `bonus_quota`, `additional_quota`;
- `status` e datas de vigência;
- origem/referência do contrato e registro de quem confirmou.

A regra comercial aprovada prevê pacote-base de 100, bônus único +20 e blocos adicionais de +30/+50/+100. O valor efetivo do evento só será registrado após confirmação do pacote/contrato daquele cliente.

### 3.3 `invitation_quota_ledger`

Livro-razão imutável para consumo e ajustes:
- `tenant_id`, `event_id`, `guest_id`, `order_id`;
- `entry_type`: `consume`, `refund`, `adjustment`;
- `quantity` (inteiro positivo), `reason`, `reference_entry_id`;
- `created_by`, `created_at`.

Consumo deve ocorrer numa transação server-side, com bloqueio/controle de concorrência, somente quando o contratante confirmar que compartilhou o convite. Reenvio não consome novamente. Rascunho não consome. Revogação não estorna automaticamente; ajuste exige permissão da equipe, justificativa e referência ao lançamento original.

## 4. Fluxo proposto

1. Equipe cria pedido e vincula cliente/evento.
2. Após confirmação comercial explícita, equipe registra entitlement de convites.
3. Função server-side envia convite de acesso seguro ao e-mail confirmado do contratante.
4. Após autenticação, o servidor verifica `event_customer_access` e limita todas as operações ao evento autorizado.
5. Contratante cadastra/edita rascunhos de convites familiares; pessoas do grupo ficam em `party_size`.
6. Ao confirmar compartilhamento, função server-side registra consumo único no ledger.
7. RSVP altera a resposta do grupo e os contadores de pessoas; não altera a cota de convites.
8. Toda alteração sensível gera auditoria sem registrar tokens ou dados pessoais completos.

## 5. Decisões pendentes que precisam de aprovação comercial

As recomendações abaixo são padrões propostos, não decisões já aplicadas ao banco:

| ID | Questão | Recomendação inicial |
|---|---|---|
| D-01 | Qual situação comercial libera a cota? | Somente após confirmação explícita da equipe no pedido; não inferir automaticamente de pagamento parcial ou status genérico. |
| D-02 | O que significa convite enviado? | Contratante confirma que compartilhou; isso registra ação, não comprova entrega pelo WhatsApp. |
| D-03 | Revogar convite devolve crédito? | Não automaticamente. |
| D-04 | Quem pode corrigir crédito? | Somente equipe autorizada, com motivo e auditoria. |
| D-05 | Convite revogado pode ser reativado? | Não no MVP; criar novo envio/registro conforme regra aprovada. |
| D-06 | Como liberar primeiro acesso? | Convite de autenticação/recuperação seguro; nunca senha temporária em texto simples. |

## 6. Segurança, privacidade e testes obrigatórios

- Não usar chave `service_role` no navegador.
- RLS deve validar usuário + evento + pedido + tenant; não basta esconder botões.
- Testar contratante A lendo, inserindo, alterando e excluindo dados do evento B: tudo deve ser negado.
- Testar usuário sem sessão, acesso revogado e sessão de equipe.
- Testar duas confirmações simultâneas perto do limite da cota: nunca permitir saldo negativo ou consumo duplicado.
- Tokens devem ser opacos, com hash no banco, expiração/revogação e limites de tentativa.
- Não enviar mensagens reais durante QA.
- Dados de eventos infantis exigem revisão de privacidade, minimização e melhor interesse antes de uso real.

## 7. Fora do escopo desta proposta

Nenhuma migration foi criada/aplicada por este documento. Não houve criação de usuários Auth, envio de e-mail, conexão remota, deploy, publicação ou despesa. O protótipo segue sem dados reais e não deve ser enviado a clientes.

## 8. Próxima sequência técnica

1. Aprovar as regras comerciais D-01 a D-06.
2. Transformar o modelo em migrations aditivas e testes pgTAP.
3. Implementar funções server-side de provisionamento, acesso, cota e consumo.
4. Implementar Auth e rotas protegidas.
5. Conectar o portal e testar isolamento/concorrência ponta a ponta.
6. Homologar com evento fictício antes de liberar a qualquer contratante.
