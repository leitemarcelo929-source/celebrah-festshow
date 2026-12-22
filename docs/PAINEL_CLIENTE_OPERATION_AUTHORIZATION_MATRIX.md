# Matriz de autorização por operação — Painel CELEBRAH

**Data:** 22/12/2026  
**Status:** matriz técnica proposta; não implementada.  
**Documentos relacionados:** `PAINEL_CLIENTE_FUNCTIONS_AND_PERMISSIONS.md`, `INTERNAL_CAPABILITY_CATALOG_GOVERNANCE.md`, `INTERNAL_CAPABILITY_GRANT_LIFECYCLE.md`.

## 1. Regra de leitura

Esta matriz cruza funções previstas com a capability interna necessária. Ela não concede grants nem autoriza implementação. O vínculo do contratante com o evento, RLS, integridade referencial, regras comerciais e idempotência continuam obrigatórios.

**Legenda:** “Permitido após implementação” significa que a regra já está especificada e pode ser implementada depois dos portões técnicos; não significa que exista hoje. “Bloqueado” significa que a decisão comercial ou governança ainda impede ativação.

## 2. Matriz das funções F-01 a F-13

| Função | Ator | Capability interna | Escopo exigido | Estado |
|---|---|---|---|---|
| F-01 `client_event_context()` | Contratante autenticado | Nenhuma capability interna; vínculo cliente-usuário-evento ativo | Eventos vinculados ao usuário | Especificada; Auth D-06 bloqueia onboarding real |
| F-02 `client_get_event_dashboard()` | Contratante autenticado | Nenhuma capability interna; vínculo ativo | Evento/pedido exato | Especificada; dados mínimos e RLS obrigatórios |
| F-03 `client_upsert_guest()` | Contratante | Nenhuma capability interna; vínculo ativo | Evento exato, convidado pertencente ao evento | Especificada; somente campos permitidos |
| F-03 `client_upsert_guest()` | Equipe CELEBRAH | `guest.manage` | Evento atribuído | Capability proposta; requer inclusão no catálogo |
| F-04 `client_archive_guest()` | Contratante | Nenhuma capability interna; vínculo ativo | Evento/convidado exatos | Especificada; apenas rascunho |
| F-04 `client_archive_guest()` | Equipe CELEBRAH | `guest.manage` | Evento atribuído | Capability proposta; requer inclusão no catálogo |
| F-05 `client_confirm_share()` | Contratante/equipe | Nenhuma capability interna para contratante; equipe precisaria `share.confirm` | Evento + convidado | **Bloqueada por D-02** |
| F-06 `client_request_resend()` | Contratante/equipe | Nenhuma capability interna para contratante; equipe precisaria `share.resend` | Evento + convidado | **Bloqueada por D-02** |
| F-07 `staff_revoke_share()` | Equipe CELEBRAH | `share.revoke` (CAP-11) | Evento + convidado | **Bloqueada por D-03/D-05** |
| F-08 `staff_compensate_invite_consumption()` (nome provisório) | Equipe CELEBRAH | `quota.compensate_consumption` (CAP-10, proposta de renomeação) | Evento + consumo original | **Bloqueada por D-03/D-04** |
| F-09 `staff_provision_event_access()` | Equipe CELEBRAH | `client_access.provision` (CAP-12) | Pedido + evento + usuário verificado | **Bloqueada por D-06** |
| F-10 `staff_revoke_event_access()` | Equipe CELEBRAH | `client_access.revoke` (CAP-13) | Pedido + evento + usuário | Proposta; precisa política de revogação e fluxo aprovado |
| F-11 `staff_record_deposit_and_authorize_production()` | Equipe financeira/comercial designada | `payment.record_deposit` (CAP-07) | Pedido | Proposta; grant explícito e auditoria obrigatórios |
| F-12 `staff_release_initial_quota()` | Equipe de produção designada | `quota.release_initial` (CAP-06) | Evento + pedido inicial | Regra D-01 aprovada; implementação/testes ainda pendentes |
| F-13 `staff_confirm_balance_payment_and_release_quota()` | Equipe financeira designada | `payment.confirm_balance` (CAP-08) + consequência `quota.release_paid_order` (CAP-09) | Pedido exato e snapshot imutável | **Restrita; governança financeira pendente** |

### Observações essenciais

1. CAP-08 autoriza a confirmação financeira; CAP-09 não deve ser uma ação manual separada. A liberação é consequência transacional da confirmação válida.
2. CAP-06 não permite liberar a cota integral; libera exatamente 20, uma única vez, após sinal e prontidão verificados.
3. F-05/F-06 não podem ser habilitadas só porque o usuário tem vínculo com evento: D-02 precisa definir o momento de consumo.
4. F-07/F-08 não podem ser habilitadas por grants até D-03/D-05 e D-03/D-04, respectivamente.
5. F-09/F-10 não devem usar membership tenant-wide para representar o contratante.
6. F-01/F-02/F-03/F-04 exigem vínculo ativo do contratante; não exigem capability interna para o cliente.
7. Toda ação da equipe exige membership interno ativo no tenant além da capability e escopo corretos.

## 3. Matriz de operações administrativas e financeiras

| Operação | Capability | Pré-condições adicionais | Efeito permitido | Negado |
|---|---|---|---|---|
| Criar/editar cliente | `client.read` não basta; capability mutável própria a definir | Tenant ativo e cliente no tenant | Dados cadastrais mínimos | Acesso entre tenants |
| Criar/editar evento | `event.manage` (CAP-02) | Cliente do mesmo tenant; datas válidas | Campos operacionais | Alterar tenant/cliente de pedido confirmado |
| Criar pedido draft | `order.manage_draft` (CAP-03) | Cliente/evento coerentes | Rascunho | Liberar quota ou marcar pagamento |
| Confirmar pedido | `order.confirm` (CAP-04) | Snapshot validado e integridade pedido-evento-cliente | Congelar vínculo comercial | Mudar IDs após confirmação |
| Administrar produção | `production.manage` (CAP-05) | Evento/pedido atribuído | Tarefas e prontidão | Confirmar quitação sem CAP-08 |
| Registrar sinal | `payment.record_deposit` (CAP-07) | Pedido elegível, referência mínima, idempotência | Registrar recebimento do sinal e autorizar produção | Liberar 120 ou saldo integral |
| Liberar 20 iniciais | `quota.release_initial` (CAP-06) | Sinal registrado; convite e painel prontos; quota elegível | Uma concessão de 20 por evento | Liberar parcela final ou duplicar bônus |
| Confirmar saldo | `payment.confirm_balance` (CAP-08) | Pedido exato, evidência/referência mínima, estado válido | Registrar quitação | Autodeclaração do cliente; confiar só em status genérico |
| Liberar quota do pedido quitado | `quota.release_paid_order` (CAP-09) | Decorre da confirmação CAP-08 na mesma transação | Diferença não liberada do snapshot daquele pedido | Liberar adicional não pago ou aceitar quantidade do browser |
| Compensar consumo | `quota.compensate_consumption` (CAP-10, proposta) | D-03/D-04 e governança aprovadas; consumo original tipado | Compensação append-only fora do ledger de concessões | Aumentar `released_total`, criar quota nova ou apagar consumo |
| Revogar compartilhamento | `share.revoke` (CAP-11) | D-03/D-05 aprovadas | Registrar revogação auditada | Restituir crédito automaticamente |
| Provisionar acesso cliente | `client_access.provision` (CAP-12) | D-06, identidade verificada e canal seguro | Criar vínculo mínimo por evento | Membership tenant-wide ou senha em texto |
| Revogar acesso cliente | `client_access.revoke` (CAP-13) | Motivo e vínculo exato | Bloquear acesso futuro | Apagar convidados, ledger ou histórico |
| Consultar auditoria | `audit.read` (CAP-14) | Tenant/evento atribuído e finalidade | Leitura mínima | Expor dados pessoais/logs de outros eventos |
| Gerir catálogo/preços | `catalog.manage` (CAP-16) | Aprovação comercial e auditoria | Alterar catálogo conforme política | Expor preço rascunho a operadores sem permissão |

**Lacuna identificada:** o catálogo atual tem `client.read`, mas não separa leitura de escrita de cadastro de cliente. Antes da implementação, acrescentar uma capability mutável específica (por exemplo, `client.manage`) ou definir formalmente que `event.manage` não abrange clientes. Esta matriz recomenda `client.manage` separada.

## 4. Verificações comuns a toda operação interna

Antes de executar uma operação, o servidor deve verificar nesta ordem:

1. Sessão autenticada e identidade derivada de `auth.uid()`.
2. Membership interno ativo no tenant.
3. Capability ativa, não expirada, não suspensa e não revogada.
4. Escopo exato da capability (tenant/evento/pedido/recurso).
5. Integridade dos vínculos tenant-cliente-evento-pedido.
6. Pré-condições comerciais e estado atual.
7. Chave idempotente quando houver efeitos financeiros, quota ou provisionamento.
8. Lock transacional para operações concorrentes.
9. Gravação de evento de auditoria append-only na mesma transação.
10. Retorno mínimo, sem dados de outros tenants ou detalhes internos sensíveis.

Se qualquer verificação falhar, negar a operação sem efeito parcial. Nunca usar role genérica como substituto da capability.

## 5. Separação de funções e conflitos

- Quem registra o sinal não recebe automaticamente CAP-08.
- Quem marca a produção pronta não recebe automaticamente CAP-08.
- A confirmação de saldo deve ser feita por pessoa explicitamente autorizada; dupla aprovação é recomendação ainda não aprovada.
- O cliente não confirma pagamento, não altera quota, não concede acesso e não gerencia grants.
- O administrador técnico não recebe autoridade comercial por operar infraestrutura.
- A pessoa que solicita uma capability sensível não deve aprovar a própria solicitação.
- Revogação de grant deve ser imediata no banco e não depender de expiração do JWT.
- A falha de auditoria bloqueia a operação sensível.

## 6. Testes de aceitação cruzados

1. owner sem CAP-08 não confirma saldo.
2. admin sem CAP-08 não confirma saldo.
3. operator sem CAP-08 não confirma saldo.
4. usuário com CAP-08 para pedido A não confirma pedido B.
5. CAP-02 de evento A não edita evento B.
6. grant expirado nega mesmo com sessão JWT válida.
7. grant revogado bloqueia RPC direta e UI.
8. cliente com vínculo no evento A não lê convidados do evento B.
9. cliente não executa F-11, F-12 ou F-13.
10. CAP-07 não libera quota.
11. CAP-06 libera exatamente 20 e só uma vez.
12. CAP-08 e CAP-09 em repetição não duplicam ledger.
13. CAP-09 não libera adicional diferente do pedido quitado.
14. F-05/F-06 permanecem negadas enquanto D-02 estiver pendente.
15. F-07 permanece negada enquanto D-03/D-05 estiverem pendentes.
16. F-08 permanece negada enquanto D-03/D-04 estiverem pendentes.
17. F-09 permanece negada enquanto D-06 estiver pendente.
18. operação com tenant/evento/pedido incompatível falha.
19. falta de auditoria provoca rollback.
20. concorrência de duas confirmações financeiras não duplica pagamento nem concessão.
21. usuário desligado não executa operações com grant residual.
22. tentativa de autoelevação é negada e auditada.

## 7. Pendências que precisam de aprovação do negócio

1. Quem concede/revoga capabilities e quem substitui o responsável.
2. Quem pode receber CAP-08 e se exige dupla aprovação.
3. Prazo padrão e revisão periódica de grants.
4. Capability própria para cadastro/edição de clientes (`client.manage`).
5. Se leitura de auditoria é separada de outras responsabilidades.
6. Política de mídia sensível e dados de menores.
7. Decisões D-02 a D-06 conforme Decision Register.

## 8. Portão de implementação

Esta matriz é documentação. Antes de qualquer SQL:
- reconciliar nomes com schema real;
- aprovar capabilities e governança;
- aprovar decisões comerciais bloqueantes;
- criar migrations apenas em banco local descartável;
- implementar RLS, grants, funções e constraints;
- executar testes adversariais e E2E;
- fazer revisão de segurança independente.

## 9. Limites

Nenhuma capability/grant foi criado. Nenhuma role, policy, função, migration, Auth ou dado foi alterado. Nenhuma mudança foi feita no Supabase remoto. Não houve merge, deploy ou publicação.


## 10. Emenda de reconciliação com o catálogo — 22/12/2026

Esta seção responde à auditoria `PAINEL_CLIENTE_AUTHORIZATION_CONSISTENCY_AUDIT.md` e à emenda do catálogo `INTERNAL_CAPABILITY_CATALOG_GOVERNANCE.md`. Em caso de conflito, usar os códigos e limites desta emenda e do catálogo atualizado. Todos os estados continuam documentais, não implementados.

| Operação interna | Capability reconciliada | Escopo | Regra |
|---|---|---|---|
| Consultar cadastro do cliente | CAP-01 `client.read` | tenant/cliente atribuído | Somente leitura mínima |
| Criar/editar cadastro do cliente | CAP-18 `client.manage` | tenant + cliente | Não herdada de `client.read` |
| Criar/editar/arquivar convidado pela equipe | CAP-19 `guest.manage` | evento + convidado | Separar da função do contratante |
| Confirmar compartilhamento/consumo | CAP-20 `share.confirm` | evento + convidado | Bloqueada por D-02 |
| Reenviar convite | CAP-21 `share.resend` | evento + convidado | Bloqueada por D-02 |
| Gerenciar grants internos | CAP-22 `capability.grant.manage` | tenant + capability + escopo delegável | Bloqueada até governança aprovada; sem autoelevação |
| Liberar quota após quitação | CAP-09 `quota.release_paid_order` | pedido + snapshot | System-only; consequência da CAP-08, nunca grant humano |

### 10.1 Separação de funções de cliente e equipe

As operações de contratante devem usar funções `client_*` e validar vínculo ativo cliente-usuário-evento. As operações internas devem usar funções `staff_*` ou equivalente e validar membership interno ativo + capability específica + escopo. Não reutilizar uma função privilegiada comum que decida o ator por parâmetro enviado pelo navegador. Se uma implementação compartilhar lógica interna, a separação dos caminhos de autorização deve ser feita no servidor e testada independentemente.

### 10.2 Marco verificável da liberação inicial (D-01)

A regra comercial permanece: sinal recebido autoriza produção; quando convite e painel estiverem prontos, a equipe autorizada libera exatamente 20 convites uma única vez por evento. Antes de implementar CAP-06, o desenho técnico deve apontar para registros persistidos e auditáveis que comprovem:

1. recebimento do sinal registrado por ator autorizado (CAP-07);
2. prontidão do convite registrada pela função de produção autorizada (CAP-05);
3. prontidão do painel confirmada por verificação técnica/QA registrada, não por parâmetro livre do navegador;
4. inexistência de concessão inicial anterior para o evento;
5. elegibilidade e quantidade calculadas no servidor sob transação/lock.

Os nomes de campos/tabelas e a autoridade de QA ainda devem ser validados contra o schema real. Este texto não inventa estruturas existentes nem altera a decisão comercial.

### 10.3 Regras financeiras

CAP-07 registra sinal e não libera quota integral. CAP-08 confirma quitação do pedido específico com evidência/referência idempotente. CAP-09 libera, na mesma transação, somente a parcela elegível do snapshot daquele pedido. `orders.status='paid'` isoladamente não é evidência suficiente. Cancelamento, estorno e reembolso continuam fora do escopo até decisão formal.

### 10.4 Testes cruzados adicionais

1. CAP-01 não permite UPDATE em cadastro.
2. CAP-18 não concede acesso a convidados, pagamento ou quota.
3. CAP-19 não permite compartilhar enquanto D-02 estiver pendente.
4. CAP-20/CAP-21 negadas por RPC direta e interface enquanto D-02 estiver pendente.
5. CAP-22 não permite ao ator conceder-se a si próprio CAP-08 ou CAP-10.
6. CAP-22 não permite delegar além da autoridade/escopo do concedente.
7. CAP-09 não pode ser atribuída a pessoa nem invocada diretamente.
8. CAP-06 falha se qualquer evidência de D-01 estiver ausente, duplicada ou inconsistente.
9. CAP-08/CAP-09 falham integralmente se auditoria ou ledger não puderem ser gravados.
10. funções de cliente e equipe não atravessam suas fronteiras de autorização por troca de parâmetros.

### 10.5 Portão de implementação atualizado

Não gerar migrations enquanto governança de CAP-22, atribuição financeira CAP-08, marcos técnicos de D-01, decisões D-02 a D-06 e políticas de cancelamento/reembolso não estiverem formalmente resolvidos. Depois disso, validar schema e constraints e executar testes adversariais somente em banco local descartável.


### 10.6 Evidência de prontidão para F-12/CAP-06 — 22/12/2026

F-12 não pode usar uma tarefa genérica concluída como prova suficiente de convite e painel prontos. A migration atual de `production_tasks` não registra revisão de artefato nem aprovação QA do painel; sua policy de escrita também ainda usa roles genéricas, sem enforcement granular de CAP-05. Até correção futura, a tabela serve apenas como controle de tarefas.

O contrato de evidências e os gates propostos estão em `docs/PAINEL_CLIENTE_INITIAL_RELEASE_READINESS_CONTRACT.md`. A CAP-06 deverá validar no servidor: sinal registrado sob CAP-07, evidência vigente de convite sob CAP-05, evidência QA vigente do painel por autoridade a aprovar, snapshot elegível, ausência de concessão anterior e lock da conta do evento. A liberação será exatamente 20 e atômica com ledger/projeções/auditoria.

A capability/autoridade de QA ainda não está definida; não inferir que CAP-05, owner, admin ou operator a concede. F-12 continua documental e não implementada até a governança e os testes serem aprovados.


### 10.7 Proposta de autoridade QA — 22/12/2026

A proposta `docs/PAINEL_CLIENTE_QA_AND_CAPABILITY_GOVERNANCE_PROPOSAL.md` adiciona CAP-23 `quality.verify_panel`, ainda não aprovada. CAP-23 deve ter escopo de evento/pedido e revisão de artefato, registrando aprovação/reprovação append-only. Não substitui CAP-05 e não concede CAP-06.

Até aprovação da governança, a matriz lógica é:
- CAP-05: evidência de prontidão do convite;
- CAP-23: evidência QA do painel;
- CAP-06: liberação inicial exata de 20, após validação servidor-side das evidências e sinal;
- CAP-07: registro do sinal, sem liberar quota.

Recomenda-se separação de atores entre autor da evidência de produção, aprovador QA e executor CAP-06. A obrigatoriedade dessa separação e exceções precisam de aprovação. A ausência de CAP-23/custodiante de governança mantém CAP-06 bloqueada; não autoriza fallback para role genérica.

### 10.8 Controles de desligamento e modelo de ameaças — 22/12/2026

Mudança de função não amplia grants automaticamente. Desligamento/afastamento/suspeita de comprometimento deve bloquear membership e grants no banco, preservar trilha append-only e testar chamadas com sessão/JWT preexistente. Substituto recebe nova concessão, nunca cópia automática. Ver `INTERNAL_CAPABILITY_GRANT_LIFECYCLE.md`, seção 15.

O modelo de ameaças `PAINEL_CLIENTE_CAPABILITY_THREAT_MODEL.md` exige testes negativos para escopo cruzado, autoelevação, grant expirado/revogado, concorrência, auditoria/ledger, RPC direta, SECURITY DEFINER/search_path e Storage. São requisitos documentais, não controles já implementados.


## 11. Distinção de operações de quota — proposta documental

- CAP-10 deixa de ser descrita como ajuste genérico e passa a ser proposta para `quota.compensate_consumption`, exclusivamente para compensar consumo original elegível, caso D-03/D-04 sejam aprovadas.
- Compra adicional/aditivo não usa CAP-10: cria pedido/snapshot próprio e percorre CAP-08/CAP-09.
- Reconciliação de projeção não é uma capability de concessão e não pode criar quota. Qualquer correção excepcional de dados precisa de procedimento técnico auditado próprio, ainda não especificado.
- `quota.release_paid_order` (CAP-09) permanece system-only e consequência transacional de CAP-08, não uma permissão humana.

A renomeação de CAP-10 é proposta para revisão, não aprovação de governança ou grant.


### 10.9 Evidência e decisão de liberação CAP-06 — 22/12/2026

A proposta de modelo persistido está descrita em `PAINEL_CLIENTE_INITIAL_RELEASE_READINESS_CONTRACT.md` e no modelo físico, seção 14:

- CAP-05 grava evento append-only `invitation_ready`, vinculado à revisão/digest do convite.
- CAP-23 (proposta pendente D-07) grava evento append-only `client_panel_ready`, vinculado à revisão/digest, ambiente e suíte/resultado QA.
- CAP-06 valida sinal do pedido inicial e as duas evidências aprovadas/vigentes; grava `quota_release_decisions` e concessão de exatamente 20 de forma atômica.
- `production_tasks` não é prova suficiente. O ledger inicial deve referenciar a decisão tipada, não um `release_evidence_id` genérico.
- QA de protótipo não pode ser rotulado como validação de produção real.

A proposta não cria CAP-23 nem grants, não define a política final de independência dos atores e mantém CAP-06 bloqueada até governança e testes.
