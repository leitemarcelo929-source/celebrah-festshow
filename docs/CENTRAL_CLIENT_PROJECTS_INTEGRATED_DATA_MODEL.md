# Modelo técnico integrado — Central de Projetos por Cliente

**Data:** 22/12/2026  
**Status:** proposta técnica para revisão; não é SQL aprovado nem implementação.  
**Base:** migrations `20261128150000_initial_core.sql`, `20261220170000_production_tasks.sql`, `20261220210000_harden_rls_and_trigger_permissions.sql` e `20261220213000_restrict_client_privileges.sql`, além das especificações do Painel do Cliente e da Central.

## 1. Decisões estruturais desta revisão

1. **Evento é a unidade de workspace.** Um evento possui uma Central de Projetos. Um cliente pode ter vários eventos, isolados entre si.
2. **Pedido é a unidade de escopo comercial.** Um evento pode receber mais de um pedido (contratação inicial e adicionais). O workspace agrega o histórico do evento, mas cada obrigação/entrega contratada deve apontar para o pedido/snapshot correspondente quando aplicável.
3. **Tenant é a fronteira organizacional.** Nenhum cliente/contratante vira tenant ou membership de equipe.
4. **Não criar tabela genérica `projects` agora.** `events` já é a identidade estável do workspace; uma tabela de projeto duplicaria a identidade sem necessidade comprovada.
5. **Não duplicar fontes existentes.** Reutilizar `clients`, `events`, `orders`, `order_items`, `invitations`, `guests`, `media_assets`, `production_tasks` e `activity_logs`.
6. **Extensões novas devem ter escopo composto.** Dados operacionais novos devem carregar `tenant_id` e `event_id`; carregar `order_id` quando a linha representar trabalho/entrega de um pedido específico. Não inferir pedido atual por ordenação ou status.
7. **Histórico de versão e decisões não é sobrescrito.** Revisões, comentários relevantes, aprovações e entregas são eventos/versões preservados.
8. **Sem implementação até fechar gates.** O documento não autoriza migration, RLS/grants, Auth, Storage, deploy ou merge.

## 2. Modelo físico atual confirmado

### Entidades existentes e limites

| Tabela | Chaves/relacionamentos relevantes | Uso na Central |
|---|---|---|
| `tenants` | identidade da empresa | fronteira de equipe |
| `memberships` | `tenant_id + user_id`, papel interno | somente equipe |
| `clients` | `tenant_id + id` | cadastro único do contratante por tenant |
| `events` | `tenant_id + id`, `client_id` opcional | identidade do workspace |
| `orders` | `tenant_id + id`, `client_id`, `event_id` opcional | contratação e escopo comercial |
| `order_items` | pedido e snapshot textual de item | histórico de itens; não inferir cota pelo texto |
| `invitations` | evento, conteúdo JSON e status atual | convite atual; não possui versionamento formal |
| `guests` | evento, destinatário/grupo e RSVP | lista e estado atual; consumo/share continua gate separado |
| `media_assets` | evento opcional, bucket/caminho/tipo | referência de arquivo; Storage ainda desabilitado |
| `production_tasks` | evento, responsável, status genérico | lista de tarefas; não é gate de prontidão |
| `activity_logs` | tenant, ator, entidade, ação e detalhes | auditoria geral; não substitui histórico de domínio |

### Integridade existente e lacuna

As FKs existentes impedem cruzamento de tenant, mas não obrigam `orders.client_id` a ser o mesmo cliente de `events.client_id`. Também permitem evento sem cliente e pedido sem evento. A proposta existente em `PAINEL_CLIENTE_ORDER_EVENT_CLIENT_INTEGRITY.md` deve ser resolvida antes de criar relações de produção vinculadas a pedido.

Não corrigir associações existentes automaticamente. Pré-check e reconciliação devem ser executados em ambiente local com dados sintéticos; qualquer dado real divergente exigiria decisão humana e trilha própria.

## 3. Grafo canônico de relações

```text
tenants
  ├── memberships (equipe interna)
  ├── clients
  │     └── events (workspace / isolamento de conteúdo)
  │            ├── orders (um ou mais pedidos do mesmo evento)
  │            │      └── order_items (snapshot comercial)
  │            ├── invitations
  │            ├── guests
  │            ├── media_assets
  │            ├── production_tasks
  │            ├── briefing_instance (proposta)
  │            │      └── briefing_response_history (proposta)
  │            ├── artifact (proposta)
  │            │      └── artifact_revision (proposta)
  │            │             ├── revision_comments (proposta)
  │            │             ├── approval_decisions (proposta)
  │            │             └── delivery_records (proposta)
  │            └── activity_logs
  └── event_client_access (proposta: usuário autenticado limitado a pedido/evento)
```

A posição de `event_client_access` é lógica: a linha deve carregar `tenant_id`, `event_id`, `order_id` e `user_id`, com FKs compostas que provem que pedido/evento pertencem ao mesmo tenant e cliente. Não herdar acesso de `memberships`.

## 4. Regras de escopo por tipo de dado

| Dado | Escopo obrigatório | Pedido obrigatório? | Regra |
|---|---|---:|---|
| Briefing geral do evento | tenant + event | Não | Uma instância ativa por evento/template; template versionado |
| Resposta de briefing | tenant + event + instância | Não | Histórico preservado por resposta/versão |
| Material enviado | tenant + event | Não | Reutilizar `media_assets`; sem URL pública presumida |
| Tarefa operacional geral | tenant + event | Não | Reutilizar `production_tasks`; manter compatibilidade |
| Tarefa de obrigação comercial | tenant + event + order | Sim | FK composta para o pedido/evento exatos |
| Artefato/entregável | tenant + event | Conforme o contrato | Um artefato pode servir a um evento; obrigação contratual aponta para order/item |
| Revisão de artefato | tenant + event + artifact | Conforme o artefato | Arquivo exato, revisão imutável e digest quando disponível |
| Comentário | tenant + event + revisão | Conforme a revisão | Visibilidade interna/cliente explícita; nunca inferida |
| Aprovação | tenant + event + revisão | Conforme a obrigação | QA interno separado de aceite externo contratual |
| Entrega | tenant + event + revisão + destinatário | Sim, se contratual | Canal, ator, timestamp e evidência real; sem alegar entrega não confirmada |
| Acesso do contratante | tenant + event + order + user | Sim | Apenas pedido/evento explicitamente autorizado |

Um mesmo artefato pode ser parte de uma contratação inicial e de um adicional? A associação contratual deverá suportar múltiplas obrigações se esse caso existir, sem duplicar o binário; modelar vínculo artefato–pedido/item apenas quando a oferta real exigir. Não adotar um único `order_id` obrigatório no artefato se isso impedir reaproveitamento legítimo dentro do mesmo evento.

## 5. Reutilização e extensões propostas

### Reutilizar sem duplicar
- `events` como identidade do workspace.
- `clients` como cadastro do contratante.
- `orders`/`order_items` como fonte comercial e snapshots.
- `media_assets` como registro de arquivos.
- `production_tasks` como tarefas.
- `invitations` como estado/conteúdo atual do convite.
- `guests` como destinatários/grupos e RSVP.
- `activity_logs` para trilha geral.

### Entidades lógicas que podem ser necessárias após revisão de schema
1. **Template de briefing e versão:** definição central versionada; alterações não afetam projetos já iniciados.
2. **Instância de briefing e histórico de respostas:** snapshot do template aplicado e respostas por campo com status e ator.
3. **Artefato:** identidade estável de uma peça/entregável vinculada ao evento.
4. **Revisão de artefato:** referência a `media_assets` e número/digest/autor/data; nunca sobrescrever revisão anterior.
5. **Comentário de revisão:** comentário associado à revisão, com escopo de visibilidade e autor.
6. **Decisão de aprovação:** decisão append-only associada à revisão exata, separando QA interno e aceite externo quando contratado.
7. **Registro de entrega:** versão, destinatário autorizado, canal, ator, data e evidência de disponibilização.
8. **Vínculo de acesso do contratante:** conforme o modelo físico do portal, sem membership geral.

Não criar uma tabela separada de histórico se uma entidade append-only específica já cumprir o requisito. Não criar tabela genérica de “status de projeto” para copiar status de tarefas, pedido, convite, QA e quota.

## 6. Constraints e integridade necessárias antes da implementação

1. Validar e, se aprovada, adicionar chave candidata em `events(tenant_id, id, client_id)`.
2. Validar e, se aprovada, adicionar FK composta de `orders(tenant_id, event_id, client_id)` para `events(tenant_id, id, client_id)`, preservando pedidos sem evento para fluxos que não dependem do portal.
3. Adicionar chave candidata em `orders(tenant_id, id, event_id)` para referências filhas que precisem provar o pedido/evento exatos.
4. Congelar `tenant_id`, `client_id` e `event_id` do pedido após sair de `draft`, conforme proposta de integridade; mudanças exigem fluxo auditado/aditivo, não UPDATE comum.
5. Toda nova entidade filha carrega FKs compostas que preservam tenant e evento; quando aplicável, também pedido.
6. Revisar ON DELETE: histórico de aprovação/entrega não deve desaparecer por cascata acidental. Definir soft archive/retenção antes de qualquer FK com cascade.
7. Garantir unicidade idempotente para criação de briefing, revisão, aprovação e entrega.
8. Não confiar em `tenant_id`, `event_id`, `order_id`, `user_id`, ator ou visibilidade enviados pelo frontend; servidor resolve e valida.
9. RLS e GRANT são testados separadamente. Revogar escrita direta onde houver decisões append-only ou operações financeiras.
10. Não ativar leitura do contratante até D-06 e revisão final de RLS/grants.

## 7. Segurança e visibilidade

### Equipe
Membership continua sendo a identidade organizacional interna. A autorização fina por capability/atribuição ainda está em governança e não deve ser presumida a partir de owner/admin/operator.

### Contratante
O acesso deve ser por vínculo autenticado limitado a pedido/evento. O contratante não vê:
- notas internas do evento;
- comentários internos;
- dados de outros pedidos/eventos;
- auditoria geral;
- valores internos, custo, margem ou ledger bruto;
- materiais sem visibilidade externa expressa;
- tarefas internas sem projeção segura e aprovada.

### Storage
`media_assets` é apenas metadado. O objeto só fica acessível após bucket privado, policy de `storage.objects`, validação server-side de MIME/tamanho/caminho e testes cross-tenant. Cada revisão recebe novo asset UUID. Não expor URLs assinadas duradouras nem usar `is_public` como substituto de fluxo de publicação seguro.

## 8. Sequência de implementação e gates

| Ordem | Entrega | Gate para iniciar |
|---:|---|---|
| 0 | Pré-voo de ambiente local e checkout | CLI, Docker/stack local, branch e estado limpo confirmados |
| 1 | Integridade pedido–evento–cliente | Pré-check sem divergência não resolvida; decisão sobre eventos sem cliente |
| 2 | Fundação de acesso/contrato/pagamento/quota do portal | D-07..D-10 e capabilities relevantes fechadas; modelo físico consolidado |
| 3 | Storage privado e vínculo de mídia | Bucket/policies, limites e testes privados aprovados |
| 4 | Briefing versionado | Template, campos mínimos, visibilidade e retenção aprovados |
| 5 | Artefatos e revisões | Tipos de entregáveis, associação ao pedido/item e digest definidos |
| 6 | Comentários e aprovações | Visibilidade e distinção QA/aceite externo aprovadas |
| 7 | Entregas | Semântica de entrega, evidência e retenção aprovadas |
| 8 | Interface da Central | APIs/queries seguras e testes E2E locais |
| 9 | Portal contratante | D-06, Auth, sessão, RLS/grants e isolamento aprovados |
| 10 | Homologação piloto | Todos os fluxos contratados testados ponta a ponta; sem dados fictícios em produção |

A fundação do portal e a Central são dependências relacionadas, mas não devem ser fundidas em uma migration monolítica. Integridade do núcleo vem primeiro; briefing, Storage e artefatos são módulos posteriores.

## 9. Testes técnicos mínimos derivados

| ID | Teste | Resultado esperado |
|---|---|---|
| CPINT-01 | Pedido do cliente A ligado ao evento do cliente B no mesmo tenant | FK rejeita |
| CPINT-02 | Pedido sem evento genérico | Permitido, mas inelegível para projeto/portal/quota por evento |
| CPINT-03 | Pedido confirmado troca cliente/evento/tenant | Rejeitado |
| CPINT-04 | Duas contratações do mesmo evento | Workspace único, pedidos/snapshots independentes |
| CPINT-05 | Briefing do evento A é lido pelo contratante do evento B | Negado |
| CPINT-06 | Tarefa sem order_id | Permitida como tarefa geral do evento |
| CPINT-07 | Tarefa contratual aponta a pedido de outro evento | FK rejeita |
| CPINT-08 | Revisão de artefato usa asset de outro evento | FK rejeita |
| CPINT-09 | Nova revisão sobrescreve a antiga | Impossível; revisão antiga permanece |
| CPINT-10 | Aprovação aponta para revisão anterior | Não aprova revisão nova |
| CPINT-11 | Comentário interno aparece no portal | Negado |
| CPINT-12 | Entrega sem versão exata | Não conclui entrega |
| CPINT-13 | Retry de criação de briefing/revisão/entrega | Sem duplicidade |
| CPINT-14 | Exclusão de evento com histórico de entrega | Restrita conforme política de retenção; sem cascade destrutivo |
| CPINT-15 | Usuário authenticated sem vínculo ativo | Nenhuma leitura do projeto |
| CPINT-16 | Storage object sem `media_assets` correspondente | Não acessível |
| CPINT-17 | `production_tasks.status='completed'` | Não muda QA, quota, pagamento ou entrega |
| CPINT-18 | Alteração do template central | Não altera snapshot de briefing existente |

Todos os casos são propostos e pendentes de implementação/execução. Não somar como testes executados.

## 10. Pontos que continuam pendentes

- Decisão sobre pedido/evento sem cliente e alteração de associação enquanto pedido está em draft.
- D-02 a D-06 e governança CAP-22/CAP-23 e capacidades internas, conforme registro oficial.
- Política de retenção/exclusão de briefings, mídias, revisões, comentários e entregas.
- Definição de visibilidade externa por campo/material/comentário.
- Tipos de entregáveis e vínculo a itens comerciais, inclusive adicionais.
- Evidência aceitável para entrega manual vs retorno de provedor.
- Disponibilidade de ambiente local executável; não presumir CLI/Docker instalados.

## 11. Estado desta revisão

Esta revisão integra o desenho de dados e a sequência de implementação. Não foram criadas migrations, tabelas, funções, policies, grants, buckets ou usuários. Nenhum banco remoto foi acessado/modificado; não houve deploy, publicação ou merge. Os testes CPINT-01..18 são requisitos propostos, não resultados de execução.
