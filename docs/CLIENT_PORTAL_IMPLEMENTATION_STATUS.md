# CELEBRAH — status de implementação do portal individual

**Branch:** `feat/client-portal-access-sequence`
**Ambiente:** desenvolvimento isolado e Supabase local/CI.
**Estado geral:** etapas 1 a 6 implementadas e aprovadas no CI local; regra comercial da etapa 7 aprovada e documentada, mas implementação técnica ainda pendente.
**Não publicar, mesclar ou enviar links reais enquanto os testes completos não passarem.**

## Sequência solicitada

| Etapa | Entrega técnica | Estado |
|---|---|---|
| 1 | Gerar, aceitar e revogar convites individuais | Implementada e aprovada no CI |
| 2 | Autenticação individual do contratante | Implementada e aprovada em testes de interface e Auth CAPTCHA E2E |
| 3 | Portal limitado ao evento contratado | Implementado e aprovado no HTTP E2E |
| 4 | Cadastro, edição e exclusão de convidados | Implementados e aprovados no HTTP E2E |
| 5 | Consulta das confirmações | Implementada e aprovada no HTTP E2E/pgTAP |
| 6 | Isolamento entre clientes e empresas | Implementado e aprovado em pgTAP e HTTP E2E com duas empresas |
| 7 | Precificação por faixa de convidados | Regra aprovada e documentada; código e testes ainda pendentes |

## Regra comercial aprovada para a etapa 7

- Cada pacote terá seu próprio preço-base para até 100 convidados.
- Não haverá limite máximo de convidados nem bloqueio de cadastro.
- Cada bloco adicional de até 100 convidados acrescenta 70% do preço-base do mesmo pacote.
- Faixas: 1–100 = preço-base; 101–200 = 170%; 201–300 = 240%; 301–400 = 310%.
- Um registro de convidado conta como uma unidade; `party_size`, RSVP, lembretes e reenvios não multiplicam a contagem.
- O preço-base deve ser congelado no contrato/pedido. Alterações após contratação precisam de revisão comercial rastreável.
- O catálogo atual mantém os pacotes em rascunho e sem preço. Não inventar valores nem ativar cobrança antes da aprovação dos preços-base.

A especificação completa está em `docs/INVITATION_SEND_ENTITLEMENT_SPEC.md` (o documento passa a tratar de precificação por faixa de convidados, substituindo a antiga proposta de limite de envios).

## Controles já implementados

- Token do convite gerado com Web Crypto (32 bytes aleatórios), armazenado no banco somente como SHA-256.
- Convite vinculado a tenant, cliente, evento e e-mail normalizado; expiração configurável, uso único e revogação.
- Aceite exige sessão Auth e e-mail confirmado; repetir o mesmo aceite é idempotente.
- Reemissão invalida convite pendente anterior e atualiza a associação existente sem duplicar acesso.
- Convites administrativos limitados a 30 emissões por hora por identidade de equipe (controle técnico contra abuso, não quota comercial).
- JWT obrigatório no gateway das Edge Functions; origem do navegador precisa estar em allowlist.
- Funções SQL privilegiadas executáveis somente por `service_role`; nenhuma chave privilegiada no frontend.
- Cliente não recebe acesso direto às tabelas operacionais; consultas retornam apenas campos permitidos.
- CRUD de convidados altera somente nome, telefone e e-mail; não permite alterar RSVP, notas internas ou campos de controle.
- Operações de convite e convidados geram auditoria sem e-mail, token ou conteúdo pessoal.
- Revogação é verificada nas operações seguintes; evento cancelado ou tenant suspenso não abre novas sessões.
- Página institucional `index.html` permanece intocada.

## Testes já aprovados nas etapas 1–6

- 77 assertions pgTAP no contrato do portal.
- HTTP E2E local para geração/aceite/revogação, lista do evento, CRUD de convidados e isolamento entre duas empresas.
- Testes de interface para Auth do contratante, gate de aceite, resumo do evento e CRUD de convidados.
- Workflow CI #420: sucesso; 77/77 assertions do portal e 167/167 testes pgTAP totais, Auth CAPTCHA 5/5, HTTP E2E 35/35, type-check Deno e build aprovados.

A aprovação acima cobre as etapas 1–6, não a etapa comercial 7.

## Próximos passos da etapa 7

1. Implementar cálculo server-side em centavos inteiros, sem teto de convidados.
2. Registrar snapshot contratual imutável com preço-base, faixa incluída e adicionais aprovados.
3. Tratar aumento de convidados após contratação por revisão comercial, sem alterar silenciosamente pedido pago.
4. Testar arredondamento, limites de faixa, alterações concorrentes e isolamento por tenant/evento.
5. Executar a suíte completa local/CI antes de considerar a etapa aprovada.

Nenhuma migração foi aplicada em projeto remoto. A PR continua em rascunho e não deve ser mesclada ou publicada.
