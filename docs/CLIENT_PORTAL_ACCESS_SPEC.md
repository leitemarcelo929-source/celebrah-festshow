# Especificação — portal individual do cliente CELEBRAH

**Estado:** etapas 1–7 implementadas na branch e aprovadas no CI 48969437296 em 12/12/2026. Homologação operacional e preços-base comerciais ainda pendentes.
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
- Adicionar convidado com nome e telefone (e e-mail opcional), respeitando o limite contratado.
- Editar e excluir convidados somente daquele evento.
- Ver situação de RSVP e totais; não alterar resposta dada pelo próprio convidado.
- Não consultar notas internas, outros clientes, pedidos, pagamentos, catálogo interno, equipe, auditoria ou outros eventos.
- Não alterar limite, contrato, preço, desconto ou status de adicionais.

## Regra comercial de convidados aprovada

- O pacote inicial inclui **150 convidados cadastrados**.
- Ao atingir 150, o cadastro do convidado 151 fica bloqueado até a equipe registrar e ativar um adicional contratado.
- Opções adicionais: **20, 50 ou 100 convidados**. Cada adicional aumenta o limite pelo número adquirido; contratações posteriores são cumulativas.
- Preço do adicional de 20: (preço-base do pacote ÷ 100) × 20, sem desconto.
- Preço do adicional de 50: (preço-base ÷ 100) × 50, com 15% de desconto.
- Preço do adicional de 100: (preço-base ÷ 100) × 100, com 30% de desconto.
- O preço-base fica congelado no pedido; snapshots de adicionais preservam quantidade, desconto, preço calculado e limite resultante.
- Cada registro ativo conta uma vez; `party_size` não multiplica a contagem.
- RSVP, lembretes e reenvios não alteram a quantidade comercial.
- Exclusão libera vaga, mas não apaga auditoria/histórico de contratação.
- O limite é validado no servidor de forma concorrente-segura. O cliente não pode elevar seu próprio limite.
- Os preços-base ainda não foram aprovados/cadastrados; não apresentar total real nem ativar cobrança.

A especificação técnica detalhada está em `docs/INVITATION_SEND_ENTITLEMENT_SPEC.md`.

## Segurança e testes obrigatórios

1. Usuário sem sessão ou sem convite válido não recebe acesso.
2. Token ausente, malformado, expirado, revogado, já usado ou associado a outro e-mail é rejeitado.
3. Repetir aceite do mesmo token não cria vínculos duplicados.
4. Cliente A não lê, cria, edita ou exclui convidados do evento B.
5. Acesso revogado deixa de funcionar nas operações seguintes.
6. RLS protege consultas diretas ao Data API.
7. Campos de RSVP e informações internas não podem ser alterados pelo cliente.
8. O servidor permite exatamente 150 convidados iniciais e bloqueia o 151º sem adicional ativo.
9. Adicionais ativos de 20/50/100 aumentam o limite de forma cumulativa e auditável.
10. Cálculo usa centavos inteiros, com arredondamento definido; snapshots antigos não mudam.
11. Duas inserções concorrentes na última vaga não podem ultrapassar o limite.
12. Testes de duas empresas, dois clientes e dois eventos isolados.

## Estado da etapa 7\n\nO portal consulta a capacidade contratada, mostra os blocos adicionais quando não há vagas e permite registrar uma solicitação. A equipe owner/admin/operator possui uma fila autenticada para consultar e ativar solicitações; viewer e contratantes não podem consultar nem ativar adicionais. O servidor bloqueia novos registros acima do limite e calcula o adicional em centavos inteiros com snapshot do preço-base. CI 48969437296 aprovou 53 verificações HTTP E2E e 194 testes pgTAP, incluindo quantidade personalizada de +500 e liberação cumulativa. Preços-base comerciais ainda não foram aprovados/cadastrados.\n\n## Fora do primeiro release do portal

- Disparo automático de WhatsApp.
- Cobranças e pagamentos online.
- Acesso compartilhado por link genérico sem autenticação.
- Edição de dados financeiros ou observações internas.
- Upload de mídia, música ou galeria.

## Critério de liberação

O portal só será liberado após criação, envio manual, aceite, confirmação de e-mail, revogação, isolamento RLS, cálculo comercial, ativação de adicionais, bloqueio de excesso e atualização da lista terem sido testados ponta a ponta em ambiente local. Não publicar nem anunciar antes disso.


## Pendências de homologação

- Provisionar ambiente Supabase dedicado de homologação, sem vincular o banco do convite Minecraft e sem usar produção.
- Configurar URL pública, CAPTCHA, Auth e redirecionamentos; não desativar proteção antirobô.
- Definir procedimento seguro para provisionar o primeiro usuário interno com membership `owner`; cadastro público não concede autorização administrativa.
- Aprovar e cadastrar os preços-base dos pacotes antes de liberar solicitações de adicionais.
- Executar testes manuais de cadastro, confirmação de e-mail, login, recuperação, convite, CRUD, revogação e ativação de adicionais nesse ambiente.

A aprovação do CI local não substitui esses passos e não autoriza publicação.
