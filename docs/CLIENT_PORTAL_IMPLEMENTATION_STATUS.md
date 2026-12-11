# CELEBRAH — status de implementação do portal individual

**Branch:** `feat/client-portal-access-sequence`
**Ambiente:** desenvolvimento isolado e Supabase local/CI.
**Estado geral:** etapas 1 a 6 aprovadas no CI local; etapa 7 em implementação na branch, com migração, funções server-side, interface de solicitação e testes adicionados. Validação CI da nova etapa ainda pendente.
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
| 7 | Limite inicial de 150 e adicionais de convidados | Implementação adicionada na branch; CI e revisão técnica pendentes |

## Regra comercial aprovada para a etapa 7

- Pacote inicial: **150 convidados**.
- O convidado 151 só pode ser cadastrado depois da contratação e ativação de um adicional.
- Opções adicionais: **20, 50 ou 100 convidados**; cada contratação aumenta o limite pelo número adquirido.
- Bloco de 20: preço-base ÷ 100 × 20 (sem desconto).
- Bloco de 50: preço-base ÷ 100 × 50, com 15% de desconto (cliente paga 85%).
- Bloco de 100: preço-base ÷ 100 × 100, com 30% de desconto (cliente paga 70%).
- O preço-base de cada pacote fica congelado no pedido; adicionais e limites devem ter snapshots próprios e auditáveis.
- Cada registro ativo de convidado conta uma vez; `party_size`, RSVP, lembretes e reenvios não multiplicam a contagem.
- O servidor bloqueia cadastro acima do limite ativo; não basta esconder/desabilitar o botão no navegador.
- Os preços-base reais continuam sem aprovação/cadastro. Exemplos matemáticos não ativam venda nem cobrança.

A especificação completa está em `docs/INVITATION_SEND_ENTITLEMENT_SPEC.md`.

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

1. Criar a fonte de verdade do limite por evento: 150 iniciais mais adicionais contratados e ativados.
2. Implementar cálculo server-side dos blocos de 20/50/100 em centavos inteiros.
3. Registrar snapshots contratuais imutáveis e auditoria dos adicionais.
4. Bloquear o cadastro acima do limite no banco/servidor, com proteção a inserções concorrentes.
5. Implementar fluxo interno de confirmação/ativação do adicional; contratante não pode ativá-lo sozinho.
6. Testar limites, arredondamento, exclusões, adicionais repetidos, concorrência e isolamento.
7. Executar a suíte completa local/CI antes de considerar a etapa aprovada.

Nenhuma migração foi aplicada em projeto remoto. A PR continua em rascunho e não deve ser mesclada ou publicada.
