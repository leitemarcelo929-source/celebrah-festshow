# CELEBRAH — status de implementação do portal individual

**Branch:** `feat/client-portal-access-sequence`  
**Ambiente:** desenvolvimento isolado e Supabase local/CI.  
**Estado geral:** etapas 1 a 6 implementadas e aprovadas no CI local; etapa 7 bloqueada por definições comerciais ainda não confirmadas.  
**Não publicar, mesclar ou enviar links reais enquanto os testes completos não passarem.**

## Sequência solicitada

| Etapa | Entrega técnica | Estado |
|---|---|---|
| 1 | Gerar, aceitar e revogar convites individuais | Implementada e aprovada no CI |
| 2 | Autenticação individual do contratante | Implementada e aprovada em testes de interface e Auth CAPTCHA E2E |
| 3 | Portal limitado ao evento contratado | Implementado e aprovado no HTTP E2E |
| 4 | Cadastro, edição e exclusão de convidados | Implementados e aprovados no HTTP E2E/pgTAP |
| 5 | Consulta das confirmações | Implementada e aprovada no HTTP E2E/pgTAP |
| 6 | Isolamento entre clientes e empresas | Implementado e aprovado em pgTAP e HTTP E2E com duas empresas |
| 7 | Limites comerciais dos pacotes | Não ativado: valores exatos e regra de contagem precisam de aprovação comercial |

## Controles implementados

- Token do convite gerado com Web Crypto (32 bytes aleatórios), armazenado no banco somente como SHA-256.
- Convite vinculado a tenant, cliente, evento e e-mail normalizado; expiração configurável, uso único e revogação.
- Aceite exige sessão Auth e e-mail confirmado; repetir o mesmo aceite é idempotente.
- Reemissão invalida convite pendente anterior e atualiza a associação existente sem duplicar acesso.
- Convites administrativos limitados a 30 emissões por hora por identidade de equipe.
- JWT obrigatório no gateway das Edge Functions; origem do navegador precisa estar em allowlist.
- Funções SQL privilegiadas executáveis somente por `service_role`; nenhuma chave privilegiada no frontend.
- Cliente não recebe acesso direto às tabelas operacionais; consultas retornam apenas campos permitidos.
- CRUD de convidados altera somente nome, telefone e e-mail; não permite alterar RSVP, notas internas ou campos de controle.
- Operações de convite e convidados geram auditoria sem e-mail, token ou conteúdo pessoal.
- Revogação é verificada nas operações seguintes; evento cancelado ou tenant suspenso não abre novas sessões.
- Página institucional `index.html` permanece intocada.

## Testes adicionados

- 77 assertions pgTAP no contrato do portal, incluindo tokens, expiração, reenvio, idempotência, revogação, CRUD, RSVP imutável, rate limit, auditoria e isolamento entre empresas.
- HTTP E2E local para geração/aceite/revogação, lista do evento, CRUD de convidados e isolamento entre duas empresas.
- Testes de interface para Auth do contratante, gate de aceite, resumo do evento e CRUD de convidados.
- Workflow ampliado para checar Deno, executar Edge Functions localmente e rodar pgTAP.

**Validação aprovada:** workflow CI #420 concluído com sucesso; 77/77 assertions do portal e 167/167 testes pgTAP totais, Auth CAPTCHA 5/5, HTTP E2E 35/35, testes de interface, type-check Deno e build aprovados. A aprovação cobre as etapas 1–6, não a etapa comercial 7.

## Bloqueio comercial da etapa 7

A especificação `docs/INVITATION_SEND_ENTITLEMENT_SPEC.md` permanece como proposta. Não usar `order_items.quantity` como limite de convites.

Antes de ativar a quota, é necessário confirmar:
1. quantidade exata de convites enviados para cada pacote (não apenas a faixa geral de 100–300);
2. se Arte Digital é ilimitado;
3. regra do pacote RSVP, projeto personalizado e adicionais;
4. se reenvio ao mesmo destinatário e lembretes não consomem outra unidade;
5. qual ação define “enviado” no fluxo manual de WhatsApp, já que não há confirmação de entrega de provedor integrada.

Até essas decisões serem aprovadas, nenhum pacote recebe quota presumida e nenhuma funcionalidade deve anunciar um limite não confirmado.

## Próximo passo

Concluir a etapa 7 somente após confirmar os limites exatos por pacote e a definição de envio; então implementar snapshot contratual, contagem transacional e teste de concorrência antes de liberar a função comercial.
