# Plano de testes HTTP — provisionamento de empresa

**Estado:** especificação; ainda não executada nem integrada ao CI.  
**Escopo:** validar a Edge Function `provision-tenant` através do gateway local do Supabase, sem projeto remoto.

## Pré-condições do ambiente de teste

- Supabase local iniciado com as migrações aplicadas.
- Edge Function servida localmente com as variáveis obtidas do próprio ambiente local.
- Usuário de teste criado no Auth local e e-mail confirmado apenas no ambiente descartável.
- Token de acesso obtido pelo endpoint local de login; nunca fabricar JWT nem usar token pessoal.
- Chaves locais mantidas em variáveis de ambiente/arquivo temporário ignorado pelo Git e removido ao final.
- O servidor de função deve encerrar mesmo se qualquer asserção falhar.

## Matriz mínima

| Caso | Requisição | Resultado esperado |
|---|---|---|
| OPTIONS | Preflight com Origin permitido | 200, métodos e cabeçalhos CORS esperados |
| Origem não permitida | OPTIONS/POST com Origin diferente de ALLOWED_ORIGIN | 403 |
| E-mail não confirmado | POST com JWT de usuário ainda não confirmado | 403, sem criação de tenant |
| Método incorreto | GET | 405 |
| Sem Authorization | POST sem Bearer | 401 |
| Token inválido | POST com Bearer inválido | 401 |
| JSON malformado | POST autenticado com corpo inválido | 400 |
| Corpo não-objeto | POST autenticado com array ou null | 400 |
| Nome ausente | POST autenticado sem name | 400 |
| Nome/slug inválidos | POST autenticado com campos fora das regras | 400 |
| Corpo excessivo | POST com mais de 4096 caracteres | 413 |
| Cadastro válido | POST autenticado com name e slug inéditos | 201 e role owner |
| Slug duplicado | Novo POST autenticado com slug já usado | 409, sem segundo tenant |
| Identidade forjada | Corpo inclui user_id/role/tenant_id de outro usuário | identidade ignorada; membership somente para o usuário do JWT |

## Verificações de persistência

Após o cadastro válido, consultar o banco local e confirmar:
- exatamente um tenant com o slug de teste;
- exatamente um membership para o ID obtido do JWT, com papel `owner`;
- exatamente um registro de auditoria do provisionamento.

Após os casos de erro, confirmar que não houve inserções parciais. Para o teste de identidade forjada, criar um segundo usuário de teste e confirmar que ele não recebeu membership.

## Critérios de segurança

- Não imprimir Authorization, access tokens, chaves Supabase ou corpos que possam conter credenciais nos logs.
- Não usar credenciais ou endpoints de projeto remoto.
- Não desabilitar a validação JWT do gateway para “fazer o teste passar”.
- Não considerar CORS como mecanismo de autenticação.
- A Edge Function também deve rejeitar Origin diferente de `ALLOWED_ORIGIN` e exigir `email_confirmed_at` no usuário validado.
- O teste não substitui rate limiting distribuído nem desafio anti-bot; esses continuam sendo gates separados.
- O CI só deve passar quando todos os casos e verificações de persistência forem assertados automaticamente.

## Próxima implementação

Criar um harness isolado que inicie a função no gateway local, prepare usuários descartáveis via Auth Admin local, faça as chamadas HTTP e valide o banco. Antes de integrar, confirmar o formato real de saída de `supabase status` e o comportamento da versão de CLI fixada no workflow, evitando depender de parsing frágil ou expor segredos em logs.
