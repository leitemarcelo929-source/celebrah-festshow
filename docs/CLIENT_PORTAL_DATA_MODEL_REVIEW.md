# Revisão técnica — portal individual do cliente

**Estado:** análise convertida em implementação local nas migrações do portal; validação CI final pendente.  
**Branch de trabalho:** `feat/client-portal-access-sequence`  
**Objetivo:** registrar os pontos que precisam ser resolvidos antes de implementar o acesso do contratante ao evento.

## 1. Estrutura já existente

A migração `20261128150000_initial_core.sql` já contém:

- `tenants` e `memberships`: empresa e equipe interna.
- `clients`: cadastro do contratante, com vínculo composto `(tenant_id, id)`.
- `events`: evento com `client_id` e vínculo composto ao cliente da mesma empresa.
- `orders` e `order_items`: pedido, evento e itens do pacote contratado.
- `guests`: convidados vinculados ao evento por `(tenant_id, event_id)`.
- RLS habilitada nas tabelas operacionais.

Portanto, não é necessário criar outro cadastro de cliente, evento ou convidado para começar o portal. O vínculo adicional deve autorizar uma identidade Auth a acessar somente um evento específico.

## 2. Lacunas de autorização e implementação

As políticas originais continuam destinadas à equipe. Para contratantes, a branch acrescenta tabelas privadas de convite e associação individual por evento, além de funções backend-only para criar, aceitar, revogar, listar eventos e administrar convidados. O contratante não recebe membership nem acesso direto às tabelas operacionais.

## 3. Bloqueio importante: dados internos nas mesmas linhas

A tabela `events` contém `internal_notes`; a tabela `guests` contém `notes`. As permissões atuais usam o papel PostgreSQL compartilhado `authenticated` para equipe e futuro contratante.

Uma política RLS limita linhas, mas não oculta colunas de uma linha que o usuário já pode ler. Portanto, simplesmente adicionar uma política para o contratante não é suficiente para proteger essas notas.

Antes de liberar leitura direta dessas tabelas ao portal, será necessário escolher e testar uma destas abordagens:
1. separar campos internos em tabelas privadas, mantendo nas tabelas acessíveis apenas dados que o contratante pode ver; ou
2. não conceder leitura direta das tabelas operacionais ao portal e entregar dados por endpoints server-side com campos explicitamente permitidos, mantendo a equipe no fluxo administrativo já existente.

A decisão deve preservar a capacidade da equipe de trabalhar sem expor notas, pagamentos, pedidos ou outros eventos ao contratante.

## 4. Direção recomendada para o primeiro portal

- Convite de acesso guardado em schema não exposto, com hash do token, e-mail normalizado, tenant, cliente, evento, validade, criador, uso e revogação.
- Associação de acesso do usuário Auth ao evento, com chaves estrangeiras compostas para impedir mistura de empresa, cliente e evento.
- Token aleatório de alta entropia, mostrado à equipe uma única vez; nunca persistir token bruto nem registrá-lo em logs.
- Aceite e operações do portal em Edge Functions, validando sessão, e-mail, vínculo, estado do evento e limites do pacote no servidor.
- Leitura e escrita limitadas ao evento autorizado. A lista de convidados deve permitir nome, telefone e e-mail opcional; o cliente não altera RSVP nem notas internas.
- Revogação deve bloquear imediatamente as operações seguintes; convite usado, expirado ou revogado não pode ser reutilizado.
- A equipe continua com acesso administrativo por membership; o portal não cria membership nem tenant.

## 5. Dados do pacote e limite de convidados

O pedido já guarda itens e snapshots de preço/nome, mas a migração analisada não apresenta um campo formal e validado de limite de convidados enviados por pacote. Não se deve deduzir esse limite pelo nome do pacote nem confiar em um contador do navegador.

Antes da implementação, definir uma fonte de verdade versionada para a quantidade contratada (incluindo adicionais e alterações de pedido) e testar a regra no servidor. A regra comercial é quantidade de convites enviados, não número de pessoas dentro de um grupo familiar.

## 6. Testes bloqueadores antes de qualquer link real

1. Usuário sem sessão, convite ou vínculo válido não acessa o portal.
2. Convite de outro e-mail, expirado, revogado, usado ou adulterado é rejeitado.
3. Aceite repetido é idempotente e não duplica associação.
4. Cliente A não lê, cria, edita ou exclui convidados do evento B, mesmo alterando IDs.
5. Usuário do portal não lê notas internas, pedidos, pagamentos, equipe ou outros eventos.
6. Usuário do portal não altera RSVP, estado do evento, tenant, cliente ou campos internos.
7. Limite do pacote é aplicado no servidor, inclusive em chamadas simultâneas.
8. Revogação impede as operações seguintes.
9. Equipe mantém o acesso administrativo esperado.
10. Tudo é testado em Supabase local/CI, com duas empresas, dois clientes e eventos distintos.

## 7. Situação e próxima etapa segura

As migrações e Edge Functions agora existem somente na branch de desenvolvimento e são validadas em Supabase local/CI. A leitura e o CRUD do portal usam allowlists de campos e verificam a associação ativa em cada operação. A etapa comercial de limites permanece bloqueada até a definição exata de quantidades por pacote e da regra operacional de convite enviado. Nenhuma conexão remota, publicação, cobrança ou link real de cliente faz parte desta etapa.
