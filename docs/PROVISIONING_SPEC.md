# Especificação de provisionamento — tenants e memberships

**Estado:** contrato implementado em parte: RPC transacional e Edge Function server-side implementadas e validadas em CI local; ainda não publicadas em projeto remoto.

## Objetivo e limite de confiança

Criar uma empresa (tenant) e seu primeiro vínculo (membership) sem permitir que o navegador escolha seu próprio papel, associe-se a uma empresa alheia ou eleve privilégios.

O frontend nunca recebe nem utiliza a chave service_role ou uma secret key. A operação privilegiada fica em função server-side isolada, com autenticação obrigatória e validação explícita. Não criar policy de INSERT/UPDATE em memberships como atalho.

## Fluxo proposto

1. O usuário autentica pelo Supabase Auth.
2. O cliente chama a função de provisionamento com o nome pretendido da empresa e, opcionalmente, um slug solicitado.
3. A função valida o JWT com o mecanismo oficial de Auth e obtém o usuário pelo token validado; não confia em user_id, role, tenant_id ou claims editáveis enviados no corpo.
4. A função valida formato, tamanho, normalização e disponibilidade do nome/slug.
5. Em uma única transação no banco, cria o tenant e cria exatamente um membership inicial com papel owner para o usuário autenticado.
6. A função grava um evento de auditoria com ator, tenant, ação e metadados mínimos.
7. A resposta retorna somente identificadores e dados não sensíveis necessários para a interface.

## Regras obrigatórias

- O papel inicial é fixo em owner; o cliente não pode enviar nem escolher papel.
- O usuário inicial é sempre o sujeito autenticado do JWT validado.
- Não aceitar tenant_id existente para anexar o solicitante a uma empresa arbitrária.
- Não aceitar criação de outros memberships neste endpoint.
- Não aceitar que um owner altere seu próprio papel ou remova o último owner por este fluxo.
- Operações de equipe futuras terão endpoint próprio, com autorização server-side, checagem do papel do ator e proteção contra autoelevação.
- Slugs devem ser normalizados e únicos; colisões devem retornar erro controlado sem revelar dados de outra empresa.
- A criação do tenant e do membership deve ser atômica: falha em uma etapa reverte tudo.
- Auditoria deve ser gerada no servidor; nunca confiar em actor_user_id, tenant_id ou ação informados pelo navegador.
- Rate limit e proteção contra abuso devem ser aplicados antes de liberar o endpoint.
- Mensagens de erro não devem revelar SQL, tokens, chaves ou existência de dados privados.

## Contrato de entrada e saída

Entrada mínima: name obrigatório e slug opcional. Limites de tamanho e normalização serão fixados na implementação.

Não aceitar no payload: user_id, role, tenant_id, actor_user_id, created_at ou campos internos de auditoria.

Saída mínima: tenant_id recém-criado, membership_id recém-criado, role owner e nome/slug normalizados.

## Estratégia de implementação

- Usar uma única transação SQL para tenant, membership e auditoria.
- Preferir função de banco com privilégios mínimos e search_path fixo, ou Edge Function com transação RPC dedicada; não espalhar múltiplas gravações independentes.
- Se SECURITY DEFINER for realmente necessária, mantê-la em schema não exposto, fixar search_path, validar auth.uid() no corpo e revogar EXECUTE de PUBLIC/roles não autorizados. Não usar SECURITY DEFINER apenas para contornar RLS.
- Nunca devolver ou registrar tokens de sessão, chaves, senhas ou conteúdo sensível.
- A função deve ser idempotente ou tratar repetição com erro controlado; chamadas repetidas não podem criar memberships duplicados.

## Testes de aceite antes de habilitar

- Sem JWT, a função recusa a chamada.
- JWT inválido/expirado é recusado.
- user_id, role e tenant_id forjados no payload são ignorados ou rejeitados.
- Usuário autenticado cria um tenant e exatamente um membership owner para si.
- Duas chamadas simultâneas com slug igual não criam duplicidade.
- Falha na gravação do membership reverte a criação do tenant.
- Não é possível anexar usuário a tenant preexistente por este endpoint.
- Nenhuma chave privilegiada aparece no bundle frontend, logs ou resposta.
- Auditoria identifica o ator autenticado e o tenant criado.
- Rate limit e erros genéricos são verificados.

## Gate

Esta especificação não habilita provisionamento em produção. RPC, Edge Function e testes HTTP ponta a ponta foram validados em Supabase local descartável (102/102 pgTAP e 25/25 HTTP na execução #158). Ainda faltam revisão de segurança, antiabuso, projeto Supabase dedicado, configuração real de Auth/CORS, telas de cadastro/login e testes no ambiente de homologação. Até concluir esses gates, criação de tenant e gestão de equipe permanecem indisponíveis na interface.