# Roteiro de QA — protótipo do Painel do Cliente

**Ambiente:** protótipo local/navegador, dados exclusivamente fictícios.  
**Limite:** este roteiro valida regras de interface; não valida autenticação, backend, RLS, envio real nem persistência entre dispositivos.

## Casos de teste

| ID | Cenário | Resultado esperado |
|---|---|---|
| UI-01 | Abrir o protótipo em desktop | Cards, tabela e formulário aparecem sem sobreposição |
| UI-02 | Abrir em largura mobile | Cards reorganizam e formulário/tabela permanecem utilizáveis |
| CNT-01 | Carregar os dados demonstrativos | Somente registros com delivery=sent entram na cota |
| CNT-02 | Criar um novo grupo de 4 pessoas | Registro nasce como rascunho; cota não aumenta; pessoas aumentam em 4 |
| CNT-03 | Marcar esse grupo como enviado | Cota aumenta em 1; pessoas não mudam |
| CNT-04 | Tentar reverter um convite enviado para rascunho | A ação não é oferecida ao contratante; o consumo permanece registrado |
| CNT-05 | Tentar marcar enviado com 120 já enviados | Ação é bloqueada |
| CNT-06 | Editar o número de pessoas de um grupo | Cota não muda; total de pessoas é recalculado |
| RSVP-01 | Alterar RSVP para confirmado | Total de presenças confirmadas reflete pessoas do grupo, não número de convites |
| RSVP-02 | Alterar RSVP de convite em rascunho | Não entra nos indicadores de respostas dos convites enviados |
| CRUD-01 | Editar nome/telefone | Tabela reflete os dados editados |
| CRUD-02 | Excluir rascunho | Registro desaparece sem alterar a cota |
| SEC-02 | Tentar excluir convite enviado | A ação não é oferecida ao contratante; o histórico/consumo permanece protegido |
| SEC-03 | Informar texto contendo marcação HTML no nome | O conteúdo aparece como texto; nenhum elemento HTML é criado ou executado |
| CRUD-03 | Editar convite enviado | Dados editáveis são atualizados sem reverter envio nem alterar consumo |
| RSVP-03 | Alterar RSVP de rascunho | Indicadores de convites enviados permanecem inalterados |
| WA-02 | Abrir WhatsApp com mensagem personalizada | URL recebe a mensagem codificada; isso não comprova entrega |
| WA-03 | Abrir WhatsApp e não confirmar compartilhamento | Registro permanece como rascunho e cota não é consumida |
| WA-04 | Usar telefone brasileiro de 10 ou 11 dígitos | Link direto do WhatsApp recebe prefixo +55 |
| WA-01 | Abrir compartilhamento | WhatsApp abre com a mensagem preenchida; o protótipo não comprova entrega |
| SEC-01 | Tentar usar o protótipo como cliente real | Não permitido; não há login nem backend |

## Evidência de execução automatizada — 22/12/2026

- Playwright/Chromium: **12 testes aprovados, 0 falhas** (GitHub Actions run #54, commit `bcdf279`). Valida somente o protótipo de navegador e dados fictícios.
- Supabase local descartável: migrations aplicadas com sucesso e **102 testes pgTAP aprovados em 6 arquivos** (GitHub Actions run #669, commit `bcdf279`).
- Os testes de banco existentes validam o schema e contratos atuais; **não representam ainda** testes do novo acesso de contratante, RLS por evento, Auth real, concorrência de consumo ou integração real com WhatsApp.
- Nenhum banco remoto foi alterado e nenhuma publicação foi realizada.

## Casos pendentes — liberação faseada de quota

Os testes abaixo ainda precisam ser implementados no backend e no painel administrativo; não são cobertos pelos 12 testes atuais do protótipo:

- Sinal registrado autoriza produção, mas não libera quota completa.
- Painel e convite prontos: equipe libera exatamente 20 convites iniciais, uma única vez.
- Após consumir 20, bloquear novos compartilhamentos e preservar rascunhos.
- Contratante e operador sem permissão financeira não conseguem registrar quitação.
- Operador com permissão financeira registra quitação do saldo, com ator, data/hora e referência, e libera o restante na mesma transação.
- Repetição da confirmação não duplica créditos.
- Pacote-base total de 120: 20 iniciais + 100 após quitação; blocos contratados entram no saldo final.

## Observações para a homologação
- A confirmação manual de enviado é apenas um recurso de demonstração; o produto final deve registrar o estado por operação confiável e auditável.
- Convites enviados não podem ser revertidos para rascunho nem excluídos pelo contratante; correções e eventuais estornos exigem operação da equipe, motivo e auditoria.
- O link [LINK DO CONVITE] é placeholder. Não existe URL real de convite nesta versão.
- A cota de 120 é fixture de demonstração. No produto final, a quantidade deve ser lida do pedido confirmado no backend e jamais definida pelo navegador.
- A versão atual usa localStorage, portanto os dados ficam somente naquele navegador/dispositivo.
- O teste de cota esgotada usa 120 registros fictícios enviados e confirma que o novo rascunho permanece como rascunho.
- O teste SEC-03 usa uma marcação HTML fictícia e verifica que ela não é interpretada como elemento da página.
- CRUD-03 verifica que a edição de um convite enviado preserva seu estado e o consumo da cota.
- RSVP-03 verifica que a resposta de um rascunho não entra nos indicadores de convites enviados.
- WA-02 valida a URL de compartilhamento com mensagem codificada, sem abrir nem enviar mensagem real.
- WA-03 verifica que abrir o fluxo sem confirmar o compartilhamento não altera o estado nem consome cota.
- O botão por convidado abre uma mensagem personalizada com o nome e o telefone informado; a confirmação posterior registra a declaração do contratante, não a entrega técnica pelo WhatsApp.
- WA-04 verifica que números brasileiros locais com 10 ou 11 dígitos recebem o código de país 55; números já internacionais permanecem sem prefixo adicional.
- Não inserir nomes, telefones ou qualquer dado pessoal real.


### Casos complementares da regra faseada

| ID | Cenário | Resultado esperado | Estado |
|---|---|---|---|
| PAY-11 | Registrar sinal recebido | Autoriza produção; saldo liberado ao cliente permanece zero | A implementar |
| PAY-12 | Equipe marca convite e painel prontos | Concede 20 convites iniciais uma única vez | A implementar |
| PAY-13 | Contratante tenta editar pagamento ou estágio | Acesso negado; nenhuma concessão criada | A implementar |
| PAY-14 | Após bloqueio, cliente abre/edita rascunho | Rascunho e dados são preservados; compartilhamento continua bloqueado | A implementar |
| PAY-15 | Operador financeiro confirma quitação duas vezes | Restante é liberado uma única vez; segunda chamada é idempotente | A implementar |
| PAY-16 | Duas sessões tentam consumir o 20º crédito | Apenas uma confirmação vence; saldo não fica negativo | A implementar |
| PAY-17 | Um evento tem blocos adicionais contratados | Parcela final inclui exatamente os blocos autorizados no pedido | A implementar |
| PAY-18 | Dois pedidos/eventos diferentes usam o mesmo fluxo | Saldos, pagamentos e auditoria permanecem isolados | A implementar |

### PAY-19 — Integridade da concessão faseada

| ID | Cenário | Resultado esperado | Estado |
|---|---|---|---|
| PAY-19 | Pedido com total contratado inferior a 20 | Sistema não libera mais que o contratado; operação inicial é recusada e encaminhada à validação comercial | A implementar |
| PAY-20 | Duas confirmações administrativas simultâneas | Uma única concessão final; ambas recebem estado consistente; ledger não duplica | A implementar |
| PAY-21 | Confirmar pagamento com pedido/evento incompatível | Operação recusada; nenhum ledger ou auditoria é gravado | A implementar |
| PAY-22 | Consultar painel após bloqueio | Cliente vê motivo/etapa e saldo liberado, sem poder editar dados financeiros | A implementar |
| PAY-23 | Pedido cancelado ou estornado antes da liberação final | Concessão final não ocorre; caso exige regra comercial/operacional e auditoria | Pendente de decisão |
