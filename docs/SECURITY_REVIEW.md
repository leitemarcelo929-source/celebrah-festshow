# Revisão estática de segurança — núcleo multiempresa

**Data:** 28/11/2026  
**Estado:** revisão do código versionado; não é auditoria executada em banco.

## Escopo verificado

Foram revisados a migration `20261128150000_initial_core.sql`, o contrato pgTAP inicial, o plano de QA e a especificação do painel.

## Controles presentes no código

- RLS está habilitada nas 13 tabelas operacionais.
- O papel `anon` recebe revogação explícita de privilégios nas tabelas operacionais.
- `authenticated` recebe privilégios SQL de tabela, mas a autorização efetiva depende das policies RLS.
- A leitura de `memberships` é limitada ao próprio `user_id`; não existe policy de escrita para o cliente.
- A leitura de `tenants` depende de membership do usuário autenticado.
- As tabelas operacionais usam o tenant derivado dos memberships visíveis ao usuário; escrita exige papel owner/admin/operator.
- `activity_logs` só possui policy de leitura para owner/admin e não possui policy de escrita para clientes.
- Catálogo global só pode ser lido quando o item está `active`; não há policy de escrita para clientes autenticados.
- FKs compostas impedem referências cruzadas entre tenants em clientes, eventos, pedidos, itens, convites, convidados e lembretes.
- O total de cada item do pedido é validado pela relação quantidade × preço unitário.

## Riscos e decisões ainda abertos

1. **Provisionamento de tenant e membership:** deve ocorrer exclusivamente em fluxo server-side confiável, detalhado em docs/PROVISIONING_SPEC.md. A função precisa validar a identidade do solicitante, impedir autoelevação, restringir a operação ao tenant correto e registrar auditoria.
2. **Administração da equipe:** a migration atual não permite que owner/admin alterem memberships diretamente pelo cliente. Isso é intencional até existir endpoint seguro; a interface não deve exibir gestão de equipe funcional antes dele.
3. **Catálogo:** ativação e alteração de preços ainda não possuem fluxo de gestão. Não conceder escrita direta ao frontend como atalho.
4. **Storage:** RLS das tabelas não protege os objetos armazenados. Buckets e policies por tenant/evento são pré-requisito para uploads.
5. **Convites e RSVP públicos:** não existe acesso direto de `anon`. O endpoint futuro deve validar hash do token, estado publicado, limite de tentativas, escopo do evento e campos permitidos.
6. **Auditoria:** o log não pode ser aceito como confiável se o cliente puder forjar eventos. Escrita deve ser server-side e os dados registrados devem ser minimizados.
7. **Operações privilegiadas:** qualquer uso de service role ignora RLS e exige validação explícita de usuário, tenant, papel e ação.

## Evidências automatizadas confirmadas em 06/12/2026

As migrations foram aplicadas em um Supabase local descartável no GitHub Actions e as três suítes pgTAP passaram: 001 (28/28), 002 (16/16) e 003 (15/15), total **59/59**. Evidência: [workflow 47692103935](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/47692103935). Isso confirma os contratos e cenários exercitados pelas suítes, não uma implantação remota.

## Verificações ainda não realizadas

- As migrations foram aplicadas somente no banco local temporário do workflow; não foram aplicadas em projeto Supabase remoto.
- As suítes estruturais, comportamentais e de integridade passaram com 28, 16 e 15 verificações, respectivamente.
- Os cenários de isolamento comportamental entre tenants cobertos pela suíte 002 passaram; fluxos não cobertos continuam sem comprovação.
- Os papéis e operações exercitados na suíte 002 passaram; isso não equivale a homologação completa de todas as telas e fluxos de cada papel.
- Não houve teste de Auth, Storage, Edge Functions, RSVP ou integrações externas.

## Gate de segurança

Não considerar o núcleo seguro para produção apenas com base nesta revisão estática. Antes do piloto, executar testes em Supabase local isolado com usuários sintéticos de dois tenants, validar leitura/escrita por papel, constraints, Auth, Storage e endpoints server-side; corrigir e repetir a regressão.

## Próxima sequência técnica

1. Revisar e integrar, após atualização de base e nova regressão, as proteções pendentes de snapshots e reconciliação de totais dos pedidos (PRs #5 e #6).
2. Implementar e testar provisionamento server-side, Auth e operações CRUD com fixtures sintéticas.
3. Implementar provisionamento server-side somente depois de validar o contrato e o ambiente.
4. Implementar policies de Storage antes de qualquer upload.
