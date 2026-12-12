# Decisões de implementação — portal individual do cliente

**Estado em 12/12/2026:** portal do contratante e adicionais implementados na branch de desenvolvimento; CI 48978850746 (tentativa 2) aprovado. A execução de PR 48984617055 para o commit mais recente está pendente, sem resultado final. Homologação operacional, bootstrap seguro do primeiro administrador e preços comerciais aprovados continuam pendentes. Nenhum link foi liberado.
**Branch:** `feat/client-portal-access-sequence`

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

## Sequência de execução e situação atual

1. **Convites:** funções de gerar, aceitar e revogar implementadas; token de 256 bits, hash SHA-256, e-mail confirmado, expiração, reemissão, idempotência, rate limit e auditoria.
2. **Autenticação individual:** cadastro, login e recuperação com CAPTCHA no caminho `/client`; o token do convite é preservado durante a confirmação do e-mail.
3. **Portal do evento:** leitura server-side de campos permitidos e resumo de RSVP, limitada às associações ativas.
4. **Convidados:** CRUD server-side de nome, telefone e e-mail; RSVP e notas internas não podem ser alterados.
5. **Confirmações:** lista e totais de RSVP em modo somente leitura.
6. **Isolamento:** testes pgTAP com duas empresas e HTTP E2E com contas/eventos separados.
7. **Pacotes/adicionais:** limite inicial de 150 convidados e adicionais de 20, 50, 100 ou quantidade personalizada acima de 100 implementados; descontos de 0%, 15% e 30% conforme regra aprovada. CI 48978850746 (tentativa 2) aprovou a implementação automatizada. Os preços-base comerciais ainda precisam ser aprovados/cadastrados; sem isso, o sistema bloqueia solicitações com preço zero.

CI 48978850746 (tentativa 2) aprovado: 29/29 testes de frontend em 8 arquivos, Auth CAPTCHA E2E 5/5, Portal HTTP E2E 53/53 e pgTAP 194/194 em 7 arquivos; build e type-check também passaram. A validação ocorreu exclusivamente em Supabase local isolado no GitHub Actions. A execução de PR 48984617055, associada ao commit mais recente, permanece pendente e ainda não substitui essa aprovação anterior. Isso não configura ambiente hospedado nem homologação operacional.

**Não fazer:** grant direto ao contratante nas tabelas operacionais, política RLS ampla para `authenticated`, tenant por evento, token persistido em texto puro, envio automático pago, conexão remota, merge ou publicação sem autorização.


## Bloqueio para primeiro acesso administrativo

O painel interno autentica usuários por Supabase Auth, mas a autenticação sozinha não concede papel `owner` nem membership. O componente `PendingWorkspace` mantém a conta autenticada sem autorização fora do painel. Não habilitar autoelevação, cadastro público como owner, grant amplo ou credenciais privilegiadas no navegador. Antes de criar a primeira conta administrativa, preparar um procedimento de bootstrap controlado em um projeto Supabase dedicado de homologação: conta confirmada, tenant CELEBRAH criado, membership `owner` associado ao UUID autenticado por operação administrativa server-side/auditável, CAPTCHA e URLs de retorno configurados. Até existir esse ambiente, o cadastro/login não pode ser considerado utilizável e nenhum usuário deve tentar criar conta real.


## Procedimento de bootstrap administrativo — roteiro preparado, ainda não executado

Este procedimento concede o papel interno `owner` somente à conta confirmada indicada manualmente. Ele **não** concede acesso de contratante a eventos; esse acesso continua dependendo do convite individual descrito acima.

Pré-condições obrigatórias:
- Criar um projeto Supabase separado, dedicado à homologação, sem dados reais e sem vínculo com o convite Minecraft.
- Aplicar as migrations da branch nesse projeto após revisão.
- Criar a conta pelo fluxo Auth do painel e confirmar o e-mail.
- Abrir o SQL Editor autenticado como administrador do projeto (nunca executar pelo navegador do painel).
- Substituir os três valores de configuração abaixo por dados revisados. O slug deve ser exclusivo.
- Fazer backup/exportação do projeto de homologação antes da execução.

SQL de execução única, com verificações e sem credenciais embutidas:

```sql
begin;

do $bootstrap$
declare
  p_email text := lower(btrim('SUBSTITUIR_PELO_EMAIL_CONFIRMADO'));
  p_tenant_name text := 'CELEBRAH FESTSHOW';
  p_tenant_slug text := 'celebrah-festshow-hml';
  v_user_id uuid;
  v_tenant_id uuid;
  v_role public.member_role;
begin
  if p_email = ''
     or p_email = 'substituir_pelo_email_confirmado'
     or position('@' in p_email) < 2 then
    raise exception 'Informe um e-mail válido e confirmado.';
  end if;

  select id into v_user_id
  from auth.users
  where lower(email) = p_email
    and email_confirmed_at is not null;

  if v_user_id is null then
    raise exception 'Conta não encontrada ou e-mail ainda não confirmado.';
  end if;

  if p_tenant_name = '' or p_tenant_slug = ''
     or p_tenant_slug = 'substituir-slug-unico' then
    raise exception 'Nome e slug do espaço de trabalho são obrigatórios.';
  end if;

  insert into public.tenants (name, slug)
  values (p_tenant_name, p_tenant_slug)
  on conflict (slug) do update
    set name = excluded.name
  returning id into v_tenant_id;

  select role into v_role
  from public.memberships
  where tenant_id = v_tenant_id and user_id = v_user_id;

  if v_role is not null and v_role <> 'owner' then
    raise exception 'A conta já possui vínculo com outro papel; revisão manual necessária.';
  end if;

  if v_role is null then
    insert into public.memberships (tenant_id, user_id, role)
    values (v_tenant_id, v_user_id, 'owner');
  end if;

  insert into public.activity_logs
    (tenant_id, actor_user_id, entity_type, entity_id, action, details)
  values
    (v_tenant_id, v_user_id, 'membership', null,
     'bootstrap_owner_granted',
     jsonb_build_object('method', 'controlled_sql_bootstrap'));

  raise notice 'Bootstrap concluído. Tenant ID: %, User ID: %',
    v_tenant_id, v_user_id;
end;
$bootstrap$;

commit;
```

Pós-execução: sair e entrar novamente no painel, confirmar que somente a conta indicada recebe o espaço interno; testar uma segunda conta sem membership e confirmar que continua bloqueada; revisar o registro em `activity_logs`. Se houver qualquer erro, interromper e investigar — não remover RLS nem conceder permissões amplas como atalho.

**Status:** roteiro documental preparado; não executado. Nenhum projeto Supabase remoto foi criado ou alterado. Não executar até que o projeto de homologação esteja pronto e os valores tenham sido revisados.


## Verificação do ambiente Supabase — 12/12/2026

A consulta somente leitura de organizações/projetos conectados em 12/12/2026 encontrou somente a organização `Convite Minecraft` e o projeto `convite-minecraft` (referência `rptdudesqggjlmlizxiv`), com status `ACTIVE_HEALTHY`, região `us-east-1` e PostgreSQL 17.11. Esse projeto não deve ser reutilizado para a CELEBRAH: ele pertence ao fluxo do convite Minecraft e misturar homologação administrativa com esse ambiente criaria risco de dados e configuração cruzados.

Não foi encontrado projeto nem organização Supabase separados para homologação da CELEBRAH. Portanto, nenhuma migration, conta, tenant ou configuração remota foi criada/aplicada. O próximo pré-requisito é criar/selecionar uma organização Supabase exclusiva para CELEBRAH e confirmar o plano/custo antes de criar qualquer projeto hospedado. Enquanto isso, a validação continua no Supabase local descartável do GitHub Actions.

Nota de plataforma: o changelog oficial registra que, desde 30/10/2026, novas tabelas do schema `public` não são expostas automaticamente à Data API; a configuração explícita de grants/exposição deve ser revisada no projeto de homologação, sem ampliar permissões por conveniência. Também houve mudança de CLI v3 para comportamento local por padrão e confirmação para alterações hospedadas. Referência: https://supabase.com/changelog?types=breaking-change
