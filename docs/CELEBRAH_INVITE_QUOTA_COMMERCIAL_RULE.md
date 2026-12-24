# Regra comercial da cota de convites — contratação inicial e adicionais

**Status:** regra comercial aprovada pelo responsável da CELEBRAH em 22/12/2026.  
**Escopo:** apresentação no Painel do Cliente, formação da cota por evento e prevenção de brindes duplicados.

## 1. Contratação inicial por evento

A contratação inicial do pacote-base inclui:

- **100 convites contratados**;
- **+20 convites de brinde CELEBRAH**, concedidos uma única vez na contratação inicial daquele evento;
- **total inicial: 120 convites**.

O brinde é adicional aos 100 contratados. Portanto, a apresentação comercial e o painel devem discriminar os componentes, sem dizer que os 20 estão incluídos dentro dos 100.

## 2. Compras adicionais para o mesmo evento

Uma compra posterior de convites para o mesmo evento acrescenta somente a quantidade comprada. Os blocos adicionais padrão são de **30, 50 ou 100 convites**, escolhidos conforme a necessidade do cliente. Não gera novo brinde.

Exemplo:
- contratação inicial: 100 contratados +20 de brinde = 120;
- compra adicional posterior: +100 contratados, +0 brinde;
- novo total acumulado do evento: 220.

A regra vale independentemente de quantos blocos adicionais o cliente comprar. A cortesia não se repete por pedido, parcela, aditivo ou compra adicional do mesmo evento. Se o cliente precisar de uma quantidade muito grande ou de uma composição fora dos blocos padrão, a equipe deve conversar com ele e negociar um valor justo em uma proposta personalizada. Não aplicar preço automático nem presumir desconto sem aprovação comercial.

## 3. Identidade do benefício

O benefício deve ser controlado por evento, não apenas por pedido. O sistema precisa impedir uma segunda concessão de brinde caso a compra adicional seja registrada como um novo pedido.

Requisitos técnicos:
- snapshot comercial de cada pedido registra separadamente quantidade contratada, brinde concedido e quantidade adicional;
- a concessão do brinde tem chave idempotente única no escopo do evento;
- uma restrição/validação transacional impede mais de um brinde de +20 por evento;
- compras adicionais do mesmo evento registram brinde igual a zero;
- a cota exibida ao cliente é o agregado das contratações válidas do evento, mais o único brinde elegível;
- o ledger registra cada concessão com referência ao pedido que a originou e à categoria (contratação inicial, brinde único ou compra adicional);
- nenhuma quantidade é concedida apenas por texto livre no nome/descrição do item.

## 4. Apresentação no Painel do Cliente

A área **Minha Cota de Convites** deve discriminar:
- Convites contratados na contratação inicial: 100;
- Brinde de contratação CELEBRAH: +20 (uma única vez);
- Convites adicionais comprados: soma dos blocos adicionais efetivamente pagos/validados;
- Total contratado/acumulado do evento;
- Total liberado para uso;
- Total utilizado;
- Saldo disponível;
- Quantidade aguardando liberação, quando houver.

Texto recomendado junto ao benefício: **“20 convites de brinde na contratação inicial — cortesia concedida uma única vez por evento.”**

O painel não deve chamar uma compra adicional de novo pacote inicial nem mostrar outro brinde. A compra adicional deve aparecer como linha separada, sem repetir a cortesia.

## 5. Relação com a liberação faseada

A regra de brinde define a composição comercial da cota; ela não altera, por si só, os marcos de liberação já aprovados:
- o sinal autoriza iniciar a produção;
- quando convite e painel estiverem prontos, a CELEBRAH libera a tranche inicial de 20;
- os 20 iniciais são a primeira parcela liberada do total acumulado do evento e, no pacote inicial padrão, correspondem à cortesia de 20;
- depois de consumidos os 20, os novos compartilhamentos ficam bloqueados até a equipe CELEBRAH confirmar a quitação do saldo;
- após a confirmação, o sistema libera somente a diferença ainda não liberada, sem ultrapassar o total contratado/acumulado.

Compras adicionais feitas depois da contratação inicial não recriam o direito ao brinde. A forma e o momento de liberação de uma compra adicional posterior, especialmente quando o evento já está com a cota integral liberada, devem respeitar a confirmação de pagamento do respectivo adicional e o fluxo financeiro implementado; não presumir concessão gratuita.

## 6. Exemplos de cálculo

| Situação | Contratados | Brinde | Adicionais | Total do evento |
|---|---:|---:|---:|---:|
| Contratação inicial | 100 | 20 | 0 | 120 |
| Inicial + adicional de 100 | 100 | 20 | 100 | 220 |
| Inicial + adicionais de 30 e 50 | 100 | 20 | 80 | 200 |
| Inicial + três compras adicionais de 100 | 100 | 20 | 300 | 420 |

**Regra de ouro:** um único brinde de 20 por evento; toda compra adicional aumenta apenas a quantidade efetivamente comprada. Os adicionais padrão são 30, 50 e 100; volumes maiores ou necessidades especiais passam por negociação personalizada para chegar a um valor justo.

## 6A. Formação do preço dos convites adicionais — regra aprovada em 22/12/2026

O preço de cada adicional parte do valor do pacote inicial contratado para aquele evento, dividido por **100 convites contratados**. Os 20 convites de brinde não entram no divisor nem reduzem o valor unitário.

**Valor unitário de referência:** preço do pacote inicial ÷ 100.

Aplicar o fator correspondente ao bloco adicional sobre o valor bruto calculado:

| Bloco adicional | Fator aplicado ao valor unitário | Desconto efetivo |
|---|---:|---:|
| +30 convites | 100% | 0% |
| +50 convites | 85% | 15% |
| +100 convites | 70% | 30% |

**Fórmula:** preço adicional = (preço do pacote inicial ÷ 100) × quantidade adicional × fator do bloco.

Exemplo ilustrativo com pacote inicial de R$ 139,90:
- Valor unitário: R$ 139,90 ÷ 100 = R$ 1,399.
- +30: R$ 1,399 × 30 × 100% = **R$ 41,97**.
- +50: R$ 1,399 × 50 × 85% = **R$ 59,46**.
- +100: R$ 1,399 × 100 × 70% = **R$ 97,93**.

Calcular com a precisão decimal disponível e arredondar o total final para centavos. O fator é aplicado ao bloco comprado; não é desconto acumulado por compras anteriores. Cada bloco adicional contratado é somado à cota do evento, sem novo brinde. Para volumes muito grandes ou fora dos blocos padrão, elaborar proposta personalizada e negociar valor justo, sem aplicar automaticamente a tabela.

## 7. Segurança e auditoria

O cliente pode consultar a composição e o saldo, mas não pode alterar quantidades, inserir brindes, confirmar pagamentos ou liberar créditos. O servidor calcula e grava os valores; o ledger é append-only; ajustes exigem autorização e motivo. Testes devem incluir compras adicionais em pedidos separados para o mesmo evento e chamadas concorrentes tentando conceder o brinde mais de uma vez.
