# Plano antiabuso — cadastro e provisionamento CELEBRAH

**Estado:** Turnstile implementado na Edge Function e coberto por testes HTTP locais/CI; rate limiting distribuído ainda não implementado. Nada foi implantado ou habilitado em produção.  
**Escopo:** proteger cadastro e criação da primeira empresa antes de abrir o acesso público.

## Por que precisamos de camadas

A validação JWT e as permissões do banco protegem a operação, mas não limitam a frequência de chamadas legítimas feitas por uma conta válida. Os limites de chamadas entre Edge Functions da plataforma Supabase não são um limitador de tráfego de entrada para este endpoint.

## Estratégia proposta

1. **Supabase Auth:** manter confirmação de e-mail obrigatória antes de liberar o fluxo de criação da empresa; revisar e configurar os limites nativos de Auth no projeto CELEBRAH dedicado.
2. **Desafio anti-bot — IMPLEMENTADO na branch:** a Edge Function exige `turnstile_token` no corpo, valida o token no Siteverify do Cloudflare no servidor, aplica timeout de 5 segundos e falha fechada (503) se o segredo estiver ausente, o serviço indisponível ou houver erro de rede. Token inválido/reutilizado retorna 403. O hostname pode ser restringido por `TURNSTILE_EXPECTED_HOSTNAME`. O segredo fica somente no ambiente server-side. O CI usa exclusivamente a chave oficial de teste do Cloudflare; nunca usar chave de teste em produção. A interface ainda não foi conectada ao widget.
3. **Rate limiting distribuído — PENDENTE:** opção inicial documentada: Upstash Redis (REST), com chaves independentes por usuário autenticado e por IP de origem confiável/normalizado. Antes de escolher o fornecedor, confirmar que o uso permanecerá no plano gratuito e que os limites atendem ao piloto. A operação deve ser atômica e compartilhada entre instâncias; não usar variável em memória nem tabela sem controle de concorrência como única barreira.
4. **Respostas:** retornar HTTP 429 quando o limite for excedido, incluir Retry-After quando aplicável e não revelar se uma conta/empresa existe.
5. **Falha segura:** se o serviço de rate limiting ou a validação Turnstile estiver indisponível, não permitir criação de empresa. Registrar somente metadados mínimos para diagnóstico, sem tokens, chaves ou corpo completo.
6. **Privacidade:** definir retenção curta para contadores e logs; não persistir IP bruto por mais tempo que o necessário. Documentar a finalidade e o prazo antes de ativar.

## Parâmetros que ainda precisam ser definidos

- Limite por usuário e janela de tempo.
- Limite por IP e janela de tempo, considerando redes compartilhadas (famílias, empresas e operadoras).
- Política de bloqueio temporário e mensagens para usuários legítimos.
- Chaves/contas de Upstash e Turnstile e seus respectivos segredos no ambiente Supabase.

Os números finais devem ser escolhidos antes do lançamento, com base no volume esperado e em testes para evitar bloquear usuários legítimos.

## Critérios de aceite antes de produção

- Testes automatizados para limite por usuário, limite por IP, janela expirada, concorrência e indisponibilidade dos serviços externos.
- [x] Testes HTTP ponta a ponta com JWT válido/inválido, e-mail não confirmado e Turnstile ausente/inválido.
- [ ] Testes de excesso de chamadas, janela expirada, concorrência e indisponibilidade do rate limiter.
- Nenhum segredo no frontend ou no Git.
- Projeto Supabase exclusivo CELEBRAH, CORS com domínio final e configuração de Auth revisada.
- Revisão dos logs e dos mecanismos de recuperação para falso positivo.

## Referências oficiais

- Supabase — [Rate Limiting Edge Functions](https://supabase.com/docs/guides/functions/examples/rate-limiting)
- Supabase — [Cloudflare Turnstile](https://supabase.com/docs/guides/functions/examples/cloudflare-turnstile)
- Cloudflare — [Validação server-side](https://developers.cloudflare.com/turnstile/get-started/server-side-validation/)
- Cloudflare — [Chaves de teste](https://developers.cloudflare.com/turnstile/troubleshooting/testing/)
- Supabase — [Securing Edge Functions](https://supabase.com/docs/guides/functions/auth)
- Supabase — [Edge Functions limits](https://supabase.com/docs/guides/functions/limits)
