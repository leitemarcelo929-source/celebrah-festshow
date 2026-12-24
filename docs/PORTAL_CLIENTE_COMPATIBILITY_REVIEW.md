# Revisão de compatibilidade — Portal do Contratante

**Status:** revisão estática concluída em 20/12/2026. Não cria migration, não altera banco e não aprova regras comerciais.
**Branch:** `feature/painel-cliente-mvp`
**Arquivos-base:** migrations core e complementares; `PAINEL_CLIENTE_SCHEMA_GAP_ANALYSIS.md`, `PAINEL_CLIENTE_PHYSICAL_DATA_MODEL.md`, `PAINEL_CLIENTE_FUNCTIONS_AND_PERMISSIONS.md`, `PAINEL_CLIENTE_DECISION_REGISTER.md`.

## 1. Resultado executivo

O núcleo existente é reutilizável para clientes, eventos, pedidos e convidados. Não se deve criar tabelas paralelas para essas entidades. O portal exige uma camada nova de autorização por pedido/evento, cota e histórico de compartilhamento.

**Conclusão:** o modelo conceitual é compatível com o núcleo, mas ainda não está pronto para virar migration. Há decisões comerciais pendentes e alguns detalhes de segurança/consistência que precisam ser fechados antes do SQL.

## 2. Compatibilidade confirmada com as migrations

| Elemento existente | Evidência na migration | Consequência para o portal |
|---|---|---|
| `clients` | PK `id`, chave única composta `(tenant_id,id)` | Reutilizar; não duplicar cadastro |
| `events` | `client_id`, `tenant_id`, chave `(tenant_id,id)` e FK composta para cliente | Reutilizar; validar cliente/evento no mesmo tenant |
| `orders` | `client_id`, `event_id`, `status`, chave `(tenant_id,id)` e FKs compostas | Reutilizar; `event_id` pode ser NULL, então provisionamento deve exigir evento definido |
| `order_items` | snapshots de item e preço; sem entitlement estruturado | Não inferir cota do nome livre do pacote |
| `guests` | `tenant_id`, `event_id`, `party_size`, RSVP e chave composta `(tenant_id,event_id,id)` | Reutilizar; grupo consome uma unidade, pessoas são contadas em `party_size` |
| `memberships` | vínculo de usuário com tenant e papel interno | Não usar para conceder acesso a contratante |
| `activity_logs` | trilha genérica, sem unicidade/semântica de cota | Não substituir ledger nem histórico de compartilhamento |

As chaves compostas já existentes permitem construir FKs que impeçam mistura de tenant, pedido, evento e convidado.

## 3. Fronteira de autorização atual

As policies atuais dão leitura operacional aos membros do tenant e escrita a owner/admin/operator. A policy de `memberships` permite ao usuário consultar apenas o próprio vínculo. Não há política `anon` para as tabelas operacionais.

Implicações:
- Não adicionar o contratante a `memberships`: isso daria alcance maior do que o evento contratado.
- Não ampliar as policies atuais de equipe para acomodar contratantes.
- Uma policy RLS adicional, isoladamente, não resolve escrita segura em `guests`: o grant atual a `authenticated` é em nível de tabela. Para o cliente, preferir RPCs estreitas com validação de vínculo e campos permitidos, sem DML direto nas tabelas operacionais.
- Toda função privilegiada deve ser revisada quanto a schema exposto, EXECUTE para PUBLIC, proprietário, `search_path` fixo e validação de `auth.uid()`. Não usar `SECURITY DEFINER` apenas para contornar RLS.
- Leituras do cliente devem ser limitadas ao evento explicitamente vinculado; nenhuma resposta pode revelar se IDs de outros clientes existem.

## 4. Modelo novo mínimo necessário

Manter os nomes do modelo físico já existente, sem criar sinônimos:
1. `event_client_access`: vínculo entre Auth user e par pedido/evento.
2. `invite_quota_accounts`: linha estável por pedido/evento para serializar consumo.
3. `invite_quota_ledger`: concessões e compensações append-only.
4. `invite_delivery_events`: compartilhamento, reenvio, revogação e compensação auditáveis.

Não adicionar ainda `delivery_status` ou `first_shared_at` a `guests`. Primeiro decidir se o estado será derivado do histórico ou materializado como projeção, e definir exatamente quais funções podem alterá-lo.

## 5. Ajustes obrigatórios antes da migration

- **Vínculo pedido/evento:** a FK composta garante tenant, mas não garante sozinha que `orders.event_id = event_client_access.event_id`. A migration deverá implementar essa consistência (constraint/trigger ou chave composta apropriada) e testar pedido com evento diferente.
- **Acesso:** definir cardinalidade permitida (um usuário para vários eventos? vários usuários por evento?) e regra de revogação/reativação. A tabela proposta comporta múltiplos vínculos, mas as constraints devem refletir a regra final.
- **Quota:** conta estável com bloqueio transacional; ledger append-only; origem idempotente para base, bônus e blocos. O saldo nunca virá do navegador.
- **Consumo:** unicidade do primeiro consumo por convidado além da chave idempotente da requisição. Reenvio não consome de novo.
- **Compensação:** referenciar o consumo original e impedir estorno duplicado; não apagar nem editar o evento original.
- **Exclusão:** convidado com histórico deve ser arquivado, não apagado fisicamente.
- **Auditoria:** falha ao gravar histórico deve reverter a operação de quota no mesmo commit.
- **Dados pessoais:** limitar telefone/nome em logs e payloads; definir retenção e acesso ao histórico.
- **Testes:** incluir isolamento entre dois contratantes do mesmo tenant, além do isolamento entre tenants; grants negativos; pedido/evento incompatível; concorrência real em conexões independentes.

## 6. Portões comerciais que continuam bloqueando comportamento

As decisões D-01 a D-06 do registro de decisões continuam pendentes. Em especial:
- marco comercial que habilita a cota;
- quem confirma o compartilhamento e qual texto a interface usa;
- estorno e autoridade para correção de crédito;
- reativação de acesso;
- canal seguro do primeiro acesso.

Nenhuma dessas regras deve ser inferida de `orders.status='paid'`, de um clique no WhatsApp ou de pressupostos sobre sinal/parcelamento. O documento de decisões é a fonte de verdade até confirmação formal.

## 7. Próxima ordem técnica

1. Harmonizar o modelo físico, a matriz de funções/permissões e a rastreabilidade de testes com os ajustes da seção 5.
2. Fechar D-01 a D-06 antes de codificar qualquer comportamento comercial.
3. Só então criar uma migration aditiva e pgTAP na branch, sem aplicar em projeto remoto.
4. Executar migration + testes no Supabase local descartável; acrescentar testes concorrentes multi-conexão e E2E de Auth.
5. Integrar os painéis somente após a camada de banco e autorização passar.

## 8. Limites desta revisão

Esta revisão foi estática, baseada no conteúdo das migrations e documentos citados. Não executou SQL novo, não acessou dados reais, não alterou projeto Supabase remoto, não configurou Auth/SMTP, não publicou e não fez merge.
