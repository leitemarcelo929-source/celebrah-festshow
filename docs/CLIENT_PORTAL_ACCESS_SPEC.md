# Especificação — portal individual do cliente CELEBRAH

**Estado:** implementação local parcial das etapas 1–6; validação CI pendente e sem liberação para clientes.
**Objetivo:** permitir que a pessoa que contratou um convite administre somente a lista de convidados do evento contratado.

## Separação obrigatória

- **Painel administrativo:** acesso da equipe CELEBRAH à operação da empresa.
- **Portal do cliente:** acesso limitado do contratante a um ou mais eventos que pertencem ao pedido dele.
- **Tenant/membership:** representa usuário membro de uma empresa. Não deve ser usado automaticamente para conceder acesso de contratante a eventos.
- **Convidado/RSVP:** pessoa convidada para a festa; não recebe acesso ao portal administrativo.

O cadastro genérico da pasta `admin/` é apenas um esqueleto de Auth interno. Não é o link de cadastro do cliente e não deve ser enviado a contratantes.

## Fluxo de convite proposto

1. Um operador CELEBRAH abre o pedido/evento contratado e escolhe **Gerar acesso do cliente**.
2. Um endpoint server-side confirma que o operador pertence ao tenant e tem permissão para convidar.
3. O endpoint cria convite individual, vinculado a `tenant_id`, `client_id`, `event_id` e e-mail do contratante. Gera um token aleatório de alta entropia; armazena somente o hash, validade, data de criação, criador e estado de uso.
4. O endpoint devolve o link uma única vez para a equipe copiar e enviar manualmente por WhatsApp. Não é necessário contratar disparo automático.
5. O cliente abre o link, cria/usa sua identidade Supabase Auth com CAPTCHA nativo e confirma o e-mail quando o ambiente exigir.
6. Após autenticação, uma Edge Function valida o token, e-mail, expiração, estado de uso e vínculo ao evento. Só então cria a autorização do cliente para aquele evento e marca o convite como utilizado.
7. O cliente entra no portal e vê apenas o evento autorizado. Um mesmo cliente pode receber convites separados para eventos diferentes.
8. A equipe pode revogar o acesso; convites expirados ou usados não podem ser reutilizados.

## Modelo implementado em migrações locais

As migrations `20261210000000_client_portal_access_foundation.sql`, `20261210010000_client_portal_invite_scope_integrity.sql` e `20261210015000_client_portal_invite_functions.sql` implementam:

- Tabela privada de convites com hash SHA-256, tenant, cliente, evento, e-mail normalizado, expiração, uso, revogação e criador.
- Tabela privada de acesso do usuário Auth ao evento, com chaves estrangeiras compostas e índice único parcial para uma associação ativa.
- Token bruto gerado com Web Crypto e devolvido uma única vez à equipe; não é persistido nem registrado em logs.
- Reemissão invalida convite pendente anterior e atualiza a associação existente sem duplicar acesso.
- Funções backend-only de criação, aceite e revogação, com rate limit técnico e auditoria sem dados pessoais.

As migrations seguintes implementam leitura do evento e CRUD de convidados por funções backend-only, sem conceder acesso direto do contratante às tabelas operacionais. Tudo permanece em desenvolvimento local/CI.

## Permissões mínimas do cliente

- Consultar somente os dados básicos do próprio evento e sua lista de convidados.
- Adicionar convidado com nome e telefone (e e-mail opcional).
- Editar e excluir convidados somente daquele evento, respeitando limites do pacote contratado.
- Ver situação de RSVP e totais; não alterar resposta dada pelo próprio convidado.
- Não consultar notas internas, outros clientes, pedidos, pagamentos, catálogo interno, equipe, auditoria ou outros eventos.
- Não acessar rotas nem tabelas do painel administrativo.

## Segurança e testes obrigatórios

1. Usuário sem sessão ou sem convite válido não recebe acesso.
2. Token ausente, malformado, expirado, revogado, já usado ou associado a outro e-mail é rejeitado.
3. Repetir aceite do mesmo token não cria vínculos duplicados.
4. Cliente A não lê, cria, edita ou exclui convidados do evento B, mesmo alterando IDs no navegador.
5. Acesso revogado deixa de funcionar nas operações seguintes.
6. RLS protege consultas diretas ao Data API; não depender apenas de esconder telas.
7. Campos de RSVP e informações internas não podem ser alterados pelo cliente.
8. Limites de quantidade por pacote são verificados no servidor, nunca confiados ao contador do navegador.
9. Testes de duas empresas, dois clientes e dois eventos isolados.
10. Fluxos de Auth CAPTCHA e token do convite são separados; o token de convite não substitui CAPTCHA e vice-versa.

## Fora do primeiro release do portal

- Disparo automático de WhatsApp.
- Cobranças, pagamentos e alteração de pacote.
- Acesso compartilhado por link genérico sem autenticação.
- Edição de dados financeiros ou observações internas.
- Upload de mídia, música ou galeria.

## Critério de liberação

O link de cliente só será apresentado no painel quando criação, envio manual, aceite, confirmação de e-mail, revogação, isolamento RLS, limites do pacote e atualização da lista tiverem sido testados ponta a ponta em ambiente local. Não publicar nem anunciar antes disso.
