# Painel do Cliente — especificação de funções e permissões

**Status:** especificação técnica proposta — não implementada  
**Escopo:** operações do contratante no painel vinculado a um pedido/evento  
**Dependências:** `PAINEL_CLIENTE_DATA_CONTRACT.md`, `PAINEL_CLIENTE_PHYSICAL_DATA_MODEL.md` e `PAINEL_CLIENTE_MODEL_TEST_TRACEABILITY.md`

Este documento define a fronteira de autorização e o comportamento esperado das funções do banco. Não contém migração executável e não autoriza alterações em banco remoto.

## 1. Princípios obrigatórios

1. O navegador nunca define tenant, pedido, evento, usuário executor, saldo, consumo ou estado final de envio como informação confiável.
2. Toda operação identifica o usuário por `auth.uid()`; IDs recebidos são apenas referências e precisam ser revalidados no servidor.
3. O contratante só opera sobre o par pedido/evento para o qual existe vínculo ativo em `event_client_access`.
4. Não conceder ao cliente associação ampla em `memberships` apenas para liberar o painel.
5. Tabelas de concessões e eventos de consumo são append-only para os papéis da aplicação. Correções são lançamentos compensatórios auditados.
6. Preferir funções `SECURITY INVOKER` com RLS. Se uma função precisar legitimamente de privilégios elevados, mantê-la em schema não exposto, usar proprietário dedicado sem login, `search_path` fixo, checagem explícita de identidade/autorização e grants mínimos. Nunca deixar EXECUTE para PUBLIC.
7. Não expor `service_role`, chaves secretas ou credenciais privilegiadas no navegador.
8. Toda operação mutável deve ser transacional e idempotente quando houver risco de repetição.

## 2. Papéis e matriz de permissões

| Capacidade | Contratante do evento | Operador CELEBRAH | Administrador técnico |
|---|---:|---:|---:|
| Consultar resumo e saldo do próprio evento | Sim | Sim, conforme atribuição | Diagnóstico controlado |
| Criar/editar convidado em rascunho | Sim | Sim | Não operacional |
| Arquivar convidado em rascunho | Sim | Sim | Não operacional |
| Confirmar compartilhamento inicial | **Bloqueado até aprovação de D-02** | **Bloqueado até aprovação de D-02** | Não |
| Solicitar reenvio | **Bloqueado até definição do fluxo D-02** | **Bloqueado até definição do fluxo D-02** | Não |
| Revogar compartilhamento | Não | **Bloqueado até aprovação de D-03 e D-05** | Não |
| Conceder/ajustar créditos | Não | Somente com capability específica aprovada e fluxo auditado | Não por privilégio técnico genérico |
| Provisionar/revogar acesso do cliente | Não | Somente com capability de provisionamento aprovada; onboarding real bloqueado até D-06 | Suporte técnico restrito, sem ação comercial implícita |
| Consultar histórico de auditoria | Somente histórico do próprio evento, visão limitada | Sim, conforme atribuição | Acesso técnico justificado |

**Regra de menor privilégio:** o cliente não recebe INSERT/UPDATE/DELETE direto nas tabelas de ledger, eventos de entrega, vínculos de acesso ou logs. A interface chama funções controladas; o banco revalida cada ação.

## 3. Estratégia de schema e grants

- Funções de leitura estritamente necessárias podem ficar no schema exposto, desde que sejam `SECURITY INVOKER`, RLS esteja correta e o retorno seja mínimo.
- Funções privilegiadas devem ficar em schema privado não exposto à Data API (por exemplo, `private`), sem EXECUTE para `PUBLIC`, `anon` ou papéis genéricos.
- Se a chamada do cliente precisar atravessar uma fronteira privilegiada, usar uma pequena função pública invoker como fachada, que valide contexto e invoque somente a rotina privada autorizada; ou manter a operação inteiramente invoker se as permissões/RLS permitirem.
- Não usar `SECURITY DEFINER` como atalho para contornar RLS. Qualquer exceção precisa de justificativa documentada e revisão de segurança.
- Revogar privilégios padrão desnecessários. Conceder EXECUTE apenas a `authenticated` nas funções de cliente necessárias; funções administrativas a um papel interno específico, nunca ao cliente.
- Para tabelas em schema exposto: RLS habilitada; políticas por evento/pedido, não apenas `TO authenticated`. Views devem usar `security_invoker = true` quando suportado, ou ficar inacessíveis aos papéis públicos.

Os nomes de papéis e schemas acima são alvos de projeto; precisam ser conciliados com os papéis reais do repositório antes de gerar SQL.

## 4. Contexto de autorização comum

Toda função do contratante deve aplicar, nesta ordem:

1. Exigir sessão autenticada; sem `auth.uid()`, retornar erro de não autorizado.
2. Resolver o vínculo ativo do usuário em `event_client_access` para o evento/pedido alvo.
3. Confirmar consistência entre `tenant_id`, `order_id` e `event_id`; não confiar em IDs independentes enviados pelo navegador.
4. Confirmar que pedido e evento pertencem ao mesmo tenant e que o vínculo não está suspenso/revogado.
5. Para mutações, validar estado atual, regras comerciais e limites sob bloqueio transacional.
6. Registrar ator, timestamp, origem da ação e correlação/idempotência sem armazenar dados pessoais desnecessários.

A função não deve revelar se um ID de outro cliente existe. IDs não autorizados devem produzir resposta indistinguível de recurso inexistente, evitando enumeração.

## 5. Catálogo de funções

### F-01 — `client_event_context()`

**Finalidade:** devolver o contexto mínimo dos eventos acessíveis ao usuário autenticado.

- Entrada: nenhuma; identidade vem de `auth.uid()`.
- Saída: lista de eventos/pedidos vinculados, nome de exibição do evento, situação de acesso e resumo de quota (concedida, consumida, restante), sem dados de outros eventos.
- Permissões: `authenticated`; `anon` negado.
- Segurança: invoker + RLS; não aceitar `tenant_id` ou `user_id` como parâmetros.
- Erros: `AUTH_REQUIRED`; retorno vazio quando não houver eventos autorizados.
- Auditoria: leitura agregada opcional; não registrar cada refresh para evitar ruído.

### F-02 — `client_get_event_dashboard(p_event_id)`

**Finalidade:** obter convidados e indicadores do evento autorizado.

- Entrada: `p_event_id`.
- Saída: convidados visíveis, quantidade de convites em rascunho, compartilhados, saldo, quantidade de pessoas e respostas RSVP separadas.
- Permissões: contratante com vínculo ativo para o evento.
- Segurança: invoker + RLS; filtrar sempre pelo vínculo evento/pedido do usuário.
- Erros: `AUTH_REQUIRED`, `EVENT_NOT_FOUND` (também para evento alheio), `ACCESS_SUSPENDED`.
- Regra: nunca misturar convites com pessoas. Um grupo familiar é um convite; `party_size` representa pessoas.

### F-03 — `client_upsert_guest(p_event_id, p_guest_id, p_name, p_phone, p_party_size)`

**Finalidade:** criar ou editar convidado enquanto o convite estiver em rascunho.

- Entrada: evento; ID opcional para edição; nome; telefone; tamanho do grupo.
- Saída: ID e representação atualizada do convidado.
- Permissões: contratante autorizado e operador CELEBRAH autorizado.
- Validações: nome não vazio; telefone normalizado/validado conforme regra nacional a definir; `party_size` inteiro positivo e limitado por regra de produto; convidado pertence ao mesmo evento.
- Segurança: invoker + RLS; campos de tenant/evento/estado de envio não podem ser alterados livremente pelo cliente.
- Edição após compartilhamento: permitir apenas campos não críticos, com histórico; nunca desfazer consumo nem mudar o evento.
- Erros: `AUTH_REQUIRED`, `EVENT_NOT_FOUND`, `INVALID_NAME`, `INVALID_PHONE`, `INVALID_PARTY_SIZE`, `GUEST_NOT_EDITABLE`.
- Auditoria: registrar criação/edição com ator e campos alterados, evitando duplicar telefone/nome em logs.

### F-04 — `client_archive_guest(p_event_id, p_guest_id)`

**Finalidade:** arquivar um convidado ainda não compartilhado.

- Entrada: evento e convidado.
- Permissões: contratante autorizado; operador autorizado.
- Regra: somente rascunhos podem ser arquivados pelo cliente. Um compartilhamento já confirmado não pode ser apagado fisicamente nem ter consumo removido.
- Segurança: invoker + RLS; soft delete/archived_at.
- Erros: `GUEST_NOT_FOUND`, `GUEST_ALREADY_SHARED`, `ACCESS_DENIED`.
- Auditoria: evento de arquivamento.

### F-05 — `client_confirm_share(p_event_id, p_guest_id, p_idempotency_key)`

**Status comercial: BLOQUEADO até decisão D-02.** O fluxo abaixo é proposta técnica, não regra aprovada. Não implementar nem ativar a função até definir quem confirma o compartilhamento e qual ação consome a cota.

**Finalidade proposta:** registrar a confirmação explícita de que o contratante compartilhou o convite.

- Entrada: evento, convidado, chave de idempotência gerada por operação.
- Permissões: contratante autorizado; operador CELEBRAH autorizado.
- Pré-condições: convidado pertence ao evento, está ativo e ainda não possui consumo inicial; há pelo menos um crédito disponível.
- Transação obrigatória:
  1. validar autorização e vínculo;
  2. bloquear a linha estável de conta de quota do pedido/evento (não apenas linhas do ledger);
  3. verificar chave idempotente;
  4. verificar se já existe consumo inicial para aquele convidado;
  5. calcular saldo a partir das concessões válidas menos consumo líquido após compensações autorizadas;
  6. se saldo positivo, inserir evento único de consumo e atualizar projeção de estado;
  7. confirmar tudo atomicamente.
- Restrição de unicidade: no máximo um consumo inicial ativo por convidado. Idempotência por chave sozinha não basta.
- Reenvio: nunca cria novo consumo inicial.
- Sem saldo: `QUOTA_EXHAUSTED`; nenhuma alteração parcial.
- Sem prova de entrega: nome da ação na interface deve ser “Confirmar compartilhamento”, não “WhatsApp entregue”. Abrir WhatsApp não comprova entrega.
- Erros: `AUTH_REQUIRED`, `GUEST_NOT_FOUND`, `QUOTA_EXHAUSTED`, `ALREADY_SHARED`, `IDEMPOTENCY_CONFLICT`.
- Auditoria: ator, timestamp, guest, event, order, chave de idempotência e resultado.

### F-06 — `client_request_resend(p_event_id, p_guest_id, p_idempotency_key)`

**Status comercial: BLOQUEADO até decisão D-02 e revisão do fluxo de envio.** Não ativar reenvio antes de fechar a semântica de compartilhamento.

**Finalidade proposta:** registrar uma solicitação de reenvio de convite já compartilhado.

- Entrada: evento, convidado e chave idempotente.
- Permissões: contratante autorizado; operador autorizado.
- Pré-condição: existe compartilhamento inicial válido.
- Regra: cria tentativa/histórico de reenvio, sem consumir outro crédito.
- Não afirmar entrega confirmada por WhatsApp.
- Erros: `GUEST_NOT_SHARED`, `GUEST_NOT_FOUND`, `IDEMPOTENCY_CONFLICT`.
- Auditoria: ator, tentativa, timestamp e canal declarado.

### F-07 — `staff_revoke_share(p_event_id, p_guest_id, p_reason)`

**Status comercial: BLOQUEADO até decisão D-03 e D-05.** A política de devolução de cota e reativação ainda não foi aprovada. Não implementar o comportamento abaixo como regra final.

**Finalidade proposta:** revogar o compartilhamento operacional de um convite.

- Permissões: papel interno CELEBRAH explicitamente autorizado; contratante não pode chamar.
- Validação: motivo obrigatório; convidado/evento autorizados; compartilhamento anterior existente.
- Regra padrão: revogar não devolve crédito automaticamente. Qualquer restituição exige lançamento separado e autorizado.
- Transação: inserir evento de revogação e atualizar projeção de estado; preservar histórico.
- Erros: `STAFF_ONLY`, `REASON_REQUIRED`, `NOTHING_TO_REVOKE`.
- Auditoria obrigatória com operador e motivo.

### F-08 — `staff_compensate_invite_consumption(...)` (nome e assinatura provisórios)

**Status comercial: BLOQUEADO até decisões D-03 e D-04.** Não implementar compensação/restauração de quota até aprovação da política e da autoridade responsável.

**Finalidade proposta:** registrar compensação excepcional de um evento de consumo elegível. A operação não altera o contratado, não cria nova concessão e não insere crédito no `invite_quota_ledger`.

- Permissões: capability específica proposta `quota.compensate_consumption` (CAP-10 com renomeação documental pendente de aprovação); roles `owner/admin/operator` não concedem autorização implícita.
- Validação: evento de consumo original tipado; quantidade positiva e não superior ao consumo elegível ainda não compensado; motivo/evidência obrigatórios; chave idempotente; ator e escopo autorizados; política D-03/D-04 aprovada.
- Regra: inserir registro append-only de compensação ligado ao evento de consumo original; recalcular somente consumo líquido e saldo derivado. Nunca aumentar `released_total`, editar consumo original ou alterar snapshot contratual.
- Compra adicional/aditivo não usa F-08: exige pedido/snapshot próprio e fluxo CAP-08/CAP-09.
- Correção de projeção é reconciliação derivada, não compensação.
- Erros propostos: `STAFF_ONLY`, `REASON_REQUIRED`, `COMPENSATION_EXCEEDS_ELIGIBLE_CONSUMPTION`, `DUPLICATE_COMPENSATION`, `IDEMPOTENCY_CONFLICT`, `INVALID_EVENT_CONSUMPTION`.
- Auditoria obrigatória; operação deve ser rara, revisável e permanecer indisponível enquanto as decisões e capabilities não forem aprovadas.

### F-09 — `staff_provision_event_access(p_order_id, p_event_id, p_user_id)`

**Status de primeiro acesso: BLOQUEADO até D-06 e aprovação da capability de provisionamento.** A tabela de vínculo pode ser preparada, mas não ativar envio de convite Auth nem onboarding até definição do canal e do fluxo seguro.

**Finalidade proposta:** conceder acesso do contratante ao evento após validação comercial e identidade.

- Permissões: capability interna específica de provisionamento, a aprovar; não presumir que qualquer operador possa convidar usuários.
- Validações: pedido/evento do mesmo tenant; elegibilidade comercial confirmada; identidade do usuário verificada; não criar membership tenant-wide.
- Regra: provisionar vínculo mínimo em `event_client_access`; não criar conta pública automaticamente sem fluxo de verificação.
- Erros: `STAFF_ONLY`, `ORDER_NOT_ELIGIBLE`, `IDENTITY_NOT_VERIFIED`, `ORDER_EVENT_MISMATCH`.
- Auditoria: quem provisionou, para quem, quando e qual pedido/evento.

### F-10 — `staff_revoke_event_access(p_order_id, p_event_id, p_user_id, p_reason)`

**Finalidade:** suspender ou revogar acesso do cliente.

- Permissões: operador interno autorizado.
- Validação: motivo obrigatório; vínculo existente.
- Regra: revogar acesso não apaga convidados, histórico, quota ou consumo.
- Auditoria: motivo, executor e timestamp.

## 6. Conta estável de quota e concorrência

Não usar a tabela de ledger como único mecanismo de bloqueio: em um evento ainda sem lançamentos, duas transações podem não ter uma linha comum para bloquear.

Criar uma linha estável por evento, por exemplo `invite_quota_accounts`, com chave única (`tenant_id, event_id`). A conta agrega vários pedidos do mesmo evento; snapshots, pagamentos e lançamentos do ledger preservam o `order_id` de origem. Essa linha:

- é criada no provisionamento do evento;
- funciona como mutex transacional para operações de consumo e ajustes;
- não é fonte do saldo; o ledger continua sendo a fonte contábil;
- não pode ser escrita diretamente pelo cliente;
- é bloqueada com `SELECT ... FOR UPDATE` dentro de toda função que altere saldo/consumo.

Ordem de bloqueio recomendada: conta de quota → convidado → ledger/eventos. Todas as funções devem seguir a mesma ordem para reduzir deadlocks.

## 7. Definição de saldo e ledger

Adotar sinal único e explícito:

- concessões efetivamente liberadas: quantidade positiva, sempre vinculada ao pedido/snapshot de origem; quantidades contratadas ainda bloqueadas não entram no ledger;
- restituição administrativa: lançamento positivo separado, referenciando o consumo original;
- consumo: evento de entrega/compartilhamento inicial, quantidade unitária;
- revogação e reenvio: eventos de histórico sem alteração de saldo.

Fórmula conceitual:

`saldo = soma(concessões válidas) + soma(restituições válidas) - quantidade(consumos iniciais não restituídos)`

A unicidade de consumo por convidado e a unicidade de restituição por consumo devem ser garantidas por constraints/índices, além da validação na função.

Composição comercial contratada: pacote-base 100; bônus único CELEBRAH +20 quando elegível; blocos adicionais cumulativos de 30, 50 ou 100. Essa composição deve ser congelada em snapshot estruturado e imutável por pedido; não interpretar texto livre de `order_items`. **Isso define a quota contratada, não a quota imediatamente liberada.** A primeira concessão é exatamente 20 após convite e painel prontos; o restante é concedido somente após quitação administrativa. O ledger contém apenas concessões efetivamente liberadas e ajustes aprovados.

**Regra comercial aprovada (22/12/2026):** o sinal autoriza produção, não a quota integral. A tranche inicial de 20 é liberada quando convite e painel estiverem prontos. Após o consumo dos 20, o compartilhamento fica bloqueado até confirmação administrativa da quitação do saldo. O backend calcula e libera o restante contratado. Não inferir a etapa somente de `orders.status = 'paid'`; registrar explicitamente os marcos e a auditoria.

## 7A. Operação administrativa de confirmação do saldo e liberação final

Adicionar função lógica administrativa específica, por exemplo `staff_confirm_balance_payment_and_release_quota(p_order_id, p_event_id, p_payment_reference, p_reason)`.

- Disponível somente a papel CELEBRAH com permissão financeira explícita; não basta ser contratante nem operador comum.
- Deve validar que a primeira tranche de 20 foi concedida e conferir o estado comercial do pedido.
- Registra quem confirmou, quando, qual pedido/evento e referência mínima do pagamento; não armazenar dados bancários/cartão.
- Na mesma transação, grava a quitação e concede somente a parcela ainda não liberada do snapshot daquele pedido, com chave idempotente, atualizando o estágio. Quitar o pedido inicial libera seus 100 restantes após o gate dos 20; quitar um pedido adicional libera somente a quantidade daquele pedido. Pedidos adicionais não pagos permanecem bloqueados.
- Segunda chamada não duplica concessão; se já quitado, retorna estado confirmado sem novo crédito.
- A quantidade restante é calculada no servidor a partir do snapshot imutável do pedido específico e das concessões já liberadas para esse pedido; nunca aceita saldo livre informado pelo navegador. A conta agregada do evento não autoriza liberar outros pedidos.
- Não liberar a quota completa só porque o cliente declarou pagamento ou porque o pedido recebeu status genérico.

Na matriz de permissões: confirmar quitação e liberar quota restante = equipe CELEBRAH com permissão financeira específica; contratante e operador sem essa permissão = negado.

Erros a prever: `BALANCE_PAYMENT_NOT_CONFIRMED`, `TRIAL_QUOTA_EXHAUSTED`, `QUOTA_RELEASE_PENDING`, `PAYMENT_ALREADY_CONFIRMED`.

## 8. Catálogo de erros estáveis

As funções devem devolver erros previsíveis, sem SQL interno, nomes de tabelas, IDs de outros clientes ou detalhes que facilitem enumeração.

| Código | Significado |
|---|---|
| `AUTH_REQUIRED` | Sessão ausente |
| `ACCESS_DENIED` | Usuário não autorizado |
| `EVENT_NOT_FOUND` | Evento inexistente ou não acessível |
| `ACCESS_SUSPENDED` | Vínculo suspenso |
| `QUOTA_EXHAUSTED` | Sem convites disponíveis |
| `ALREADY_SHARED` | Consumo inicial já registrado |
| `GUEST_NOT_EDITABLE` | Estado não permite edição solicitada |
| `IDEMPOTENCY_CONFLICT` | Reutilização de chave com operação incompatível |
| `VALIDATION_ERROR` | Dados de entrada inválidos |
| `STAFF_ONLY` | Operação exclusiva de equipe |
| `ADMIN_ONLY` | Operação administrativa restrita |
| `ORDER_NOT_ELIGIBLE` | Regra comercial ainda não satisfeita |

## 9. Testes mínimos antes de implementar

- Cliente A não lê, altera, compartilha ou enumera evento do cliente B.
- Usuário sem sessão não executa nenhuma função de cliente.
- Cliente não consegue inserir/alterar ledger, quota account, delivery events ou vínculo de acesso diretamente.
- Dois clientes concorrentes tentando consumir o último crédito: exatamente um vence.
- Repetir a mesma chave idempotente não duplica consumo.
- Usar chave diferente para o mesmo convidado também não duplica consumo inicial.
- Reenvio não consome crédito.
- Revogação não devolve crédito automaticamente.
- Restituição duplicada do mesmo consumo é bloqueada.
- Bônus +20 e blocos contratados não podem ser concedidos duas vezes.
- Alterar `party_size` muda contagem de pessoas, nunca contagem de convites.
- Pedido/evento de tenants diferentes ou incompatíveis é rejeitado.
- Suspensão/revogação do vínculo bloqueia operações seguintes.
- Logs não expõem telefone/nome completo desnecessariamente.

## 10. Decisões que bloqueiam a migração

A regra comercial de liberação faseada está aprovada e especificada na seção 7A. A implementação de consumo permanece bloqueada por D-02; restituição/ajuste por D-03/D-04; reativação por D-05; primeiro acesso por D-06. Também é necessária a governança explícita das capabilities internas antes de habilitar ações financeiras.

1. **Ação que consome:** confirmação explícita de compartilhamento pelo cliente/operador após abrir o WhatsApp; registrar a confirmação, sem afirmar entrega técnica.
2. **Restituição:** política final de estorno/compensação e autoridade responsável; a proposta é não devolver automaticamente em revogação.
3. **Conta de acesso:** confirmar o fluxo de provisionamento e recuperação de acesso, sem cadastro público aberto.
4. **Telefone e grupo:** fechar formato de telefone aceito e limite máximo de pessoas por convite.

A regra D-01 não deve voltar a ser tratada como pendente. As demais propostas continuam sujeitas à revisão antes da migration.

## 11. Sequência de implementação após aprovação

1. Confirmar as cinco decisões bloqueantes.
2. Revisar schemas, papéis, grants e migrations atuais para adaptar nomes reais.
3. Criar migração em ambiente local descartável, nunca diretamente no banco remoto.
4. Implementar constraints, RLS e funções em etapas pequenas.
5. Executar testes DB e concorrência; depois Auth/E2E com usuários e eventos sintéticos.
6. Rodar advisors e revisar exposição da Data API, RLS e funções privilegiadas.
7. Atualizar contrato, rastreabilidade e QA com os resultados reais.
8. Somente depois avaliar ambiente remoto e publicação, mediante autorização explícita.

**Situação atual:** documento de especificação. Nenhuma função, migration, tabela ou permissão foi criada por este documento.


## PAYMENT CONFIRMATION — STAFF ONLY

A ação de confirmação de quitação do saldo deve ser adicionada à matriz de permissões como capacidade exclusiva de equipe CELEBRAH com permissão financeira explícita. Operador sem essa permissão, contratante e usuário anônimo recebem negação. A rotina deve bloquear a conta estável de quota, validar o pedido/evento e o estágio, registrar ator/data/hora/referência mínima, lançar a concessão restante com chave única e atualizar o estágio na mesma transação. Repetições retornam o estado já confirmado sem criar crédito adicional. Não aceitar quantidade, saldo ou identidade do operador enviados pelo navegador.


## 7B. Registro do sinal e liberação dos 20 iniciais

### F-11 — staff_record_deposit_and_authorize_production(...)

- Permissão: equipe CELEBRAH com capacidade financeira/comercial explícita; nunca contratante.
- Registra o recebimento do sinal no histórico financeiro append-only e autoriza o início da produção.
- Exige pedido/evento coerentes, referência mínima, chave idempotente e ator autenticado; timestamp gerado no banco.
- Não concede quota completa nem libera os 20 convites ao cliente.
- Repetição não duplica o marco nem cria concessões.

### F-12 — staff_release_initial_quota(p_order_id, p_event_id, p_idempotency_key)

- **Permissão de execução:** CAP-06 `quota.release_initial` por ator designado, com grant vigente e escopo exato. CAP-05 e CAP-23 registram evidências, mas não substituem CAP-06.
- **Pré-condições verificadas no servidor:** evento financeiro `deposit_received` confirmado para o pedido inicial; snapshot inicial elegível; evidência `invitation_ready` aprovada/vigente sob CAP-05; evidência `client_panel_ready` aprovada/vigente sob autoridade QA aprovada (CAP-23 proposta); ausência de decisão/concessão inicial anterior.
- **Vínculos:** as duas evidências devem corresponder ao mesmo tenant, evento, pedido e snapshot inicial. Revisão/digest devem corresponder aos artefatos efetivamente avaliados. Para QA do painel, suíte/versão, resultado e ambiente são obrigatórios.
- **Persistência proposta:** criar `quota_release_decisions` append-only com FKs para evento de sinal, evidência de convite, evidência QA e snapshot. Inserir decisão, concessão exata de 20 no ledger, projeções e auditoria na mesma transação.
- **Concorrência/idempotência:** bloquear a conta estável do evento; uma única decisão e concessão inicial por evento. Mesma chave/conteúdo retorna resultado original; chave repetida com conteúdo divergente retorna conflito.
- **Não aceitar:** `ready=true`, quantidade, ator, revisão, digest, status de QA ou identidade enviados pelo navegador como autoridade. Não usar tarefa genérica concluída como evidência.
- **Limites:** CAP-06 não libera o restante do pacote; não permite autoaprovação QA nem fabricação/edição das evidências. QA de protótipo não comprova produção real.
- **Estado:** proposta documental, não implementada. CAP-23/D-07, governança CAP-22/CAP-06, independência de atores, digest/revisão, suíte mínima e ambientes elegíveis permanecem pendentes. Não criar RPC/grant/migration antes das aprovações.

### F-13 — staff_confirm_balance_payment_and_release_quota(...)

É a função da seção 7A e deve depender de confirmação financeira explícita, não apenas de orders.status. Ela libera somente a diferença entre quota total contratada e quota já liberada, sem aceitar valor livre do frontend.


## 7B. Regra de precedência para consumo e liberação

A função `client_confirm_share` deve validar o saldo **liberado**, não apenas o total contratado nem a soma de concessões futuras previstas no pedido. A condição de autorização é `released_total - consumed_total > 0`, calculada sob lock da conta estável.

A operação administrativa que marca convite e painel como prontos deve conceder somente a tranche inicial de 20, uma única vez. A função `staff_confirm_balance_payment_and_release_quota` concede somente `contracted_total - 20`, calculado pelo servidor, após validar a quitação. Nenhuma concessão da parcela final pode existir como crédito consumível antes da confirmação financeira.

Se o pedido tiver total contratado inferior a 20, a concessão inicial é recusada e o caso volta para validação comercial. A confirmação de pagamento repetida ou concorrente retorna o estado já confirmado sem duplicar ledger, auditoria de concessão ou saldo.

A matriz de permissões deve separar:
- marcar produção pronta e liberar tranche inicial: operador CELEBRAH autorizado para produção;
- registrar quitação e liberar parcela final: operador com permissão financeira específica;
- consultar estágio e saldo resumido: contratante do evento, somente leitura;
- editar pagamento, estágio, ledger ou quota: nunca pelo contratante.


## 7C. Lacuna de autorização financeira no modelo atual

As roles existentes (`owner`, `admin`, `operator`, `viewer`) não incluem, por si só, a capacidade granular de confirmar quitação. Não mapear implicitamente todos os `owner/admin/operator` para a função financeira. Antes da migration, definir uma capacidade explícita (por exemplo, permissão `payment.confirm_balance`) atribuída e revogada por fluxo interno auditado. A função deve consultar essa capacidade no servidor; não aceitar role ou user_id fornecidos pelo navegador. Até essa capacidade existir e ser testada, a ação financeira permanece indisponível.


## 11. Precedência e bloqueios de implementação — revisão 22/12/2026

Esta seção prevalece sobre qualquer matriz ou frase anterior que pareça liberar uma operação ainda pendente:

- client_confirm_share (F-05) e client_request_resend (F-06) não podem ser concedidas nem ativadas antes de D-02 e da revisão do fluxo.
- staff_revoke_share (F-07) não pode ser ativada antes de D-03 e D-05.
- F-08 (compensação de consumo) não pode ser ativada antes de D-03/D-04 e da aprovação da governança de `quota.compensate_consumption`.
- staff_provision_event_access (F-09) pode ser especificada, mas provisionamento real e onboarding ficam bloqueados até D-06 e aprovação de uma capability própria.
- Nenhum papel genérico (owner, admin ou operator) implica permissão financeira, de liberação de quota ou provisionamento. Atribuição de capabilities deve ter fonte de autorização, ator concedente, revogação e auditoria definidos antes de qualquer grant executável.
- A matriz acima é a fonte vigente de permissão para esta especificação. Onde houver conflito com texto descritivo de função, prevalece o bloqueio explícito desta seção e o registro de decisões.


## 9. Alinhamento do identificador financeiro — 22/12/2026

A permissão/capability canônica para confirmação de quitação é `payment.confirm_balance` (CAP-08), conforme catálogo interno. A notação anterior foi normalizada. A capability permanece proposta/restrita e não existe grant implementado.


## 12. Separação entre compensação, adicional comercial e reconciliação — proposta documental

- **Compensação de consumo:** operação excepcional futura, ligada a um evento de consumo original e capability própria `quota.compensate_consumption`; bloqueada por D-03/D-04.
- **Adicional comercial:** novo pedido/snapshot, pagamento próprio e liberação CAP-08/CAP-09 do snapshot daquele pedido. Não utiliza F-08 nem capability de compensação.
- **Correção de projeção:** rotina de reconciliação que recalcula a projeção a partir das fontes históricas; não concede quota nem altera consumo original. A necessidade de correção manual exige procedimento técnico auditado separado, ainda não especificado.
- `invite_quota_ledger` fica reservado a concessões efetivamente liberadas. Não inserir nele `refund` ou `adjustment` genéricos.

A separação não aprova D-03/D-04, não cria grants e não autoriza execução.
