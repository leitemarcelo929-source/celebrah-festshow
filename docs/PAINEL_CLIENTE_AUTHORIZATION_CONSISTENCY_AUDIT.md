# Auditoria de consistência — autorização, capabilities e funções do Painel CELEBRAH

**Data:** 22/12/2026  
**Branch:** `feature/painel-cliente-mvp`  
**Status:** revisão documental; achados registrados, sem implementação de autorização ou SQL.

## 1. Escopo

Comparados os documentos:

- `PAINEL_CLIENTE_OPERATION_AUTHORIZATION_MATRIX.md`
- `PAINEL_CLIENTE_FUNCTIONS_AND_PERMISSIONS.md`
- `INTERNAL_CAPABILITY_CATALOG_GOVERNANCE.md`
- `INTERNAL_CAPABILITY_GRANT_LIFECYCLE.md`
- `PAINEL_CLIENTE_SECURITY_AUDIT_RLS_CAPABILITIES.md`
- `PAINEL_CLIENTE_DECISION_REGISTER.md`

Esta auditoria verifica coerência entre nomes, códigos, atores, escopos, estados e portões de decisão. Não prova comportamento do banco e não substitui testes executáveis.

## 2. Resultado executivo

**Resultado: não liberar a geração de migrations ainda.** Os documentos convergem nos princípios de menor privilégio, separação cliente/equipe, validação de escopo, revogação imediata e bloqueio de ações comerciais pendentes. Porém, ainda existem lacunas de catálogo e ambiguidades que poderiam gerar autorização excessiva ou funções sem capability correspondente.

Nenhuma lacuna abaixo deve ser resolvida por inferência de cargo.

## 3. Achados de consistência

### CONS-01 — Capabilities referenciadas, mas ausentes do catálogo (alto)

A matriz operacional e a especificação de funções usam:

- `guest.manage`
- `share.confirm`
- `share.resend`
- `client.manage` (identificada como lacuna na própria matriz)

Esses códigos não constam no catálogo CAP-01 a CAP-17. A ausência impede mapear a operação a um identificador estável e testável.

**Correção documental necessária:** decidir se cada ação terá capability própria ou será coberta por outra capability já catalogada, com definição explícita de limites. Não criar aliases implícitos. `client.manage` deve permanecer separada de `client.read` se houver permissão de escrita cadastral.

### CONS-02 — Gestão de grants sem capability formal no catálogo (crítico)

O catálogo exige que o concedente tenha `capability.grant`, mas não inclui essa capability no CAP-01..CAP-17. Também não define uma capability própria para revogar, suspender ou revisar grants.

**Correção documental necessária:** incluir código(s) de governança de grants com escopo, elegibilidade, separação de funções, validade e proteção contra autoelevação; ou especificar um mecanismo de governança fora do catálogo, com autoridade e trilha equivalentes. Até lá, concessão/revogação de grants não pode ser implementada.

### CONS-03 — CAP-09 aparece como capability, mas a execução deve ser exclusivamente derivada (alto)

Os documentos dizem que `quota.release_paid_order` é consequência transacional de `payment.confirm_balance`, não uma ação manual. A modelagem não esclarece se CAP-09 é:
- uma capability técnica avaliada apenas pela rotina de sistema; ou
- um rótulo de operação/efeito que não deve ser concedido a pessoas.

**Correção documental necessária:** classificá-la formalmente como capability não atribuível a usuários (system-only) ou renomeá-la como efeito/ação derivada. Nunca conceder CAP-09 a um usuário para liberar quota diretamente.

### CONS-04 — CAP-06 e D-01 precisam de um único contrato de prontidão verificável (alto)

A regra aprovada libera exatamente 20 convites quando sinal recebido, convite e painel prontos. Os documentos citam esses marcos, mas a matriz de operação precisa apontar para campos/estados autoritativos e evidência auditável de prontidão, sem confiar em uma caixa marcada no navegador.

**Correção documental necessária:** especificar quais registros persistidos representam sinal confirmado e prontidão de produção/painel, quem pode registrar cada marco e como a rotina verifica os três na mesma transação. Não alterar a regra comercial aprovada.

### CONS-05 — Separação entre registrar sinal e confirmar saldo está coerente, mas falta fechar a referência de pagamento (alto)

CAP-07 e CAP-08 estão separadas corretamente. Entretanto, os documentos não fecham o mínimo de evidência/referência, os estados aceitos, duplicidade de transação externa nem tratamento de estorno/reembolso.

**Correção documental necessária:** manter confirmação de saldo bloqueada para implementação até especificar evidência, idempotência, reconciliação e efeitos de cancelamento/reembolso. Não assumir que `orders.status='paid'` seja evidência suficiente.

### CONS-06 — Cadastro de cliente e leitura de dados pessoais ainda não têm fronteira completa (alto)

A matriz reconhece que `client.read` não autoriza escrita e recomenda `client.manage`; o catálogo ainda não contém essa capability. A política de campos editáveis, dados de contato e auditoria de alterações também precisa ser fechada.

**Correção documental necessária:** separar leitura e mutação; definir campos, escopo e finalidade. Acesso a mídia sensível permanece separado em CAP-17.

### CONS-07 — F-03/F-04 misturam atores de cliente e equipe (médio)

A especificação descreve funções `client_*` e permite que operador interno também as utilize, enquanto a matriz atribui `guest.manage` à equipe. Isso mistura fronteiras de autorização e torna mais difícil testar RLS/RPC por ator.

**Correção documental necessária:** manter funções de contratante separadas de funções internas, ou documentar uma fachada comum com caminhos de autorização independentes e explícitos. Preferência: funções distintas para equipe e cliente; sem reutilizar membership tenant-wide para contratante.

### CONS-08 — F-05/F-06 permanecem bloqueadas por D-02, sem conflito material (confirmado)

A matriz e a especificação concordam que confirmação de compartilhamento/consumo e reenvio não devem ser ativados antes de D-02. As capabilities propostas `share.confirm` e `share.resend` também precisam ser catalogadas antes de qualquer implementação futura.

**Ação:** preservar o bloqueio; não criar grants/RPCs ativos para essas operações.

### CONS-09 — D-03/D-04/D-05/D-06 permanecem portões efetivos (confirmado)

Revogação de compartilhamento, compensação de quota e provisionamento de acesso seguem bloqueados pelas decisões pendentes correspondentes. A matriz não deve ser interpretada como autorização de implementação.

**Ação:** manter funções negadas até decisão formal, catálogo e testes aprovados.

### CONS-10 — Papéis organizacionais e capabilities estão separados (coerente)

Catálogo e ciclo de vida concordam que `owner`, `admin`, `operator` e `viewer` não concedem automaticamente poderes financeiros, de quota ou provisionamento. A regra deve permanecer explícita em cada futura policy/RPC e em testes negativos.

## 4. Matriz de reconciliação

| Item | Catálogo | Matriz/funções | Resultado |
|---|---|---|---|
| `client.read` | CAP-01 | Leitura de cadastro | Coerente; escrita separada |
| `client.manage` | Ausente | Recomendada para escrita | Lacuna |
| `event.manage` | CAP-02 | Criar/editar evento | Coerente, validar escopo |
| `order.manage_draft` | CAP-03 | Pedido draft | Coerente |
| `order.confirm` | CAP-04 | Confirmar pedido | Coerente |
| `production.manage` | CAP-05 | Tarefas/prontidão | Coerente |
| `quota.release_initial` | CAP-06 | 20 iniciais | Coerente com D-01; prontidão a formalizar |
| `payment.record_deposit` | CAP-07 | Registrar sinal | Coerente |
| `payment.confirm_balance` | CAP-08 | Confirmar quitação | Restrita; governança pendente |
| `quota.release_paid_order` | CAP-09 | Efeito derivado de CAP-08 | Classificação system-only pendente |
| `quota.adjust` | CAP-10 | Ajuste/compensação | Bloqueada por D-04 |
| `share.revoke` | CAP-11 | Revogar compartilhamento | Bloqueada por D-03/D-05 |
| `client_access.provision` | CAP-12 | Provisionar cliente | Bloqueada por D-06 |
| `client_access.revoke` | CAP-13 | Revogar acesso | Política/fluxo pendentes |
| `audit.read` | CAP-14 | Consultar auditoria | Coerente; acesso mínimo |
| `team.manage` | CAP-15 | Gestão de equipe | Fora do catálogo operacional; governança separada |
| `catalog.manage` | CAP-16 | Catálogo/preços | Restrita |
| `media.read_sensitive` | CAP-17 | Mídia sensível | Restrita |
| `guest.manage` | Ausente | Equipe edita convidados | Lacuna |
| `share.confirm` | Ausente | Compartilhar/consumir | D-02 bloqueia |
| `share.resend` | Ausente | Reenvio | D-02 bloqueia |
| `capability.grant` | Ausente | Concessão de grants exigida | Lacuna crítica |

## 5. Regras de segurança consolidadas

Toda futura operação interna deve validar, no servidor: identidade autenticada; membership interno ativo; capability exata; validade e estado do grant; escopo; integridade tenant/cliente/evento/pedido; pré-condições comerciais; idempotência e concorrência; auditoria transacional. Qualquer falha deve negar sem efeito parcial.

Toda operação de contratante deve validar vínculo cliente-usuário-evento ativo, sem membership interno e sem capability interna. O cliente não pode confirmar pagamentos, liberar/ajustar quota, gerenciar grants ou provisionar outros usuários.

A RLS não substitui GRANTs mínimos, e GRANTs não substituem RLS. Funções privilegiadas, views e Storage precisam de revisão própria e testes por SQL/API/RPC/objeto.

## 6. Portões de implementação

Antes de gerar migration executável:

1. Resolver CONS-01 a CONS-03 no catálogo e nas referências.
2. Formalizar os marcos verificáveis de D-01 (CONS-04), sem alterar a regra comercial.
3. Fechar referência/idempotência e política de cancelamento/reembolso (CONS-05) ou manter essas rotinas explicitamente fora do MVP.
4. Aprovar governança de grants, incluindo concedente, substituto, autoaprovação e revisão.
5. Fechar D-02 a D-06 conforme os respectivos escopos.
6. Validar o modelo contra o schema real e gerar SQL somente em banco local descartável.
7. Criar testes pgTAP adversariais para clientes cruzados, equipe sem capability, grants expirados/revogados, concorrência e Storage.

## 7. Limites e segurança da mudança

Este arquivo é documentação de auditoria. Não cria capability nem grant, não altera roles, policies, functions, views, tabelas, Storage, Auth, migrations ou dados. Nenhuma alteração foi feita no Supabase remoto. Não houve merge, deploy ou publicação.


## 13. Fechamento documental de CONS-04 — evidência de prontidão da tranche inicial (22/12/2026)

Foi inspecionada a migration versionada `supabase/migrations/20261220170000_production_tasks.sql`. A tabela `production_tasks` registra tarefas genéricas, status e `completed_at`, mas não possui tipo de marco, revisão do artefato, evidência de QA do painel ou aprovação vinculada à versão testada. Além disso, sua policy de escrita usa membership `owner/admin/operator`, não uma capability granular CAP-05. O trigger `log_production_task_change` audita alterações, mas não prova prontidão de convite/painel nem representa autoridade de QA.

**Conclusão:** CONS-04 permanece **aberta para implementação**, mas seu contrato documental foi detalhado em `docs/PAINEL_CLIENTE_INITIAL_RELEASE_READINESS_CONTRACT.md`. A tabela atual de tarefas não pode, isoladamente, liberar CAP-06.

O contrato exige evidências persistidas e independentes:
1. convite aprovado, com revisão de artefato, registrado por produção sob CAP-05;
2. painel aprovado por QA/verificador autorizado, com revisão testada e conjunto de testes identificado;
3. sinal confirmado para o pedido inicial sob CAP-07;
4. elegibilidade do snapshot, unicidade e quota calculadas no servidor sob lock;
5. concessão exatamente 20 e auditoria na mesma transação CAP-06.

A autoridade/capability de QA ainda não existe no catálogo e precisa de aprovação de governança. Também é necessário corrigir, no futuro desenho de RLS/grants, a diferença entre a policy genérica atual de `production_tasks` e a exigência de CAP-05. Nenhum campo lógico do novo contrato deve ser tratado como coluna existente.

**Portão:** não gerar migration nem ativar CAP-06 até validar o contrato contra schema, aprovar autoridade QA/governança e executar testes negativos e concorrentes em banco local descartável.


## 14. CONS-11 — Autoridade QA e bootstrap de CAP-22 ainda não fechados (alto)

A documentação já separa CAP-05 (produção) de CAP-06 (liberação), mas não define uma capability própria para aprovar a prontidão do painel. Também exige que o concedente tenha autoridade de governança CAP-22 sem definir como nasce a primeira concessão, criando uma lacuna de bootstrap.

**Correção documental proposta:** criar CAP-23 `quality.verify_panel`, com escopo por evento/pedido e revisão identificada; aprovar formalmente independência entre produção, QA e liberação; designar custodiante inicial e substituto de CAP-22 e aprovar procedimento controlado/auditável de bootstrap. A proposta está em `docs/PAINEL_CLIENTE_QA_AND_CAPABILITY_GOVERNANCE_PROPOSAL.md`.

**Estado:** aberto. CAP-23 não foi aprovada nem implementada. Não presumir que owner/admin/operator, administrador técnico ou titular da empresa possua autoridade QA ou CAP-22. Sem definição de autoridade e substituição, negar operações sensíveis. Não gerar migrations/grants até aprovação.

## 15. CONS-12 — Ciclo de desligamento e ameaça de grant residual (22/12/2026)

A revisão detalhada do ciclo de vida agora exige fluxo idempotente para mudança de função, afastamento e desligamento: suspender/revogar grants, desativar memberships internos, preservar histórico append-only, verificar sessões/RPCs preexistentes e impedir herança automática por substituto. O detalhamento está em `INTERNAL_CAPABILITY_GRANT_LIFECYCLE.md`, seção 15.

Foi criado `PAINEL_CLIENTE_CAPABILITY_THREAT_MODEL.md` com 20 cenários de ameaça e testes negativos. A documentação cobre também autoelevação, escopo cruzado, JWT após revogação, concorrência, SECURITY DEFINER/search_path, privilégios de tabela, evidência QA obsoleta e liberação duplicada de 20 convites.

**Estado:** documental. Não há prova de implementação nem de teste executável. Não gerar migrations/grants até governança e decisões pendentes serem aprovadas e o ambiente local descartável estar disponível.
