# Revisão cruzada do schema — Painel do Cliente

**Status:** revisão estática e conferência remota somente leitura concluídas; migration ainda não criada.  
**Base:** migrations reais da branch `feature/painel-cliente-mvp`, modelo físico, contrato transacional, permissões, plano de testes e introspecção somente leitura do projeto Supabase CELEBRAH FESTSHOW em 22/12/2026. **Atualização posterior:** D-02 foi aprovada em 23/12/2026; a primeira geração do link pelo servidor consome uma unidade por convidado/grupo. Esta aprovação não altera o fato de que a migration ainda não foi criada.  
**Regra de segurança:** nenhuma alteração foi feita no banco remoto; a consulta limitou-se à leitura de metadados de projeto, tabelas, colunas, constraints e histórico de migrations.

## 1. Estrutura existente confirmada

O núcleo atual já fornece `tenants`, `memberships`, `clients`, `events`, `orders`, `order_items`, `invitations`, `guests`, `media_assets`, `reminder_jobs` e `activity_logs`.

- `orders` possui FK composta `(tenant_id, event_id)` para `events`, mas `event_id` é nullable.
- `orders` tem unicidade `(tenant_id, id)`; não há ainda chave única composta que permita uma FK filha garantir, numa única constraint, que `tenant_id + order_id + event_id` apontam para o mesmo pedido/evento.
- `order_items` registra nome, quantidade e preço snapshot, mas não possui campo tipado que represente quantidade contratada de convites.
- `guests` já tem `unique (tenant_id, event_id, id)`, que pode ser referenciado pelo histórico de operações de convidado.
- `memberships` representa a equipe no tenant. Não é um mecanismo seguro de acesso do contratante.
- O core habilita RLS nas tabelas expostas e dá leitura operacional a membros do tenant. As policies de cliente/evento/pedido/convidado precisam receber policies adicionais e independentes para o contratante, sem ampliar as policies da equipe.
- A migration de hardening separa INSERT/UPDATE/DELETE em várias tabelas, e a migration de privilégios restringe mutações de membership. A nova migration não pode reabrir esses grants.

## 1A. Conferência do projeto Supabase conectado — somente leitura (22/12/2026)

O projeto Supabase identificado como **CELEBRAH FESTSHOW** está com status `ACTIVE_HEALTHY`, região `sa-east-1`, PostgreSQL 17. A introspecção incluiu todos os schemas retornados pela ferramenta, além da estrutura detalhada de `public`.

- O schema `public` contém o núcleo existente: `tenants`, `memberships`, `clients`, `events`, `service_packages`, `add_on_services`, `orders`, `order_items`, `invitations`, `guests`, `media_assets`, `reminder_jobs`, `activity_logs` e `production_tasks`; RLS aparece habilitada nessas tabelas.
- O histórico remoto registra sete migrations aplicadas, correspondentes à fundação atual e ao módulo de tarefas/hardening já exercitados no CI.
- A leitura de `pg_policies` confirmou que as policies de leitura de `clients`, `events`, `orders`, `invitations`, `guests`, `media_assets` e `reminder_jobs` usam `memberships` para escopo por tenant; as mutações são restritas a papéis internos. Não há policy baseada em `event_client_access` ou acesso de contratante por evento.
- A listagem de funções em `public` não encontrou RPCs `client_*` ou `staff_*` do portal. Há uma função `SECURITY DEFINER` existente, `log_production_task_change`, ligada à auditoria de tarefas; ela não deve ser reutilizada como atalho para autorização do cliente.
- Não foram encontrados, entre as tabelas retornadas, `event_client_access`, `invite_quota_contracts`, `invite_quota_accounts`, `invite_quota_ledger`, `invite_delivery_events` ou `order_payment_events`.
- Portanto, a estrutura remota ainda não contém o backend específico do Painel do Cliente, nem o ledger de cota/pagamentos projetado neste documento.
- Esta consulta não criou tabelas, não aplicou migrations, não alterou dados, não modificou políticas e não gerou custos adicionais.

**Conclusão da conferência:** a lacuna identificada na revisão estática também existe no schema do projeto Supabase conectado. O próximo passo de implementação continua sendo uma migration aditiva criada pelo fluxo correto da CLI e validada primeiro em Supabase local/CI. Não aplicar DDL remoto como atalho.

## 1B. Verificação de segurança do projeto — Supabase Advisors (22/12/2026)

A consulta de issues do projeto foi concluída para segurança, performance e saúde.

- **Aviso de segurança:** proteção contra senhas vazadas está desativada no Supabase Auth (`auth_leaked_password_protection`, severidade warning). Antes de permitir cadastro/primeiro acesso de clientes reais, revisar e habilitar essa proteção no Auth. A configuração não foi alterada nesta revisão.
- **Índices sem uso:** o linter listou 13 índices sem uso observado. Como o projeto é recente e ainda tem pouca atividade, isso não justifica removê-los; manter e reavaliar depois de tráfego real.
- Os checks de segurança, performance e saúde foram retornados como completos; isso não significa ausência de avisos, pois o alerta de proteção de senha permanece.

Referência Supabase: https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection

## 2. Lacunas críticas encontradas

### 2.1 Snapshot contratual de convites ausente

A quota contratada não pode ser calculada lendo `order_items.item_name_snapshot` ou interpretando texto livre. A cortesia de 20 deve ter unicidade por evento, pois compras adicionais podem ser registradas em pedidos distintos. A migration precisa de uma representação estruturada e imutável da quota comercial aprovada no fechamento de cada pedido. O ledger registra somente parcelas efetivamente liberadas, nunca quantidades contratadas ainda bloqueadas.

**Desenho recomendado:** `invite_quota_contracts`, uma linha por pedido/evento, com:
- `tenant_id`, `order_id`, `event_id`;
- `base_quantity` (100 somente no pedido de contratação inicial do evento; zero nos pedidos adicionais);
- `welcome_gift_quantity` (20 somente na contratação inicial elegível do evento; 0 em qualquer pedido adicional do mesmo evento);
- `additional_quantity` (soma dos blocos +30/+50/+100 efetivamente contratados neste pedido);
- `contracted_total` calculado/validado como soma dos componentes do pedido; a cota acumulada é agregada por evento;
- `commercial_rule_version`, `source_order_revision`, `created_by`, `created_at`.

A linha é snapshot da contratação, não saldo liberado. Mudança comercial posterior deve gerar revisão/aditivo auditável ou novo pedido; não editar silenciosamente a quantidade histórica. O provisionamento interno valida a composição e cria o snapshot. Nenhum cliente pode escrever nele.

### 2.2 Integridade pedido/evento em tabelas filhas

Para `event_client_access`, `invite_quota_contracts` e `invite_quota_ledger`, a FK composta deve impedir que se combine o ID de um pedido com o ID de outro evento do mesmo tenant. `invite_quota_accounts` é agregadora por evento e referencia somente `(tenant_id, event_id)`, sem `order_id`.

**Opção preferida:** adicionar uma constraint UNIQUE em `orders(tenant_id, id, event_id)` e usar FK composta `(tenant_id, order_id, event_id)` em `event_client_access`, `invite_quota_contracts` e `invite_quota_ledger`. A conta agregadora usa FK `(tenant_id, event_id)` para `events`. O provisionamento também deve exigir `orders.event_id IS NOT NULL`; o brinde deve ser protegido por unicidade no escopo do evento. A migration deve verificar suporte/compatibilidade com as FKs existentes no PostgreSQL local.

Não confiar apenas em validação no frontend ou em duas FKs independentes que permitam misturar pedido e evento.

### 2.3 Pagamentos não devem depender do status geral

Criar histórico append-only `order_payment_events` com pedido, marco (sinal/saldo), valor, moeda, referência mínima, ator interno, timestamp do banco e chave idempotente. O evento de quitação não pode ser criado por contratante. Correções futuras são eventos compensatórios, nunca UPDATE/DELETE do original.

### 2.4 Conta e ledger têm papéis distintos

- `invite_quota_contracts`: quanto foi contratado em cada pedido, incluindo separadamente o brinde único se este for o pedido inicial do evento.
- `invite_quota_accounts`: linha estável de lock por evento, agregando todos os pedidos e projeções controladas (`released_total`, estágio, timestamps/atores das liberações; demais projeções somente se houver fonte de verdade clara). Não possui `order_id`; cada contrato, pagamento e lançamento do ledger mantém seu pedido de origem.
- `invite_quota_ledger`: concessões efetivamente liberadas e ajustes autorizados, append-only, com idempotência por evento para o brinde único.
- Histórico de geração/consumo do link: D-02 definiu o marco comercial em 23/12/2026; a quota inicial/final pode ser construída sem ativar o consumo. A operação de geração do link permanece sujeita à revisão técnica, idempotência, concorrência e autorização.

Não lançar no ledger os 100 base, brinde e blocos adicionais como se já estivessem liberados. A primeira concessão é 20 após prontidão e corresponde ao brinde único da contratação inicial. A quitação do pedido inicial libera somente os 100 restantes desse snapshot; a quitação de cada pedido adicional libera somente a quantidade adicional daquele próprio snapshot. A conta e a visão acumulada são por evento, mas a elegibilidade de liberação e o registro financeiro são por pedido. Compras adicionais no mesmo evento não recebem novo brinde.

### 2.5 Acesso do contratante e RLS

A tabela `event_client_access` deve ligar `auth.users.id` ao pedido/evento exato, com status e trilha de provisionamento. Cliente não cria, altera ou remove o próprio vínculo.

Policies novas para o cliente devem usar `auth.uid()` e vínculo ativo, sem depender de membership. A policy de leitura do próprio vínculo deve ser simples e não recursiva. Policies de eventos, convidados, convites e quota devem validar o mesmo evento/pedido. Não expor `activity_logs`, notas internas ou pagamentos completos ao contratante.

A policy de cliente deve ser testada junto com as policies existentes de equipe, inclusive para garantir que uma policy permissiva antiga não amplie escopo. Não adicionar usuário cliente a `memberships`.

### 2.6 Capacidades internas

O enum atual só contém `owner/admin/operator/viewer`; não existe capacidade financeira granular. A migration pode criar estrutura de capability, mas a atribuição deve permanecer fechada por padrão até que a governança interna aprove quem pode conceder/revogar `payments.record_deposit`, `production.release_initial_quota`, `payments.confirm_balance` e `quota.adjust`.

Não mapear automaticamente role `owner` ou `admin` para poder financeiro. Se a primeira migration não incluir atribuição de capabilities, todas as operações financeiras devem continuar indisponíveis até implementação server-side segura.

## 3. Decisões comerciais que continuam como gates

- D-02: aprovada em 23/12/2026 — primeira geração do link pelo servidor consome uma unidade; não criar função de consumo ativa nem teste E2E antes da revisão técnica e autorização.
- D-03/D-04: política e autoridade de compensação de quota; manter ajuste/estorno bloqueados.
- D-05: reativação de acesso/convite; não implementar reativação automática.
- D-06: canal e processo seguro de primeiro acesso; a tabela de vínculo pode existir, mas o envio de convite de Auth não pode ser ativado sem a decisão e configuração.
- Cancelamento/reembolso: definir efeito sobre quota já liberada antes de automatizar bloqueios/estornos.

Essas decisões não impedem criar o snapshot contratual, a estrutura de pagamentos, a conta estável ou o vínculo de acesso como fundação. Impedem ativar as operações que dependem das regras ainda não aprovadas.

## 4. Sequência de implementação segura

1. Aprovar e congelar o contrato físico: snapshot de quota, FKs compostas, access, payment events, account, ledger e grants.
2. Criar migration aditiva na branch; nunca editar migrations antigas já aplicadas no CI.
3. Criar pgTAP para constraints, RLS, grants e imutabilidade antes de escrever funções de negócio.
4. Executar toda a sequência em Supabase local descartável no CI.
5. Inspecionar logs e resultados de jobs; corrigir falhas antes de avançar.
6. Implementar funções transacionais de sinal, prontidão, tranche de 20 e quitação/liberação final, com capability explícita e idempotência.
7. Só depois integrar Auth/Storage e o fluxo de provisionamento de contratantes.
8. Implementar geração/consumo inicial do link somente após revisão técnica, testes e autorização; manter revogação/compensação/novo link após revogação bloqueados até D-03/D-04/D-05.
9. Testar dois eventos no mesmo tenant e eventos de tenants diferentes, com usuários cliente e equipe.
10. Nenhuma migration remota, deploy, custo, publicação ou merge sem autorização explícita.

## 5. Critério de conclusão desta revisão

A revisão estática encontrou e documentou as lacunas acima. Ela não prova que o portal está implementado, não substitui pgTAP e não autoriza uso com clientes reais. A próxima entrega técnica deve ser a migration aditiva + testes locais, depois que o contrato físico estiver coerente com este documento.
