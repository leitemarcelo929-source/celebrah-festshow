# Painel do Cliente — matriz de RLS e privilégios

**Status:** revisão documental; proposta técnica, não autorização para conceder acesso.  
**Branch de referência:** `feature/painel-cliente-mvp`  
**Base analisada:** sete migrations existentes em `supabase/migrations/`.  
**Escopo:** comparar grants e policies atuais com o isolamento necessário para o portal do contratante. Nenhum SQL, migration, Auth, Storage ou alteração remota é criado por este documento.

## 1. Conclusões estruturais confirmadas

1. O núcleo já usa chaves estrangeiras compostas para manter várias relações dentro do mesmo tenant: evento/cliente, pedido/cliente, pedido/evento, itens/pedido, convite/evento, convidado/evento e lembrete/evento/convidado.
2. `orders` tem `unique (tenant_id, id)`, mas não tem chave composta que prove que o `event_id` do pedido pertence ao mesmo `client_id` do próprio pedido. As duas FKs atuais só garantem que cliente e evento pertencem ao tenant. A consistência cliente-evento precisa de constraint/trigger ou regra transacional explícita antes de confiar nesse vínculo.
3. `orders.event_id` é anulável. Qualquer regra do portal que exija pedido vinculado a evento deve tratar explicitamente os pedidos sem evento, sem presumir que a FK torna o campo obrigatório.
4. `events.client_id` também é anulável. A associação de evento ao contratante deve ser validada no provisionamento do acesso, não inferida apenas por tenant.
5. `memberships` tem unicidade em `(tenant_id, user_id)`; a migration de tarefas usa essa chave para validar autor e responsável dentro do tenant.
6. A migration de hardening substituiu policies de escrita amplas por policies separadas de INSERT/UPDATE/DELETE nas tabelas operacionais. A migration seguinte retirou de `anon` e `authenticated` privilégios de TRUNCATE/TRIGGER/REFERENCES em tabelas públicas e bloqueou mutações diretas em `memberships`.
7. Não há, no conjunto analisado, tabela de vínculo de contratante por evento, ledger/conta de convites, eventos de pagamento, nem policies de contratante por evento. O portal não está pronto para receber acesso direto de clientes.

## 2. Matriz do estado atual

| Tabela | Grant atual para authenticated | RLS/policies atuais relevantes | Leitura para o portal |
|---|---|---|---|
| `tenants` | SELECT/INSERT/UPDATE/DELETE concedidos; privilégios perigosos revogados | SELECT somente para tenant em que o usuário tem membership | Não conceder acesso de contratante por tenant; escopo é amplo demais para o portal. |
| `memberships` | SELECT/INSERT/UPDATE/DELETE foram concedidos na migration inicial; INSERT/UPDATE/DELETE revogados depois | SELECT do próprio vínculo | Provisionamento e gestão somente por serviço confiável. |
| `clients` | CRUD | SELECT por membership; INSERT/UPDATE/DELETE para owner/admin/operator | Não expor tabela diretamente ao contratante; usar vínculo de evento e funções/visões estritamente filtradas. |
| `events` | CRUD | SELECT por membership; INSERT/UPDATE/DELETE para owner/admin/operator | O contratante deve receber somente o evento explicitamente vinculado e campos permitidos. |
| `service_packages` | CRUD concedido | SELECT de catálogo ativo; sem policy de escrita | Leitura de catálogo pode ser pública a autenticados; escrita permanece negada por RLS. |
| `add_on_services` | CRUD concedido | SELECT de catálogo ativo; sem policy de escrita | Mesmo tratamento do catálogo de pacotes. |
| `orders` | CRUD | SELECT por membership; INSERT/UPDATE/DELETE para owner/admin/operator | Não dar acesso direto ao cliente: dados financeiros e estados precisam de projeção mínima e funções transacionais. |
| `order_items` | CRUD | SELECT por membership; INSERT/UPDATE/DELETE para owner/admin/operator | Não expor diretamente; snapshots e valores comerciais devem ser apresentados por leitura controlada. |
| `invitations` | CRUD | SELECT por membership; INSERT/UPDATE/DELETE para owner/admin/operator | Compartilhamento/publicação devem passar por operações server-side após D-02 e demais gates. |
| `guests` | CRUD | SELECT por membership; INSERT/UPDATE/DELETE para owner/admin/operator | Acesso de contratante deve ser limitado ao evento autorizado e ao conjunto de campos aprovado em D-02. |
| `media_assets` | CRUD | SELECT por membership; INSERT/UPDATE/DELETE para owner/admin/operator | Não habilitar upload/download de cliente antes de Storage privado, autorização por evento e testes negativos. |
| `reminder_jobs` | CRUD | SELECT por membership; INSERT/UPDATE/DELETE para owner/admin/operator | Fila e credenciais de provedor não devem ser manipuladas diretamente pelo contratante. |
| `activity_logs` | CRUD concedido; sem TRUNCATE/TRIGGER/REFERENCES | SELECT apenas para owner/admin; sem INSERT policy | Escrita por lógica server-side; não abrir leitura geral nem mutação ao cliente. |
| `production_tasks` | CRUD | SELECT por membership; INSERT/UPDATE/DELETE para owner/admin/operator | Interna da equipe. Não expor tarefas internas ao contratante sem projeção e escopo próprios. |

**Nota de privilégios:** GRANT não supera RLS. Nas tabelas em que o papel `authenticated` tem GRANT de escrita, a ausência de policy correspondente continua bloqueando a operação. A migration `20261220213000_restrict_client_privileges.sql` revoga TRUNCATE/TRIGGER/REFERENCES para `anon` e `authenticated` em todas as tabelas públicas existentes e revoga mutações de `memberships`.

## 3. Matriz de destino proposta para o portal

| Recurso | Acesso recomendado do contratante | Limite obrigatório |
|---|---|---|
| Identidade do contratante | Autenticação e vínculo ativo em tabela própria de acesso por evento | Não usar membership interno como identidade de cliente. |
| Evento | Leitura de uma projeção/visão ou RPC do evento autorizado | `tenant_id + event_id + client_user_id` validado em cada operação; campos internos excluídos. |
| Convite | Leitura de versão liberada; alterações por operação controlada | Não permitir alterar status de pagamento, publicação ou cota via UPDATE direto. |
| Convidados | CRUD somente após decisão D-02 | Sempre validar o vínculo ativo com o evento dentro da transação; impedir troca de tenant/evento. |
| RSVP | Operação pública separada, com token opaco e proteção contra abuso | Não conceder SELECT/UPDATE anon diretamente nas tabelas operacionais. |
| Cota de convites | Consulta de projeção calculada a partir do ledger | Cliente não escreve ledger, saldo, total contratado ou liberação. |
| Pagamentos | Consulta apenas de estado resumido e confirmado | Confirmação administrativa; cliente não confirma quitação nem cria evento financeiro confiável. |
| Mídia | Upload/download por Storage privado e autorização específica | Bucket privado, caminho vinculado ao evento, validação de tipo/tamanho e testes cross-event/cross-tenant. |
| Lembretes e envios | Solicitação por função autorizada, se aprovada | Cliente não escreve diretamente em `reminder_jobs` nem escolhe credenciais/provedor. |
| Logs | Nenhuma leitura geral; histórico resumido por função, se aprovado | Nunca permitir edição ou exclusão de trilha de auditoria. |

## 4. Requisitos mínimos antes de criar policies do contratante

- Criar e validar o vínculo cliente-usuário-evento com ciclo de vida explícito (ativo, revogado, expirado), histórico e unicidade de acesso ativo.
- Definir se o contratante pode acessar mais de um evento e como o acesso é transferido/revogado.
- Em toda RPC, validar o vínculo ativo no servidor; não confiar em `tenant_id`, `event_id`, `client_id` ou papel enviados pelo navegador.
- Preferir funções/visões com colunas permitidas a GRANT amplo de tabelas operacionais.
- Separar leitura, edição, compartilhamento, consumo de cota, reenvio, pagamento e ajustes em operações distintas.
- Definir grants mínimos por função e revogar EXECUTE de `PUBLIC`/papéis não autorizados explicitamente.
- Testar negação para usuário anônimo, usuário autenticado sem vínculo, vínculo revogado, outro evento do mesmo tenant e outro tenant.
- Testar também UPDATE tentando trocar tenant/evento/identidade, acesso por IDs adivinhados, chamadas RPC diretas e concorrência.
- Manter o ledger financeiro append-only e tornar todas as operações idempotentes, com chave de idempotência e referência de origem.
- Não habilitar Auth de cliente, Storage ou policies de cliente até D-02 a D-06 e governança de capabilities estarem resolvidas.

## 5. Gates e dependências

- **D-01:** aprovada e vigente; fluxo de liberação faseada deve ser implementado sem conceder ao cliente autoridade financeira.
- **D-02:** pendente; bloqueia definição final de consumo, edição/compartilhamento e reenvio de convites.
- **D-03/D-05:** pendentes; bloqueiam revogação/reativação e os efeitos sobre quota.
- **D-04:** pendente; bloqueia ajustes e compensações de quota.
- **D-06:** pendente; bloqueia Auth, onboarding e provisionamento real do contratante.
- **Capabilities internas:** não aprovadas; cargos genéricos não podem conceder implicitamente quitação, liberação ou ajuste financeiro.
- **Cancelamento/reembolso:** pendente; não assumir reversão automática de saldo.

## 6. Próximos passos seguros

1. Resolver a integridade pedido-evento-cliente (inclusive pedidos sem evento) em decisão de modelo, antes de migration.
2. Fechar D-02 a D-06 e capabilities necessárias.
3. Desenhar as tabelas de acesso, quota, ledger e eventos financeiros com constraints e idempotência.
4. Obter ambiente local reproduzível com Supabase CLI e Docker; aplicar migrations somente em banco local descartável.
5. Criar testes pgTAP positivos e negativos para grants, RLS, funções, isolamento e concorrência.
6. Somente após revisão e autorização separadas, avaliar qualquer aplicação em ambiente remoto.

**Conclusão:** o núcleo atual protege o isolamento por tenant para a equipe interna, mas ainda não implementa o isolamento de contratantes por evento. A próxima etapa correta é fechar as decisões e o modelo de acesso antes de escrever migrations ou conceder privilégios.
