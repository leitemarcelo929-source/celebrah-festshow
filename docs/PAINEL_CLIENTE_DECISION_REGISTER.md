# Painel do Cliente — registro de decisões pendentes e padrões recomendados

**Status:** documento de decisão; D-02 foi aprovada em 23/12/2026; recomendações técnicas relativas às demais decisões não equivalem a aprovação comercial. Trechos datados de 22/12 que indicam D-02 pendente são registros históricos e foram superados pela aprovação posterior.  
**Branch:** `feature/painel-cliente-mvp`  
**Objetivo:** separar o que já está definido do que precisa de decisão antes das migrations e do Auth real.

## 1. Decisões já definidas e que devem ser preservadas

| Tema | Regra vigente |
|---|---|
| Cota base | 100 convites por pacote |
| Brinde de contratação | +20 convites, uma única vez na contratação inicial por evento; compras adicionais não repetem o brinde |
| Blocos adicionais | +30, +50 ou +100, cumulativos e sem limite máximo |
| Unidade de consumo | Um destinatário/grupo = um convite |
| Pessoas | `party_size` conta pessoas, não convites |
| Rascunho | Não consome cota |
| Reenvio | Não consome uma segunda unidade |
| Isolamento | Contratante acessa somente pedido/evento autorizado |
| Provisionamento | Conta criada/provisionada pela CELEBRAH; cadastro público desabilitado |
| Histórico | Envio, revogação e correções não podem ser apagados silenciosamente |
| Ambiente | Implementar e testar primeiro em banco local descartável; nada remoto sem autorização |

## 1A. Regra comercial aprovada — liberação em duas etapas (22/12/2026)

**D-01 — RESOLVIDA por decisão do responsável pelo negócio.**

1. **Sinal recebido:** autoriza iniciar a produção do convite. Não libera, por si só, a cota completa.
2. **Convite e painel prontos:** a CELEBRAH libera ao contratante uma primeira tranche de **20 convites para teste/uso inicial**.
3. **Trava após 20:** quando os 20 forem consumidos, novos compartilhamentos ficam bloqueados automaticamente, preservando rascunhos e dados.
4. **Quitação do saldo:** a equipe CELEBRAH terá ação/campo administrativo para registrar que o pagamento restante foi recebido. A operação exige operador, data/hora, pedido/evento e referência/observação mínima do pagamento; deve ser auditável e idempotente.
5. **Liberação final:** somente após confirmação administrativa da quitação, o sistema concede a quota restante contratada e desbloqueia compartilhamentos.
6. **Sem autodeclaração do cliente:** o contratante não pode marcar o próprio pedido como quitado nem alterar a quota pelo navegador.

**Interpretação comercial corrigida:** a contratação inicial é de 100 convites pagos +20 convites de brinde, totalizando 120. O brinde é adicional aos 100 e é concedido uma única vez por evento. Compra adicional de +100 para o mesmo evento eleva o total a 220, sem novo brinde. O benefício é controlado por evento, não por pedido. Consulte `CELEBRAH_INVITE_QUOTA_COMMERCIAL_RULE.md`.

Sinal recebido = autorização para iniciar produção; não significa quitação. Os 20 iniciais são convites de uso do evento e contam normalmente na quota.

## 1B. Preço dos blocos adicionais — RESOLVIDO

O preço do adicional é calculado a partir do pacote inicial contratado para o evento: dividir o preço do pacote por 100 convites contratados (sem incluir os 20 de brinde) e multiplicar pela quantidade adicional e pelo fator do bloco.

| Adicional | Fator aplicado | Desconto |
|---|---:|---:|
| +30 convites | 100% | 0% |
| +50 convites | 85% | 15% |
| +100 convites | 70% | 30% |

Fórmula: `(preço do pacote inicial ÷ 100) × quantidade adicional × fator`. Arredondar o valor final para centavos. O desconto não se acumula entre compras; cada bloco usa seu próprio fator. Os 20 convites de brinde ficam fora do divisor e não são concedidos novamente em compras adicionais. Quantidades grandes ou fora dos blocos padrão exigem proposta personalizada.

## 2. Pontos ainda não aprovados

### D-01 — Marco comercial e liberação faseada da cota — RESOLVIDA

Regra aprovada em 22/12/2026: o sinal autoriza iniciar a produção, mas não libera a cota completa. Quando convite e painel estiverem prontos, a CELEBRAH libera 20 convites iniciais. Depois que esses 20 forem consumidos, o painel bloqueia novos compartilhamentos até que a equipe CELEBRAH registre a quitação do saldo em ação administrativa auditável. A confirmação libera o restante da cota contratada. O contratante não pode confirmar o próprio pagamento.

Na contratação inicial, os 20 de brinde são adicionais aos 100 contratados, formando a cota total de 120. A primeira liberação de 20 corresponde a esse benefício; o saldo de 100 é liberado após a quitação. Compras adicionais no mesmo evento não recebem novo brinde.

### D-02 — Marco de consumo do convite — APROVADA EM 23/12/2026

A cota é consumida no momento em que o servidor gera o link de compartilhamento, independentemente de o contratante enviar a mensagem pelo WhatsApp. Um convite individual consome uma unidade; um convite familiar/grupo também consome uma unidade, independentemente do número de pessoas vinculadas.

Abrir, consultar, copiar, atualizar a página ou reutilizar/reenviar o mesmo link válido não consome novamente. A primeira geração deve ser registrada no servidor com chave idempotente e proteção contra concorrência. A geração não comprova envio, entrega ou leitura pelo WhatsApp; a interface deve dizer “link gerado/disponibilizado”.

A aprovação comercial não autoriza por si só migration, RPC, policy, grant, Auth, deploy, publicação ou merge. A implementação depende de revisão técnica, testes de idempotência/concorrência, validação de saldo liberado e autorização específica.

### D-03 — Revogar um convite já compartilhado devolve a unidade?

**Recomendação:** não automaticamente. Revogação preserva o consumo original; eventual crédito de volta é uma compensação manual, por operador autorizado, com motivo e referência ao evento original.

**Por que bloqueia:** evita que apagar/revogar convites seja usado para contornar a cota e mantém auditoria.

### D-04 — Quem pode devolver ou corrigir crédito?

**Recomendação:** somente operador CELEBRAH com permissão específica; exigir motivo, referência ao consumo original, ator, data e chave de idempotência. Administrador técnico não deve receber permissão comercial implícita.

**Por que bloqueia:** define papel e trilha de auditoria para ajustes.

### D-05 — Um convite revogado pode ser reativado?

**Recomendação:** não permitir reativação direta no MVP. Criar um novo compartilhamento/registro ou uma operação administrativa explícita que valide saldo e gere novo evento auditável. Não reescrever o histórico antigo.

**Por que bloqueia:** evita ambiguidade sobre consumo, reenvio e saldo.

### D-06 — Como o cliente recebe o primeiro acesso?

**Recomendação:** equipe cria o usuário por fluxo seguro de Auth e envia convite de definição de senha/recuperação pelo canal configurado. Não enviar senha provisória em texto simples nem armazenar senha no banco da aplicação.

**Por que bloqueia:** depende da decisão do canal de contato e da configuração de e-mail/SMTP. Nenhum endereço ou canal será presumido.

## 3. Requisitos técnicos que podem ser implementados sem decidir os pontos comerciais

1. Criar uma entidade estável de conta de cota por evento, agregando pedidos iniciais e adicionais, com chave única e bloqueável. Ela será o ponto de serialização para impedir dois consumos simultâneos do último crédito.
2. Usar ledger append-only para concessões e compensações; não permitir atualização/exclusão direta por papéis do cliente.
3. D-02 está aprovada: preparar a especificação de geração/consumo único por convidado/grupo, protegida por unicidade de negócio além da chave de idempotência. Não implementar/ativar antes da revisão técnica e autorização específica.
4. Separar tentativa de reenvio de consumo inicial.
5. Impedir que o frontend defina tenant, evento, pedido, usuário executor, saldo ou estado de entrega.
6. Arquivar convidados com histórico; não excluir fisicamente registros que já tenham eventos de compartilhamento.
7. Normalizar telefone no servidor; regra de país e formato deve ser definida antes da validação final.
8. Aplicar limite máximo razoável para `party_size` e tamanho de campos, documentado e validado no servidor antes do lançamento.
9. RLS em toda tabela exposta; nenhuma permissão direta do cliente para gravar ledger, concessões, eventos de consumo ou vínculos de acesso.
10. Funções privilegiadas somente em schema privado, com privilégios mínimos, identidade validada e revisão de segurança.

## 4. Modelo de saldo recomendado

Para evitar sinais ambíguos no ledger:

- Contratação: registrar em `invite_quota_contracts` o que foi comprado em cada pedido, separando base, brinde e adicionais.
- Ledger: registrar somente concessões efetivamente liberadas, nunca quantidades apenas contratadas ou ainda bloqueadas. A tranche inicial é +20 uma única vez por evento; a quitação do pedido inicial libera os 100 restantes; cada pedido adicional libera somente sua quantidade após confirmação do pagamento daquele próprio pedido.
- Consumo: evento de consumo de uma unidade, separado das concessões.
- Compensação: lançamento positivo de crédito, sempre referenciando um consumo anterior e exigindo autorização.
- Saldo disponível = soma das concessões efetivamente liberadas + compensações válidas − quantidade de consumos válidos não compensados. A conta de leitura/lock é agregada por evento, mas pagamentos e concessões mantêm vínculo ao pedido de origem.

Cada evento deve ter origem, ator, timestamp, pedido/evento e chave idempotente. A compensação não apaga nem altera o consumo original.

## 5. Estrutura mínima para concorrência

Uma tabela/linha de entitlement agregada por evento deve existir antes do primeiro consumo. A função de compartilhamento bloqueia essa linha com bloqueio transacional, valida novamente acesso e saldo, verifica consumo único do convidado e grava evento + projeção na mesma transação.

Não confiar em `SELECT SUM(...)` sem bloqueio estável: duas requisições concorrentes poderiam ler o mesmo saldo e ultrapassar a cota.

## 6. Portões antes de migrations

- [x] D-01 — marco comercial e liberação faseada da quota: aprovado em 22/12/2026.
- [x] D-02 — consumo na primeira geração do link pelo servidor: aprovado em 23/12/2026. Implementação ainda depende de revisão técnica e autorização.
- [ ] D-03 a D-06 — permanecem em aberto conforme descrito acima.
- [ ] Conferir o esquema atual e as migrations existentes no branch de trabalho.
- [ ] Fechar nomes, FKs, constraints, índices e estratégia de projeção de estado.
- [ ] Criar migration somente após revisão do modelo e do contrato.
- [ ] Rodar migrations em banco local descartável.
- [ ] Implementar testes de RLS, isolamento entre eventos, consumo único, idempotência e concorrência.
- [ ] Implementar Auth E2E e fluxo de primeiro acesso.
- [ ] Revisar dados pessoais de convidados e crianças, logs, retenção e acesso.
- [ ] Só considerar projeto remoto, SMTP, domínio, publicação ou custo após autorização explícita.

## 7. Próxima execução técnica

A próxima atividade segura é consolidar o modelo físico com a entidade estável de quota e as constraints de consumo único, e preparar o esqueleto de migrations **sem aplicar em banco remoto**. D-01 está resolvida e deve ser tratada como regra comercial aprovada. D-02 está aprovada comercialmente; D-03 a D-06 continuam pendentes. A aprovação de D-02 não autoriza implementação nem altera os gates de segurança.

### D-01 — Marco comercial e liberação faseada da cota — RESOLVIDA

A regra de liberação faseada está detalhada na seção 1A. Comercialmente, a contratação inicial é 100 convites pagos +20 de brinde único por evento =120. O sinal autoriza produção; convite e painel prontos liberam 20 iniciais; após o consumo, o envio é bloqueado até quitação administrativa; a equipe libera o saldo restante. Compras adicionais no mesmo evento não repetem o brinde.

D-01 não é mais uma pendência. A composição comercial 100 +20 de brinde único por evento e a ausência de novo brinde em compras adicionais também estão aprovadas. D-02 foi aprovada em 23/12/2026. Permanecem pendentes D-03 a D-06, que não devem ser implementadas como regras comerciais definitivas sem decisão explícita.


## 6. Precedência dos bloqueios — revisão 22/12/2026

Para evitar que requisitos técnicos genéricos sejam interpretados como autorização comercial:

- D-01 está resolvida; sua regra faseada descrita na seção 1A prevalece.
- D-02 foi aprovada em 23/12/2026: primeira geração do link pelo servidor consome uma unidade por convidado/grupo; reuso do mesmo link não consome novamente. A implementação continua bloqueada até revisão técnica e autorização específica.
- D-03 e D-05 bloqueiam revogação com efeito sobre quota e reativação. D-04 bloqueia qualquer ajuste/compensação de quota.
- D-06 bloqueia convite Auth, onboarding e provisionamento real do contratante até definição do canal e fluxo seguro.
- A governança de capabilities internas também precisa ser aprovada; cargos genéricos não concedem poderes financeiros ou de quota.
- Recomendações técnicas não são decisões comerciais. Nenhum dado, canal, limite de produto ou autorização deve ser presumido.

Esta seção prevalece sobre qualquer requisito técnico genérico anterior que pareça liberar uma operação pendente.


## 5. Decisões de governança interna — pendentes de aprovação (22/12/2026)

As propostas técnicas abaixo não alteram D-01 nem liberam implementação. Foram separadas para que o responsável pelo negócio possa aprová-las ou rejeitá-las formalmente.

### D-07 — Autoridade de QA do Painel do Cliente

**Status: PENDENTE.**

Proposta: criar CAP-23 `quality.verify_panel`, separada de CAP-05, para registrar aprovação/reprovação de QA por evento/pedido e revisão identificada do painel. A aprovação QA não libera quota; CAP-06 continua responsável pela tranche inicial.

Também está pendente decidir se a independência entre autor da evidência de produção, aprovador QA e executor CAP-06 será obrigatória em toda liberação ou se haverá exceção documentada. Até decisão, não criar CAP-23 nem ativar CAP-06.

### D-08 — Custodiante inicial e bootstrap de CAP-22

**Status: PENDENTE.**

Proposta: designar formalmente um custodiante inicial e um substituto para a governança de grants, com procedimento de bootstrap controlado, conferido e auditável. O custodiante não pode se autoelevar, aprovar a própria concessão sensível nem delegar acima da autoridade recebida.

Não presumir que owner, admin, operator, administrador técnico ou titular da empresa seja automaticamente custodiante. Sem designação e procedimento aprovados, não implementar concessão/revogação de grants.

### D-09 — Dupla aprovação de CAP-08

**Status: PENDENTE.**

Decidir se a confirmação de quitação (`payment.confirm_balance`) exige duas pessoas distintas (solicitante/registrador e aprovador) ou uma única pessoa financeira formalmente designada, com trilha completa e reconciliação. A recomendação de independência é controle proposto, não regra aprovada. CAP-09 permanece system-only em qualquer cenário.

### D-10 — Validade e revisão periódica de grants

**Status: PENDENTE.**

Definir prazo padrão por nível de risco, periodicidade de revisão, tratamento de grants sem data final, substituição de responsáveis e eventos que exigem suspensão/revisão imediata. Até aprovação, não inventar prazo nem conceder grants reais.

**Referência:** `docs/PAINEL_CLIENTE_QA_AND_CAPABILITY_GOVERNANCE_PROPOSAL.md`, `docs/INTERNAL_CAPABILITY_CATALOG_GOVERNANCE.md` e `docs/INTERNAL_CAPABILITY_GRANT_LIFECYCLE.md`.

## 7. Registro histórico das propostas estruturadas para D-02 a D-05 — 22/12/2026

**Nota de precedência:** esta seção registra o estado das propostas em 22/12/2026. A indicação de D-02 como pendente foi superada pela aprovação expressa de 23/12/2026 registrada no início deste documento e no comentário do PR #21. D-03, D-04 e D-05 continuam pendentes.

Foi criado `docs/PAINEL_CLIENTE_DECISOES_D02_D05_PROPOSTAS.md` para comparar alternativas, recomendar uma opção e explicitar dependências e impactos. O documento é material de deliberação: **não aprova nenhuma decisão**.

| Decisão | Recomendação documentada | Estado |
|---|---|---|
| D-02 | Confirmação explícita do usuário após abrir o WhatsApp; não afirmar entrega técnica | **SUPERADO pela aprovação de 23/12/2026** |
| D-03 | Sem devolução automática; compensação excepcional auditada em erro CELEBRAH comprovado | PENDENTE DE APROVAÇÃO |
| D-04 | Capability granular de compensação, sem privilégio automático por cargo | PENDENTE DE APROVAÇÃO |
| D-05 | Sem reativação direta no MVP; novo registro vinculado e regra de quota explícita | PENDENTE DE APROVAÇÃO |

Ordem de deliberação sugerida: D-02; D-03 e D-04 em conjunto; D-05 por último. As recomendações não autorizam migrations, funções, policies, grants, Auth, consumo real, revogação, compensação, reativação, deploy ou merge. Silêncio ou continuidade do trabalho não equivalem a aprovação.

## 8. Gates técnicos e matriz de testes D-02 a D-05 — 22/12/2026

- Criado `docs/PAINEL_CLIENTE_D02_D05_TECHNICAL_GATES_AND_TEST_MATRIX.md` com distinções entre compartilhamento confirmado, entrega, reenvio, revogação de convite e revogação de acesso ao painel.
- Identificada e corrigida documentalmente a ambiguidade: D-05 trata da reativação de convite revogado, não da reativação do vínculo de acesso do contratante.
- Preparados 26 cenários de QA (D02-01..09, D03-01..06, D04-01..05, D05-01..06), todos pendentes de implementação e execução.
- INT-04 (semântica de compensação no ledger) permanece aberto: referência tipada, limite por consumo elegível e prevenção de compensação duplicada precisam de fechamento técnico.
- Na data deste registro (22/12), D-02 a D-05 aguardavam aprovação. D-02 foi aprovada em 23/12/2026; D-03/D-04/D-05 continuam pendentes. Nenhuma implementação de consumo, compensação, revogação com efeito de quota ou reativação foi autorizada.


## 9. Revisão do ledger, compensações e idempotência — 22/12/2026

Foi criado `docs/PAINEL_CLIENTE_LEDGER_COMPENSATION_IDEMPOTENCY_REVIEW.md` para fechar os riscos INT-04/INT-05 sem transformar propostas em decisões aprovadas.

Achados:
- A definição inicial de `invite_quota_ledger.reference_id` é genérica e opcional, mas a seção 12.3 do modelo físico exige vínculo tipado `quota_contract_id NOT NULL` para concessões contratuais.
- Os tipos `adjustment` e `refund` não têm semântica suficientemente definida; não podem ser implementados como rótulos genéricos.
- Compensação de consumo, aditivo/compra adicional e correção de projeção são operações distintas e não devem compartilhar uma capability genérica.
- Idempotência ainda precisa definir payload canônico/hash, escopo completo e comportamento após timeout.

**Recomendações técnicas condicionais:**
1. Concessões contratuais devem apontar por FK tipada ao snapshot imutável; a liberação final/adicional deve também apontar ao evento financeiro que a justifica.
2. Se D-03/D-04 autorizarem, compensação deve ser evento append-only em `invite_consumption_compensation_events`, referenciar o `link_generated` original por FK tipada, preservar ambos os registros e nunca aumentar `released_total`.
3. Cada convidado/grupo consome exatamente uma unidade indivisível; “compensação parcial” significa selecionar alguns convites dentre vários, não fracionar uma unidade. Índice único parcial impede compensação duplicada por origem; eventual reversão é novo evento tipado.
4. Compra/aditivo deve criar snapshot contratual próprio; não usar compensação.
5. Correção de projeção não cria quota.
6. Idempotência deve comparar escopo e hash canônico calculado no servidor; mesma chave com conteúdo divergente retorna conflito.

| Tema | Estado |
|---|---|
| INT-04 — semântica de ledger/compensação | DESENHO TÉCNICO ESPECIFICADO; validação no schema real/testes locais pendentes; execução bloqueada por D-03/D-04 |
| INT-05 — idempotência financeira | ABERTO; falta fechar cardinalidade de recebimentos e contrato de hash |
| D-03/D-04 | PENDENTES; compensação não autorizada |
| Capabilities separadas | PENDENTES de governança; não criar grants |
| Novos testes LEDGER/IDEMP/RECON/COMP | Propostos; pendentes de implementação e execução |

A matriz complementar foi adicionada à seção 7 de `PAINEL_CLIENTE_D02_D05_TECHNICAL_GATES_AND_TEST_MATRIX.md`. Nenhum dos testes novos está aprovado ou executado.


## 10. Harmonização documental do ledger e CAP-10 — 22/12/2026

A harmonização documental atualizou o modelo físico, o contrato transacional e as matrizes de função/permissão:

- `invite_quota_ledger` passa a representar exclusivamente concessões efetivamente liberadas, com `quota_contract_id` obrigatório e tipado. A definição inicial de `reference_id` polimórfico foi removida.
- `initial_release` e `final_release` são os únicos tipos propostos no ledger de concessões. `adjustment` e `refund` genéricos foram retirados desse domínio.
- A liberação final/adicional deve apontar para evento financeiro de quitação do mesmo pedido; a evidência interna de prontidão/sinal da tranche inicial ainda precisa de entidade tipada definida.
- Compensação de consumo, se aprovada em D-03/D-04, terá histórico tipado separado e referência ao evento de consumo original. Não aumenta `released_total`.
- Compra adicional/aditivo usa pedido e snapshot próprios e o fluxo CAP-08/CAP-09; não usa compensação.
- Correção de projeção reconcilia fontes históricas e não cria quota.
- CAP-10 passa a ter a proposta documental de nome `quota.compensate_consumption`, não mais autorização genérica de ajuste. A renomeação não é aprovação nem grant.

**Estado:** D-03/D-04, decisão sobre compensação parcial, reversão de compensação e governança de CAP-10 continuam pendentes. A especificação não é schema final e não autoriza migration, RPC, grant, policy ou operação real.


## 11. Evidência persistida de prontidão e decisão CAP-06 — 22/12/2026

A revisão do contrato de liberação inicial especificou duas entidades lógicas propostas:

- `event_readiness_evidence`: histórico append-only de avaliações individuais, com escopo tenant/evento/pedido/snapshot, marco, resultado, revisão/digest, ambiente, ator/capability e idempotência. CAP-05 registra convite; CAP-23 (proposta pendente D-07) registra QA do painel.
- `quota_release_decisions`: decisão append-only CAP-06, vinculando evento de sinal, evidência vigente do convite, evidência QA vigente do painel e snapshot inicial. A decisão e concessão de 20 devem ser atômicas.

A referência genérica `release_evidence_id` do ledger foi substituída documentalmente por `quota_release_decision_id` para a tranche inicial. A decisão de liberação não pode usar tarefa genérica concluída, parâmetro `ready=true` ou QA de revisão antiga.

**Estado:** proposta técnica, não schema aprovado. D-07/CAP-23, separação de atores, digest/revisão, suíte mínima, ambientes elegíveis e governança CAP-22/CAP-06 continuam pendentes. Não autoriza migration, RPC, grant, policy ou liberação real.


## 12. Ciclo operacional de produção e entrega — 22/12/2026

Foi criado `docs/PRODUCTION_LIFECYCLE_AND_DELIVERY_GATES.md` com o fluxo proposto da entrada/briefing até contratação, sinal, produção, QA, tranche inicial, prévia, correções, publicação, entrega e encerramento.

A inspeção da migration `20261220170000_production_tasks.sql` confirmou que `production_tasks` é uma tabela genérica de tarefas. Não possui vínculo ao pedido/snapshot, código de marco, revisão/digest de artefato, resultado de QA ou evidência de entrega. Sua policy permite escrita direta por memberships owner/admin/operator e não aplica capability granular CAP-05. Portanto, não pode ser usada como máquina de estados, prova de prontidão ou gate CAP-06.

Foram adicionados 20 cenários PRODFLOW-01..20 ao `docs/QA_PLAN.md`; todos estão pendentes de implementação e execução. Os estados de pedido, pagamento, produção, artefato, QA, quota e entrega devem permanecer separados.

**Estado no momento do diagnóstico:** especificação de processo e diagnóstico documental. Não houve alteração de migration, RPC, RLS, grant, banco remoto ou interface. Naquela data, D-02..D-10 eram tratadas como pendentes. A aprovação posterior de D-02 em 23/12/2026 supersede essa parte do registro; D-03..D-10 continuam pendentes.


## 13. Integridade pedido–evento–cliente — decisão aprovada (22/12/2026)

**Status: REGRAS APROVADAS; IMPLEMENTAÇÃO PENDENTE.**

O responsável da CELEBRAH aprovou as quatro regras para a integridade comercial:

1. Todo pedido associado a evento deve apontar para evento com `client_id` preenchido e igual ao `orders.client_id`.
2. Pedidos sem evento permanecem permitidos para fluxos genéricos, mas não podem ser provisionados no Painel do Cliente nem receber quota por evento.
3. A associação cliente/evento pode ser corrigida enquanto o pedido estiver em `draft`, respeitando as constraints.
4. Depois que o pedido sair de `draft`, `tenant_id`, `client_id` e `event_id` não podem ser alterados por operação comum. Correção excepcional exige fluxo administrativo explícito, capability apropriada e auditoria.

**Implementação técnica prevista:** FK composta declarativa entre pedido, evento e cliente; proteção de imutabilidade no ciclo de vida do pedido; pré-verificação de divergências; testes pgTAP positivos, negativos e de transição de estado.

**Bloqueio de execução:** não há checkout local, Docker ou Supabase CLI disponíveis no ambiente de trabalho desta sessão. O runner de CI demonstrou que consegue executar migrations existentes, mas não substitui a criação revisada da migration. A implementação só deve prosseguir em ambiente local descartável com CLI/Docker, seguida de CI no commit exato.

A aprovação dessas quatro regras não resolve D-03 a D-10 nem aprova o modelo completo de quota; a decisão D-02 aprovada separadamente em 23/12/2026 também não autoriza correção automática de dados ou alteração de banco remoto, deploy ou merge. Divergências encontradas em dados existentes devem ser reportadas para decisão humana.

## 8. CELEBRAH RELACIONAMENTO — CRM de contratantes — 23/12/2026

**Decisão de escopo aprovada para inclusão na arquitetura; implementação ainda não autorizada.**

1. A CELEBRAH terá um módulo de relacionamento comercial para manter histórico de contratantes, organizar datas especiais voluntariamente informadas, lembrar a equipe de contatos e, em fase posterior, enviar comunicações autorizadas.
2. O cadastro mestre será a entidade existente `clients`; não criar uma tabela paralela de contratantes nem copiar dados de convidados/familiares para o CRM.
3. CRM será um domínio lógico separado do painel do cliente, eventos, convidados, convites, pagamentos e cotas. Poderá compartilhar o futuro projeto Supabase dedicado à CELEBRAH, com tabelas, RLS, capabilities e funções segregadas.
4. A primeira fase recomendada é agenda interna e tarefas manuais, sem envio automático.
5. Marketing deve ser separado de mensagens operacionais de contrato. Não presumir autorização promocional pela contratação. Registrar finalidade, canal, origem, versão do aviso, data, retirada e lista de supressão; verificar autorização e descadastramento antes de cada envio.
6. Datas de crianças não são requisito do MVP; não importar datas da lista de convidados nem inferir datas de familiares. Coletar somente quando houver necessidade, finalidade e salvaguardas aprovadas.
7. Não criar projeto Supabase, tabelas, migrations, Auth, RLS, integrações, campanhas ou envios reais nesta etapa. Não contratar fornecedor nem assumir custo sem autorização específica.

A especificação detalhada está em `docs/CELEBRAH_RELACIONAMENTO_CRM_SPEC.md`. Esta decisão não altera o status de prontidão comercial nem substitui os gates de homologação do Painel do Cliente.
