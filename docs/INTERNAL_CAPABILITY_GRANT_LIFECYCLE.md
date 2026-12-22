# Ciclo de vida das permissões internas — concessão, revisão e revogação

**Data:** 22/12/2026  
**Status:** proposta operacional; depende de aprovação da governança. Não implementada.  
**Documento relacionado:** `INTERNAL_CAPABILITY_CATALOG_GOVERNANCE.md`.

## 1. Finalidade

Definir como uma capability interna nasce, é concedida, revisada, suspensa e revogada. Este documento não concede permissões a nenhuma pessoa e não altera os papéis existentes.

## 2. Regra central: cargo não é autorização

Os papéis `owner`, `admin`, `operator` e `viewer` continuam sendo rótulos organizacionais. Eles não concedem, por si só, capabilities sensíveis.

Em especial:
- `owner` não recebe automaticamente `payment.confirm_balance` ou `quota.adjust`;
- `admin` não recebe automaticamente poderes financeiros, de provisionamento ou de auditoria irrestrita;
- `operator` não confirma quitação nem ajusta saldo sem grant específico;
- `viewer` não recebe mutações operacionais;
- acesso técnico ao banco ou ao projeto Supabase não é aprovação comercial.

A especificação antiga do painel administrativo que descreve Owner/Admin como gestores de equipe deve ser interpretada como navegação/escopo organizacional, não como concessão automática de qualquer capability financeira ou de quota. A gestão de grants deve obedecer a este catálogo e a uma futura política explícita de concessão.

## 3. Estados de um grant

| Estado | Significado | Pode autorizar? |
|---|---|---:|
| requested | Solicitado, ainda não aprovado | Não |
| active | Aprovado, dentro da validade e escopo | Sim, após todas as verificações |
| suspended | Suspensão temporária | Não |
| revoked | Revogado definitivamente | Não |
| expired | Prazo encerrado | Não |
| denied | Solicitação recusada | Não |

Mudanças de estado devem gerar evento de auditoria. Não reutilizar nem reativar silenciosamente grant revogado; nova concessão gera novo registro e nova justificativa.

## 4. Fluxo de concessão proposto

1. Um responsável solicita a capability, indicando pessoa, tenant, ação, escopo, duração e motivo de negócio.
2. O sistema valida se a identidade pertence à equipe interna ativa e ao tenant indicado.
3. Um concedente elegível, diferente do solicitante quando a capability for sensível, revisa necessidade e menor privilégio.
4. O concedente aprova ou recusa. A decisão, motivo e timestamp são registrados.
5. O grant é criado como ativo apenas após validação de escopo e validade.
6. O sistema confirma ao solicitante o resultado, sem revelar grants de terceiros.

Não conceder conjuntos amplos por conveniência. Preferir capability individual, escopo por evento/pedido e prazo limitado.

## 5. Matriz de governança proposta

Esta matriz define controles de processo, não atribui capabilities a cargos.

| Grupo de capability | Solicitante | Aprovação mínima proposta | Observação |
|---|---|---|---|
| Operacional: cliente/evento/pedido draft | Líder operacional ou responsável do tenant | Responsável designado pelo tenant | Escopo restrito |
| Produção | Responsável de produção | Responsável designado pelo tenant | Eventos atribuídos |
| Liberação inicial de 20 | Produção | Responsável operacional designado | Exige convite e painel prontos; regra D-01 |
| Registro de sinal | Financeiro designado | Responsável financeiro designado | Não libera quota integral |
| Confirmação de saldo | Financeiro designado | Responsável financeiro distinto do solicitante, recomendado | Dupla validação proposta; decisão ainda pendente |
| Liberação de quota quitada | Rotina de sistema | Decorre de confirmação financeira válida | Sem ação manual de saldo |
| Ajuste/compensação de quota | Operação/financeiro | Aprovação independente específica | Bloqueado por D-04 |
| Provisionamento de acesso | Operação de atendimento | Responsável designado + identidade verificada | Bloqueado por D-06 |
| Auditoria | Responsável de controle | Responsável do tenant | Leitura mínima e justificável |
| Gestão de grants | Responsável formal de segurança/governança | A definir pelo negócio | Não pode haver autoelevação |

**Pendente de decisão:** nomes/cargos das pessoas autorizadas, substitutos, exigência de dupla aprovação para CAP-08 e quem será o concedente de grants. Não presumir que o titular da empresa seja o único ou automático aprovador.

## 6. Escopo e validade

- Todo grant deve ter tenant explícito.
- Para ações de evento ou pedido, o escopo deve apontar para o registro exato e confirmar sua pertença ao tenant.
- Grants de tenant não devem ser aceitos por funções que exigem escopo de pedido/evento, salvo se a política daquela capability declarar expressamente que o escopo tenant é suficiente.
- Validade padrão deve ser curta e revisável, mas o prazo numérico depende de aprovação.
- Grant sem data final pode existir somente para capabilities de baixo risco e após política explícita.
- Mudança de função, tenant, contrato ou vínculo interno deve disparar revisão de grants.
- A validade é conferida no banco em toda operação; não confiar em claims JWT de longa duração.

## 7. Revisão periódica e eventos que exigem revisão

Revisar grants:
- em periodicidade a definir pelo negócio;
- quando colaborador muda de função ou tenant;
- quando há afastamento, desligamento ou suspeita de comprometimento;
- quando pedido/evento termina ou deixa de exigir acesso;
- quando a capability muda de risco;
- após incidente ou uso excepcional.

Grants sem justificativa atual, sem escopo necessário ou sem responsável devem ser suspensos até revisão.

## 8. Suspensão e revogação

A revogação deve:
1. exigir ator autorizado e motivo;
2. invalidar o grant no banco imediatamente;
3. registrar evento append-only com grant, alvo, ator, motivo e timestamp;
4. impedir novas operações mesmo que o token de sessão ainda esteja válido;
5. preservar histórico e registros de negócio;
6. não alterar pagamentos, pedidos, quota ou consumo como efeito colateral.

Desligamento de colaborador deve revogar todos os grants e memberships internos correspondentes, conforme processo administrativo seguro. Não apagar histórico nem usar exclusão de usuário como substituto da revogação de autorização.

Suspensão é temporária e exige motivo, responsável e condição/revisão para retorno. Retorno exige nova validação; não reativar automaticamente por simples login.

## 9. Controles especiais para finanças e quota

### Confirmação de quitação
- Requer capability `payment.confirm_balance` no escopo do pedido.
- O ator não pode ser o contratante do evento.
- A função valida referência mínima do pagamento, estado do pedido, snapshot imutável e tranche inicial.
- Registrar confirmador, timestamp, pedido, evento, referência e resultado.
- A liberação da quota restante é consequência transacional e idempotente, não um valor fornecido pelo navegador.
- Até a governança ser aprovada, nenhuma pessoa deve ser presumida titular desta capability.

### Ajuste de quota
- `quota.adjust` permanece bloqueada por D-04.
- Quando aprovada, exige motivo, lançamento original, chave idempotente e revisão independente.
- Não apagar nem editar o consumo original.
- Revogação de compartilhamento não devolve crédito automaticamente.

### Liberação inicial
- A tranche de 20 depende do marco comercial aprovado D-01: convite e painel prontos.
- A capability `quota.release_initial` deve ter escopo do evento e ser idempotente.
- A concessão não autoriza liberar a quota integral.

## 10. Regras de falha segura

Negar a operação quando:
- usuário não autenticado ou membership interno inativo;
- grant ausente, expirado, suspenso ou revogado;
- tenant/escopo divergente;
- pedido/evento inconsistente;
- capability incompatível com a operação;
- concessor/solicitante em conflito proibido;
- auditoria não puder ser gravada;
- a política comercial dependente estiver pendente;
- a verificação de autorização falhar ou retornar resultado ambíguo.

Não transformar falha de auditoria em autorização. Não retornar detalhes de grants, pessoas ou recursos de outro tenant.

## 11. Testes de ciclo de vida

1. solicitação não autoriza até aprovação;
2. solicitante não aprova a própria capability sensível;
3. usuário sem membership interno ativo não recebe grant;
4. grant de tenant não passa em operação que exige pedido/evento específico;
5. grant expirado nega mesmo com JWT ainda válido;
6. grant suspenso/revogado nega imediatamente;
7. revogar grant não apaga histórico nem dados de negócio;
8. desligamento revoga grants e memberships internos;
9. mudança de tenant não mantém escopo anterior;
10. mudança de função dispara revisão;
11. grant não pode ser ampliado pelo frontend;
12. duplicidade ativa é rejeitada;
13. falha de auditoria bloqueia concessão/revogação;
14. concessor sem autoridade não concede nem revoga;
15. capability operacional não confirma saldo;
16. confirmação financeira não permite ajustar quota;
17. acesso técnico não substitui capability de negócio;
18. sessão preexistente não mantém acesso após revogação;
19. concorrência de revogação e operação sensível falha fechada;
20. operação pendente D-02..D-06 permanece negada.

## 12. Questões para aprovação do negócio

Antes de implementar, aprovar:
- quem será o concedente formal de capabilities;
- quais pessoas/funções poderão solicitar e aprovar grants;
- se confirmação de saldo exige duas pessoas distintas;
- prazo padrão e periodicidade de revisão;
- procedimento de desligamento e substituição;
- tratamento de acesso emergencial (fora do MVP);
- se auditoria terá responsável separado.

## 13. Limites

Este documento é uma proposta operacional. Nenhum grant foi concedido, suspenso ou revogado. Nenhuma tabela, função, policy, role, migration, Auth ou dado foi criado/alterado. Nenhuma alteração foi feita no Supabase remoto. Não houve merge, deploy ou publicação.


## 14. Proposta de QA independente e bootstrap CAP-22 — 22/12/2026

A proposta complementar está em `docs/PAINEL_CLIENTE_QA_AND_CAPABILITY_GOVERNANCE_PROPOSAL.md`.

- CAP-23 `quality.verify_panel` é proposta como capability separada de CAP-05, com escopo de evento/pedido e revisão de artefato identificada.
- CAP-05 registra prontidão do convite; CAP-23 registra aprovação/reprovação do painel; CAP-06 efetua a tranche inicial de 20. Nenhuma delas implica a outra.
- Recomenda-se que o autor da evidência de produção não aprove o QA da mesma liberação e que o aprovador QA não execute CAP-06 da mesma tranche. A obrigatoriedade e eventuais exceções precisam de aprovação formal.
- A tabela `production_tasks` não substitui a evidência QA estruturada e versionada.
- O bootstrap CAP-22 precisa de custodiante inicial e substituto designados pelo negócio, além de procedimento inicial controlado e auditável. Não permitir autoatribuição, autoaprovação nem delegação acima da autoridade.
- Ausência de titular ou substituto não autoriza herança automática por owner/admin/operator nem administrador técnico; a operação sensível permanece bloqueada.

CAP-23, custodiante/substituto, aprovador de grants, independência, validade e periodicidade de revisão seguem pendentes. Nenhuma capability ou grant foi criado.


## 15. Procedimento operacional de mudança de função e desligamento — revisão 22/12/2026

Esta seção detalha controles propostos; não cria automação nem define responsáveis reais.

### 15.1 Mudança de função ou escopo

1. Abrir solicitação administrativa com identidade do colaborador, tenant, função anterior/nova, motivo, solicitante e data efetiva.
2. Suspender preventivamente grants cuja necessidade ou novo escopo ainda não esteja confirmado; não ampliar grants existentes para acompanhar a nova função.
3. Revisar cada grant individualmente: capability, tenant, escopo, validade, justificativa e responsável pelo recurso.
4. Revogar grants que deixaram de ser necessários. Para novas responsabilidades, criar novos grants com aprovação própria, escopo mínimo e nova justificativa.
5. Registrar eventos append-only de suspensão, revogação e nova concessão, vinculados por correlation ID; não editar o histórico anterior.
6. Revalidar membership interno e escopo de cada operação sensível no banco. A troca de cargo na interface não é fonte de autorização.

### 15.2 Desligamento, afastamento ou suspeita de comprometimento

1. Um fluxo administrativo autorizado deve registrar motivo/categoria, identidade alvo, tenant, ator e instante efetivo.
2. Suspender imediatamente o acesso interno e revogar todos os grants ativos do colaborador em todos os tenants abrangidos pelo desligamento.
3. Revogar memberships internos correspondentes, sem apagar usuário, eventos financeiros, tarefas ou histórico de auditoria.
4. Invalidar sessões/refresh tokens conforme os recursos disponíveis do provedor Auth; como essa ação pode não invalidar instantaneamente todo JWT já emitido, cada RPC/policy sensível deve consultar membership/grant atual no banco.
5. Revogar credenciais externas, tokens de integração e segredos individuais sob gestão da equipe, sem expor segredos em logs.
6. Confirmar que chamadas com sessão preexistente falham após a revogação, por teste de integração.
7. Emitir um relatório de conclusão sem incluir dados de outros colaboradores além do necessário.

### 15.3 Atomicidade, idempotência e falha segura

- A operação deve ser idempotente por colaborador + tenant + tipo de evento + identificador de solicitação.
- A revogação de grants e a desativação de memberships devem ocorrer em transação única quando residirem no mesmo banco.
- Se parte do processo depender do Auth ou de provedor externo, registrar estado de execução e retries controlados; não declarar desligamento concluído enquanto a etapa obrigatória de bloqueio de autorização no banco falhar.
- Falha ao gravar trilha append-only deve impedir a confirmação da operação.
- Não restaurar grants automaticamente se um retry falhar parcialmente; exigir reconciliação administrativa e novo evento explícito.

### 15.4 Substituição de responsável

A substituição não transfere grants por cópia. O novo responsável precisa de nova concessão, escopo, validade e justificativa. A revogação do responsável anterior permanece independente. Enquanto D-08 e a governança CAP-22 não forem aprovadas, não há custodiante ou substituto presumido e a concessão de grants permanece bloqueada.

### 15.5 Casos de teste adicionais

1. Mudança de função não amplia automaticamente capabilities.
2. Grant fora da nova função é suspenso/revogado até revisão.
3. Grant novo exige concessão própria e não herda validade/escopo anterior.
4. Desligamento revoga grants em todos os tenants abrangidos.
5. Membership interno inativo bloqueia operação mesmo que exista grant ativo.
6. JWT já emitido não mantém autorização após revogação consultada no banco.
7. Retry do mesmo evento de desligamento não duplica eventos nem restaura acesso.
8. Falha na auditoria aborta o fechamento.
9. Substituto não herda grants do titular anterior.
10. Sessão ativa e RPC direta são negadas após o bloqueio.
