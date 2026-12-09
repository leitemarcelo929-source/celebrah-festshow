# Decisões de implementação — portal individual do cliente

**Estado:** decisão técnica aprovada para orientar implementação local; ainda não há portal funcional nem link liberado.
**Branch:** `feat/admin-frontend-shell`

## Decisões fechadas

1. **Não conceder acesso direto do contratante às tabelas operacionais do schema `public`.** As linhas de `events` e `guests` incluem campos internos que RLS por linha não consegue ocultar. A leitura e escrita do portal serão mediadas por Edge Functions com contratos de entrada/saída explícitos.
2. **Separar identidade de autorização.** Supabase Auth autentica a pessoa; uma associação específica autoriza a pessoa em um evento. Não criar membership nem tenant para contratante.
3. **Convite de acesso de uso único.** Token aleatório de alta entropia, armazenado somente como hash, vinculado a tenant, cliente, evento e e-mail normalizado; com expiração, consumo e revogação. O token bruto só é retornado uma vez à equipe para compartilhamento manual.
4. **Validar autorização em toda operação.** Cada chamada valida sessão, associação ativa, evento ativo/permitido e vínculo tenant-cliente-evento no servidor. Revogação deve bloquear chamadas subsequentes.
5. **Permissões mínimas.** Contratante pode consultar dados públicos/operacionais aprovados do próprio evento, adicionar/editar/excluir convidados dentro do escopo contratado e consultar totais/RSVP. Não pode alterar RSVP, notas internas, evento, tenant, cliente, pedido, pagamento ou dados de outros eventos.
6. **Sem serviço pago ou ambiente remoto.** Implementação e testes continuam em Supabase local/CI. Nenhuma chave privilegiada vai ao navegador.

## Limites de pacote — bloqueio antes da migration

O catálogo atual não possui um campo formal de quantidade contratada e `order_items.quantity` representa quantidade de itens comerciais, não convites enviados. Não deduzir limite pelo nome do pacote nem reutilizar esse campo.

Antes de implementar o limite, será necessário acrescentar um snapshot contratual explícito por item/pedido, com regra para adicionais, pacote personalizado e alterações posteriores. O servidor deverá contar envios válidos de convites de forma transacional, impedir excesso em chamadas simultâneas e manter histórico de envios/reenvios sem contar lembretes como novas contratações. A regra comercial final precisa ser fechada antes de codificar essa parte.

## Contrato mínimo das Edge Functions

- `create-client-portal-invite`: equipe autorizada solicita convite para cliente/evento; valida papel e vínculo; cria hash e validade; retorna link/token uma única vez.
- `accept-client-portal-invite`: usuário autenticado confirma e-mail; valida token, e-mail, validade, uso/revogação e vínculos; cria associação idempotente.
- `client-portal-event`: retorna somente campos explicitamente permitidos do evento e resumo de convidados.
- `client-portal-guests`: operações de listagem, criação, edição e exclusão restritas ao evento autorizado; campos permitidos em lista positiva.
- `revoke-client-portal-access`: equipe autorizada revoga associação e convites pendentes.

Todas as funções devem validar JWT no servidor, rejeitar origem inesperada, limitar frequência, evitar registrar tokens/dados sensíveis em logs e responder com erros que não revelem se outro cliente/evento existe. Operações de criação/alteração devem ser atômicas e registrar auditoria sem conteúdo sensível.

## Testes que bloqueiam liberação

- Cliente A não consulta nem altera evento B, mesmo adulterando IDs.
- Associação revogada perde acesso imediatamente.
- Token usado, expirado, revogado, adulterado ou com e-mail diferente é recusado.
- Aceite repetido não duplica associação.
- Campos internos, pedidos, pagamentos, notas, memberships e outros eventos nunca aparecem nas respostas.
- RSVP não pode ser alterado pelo contratante.
- Limite contratado é aplicado sob concorrência e reenvio/lembrete segue regra explícita.
- Equipe mantém seu fluxo e permissões atuais.
- Testes locais com duas empresas, dois clientes e pelo menos dois eventos.

## Sequência de execução

1. Fechar modelo de limite contratual e contagem de envios.
2. Criar migration aditiva em Supabase local para convites, associações e histórico/limite de envios.
3. Implementar testes pgTAP de integridade, isolamento e concorrência.
4. Implementar Edge Functions e testes HTTP E2E.
5. Criar a interface do portal e o botão interno de gerar/revogar convite.
6. Testar o fluxo completo em local/CI antes de mostrar qualquer link à equipe ou ao cliente.

**Não fazer:** grant direto ao contratante nas tabelas operacionais, política RLS ampla para `authenticated`, tenant por evento, token persistido em texto puro, envio automático pago, conexão remota, merge ou publicação sem autorização.
