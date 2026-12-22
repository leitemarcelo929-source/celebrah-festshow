# Ciclo operacional de produção e entrega — CELEBRAH FESTSHOW

**Data da revisão:** 22/12/2026  
**Estado:** proposta de processo e controles; não implementada como fluxo executável.  
**Escopo:** do primeiro registro comercial até a entrega do convite digital e encerramento operacional.  
**Regra de segurança:** este documento não autoriza migration, RPC, grants, policies, Auth, publicação, merge ou alteração de banco remoto.

## 1. Objetivo

Estabelecer um caminho rastreável para que cada evento avance somente quando os dados, decisões e entregáveis da etapa anterior estiverem presentes. O processo separa:

- estado comercial do pedido e pagamento;
- andamento das tarefas internas;
- estado e revisão do artefato do convite;
- validação independente do painel;
- liberação da quota;
- publicação/compartilhamento e entrega operacional.

Nenhum status isolado de pedido, evento ou tarefa deve representar todos esses conceitos.

## 2. Fluxo de ponta a ponta

| Etapa | Entrada mínima | Ação e responsável proposto | Evidência de saída | Gate para avançar |
|---|---|---|---|---|
| 1. Entrada/lead | Contato e origem efetivamente informados | Atendimento registra solicitação | Registro de contato e origem, quando fornecida | Não criar contrato nem presumir dados |
| 2. Briefing | Dados confirmados pelo contratante | Atendimento coleta evento, tema, data, local, preferências e materiais | Briefing versionado; campos ausentes marcados como pendentes | Dados críticos do escopo identificados |
| 3. Proposta | Briefing suficiente e pacote/serviços definidos | Comercial prepara pacote, adicionais, preço e prazo | Proposta identificada e validade, se definida | Aprovação comercial registrada |
| 4. Contratação | Proposta aceita | Comercial cria pedido e snapshot imutável | Pedido, itens, quantidades, preços e condições congelados | Pedido coerente com evento/cliente |
| 5. Sinal | Pedido contratado | Financeiro registra recebimento por CAP-07 | Evento financeiro append-only com ator, valor, moeda, referência e idempotência | Sinal confirmado; produção pode iniciar |
| 6. Preparação da produção | Pedido e briefing disponíveis; sinal registrado | Coordenação distribui tarefas e responsáveis | Plano de produção e tarefas vinculadas ao evento/pedido | Responsáveis e dependências identificados |
| 7. Produção do convite | Briefing e materiais necessários | Produção cria/edita convite | Artefato versionado, prévia e registro de produção | Revisão pronta para avaliação interna |
| 8. QA do convite | Revisão identificada | Revisor de produção verifica conteúdo, links, renderização, responsividade e dados fornecidos | Evidência `invitation_ready` aprovada sob CAP-05, com revisão/digest | Evidência vigente para a revisão atual |
| 9. QA do painel | Build/revisão do painel identificada | QA verifica autenticação, isolamento, permissões, fluxo aplicável e regressão | Evidência `client_panel_ready`, suíte/versão, ambiente e resultado; autoridade CAP-23 proposta | D-07 e autoridade QA aprovadas; evidência vigente |
| 10. Liberação inicial | Sinal + QA do convite + QA do painel + snapshot elegível | Ator CAP-06 executa liberação | Decisão append-only e concessão de exatamente 20 convites | Uma única liberação por evento |
| 11. Configuração final | Convite aprovado e dados confirmados | Produção prepara conteúdo final, links e opções contratadas | Checklist de configuração e revisão final | Sem erro bloqueador ou dado inventado |
| 12. Prévia/entrega ao contratante | Revisão candidata e canal seguro disponível | Equipe disponibiliza prévia ou entrega conforme escopo contratado | Registro do que foi disponibilizado, revisão e canal | Não presumir aceite do cliente; só exigir confirmação se o contrato/serviço definir |
| 13. Correções | Solicitação real do contratante ou erro interno registrado | Produção classifica escopo, prioridade e eventual impacto de prazo | Solicitação, decisão de escopo e nova revisão | Mudança rastreada; QA repetido quando artefato muda |
| 14. Publicação/ativação | Checklist aplicável aprovado e funcionalidade implementada | Operação publica/ativa somente quando o recurso estiver liberado | Estado de publicação, revisão e trilha de auditoria | Não publicar recurso ainda não implementado/testado |
| 15. Entrega e encerramento | Entregáveis contratados disponibilizados | Atendimento registra conclusão operacional | Evidência de entrega, itens pendentes e data/ator | Pendências explicitadas; não declarar concluído com bloqueadores |
| 16. Arquivamento | Evento encerrado e retenção aplicável definida | Operação arquiva conforme política | Registro de encerramento e política de retenção aplicada | Não apagar evidências financeiras ou trilha de auditoria |

**Importante:** o fluxo não cria uma obrigação genérica de aceite formal do cliente para liberar os 20 convites. O requisito comercial vigente é sinal recebido e convite/painel prontos. Uma etapa de aprovação do cliente só pode ser exigida se o pacote/contrato e a política comercial forem aprovados para isso.

## 3. Estados que devem permanecer separados

### 3.1 Pedido e financeiro
- Pedido: rascunho, proposto, contratado, cancelado (lista final depende do catálogo de estados existente).
- Pagamento: sinal recebido, saldo confirmado, evento de correção/estorno quando houver política aprovada.
- Quota: contratada, liberada, consumida e disponível.
- `orders.status = 'paid'` não substitui evento financeiro confirmado.

### 3.2 Produção
Estados propostos para a visão de trabalho: `not_started`, `in_progress`, `blocked`, `ready_for_review`, `rework`, `completed`, `cancelled`.

Esses estados são operacionais e não equivalem a aprovação de QA nem liberação de quota. Tarefa concluída pode significar apenas que uma atividade foi executada.

### 3.3 Artefato do convite
Estados propostos: `draft`, `internal_review`, `approved`, `published`, `archived`.

Cada revisão deve ser identificável. Mudança posterior de conteúdo, links ou configuração que afete o resultado deve produzir nova revisão e invalidar a evidência anterior conforme política de versionamento a aprovar.

### 3.4 QA do painel
Estados propostos: `not_tested`, `in_testing`, `failed`, `passed`, `superseded`.

QA do protótipo em local/homologação deve ser rotulado com o ambiente real. Não pode ser descrito como validação de produção se Auth, backend ou integrações reais não estiverem disponíveis.

## 4. Diagnóstico do schema existente

A migration `supabase/migrations/20261220170000_production_tasks.sql` foi inspecionada. A tabela `public.production_tasks` contém:

- tenant e evento;
- título e descrição;
- status genérico: pending, in_progress, blocked, completed, cancelled;
- responsável e autor;
- prazo, conclusão e arquivamento;
- timestamps, RLS, trigger de identidade e auditoria.

Ela é útil como lista de tarefas, mas não implementa o ciclo de produção descrito acima.

### 4.1 Lacunas verificadas

1. Não há `order_id` nem referência ao snapshot contratado.
2. Não há código de etapa/marco tipado.
3. Não há revisão/digest do convite nem referência a arquivo/artefato avaliado.
4. Não há resultado de QA, evidência de teste, ambiente ou identidade de aprovador.
5. Não há transições permitidas nem bloqueio de regressão de estado.
6. O papel owner/admin/operator autoriza escrita genérica por RLS; a policy não aplica capability granular CAP-05.
7. A tabela concede INSERT/UPDATE/DELETE diretamente a `authenticated`; não força RPC server-side para mudanças sensíveis.
8. O trigger de auditoria registra created/updated/deleted e alguns campos, mas não substitui um histórico imutável de revisões, QA e decisões.
9. A tabela não comprova sinal, prontidão do painel, liberação de quota ou entrega ao contratante.

**Conclusão:** `production_tasks` deve continuar sendo controle de tarefas. Não deve ser tratada como máquina de estados, prova de prontidão ou autoridade para liberar convites.

## 5. Controles técnicos propostos

- Toda entidade operacional deve ser vinculada por FKs compostas ao mesmo tenant/evento e, quando aplicável, ao pedido/snapshot.
- O servidor deriva ator, tenant, pedido e capabilities da sessão/autorização; nunca confia em identidade, estado ou quantidade enviada pelo navegador.
- Tarefas podem ser editadas conforme autorização operacional; evidências, revisões, pagamentos, decisões de liberação e auditoria devem ser append-only.
- Toda mudança de etapa deve registrar ator, instante do banco, estado anterior/novo, motivo quando necessário e correlação.
- Mudanças em artefato após QA exigem nova avaliação.
- Falha ao gravar histórico/auditoria deve reverter operação crítica.
- Bloqueios devem preservar rascunhos, arquivos e convidados; não apagar dados como efeito colateral.
- Não disparar WhatsApp/e-mail real durante QA; usar sandbox ou destinatários controlados.
- Dados de clientes reais devem ser apenas os informados ou confirmados. Dados sintéticos ficam identificados como teste.

## 6. Modelo mínimo de entidades a avaliar

Estas são propostas lógicas, não tabelas já existentes nem schema aprovado:

| Entidade proposta | Finalidade | Histórico |
|---|---|---|
| `production_tasks` | Atividades e atribuição | Editável com auditoria |
| `production_milestone_events` | Transições de etapa com ator e motivo | Append-only |
| `invitation_artifact_revisions` | Revisões identificáveis do convite e digest | Append-only |
| `event_readiness_evidence` | Aprovação/reprovação de convite e painel | Append-only |
| `quota_release_decisions` | Decisão CAP-06 que referencia sinal e evidências | Append-only |
| `delivery_records` | O que foi disponibilizado, canal, revisão e instante | Append-only ou eventos versionados |

Não criar essas entidades até validar migrations, constraints, dependências e decisões de governança. Evitar duplicar dados já representados por entidades existentes.

## 7. Papéis e separação de responsabilidades

| Ação | Autoridade proposta | Limite |
|---|---|---|
| Briefing e atendimento | Atendimento/produção designados | Não confirma pagamento |
| Pedido e snapshot | Comercial autorizado | Não altera histórico após contratação |
| Registrar sinal | CAP-07 | Autoriza início da produção, não quota |
| Produzir convite | CAP-05 | Não aprova QA do painel nem libera quota |
| Aprovar QA do painel | CAP-23 proposta, pendente D-07 | Não libera quota |
| Liberar 20 | CAP-06 | Exatamente 20, uma vez por evento |
| Confirmar saldo | CAP-08 | Pedido específico e evidência financeira |
| Liberar parcela restante | CAP-09 system-only | Só após quitação válida |
| Publicar/entregar | Capability operacional a definir | Não contorna QA, contrato ou quota |

A independência entre produtor, QA e executor CAP-06 ainda não foi aprovada. Registrar os atores separadamente; não inventar regra de dupla aprovação. D-07 e D-08 continuam bloqueadores para governança de QA e bootstrap de grants.

## 8. Critérios de aceite do fluxo

Antes de considerar o fluxo implementado, demonstrar em ambiente local descartável:

1. Pedido sem briefing suficiente não avança para produção.
2. Pedido não contratado não é tratado como compromisso de produção.
3. Sinal ausente não autoriza início de produção.
4. Sinal recebido não libera quota integral.
5. Tarefa genérica concluída não aprova convite nem painel.
6. Evidência de convite só pode ser registrada com CAP-05.
7. QA do painel só pode ser aprovado por autoridade aprovada e evidência vinculada à revisão/ambiente.
8. Artefato alterado invalida evidência anterior para o gate atual.
9. CAP-06 exige sinal, duas evidências vigentes, snapshot elegível e ausência de liberação prévia.
10. Duas tentativas concorrentes produzem uma única liberação de 20.
11. Falha de auditoria/ledger reverte a decisão crítica.
12. A liberação de 20 não libera o saldo restante.
13. Consumo dos 20 bloqueia novos compartilhamentos até quitação confirmada.
14. CAP-08/CAP-09 liberam somente saldo do pedido específico.
15. Cliente/usuário sem capability não altera estados internos ou financeiros.
16. Uma mudança de revisão após QA exige revalidação.
17. Publicação/entrega só pode ocorrer para recurso implementado e testado.
18. Registro de entrega identifica artefato e canal sem afirmar entrega técnica não comprovada.
19. Cancelamento/reembolso não ajusta quota automaticamente enquanto política estiver pendente.
20. Encerramento preserva registros financeiros e trilha de auditoria.

## 9. Pendências e decisões bloqueadoras

- D-02: semântica exata de compartilhamento/consumo.
- D-03/D-04/D-05: revogação, compensação e reativação.
- D-06: primeiro acesso seguro do contratante.
- D-07: autoridade QA/CAP-23 e separação de atores.
- D-08: custodiante inicial e substituto de CAP-22.
- D-09/D-10: dupla aprovação e ciclo de vida de grants.
- Política de cancelamento, reembolso e efeitos sobre quota.
- Digest/revisão e mecanismo de armazenamento/validação dos artefatos.
- Suíte mínima, ambientes aceitos e escopo real de QA do painel.
- Capability para publicação/entrega e limites por pacote.
- Política de revisão/correção solicitada pelo cliente e eventual impacto no prazo.

## 10. Ordem de implementação recomendada (não autorizada nesta etapa)

1. Fechar decisões comerciais e de governança que bloqueiam o fluxo.
2. Validar schema real, FKs e RLS de clientes, eventos, pedidos e tarefas.
3. Definir entidades append-only e máquina de estados, sem duplicar estruturas existentes.
4. Especificar capabilities por ação e escopo.
5. Implementar em banco local descartável.
6. Criar testes negativos, concorrência, idempotência e rollback.
7. Implementar interface administrativa com estados e bloqueios claros.
8. Testar ponta a ponta com dados sintéticos e ambiente identificado.
9. Revisão independente de segurança e operação.
10. Só então propor piloto controlado; lançamento comercial depende de aceite e autorização separados.

## 11. Relação com especificações existentes

- `docs/ARCHITECTURE.md`: módulos e fluxo de briefing, produção, publicação.
- `docs/ADMIN_PANEL_SPEC.md`: escopo do painel administrativo e liberação faseada.
- `docs/PAINEL_CLIENTE_INITIAL_RELEASE_READINESS_CONTRACT.md`: evidências do convite/painel e gate dos 20.
- `docs/PAINEL_CLIENTE_PHYSICAL_DATA_MODEL.md`: ledger e modelo físico proposto.
- `docs/PAINEL_CLIENTE_FUNCTIONS_AND_PERMISSIONS.md`: funções e capabilities.
- `docs/PAINEL_CLIENTE_OPERATION_AUTHORIZATION_MATRIX.md`: atores e escopos.
- `docs/QA_PLAN.md`: cenários automatizados e limites da validação atual.

**Conclusão:** o fluxo está descrito como processo e controles necessários, mas ainda não existe como jornada ponta a ponta implementada. A tabela de tarefas atual é somente um componente parcial.
