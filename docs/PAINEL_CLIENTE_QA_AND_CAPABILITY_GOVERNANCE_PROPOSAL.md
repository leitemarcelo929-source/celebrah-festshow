# Proposta de governança de QA e permissões para liberação inicial

**Data:** 22/12/2026  
**Status:** proposta documental para aprovação do responsável pelo negócio; não aprovada e não implementada.  
**Escopo:** autoridade para aprovar a prontidão do Painel do Cliente e controles de concessão/revogação de capabilities.  
**Regra comercial preservada:** D-01 continua sendo a fonte da regra dos 20 convites iniciais.

## 1. Problemas que precisam ser resolvidos

A revisão dos documentos identificou quatro lacunas:

1. O catálogo não possui capability própria para aprovar QA do painel. CAP-05 cobre produção e não deve ser ampliada implicitamente.
2. A tabela atual `production_tasks` permite escrita por roles genéricas e não comprova QA/versionamento. Não pode ser a fonte única de aprovação.
3. CAP-22 `capability.grant.manage` está proposta, mas o fluxo ainda não define quem concede a primeira CAP-22 nem como evitar um ciclo de bootstrap sem autoridade.
4. A política recomenda independência entre funções, mas não fecha quais pares de atores precisam ser distintos em cada liberação.

Nenhum destes pontos deve ser resolvido por atribuição automática a `owner`, `admin`, `operator` ou administrador técnico.

## 2. Nova capability proposta para QA

Adicionar ao catálogo, como proposta:

| Código | Capability | Ação | Escopo | Estado |
|---|---|---|---|---|
| CAP-23 | `quality.verify_panel` | Registrar aprovação/reprovação de QA do Painel do Cliente para uma revisão identificada | tenant + evento/pedido + revisão do artefato | Proposta; bloqueada até aprovação da governança |

### Limites de CAP-23

- Autoriza apenas verificar e registrar resultado de QA do painel, não editar produção, confirmar pagamentos, liberar quota, gerenciar grants ou publicar artefatos.
- O grant exige escopo mínimo de evento/pedido atribuído; não aceitar apenas um tenant genérico quando a evidência se refere a evento específico.
- A verificação deve identificar versão/revisão do painel e conjunto de testes executado.
- O ator vem de `auth.uid()`; timestamp vem do banco.
- Aprovação e reprovação são eventos append-only; uma nova rodada cria novo registro.
- A aprovação só vale para a revisão testada. Mudança relevante de artefato exige nova rodada.
- O resultado de QA não libera quota por si só. CAP-06 continua sendo a autoridade de liberação inicial.

CAP-23 não deve ser incorporada a CAP-05. Produzir o convite e aprovar o painel são responsabilidades diferentes.

## 3. Separação de funções recomendada

A seguinte matriz é uma recomendação de controle interno, não uma regra comercial já aprovada:

| Marco/ação | Capability | Ator |
|---|---|---|
| Registrar convite pronto | CAP-05 `production.manage` | Produção |
| Aprovar QA do painel | CAP-23 `quality.verify_panel` | QA/verificador |
| Liberar tranche inicial de 20 | CAP-06 `quota.release_initial` | Responsável de liberação designado |
| Registrar sinal | CAP-07 `payment.record_deposit` | Financeiro/comercial designado |
| Confirmar quitação | CAP-08 `payment.confirm_balance` | Financeiro designado |
| Liberar saldo quitado | CAP-09 system-only | Rotina transacional |

### Controles propostos

1. O ator que registra a prontidão do convite não pode aprovar o QA do painel para a mesma liberação.
2. O ator que aprova o QA do painel não deve executar a liberação CAP-06 da mesma tranche.
3. O ator CAP-06 não pode alterar ou fabricar evidências CAP-05/CAP-23.
4. CAP-07 não implica CAP-08; CAP-05 não implica CAP-06; CAP-23 não implica CAP-06.
5. Toda operação deve validar capability e escopo no servidor, não apenas o cargo do membro.
6. Ausência de um substituto formal não autoriza herança automática de grants. O caso deve permanecer bloqueado até substituição aprovada.

A independência entre os atores CAP-23 e CAP-06 é recomendada para o MVP; o responsável pelo negócio deve aprovar se será obrigatória em todos os eventos ou se haverá exceção documentada para operação assistida. Até a aprovação, a implementação permanece bloqueada.

## 4. Bootstrap da governança CAP-22

A governança atual exige que quem concede grants tenha autoridade própria, mas não define a origem da primeira autoridade. Para evitar circularidade, recomenda-se:

- designar formalmente um **custodiante inicial de governança** por decisão explícita do responsável pelo negócio;
- registrar a designação fora do frontend e fora de qualquer grant autoconcedido;
- realizar a concessão inicial por procedimento controlado, auditável e revisado, com identidade, tenant, escopo, capability, motivo, validade e segundo registro de conferência;
- depois do bootstrap, permitir que CAP-22 opere somente dentro de uma matriz delegável aprovada;
- impedir que CAP-22 conceda a si mesma, altere seu próprio escopo, crie um custodiante substituto unilateralmente ou conceda poder acima do delegante;
- exigir aprovação independente para concessão de CAP-08, CAP-06 e CAP-23, conforme política final;
- manter procedimento de substituição/revogação emergencial fora do MVP, documentado e auditável.

O bootstrap não é autorização para inserir grants agora. O responsável pelo negócio precisa confirmar o custodiante inicial, seu substituto e o procedimento de conferência antes de qualquer migration ou grant real.

## 5. Escopo, validade e revisão

Proposta mínima:
- grants sempre vinculados a tenant;
- CAP-05/CAP-06/CAP-23 com escopo por evento ou pedido e validação da relação entre os registros;
- CAP-07/CAP-08 com escopo por pedido;
- CAP-09 sem grant humano, classificada como system-only;
- validade explícita para capabilities sensíveis, com revisão antes do vencimento;
- revisão imediata após mudança de função, afastamento, desligamento, incidente ou conclusão do evento;
- suspensão/revogação verificada no banco a cada operação, sem depender de expiração do JWT;
- motivo obrigatório e trilha append-only para concessão, suspensão, revogação e substituição.

O prazo numérico de validade e a periodicidade de revisão permanecem decisões pendentes. Não definir valores por suposição.

## 6. Matriz de aprovação sugerida

| Capability | Solicitação | Aprovação sugerida | Restrição |
|---|---|---|---|
| CAP-05 | Líder/colaborador de produção | Responsável operacional designado | Evento atribuído |
| CAP-23 | QA/verificador designado | Responsável de qualidade/governança | Não aprovar a própria evidência de produção |
| CAP-06 | Produção solicita após marcos | Responsável operacional independente | Não aprovar QA nem alterar evidências |
| CAP-07 | Financeiro/comercial | Responsável financeiro designado | Não libera quota |
| CAP-08 | Financeiro designado | Responsável financeiro distinto do solicitante, se dupla aprovação for aprovada | Pedido exato |
| CAP-22 | Custodiante formal | Aprovador independente definido pelo negócio | Sem autoelevação ou delegação acima da autoridade |

Esta tabela não define nomes nem cargos reais. Nenhuma pessoa deve ser atribuída automaticamente com base no role atual.

## 7. Testes adicionais obrigatórios

1. CAP-05 não registra aprovação de QA.
2. CAP-23 não altera tarefas de produção nem libera quota.
3. CAP-23 para evento A não aprova evidência do evento B.
4. Evidência QA para revisão antiga não libera revisão atual.
5. Autor da evidência de produção não aprova o QA da mesma liberação.
6. Aprovador QA não executa CAP-06 da mesma tranche, se a independência for aprovada.
7. CAP-06 sem CAP-23 aprovada e vigente nega.
8. CAP-06 sem CAP-05 aprovada e vigente nega.
9. CAP-06 sem CAP-07 válido nega.
10. CAP-22 não permite autoelevação, autoaprovação ou delegação superior.
11. Nenhum role genérico ou acesso técnico substitui CAP-22/CAP-23.
12. Grant expirado, suspenso ou revogado nega mesmo com sessão ativa.
13. Falha ao gravar auditoria nega a operação.
14. Ausência de custodiante/substituto não gera grant automático.
15. Conflito de atores entre marcos é negado quando a política de independência estiver aprovada.

## 8. Decisões que permanecem pendentes

Antes de implementar, o responsável pelo negócio precisa confirmar:
- adoção ou rejeição da CAP-23;
- obrigatoriedade da independência entre produção, QA e liberação;
- quem será o custodiante inicial de CAP-22 e seu substituto;
- quem aprova concessões de CAP-22 e quem revisa o próprio custodiante;
- se CAP-08 exige dupla aprovação;
- validade padrão e periodicidade de revisão de grants;
- processo de substituição, suspensão e emergência.

Até essas decisões, CAP-23 e CAP-22 permanecem apenas propostas. Não criar grant, migration, policy, função ou acesso.

## 9. Limites

Este documento não altera D-01 nem decide D-02 a D-06. Não implementa Auth, grants, RLS, tabelas, RPCs, migrations ou automações. Nenhuma alteração foi feita no Supabase remoto. Não houve merge, deploy ou publicação.


## 10. Evidência de prontidão como gate de QA — 22/12/2026

A proposta de CAP-23 deve registrar evidência estruturada em `event_readiness_evidence`, vinculada a evento/pedido/snapshot, revisão/digest do painel, ambiente, suíte/resultado QA, ator, capability e idempotência. Uma tarefa genérica concluída ou QA de protótipo não comprova prontidão real de produção.

A CAP-06 deve consumir a evidência QA vigente junto da evidência de convite CAP-05 e do sinal CAP-07, registrando `quota_release_decisions` e exatamente 20 convites em transação atômica. CAP-23 não libera quota; CAP-05 não aprova QA; CAP-06 não fabrica evidências.

A proposta continua bloqueada por D-07, governança CAP-22/CAP-06, política de separação de atores, definição do digest/revisão, suíte mínima e ambientes elegíveis. Não criar grant ou implementação até aprovação.
