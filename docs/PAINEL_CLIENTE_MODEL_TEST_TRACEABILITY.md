# Rastreabilidade — modelo físico x testes do Painel do Cliente

**Status:** rastreabilidade do modelo de dados e dos testes automatizados; a suíte de navegador cobre os fluxos visuais do protótipo, mas não substitui os testes de Auth, RLS, concorrência ou backend.  
**Documentos-base:** `PAINEL_CLIENTE_TEST_STRATEGY.md`, `PAINEL_CLIENTE_SCHEMA_GAP_ANALYSIS.md`, `PAINEL_CLIENTE_PHYSICAL_DATA_MODEL.md`.

## 1. Matriz de cobertura

### Interface demonstrativa (Playwright)

| Caso | Cobertura automatizada | Limite |
|---|---|---|
| UI/CNT inicial | Cota, enviados, pessoas e confirmados | Dados fictícios em localStorage |
| CNT-02/03 | Testes legados do protótipo: grupo familiar em rascunho e estado demonstrativo de envio | Dados fictícios em localStorage; não comprovam geração de link nem consumo no servidor |
| RSVP-01 | Atualização de presença por quantidade de pessoas | Sem sincronização com backend |
| CNT-04 / SEC-02 | Convite enviado não pode voltar a rascunho nem ser excluído | Proteção apenas na interface demonstrativa |
| CRUD-02 | Exclusão de rascunho sem impacto na cota | Sem auditoria server-side |
| CNT-05 | Cota de 120 esgotada bloqueia novo envio | Não valida concorrência real |
| SEC-03 | Nome com marcação HTML é exibido como texto | Não substitui revisão completa de segurança XSS |
| CRUD-03 | Edição de convite enviado preserva estado e cota | Persistência apenas em localStorage no protótipo |
| RSVP-03 | RSVP de rascunho não altera indicadores de enviados | Sem sincronização com backend |
| WA-02 | URL de WhatsApp recebe mensagem codificada | Não comprova abertura, envio ou entrega pelo WhatsApp |
| WA-03 | Teste legado do protótipo: fluxo aberto sem confirmação mantém rascunho e saldo | Simulação localStorage; não representa a regra comercial aprovada D-02 e não valida backend |
| WA-04 | Telefone local brasileiro recebe prefixo 55 no link | Regra demonstrativa para números de 10/11 dígitos; outros países não são inferidos |



| Testes | Elementos do modelo | Cobertura / observação |
|---|---|---|
| DB-01, DB-02 | pedido + `invite_quota_accounts` + `invite_quota_ledger` | Depende da decisão formal sobre quando o pedido é elegível |
| DB-03 | `invite_quota_ledger.source_key` + unicidade | Coberto por chave única por pedido/regra |
| DB-04 | `invite_quota_ledger` | Exige função interna, referência do bloco e ator |
| DB-05, DB-16 | ledger + grants/RLS | Cliente sem escrita direta; validar também RPCs e privilégios herdados |
| DB-06, DB-07, DB-08 | `guests` + histórico de geração/consumo do link | Rascunho não consome; primeira geração do link pelo servidor consome 1 por convidado/grupo; abrir/copiar/reutilizar o mesmo link não consome novamente |
| DB-09 | `guests.rsvp` | RSVP não altera saldo |
| DB-10 | chave de idempotência + identidade única do consumo por evento/convidado | Retentativa ou concorrência não pode duplicar o consumo inicial, mesmo com chaves de requisição distintas |
| DB-11 | função transacional + ledger | Falha sem saldo deve deixar estado e auditoria intactos |
| DB-12, DB-13, DB-14 | histórico + função interna | Revogação sem estorno automático; estorno exige autorização e motivo |
| DB-15 | transação da função | Consumo, projeção e histórico precisam confirmar ou reverter juntos |
| DB-17, DB-18, DB-19 | `event_client_access` + policies | Validar escopo por pedido/evento e status ativo em toda operação |
| DB-20 | FKs compostas e validação pedido-evento | Impedir combinação de tenant, pedido, evento e convidado incompatíveis |
| CON-01, CON-04 | `invite_quota_accounts` (lock estável por pedido/evento) | Duas sessões reais; validar saldo sem overspend |
| CON-02, CON-03 | idempotência + unicidade do consumo inicial | Respostas consistentes em chamadas paralelas |
| CON-05 | unicidade de `source_key` | Bônus único não duplica sob concorrência |
| E2E-01 a E2E-06 | Auth + `event_client_access` + policies | Requer projeto local com Auth e fluxo de provisionamento |
| E2E-07 a E2E-12 | funções de convidado/compartilhamento + projeção | Requer API real; protótipo local não satisfaz esses testes |

## 1A. Evidência de execução — 22/12/2026

- **Playwright/Chromium:** 14 testes aprovados (GitHub Actions run #122, ID `50946230319`, commit `5cb6966`). O log confirma `Running 14 tests` e `14 passed (3.2s)`.
- **Supabase local/pgTAP:** 102 testes aprovados em 6 arquivos (GitHub Actions run #737, ID `50946230300`, commit `5cb6966`). O log confirma inicialização do stack Supabase local isolado, `supabase db reset`, aplicação das 7 migrations existentes, `supabase test db`, `Files=6, Tests=102`, `Result: PASS` e encerramento do stack com `supabase stop --no-backup`.
- **Artefato de teste:** o job concluiu o upload do relatório de banco antes de encerrar o ambiente local.
- **Limite da evidência:** os 102 testes cobrem as migrations e contratos já existentes, não a implementação futura de `event_client_access`, Auth do contratante, RLS por evento, pagamentos/cotas faseadas ou concorrência do consumo do painel. Os 14 testes Playwright exercitam o protótipo localStorage, não um backend real. Esses cenários permanecem pendentes de implementação e testes específicos.


## 1B. Casos adicionais — liberação faseada (regra aprovada em 22/12/2026)

| ID proposto | Cenário | Resultado esperado | Estado |
|---|---|---|---|
| PAY-01 | Registrar recebimento do sinal | Autoriza início da produção; não libera quota completa | A implementar |
| PAY-02 | Convite e painel marcados como prontos pela CELEBRAH | Equipe concede uma única tranche inicial de 20 convites | A implementar |
| PAY-03 | Consumir o 20º convite inicial | Novos compartilhamentos são bloqueados; rascunhos permanecem | A implementar |
| PAY-04 | Contratante tenta confirmar quitação do saldo | Operação negada | A implementar |
| PAY-05 | Operador sem permissão financeira tenta confirmar quitação | Operação negada | A implementar |
| PAY-06 | Operador financeiro confirma quitação | Confirmação e liberação do restante ocorrem na mesma transação e ficam auditadas | A implementar |
| PAY-07 | Repetir confirmação da quitação | Não duplica concessão nem saldo | A implementar |
| PAY-08 | Tentar liberar saldo sem referência/registro administrativo válido | Operação recusada sem alterar quota | A implementar |
| PAY-09 | Pacote-base total de 120 | 20 iniciais + 100 após quitação; total não ultrapassa 120 | A implementar |
| PAY-10 | Pedido com blocos adicionais contratados | Blocos entram no cálculo da parcela final conforme pedido | A implementar |

## 1E. D-02 aprovada — geração do link e consumo idempotente (23/12/2026)

A decisão comercial D-02 foi aprovada expressamente: **a unidade é consumida na primeira geração do link pelo servidor**, não na confirmação posterior de compartilhamento pelo usuário. O registro está no comentário do PR #21. Esta seção atualiza a semântica esperada; não declara a implementação pronta.

| ID proposto | Cenário obrigatório | Resultado esperado | Estado |
|---|---|---|---|
| D02-01 | Primeira geração do link individual | Um consumo registrado no servidor | A implementar |
| D02-02 | Primeira geração do link familiar/grupo com várias pessoas | Um consumo, independentemente de `party_size` | A implementar |
| D02-03 | Abrir, consultar, copiar, atualizar página ou reutilizar o mesmo link válido | Nenhum consumo adicional | A implementar |
| D02-04 | Reenvio do mesmo link válido | Nenhum consumo adicional | A implementar |
| D02-05 | Duas chamadas simultâneas para gerar o link do mesmo convidado/grupo | Um único consumo inicial e um link válido consistente | A implementar |
| D02-06 | Dois convidados diferentes disputam a última unidade | Apenas uma geração autorizada; a outra é bloqueada sem saldo negativo | A implementar |
| D02-07 | Falha durante a geração do link | Nenhum consumo confirmado; transação revertida | A implementar |
| D02-08 | Retentativa com a mesma chave idempotente e mesmo payload | Retorna o resultado original, sem duplicar link/consumo | A implementar |
| D02-09 | Mesma chave idempotente com payload diferente | Conflito explícito, sem mutação | A implementar |
| D02-10 | Cota não liberada ou esgotada, inclusive bloqueio após os 20 iniciais | Servidor não gera/libera link nem registra consumo | A implementar |
| D02-11 | Cliente tenta forjar IDs de evento, pedido, tenant ou convidado | Servidor valida vínculo e escopo; operação negada | A implementar |
| D02-12 | Interface após gerar link | Informa “link gerado/disponibilizado”; não afirma envio, entrega ou leitura no WhatsApp | A implementar |

**Distinção de evidência:** os testes WA-03 e outros testes do protótipo em localStorage são apenas testes legados de interface. Não comprovam a regra aprovada nem o consumo no servidor. Os 102 testes pgTAP históricos também não cobrem esta implementação futura.

## 2. Ajustes necessários no plano de testes

1. **DB-02:** não fixar “pedido confirmado” como sinônimo de `paid` até a regra comercial de sinal/parcelamento ser aprovada.
2. **DB-07 / E2E-08:** testar a primeira geração do link no servidor como marco do consumo. A saída para WhatsApp não é prova de envio/entrega; abrir, cancelar, copiar ou reenviar o mesmo link não altera o consumo já registrado.
3. **DB-14:** compensação de consumo deve ser evento append-only em `invite_consumption_compensation_events`, com FK tipada para o `link_generated` original; não inserir no ledger de concessões nem apagar/editar o consumo original.
4. **DB-15:** simular falha por mecanismo de teste controlado na transação. Não inserir um gatilho de falha permanente no schema de produção.
5. **DB-17:** cobrir dois eventos do mesmo tenant com contratantes diferentes; teste multi-tenant atual não prova isolamento dentro do mesmo tenant.
6. **CON-01:** a operação concorrente deve executar em conexões independentes. pgTAP sequencial não é evidência suficiente.
7. **E2E-06:** não revelar se o e-mail existe durante recuperação de senha.
8. **E2E-09:** cancelar a janela do WhatsApp não desfaz o consumo da primeira geração do link e não pode criar um falso registro de entrega; a interface deve distinguir link gerado de mensagem enviada.

## 3. Pontos de desenho que ainda exigem fechamento

- **Lock de concorrência:** o modelo deve incluir uma linha estável de entitlement/saldo por pedido-evento, ou definir lock transacional por chave. Fazer apenas `SUM(ledger)` sem lock estável permite corrida entre sessões.
- **Consumo único por convidado:** além da idempotência da requisição, precisa haver regra/constraint que impeça um segundo evento `link_generated` de consumir novamente para o mesmo convidado. Reenvios ficam em eventos distintos sem novo consumo.
- **Compensação de consumo:** D-02 estabelece uma unidade indivisível por convidado/grupo. Se D-03/D-04 autorizarem compensação, cada evento deve referenciar um único `link_generated`, com `quantity = 1`, unicidade por origem e reversão como novo evento tipado. Não confundir com estorno financeiro.
- **Acesso:** definir se um usuário pode administrar mais de um evento/pedido e se mais de um usuário pode administrar o mesmo evento; o modelo permite ambos, mas o provisionamento deve autorizar explicitamente.
- **Projeção:** se `guests.delivery_status` for mantido, somente funções privilegiadas devem atualizá-lo; o ledger/histórico permanece a trilha auditável.
- **Exclusão:** convidado com histórico de compartilhamento não deve ser apagado fisicamente; usar arquivamento/soft delete e preservar referências.

## 4. Ordem recomendada para implementação depois da aprovação

1. Fechar as decisões de produto listadas no modelo físico.
2. Definir constraints e índices, incluindo chave de entitlement/lock estável.
3. Implementar vínculo de acesso e policies específicas por evento.
4. Implementar ledger e concessões idempotentes.
5. Implementar função transacional de geração do link e registro do consumo/projeção.
6. Implementar reenvio, revogação e estorno auditáveis.
7. Criar pgTAP para autorização, integridade, grants e idempotência.
8. Criar testes concorrentes com múltiplas conexões.
9. Criar E2E com Auth e manipulação de IDs/payloads.
10. Executar tudo em Supabase local descartável; revisar evidências antes de qualquer proposta de merge.

## 5. Gate de segurança

Não iniciar migration até que as decisões de produto estejam fechadas e o modelo incorpore explicitamente:
- lock estável por pedido/evento;
- unicidade de primeiro consumo por convidado;
- estorno referenciando consumo original;
- arquivamento de convidado com histórico;
- política de acesso por evento, sem membership de tenant para contratante.

**Sem mudança de banco remoto, projeto pago, publicação ou merge.**


## 1C. Cobertura adicional pendente — regra faseada

| ID | Entidade/controle | Evidência exigida |
|---|---|---|
| PAY-11 | Estado comercial do pedido | Sinal autoriza produção sem conceder quota integral |
| PAY-12 | Conta estável + ledger | Tranche de 20 concedida uma única vez quando painel e convite estiverem prontos |
| PAY-13 | RLS/grants/funções administrativas | Cliente não altera pagamento, estágio ou quota |
| PAY-14 | Guests + projeção + controle de envio | Bloqueio preserva rascunhos e dados; consulta/edição permitida não consome quota |
| PAY-15 | Auditoria + ledger + idempotência | Confirmação financeira libera restante uma vez, com operador, timestamp e referência |
| PAY-16 | Lock de entitlement | Concorrência no 20º envio não causa consumo duplicado nem saldo negativo |
| PAY-17 | Order items + ledger | Blocos adicionais são incluídos exatamente conforme contrato |
| PAY-18 | FKs compostas + RLS | Pagamento, entitlement e consumo não cruzam pedidos/eventos |

Estes casos são requisitos novos e permanecem **não implementados**. Os resultados 14/14 Playwright e 102/102 pgTAP citados acima não os cobrem; a suíte Playwright é do protótipo em localStorage e os testes pgTAP exercitam apenas o schema/migrations atualmente existentes.

## 1D. Precedência da liberação faseada e cobertura pendente

A regra D-01 está aprovada. Os campos de teste devem distinguir quota contratada de quota liberada. O backend deve calcular a tranche inicial de 20 e a parcela final como `contracted_total - 20`; não pode conceder previamente bônus ou blocos adicionais como saldo utilizável.

| Caso | Entidade/controle | Evidência exigida | Estado |
|---|---|---|---|
| PAY-11/12 | Estado do pedido + conta de quota + ledger | Sinal inicia produção sem liberar quota; painel/convite prontos concedem 20 uma única vez | Pendente |
| PAY-13 | RLS, grants e função administrativa | Contratante não altera pagamento, estágio, ledger nem quota | Pendente |
| PAY-14 | Guests + projeção + autorização de envio | Bloqueio preserva rascunhos, convidados e histórico | Pendente |
| PAY-15/20 | Auditoria + ledger + idempotência | Confirmação financeira libera somente o restante, uma vez, com operador, timestamp e referência | Pendente |
| PAY-16 | Lock estável por pedido/evento | Consumo concorrente do último crédito não causa overspend | Pendente |
| PAY-17 | Itens do pedido + cálculo de quota | Blocos adicionais entram na parcela final conforme contrato | Pendente |
| PAY-18/21 | FKs + RLS + validação de escopo | Pagamento, entitlement e consumo não cruzam pedidos/eventos | Pendente |
| PAY-19 | Constraint de concessão | Pedido inferior a 20 não recebe crédito acima do total contratado | Pendente |
| PAY-22 | Contrato de leitura do cliente | Cliente visualiza etapa e saldo liberado sem controles financeiros de escrita | Pendente |
| PAY-23 | Estado de cancelamento/estorno | Impedir liberação final indevida e registrar evento auditável; regra comercial ainda precisa ser definida | Pendente |
