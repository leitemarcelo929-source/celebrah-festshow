# Revisão estática e evidências de testes — núcleo multiempresa

**Data:** 28/11/2026  
**Estado:** revisão do código versionado complementada por execução automatizada de 88 testes pgTAP em Supabase local isolado. Não é auditoria independente nem validação de produção.

## Escopo verificado

Foram revisados as quatro migrations versionadas, as cinco suítes pgTAP, o plano de QA e a especificação do painel.

## Controles presentes no código

Os itens abaixo foram identificados por inspeção estática. A existência de uma policy no código não significa que todos os seus caminhos tenham sido cobertos por testes comportamentais.

- RLS está habilitada nas 13 tabelas operacionais.
- O papel `anon` não possui privilégio de leitura nas tabelas operacionais.
- A leitura de `memberships` é limitada ao próprio `user_id`; não existe policy de escrita para o cliente; os testes agora confirmam que tentativas de UPDATE/DELETE do próprio membership não alteram o papel nem removem a associação.
- A leitura de `tenants` depende de membership do usuário autenticado.
- As tabelas operacionais usam o tenant derivado dos memberships visíveis ao usuário; escrita exige papel owner/admin/operator nos cenários testados.
- `activity_logs` possui leitura restrita a owner/admin e não possui policy de escrita para clientes.
- Catálogo global só pode ser lido quando o item está `active`; não há policy de escrita para clientes.
- FKs compostas impedem referências cruzadas entre tenants nos relacionamentos definidos.
- O total de cada item do pedido é validado pela relação quantidade × preço unitário.
- Os itens de pedido têm proteção de snapshot e ciclo de vida: referências e dados comerciais congelados, itens ativos exigidos na inclusão e alterações bloqueadas conforme o estado do pedido.
- Os totais do pedido são recalculados a partir dos itens; a migration adiciona guardas contra totais inconsistentes inseridos ou alterados diretamente.
- As cinco suítes pgTAP passaram: **90/90 verificações**, incluindo testes de catálogo/snapshot, bloqueio de alteração/exclusão do próprio membership e reconciliação dos totais.

## Evidência da execução

- GitHub Actions [run #39 — 75/75](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46181801814), [run #46 — 84/84](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46183284199) e [run #61 — 88/88](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46184546364) e [run #72 — 88/88](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46185251337) e [run #83 — 90/90](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46186262270), todos concluídos com sucesso.
- O runner iniciou um stack Supabase local descartável, aplicou as quatro migrations e executou `supabase test db`.
- Saída mais recente: `Files=5, Tests=90`; `All tests successful`; `Result: PASS`.
- A suíte multi-tenant inclui quatro asserts adicionais: tentativa de UPDATE/DELETE do próprio membership via cliente e confirmação de que o papel e a linha permanecem inalterados.
- Nenhuma migration foi aplicada a projeto Supabase remoto ou ambiente de produção.

## Riscos e decisões ainda abertos

1. **Provisionamento de tenant e membership:** permanece não implementado. A especificação `docs/PROVISIONING_SPEC.md` agora define Edge Function autenticada com modo `user`, RPC transacional estreita, `auth.uid()` como única identidade, `search_path` vazio, revogação de EXECUTE de `PUBLIC`/`anon`, grant somente a `authenticated`, auditoria atômica e testes contra forja de payload/concorrência. A exceção `SECURITY DEFINER` ainda exige revisão de privilégios efetivos e testes antes de habilitar.
2. **Administração da equipe:** owner/admin ainda não alteram memberships diretamente pelo cliente. Isso é intencional até existir endpoint seguro.
3. **Catálogo:** ativação e alteração de preços ainda não possuem fluxo de gestão. Não conceder escrita direta ao frontend como atalho.
4. **Storage:** RLS das tabelas não protege objetos armazenados. Buckets e policies por tenant/evento são pré-requisito para uploads.
5. **Convites e RSVP públicos:** não existe acesso direto de `anon`. O endpoint futuro deve validar hash do token, estado publicado, limite de tentativas, escopo do evento e campos permitidos.
6. **Auditoria:** escrita do log deve ser server-side e não pode permitir que o cliente forje eventos.
7. **Operações privilegiadas:** qualquer uso de service role ignora RLS e exige validação explícita de usuário, tenant, papel e ação.
8. **Desempenho:** os testes não incluem carga, volume representativo nem análise de planos com `EXPLAIN (ANALYZE, BUFFERS)`.
9. **Exposição da Data API:** a partir de 30/10/2026, novas tabelas não são automaticamente expostas na Data API. Ao criar o projeto dedicado, configurar explicitamente os schemas/tabelas que serão expostos e validar grants + RLS; não presumir que `GRANT` por si só publique uma tabela na API.
10. **Transições de estado ainda sem guardas:** as policies `*_write_staff` permitem escrita ampla nas tabelas de eventos, convites, pedidos e lembretes. A inspeção estática indica que usuários staff podem alterar diretamente campos de estado como `orders.status`, `invitations.status`, `events.status` e `reminder_jobs.status`, além de metadados operacionais. Antes de ativar publicação, pagamentos ou disparo de mensagens, criar guardas de transição e reservar estados de confirmação externa para operações server-side. O primeiro corte do painel já exclui publicação do convite e pagamentos online; o banco também precisa impor esse limite.

## Verificações ainda não realizadas

- Não existe projeto Supabase dedicado à CELEBRAH FESTSHOW e as migrations não foram aplicadas a banco remoto.
- Não houve auditoria independente nem teste de intrusão.
- Auth completo, provisionamento, Storage, Edge Functions, RSVP, lembretes, integrações externas e painéis ainda não foram implementados/testados ponta a ponta.
- Privacidade operacional (retenção, descarte, atendimento a solicitações, revisão de convites infantis e incidentes) ainda não foi implementada.
- A validação visual da página institucional em navegador e dispositivos ainda está pendente.

## Gate de segurança

**Não considerar o núcleo seguro para produção** apenas com base na revisão estática e nos 88 testes locais. Antes do piloto, implementar os módulos faltantes, validar em ambiente dedicado com usuários sintéticos de dois tenants, revisar Storage e endpoints server-side, realizar testes de privacidade e segurança, corrigir defeitos e repetir a regressão.

## Próxima sequência técnica

1. Implementar provisionamento server-side somente após definir e validar o ambiente dedicado.
2. Implementar Auth e gestão segura de memberships.
3. Implementar policies de Storage antes de habilitar uploads.
4. Implementar operações CRUD e endpoints públicos com testes por papel/tenant.
5. Executar testes de integração, privacidade, carga e revisão independente antes de produção.


## Transições de estado — risco pendente

A especificação [STATE_TRANSITIONS_SPEC.md](STATE_TRANSITIONS_SPEC.md) registra os campos e entidades afetados, a diretriz técnica e os testes obrigatórios. Os enums atuais não definem a máquina de estados; decisões de produto continuam pendentes. Até implementar e testar controles server-side, não habilitar publicação, confirmação de pagamento, entrega ou envio real. A restrição atual do ciclo de vida dos pedidos não substitui a proteção completa dos estados de eventos, convites e lembretes.


Também permanece pendente uma regra para `orders.discount_cents`: a reconciliação garante a aritmética, mas a policy atual não restringe a alteração do desconto a pedidos em rascunho. Definir e testar a regra de ajuste pós-rascunho antes de permitir pagamentos, estornos ou reembolsos reais.
