# Especificação de provisionamento — tenants e memberships

**Estado:** contrato técnico para implementação futura. Nenhuma Edge Function de provisionamento foi implementada ou publicada.

## Objetivo e limite de confiança

Criar uma empresa (tenant) e seu primeiro vínculo (membership) sem permitir que o navegador escolha seu próprio papel, associe-se a uma empresa alheia ou eleve privilégios.

O frontend nunca recebe nem utiliza chave `service_role` ou secret key. O fluxo será autenticado, server-side e atômico. Não criar policy de INSERT/UPDATE em `memberships` como atalho.

## Arquitetura escolhida

1. O usuário autentica pelo Supabase Auth.
2. A Edge Function exige JWT de usuário válido. A implementação deve seguir o padrão oficial atual `withSupabase({ auth: 'user' })` de `@supabase/server`, mantendo a verificação de JWT habilitada por padrão. O handler usa a identidade validada em `ctx.userClaims`; não decodifica JWT manualmente nem confia em dados de identidade enviados no JSON.
3. A Edge Function valida método, content-type, tamanho do corpo, campos permitidos, limites de nome/slug e proteção contra abuso.
4. A Edge Function chama uma RPC dedicada usando o cliente do usuário (`ctx.supabase`), mantendo o contexto JWT do usuário na chamada.
5. A RPC cria tenant, membership inicial e evento de auditoria em uma única transação.
6. A RPC obtém o usuário por `auth.uid()`; não recebe `user_id`, `actor_user_id`, `tenant_id` ou papel do cliente.
7. A resposta retorna somente identificadores e dados não sensíveis necessários para a interface.

Referências oficiais consultadas em 28/11/2026:
- [Supabase — Securing Edge Functions](https://supabase.com/docs/guides/functions/auth): modo `user`, identidade validada em `ctx.userClaims` e cliente RLS-scoped.
- [Supabase — Database Functions](https://supabase.com/docs/guides/database/functions): diferenças entre `SECURITY INVOKER` e `SECURITY DEFINER`, search_path vazio e restrição explícita de EXECUTE.

## Contrato da RPC privilegiada

A criação de tenant exige uma operação privilegiada porque o cliente não possui policy de escrita em `tenants`, `memberships` ou `activity_logs`. Se a implementação usar uma função `SECURITY DEFINER`, aplicar obrigatoriamente todos estes controles:

- Função estreita, dedicada somente à criação inicial de um tenant; não reutilizar para gestão geral de equipe.
- `SET search_path = ''` e referências totalmente qualificadas a todos os objetos.
- Validar `auth.uid()` no corpo; recusar quando nulo.
- Papel inicial fixo em `owner`; não aceitar papel como argumento.
- Usuário inicial sempre igual a `auth.uid()`.
- Não aceitar `tenant_id` existente, `user_id`, `role`, `actor_user_id`, `created_at` ou metadados de auditoria no payload.
- Revogar EXECUTE de `PUBLIC` e `anon`; conceder somente a `authenticated`. Conferir privilégios efetivos após a migration.
- Não criar função privilegiada genérica, dynamic SQL, identificadores de tabela/campo vindos do cliente ou leitura de dados privados desnecessários.
- A transação deve inserir tenant, membership e audit log; qualquer falha deve reverter todas as inserções.
- A função não pode anexar o usuário a tenant preexistente.
- Não depender de `user_metadata` para autorização.

A função `SECURITY DEFINER` é uma exceção deliberada e de superfície mínima, não um mecanismo para contornar RLS em consultas comuns. O fluxo normal da aplicação continua usando o cliente RLS-scoped do usuário.

## Validação e normalização

- Nome obrigatório, texto simples, trim, limite máximo de 120 caracteres; rejeitar vazio ou caracteres de controle.
- Slug opcional. Se ausente, gerar no servidor a partir do nome; normalizar para minúsculas, hífens e caracteres ASCII permitidos.
- Validar slug final com expressão restrita e limite de tamanho; nunca concatenar valor do cliente em SQL.
- A constraint UNIQUE de `tenants.slug` é a proteção definitiva contra concorrência. Colisão retorna conflito genérico e não revela nome/dados de outro tenant.
- Repetição da mesma solicitação não pode gerar múltiplos tenants ou memberships acidentais. Definir chave de idempotência ou contrato explícito de conflito antes da liberação.
- Limitar frequência e tamanho das requisições na Edge Function/gateway; monitorar abuso sem registrar JWT, chaves ou payloads desnecessários.

## Auditoria

- A RPC grava `activity_logs` no mesmo commit, com `actor_user_id = auth.uid()`, tenant criado, ação fixa e metadados mínimos.
- O cliente não escolhe ator, tenant, ação nem conteúdo de auditoria.
- Falha na auditoria reverte o provisionamento; não permitir tenant criado sem trilha de auditoria.
- Não registrar token, senha, chave, conteúdo de convite ou informação pessoal não necessária.

## Contrato HTTP

Entrada permitida: `name` obrigatório e `slug` opcional.

Campos proibidos: `user_id`, `actor_user_id`, `tenant_id`, `role`, `created_at`, `status`, `membership_id` e campos internos.

Saída mínima: `tenant_id`, `membership_id`, papel fixo `owner`, nome e slug normalizados.

Erros externos devem ser genéricos e estáveis (não autenticado, payload inválido, conflito de slug, limite de requisições, erro interno). Não devolver SQL, stack trace, nomes de constraints, tokens ou existência de registros privados.

## Gestão de equipe — fluxo separado

- Convites e mudanças de papel terão endpoints próprios.
- Cada chamada valida JWT, tenant ativo, membership e papel do ator no servidor.
- Somente owner/admin autorizados podem convidar/alterar papéis dentro da política aprovada.
- Impedir autoelevação, alteração do próprio papel por fluxo comum e remoção/rebaixamento do último owner.
- Não permitir que o cliente escolha livremente `tenant_id` e papel sem verificação server-side.
- Toda alteração de membership gera auditoria server-side na mesma transação.

## Testes de aceite antes de habilitar

- Sem JWT, JWT inválido ou expirado: chamada recusada antes da operação.
- Corpo com `user_id`, `role`, `tenant_id` ou `actor_user_id` forjados: rejeitado ou ignorado sem alterar a identidade/autoridade real.
- Usuário autenticado cria exatamente um tenant e um membership owner para si.
- O usuário não consegue criar membership em tenant preexistente por este endpoint.
- Papel inicial não pode ser alterado via payload.
- Slug malformado, nome vazio, caracteres de controle e corpo acima do limite são recusados.
- Duas chamadas concorrentes com o mesmo slug não criam duplicidade.
- Repetição/idempotência tem resultado definido e não cria memberships extras.
- Falha no membership ou na auditoria reverte o tenant.
- `anon` e `PUBLIC` não executam a RPC; `authenticated` executa somente com JWT válido.
- Tentativas de abuso são limitadas e erros não revelam detalhes internos.
- Nenhuma chave privilegiada aparece no bundle, resposta, log ou artefato de build.
- Testes de dois usuários e dois tenants confirmam ausência de acesso cruzado.
- Gestão de equipe não permite autoelevação nem remoção do último owner.

## Gate

Esta especificação não habilita provisionamento real. A implementação depende de migration criada pelo fluxo oficial da CLI, testes pgTAP e de integração no Supabase local descartável, revisão dos privilégios efetivos e ambiente Supabase dedicado. Até lá, criação de tenant e gestão de equipe permanecem indisponíveis na interface.
