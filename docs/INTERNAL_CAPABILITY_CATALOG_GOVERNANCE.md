# Catálogo de capabilities internas — CELEBRAH FESTSHOW

**Data:** 22/12/2026  
**Status:** proposta de governança para revisão; não implementada.  
**Dependências:** `PAINEL_CLIENTE_SECURITY_AUDIT_RLS_CAPABILITIES.md`, `PAINEL_CLIENTE_FUNCTIONS_AND_PERMISSIONS.md`, `ADMIN_PANEL_SPEC.md`.

## 1. Objetivo

Separar cargo organizacional de autorização efetiva. Os papéis existentes (`owner`, `admin`, `operator`, `viewer`) podem continuar orientando a interface e tarefas gerais, mas não concedem automaticamente poderes financeiros, alteração de quota, provisionamento de cliente ou acesso irrestrito a dados pessoais.

Uma capability é uma autorização explícita para uma ação, dentro de um escopo e período definidos, concedida por um fluxo interno auditável.

## 2. Princípios obrigatórios

1. Negar por padrão; ausência de capability significa negar.
2. Validar ator por identidade autenticada, nunca por `user_id` enviado pelo navegador.
3. Cada capability tem ação, escopo, validade, concessor, justificativa e estado.
4. Escopos possíveis: tenant, evento, pedido ou recurso específico. O escopo mais estreito prevalece.
5. A capability não substitui RLS, FK, validação comercial ou bloqueio transacional.
6. O cliente final nunca recebe capabilities internas.
7. `service_role`, administrador técnico ou acesso ao banco não equivalem a autorização comercial.
8. Nenhuma autoelevação: concessor não pode conceder a si próprio privilégio superior.
9. Toda concessão, alteração, suspensão e revogação gera trilha append-only.
10. Acesso emergencial, se vier a existir, deve ser temporário, justificado e revisado; não faz parte do MVP.

## 3. Catálogo proposto

| Código | Capability | Ação permitida | Escopo mínimo | Estado |
|---|---|---|---|---|
| CAP-01 | `client.read` | Consultar cadastro do contratante | tenant/cliente atribuído | Proposta |
| CAP-02 | `event.manage` | Criar/editar dados operacionais do evento | tenant/evento atribuído | Proposta |
| CAP-03 | `order.manage_draft` | Criar/editar pedido em draft | tenant/pedido | Proposta |
| CAP-04 | `order.confirm` | Confirmar pedido e congelar vínculo comercial | pedido | Proposta |
| CAP-05 | `production.manage` | Atualizar tarefas e prontidão de produção | evento/pedido atribuído | Proposta |
| CAP-06 | `quota.release_initial` | Liberar os 20 convites iniciais após os marcos aprovados | evento + snapshot inicial | Bloqueada até implementação/testes |
| CAP-07 | `payment.record_deposit` | Registrar recebimento de sinal | pedido | Proposta |
| CAP-08 | `payment.confirm_balance` | Confirmar quitação do saldo | pedido | Restrita; governança pendente |
| CAP-09 | `quota.release_paid_order` | Liberar parcela quitada de um pedido específico | pedido + snapshot | Restrita; depende de CAP-08 |
| CAP-10 | `quota.compensate_consumption` (proposta de renomeação) | Compensar consumo original elegível sem conceder quota nova | evento + consumo original | Bloqueada por D-03/D-04; sem grant |
| CAP-11 | `share.revoke` | Revogar compartilhamento | evento + convidado | Bloqueada por D-03/D-05 |
| CAP-12 | `client_access.provision` | Criar vínculo de acesso do contratante | evento + pedido + usuário verificado | Bloqueada por D-06 |
| CAP-13 | `client_access.revoke` | Suspender/revogar vínculo | evento + usuário | Proposta; exige fluxo aprovado |
| CAP-14 | `audit.read` | Consultar trilha operacional | tenant/evento atribuído | Restrita |
| CAP-15 | `team.manage` | Gerenciar membros internos | tenant | Fora do catálogo operacional; política de owner/admin separada |
| CAP-16 | `catalog.manage` | Alterar catálogo e preços | tenant/catálogo | Restrita; requer aprovação comercial |
| CAP-17 | `media.read_sensitive` | Acessar mídia restrita de evento | evento + finalidade | Restrita e sujeita a política de proteção de menores |

**Importante:** estados “proposta” e “restrita” não autorizam execução. O catálogo só passa a valer após aprovação formal da governança, desenho de concessão/revogação e implementação testada.

## 4. Matriz de separação de funções

| Atividade | Executor permitido | Regra |
|---|---|---|
| Cadastrar cliente/evento | Equipe com capability operacional | Escopo tenant/evento |
| Criar pedido draft | Equipe comercial autorizada | Sem liberar quota |
| Confirmar pedido | Equipe autorizada | Congela tenant/cliente/evento |
| Registrar sinal | Financeiro autorizado | Não significa quitação |
| Marcar convite e painel prontos | Produção autorizada | Libera exatamente 20 somente após validação |
| Confirmar saldo | Financeiro autorizado | Não pode ser autoaprovado pelo contratante |
| Liberar quota quitada | Rotina transacional após CAP-08 | Quantidade calculada no servidor por snapshot |
| Ajustar quota | Não permitido no MVP | D-04 pendente |
| Provisionar acesso | Não permitido no MVP | D-06 pendente |
| Consultar logs | Auditoria autorizada | Acesso mínimo necessário |

### Separação recomendada

Para reduzir fraude e erro:
- quem registra sinal não recebe automaticamente CAP-08;
- quem marca prontidão de produção não recebe automaticamente CAP-08;
- a confirmação financeira e a concessão de quota devem ser registradas em uma transação única, com identidade do confirmador;
- dupla aprovação para ajustes de quota, estornos e exceções deve ser avaliada antes de habilitar CAP-10;
- não bloquear operação pequena por regra de dupla aprovação não aprovada; manter como requisito futuro.

## 5. Modelo de dados proposto

Preparar, após aprovação, estrutura equivalente a:

### `internal_capabilities`
- `id`
- `code` (único e estável)
- `description`
- `risk_level`
- `is_sensitive`
- `created_at`

### `internal_capability_grants`
- `id`
- `tenant_id`
- `user_id`
- `capability_code`
- `scope_type` (tenant/event/order/resource)
- `scope_id`
- `valid_from`
- `valid_until` nullable
- `status` (active/suspended/revoked/expired)
- `granted_by`
- `grant_reason`
- `created_at`

### `internal_capability_events`
Histórico append-only de concessão, suspensão, alteração e revogação, incluindo ator, alvo, capability, escopo, motivo, timestamp e correlation ID. Não permitir UPDATE/DELETE pelos papéis da aplicação.

### Constraints e regras
- FK de tenant e user para entidades existentes;
- FK/validação de escopo para evento/pedido pertencente ao tenant;
- capability code deve existir no catálogo;
- `valid_until > valid_from`, quando definido;
- escopo `tenant` exige `scope_id = tenant_id` ou representação canônica aprovada;
- evento/pedido exige `scope_id` e FK composta que valide tenant;
- proibir concessão duplicada ativa para mesma identidade, capability e escopo;
- concessor deve ter permissão própria `capability.grant` e não pode ampliar o próprio poder;
- revogação não apaga evento anterior nem reescreve histórico.

A tabela de grants não deve ser gravável diretamente por usuários do frontend. Concessão e revogação ocorrerão por função interna com validação do concessor, escopo, motivo e auditoria.

## 6. Verificação em tempo de execução

Toda função sensível deve chamar um verificador comum conceitual:

`has_capability(actor_uid, capability_code, tenant_id, scope_type, scope_id)`

O verificador deve:
1. exigir `auth.uid()` não nulo;
2. buscar grant ativo e dentro da validade;
3. validar tenant e escopo exatos;
4. validar que o grant não está suspenso/revogado;
5. negar se houver ambiguidade, conflito ou falta de vínculo;
6. não aceitar capability, ator, tenant ou scope como autoridade fornecida pelo cliente;
7. não confiar em `user_metadata` ou claims editáveis pelo usuário;
8. retornar booleano/código estável sem revelar grants de terceiros.

Para operações financeiras, validar também vínculo do ator com tenant e pedido, estado comercial, idempotência e trilha de auditoria. A capability não substitui a confirmação real do recebimento.

## 7. Atribuição inicial sugerida — ainda não aprovada

Não mapear automaticamente cargos existentes a capabilities sensíveis.

- Owner: pode solicitar/administrar concessões comuns somente após política de concessão aprovada; não recebe automaticamente capability financeira.
- Admin: pode administrar operações comuns conforme escopo; sem poderes financeiros implícitos.
- Operator: recebe somente capabilities operacionais explicitamente atribuídas.
- Viewer: leitura mínima conforme atribuição.
- Administrador técnico: acesso de manutenção não equivale a aprovação comercial nem concede CAP-08/CAP-10.

Nenhuma atribuição concreta deve ser criada antes de aprovar quem concede, quem recebe e como tratar ausência/substituição de responsáveis.

## 8. Testes obrigatórios

1. usuário sem grant não executa operação sensível;
2. grant expirado, suspenso ou revogado nega;
3. grant de outro tenant não autoriza;
4. grant de evento A não autoriza evento B no mesmo tenant;
5. grant de pedido A não autoriza pedido B;
6. capability operacional não autoriza pagamento/quota;
7. owner/admin/operator sem CAP-08 não confirma quitação;
8. cliente nunca executa função interna;
9. ator não pode conceder capability a si próprio;
10. concessor sem `capability.grant` não concede grant;
11. escopo inválido ou sem FK é rejeitado;
12. tentativa de alterar/apagar histórico é negada;
13. grants duplicados ativos são rejeitados;
14. concorrência de concessão/revogação não deixa dois estados ativos conflitantes;
15. RPC direta não contorna o verificador;
16. nenhuma função privilegiada tem EXECUTE para PUBLIC/anon;
17. troca de tenant/evento/pedido depois da confirmação não amplia escopo.

## 9. Decisões ainda necessárias

Antes da implementação, o responsável pelo negócio precisa aprovar:
- quem pode conceder e revogar capabilities;
- se CAP-08 exige dupla aprovação ou apenas uma pessoa financeira designada;
- quem pode receber CAP-08 e por qual processo de substituição;
- duração padrão e revisão periódica dos grants;
- se acesso de auditoria é separado de acesso operacional;
- política de emergência e indisponibilidade (fora do MVP);
- critérios de proteção e finalidade para mídia de menores.

D-02 a D-06 continuam pendentes conforme o Decision Register. Este catálogo não altera essas decisões.

## 10. Portão de implementação

1. Aprovar governança e responsáveis.
2. Validar modelo de dados e constraints com o schema real.
3. Criar migration somente com Supabase CLI em banco local descartável.
4. Implementar verificador e funções invoker/privileged revisadas.
5. Testar RLS, grants, RPC direta, concorrência, revogação e auditoria.
6. Fazer revisão independente antes de qualquer ambiente com dados reais.

## 11. Limites desta proposta

Nenhuma capability, grant, role, policy, função, migration, Auth ou dado foi criado ou alterado. Nenhuma mudança foi feita no Supabase remoto. Não houve merge, deploy ou publicação.


## 12. Emenda de reconciliação do catálogo — 22/12/2026

Esta seção responde à auditoria `PAINEL_CLIENTE_AUTHORIZATION_CONSISTENCY_AUDIT.md` e prevalece sobre qualquer omissão ou ambiguidade anterior neste documento. Os códigos abaixo são propostas documentais; continuam sem grants e sem implementação.

### 12.1 Capabilities adicionais propostas

| Código | Capability | Ação | Escopo mínimo | Estado |
|---|---|---|---|---|
| CAP-18 | `client.manage` | Criar/editar cadastro de cliente em campos permitidos | tenant + cliente | Proposta; separada de `client.read` |
| CAP-19 | `guest.manage` | Criar/editar/arquivar convidados pela equipe | evento + convidado | Proposta; não se aplica ao contratante, que usa vínculo próprio |
| CAP-20 | `share.confirm` | Confirmar compartilhamento/consumo | evento + convidado | Bloqueada por D-02 |
| CAP-21 | `share.resend` | Solicitar/executar reenvio conforme fluxo aprovado | evento + convidado | Bloqueada por D-02 |
| CAP-22 | `capability.grant.manage` | Solicitar, aprovar, conceder, suspender e revogar grants dentro da autoridade delegada | tenant + capability + escopo | Bloqueada até aprovação formal da governança |

A CAP-22 não autoriza o ator a ampliar a própria autoridade, aprovar a própria solicitação sensível, conceder capabilities que não pode delegar ou criar escopo mais amplo que o seu. O modelo de delegação e substituição precisa ser aprovado antes da implementação. Revogação emergencial e revisão periódica também devem registrar ator, motivo e trilha append-only.

### 12.2 Classificação obrigatória da CAP-09

`quota.release_paid_order` (CAP-09) é **system-only**: representa o efeito transacional derivado da confirmação válida de saldo pela CAP-08. Não pode ser concedida a pessoas, atribuída a cargos ou chamada como ação administrativa independente. A rotina calcula no servidor a parcela elegível do snapshot do pedido confirmado e grava o ledger na mesma transação idempotente. Se a implementação precisar de identidade técnica, ela não substitui nem oculta a identidade do confirmador humano.

### 12.3 Limites por ator

- Contratante: não recebe CAP-18 a CAP-22; seu acesso cadastral e aos convidados decorre exclusivamente do vínculo ativo do evento e de funções de cliente separadas.
- Equipe: mutações cadastrais e de convidados exigem CAP-18/CAP-19 no escopo correto.
- Compartilhamento e reenvio: CAP-20/CAP-21 não removem o bloqueio comercial D-02.
- Governança: CAP-22 não deve ser concedida automaticamente a `owner`, `admin`, `operator` ou administrador técnico.

### 12.4 Testes adicionais

1. `client.read` sem CAP-18 não permite alterar cadastro.
2. CAP-18 não permite ler/alterar cliente de outro tenant.
3. CAP-19 da equipe não permite atuar em evento não atribuído.
4. vínculo de contratante não autoriza função interna `guest.manage`.
5. CAP-20 e CAP-21 permanecem negadas enquanto D-02 estiver pendente.
6. CAP-22 não permite autoelevação nem autoaprovação de grant sensível.
7. CAP-22 não permite delegação além do escopo/capabilities autorizados ao concedente.
8. CAP-09 não pode ser concedida a usuário nem executada como RPC manual.
9. repetição da transação CAP-08/CAP-09 não duplica pagamento ou ledger.
10. revogação de CAP-22 impede novas concessões e revogações feitas pelo ator imediatamente.

### 12.5 Estado

A emenda fecha os nomes e a classificação documental das lacunas CONS-01 a CONS-03, mas **não aprova a governança**. Responsáveis, substitutos, dupla aprovação financeira, prazos de grants e regras de delegação continuam pendentes. Não implementar SQL até esses pontos e os demais portões de segurança/comerciais estarem resolvidos.


## 13. Proposta de capability de QA e bootstrap de governança — 22/12/2026

A proposta detalhada está em `docs/PAINEL_CLIENTE_QA_AND_CAPABILITY_GOVERNANCE_PROPOSAL.md`. Para não ampliar implicitamente CAP-05, fica proposta a seguinte entrada adicional:

| Código | Capability | Ação permitida | Escopo mínimo | Estado |
|---|---|---|---|---|
| CAP-23 | `quality.verify_panel` | Registrar aprovação/reprovação de QA do Painel do Cliente para revisão identificada | tenant + evento/pedido + revisão do artefato | Proposta; bloqueada até aprovação |

CAP-23 não edita tarefas de produção, não confirma pagamento, não libera quota e não gerencia grants. CAP-05 registra prontidão de produção; CAP-23 aprova QA do painel; CAP-06 libera a tranche inicial. Os atores e evidências devem ser independentes conforme política a aprovar.

**Lacuna de bootstrap CAP-22:** a exigência de concessor autorizado não define a origem da primeira autoridade de governança. Antes de implementar, o negócio deve designar custodiante inicial e substituto, aprovar procedimento controlado e auditável de bootstrap e definir aprovador independente. Não se presume que owner/admin, administrador técnico ou titular receba automaticamente CAP-22.

CAP-23, independência entre atores, bootstrap, substitutos, dupla aprovação financeira, validade e revisão continuam pendentes de aprovação. Nenhum grant foi criado.


## 10. Separação semântica da CAP-10 — proposta documental

A CAP-10 não deve autorizar genericamente “ajustar quota”. Propõe-se restringi-la a `quota.compensate_consumption`, com os limites:
- referenciação obrigatória ao evento de consumo original;
- quantidade não superior ao consumo elegível ainda não compensado;
- motivo, evidência, ator, idempotência e auditoria;
- nunca cria quota contratada nem aumenta `released_total`;
- permanece bloqueada até D-03/D-04 e aprovação de governança.

Compra adicional/aditivo usa pedido e snapshot próprios e a sequência CAP-08/CAP-09. Correção de projeção é reconciliação derivada, não concessão e não capability de compensação. A proposta de renomeação não cria grant nem aprova a política.
