# Plano de testes de segurança e regras — Painel do Cliente

**Status:** desenho de testes; ainda não é código executável nem migration.  
**Branch:** `feature/painel-cliente-mvp`  
**Objetivo:** transformar o contrato de dados do Painel do Cliente em critérios verificáveis antes de alterar o banco.

## 1. Limites e estratégia

Este plano separa três camadas que não devem ser confundidas:

1. **pgTAP / banco local:** constraints, RLS, funções SQL, ledger, integridade e autorização sob papéis simulados.
2. **Testes de integração concorrente:** duas ou mais requisições reais simultâneas contra a operação server-side de confirmação de envio. Um teste SQL sequencial não prova concorrência.
3. **E2E de autenticação e interface:** login, recuperação, navegação e tentativa de manipular IDs/payloads pelo cliente.

Todos os testes usam fixtures sintéticas com domínio `.test.invalid` e dados claramente fictícios. Nenhum teste usa dados de clientes reais.

## 2. Fixtures lógicas comuns

Preparar em ambiente descartável:

- Tenant CELEBRAH A e tenant CELEBRAH B.
- Evento/pedido A1 com contratante A1 autorizado.
- Evento/pedido A2 no mesmo tenant A, com outro contratante A2.
- Evento/pedido B1 em tenant B, com contratante B1.
- Usuário sem vínculo, usuário suspenso e operador interno com papel definido.
- Pedido A1 confirmado, pedido A2 pendente e pedido B1 confirmado.
- Pedido A1: contratação inicial do Evento A com 100 convites contratados +20 de brinde único =120; apenas 20 liberados na etapa inicial e os 100 restantes bloqueados até quitação administrativa. Pedido A1-add: compra adicional sintética de +100 para o mesmo Evento A, com brinde 0; o total acumulado passa a 220.
- Pedido B1: contratação inicial sintética independente, também com um único brinde de 20; saldo e eventos nunca podem cruzar entre eventos.
- Convidados de A1: grupo de 4 pessoas em rascunho, grupo de 1 pessoa em rascunho e grupo enviado para cenário de histórico.
- Cotas e estados devem ser preparados por operações autorizadas de teste, nunca por payload do contratante.

Os identificadores concretos serão definidos quando o desenho SQL e os nomes finais das tabelas/funções estiverem aprovados.

## 3. Matriz de testes do banco (pgTAP)

| ID | Cenário | Preparação / ação | Resultado obrigatório |
|---|---|---|---|
| DB-01 | Pedido sem sinal/produção não autorizada | Tentar liberar a tranche inicial | Nenhuma cota fica disponível |
| DB-02 | Liberação inicial após prontidão | Equipe marca convite e painel prontos para pedido elegível com quota contratada de 120 | Ledger recebe exatamente 20; 100 permanecem contratados, mas bloqueados |
| DB-03 | Idempotência da tranche inicial | Repetir a operação de liberação inicial, inclusive em paralelo | Apenas uma concessão inicial de 20 para o pedido/evento |
| DB-04 | Quitação administrativa do saldo | Usar fixture sintética com 20 consumos já registrados; ator com capability financeira confirma saldo | Liberação final = quota contratada menos quota já liberada; no exemplo, +100, sem duplicação. Fixture não ativa o fluxo de consumo D-02 |
| DB-04A | Confirmação de saldo não autorizada | Cliente ou funcionário sem capability financeira tenta confirmar | Operação recusada; pagamento, ledger e projeções permanecem inalterados |
| DB-04B | Confirmação repetida/concorrrente | Repetir confirmação administrativa com a mesma chave ou em paralelo | Uma confirmação financeira e uma única liberação final |
| DB-04C | Pedido com quota inferior a 20 | Tentar provisionar tranche inicial | Operação bloqueada para revisão comercial; não conceder mais que o contratado |
| DB-04D | Blocos adicionais contratados | Incluir +30, +50 ou +100 no total contratado e quitar saldo | Blocos entram no cálculo final somente se efetivamente contratados e autorizados |
| DB-21 | Snapshot contratual estruturado | Criar snapshot inicial com base 100, brinde único +20 e bloco adicional +30 | contracted_total = 150; componentes e versão comercial ficam persistidos sem interpretação de texto livre |
| DB-22 | Texto livre não concede quota | Alterar `item_name_snapshot` para texto contendo “+100 convites” sem aditivo estruturado | Quota contratada não muda |
| DB-23 | Integridade pedido/evento | Tentar criar vínculo/conta/ledger com order_id do evento A e event_id do evento B | FK/constraint recusa a combinação |
| DB-24 | Vínculo do cliente imutável pelo browser | Contratante tenta inserir, alterar ou revogar o próprio `event_client_access` | Escrita negada; somente provisionamento confiável altera vínculo |
| DB-25 | Pagamento append-only | Contratante tenta inserir/alterar/apagar evento financeiro | Escrita negada por grants/RLS |
| DB-26 | Snapshot imutável | Tentar alterar quantidade contratada após provisionamento | Escrita negada; revisão comercial exige aditivo/evento auditável |\n| DB-27 | Brinde único por evento | Criar pedido adicional separado para o mesmo evento com +100 | Pedido adicional registra brinde 0; total do evento aumenta somente +100 |\n| DB-28 | Brinde duplicado concorrente | Duas operações tentam conceder +20 ao mesmo evento | Restrição/idempotência por evento permite somente um brinde |
| DB-05 | Cliente forja quantidade | Enviar campo de cota/total no payload | Valor é ignorado ou requisição recusada; ledger não muda |
| DB-06 | Rascunho | Criar e editar grupo de 4 pessoas | Consumo zero; pessoas cadastradas aumentam em 4 |
| DB-07 | Consumo (gate D-02) | Executar ação de compartilhamento somente após D-02 aprovada | Um consumo unitário no marco aprovado; antes da decisão, função e teste executável não existem |
| DB-08 | Grupo familiar (gate D-02) | Compartilhar grupo com `party_size=4` após aprovação D-02 | Consome 1 convite e contabiliza 4 pessoas; bloqueado até a decisão |
| DB-09 | RSVP | Alterar RSVP do grupo enviado | Saldo não muda; indicador de pessoas confirmadas é recalculado |
| DB-10 | Reenvio (gate D-02/D-05) | Repetir uma solicitação de reenvio conforme fluxo aprovado | Resultado idempotente; efeitos de quota/reativação somente após decisões comerciais |
| DB-11 | Cota liberada esgotada | Executar ação de consumo aprovada sem saldo liberado | Operação falha sem alterar estado, ledger ou auditoria de sucesso |
| DB-12 | Revogação (gate D-03/D-05) | Revogar conforme política aprovada | Histórico preservado; efeito de quota e reativação seguem decisões aprovadas |
| DB-13 | Estorno sem autorização (gate D-03/D-04) | Solicitar compensação sem capability ou sem motivo | Operação recusada, após política de compensação aprovada |
| DB-14 | Compensação válida (gate D-03/D-04) | Ator com capability aprovada informa motivo e consumo original | Crédito compensatório auditado, sem apagar histórico |
| DB-15 | Auditoria atômica | Simular falha ao gravar auditoria | Toda a transação de envio/concessão é revertida |
| DB-16 | Imutabilidade | Contratante tenta inserir/alterar/apagar ledger | Escrita negada por privilégio/RLS |
| DB-17 | Escopo por evento | Contratante A1 consulta evento A2 no mesmo tenant | Nenhum dado retornado e escrita recusada |
| DB-18 | Escopo por tenant | Contratante A1 tenta consultar evento B1 | Nenhum dado retornado e escrita recusada |
| DB-19 | Acesso suspenso | Suspender vínculo e repetir operação | Nova operação é recusada |
| DB-20 | Integridade de vínculo | Associar pedido de um tenant a evento de outro | Constraint/FK composta impede a associação |

### Requisitos para asserções

- Para cada falha, verificar não apenas o código de erro, mas também que estado, saldo, ledger e log não sofreram mutação indevida.
- Para cada sucesso, verificar o estado final e o registro de auditoria associado.
- Consultas de contratante devem ser testadas sob o papel `authenticated`, com JWT subject simulado; não executar somente como `postgres`/service role.
- Os testes existentes de RLS multi-tenant continuam necessários, mas não substituem autorização específica por evento/pedido.

## 4. Testes de concorrência (integração)

Executar contra Supabase local com duas sessões/conexões independentes, não em sequência na mesma transação.

| ID | Cenário | Execução | Resultado obrigatório |
|---|---|---|---|
| CON-01 | Última unidade (gate D-02) | Saldo inicial 1; duas operações de consumo distintas em paralelo após aprovação D-02 | Exatamente um consumo; uma falha por saldo insuficiente; saldo final 0 |
| CON-02 | Mesma requisição repetida (gate D-02) | Duas chamadas paralelas com a mesma chave idempotente após aprovação D-02 | Um consumo; ambas recebem resposta consistente com o mesmo resultado lógico |
| CON-03 | Duplo clique com chaves diferentes (gate D-02) | Duas chamadas para o mesmo convidado em paralelo após aprovação D-02 | Um único estado de consumo e uma unidade consumida |
| CON-04 | Dois eventos distintos | Envios paralelos em eventos diferentes | Cada evento usa apenas seu próprio entitlement; sem bloqueio cruzado indevido |
| CON-06 | Liberação final concorrente | Duas confirmações de quitação para o mesmo pedido/evento em paralelo | Um único evento de quitação e uma única concessão final |
| CON-07 | Provisionamento repetido | Duas solicitações de provisionamento do mesmo pedido/evento em paralelo | Um vínculo/contrato/conta por identidade e pedido; sem duplicar quota liberada |
| CON-05 | Concessão concorrente duplicada | Duas tentativas de conceder brinde +20 ao mesmo evento | Restrição/idempotência por evento impede duplicação |

Critério de aprovação: repetir cada cenário concorrente pelo menos 20 vezes no ambiente local descartável, registrando resultado e saldo final. A quantidade de repetições é um critério de QA, não uma garantia matemática de ausência de corrida.

## 5. Testes E2E de autenticação e interface

| ID | Cenário | Resultado obrigatório |
|---|---|---|
| E2E-00 | Dois eventos no mesmo tenant (Evento A e Evento B com dados sintéticos) | Cada contratante vê somente o evento/pedido autorizado; equipe interna mantém acesso conforme capability |
| E2E-01 | Usuário sem sessão abre rota privada | Redirecionado para autenticação; nenhum dado operacional exposto |
| E2E-02 | Contratante A1 entra | Visualiza somente o evento/pedido A1 |
| E2E-03 | Alterar ID do evento na URL | Acesso A2/B1 recusado, inclusive no backend |
| E2E-04 | Alterar ID no corpo da requisição | Backend ignora/recusa tentativa de ampliar escopo |
| E2E-05 | Contratante suspenso | Acesso bloqueado em nova consulta e mutação |
| E2E-06 | Recuperação de senha (gate D-06) | Quando o canal/fluxo for aprovado, não revelar se um e-mail existe |
| E2E-07 | Criar grupo de 4 pessoas | Rascunho aparece; pessoas +4; consumo não muda |
| E2E-08 | Compartilhamento (gate D-02): executar o fluxo somente após aprovação comercial | Consome 1 unidade no marco aprovado; não afirma entrega pelo WhatsApp; fluxo permanece desativado até D-02 |
| E2E-09 | Abrir WhatsApp e cancelar (gate D-02): cancelar sem confirmar a ação no marco aprovado | Não consumir quota nem declarar entrega; teste executável somente após definição de D-02 |
| E2E-10 | Editar RSVP | Indicadores atualizados; consumo preservado |
| E2E-11 | Reenvio (gate D-02/D-05): aplicar somente após decisões aprovadas | Resultado e efeitos de quota seguem a política aprovada |
| E2E-12 | Dados em outro navegador/dispositivo | Dados vêm do backend e respeitam autorização; não dependem de localStorage |

## 6. Segurança e privacidade

- Verificar que nenhum segredo de service role aparece em bundle, HTML, logs do navegador ou respostas públicas.
- Verificar que tokens de convite e códigos de acesso são armazenados como hash quando aplicável.
- Verificar que logs não expõem senha, JWT, token em claro ou telefone completo desnecessariamente.
- Verificar rate limit/abuso nas rotas de autenticação, RSVP e confirmação de envio.
- Verificar políticas RLS com acesso negativo explícito; não considerar ausência de erro como prova de autorização correta.
- Como há dados de crianças e responsáveis, limitar coleta ao necessário e revisar retenção, acesso e exclusão antes de produção.

## 7. Dependências que impedem escrever os testes executáveis agora

O repositório atual possui entidades centrais como `orders`, `events` e `guests`, além de RLS multi-tenant, mas ainda não possui o contrato físico aprovado para:

- vínculo autenticado contratante ↔ pedido/evento;\n- snapshot estruturado e imutável da quota contratada;\n- FKs compostas que garantam correspondência entre pedido e evento;
- snapshot da quota contratada, concessões/liberação faseada (20 iniciais + saldo após quitação) e estornos de cota;
- eventos de envio/reenvio/revogação;
- função transacional e idempotente de confirmação;
- definição final de “enviado” no fluxo do cliente.

Portanto, este arquivo define comportamento esperado; não inventa nomes de colunas, tabelas ou funções nem presume que o backend já exista. O próximo passo técnico é mapear as migrations reais e desenhar o menor delta de schema compatível com as entidades atuais.

## 8. Critério de saída desta etapa

Esta etapa só estará concluída quando:

1. cada cenário tiver mapeamento para uma tabela, policy, constraint, função ou rota real;
2. os testes pgTAP forem implementados e passarem no Supabase local descartável;
3. os testes de concorrência forem executados e tiverem evidência reproduzível;
4. os testes E2E de Auth e isolamento por evento passarem;
5. nenhum teste depender de projeto remoto, custo ou dado real.

**Não autoriza:** migration, alteração de banco remoto, criação de projeto pago, publicação ou merge do PR.
