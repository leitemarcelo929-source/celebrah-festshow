# Análise do schema atual — requisitos do Painel do Cliente

**Status:** análise estática das migrations existentes na branch; nenhuma migration foi criada ou aplicada.  
**Base examinada:** `20261128150000_initial_core.sql`, `20261128170000_add_fk_indexes.sql`, `20261128190000_guard_order_items.sql`, `20261128200000_reconcile_order_totals.sql`.

## 1. O que já existe e pode ser reaproveitado

| Objeto atual | Campos relevantes | Uso possível no portal | Lacuna |
|---|---|---|---|
| `tenants` | `id`, `status` | Organização proprietária dos dados | Não identifica o contratante final |
| `memberships` | `tenant_id`, `user_id`, `role` | Acesso da equipe CELEBRAH | Escopo é o tenant inteiro; não serve como autorização do cliente por evento |
| `clients` | nome, e-mail, telefone | Cadastro do contratante | Não vincula usuário Auth ao pedido/evento |
| `events` | `tenant_id`, `client_id`, `status` | Evento e dados básicos | Não contém vínculo de acesso autenticado do contratante |
| `orders` | `client_id`, `event_id`, `status` | Fonte comercial do pedido | Status existe; não há snapshot de entitlement/cota |
| `order_items` | item e preço snapshot | Histórico dos itens contratados | Não há quantidade de convites contratada estruturada |
| `guests` | nome, telefone, RSVP, `party_size` | Destinatário/grupo e quantidade de pessoas | Não há estado de compartilhamento/consumo nem histórico |
| `activity_logs` | ator, entidade, ação, detalhes | Auditoria geral | Não substitui ledger imutável de concessões e consumos |

## 2. Bloqueio de segurança mais importante

As policies atuais dão leitura de dados operacionais a qualquer usuário com membership no tenant. Isso é adequado para a equipe interna, mas **não pode ser reutilizado como mecanismo de acesso do contratante**.

Consequência: não adicionar o cliente contratante a `memberships` para liberar o painel. Isso poderia expor clientes, pedidos e eventos de terceiros dentro do mesmo tenant.

A autorização do cliente precisa ser independente e limitada ao par pedido/evento explicitamente vinculado à identidade Auth. As policies atuais de `clients`, `events`, `orders`, `invitations` e `guests` também precisam ser revistas para garantir que o novo caminho de acesso não amplie o acesso interno nem crie uma brecha lateral.

## 3. Lacunas de dados que impedem o fluxo real

1. **Acesso do contratante:** não existe tabela de vínculo `auth.uid() ↔ order_id/event_id`, com estado ativo/suspenso e escopo restrito.
2. **Cota comercial:** não existe snapshot estruturado por pedido nem ledger de concessões efetivamente liberadas. O ledger futuro deve registrar 20 após prontidão e, depois, os 100 restantes do pedido inicial após quitação; cada pedido adicional libera somente sua quantidade após quitação própria.
3. **Geração/consumo do link:** `guests` não possui estado/histórico de geração. D-02 aprovada define que a primeira geração do link pelo servidor consome uma unidade por convidado/grupo; não é seguro inferir consumo pelo RSVP, data de criação ou existência do registro.
4. **Idempotência e concorrência:** não existe operação transacional para gerar o link, consumir uma unidade e gravar o histórico em conjunto.
5. **Auditoria de geração/compartilhamento:** `activity_logs` é genérico e não define unicidade/idempotência nem a relação explícita entre geração do link, reuso, reenvio, revogação e eventual compensação.
6. **Pedido/evento:** `orders.event_id` é opcional; o processo de provisionamento precisa validar que o pedido confirmado está associado ao evento correto antes de conceder cota.
7. **Quantidade contratada:** `order_items` guarda nome/preço snapshot, mas não um entitlement confiável de convites. A cota deve ser criada por operação interna a partir de pedido confirmado e regra comercial versionada, não inferida do texto livre do item.
8. **Snapshot estruturado da quota:** ainda não existe uma linha imutável por pedido/evento com `base_quantity`, `welcome_gift_quantity`, `additional_quantity`, `contracted_total` e versão da regra comercial. Sem isso, o backend não tem fonte confiável para calcular o saldo contratado.
9. **Integridade composta pedido/evento:** embora `orders` tenha FK de `tenant_id + event_id` e unicidade `tenant_id + id`, ainda falta uma chave composta referenciável que garanta em tabelas filhas que o `order_id` e o `event_id` pertencem exatamente ao mesmo pedido. A migration deve adicionar a chave composta apropriada e validar `orders.event_id IS NOT NULL` no provisionamento.

## 4. Menor desenho lógico recomendado (ainda sujeito a revisão)

Não criar tabelas duplicadas para clientes, eventos ou pedidos. Avaliar as seguintes estruturas novas:

- **Acesso por evento/pedido:** vínculo com `user_id`, `tenant_id`, `order_id`, `event_id`, estado, ator provisionador e datas. Deve impedir que uma conta cliente herde o acesso por tenant.
- **Snapshot da quota contratada:** registro imutável por pedido/evento com os componentes comerciais estruturados e a versão da regra; não interpretar `item_name_snapshot`.
- **Conta agregadora:** uma linha estável por evento para serialização e projeções; não possui `order_id`.
- **Concessões de cota:** ledger append-only somente das quantidades efetivamente liberadas (20 iniciais e 100 restantes do pedido inicial após quitação; pedidos adicionais somente após quitação de cada pedido), com pedido/evento, tipo, quantidade positiva, origem, ator, referência comercial e eventual compensação autorizada.
- **Eventos de geração/consumo:** registros append-only com convidado, evento, operação (`link_generated`, reenvio/revogação), chave de idempotência, ator, timestamp, motivo e referência a evento anterior quando aplicável. `link_generated` não prova envio/entrega pelo WhatsApp.
- **Projeção do estado atual:** adicionar estado atual em `guests` ou manter projeção derivada, conforme a estratégia escolhida. A fonte auditável deve continuar sendo o histórico de eventos.

A decisão entre estado materializado em `guests` e estado derivado do ledger precisa considerar simplicidade, consistência e custo de consulta. Não duplicar a mesma verdade em duas tabelas sem definir claramente qual é a fonte de verdade.

## 5. Regras SQL e de autorização necessárias

- Restringir a geração do link e o consumo inicial a uma operação server-side específica; o cliente não deve receber permissão para inserir/atualizar ledger.
- Fazer validação do vínculo do usuário com o pedido/evento dentro da própria função, sem confiar em `tenant_id`, `event_id`, `order_id`, role ou saldo enviados pelo navegador.
- Serializar consumo por entitlement (bloqueio de linha ou mecanismo equivalente) e garantir idempotência por constraint única.
- Garantir FK composta para impedir mistura de tenant, pedido, evento e convidado.
- Usar privilégios mínimos e `search_path` fixo em funções `SECURITY DEFINER`, se essa modalidade for necessária; documentar proprietário, grants e limites.
- Definir políticas específicas para contratantes sem alterar inadvertidamente as permissões da equipe interna.
- Toda concessão e ajuste de cota deve exigir papel interno autorizado e registrar motivo/origem.

## 6. Pontos que não devem ser codificados como pressupostos

- Não tratar `orders.status='paid'` como suficiente sem confirmar a regra comercial para pedidos parcialmente pagos, em produção, entregues, reembolsados ou cancelados. A elegibilidade precisa ser uma regra explícita e testada.
- Não assumir que um clique em WhatsApp prova entrega da mensagem.
- Não devolver cota automaticamente em exclusão, revogação ou falha de abertura do WhatsApp.
- Não permitir cadastro público do contratante até que o fluxo de provisionamento, verificação de identidade e recuperação de acesso esteja definido.
- Não confiar em `activity_logs` como ledger de saldo.

## 7. Próxima sequência técnica

1. Revisar migrations complementares e helpers de autorização para fechar o mapa completo de RLS.
2. Desenhar o modelo físico mínimo com nomes, FKs, constraints, índices e matriz de grants/policies.
3. Revisar o modelo contra os 20 testes DB, 5 testes de concorrência e 12 E2E do plano de testes.
4. Só então escrever migration e pgTAP em branch, executar em Supabase local descartável e revisar resultados.
5. Não aplicar em projeto remoto, configurar serviço pago, publicar ou fazer merge sem aprovação explícita.

**Conclusão:** o núcleo multiempresa existente é uma base útil, mas ainda não oferece acesso seguro do contratante, cota contratual nem registro confiável de envio. O protótipo do portal continua sendo demonstração local, não um painel conectado.
