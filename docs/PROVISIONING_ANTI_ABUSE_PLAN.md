# Plano antiabuso — cadastro e provisionamento CELEBRAH

**Estado:** Turnstile validado no CI; rate limiting por usuário implementado na branch e aguardando validação automatizada. Proteção por IP permanece pendente. Nada foi implantado ou habilitado em produção.  
**Escopo:** proteger cadastro e criação da primeira empresa antes de abrir o acesso público.

## Por que precisamos de camadas

A validação JWT e as permissões do banco protegem a operação, mas não limitam a frequência de chamadas legítimas feitas por uma conta válida. Os limites de chamadas entre Edge Functions da plataforma Supabase não são um limitador de tráfego de entrada para este endpoint.

## Estratégia e estado de implementação

1. **Supabase Auth:** manter confirmação de e-mail obrigatória antes de liberar o fluxo de criação da empresa; revisar e configurar os limites nativos de Auth no projeto CELEBRAH dedicado.
2. **Desafio anti-bot — IMPLEMENTADO na branch:** a Edge Function exige `turnstile_token` no corpo, valida o token no Siteverify do Cloudflare no servidor, aplica timeout de 5 segundos e falha fechada (503) se o segredo estiver ausente, o serviço indisponível ou houver erro de rede. Token inválido/reutilizado retorna 403. O hostname pode ser restringido por `TURNSTILE_EXPECTED_HOSTNAME`. O segredo fica somente no ambiente server-side. O CI usa exclusivamente a chave oficial de teste do Cloudflare; nunca usar chave de teste em produção. A interface ainda não foi conectada ao widget.
3. **Rate limiting por usuário — IMPLEMENTADO NA BRANCH, aguardando CI:** contador fixo e atômico no PostgreSQL, em schema privado, com lock transacional por usuário. Limite inicial provisório: 5 tentativas por usuário a cada 15 minutos. O RPC fica acessível somente a `service_role`; a tabela não concede leitura direta a nenhuma role de API. A Edge Function aplica o limite após validar JWT e e-mail confirmado, antes de chamar o Turnstile, retorna HTTP 429 e `Retry-After`, e falha fechada com 503 se o limitador estiver indisponível. Nenhum fornecedor externo ou custo adicional é necessário para esta camada.
4. **Rate limiting por IP — PENDENTE / BLOQUEIO DE LANÇAMENTO:** não confiar em `X-Forwarded-For`, `CF-Connecting-IP` ou cabeçalho enviado pelo navegador sem contrato de confiança comprovado no caminho de rede do projeto. A documentação oficial de encaminhamento de IP do Supabase trata do Auth e exige secret API key e configuração explícita; ela não estabelece, por si só, um cabeçalho confiável para esta Edge Function. Definir e testar a origem de IP confiável quando houver um projeto CELEBRAH dedicado ou proxy controlado. Até lá, não afirmar que a proteção por IP existe.
5. **Respostas:** retornar HTTP 429 quando o limite for excedido, incluir `Retry-After` e não revelar se uma conta/empresa existe.
6. **Falha segura:** se o limitador do banco ou a validação Turnstile estiver indisponível, não permitir criação de empresa. Registrar somente metadados mínimos para diagnóstico, sem tokens, chaves ou corpo completo.
7. **Privacidade:** o contador armazena somente o UUID do usuário autenticado, início da janela, quantidade e atualização; não armazena IP, e-mail, token ou corpo da requisição. A linha é removida automaticamente quando o usuário Auth é excluído. Logs devem permanecer mínimos.

## Parâmetros que ainda precisam ser definidos

- Confirmar o limite provisório de 5 tentativas por 15 minutos durante o piloto e ajustar somente com dados de uso.
- Limite por IP e janela de tempo, considerando redes compartilhadas (famílias, empresas e operadoras), após definir fonte confiável.
- Política de bloqueio temporário e mensagens para usuários legítimos.
- Segredo Turnstile no ambiente Supabase dedicado; nenhum segredo de Redis é necessário para o contador PostgreSQL.

Os números finais devem ser escolhidos antes do lançamento, com base no volume esperado e em testes para evitar bloquear usuários legítimos.

## Critérios de aceite antes de produção

- Testes automatizados para limite por usuário, limite por IP, janela expirada, concorrência e indisponibilidade dos serviços externos.
- [x] Testes HTTP ponta a ponta com JWT válido/inválido, e-mail não confirmado e Turnstile ausente/inválido.
- [ ] CI deve comprovar limite por usuário, janela expirada, concorrência HTTP e resposta 429 com Retry-After.
- [ ] Teste de falha do RPC/indisponibilidade do banco deve confirmar fail-closed (503).
- [ ] Limite por IP com fonte confiável permanece obrigatório antes de cadastro público.
- Nenhum segredo no frontend ou no Git.
- Projeto Supabase exclusivo CELEBRAH, CORS com domínio final e configuração de Auth revisada.
- Revisão dos logs e dos mecanismos de recuperação para falso positivo.

## Referências oficiais

- Supabase — [Rate Limiting Edge Functions](https://supabase.com/docs/guides/functions/examples/rate-limiting)
- Supabase — [Forward end-user IP addresses](https://supabase.com/docs/guides/auth/rate-limits/ip-forwarding)
- Supabase — [Cloudflare Turnstile](https://supabase.com/docs/guides/functions/examples/cloudflare-turnstile)
- Cloudflare — [Validação server-side](https://developers.cloudflare.com/turnstile/get-started/server-side-validation/)
- Cloudflare — [Chaves de teste](https://developers.cloudflare.com/turnstile/troubleshooting/testing/)
- Supabase — [Securing Edge Functions](https://supabase.com/docs/guides/functions/auth)
- Supabase — [Edge Functions limits](https://supabase.com/docs/guides/functions/limits)
