# Especificação — portal individual do cliente CELEBRAH

**Estado:** implementação local das etapas 1–6 aprovada no CI; etapa 7 em implementação.
**Objetivo:** permitir que a pessoa que contratou um convite administre somente a lista de convidados do evento contratado.

## Separação obrigatória

- **Painel administrativo:** acesso da equipe CELEBRAH à operação da empresa.
- **Portal do cliente:** acesso limitado do contratante a um ou mais eventos que pertencem ao pedido dele.
- **Tenant/membership:** representa usuário membro de uma empresa. Não deve ser usado automaticamente para conceder acesso de contratante a eventos.
- **Convidado/RSVP:** pessoa convidada para a festa; não recebe acesso ao portal administrativo.

## Fluxo de convite

1. Operador CELEBRAH abre o pedido/evento contratado e escolhe **Gerar acesso do cliente**.
2. Endpoint server-side confirma tenant e permissão.
3. Endpoint cria convite individual, vinculado a tenant, cliente, evento e e-mail.
4. Link é entregue uma única vez à equipe para envio manual por WhatsApp.
5. Cliente abre o link, cria/usa identidade Supabase Auth e confirma o e-mail.
6. Edge Function valida token, e-mail, expiração e vínculo ao evento.
7. Cliente entra no portal e vê somente o evento autorizado.
8. Equipe pode revogar o acesso.

## Permissões mínimas do cliente

- Consultar somente os dados básicos do próprio evento e sua lista de convidados.
- Adicionar convidado com nome e telefone (e e-mail opcional).
- Editar e excluir convidados somente daquele evento.
- Ver situação de RSVP e totais; não alterar resposta dada pelo próprio convidado.
- Não consultar notas internas, outros clientes, pedidos, pagamentos, catálogo interno, equipe, auditoria ou outros eventos.

## Regra comercial de convidados aprovada

- O pacote contratado tem preço-base para até 100 convidados cadastrados.
- Não existe limite máximo de cadastro no portal.
- Cada bloco adicional de até 100 convidados acrescenta 70% do preço-base do mesmo pacote.
- Faixas: 1–100 = 100% do preço-base; 101–200 = 170%; 201–300 = 240%; 301–400 = 310%.
- Cada registro de convidado conta uma vez. `party_size` não multiplica a contagem.
- RSVP, lembretes e reenvios não alteram a quantidade comercial.
- O portal não pode alterar preço-base, contrato, percentual ou histórico comercial.
- Aumentos de quantidade depois da contratação devem ser tratados como revisão comercial auditada; não mudar pedido pago silenciosamente.
- Preços-base ainda não foram aprovados/cadastrados; o sistema não pode inventar valores nem mostrar totais finais em reais.

## Segurança e testes obrigatórios

1. Usuário sem sessão ou sem convite válido não recebe acesso.
2. Token ausente, malformado, expirado, revogado, já usado ou associado a outro e-mail é rejeitado.
3. Repetir aceite do mesmo token não cria vínculos duplicados.
4. Cliente A não lê, cria, edita ou exclui convidados do evento B.
5. Acesso revogado deixa de funcionar nas operações seguintes.
6. RLS protege consultas diretas ao Data API.
7. Campos de RSVP e informações internas não podem ser alterados pelo cliente.
8. Cálculo de adicional ocorre no servidor, em centavos inteiros; cadastro nunca é bloqueado por quantidade.
9. Contrato preserva snapshot do preço-base e dos parâmetros comerciais aprovados.
10. Testes de duas empresas, dois clientes e dois eventos isolados.

## Fora do primeiro release do portal

- Disparo automático de WhatsApp.
- Cobranças e pagamentos online.
- Acesso compartilhado por link genérico sem autenticação.
- Edição de dados financeiros ou observações internas.
- Upload de mídia, música ou galeria.

## Critério de liberação

O portal só será liberado após criação, envio manual, aceite, confirmação de e-mail, revogação, isolamento RLS, cálculo comercial, revisão de adicionais e atualização da lista terem sido testados ponta a ponta em ambiente local. Não publicar nem anunciar antes disso.
