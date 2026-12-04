# Especificação pendente — transições de estado

**Status:** análise técnica/documental. Não implementada, não aprovada como regra comercial e não aplicada a banco remoto.

## Objetivo

Impedir que um usuário com acesso de escrita a uma linha altere diretamente campos de estado para simular publicação, pagamento, produção, entrega ou envio de mensagens. A policy RLS que autoriza escrita operacional por papel não deve, sozinha, autorizar essas transições.

## Superfície identificada

| Entidade | Campo | Estados existentes no schema | Risco se alterado diretamente |
|---|---|---|---|
| `orders` | `status` | `draft`, `awaiting_payment`, `paid`, `in_production`, `delivered`, `cancelled`, `refunded` | Simular pagamento, produção, entrega, cancelamento ou reembolso sem fluxo financeiro/operacional validado |
| `events` | `status` | `draft`, `in_preparation`, `published`, `completed`, `cancelled` | Publicar ou encerrar evento sem validação do conteúdo e dos recursos públicos |
| `invitations` | `status` | `draft`, `preview`, `published`, `archived` | Tornar convite público sem validar token, conteúdo e publicação coordenada |
| `reminder_jobs` | `status` | `queued`, `processing`, `sent`, `failed`, `cancelled` | Marcar mensagem como enviada sem confirmação do provedor ou alterar o estado de processamento |

Campos associados também precisam de controle server-side: `invitations.published_at`, `reminder_jobs.attempts`, `last_error`, `provider_message_id` e quaisquer metadados de pagamento/entrega que venham a ser adicionados.

Há um risco financeiro adjacente: `orders.discount_cents` pode ser alterado por staff fora do rascunho, desde que subtotal e total permaneçam aritmeticamente consistentes. A migration de reconciliação protege a soma, mas não define quando um desconto comercial pode ser alterado. Até existir regra aprovada para ajustes, estornos e reembolsos, a alteração de desconto após sair de `draft` deve permanecer bloqueada.

## Diretriz técnica proposta

1. Não permitir que clientes autenticados façam UPDATE direto dos campos de estado ou metadados reservados ao servidor.
2. Implementar transições por operações server-side estreitas, autenticadas e autorizadas por tenant/papel; cada operação valida o estado atual e o destino.
3. Bloquear transições inválidas e repetidas; usar lock da linha (`SELECT ... FOR UPDATE`) para evitar corridas concorrentes.
4. Gravar a mudança de estado e o registro de auditoria na mesma transação. Identificar ator e tenant a partir do contexto autenticado/confiável, nunca de campos livremente enviados pelo cliente.
5. Separar comandos de negócio de resultados de provedores. Ex.: solicitar envio não equivale a `sent`; somente callback/resposta autenticada do provedor ou reconciliação confiável pode confirmar o envio.
6. Não usar variável de sessão customizada como única barreira de autorização; não aceitar `actor_user_id`, `tenant_id`, papel ou status final como autoridade fornecida pelo cliente.
7. Aplicar idempotência, limites de tentativas, tratamento de timeout e reconciliação para operações externas e financeiras.

## Transições que ainda exigem decisão de produto

Os enums atuais descrevem estados, mas não definem a máquina de estados. Não assumir uma sequência comercial sem decisão explícita. Antes de implementar, definir e aprovar:

- Pedidos: em quais situações é permitido cancelar; quem confirma `paid`; como tratar pagamento parcial, falha, chargeback e reembolso; se um pedido entregue pode ser reembolsado; se há reabertura; e quando descontos podem ser concedidos ou ajustados depois de `draft`.
- Eventos: quando um evento pode ser publicado/cancelado/concluído; se pode voltar a preparação; e quais pré-requisitos de convite e conteúdo são obrigatórios.
- Convites: se `preview` pode retornar a `draft`; se um convite publicado pode ser editado, republicado ou arquivado; e como invalidar tokens antigos.
- Lembretes: quando um job pode ser cancelado/reagendado/reprocessado; como tratar `processing` preso; e quais evidências autorizam `sent` ou `failed`.

Até essas decisões serem documentadas, manter publicação, confirmação de pagamento, conclusão de entrega e envio real desabilitados. Não inventar transições permissivas para preencher lacunas.

## Testes de aceitação obrigatórios (pendentes)

- Cliente autenticado sem privilégio server-side não consegue alterar diretamente `status` nem metadados reservados nas quatro tabelas.
- Descontos não podem ser alterados depois de `draft`, salvo por fluxo explícito de ajuste aprovado e auditado.
- Usuário de outro tenant não consegue solicitar nem observar transição.
- Papel sem autorização não consegue executar a operação.
- Cada transição válida é aceita uma única vez; transição inválida, repetida ou concorrente é rejeitada de forma consistente.
- A auditoria registra ator, tenant, entidade, estado anterior, estado novo, data/hora e identificador de correlação, sem aceitar esses campos como verdade do cliente.
- Falha na auditoria causa rollback da transição.
- Marcar lembrete como `sent` exige confirmação verificável do provedor; retry não duplica mensagens.
- Marcar pedido como `paid` ou `refunded` exige evidência do fluxo financeiro que venha a ser escolhido.
- Testar concorrência, idempotência, falhas parciais, timeout e recuperação.

## Estado atual

As policies `*_write_staff` concedem escrita operacional ampla a `owner`/`admin`/`operator`. A revisão estática identificou que isso inclui campos de estado nas quatro tabelas listadas. A restrição de ciclo de vida existente em pedidos impede algumas operações (ex.: excluir pedido não rascunho e voltar para `draft`), mas não define uma máquina completa nem protege todos os estados e metadados. A correção permanece pendente; não considerar o banco pronto para publicação, pagamento ou envio real.