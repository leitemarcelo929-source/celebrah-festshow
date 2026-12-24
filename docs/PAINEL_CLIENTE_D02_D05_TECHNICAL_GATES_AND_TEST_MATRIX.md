# Painel do Cliente — gates técnicos e matriz de testes D-02 a D-05

**Data:** 22/12/2026  
**Status:** revisão e preparação de QA; não é decisão comercial, migration ou autorização de runtime.  
**Branch:** `feature/painel-cliente-mvp`

## 1. Objetivo

Traduzir as propostas de D-02 a D-05 em invariantes técnicos e testes que deverão existir antes da ativação. D-02 está aprovada comercialmente; as recomendações relativas a D-03, D-04 e D-05 não equivalem a aprovação.

Referências:
- `docs/PAINEL_CLIENTE_DECISOES_D02_D05_PROPOSTAS.md`
- `docs/PAINEL_CLIENTE_PHYSICAL_DATA_MODEL.md`
- `docs/PAINEL_CLIENTE_PAYMENT_QUOTA_TRANSACTION_DESIGN.md`
- `docs/PAINEL_CLIENTE_INTEGRITY_REVIEW.md`
- `docs/PAINEL_CLIENTE_DECISION_REGISTER.md`

## 2. Distinções semânticas obrigatórias

### 2.1 Compartilhamento confirmado não é entrega

D-02 foi aprovada em 23/12/2026: a unidade é consumida na primeira geração do link pelo servidor. O sistema não terá evidência de que o WhatsApp efetivamente enviou, entregou ou foi lido. A interface e relatórios devem informar “link gerado/disponibilizado”, sem afirmar envio, entrega ou leitura.

### 2.2 Reenvio, revogação do convite e revogação de acesso são operações diferentes

- **Reenvio do convite:** nova tentativa de compartilhar o mesmo convite/destinatário; não deve ser confundida com primeiro consumo.
- **Revogação do convite:** invalidação do convite/compartilhamento para um destinatário; efeitos sobre quota dependem de D-03.
- **Revogação do acesso ao painel:** suspende/revoga a identidade do contratante para o evento; não altera automaticamente consumo ou quota.
- **Reativação do convite:** restabelece um convite revogado; depende de D-05.
- **Reativação do acesso ao painel:** restabelece o vínculo de autenticação do contratante; é assunto de ciclo de vida de `event_client_access` e deve ser decidido/documentado separadamente, sem ser presumido como D-05.

**Achado de consistência:** trechos anteriores do modelo físico usam “reativação de acesso” ao descrever D-05. A proposta D-05 criada em 22/12 trata da reativação de convite revogado. Os documentos devem preservar essa distinção; D-05 não deve ser interpretada como autorização para reativar acesso de usuário ao painel.

### 2.3 Grupo/família e pessoas

A regra comercial de convite por grupo/destinatário e a contagem de pessoas em `party_size` precisam ser apresentadas separadamente. D-02 determina um consumo por grupo/destinatário; o teste deve provar que `party_size=4` consome uma unidade, não quatro.

## 3. Matriz de invariantes e testes

Todos os testes abaixo estão **pendentes de implementação e execução**. Os testes D-02 podem avançar para especificação técnica porque a decisão comercial foi aprovada; implementação continua sujeita aos gates de segurança e autorização. Compensação e reativação permanecem bloqueadas até D-03/D-04/D-05.

| ID | Cenário | Resultado obrigatório | Gate |
|---|---|---|---|
| D02-01 | Primeira geração do link individual pelo servidor | Um consumo registrado; link liberado somente após confirmação transacional | D-02 aprovada |
| D02-02 | Primeira geração do link de família/grupo com `party_size=4` | Um consumo, não quatro | D-02 aprovada |
| D02-03 | Abrir, consultar, copiar, atualizar página ou reutilizar o mesmo link válido | Nenhum consumo adicional | D-02 aprovada |
| D02-04 | Reenviar o mesmo link válido | Nenhum consumo adicional | D-02 aprovada |
| D02-05 | Duas chamadas concorrentes para o primeiro link do mesmo convidado/grupo | Um único consumo inicial, sem saldo negativo | D-02 aprovada |
| D02-06 | Dois convidados distintos disputam a última unidade | Apenas uma geração autorizada; a outra recebe bloqueio de saldo | D-02 aprovada |
| D02-07 | Falha na geração do link ou no registro do consumo | Rollback integral; não liberar link válido nem consumir quota | D-02 aprovada |
| D02-08 | Retentativa com mesma chave e mesmo payload | Retorna o resultado original sem duplicar | D-02 aprovada |
| D02-09 | Mesma chave idempotente com payload diferente | Conflito explícito; sem mutação | D-02 aprovada |
| D02-10 | Cota não liberada/esgotada, inclusive após consumir os 20 iniciais antes da quitação | Servidor não gera/libera link | D-02 + D-01 |
| D02-11 | IDs de evento/pedido/tenant/convidado forjados pelo navegador | Servidor valida identidade, vínculo e escopo; operação negada | D-02 + acesso |
| D02-12 | Interface após geração do link | Informa link gerado/disponibilizado; não afirma envio, entrega ou leitura no WhatsApp | D-02 aprovada |
| D03-01 | Convite é revogado | Histórico preservado; não apagar evento original | D-03 |
| D03-02 | Revogação sem evidência de erro CELEBRAH | Nenhuma compensação de crédito | D-03 |
| D03-03 | Erro CELEBRAH comprovado e compensação autorizada | Novo lançamento vinculado ao consumo original | D-03/D-04 |
| D03-04 | Tentativa de compensar duas vezes o mesmo consumo | Segunda compensação rejeitada/idempotente | D-03/D-04 |
| D03-05 | Quantidade de compensação excede consumo elegível | Rejeitada; saldo não pode aumentar indevidamente | D-03/D-04 |
| D03-06 | Evento de compensação é corrigido | Novo evento referenciado; histórico original permanece | D-03/D-04 |
| D04-01 | Owner/admin/operator sem capability específica tenta compensar | Negado | D-04 |
| D04-02 | Funcionário sem escopo do tenant/evento tenta compensar | Negado | D-04 |
| D04-03 | Funcionário autorizado sem motivo/evidência obrigatórios tenta compensar | Negado | D-04 |
| D04-04 | Usuário tenta autoatribuir capability | Negado e auditado | D-04 + D-08 |
| D04-05 | Grant expirado/suspenso/revogado tenta compensar | Negado, mesmo com JWT antigo | D-04 + D-10 |
| D05-01 | Convite revogado é “reativado” por edição direta | Negado; histórico não reescrito | D-05 |
| D05-02 | Novo registro é criado após revogação | Deve referenciar convite anterior e aplicar política de quota aprovada | D-05 |
| D05-03 | Reemissão por erro CELEBRAH comprovado | Sem consumo duplicado somente se compensação/regra aprovada autorizar | D-03/D-04/D-05 |
| D05-04 | Cliente tenta criar vários convites sucessivos para contornar quota | Bloqueado por validação e serialização no evento | D-02/D-05 |
| D05-05 | Reenvio do mesmo convite ainda válido | Não cria consumo inicial adicional | D-02/D-05 |
| D05-06 | Revogação do acesso ao painel é confundida com revogação do convite | Operações e históricos permanecem separados | Ciclo de acesso; não é D-05 |

## 4. Pontos técnicos que precisam ser fechados antes da migration

1. **Identidade do consumo:** definir a chave natural que representa o primeiro evento de geração do link por evento e convidado/grupo. Uma chave idempotente por requisição não substitui a unicidade do consumo inicial.
2. **Referência de compensação:** usar `invite_consumption_compensation_events` com FK tipada para o evento original `link_generated`; cada convite/grupo representa exatamente uma unidade indivisível. Índice único parcial impede compensar duas vezes a mesma origem.
3. **Semântica do ledger:** `invite_quota_ledger` contém somente concessões; `invite_delivery_events` contém geração/consumo; `invite_consumption_compensation_events` contém compensação/reversão append-only. Não usar `refund` como tipo genérico.
4. **Concorrência:** bloquear a conta estável por evento antes de recalcular saldo e registrar operação; histórico, ledger, projeção e auditoria na mesma transação.
5. **Estado derivado:** não definir coluna de status no frontend como fonte de verdade. O histórico append-only será autoritativo; qualquer projeção será atualizada na mesma transação.
6. **Permissões:** CAP-10 é proposta apenas para `quota.compensate_consumption`, se D-03/D-04 forem aprovadas. Adicional comercial usa pedido/snapshot próprio e CAP-08/CAP-09; correção de projeção não cria quota. Nenhum grant deve ser criado/atribuído agora.
7. **Revogação de acesso:** documentar ciclo de vida de `event_client_access` separadamente da revogação de convite, incluindo sessão existente e invalidação server-side.
8. **Retenção e privacidade:** eventos devem guardar somente metadados mínimos; não copiar nome/telefone completo para logs de auditoria sem necessidade.

## 5. Estado e gates

| Item | Estado atual |
|---|---|
| Decisões comerciais | D-02 aprovada em 23/12/2026; D-03/D-04/D-05 aguardam aprovação |
| Distinção convite x acesso ao painel | Identificada; exige harmonização documental |
| Matriz de testes acima | Preparada; não implementada nem executada |
| Ledger e compensação | Desenho INT-04 especificado; validação local pendente; execução bloqueada por D-03/D-04 |
| Unicidade de consumo | D-02 aprovada; especificação permitida, implementação pendente de revisão técnica e autorização |
| Revogação/compensação | Bloqueada até D-03/D-04 |
| Reativação de convite | Bloqueada até D-05 |
| Reativação de acesso ao painel | Decisão de ciclo de acesso separada |
| Migration / SQL / grants / policies / RPC | Não autorizados nesta etapa |

## 6. Próxima sequência segura

1. Concluir a harmonização documental entre geração do link, reenvio e revogação, preservando a distinção entre convite e acesso ao painel.
2. Validar no schema real o desenho INT-04: compensação unitária tipada, append-only e não duplicável; não ativar a operação.
3. Implementar e executar os 12 cenários D-02 e demais testes pendentes em ambiente local descartável, após autorização específica.
4. Somente depois das decisões restantes e da governança aprovadas, preparar migrations em banco local descartável.

**D-02 está aprovada comercialmente; este documento não aprova D-03, D-04 ou D-05 e não autoriza alteração de banco, concessão de permissão, Auth, deploy, publicação ou merge.**


## 7. Matriz complementar — ledger, compensação, idempotência e reconciliação (22/12/2026)

A revisão `docs/PAINEL_CLIENTE_LEDGER_COMPENSATION_IDEMPOTENCY_REVIEW.md` identificou divergência entre o `reference_id` genérico da definição inicial do ledger e a exigência posterior de `quota_contract_id` tipado. Também separou compensação de consumo, ajuste comercial e correção de projeção.

Todos os casos abaixo são **propostos, pendentes de implementação e execução**; não integram os 90 testes históricos nem os 26 casos D-02 a D-05.

| ID | Cenário | Resultado obrigatório | Gate |
|---|---|---|---|
| LEDGER-01 | Concessão inicial/final sem snapshot tipado | Rejeitada | Modelo físico |
| LEDGER-02 | Concessão usa snapshot de outro pedido/evento | Rejeitada | Integridade |
| LEDGER-03 | Concessão final sem quitação válida do mesmo pedido | Rejeitada | D-01/capabilities |
| LEDGER-04 | Compensação sem referência tipada ao consumo original | Rejeitada | D-03/D-04 |
| LEDGER-05 | Compensar um consumo original | Registra exatamente uma unidade; fração de convite/grupo é rejeitada | D-03/D-04 |
| LEDGER-06 | Convite familiar com `party_size=4` | Compensação máxima continua sendo uma unidade | D-02 + D-03/D-04 |
| LEDGER-07 | Duas compensações concorrentes para a mesma origem | Apenas uma é aceita; sem saldo negativo | D-03/D-04 |
| LEDGER-08 | Segunda compensação para a mesma origem com chave diferente | Rejeitada pela unicidade de negócio ou retorna estado original | D-03/D-04 |
| LEDGER-09 | Compensar somente alguns convidados de um evento | Apenas as origens selecionadas são compensadas; demais permanecem consumidas | D-03/D-04 |
| LEDGER-10 | Compensação registrada | Não aumenta `released_total`; reduz consumo líquido | D-03/D-04 |
| LEDGER-11 | Compra/aditivo tenta usar rota de compensação | Rejeitada; exige snapshot próprio | Modelo comercial |
| LEDGER-12 | Correção de projeção tenta criar quota | Rejeitada; não cria entitlement | Modelo físico |
| IDEMP-01 | Mesma chave e mesmo payload | Retorna resultado original | Idempotência |
| IDEMP-02 | Mesma chave com hash/payload divergente | `IDEMPOTENCY_CONFLICT` sem mutação | Idempotência |
| IDEMP-03 | Retry após timeout/commit | Não duplica pagamento, concessão ou compensação | Idempotência |
| IDEMP-04 | Chaves distintas tentam repetir mesma origem de negócio | Constraint de negócio impede duplicação | Integridade |
| IDEMP-05 | Falha de auditoria | Rollback integral | Transação |
| RECON-01 | Reconciliação completa | Projeções iguais às fontes históricas | QA |
| RECON-02 | Divergência ou saldo negativo | Bloqueia nova operação mutável e gera alerta auditável | QA |

| COMP-01 | Compensar um link_generated individual ou familiar/grupo | Uma unidade exata; party_size não altera quantidade | D-03/D-04 |
| COMP-02 | Tentar compensar 0,5 ou mais de 1 unidade do mesmo consumo | Rejeição por constraint/validação | D-03/D-04 |
| COMP-03 | Compensar dois convidados distintos do mesmo evento | Dois eventos de compensação independentes, se autorizados | D-03/D-04 |
| COMP-04 | Repetir compensação da mesma origem com outra chave | Rejeição pela unicidade da origem | D-03/D-04 |
| COMP-05 | Reverter compensação autorizada | Novo evento referencia a compensação original; histórico não é apagado | D-03/D-04 |
| COMP-06 | Reverter a mesma compensação duas vezes | Segunda reversão rejeitada/idempotente | D-03/D-04 |
| COMP-07 | Compensação sem capability, motivo ou vínculo de evento | Operação negada, sem alteração de saldo | D-03/D-04 |
| COMP-08 | Compensação concorrente e geração de link no mesmo evento | Lock serializa operações; consumo líquido nunca fica negativo | D-02 + D-03/D-04 |

**Gates preservados:** LEDGER-04 a LEDGER-10 dependem de D-03/D-04. Nenhum cenário autoriza compensação ou ajuste de quota. A unidade é indivisível; a decisão comercial define se e quando é permitido compensar um subconjunto de convites.


## 8. Testes de separação de domínios — 22/12/2026

Propostos, pendentes de implementação e execução. Não integram os 90 testes históricos, os 26 cenários D-02/D-05 ou os 19 cenários LEDGER/IDEMP/RECON.

- DOMAIN-01: `adjustment` ou `refund` genérico não pode ser inserido no ledger de concessões.
- DOMAIN-02: concessão sem `quota_contract_id` tipado é rejeitada.
- DOMAIN-03: liberação final sem evento financeiro do mesmo pedido/snapshot é rejeitada.
- DOMAIN-04: compensação de consumo não aumenta `released_total` nem altera snapshot contratado; cada evento de compensação corresponde a uma unidade de um consumo original.
- DOMAIN-05: adicional comercial exige pedido/snapshot próprio e não pode usar a rota de compensação.
- DOMAIN-06: correção de projeção não cria ledger, snapshot ou quota.
- DOMAIN-07: CAP-10 não autoriza compensação sem consumo original referenciado e sem D-03/D-04 aprovadas.
- DOMAIN-08: CAP-10 não pode corrigir recebimento financeiro; correção financeira segue trilha própria.

A proposta de renomeação CAP-10 para `quota.compensate_consumption` permanece pendente de aprovação. Nenhum cenário autoriza implementação.


## 9. Gate READY — evidência de prontidão e decisão CAP-06

Os cenários READY-01..READY-16 estão especificados em `PAINEL_CLIENTE_INITIAL_RELEASE_READINESS_CONTRACT.md`, seção 10. Devem ser tratados como gate independente, não como extensão aprovada de D-02/D-05. Todos permanecem pendentes de implementação e execução:

- READY-01..02: tarefa genérica e ausência de sinal não liberam.
- READY-03..05: ator/capability e escopo tenant/evento/pedido/snapshot.
- READY-06..10: integridade de digest/revisão, suíte QA e ambiente.
- READY-11..12: reprovação imutável e reavaliação append-only.
- READY-13..14: concorrência e rollback integral.
- READY-15..16: idempotência equivalente e conflito de payload.

Não somar esses 16 casos aos 26 D-02/D-05, 19 LEDGER/IDEMP/RECON, 8 DOMAIN ou 90 testes históricos.
