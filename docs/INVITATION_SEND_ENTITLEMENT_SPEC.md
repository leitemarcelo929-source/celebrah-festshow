# Regra comercial de convidados adicionais — CELEBRAH FESTSHOW

**Status:** regra aprovada em 11/12/2026; implementação inicial adicionada na branch de desenvolvimento; validação CI pendente.
**Ambiente:** somente desenvolvimento local/CI. Não aplicar em banco remoto, não mesclar e não publicar.

## Regra comercial aprovada

- O pacote inclui **100 convidados contratados + 20 convidados bônus CELEBRAH**, totalizando 120 convidados disponíveis desde o início.
- Ao atingir 120 convidados, o contratante precisa adquirir e ativar um bloco adicional antes do próximo cadastro.
- As opções rápidas são de **30, 50 ou 100 convidados**. Para necessidades acima de 100, o contratante pode informar uma quantidade personalizada, sem teto máximo comercial fixo.
- Cada bloco comprado aumenta o limite total pelo número exato de convidados adquirido. Os blocos podem ser contratados novamente conforme a necessidade.
- Sem adicional contratado e ativado, o servidor bloqueia novos cadastros acima do limite vigente.
- O limite deve ser conferido no servidor, nunca apenas no navegador. A operação precisa ser atômica para impedir que cadastros simultâneos ultrapassem o limite.

## Preço dos adicionais

O preço-base é o preço contratado do pacote, congelado no pedido. A fórmula usa esse preço-base como referência proporcional a 100 convidados:

| Bloco adicional | Desconto | Fórmula | Fator do proporcional |
|---:|---:|---|---:|
| 30 convidados | 0% | (preço-base ÷ 100) × 30 | 100% |
| 50 convidados | 15% | (preço-base ÷ 100) × 50 × 85% | 85% |
| 100 convidados ou quantidade personalizada acima de 100 | 30% | (preço-base ÷ 100) × quantidade × 70% | 70% |

Exemplo ilustrativo com preço-base de R$ 200,00:
- 30 convidados: R$ 60,00.
- 50 convidados: R$ 85,00.
- 100 convidados: R$ 140,00.
- 500 convidados adicionais: R$ 700,00.

Esses valores são apenas exemplos matemáticos. Os preços-base reais dos pacotes ainda não foram aprovados/cadastrados; não inventar valores nem ativar cobrança.

## Capacidade após cada contratação

- Pacote inicial: 100 + 20 bônus = 120.
- Inicial + adicional de 30: 150.
- Inicial + adicional de 50: 170.
- Inicial + adicional de 100: 220.
- Contratações adicionais posteriores somam suas quantidades ao limite anterior.

O portal deve apresentar o limite vigente e a quantidade já cadastrada. O limite inicial é 120 (100 incluídos +20 bônus CELEBRAH). Ao atingir o limite, deve permitir contratar +30, +50, +100 ou informar qualquer quantidade acima de 100, mantendo 30% de desconto nesta última faixa. Não deve permitir cadastro excedente até que a contratação adicional esteja registrada e ativada pela equipe.

## O que conta como convidado

- Cada registro ativo na lista do evento conta como um convidado.
- `party_size` (acompanhantes) não multiplica a contagem.
- RSVP, lembretes e reenvios não alteram a contagem.
- Exclusão de um registro libera uma vaga no limite vigente, mas não apaga o histórico de auditoria ou de contratação.
- A regra conta registros cadastrados, não mensagens efetivamente enviadas ou entregues.

## Snapshot contratual e ativação

- O pedido deve preservar snapshot imutável do pacote, preço-base em centavos, 100 convidados incluídos +20 bônus CELEBRAH (120 iniciais), parâmetros do adicional escolhido, quantidade adicional, desconto, valor calculado e limite resultante.
- O preço-base usado no cálculo é o do pedido original; alterações posteriores no catálogo não recalculam contratos antigos.
- Cada adicional precisa de registro próprio, vinculado ao tenant, evento e pedido, com quantidade, preço, fórmula, status e histórico.
- A capacidade adicional só é liberada depois de a equipe registrar a contratação como confirmada/ativa conforme o fluxo comercial aprovado.
- O portal do contratante não pode alterar contrato, preço, desconto ou limite.
- Não presumir pagamento online nem executar cobrança automática: o fluxo de pagamento/baixa ainda precisa ser integrado e testado.
- Mudança posterior deve gerar revisão comercial auditável; nunca sobrescrever silenciosamente pedido pago.

## Implementação na branch de desenvolvimento\n\nO snapshot do evento separa `base_guest_limit = 100` (convidados contratados) e `bonus_guest_limit = 20` (bônus CELEBRAH). A capacidade inicial calculada é 120; adicionais ativos são somados a esse total. O portal recebe os dois valores separadamente, apresenta a composição do limite e mantém a validação no servidor. A solicitação de adicional não libera vagas até a ativação pela equipe. Os testes foram atualizados, mas precisam ser executados novamente no CI após esta alteração.\n\n## Requisitos técnicos antes de ativar

1. Implementar cálculo server-side em centavos inteiros, sem ponto flutuante.
2. Implementar fonte de verdade do limite por evento, com 120 iniciais (100 +20 bônus) mais adicionais confirmados.
3. Fazer a verificação e inserção do convidado de forma transacional/concorrente-segura.
4. Registrar snapshot e auditoria de cada adicional.
5. Impedir que o contratante altere o próprio limite ou marque um adicional como pago/ativo.
6. Não usar `order_items.quantity` como quantidade de convidados; esse campo continua representando unidades comerciais.
7. Não liberar cadastro excedente antes da ativação do adicional.
8. Manter isolamento por tenant, cliente e evento.
9. Não mostrar total final em reais nem ativar vendas até que os preços-base sejam aprovados.

## Testes obrigatórios

- Pacote inicial permite exatamente 120 registros ativos (100 +20 bônus).
- Tentativa de cadastrar o 121º sem adicional é bloqueada.
- Adicional de 30 libera exatamente até 150.
- Adicional de 50 libera exatamente até 170.
- Adicional de 100 libera exatamente até 220.
- Quantidade personalizada de 500, após as contratações anteriores, soma +500 ao limite vigente.
- Mais de um adicional soma corretamente os limites e preserva cada snapshot.
- Quantidade personalizada acima de 100 (ex.: +500) mantém 30% de desconto e não encontra teto fixo de capacidade.
- Sem ativação/confirmacão do adicional, o limite não aumenta.
- Contratante não consegue ativar adicional nem alterar preço/limite.
- Valores de exemplo: base R$ 200,00 resulta em R$ 60,00 (+30) / R$ 85,00 (+50) / R$ 140,00 (+100).
- Arredondamento em centavos para preços-base com frações que exijam arredondamento.
- Contagem não multiplica por `party_size`.
- RSVP, lembrete e reenvio não alteram a contagem.
- Exclusão libera vaga sem apagar auditoria.
- Contratos antigos preservam o preço-base original após alteração do catálogo.
- Revisão não sobrescreve snapshot anterior.
- Duas inserções concorrentes na última vaga não ultrapassam o limite.
- Isolamento entre tenants e eventos.

## Fora do escopo / bloqueios

- Não há limite máximo global; o limite é o total inicial mais os adicionais contratados.
- Não permitir cadastro acima do limite contratado.
- Não inventar preços-base.
- Não ativar cobrança online ou automática sem fluxo aprovado.
- Não aplicar migrações em banco remoto, mesclar a PR ou publicar o portal.
