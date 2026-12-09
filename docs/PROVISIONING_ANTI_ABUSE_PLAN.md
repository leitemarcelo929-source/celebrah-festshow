# Plano antiabuso — cadastro e provisionamento CELEBRAH

**Estado:** Turnstile, rate limiting por usuário e teste automatizado de fail-closed validados no CI até a execução #196. Proteção por IP permanece pendente e é bloqueio para cadastro público. CAPTCHA nativo do Supabase Auth e interface de cadastro ainda não foram integrados. Nada foi implantado ou habilitado em produção.  
**Escopo:** proteger cadastro e criação da primeira empresa antes de abrir o acesso público.

## Por que precisamos de camadas

A validação JWT e as permissões do banco protegem a operação, mas não limitam a frequência de chamadas legítimas feitas por uma conta válida. Os limites de chamadas entre Edge Functions da plataforma Supabase não são um limitador de tráfego de entrada para este endpoint.

## Estratégia e estado de implementação

1. **Supabase Auth:** manter confirmação de e-mail obrigatória. A documentação atual informa limite nativo padrão de **30 solicitações por IP a cada 5 minutos** para signup/signin/recovery/resend/magic link/OTP, com rajadas de até 30; esse limite protege os endpoints de Auth, não substitui o limite do endpoint de provisionamento. Revisar e configurar os limites nativos no projeto CELEBRAH dedicado.
2. **CAPTCHA no próprio Auth — PENDENTE:** além do Turnstile validado pela Edge Function de provisionamento, ativar a proteção CAPTCHA nativa do Supabase Auth para signup/signin/recovery e enviar `captchaToken` em `supabase.auth.signUp`. A documentação oficial confirma suporte a Cloudflare Turnstile e hCaptcha. Isso protege a criação de contas, que acontece antes da chamada `provision-tenant`.
3. **Desafio anti-bot no provisionamento — IMPLEMENTADO na branch:** a Edge Function exige `turnstile_token` no corpo, valida o token no Siteverify do Cloudflare no servidor, aplica timeout de 5 segundos e falha fechada (503) se o segredo estiver ausente, o serviço indisponível ou houver erro de rede. Token inválido/reutilizado retorna 403. O hostname pode ser restringido por `TURNSTILE_EXPECTED_HOSTNAME`. O segredo fica somente no ambiente server-side. O CI usa exclusivamente a chave oficial de teste do Cloudflare; nunca usar chave de teste em produção. A interface ainda não foi conectada ao widget.
4. **Rate limiting por usuário — IMPLEMENTADO NA BRANCH E VALIDADO NO CI:** contador fixo e atômico no PostgreSQL, em schema privado, com lock transacional por usuário. Limite inicial provisório: 5 tentativas por usuário a cada 15 minutos. O RPC fica acessível somente a `service_role`; a tabela não concede leitura direta a nenhuma role de API. A Edge Function aplica o limite após validar JWT e e-mail confirmado, antes de chamar o Turnstile, retorna HTTP 429 e `Retry-After`, e falha fechada com 503 se o limitador estiver indisponível. Nenhum fornecedor externo ou custo adicional é necessário para esta camada.
5. **Rate limiting por IP no endpoint — PENDENTE / BLOQUEIO DE LANÇAMENTO:** não confiar em `X-Forwarded-For`, `CF-Connecting-IP` ou cabeçalho enviado pelo navegador sem contrato de confiança comprovado no caminho de rede do projeto. A documentação oficial de encaminhamento de IP do Supabase trata do Auth e exige secret API key e configuração explícita; ela não estabelece, por si só, um cabeçalho confiável para esta Edge Function. Definir e testar a origem de IP confiável quando houver um projeto CELEBRAH dedicado ou proxy controlado. Até lá, não afirmar que a proteção por IP existe.
6. **Respostas:** retornar HTTP 429 quando o limite for excedido, incluir `Retry-After` e não revelar se uma conta/empresa existe.
7. **Falha segura:** se o limitador do banco ou a validação Turnstile estiver indisponível, não permitir criação de empresa. Registrar somente metadados mínimos para diagnóstico, sem tokens, chaves ou corpo completo.
8. **Privacidade:** o contador armazena somente o UUID do usuário autenticado, início da janela, quantidade e atualização; não armazena IP, e-mail, token ou corpo da requisição. A linha é removida automaticamente quando o usuário Auth é excluído. Logs devem permanecer mínimos.

## Parâmetros que ainda precisam ser definidos

- Confirmar o limite provisório de 5 tentativas por 15 minutos durante o piloto e ajustar somente com dados de uso.
- Limite por IP e janela de tempo, considerando redes compartilhadas (famílias, empresas e operadoras), após definir fonte confiável.
- Política de bloqueio temporário e mensagens para usuários legítimos.
- Segredo Turnstile no ambiente Supabase dedicado; nenhum segredo de Redis é necessário para o contador PostgreSQL.

Os números finais devem ser escolhidos antes do lançamento, com base no volume esperado e em testes para evitar bloquear usuários legítimos.

## Evidências de CI

- Execução #196: [workflow concluído com sucesso](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48421975242). Sete suítes pgTAP: **120/120**; provisionamento HTTP: **27/27**; rate limit concorrente: **4/4**; fail-closed do RPC: **1/1**; token Turnstile inválido: HTTP 403.
- Execução #194: [workflow concluído com sucesso](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48421313672), com 120/120 pgTAP, 27/27 HTTP, 4/4 rate limit e 1/1 fail-closed.
- Execução #185: [workflow concluído com sucesso](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48323531315).
- Type-check da Edge Function e dos dois harnesses E2E: aprovado.
- Sete suítes pgTAP: **120/120 testes aprovados**, incluindo a nova suíte de rate limit.
- Provisionamento HTTP: **26/26 verificações aprovadas**.
- Rate limit concorrente: **4/4 verificações aprovadas**; oito chamadas simultâneas resultaram em cinco permitidas e três bloqueadas, com `Retry-After` positivo nas respostas 429.
- Turnstile: token inválido rejeitado com HTTP 403.
- A execução usa Supabase local descartável e chaves oficiais de teste Cloudflare. Não valida configuração remota nem produção.

## Critérios de aceite antes de produção

- [x] Testes HTTP ponta a ponta com JWT válido/inválido, e-mail não confirmado e Turnstile ausente/inválido.
- [x] CI comprova as sete suítes pgTAP (120/120), provisionamento HTTP (26/26) e rate limit concorrente (4/4), incluindo HTTP 429 e `Retry-After`.
- [x] Teste E2E de indisponibilidade do RPC: revoga temporariamente EXECUTE apenas no Supabase local descartável, confirma HTTP 503 e restaura a permissão inclusive em caso de falha. CI #190 aprovado; resultado explícito 1/1.
- [ ] Limite por IP com fonte confiável permanece obrigatório antes de cadastro público.
- Nenhum segredo no frontend ou no Git.
- Projeto Supabase exclusivo CELEBRAH, CAPTCHA nativo do Auth ativo, limites de Auth revisados, CORS com domínio final e configuração de Auth revisada.
- Revisão dos logs e dos mecanismos de recuperação para falso positivo.

## Ponto de verificação adicional — CORS local

As execuções #190, #192, #193 e #194 mostraram que o caminho local passa pelo Kong 2.8.1, que responde ao preflight e sobrescreve o cabeçalho `Access-Control-Allow-Origin` com `*`. Isso não comprova a configuração CORS do ambiente hospedado nem permite validar a resposta CORS produzida diretamente pelo runtime da Edge Function.

O harness foi corrigido para enviar um preflight realista de navegador (`Origin`, `Access-Control-Request-Method` e `Access-Control-Request-Headers`). O E2E verifica que o gateway local responde 200 e inclui o cabeçalho CORS, mas **não afirma que o curinga seja a política desejada**. Separadamente, o POST com origem não permitida continua retornando HTTP 403 pela validação explícita da Edge Function, e o POST permitido completa o provisionamento.

**Estado:** bloqueio HTTP por origem não permitida validado localmente; cabeçalho CORS exato no runtime hospedado ainda não validado. Não flexibilizar a validação de origem nem tratar CORS como substituto de autenticação/autorização. A confirmação final depende de ambiente CELEBRAH dedicado e autorização expressa para configuração/teste hospedado.

## Investigação de IP confiável — 09/12/2026

A documentação pública consultada não estabelece um contrato de confiança para o cabeçalho de IP recebido diretamente por uma Edge Function hospedada. A referência de observabilidade lista `cf-connecting-ip` entre os cabeçalhos capturados pelo API Gateway, mas a lista de cabeçalhos registrados não comprova que um valor enviado pelo cliente seja sempre removido/sobrescrito antes de chegar ao runtime. A documentação de encaminhamento `Sb-Forwarded-For` é específica do Supabase Auth e não autoriza reutilizar esse mecanismo no endpoint de Edge Functions.

**Decisão de segurança:** não usar `X-Forwarded-For`, `X-Real-IP`, `CF-Connecting-IP` nem `Sb-Forwarded-For` para contabilização por IP neste momento. Não criar fallback para cabeçalho alternativo. Manter o gate de IP aberto até existir confirmação técnica aplicável ao caminho hospedado escolhido e teste controlado que demonstre resistência a cabeçalhos forjados. Qualquer teste em endpoint hospedado exige projeto CELEBRAH dedicado e autorização expressa; não fazer deploy ou probe em produção como parte desta etapa.

A existência de discussões da comunidade sugerindo `cf-connecting-ip` não substitui garantia oficial do provedor. A decisão conservadora é manter a limitação por usuário + Turnstile e não declarar proteção por IP pronta.

## Referências oficiais

- Supabase — [Rate Limiting Edge Functions](https://supabase.com/docs/guides/functions/examples/rate-limiting)
- Supabase — [Auth rate limits](https://supabase.com/docs/guides/auth/rate-limits)
- Supabase — [Enable CAPTCHA Protection](https://supabase.com/docs/guides/auth/auth-captcha)
- Supabase — [Forward end-user IP addresses](https://supabase.com/docs/guides/auth/rate-limits/ip-forwarding)
- Supabase — [Log sources and fields](https://supabase.com/docs/guides/observability/log-field-reference) (lista cabeçalhos capturados; não define garantia de autenticidade no runtime)
- Supabase — [Cloudflare Turnstile](https://supabase.com/docs/guides/functions/examples/cloudflare-turnstile)
- Cloudflare — [Validação server-side](https://developers.cloudflare.com/turnstile/get-started/server-side-validation/)
- Cloudflare — [Chaves de teste](https://developers.cloudflare.com/turnstile/troubleshooting/testing/)
- Supabase — [Securing Edge Functions](https://supabase.com/docs/guides/functions/auth)
- Supabase — [Edge Functions limits](https://supabase.com/docs/guides/functions/limits)


## Nota técnica sobre IP confiável

A documentação atual do Supabase sobre `Sb-Forwarded-For` descreve encaminhamento para **Supabase Auth**, exige habilitação explícita e uma secret API key usada por um servidor/proxy; não autoriza colocar essa chave no navegador nem comprova que `CF-Connecting-IP` recebido pela Edge Function seja imutável/confiável. A documentação do Supabase também alerta que um proxy Cloudflare externo pode mascarar o IP real sem encaminhamento confiável. Portanto, manter a proteção por IP como gate até existir um proxy/servidor controlado e um teste que prove que o cliente não consegue forjar o IP usado no contador.


## Execução #194 — 09/12/2026

- [Workflow #194 concluído com sucesso](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48421313672), no commit `69597147fa792c5d16a901fcb1954412e4c004bd`.
- Type-check da Edge Function e dos três harnesses: aprovado.
- Migrações locais: aprovadas.
- Sete suítes pgTAP: **120/120**.
- Provisionamento HTTP: **27/27**; preflight realista 200, cabeçalho CORS presente, POST de origem não permitida 403, cadastro válido 201, duplicidade 409 e demais cenários de validação aprovados.
- Rate limit concorrente: **4/4**; oito chamadas simultâneas, cinco permitidas e três bloqueadas com Retry-After.
- Fail-closed do RPC: **1/1**, indisponibilidade retorna HTTP 503.
- Turnstile inválido: rejeitado com HTTP 403.
- Resultado: sucesso no ambiente local descartável. Não é validação de produção ou de CORS hospedado.


## Separação entre CAPTCHA do Auth e Turnstile do provisionamento

A proteção CAPTCHA nativa do Supabase Auth é uma etapa independente do Turnstile validado pela Edge Function `provision-tenant`.

- **Cadastro/login/recuperação de senha:** habilitar CAPTCHA em Auth > Settings > Bot and Abuse Protection e informar a secret key do provedor. O frontend precisa renderizar o widget e enviar o token em `options.captchaToken` na chamada `supabase.auth.signUp` (e nos outros fluxos protegidos que forem usados).
- **Criação da empresa:** depois da autenticação, a Edge Function `provision-tenant` continua exigindo seu próprio `turnstile_token` e valida-o no Cloudflare Siteverify no servidor.
- Não reutilizar nem presumir que o token de um desafio sirva para os dois fluxos. Cada chamada protegida deve obter o token válido exigido pelo respectivo serviço.
- O segredo do provedor fica no Supabase Auth e/ou no ambiente server-side conforme a integração; a Sitekey pública pode estar no frontend. Nunca colocar secret key ou service-role key no navegador.
- A documentação oficial do Supabase descreve os provedores hCaptcha e Cloudflare Turnstile e demonstra o envio de `options: { captchaToken }` no `signUp`: https://supabase.com/docs/guides/auth/auth-captcha.

**Estado CELEBRAH:** CAPTCHA nativo do Auth ainda não foi ativado nem testado porque não existe projeto Supabase exclusivo CELEBRAH autorizado. A interface de cadastro também não está no repositório atual; o `index.html` institucional não deve ser transformado em formulário de cadastro. Não consumir créditos Lovable nem criar projeto/serviço pago para contornar essa ausência.

**Próxima etapa segura:** quando a interface real de cadastro estiver disponível no código e houver um ambiente local de teste, implementar o widget e o envio do `captchaToken`, cobrir signup com token ausente/inválido/válido em CI e só então preparar a configuração do projeto dedicado mediante autorização expressa.
