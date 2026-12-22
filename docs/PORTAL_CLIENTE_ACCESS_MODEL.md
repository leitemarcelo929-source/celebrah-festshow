# Portal do Contratante — índice de continuidade

**Status:** documento de encaminhamento. A especificação detalhada e vigente do portal já existe em documentos anteriores do projeto; este arquivo não cria um segundo modelo físico nem substitui as decisões registradas.

## Documentos de referência (fonte de verdade)

1. [Registro de decisões D-01 a D-06](PAINEL_CLIENTE_DECISION_REGISTER.md) — separa regras já aprovadas de decisões comerciais pendentes.
2. [Análise de lacunas do schema](PAINEL_CLIENTE_SCHEMA_GAP_ANALYSIS.md) — identifica o que existe e o que falta nas migrations atuais.
3. [Modelo físico do portal](PAINEL_CLIENTE_PHYSICAL_DATA_MODEL.md) — define o modelo proposto, incluindo `event_client_access`, conta estável de quota, ledger e eventos de compartilhamento.
4. [Funções e permissões](PAINEL_CLIENTE_FUNCTIONS_AND_PERMISSIONS.md) — define contratos de funções, autorização, grants, RLS e operações internas.
5. [Plano de testes do portal](PAINEL_CLIENTE_TEST_STRATEGY.md) e [QA do portal](PAINEL_CLIENTE_QA.md) — cenários de isolamento, idempotência, concorrência e fluxos completos.
6. [Especificação de provisionamento](PROVISIONING_SPEC.md) — regras de criação segura de contas e memberships da equipe.
7. [Provisionamento reutilizável de projetos de festa](CLIENT_EVENT_PROVISIONING_SPEC.md) — fluxo repetível para criar um painel independente por pedido/evento sem reconstruir a plataforma.
8. [Regra comercial da cota de convites](CELEBRAH_INVITE_QUOTA_COMMERCIAL_RULE.md) — contratação inicial 100 +20 de brinde único por evento; compras adicionais sem novo brinde.
9. [Desenho transacional de pagamentos e quota](PAINEL_CLIENTE_PAYMENT_QUOTA_TRANSACTION_DESIGN.md) — locks, idempotência, ledger, liberação inicial de 20 e liberação por pedido após quitação.
10. [Especificação financeira do painel interno](PAINEL_INTERNO_FINANCE_QUOTA_SPEC.md) — capacidades administrativas, histórico financeiro e controles de liberação.
11. [Revisão cruzada do schema](PAINEL_CLIENTE_SCHEMA_REVIEW_FINDINGS.md) — lacunas confirmadas nas migrations, snapshot contratual de quota, integridade pedido/evento, RLS e sequência segura de implementação.

## Correção de continuidade

A primeira versão deste documento introduziu nomes alternativos (`event_customer_access`, `event_invitation_quota`, `invitation_quota_ledger`) e uma estrutura resumida. Esses nomes **não devem ser implementados**: poderiam duplicar ou divergir do modelo físico já documentado no projeto.

Para evitar duas fontes de verdade:
- adotar os nomes e o desenho do `PAINEL_CLIENTE_PHYSICAL_DATA_MODEL.md`;
- preservar o registro D-01 a D-06 em `PAINEL_CLIENTE_DECISION_REGISTER.md`;
- não criar migrations até concluir a revisão de compatibilidade com o schema real e os gates de decisão;
- não tratar recomendações técnicas como decisões comerciais aprovadas.

## Próxima ordem técnica

1. **Concluído nesta revisão:** comparar as migrations reais com o modelo físico, funções/permissões, plano de testes e fluxo transacional.
2. **Concluído nesta revisão:** documentar snapshot contratual estruturado da quota, FK composta pedido/evento, isolamento do contratante, gates comerciais e correções da matriz de testes.
3. Preparar a migration aditiva com o Supabase CLI no checkout do repositório e criar os testes pgTAP correspondentes. Não criar migration manualmente nem alterar migrations antigas.
4. Rodar a sequência completa em Supabase local descartável; revisar RLS, grants, constraints, triggers, funções e logs.
5. Implementar operações transacionais de sinal, prontidão/liberação dos 20 e quitação/liberação final, com capabilities explícitas e idempotência.
6. Implementar Auth e provisionamento do contratante conforme D-06; manter consumo, reenvio, revogação e compensação desativados até as decisões comerciais correspondentes.
7. Homologar dois eventos independentes no mesmo tenant e isolamento entre tenants, usando somente dados sintéticos identificados como teste.

## Limites

Nenhuma migration do portal, usuário Auth, configuração de SMTP, conexão remota, publicação ou despesa foi criada por este documento. O painel do contratante continua sendo protótipo sem backend e não deve ser enviado a clientes.


## Central de Projetos por Cliente — referência complementar (22/12/2026)

A organização de briefing, materiais, tarefas, revisões, aprovações e entregas está especificada em `CENTRAL_CLIENT_PROJECTS_SPEC.md`. Esse documento não cria modelo físico alternativo para o portal. O acesso do contratante continua limitado ao pedido/evento autorizado; memberships permanecem exclusivas da equipe CELEBRAH. Reutilizar as entidades existentes e aguardar as decisões de acesso e Storage antes de implementar.
