# Testes HTTP — provisionamento de empresa

**Estado:** harness implementado e integrado ao GitHub Actions; primeira execução automatizada pendente.  
**Escopo:** validar a Edge Function `provision-tenant` através do gateway local do Supabase, sem projeto remoto.

## Execução automatizada

O arquivo `scripts/provisioning-http-e2e.ts` prepara usuários descartáveis pelo Auth Admin local, obtém tokens de usuários confirmados por login real e assina um JWT efêmero com o segredo do Supabase local para simular um usuário ainda não confirmado. Chama o endpoint HTTP e consulta as tabelas locais para validar persistência. O segredo JWT é usado somente no ambiente descartável de CI e não é registrado no repositório nem nos logs.

O workflow:
1. inicia Supabase local descartável e aplica as migrations;
2. inicia a Edge Function com `supabase functions serve --env-file`, mantendo `verify_jwt = true`;
3. obtém URL e chaves exclusivamente de `supabase status -o env`;
4. grava as variáveis da função em arquivo temporário com permissão restrita e o remove ao encerrar; o segredo JWT local é disponibilizado ao harness apenas para o caso de teste de e-mail não confirmado;
5. executa o harness e guarda o relatório como artefato;
6. encerra o processo da função e o stack local mesmo em caso de falha.

A validação usa somente usuários e chaves locais de CI. Não usar credenciais pessoais ou projeto remoto.

## Matriz coberta pelo harness

| Caso | Resultado esperado |
|---|---|
| OPTIONS com origem permitida | 200 (preflight tratado pelo gateway local) |
| POST com origem não permitida | 403 pela Edge Function |
| E-mail não confirmado | 403 |
| GET com JWT válido | 405 |
| POST sem Authorization | 401 |
| Token inválido | 401 |
| JSON malformado | 400 |
| Corpo array ou null | 400 |
| Nome ausente | 400 |
| Slug inválido | 400 |
| Corpo acima de 4096 caracteres | 413 |
| Cadastro válido | 201 e papel owner |
| Slug duplicado | 409 |
| Campos forjados user_id/role/tenant_id | ignorados; identidade vem do JWT |

## Verificações de persistência

- Confirma que o tenant válido foi gravado uma única vez.
- Confirma que existe exatamente um evento de auditoria para o tenant e usuário.
- No caso de identidade forjada, confirma que o único membership pertence ao usuário do JWT e tem papel owner.
- Confirma que o usuário indicado no corpo não recebe membership.

## Critérios de segurança

- Não imprimir Authorization, access tokens, chaves Supabase ou corpos que possam conter credenciais nos logs.
- Não usar credenciais ou endpoints de projeto remoto.
- Não desabilitar a validação JWT do gateway.
- O gateway local pode responder OPTIONS antes da Edge Function; a rejeição da origem na operação efetiva POST é validada separadamente.
- Não considerar CORS como mecanismo de autenticação.
- O teste não substitui rate limiting distribuído nem desafio anti-bot; esses continuam sendo gates separados.
- A integração só será considerada validada após uma execução CI verde do novo passo HTTP E2E. Type-check e pgTAP isoladamente não comprovam o comportamento HTTP.

## Limites conhecidos

O ambiente local é descartável. A aprovação do harness não configura Auth remoto, domínio de produção, Turnstile, rate limiting ou telas de cadastro/login. Nenhum desses itens deve ser anunciado como pronto.
