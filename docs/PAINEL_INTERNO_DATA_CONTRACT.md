# Painel Interno — contrato de dados e lacunas do MVP

**Status:** análise de compatibilidade; não é migration e não altera banco remoto.
**Base analisada:** migrations em `supabase/migrations/`, `docs/ARCHITECTURE.md` e `docs/ADMIN_PANEL_SPEC.md`.

## 1. Entidades existentes que podem ser reutilizadas

| Área da interface | Fonte existente | Observações |
|---|---|---|
| Empresa ativa | `tenants` | Seleção explícita se houver mais de uma empresa. |
| Equipe e papel | `memberships` | O painel não pode permitir autoelevação nem escrita direta de memberships. |
| Clientes | `clients` | Campos disponíveis: nome, e-mail, telefone e observações internas. |
| Eventos | `events` | Já vincula cliente do mesmo tenant; data/hora, local, mapa e status disponíveis. |
| Pedidos | `orders` | Já vincula cliente e evento do mesmo tenant; total em centavos e status. |
| Itens do pedido | `order_items` | Snapshot do nome e preço; não alterar contratos antigos ao atualizar catálogo. |
| Catálogo | `service_packages`, `add_on_services` | Itens seed estão em `draft`; não exibir como oferta comercial ativa nem inventar preços. |
| Auditoria | `activity_logs` | Deve ser gravada por fluxo controlado; equipe operacional não pode adulterar histórico. |

## 2. Lacuna identificada: tarefas de produção

O protótipo já mostra uma área de Produção, mas o núcleo SQL atual não contém uma tabela de tarefas. Não conectar a interface a uma tabela improvisada nem armazenar tarefas dentro de `events.internal_notes`.

### Proposta para futura tabela `production_tasks`

Campos mínimos sugeridos:
- `id uuid primary key`
- `tenant_id uuid not null`
- `event_id uuid not null`
- `title text not null`
- `description text null`
- `status text not null` com estados limitados: `pending`, `in_progress`, `review`, `completed`, `blocked`
- `assigned_to uuid null` referenciando identidade da equipe, com validação de membership no mesmo tenant
- `due_at timestamptz null`
- `created_by uuid not null`
- `created_at`, `updated_at timestamptz`
- `completed_at timestamptz null`
- `archived_at timestamptz null`

Restrições necessárias antes de migration:
1. FK composta `(tenant_id,event_id)` para evento do mesmo tenant.
2. FK/validação de `assigned_to` que impeça atribuir tarefa a usuário sem membership no tenant.
3. RLS habilitada; leitura para membros do tenant, escrita apenas para `owner/admin/operator`; viewer somente leitura.
4. Atualização de status e arquivamento registrados em `activity_logs`.
5. Não permitir alteração de `tenant_id` ou `event_id` por atualização comum.
6. Índices em `(tenant_id,status,due_at)` e `(tenant_id,event_id)`.
7. Testes negativos cross-tenant e testes de papéis antes de liberar a tela.

Atribuição por usuário ficará opcional no primeiro corte. Não criar uma conta ou pessoa responsável automaticamente.

## 3. Regras de integração da interface

- Toda consulta é filtrada pelo tenant ativo, mas a autorização real continua sendo RLS.
- Nunca aceitar `tenant_id`, papel ou `created_by` do formulário como fonte de autorização.
- Valores monetários devem ser convertidos para centavos inteiros no servidor; não salvar números de ponto flutuante.
- Cliente e evento devem ser selecionados entre registros que o usuário realmente pode acessar.
- Pedido não pode ser criado sem cliente; evento pode ser opcional conforme a regra já definida no schema.
- Preços e itens do catálogo permanecem indisponíveis até aprovação comercial explícita.
- Estado vazio deve permanecer vazio. Não criar clientes, festas, pedidos ou tarefas de demonstração no ambiente real.
- Observações internas nunca devem aparecer no portal do contratante ou em páginas públicas.

## 4. Ordem segura de implementação

1. Fechar o contrato de dados e a tabela de tarefas proposta.
2. Validar localmente migrations existentes e desenhar migration aditiva de tarefas.
3. Implementar testes pgTAP de RLS e integridade para tarefas e CRUD do painel.
4. Preparar Auth e provisionamento do primeiro tenant/owner sem credenciais privilegiadas no browser.
5. Conectar primeiro Clientes e Eventos; depois Pedidos e Catálogo somente leitura.
6. Conectar Produção após migration e testes de `production_tasks`.
7. Implementar trilha de auditoria e testes de regressão.
8. Homologar em ambiente isolado antes de qualquer publicação.

## 5. Gate de publicação

O painel continua uma prévia enquanto não houver:
- autenticação funcional e recuperação de acesso;
- tenant/owner provisionado com segurança;
- persistência real;
- RLS e testes de isolamento;
- CRUD validado para clientes, eventos e pedidos;
- tarefas com histórico e permissões;
- revisão de segurança, backup e teste ponta a ponta.

Nenhuma alteração de banco remoto, criação de projeto hospedado, despesa, publicação ou merge é autorizada por este documento.


## 6. Implementação técnica e validação — 20/12/2026

A tabela de tarefas foi adicionada por migration aditiva na branch `feature/painel-cliente-mvp`:

- Migration: `supabase/migrations/20261220170000_production_tasks.sql`.
- Testes: `supabase/tests/006_production_tasks.test.sql`.
- Tabela: `production_tasks`, vinculada ao evento e ao tenant por FK composta.
- Responsável e autor: ambos precisam ser membros do mesmo tenant.
- Papéis: membros podem consultar; owner/admin/operator podem escrever; viewer permanece somente leitura.
- Integridade: evento, tenant e autoria não podem ser reescritos em atualização comum.
- Auditoria: criação, atualização e exclusão geram `activity_logs` sem copiar a descrição livre da tarefa.
- Estados: `pending`, `in_progress`, `blocked`, `completed`, `cancelled`; conclusão exige `completed_at`.

**Validação automatizada concluída:** GitHub Actions run [50672660588](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/50672660588), commit `435a2d744603019240369d07d0e34c5968d4c0d6`, terminou com conclusão `success`. O job local executou com sucesso a inicialização do Supabase isolado, aplicação de todas as migrations, suíte pgTAP, upload do relatório e encerramento do ambiente.

**Limites da validação:** isso comprova a execução em ambiente local descartável, não a aplicação em banco remoto, nem integração da tela, autenticação de clientes ou publicação. A migration permanece somente na branch/PR aberta; nenhum merge ou deploy foi feito.

**Próxima etapa técnica:** preparar a camada de integração segura do painel interno para clientes, eventos e pedidos usando as tabelas já existentes, sem criar tabelas duplicadas. Antes de conectar a interface, revisar e testar os fluxos de CRUD, auditoria e RLS para cada papel. O catálogo continua em rascunho e não pode ser apresentado como oferta ativa.
