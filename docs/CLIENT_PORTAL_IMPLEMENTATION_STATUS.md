# CELEBRAH — status de implementação do portal individual

**Branch:** `feat/client-portal-access-sequence`  
**PR:** [#15 — Implementar portal individual do contratante e isolamento por evento](https://github.com/leitemarcelo929-source/celebrah-festshow/pull/15)  
**Última validação CI:** [execução 48978850746, tentativa 2](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48978850746) — sucesso em 12/12/2026 às 13:26 UTC.  
**Ambiente:** desenvolvimento isolado e Supabase local/CI.

## Estado atual

As etapas 1 a 7 estão implementadas na branch. A validação anterior aprovou 29 testes de frontend em 8 arquivos, 5 verificações Auth CAPTCHA E2E, 53 verificações HTTP E2E e todas as suítes pgTAP. A etapa 7 cobre limite inicial, cálculo de adicionais, solicitação pelo contratante, fila interna de aprovação e ativação pela equipe autorizada. Também foram incluídos busca/filtros de convidados, exportação CSV alfabética, registro manual de envio e preparação de lembrete individual pelo WhatsApp.

**A aprovação no CI não equivale à liberação comercial.** Ainda falta revisão operacional ponta a ponta em ambiente de homologação controlado, com contas reais de teste e configuração de preço-base de pacote. Não publicar, mesclar ou enviar links reais antes dessa revisão.

## Sequência implementada

| Etapa | Entrega técnica | Estado |
|---|---|---|
| 1 | Gerar, aceitar e revogar convites individuais | Implementada e aprovada no CI |
| 2 | Autenticação individual do contratante | Implementada e aprovada em Auth CAPTCHA E2E |
| 3 | Portal limitado ao evento contratado | Implementado e aprovado em HTTP E2E |
| 4 | Cadastro, edição e exclusão de convidados | Implementados e aprovados em HTTP E2E |
| 5 | Consulta das confirmações | Implementada e aprovada em pgTAP/HTTP E2E |
| 6 | Isolamento entre clientes e empresas | Implementado e aprovado em pgTAP/HTTP E2E |
| 7 | Limite inicial separado: 100 contratados +20 bônus (120 total) e adicionais de 30/50/100 ou quantidade personalizada acima de 100 | Implementação atualizada; nova separação 100/20 aguarda CI |

## Regra comercial aprovada para a etapa 7

- Pacote: **100 convidados contratados +20 bônus CELEBRAH (120 total)**.
- O convidado 121 só pode ser cadastrado depois da contratação e ativação de um adicional.
- Opções adicionais cumulativas: **30, 50 ou 100 convidados**.
- Bloco de 30: preço-base ÷ 100 × 30 (sem desconto).
- Bloco de 50: preço-base ÷ 100 × 50, com 15% de desconto (cliente paga 85%).
- Bloco de 100: preço-base ÷ 100 × 100, com 30% de desconto (cliente paga 70%).
- Quantidade personalizada acima de 100: preço-base ÷ 100 × quantidade, mantendo 30% de desconto (cliente paga 70%).
- Não existe limite máximo fixo de convidados; cada solicitação adicional depende de confirmação da equipe.
- O preço-base vem do item do pedido pago e fica congelado no snapshot.
- Cálculo em centavos inteiros. Exemplo matemático com preço-base de R$ 200: R$ 60, R$ 85 e R$ 140.
- Os preços-base reais dos pacotes ainda precisam ser configurados a partir da tabela comercial aprovada; exemplos não ativam cobrança.
- O contratante solicita; a equipe owner/admin/operator confirma e ativa. A solicitação pendente não libera vagas.
- A solicitação só é aceita quando a capacidade atual estiver totalmente ocupada.
- Cada registro de convidado conta uma vez; `party_size`, RSVP, lembretes e reenvios não multiplicam a contagem.

## Controles de segurança

- Token do convite gerado com 32 bytes aleatórios e armazenado somente como SHA-256.
- Convite vinculado a tenant, cliente, evento e e-mail normalizado; expiração, uso único, reemissão e revogação.
- Aceite exige sessão Auth e e-mail confirmado; repetição do aceite é idempotente.
- JWT obrigatório no gateway das Edge Functions e origem do navegador em allowlist.
- Funções SQL privilegiadas executáveis somente por `service_role`; nenhuma chave privilegiada no frontend.
- Tabelas de capacidade e adicionais no schema privado, sem acesso direto por `anon`/ `authenticated`.
- Cliente não recebe acesso direto às tabelas operacionais; consultas retornam somente campos permitidos.
- CRUD do contratante altera somente nome, telefone e e-mail; RSVP permanece somente leitura.
- Cadastro de convidados é serializado por evento e bloqueado no servidor quando o limite ativo é atingido.
- Aprovação do adicional valida novamente o papel da equipe no banco.
- Página institucional `index.html` permanece intocada.

## Resultado da execução CI 48978850746 — tentativa 2

- Testes do frontend: **29/29 em 8 arquivos aprovados**.
- Build do painel administrativo: aprovado.
- Type-check Deno das Edge Functions e dos testes E2E: aprovado.
- Migrações aplicadas somente no banco Supabase local do CI na execução anterior; a migration incremental 20261224010000 foi validada no CI 51685007588.
- Auth CAPTCHA E2E: **5/5 verificações aprovadas**.
- Portal HTTP E2E: **53/53 verificações aprovadas na execução anterior**; o código alterado para a nova regra aguarda nova execução, incluindo isolamento entre empresas/eventos, CRUD, limite inicial, adicionais de 30/50/100, quantidade personalizada de +500, ativação e capacidade acima do antigo teto de 320.
- pgTAP: **194 testes em 7 arquivos aprovados na execução anterior**; a suíte alterada para validar base 100 + bônus 20 foi aprovada no CI 51685007588.
- Job principal: sucesso; ambiente Supabase local encerrado ao final.
- A repetição da execução push confirmou sucesso integral; a tentativa 1 havia falhado no teste HTTP inicial, e a tentativa 2 passou sem alterações adicionais no código.
- Artefato do relatório: consultar a execução [48978850746](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48978850746).

A etapa “Versionar lockfile do painel” foi ignorada (skipped), sem falha no job principal.

A aprovação do CI significa validação automatizada no ambiente isolado; não significa homologação operacional, conexão com Supabase remoto ou publicação.

## Próximas verificações antes da liberação

1. Revisar visualmente o portal do contratante e o painel interno com usuários de teste.
2. Executar o fluxo completo: atingir 120 (100 +20 bônus), solicitar adicional, confirmar pela equipe e cadastrar o convidado 121.
3. Repetir o fluxo para blocos de 30, 50 e 100 e quantidades personalizadas acima de 100 (incluindo +500), conferindo os valores a partir de preços-base comerciais aprovados.
4. Validar recuperação de senha, convite, revogação e isolamento com duas contas e dois eventos em homologação.
5. Só depois da aprovação operacional decidir sobre configuração no Supabase remoto e publicação.

**Proteção atual:** nenhuma migração foi aplicada em projeto remoto; PR #15 permanece em rascunho; nada foi mesclado ou publicado; `index.html` não foi alterado.

## Inclusão seguinte — lembretes manuais pelo portal do contratante (12/12/2026)

- O painel passou a oferecer, para cada convidado com RSVP pendente, a ação **Preparar lembrete no WhatsApp**.
- A ação abre uma conversa individual do WhatsApp Web/aplicativo com texto pré-preenchido, usando o telefone cadastrado, o nome do convidado, o título e a data do evento.
- O contratante ainda precisa revisar e pressionar Enviar no próprio WhatsApp. Nenhuma mensagem é disparada automaticamente e nenhum serviço pago, agendador, cron ou provedor externo foi adicionado.
- A ação não altera RSVP nem registra que o lembrete foi efetivamente enviado; abrir o WhatsApp não comprova envio ou entrega. O botão fica indisponível sem telefone.
- Teste automatizado foi acrescentado para conferir telefone, evento e conteúdo do link. A CI 48978850746, tentativa 2, validou a inclusão junto às demais alterações: 29/29 testes frontend, build, type-check, Auth CAPTCHA 5/5, Portal HTTP 53/53 e pgTAP aprovados.


## Inclusões validadas — gestão de convidados e lembretes (12/12/2026)

- Busca por nome e filtros por RSVP e situação de envio.
- Exportação CSV em ordem alfabética, respeitando os filtros aplicados, com dados de contato, RSVP, situação de envio e data/hora do registro.
- Controle manual individual: registrar envio ou reenvio, com data/hora e trilha de auditoria no banco. O registro depende da ação do contratante e não comprova entrega pelo WhatsApp.
- Preparação de lembrete individual para convidados com RSVP pendente: abre WhatsApp com texto pré-preenchido. O contratante revisa e envia manualmente; não há disparo automático nem confirmação de entrega.
- CI anterior [48978850746, tentativa 2](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48978850746): **29/29 testes frontend**, build aprovado, type-check Deno aprovado, **5/5 Auth CAPTCHA E2E**, **53/53 Portal HTTP E2E** e todas as suítes pgTAP aprovadas. Essa execução precede a separação atual de 100 convidados contratados +20 bônus; a nova versão foi aprovada no CI da execução 51685007588.
- A primeira tentativa apresentou falha transitória no fluxo HTTP; a repetição completa terminou com sucesso no mesmo commit.

## Roteiro de homologação

O checklist de bloqueios de ambiente, configuração e testes operacionais está em `docs/CLIENT_PORTAL_HOMOLOGATION_CHECKLIST.md`. A homologação segue pendente até existir projeto Supabase dedicado e configuração segura; nenhum projeto remoto foi alterado.


## Correção de histórico de migrations (24/12/2026)

A migration histórica `20261211010000_guest_addon_entitlements.sql` foi restaurada para seu conteúdo original. A regra 100 +20 e os blocos +30/+50/+100 agora são aplicados por uma migration incremental nova: `20261224010000_guest_entitlements_100_plus_20.sql`. A migration nova interrompe a atualização se encontrar convidados ou adicionais legados que excedam a capacidade resultante, exigindo reconciliação explícita em vez de reduzir capacidade silenciosamente. A execução de CI anterior (#863) aprovou a versão anterior da branch; esta correção incremental precisa de uma nova execução de CI antes de ser considerada validada.
