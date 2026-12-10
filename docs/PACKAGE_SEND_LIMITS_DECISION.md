# Definição dos limites de convites por pacote

**Estado:** pendente de decisão comercial do responsável pela CELEBRAH.  
**Objetivo:** registrar os limites contratados antes de implementar bloqueios automáticos no portal.  
**Regra de segurança:** nenhum limite numérico abaixo está aprovado ou ativo. Não inferir valores a partir do nome do pacote, do preço ou de `order_items.quantity`.

## 1. Matriz para aprovação

Preencher com a quantidade de **convites individuais enviados** incluídos no contrato de cada evento.

| Pacote | Limite de primeiros envios bem-sucedidos | Estado |
|---|---:|---|
| Arte Digital | Sem limite, conforme regra comercial atual | A confirmar no contrato |
| Essencial | Pendente | Não definido |
| Interativo | Pendente | Não definido |
| RSVP | Pendente | Não definido |
| Completo | Pendente | Não definido |
| Premium | Pendente / definido por proposta | Não definido |
| Projeto personalizado | Definido expressamente na proposta | Por contrato |

A faixa de 100 a 300 convites foi mencionada como referência geral para alguns pacotes, mas **não define a quantidade de nenhum pacote individual**.

## 2. O que consome um convite

Proposta técnica para validação:

- Conta uma unidade quando o primeiro envio individual do convite é concluído com sucesso.
- Reenvio do mesmo convite ao mesmo destinatário não consome outra unidade.
- Lembrete não consome outra unidade.
- Uma família ou grupo recebe um convite individual e consome uma unidade, independentemente do número de pessoas listadas nele.
- Tentativa que falha antes da confirmação de envio não consome unidade.
- Excluir e cadastrar novamente o mesmo destinatário não deve zerar ou contornar a contagem.
- Troca de destinatário, correção de telefone, convite duplicado e substituição precisam de regra explícita e trilha de auditoria.

A implementação dependerá de um registro transacional de envios bem-sucedidos e de uma chave de idempotência. Não basta contar linhas atuais da lista de convidados.

## 3. Regras contratuais ainda necessárias

Antes da migração que ativa limites, definir:

1. O limite é por evento e não por cliente/conta?
2. Como tratar pacote personalizado, adicional de convites e upgrade de pacote?
3. Em alteração contratual, o limite substitui o anterior ou soma um adicional?
4. Como tratar cancelamento, reembolso e evento transferido de data?
5. Em piloto gratuito, haverá limite especial ou autorização ilimitada registrada?
6. Quem pode autorizar ajuste manual e como registrar o motivo?
7. Como comprovar que um envio foi bem-sucedido no canal utilizado?

## 4. Critérios técnicos obrigatórios

- Guardar snapshot imutável do limite contratado por evento e revisão contratual.
- Distinguir explicitamente limite finito de ilimitado; não representar ilimitado com zero ou número arbitrário.
- Validar o limite no servidor, nunca somente na interface.
- Fazer verificação e consumo da unidade atomicamente para impedir excesso por envios simultâneos.
- Manter histórico suficiente para impedir que exclusão/recriação de convidados burle o limite.
- Impedir que o cliente altere o próprio limite ou o histórico de consumo.
- Testar limite exato, tentativa acima do limite, reenvio, lembrete, falha, duplicidade, concorrência, upgrade, revogação e isolamento entre eventos.

## 5. Condição para liberar a implementação

Não criar a migração de limites, não ativar bloqueio e não apresentar o portal como pronto enquanto a matriz comercial e as regras acima não estiverem aprovadas. O restante do desenvolvimento pode avançar em componentes que não dependam desses números, mantendo o envio bloqueado até a validação ponta a ponta.

**Custos e ambiente:** manter desenvolvimento em recursos gratuitos; não contratar serviço, não conectar banco remoto e não publicar sem autorização expressa.
