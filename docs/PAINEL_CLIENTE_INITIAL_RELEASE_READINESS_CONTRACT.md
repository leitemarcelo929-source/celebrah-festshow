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
