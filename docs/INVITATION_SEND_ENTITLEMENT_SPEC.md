# Precificação por faixa de convidados — CELEBRAH FESTSHOW

**Status:** regra comercial aprovada em 11/12/2026; implementação técnica ainda pendente.
**Ambiente:** somente desenvolvimento local/CI. Não aplicar em banco remoto, não mesclar e não publicar.

## Regra comercial aprovada

- Cada pacote tem um preço-base próprio que cobre **até 100 convidados**.
- Não existe limite máximo de convidados.
- Para cada bloco adicional de até 100 convidados, acrescenta-se **70% do preço-base do mesmo pacote**.
- O primeiro bloco adicional começa no convidado 101.
- A cobrança adicional é cumulativa por bloco, sem criar um novo pacote ou uma versão técnica diferente.

Exemplos de faixas:

| Convidados cadastrados | Blocos adicionais | Preço total |
|---:|---:|---:|
| 1–100 | 0 | 100% do preço-base |
| 101–200 | 1 | 170% do preço-base |
| 201–300 | 2 | 240% do preço-base |
| 301–400 | 3 | 310% do preço-base |
| 401–500 | 4 | 380% do preço-base |

Fórmula:
- `additional_blocks = ceil(max(guest_count - 100, 0) / 100)`
- `additional_block_price = round(base_package_price × 70 / 100)`
- `total_package_price = base_package_price + additional_blocks × additional_block_price`

O arredondamento deve ocorrer em centavos, usando valores inteiros de BRL centavos; nunca usar ponto flutuante para dinheiro.

## O que significa convidado

- Um registro de convidado na lista do evento representa um convidado para fins desta faixa comercial.
- `party_size` (quantidade de acompanhantes/pessoas que irão junto) não multiplica o número de registros cobrados.
- RSVP, confirmação, recusa, lembrete e reenvio não alteram a contagem comercial.
- Excluir um registro reduz a contagem atual da lista, mas não deve apagar o histórico de uma faixa/valor já contratado.
- A regra trata de quantidade de convidados cadastrados, não de quantidade de mensagens WhatsApp efetivamente entregues.

## Requisitos técnicos antes de ativar

1. Guardar no contrato/pedido um snapshot imutável: pacote, preço-base em centavos, 100 convidados incluídos, bloco de 100, percentual adicional de 70%, quantidade considerada, blocos adicionais e valor calculado.
2. Usar o preço do pacote contratado congelado no pedido; nunca consultar o preço atual do catálogo para recalcular um contrato antigo.
3. Não usar `order_items.quantity` como quantidade de convidados. Esse campo continua representando unidades comerciais do item.
4. O cálculo deve ocorrer no servidor, com aritmética inteira em centavos.
5. O portal pode permitir cadastrar qualquer quantidade de convidados; não deve bloquear o cadastro ao chegar a 100, 200 ou qualquer outra faixa.
6. Mudança de quantidade após a contratação deve gerar uma revisão/ajuste comercial rastreável. Não alterar silenciosamente um pedido já pago e não realizar cobrança automática sem fluxo de aprovação.
7. Projetos personalizados devem ter o preço e a regra de faixa expressamente registrados no contrato; não inferir valores.
8. Preços-base ainda não foram definidos no catálogo: todos os pacotes permanecem em rascunho e sem preço ativo. A fórmula pode ser implementada, mas não se deve apresentar total em reais nem ativar venda antes de cadastrar os preços aprovados.

## Testes obrigatórios

- 100 convidados: nenhum adicional.
- 101 e 200 convidados: exatamente um bloco adicional.
- 201 e 300 convidados: exatamente dois blocos adicionais.
- 301 convidados: exatamente três blocos adicionais.
- Preços-base com centavos que exijam arredondamento.
- Contagem não multiplica por `party_size`.
- RSVP, lembrete e reenvio não alteram o cálculo.
- Cliente pode cadastrar acima de 100 sem bloqueio.
- Contrato histórico mantém o preço-base original após mudança de catálogo.
- Revisão de contrato não sobrescreve o snapshot anterior.
- Isolamento entre tenants e eventos.
- Atualizações concorrentes não geram valores inconsistentes.

## Fora do escopo desta regra

- Limitar ou bloquear cadastro de convidados.
- Cobrar por cada mensagem ou reenvio.
- Cobrança automática por WhatsApp.
- Usar `order_items.quantity` como número de convidados.
- Inventar preços-base dos pacotes.
- Aplicar migrações em banco remoto, mesclar a PR ou publicar o portal.
