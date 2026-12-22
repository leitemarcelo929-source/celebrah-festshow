# Contrato de evidências de prontidão — liberação inicial de 20 convites

**Data:** 22/12/2026  
**Status:** proposta técnica documental; não implementada e não aprovada como governança de capabilities.  
**Escopo:** evidências persistidas exigidas para a tranche inicial prevista em D-01.  
**Regra comercial preservada:** sinal recebido autoriza produção; convite e painel prontos permitem à equipe CELEBRAH liberar exatamente 20 convites, uma única vez por evento.

## 1. Resultado da inspeção do schema versionado

A migration `20261220170000_production_tasks.sql` cria `public.production_tasks` com `title`, `description`, `status`, `assigned_to`, `created_by`, `completed_at` e campos de escopo/tempo. O status `completed` exige `completed_at`.

Essa tabela é um controle genérico de tarefas. Ela **não** possui tipo/código de marco, versão do convite, evidência de publicação, teste de acesso do painel, resultado de QA, identidade de aprovador QA nem estado de aprovação/reprovação separado. A policy de escrita permite owner/admin/operator por membership; não aplica capability granular CAP-05. O trigger de auditoria registra alterações, mas não transforma a tarefa concluída em prova de que os artefatos foram testados.

Portanto:
- uma tarefa com título “Convite pronto” ou “Painel pronto” não prova, por si só, que os dois produtos foram validados;
- `orders.status`, `events.status` e o status genérico de uma tarefa não substituem evidência de prontidão;
- `log_production_task_change` é trilha de alteração de tarefa, não autoridade de QA nem prova de aceitação;
- não usar a tabela atual isoladamente como gate para CAP-06.

## 2. Contrato lógico de evidência

Antes da implementação, deve existir um registro estruturado e persistido de prontidão, com duas evidências independentes e vinculadas ao mesmo evento e ao pedido/snapshot inicial:

| Marco | Conteúdo mínimo | Autoridade proposta |
|---|---|---|
| `invitation_ready` | convite renderizado e revisado; identificador/revisão do artefato; resultado aprovado; instante e ator | equipe de produção com CAP-05 |
| `client_panel_ready` | painel acessível em ambiente de homologação; testes mínimos de autenticação/escopo/fluxo aplicáveis aprovados; versão/revisão testada; instante e ator | QA/verificador independente; capability e governança ainda precisam ser definidas |

Os nomes acima são códigos lógicos propostos, não campos existentes no schema.

A evidência deve conter, no mínimo:
- `tenant_id`, `event_id`, referência ao pedido e snapshot inicial elegível;
- `milestone_code` restrito a valores conhecidos;
- `result` com estado explícito aprovado/reprovado;
- `artifact_revision` ou referência verificável da versão testada;
- `verified_by` derivado de `auth.uid()`, nunca aceito como autoridade do payload;
- `verified_at` gerado pelo banco;
- `idempotency_key` e identificador de correlação;
- nota curta de evidência/resultado, sem segredos nem dados pessoais desnecessários.

A gravação deve ser append-only para papéis de aplicação. Uma nova verificação não sobrescreve a anterior: cria novo registro e o servidor determina qual aprovação vigente corresponde à revisão corrente do artefato. Falha/reprovação não pode ser convertida em aprovação por UPDATE.

## 3. Separação de autoridade

1. CAP-05 `production.manage` pode registrar a conclusão técnica do convite, dentro do evento/pedido atribuído, mas não concede quota.
2. A validação do painel deve ser realizada por QA/verificador autorizado. O catálogo atual não define capability específica para essa atividade. Uma capability de QA e seu processo de concessão devem ser aprovados antes de qualquer grant/RPC.
3. CAP-06 `quota.release_initial` é a única autoridade humana para solicitar/efetuar a tranche inicial, depois de validar todas as evidências. CAP-05 não implica CAP-06.
4. CAP-07 `payment.record_deposit` registra o sinal; não libera quota. O evento financeiro confirmado deve estar persistido e vinculado ao pedido inicial.
5. Nenhuma role genérica (`owner`, `admin`, `operator`) substitui as capabilities e escopos acima.

Não se deve atribuir automaticamente a mesma pessoa as funções de produzir, aprovar QA e liberar quota. A exigência de independência/dupla aprovação ainda precisa de decisão de governança; até lá, a identidade de cada ator deve ser registrada separadamente e qualquer regra adicional não pode ser presumida.

## 4. Gate transacional CAP-06

A rotina de liberação inicial deve, dentro de uma única transação:

1. derivar ator de `auth.uid()` e validar membership interno ativo, CAP-06, validade do grant e escopo;
2. bloquear `invite_quota_accounts(tenant_id, event_id)` com `SELECT ... FOR UPDATE`;
3. reler pedido, evento e snapshot inicial e confirmar integridade de tenant/cliente/evento;
4. localizar evento financeiro `deposit_received` válido para o pedido inicial, registrado sob CAP-07; `orders.status` isolado não serve;
5. localizar evidência aprovada e vigente de `invitation_ready`;
6. localizar evidência aprovada e vigente de `client_panel_ready`;
7. confirmar que o snapshot inicial é elegível e que a quota contratada permite a tranche de 20;
8. confirmar que não existe concessão inicial anterior para o evento;
9. inserir concessão exatamente 20, com vínculo direto ao snapshot e `source_key` única por evento;
10. atualizar projeções e gravar auditoria append-only;
11. confirmar a transação.

Qualquer falha, inconsistência, evidência ausente/obsoleta, duplicidade ou falha de auditoria deve abortar a operação integralmente. A rotina não aceita do navegador quantidade, estado de prontidão, ator, pedido/evento como autoridade nem qualquer booleano equivalente a `ready=true`.

## 5. Relação entre prontidão e versões

Uma aprovação só vale para a revisão de artefato efetivamente testada. Se o convite ou painel mudar depois da aprovação, o servidor deve exigir nova evidência para a revisão atual antes da liberação, conforme política de versionamento a definir. Não basta existir uma aprovação histórica para uma versão anterior.

Para o painel, a evidência QA deve referenciar um conjunto de testes identificado e resultado verificável. Enquanto o painel não tiver backend/Auth reais, o QA de protótipo não deve ser descrito como validação de produção real; a evidência deve indicar claramente ambiente e limitações.

## 6. Testes de aceitação obrigatórios

1. Sinal ausente, pendente ou de outro pedido: CAP-06 nega.
2. Convite sem evidência aprovada vigente: nega.
3. Painel sem evidência QA aprovada vigente: nega.
4. Evidência de outro evento/tenant/pedido: nega.
5. Evidência de versão anterior: nega.
6. Usuário sem CAP-05 não registra prontidão do convite.
7. Usuário sem autoridade QA não aprova prontidão do painel.
8. Usuário sem CAP-06 não libera a tranche.
9. CAP-05, CAP-07 ou role genérica não substitui CAP-06.
10. Payload com `ready=true`, ator ou quantidade adulterados não altera a decisão do servidor.
11. Duas liberações concorrentes resultam em uma única concessão de 20.
12. Repetição idempotente equivalente retorna o resultado existente.
13. Falha de auditoria ou ledger reverte integralmente a liberação.
14. Mudança de artefato após QA invalida a evidência anterior conforme regra de versão.
15. Reconciliar a concessão com o snapshot inicial e a conta do evento.

## 7. Portões ainda abertos

Este contrato não aprova a governança de capabilities nem autoriza implementação. Permanecem necessários:
- aprovação de quem pode validar QA do painel e qual capability/escopo será usada;
- aprovação do ciclo de vida, delegação, substituição e revogação de CAP-05/CAP-06 e da futura autoridade QA;
- definição do identificador/revisão dos artefatos e dos testes mínimos do painel;
- validação das FKs, constraints, RLS, grants e funções contra o schema real;
- ambiente Supabase local descartável e testes automatizados/concorrentes.

D-02 a D-06 continuam pendentes nos respectivos escopos. O consumo/compartilhamento não é criado nem ativado por este contrato. Nenhuma migration, alteração remota, Auth, grant, policy, função, deploy ou merge é autorizado por este documento.


## 8. Modelo lógico proposto para evidências persistidas — 22/12/2026

Para eliminar o campo genérico/sem FK `release_evidence_id` e permitir auditoria, propõe-se uma entidade append-only `event_readiness_evidence`. É uma proposta de modelo lógico; nome, tipos, FKs e constraints ainda dependem de revisão do schema completo.

| Campo lógico | Obrigatório | Regra |
|---|---:|---|
| `id` | Sim | UUID imutável |
| `tenant_id`, `event_id`, `order_id`, `quota_contract_id` | Sim | FKs compostas; mesmo tenant/evento/pedido e snapshot inicial |
| `milestone_code` | Sim | `invitation_ready` ou `client_panel_ready`; domínio restrito |
| `result` | Sim | `approved` ou `rejected`; sem default de aprovação |
| `artifact_revision` | Sim | Identificador imutável de revisão/build do artefato avaliado |
| `artifact_digest` | Sim | Hash criptográfico calculado/validado no servidor para vincular evidência ao conteúdo exato |
| `environment_code` | Sim | `staging`, `production` ou outro valor explicitamente aprovado; nunca inferir produção |
| `test_suite_id` | Condicional | Obrigatório para `client_panel_ready`; identifica conjunto de testes/versionamento |
| `test_result_ref` | Condicional | Referência auditável ao relatório de QA; não armazenar segredo |
| `verified_by` | Sim | Derivado da sessão autenticada no servidor |
| `verified_capability` | Sim | Código de capability efetivamente validada no servidor; valor não aceito do cliente |
| `verified_at` | Sim | Timestamp do banco |
| `idempotency_key` | Sim | Única no escopo de evento + marco + revisão + ator/ação, conforme contrato de idempotência |
| `correlation_id` | Recomendado | Correlação com auditoria e liberação |
| `evidence_note` | Condicional | Nota curta; sem dados pessoais desnecessários, credenciais ou tokens |

**Invariantes propostas:**
1. `invitation_ready` só pode ser registrada por CAP-05; `client_panel_ready` só por autoridade QA aprovada (CAP-23 proposta).
2. Evidência sempre pertence ao snapshot inicial e ao evento correto; não pode ser reaproveitada em outro pedido, evento ou tenant.
3. Hash/revisão devem identificar exatamente o artefato avaliado. O servidor calcula/valida digest; não confiar em digest enviado sem conferir o artefato.
4. Para o painel, `test_suite_id`, versão da suíte, ambiente e resultado verificável são obrigatórios.
5. Uma rejeição não pode ser atualizada para aprovação. Nova avaliação gera novo registro.
6. Uma aprovação anterior não permanece válida após mudança do digest/revisão. CAP-06 exige a evidência aprovada mais recente para o digest atualmente publicado/testado.
7. Duplicidade idempotente equivalente retorna registro existente; mesma chave com conteúdo divergente retorna conflito.
8. A evidência não libera quota. Somente CAP-06 consome os gates e cria a concessão de 20 na mesma transação.
9. `production_tasks` pode apontar para evidência por referência, mas não substitui a entidade nem é fonte de aprovação.
10. Nenhum papel da aplicação pode UPDATE/DELETE; correção exige nova avaliação/evento com trilha.

### 8.1 Estado de prontidão derivado

Não armazenar um booleano editável `ready=true`. O servidor deriva o gate:
- sinal válido do pedido inicial + evidência aprovada e vigente de `invitation_ready` + evidência aprovada e vigente de `client_panel_ready` + snapshot inicial elegível + nenhuma concessão inicial prévia = elegibilidade para CAP-06;
- qualquer evidência rejeitada, obsoleta, divergente ou ausente mantém o gate fechado;
- QA de protótipo em ambiente local/homologação não comprova operação real em produção. O campo de ambiente e as limitações devem permanecer visíveis na auditoria.

### 8.2 Vínculo com o ledger

A proposta `release_evidence_id` do ledger deve ser substituída por referência tipada `readiness_evidence_id` para a evidência que fecha o gate de liberação inicial, ou por uma entidade de decisão de liberação que referencie separadamente os dois registros (convite e painel). **Preferência técnica:** criar `quota_release_decisions` append-only como registro da decisão CAP-06, com FKs para a evidência de convite, evidência QA do painel, evento de sinal e snapshot inicial. O ledger aponta para essa decisão por FK tipada. Isso preserva as duas evidências independentes sem escolher uma delas como representante única.

A entidade `quota_release_decisions` é proposta e ainda não é schema aprovado. Deve conter ator CAP-06, timestamp do banco, evento/pedido/snapshot, referências exatas às duas evidências, chave idempotente e resultado. A inserção da decisão, concessão de 20, projeções e auditoria deve ser atômica.

## 9. Proposta de entidade da decisão de liberação

| Campo lógico | Obrigatório | Regra |
|---|---:|---|
| `id` | Sim | UUID |
| `tenant_id`, `event_id`, `order_id`, `quota_contract_id` | Sim | Escopo composto coerente |
| `deposit_payment_event_id` | Sim | Evento `deposit_received` confirmado do mesmo pedido |
| `invitation_evidence_id` | Sim | Evidência aprovada/vigente `invitation_ready` |
| `panel_qa_evidence_id` | Sim | Evidência aprovada/vigente `client_panel_ready` |
| `release_quantity` | Sim | Exatamente 20; não recebido do navegador |
| `released_by` | Sim | Ator autenticado e autorizado com CAP-06 |
| `released_at` | Sim | Timestamp do banco |
| `idempotency_key` | Sim | Única por evento e marco `initial-20` |
| `correlation_id` | Recomendado | Correlação de auditoria |

Não criar uma decisão se qualquer gate falhar. Uma única decisão aprovada por evento; concorrência protegida por lock estável e constraint de unicidade. A decisão não deve aceitar evidência de outro evento/pedido, nem revisão anterior.

## 10. Novos testes específicos da evidência de prontidão

Todos propostos e pendentes:
- READY-01: tarefa genérica concluída sem evidência estruturada não libera CAP-06.
- READY-02: ausência de evento de sinal do pedido inicial nega.
- READY-03: evidência de convite registrada sem CAP-05 nega.
- READY-04: evidência QA do painel registrada sem autoridade QA aprovada nega.
- READY-05: evidência de outro tenant/evento/pedido/snapshot nega.
- READY-06: digest do artefato divergente do conteúdo avaliado nega.
- READY-07: revisão anterior após alteração do convite nega.
- READY-08: revisão anterior após alteração do painel nega.
- READY-09: QA sem suíte/versão/resultado identificados nega.
- READY-10: QA de protótipo não é classificado como validação de produção.
- READY-11: resultado `rejected` não pode ser atualizado para `approved`.
- READY-12: reavaliação gera novo registro append-only e preserva o anterior.
- READY-13: duas liberações concorrentes geram uma única decisão e uma concessão de 20.
- READY-14: falha de gravação de decisão, ledger ou auditoria reverte a transação inteira.
- READY-15: repetição idempotente equivalente retorna a decisão existente.
- READY-16: mesma chave idempotente com evidência/revisão diferente gera conflito.

## 11. Pendências que não podem ser inferidas

- D-07: adoção da CAP-23 e autoridade QA, separação de atores e exceções.
- Identificador e mecanismo oficial de digest/revisão dos artefatos.
- Conjunto mínimo de testes do painel e quais ambientes são elegíveis para CAP-06.
- Definição final de FKs/constraints e relação entre `event_readiness_evidence`, `quota_release_decisions` e `invite_quota_ledger`.
- Custodiante/bootstrap CAP-22, ciclo de vida dos grants e aprovação da CAP-06.
- Disponibilidade do portal real: enquanto backend/Auth não estiverem implementados, QA só pode ser descrito no ambiente efetivamente testado.

Este adendo é documental, não altera D-01 nem aprova D-07. Não autoriza migration, RPC, grant, policy, Auth, deploy, merge ou liberação de quota.
