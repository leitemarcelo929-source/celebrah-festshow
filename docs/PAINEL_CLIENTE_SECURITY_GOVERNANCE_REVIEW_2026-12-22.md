# Revisão consolidada de segurança e governança — 22/12/2026

**Branch:** `feature/painel-cliente-mvp`  
**PR:** #21 — draft, aberta, sem merge  
**Status:** revisão documental concluída nesta etapa; implementação e validação executável pendentes.

## 1. Escopo das três etapas

Esta revisão consecutiva cobriu:

1. ciclo de vida de grants em mudança de função, afastamento, desligamento, suspeita de comprometimento e substituição;
2. ameaças de autoelevação, escopo cruzado, sessão/JWT preexistente, concorrência, RPC direta, SECURITY DEFINER/search_path, auditoria, ledger e Storage;
3. integração das lacunas ao plano de QA e consolidação dos gates de segurança.

## 2. Arquivos criados/atualizados nesta sequência

- Criado `docs/PAINEL_CLIENTE_CAPABILITY_THREAT_MODEL.md`: 20 cenários de ameaça, controles e testes negativos.
- Criado anteriormente nesta sequência `docs/PAINEL_CLIENTE_QA_AND_CAPABILITY_GOVERNANCE_PROPOSAL.md`: CAP-23 e bootstrap CAP-22.
- Atualizado `docs/INTERNAL_CAPABILITY_GRANT_LIFECYCLE.md`: procedimento detalhado para mudança de função/desligamento e 10 testes adicionais.
- Atualizado `docs/PAINEL_CLIENTE_SECURITY_AUDIT_RLS_CAPABILITIES.md`: referência aos novos cenários de ameaça.
- Atualizado `docs/PAINEL_CLIENTE_AUTHORIZATION_CONSISTENCY_AUDIT.md`: CONS-12 e dependências de implementação.
- Atualizado `docs/PAINEL_CLIENTE_OPERATION_AUTHORIZATION_MATRIX.md`: controles de desligamento e ameaça.
- Atualizado `docs/QA_PLAN.md`: nove grupos de testes AUTHZ propostos, explicitamente não executados.
- Atualizado `docs/PAINEL_CLIENTE_DECISION_REGISTER.md`: D-07 a D-10 continuam pendentes, registradas na etapa anterior.

## 3. Conclusões técnicas

### 3.1 Ciclo de vida de permissões

Mudança de função não amplia grants automaticamente. A revisão deve suspender ou revogar o que deixou de ser necessário e exigir nova concessão para novo escopo. Desligamento deve bloquear grants e memberships, preservar o histórico e testar chamadas diretas com sessão preexistente. Substituto não herda grants por cópia.

### 3.2 Sessões e revogação

Não presumir que remover um membership ou apagar usuário invalide imediatamente todo JWT emitido. Cada RPC/policy sensível deve consultar membership e grant atuais no banco. Revogar refresh tokens/sessões quando suportado é defesa adicional, não substituto da checagem server-side.

### 3.3 Auditoria e transações

Concessão/revogação e operações financeiras devem ser idempotentes e auditáveis. Falha na auditoria deve causar rollback. Para etapas externas ao banco, usar estado explícito de workflow e reconciliação; não declarar concluído se o bloqueio efetivo no banco falhar.

### 3.4 CAP-22 e CAP-23

CAP-22 `capability.grant.manage` segue bloqueada até aprovação do custodiante inicial, substituto e bootstrap. CAP-23 `quality.verify_panel` permanece proposta até aprovação da autoridade QA. Não conceder automaticamente a owner/admin/operator ou administrador técnico.

### 3.5 Liberação inicial de 20

D-01 permanece aprovada. A tranche exige sinal válido, evidência vigente de convite, QA do painel e snapshot elegível. A liberação CAP-06 deve ser atômica, idempotente, exatamente 20 e validada no servidor. Não foi implementada.

## 4. Evidências históricas e limites

O plano de QA registra 90/90 verificações aprovadas no workflow histórico de 06/12/2026. Essa execução cobre as suítes versionadas naquele momento; **não** cobre os novos cenários AUTHZ-01..09, nem comprova Auth ponta a ponta, portal do contratante ou a liberação de 20 convites.

Os cenários novos foram adicionados como pendentes ao `docs/QA_PLAN.md`. Nenhum teste novo foi executado nesta sequência.

## 5. Decisões ainda pendentes

- D-02: definição de consumo de convite.
- D-03: efeito de revogação sobre crédito.
- D-04: autoridade de compensação/ajuste.
- D-05: reativação.
- D-06: provisionamento inicial do contratante.
- D-07: autoridade QA CAP-23 e independência entre atores.
- D-08: custodiante inicial/substituto e bootstrap CAP-22.
- D-09: dupla aprovação de CAP-08.
- D-10: validade e revisão periódica de grants.
- Cancelamentos/reembolsos e efeito sobre quota.

## 6. Próximos gates técnicos

1. Aprovar/rejeitar formalmente D-07 a D-10 e resolver decisões comerciais aplicáveis.
2. Validar o desenho proposto contra schema real, sem tratar campos/tabelas propostas como existentes.
3. Disponibilizar ambiente local descartável com Supabase CLI e Docker.
4. Implementar apenas após autorização, começando por modelo de grants/evidências e enforcement no banco.
5. Executar testes pgTAP/RPC adversariais AUTHZ-01..09 e concorrência.
6. Revisar grants SQL, RLS, schemas, SECURITY DEFINER, search_path, EXECUTE e Storage.
7. Conferir CI no commit exato antes de qualquer pedido de aprovação/merge.

## 7. Limites desta revisão

Nenhuma migration ou grant foi criado. Nenhuma policy, RPC, Auth, Storage ou dado foi alterado. Nenhuma alteração foi feita no Supabase remoto. Não houve merge, deploy ou publicação. PR #21 permanece draft.
