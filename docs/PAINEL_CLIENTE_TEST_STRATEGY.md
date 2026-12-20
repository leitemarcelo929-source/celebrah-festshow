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
- Entitlement A1: 100 base + 20 bônus único; entitlement B1 com 100 base.
- Convidados de A1: grupo de 4 pessoas em rascunho, grupo de 1 pessoa em rascunho e grupo enviado para cenário de histórico.
- Cotas e estados devem ser preparados por operações autorizadas de teste, nunca por payload do contratante.

Os identificadores concretos serão definidos quando o desenho SQL e os nomes finais das tabelas/funções estiverem aprovados.

## 3. Matriz de testes do banco (pgTAP)

| ID | Cenário | Preparação / ação | Resultado obrigatório |
|---|---|---|---|
| DB-01 | Pedido pendente | Tentar liberar entitlement para pedido não confirmado | Nenhuma cota fica disponível |
| DB-02 | Cota base | Confirmar pedido elegível | Uma concessão base de 100, vinculada ao pedido/evento |
| DB-03 | Bônus único | Processar elegibilidade duas vezes | Apenas uma concessão +20 para o mesmo pedido |
| DB-04 | Blocos adicionais | Conceder +30, +50 e +100 por ator autorizado | Saldo soma os blocos; cada concessão tem origem e ator |
| DB-05 | Cliente forja quantidade | Enviar campo de cota/total no payload | Valor é ignorado ou requisição recusada; ledger não muda |
| DB-06 | Rascunho | Criar e editar grupo de 4 pessoas | Consumo zero; pessoas cadastradas aumentam em 4 |
| DB-07 | Envio | Confirmar envio de um grupo | Um consumo; saldo reduz em 1 |
| DB-08 | Grupo familiar | Enviar grupo com `party_size=4` | Consome 1 convite e contabiliza 4 pessoas |
| DB-09 | RSVP | Alterar RSVP do grupo enviado | Saldo não muda; indicador de pessoas confirmadas é recalculado |
| DB-10 | Reenvio | Repetir a mesma chave de idempotência | Mesmo resultado lógico; nenhum segundo consumo |
| DB-11 | Cota esgotada | Confirmar envio sem saldo | Operação falha sem alterar estado, ledger ou auditoria de sucesso |
| DB-12 | Revogação | Revogar envio por operador autorizado com motivo | Evento original preservado; novo evento de revogação; sem reembolso automático |
| DB-13 | Estorno autorizado | Solicitar devolução sem papel interno ou sem motivo | Operação recusada |
| DB-14 | Estorno válido | Owner/admin autorizado informa motivo e consumo original | Crédito compensatório auditado, sem apagar histórico |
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
| CON-01 | Última unidade | Saldo inicial 1; duas confirmações distintas em paralelo | Exatamente uma confirmação; uma falha por saldo insuficiente; saldo final 0 |
| CON-02 | Mesma requisição repetida | Duas chamadas paralelas com a mesma chave idempotente | Um consumo; ambas recebem resposta consistente com o mesmo resultado lógico |
| CON-03 | Duplo clique com chaves diferentes | Duas chamadas para o mesmo convidado em paralelo | Um único estado enviado e um consumo |
| CON-04 | Dois eventos distintos | Envios paralelos em eventos diferentes | Cada evento usa apenas seu próprio entitlement; sem bloqueio cruzado indevido |
| CON-05 | Concessão concorrente duplicada | Duas tentativas de conceder bônus +20 ao mesmo pedido | Restrição/idempotência impede duplicação |

Critério de aprovação: repetir cada cenário concorrente pelo menos 20 vezes no ambiente local descartável, registrando resultado e saldo final. A quantidade de repetições é um critério de QA, não uma garantia matemática de ausência de corrida.

## 5. Testes E2E de autenticação e interface

| ID | Cenário | Resultado obrigatório |
|---|---|---|
| E2E-01 | Usuário sem sessão abre rota privada | Redirecionado para autenticação; nenhum dado operacional exposto |
| E2E-02 | Contratante A1 entra | Visualiza somente o evento/pedido A1 |
| E2E-03 | Alterar ID do evento na URL | Acesso A2/B1 recusado, inclusive no backend |
| E2E-04 | Alterar ID no corpo da requisição | Backend ignora/recusa tentativa de ampliar escopo |
| E2E-05 | Contratante suspenso | Acesso bloqueado em nova consulta e mutação |
| E2E-06 | Recuperação de senha | Fluxo oficial não revela se um e-mail existe |
| E2E-07 | Criar grupo de 4 pessoas | Rascunho aparece; pessoas +4; consumo não muda |
| E2E-08 | Confirmar compartilhamento | Painel registra a confirmação definida pelo produto e consome 1 unidade |
| E2E-09 | Abrir WhatsApp e cancelar | Não declarar entrega confirmada se o usuário não concluir a confirmação do painel |
| E2E-10 | Editar RSVP | Indicadores atualizados; consumo preservado |
| E2E-11 | Reenvio | Não consome outra unidade; tentativa adicional fica registrada |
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

- vínculo autenticado contratante ↔ pedido/evento;
- concessões e estornos de cota;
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
