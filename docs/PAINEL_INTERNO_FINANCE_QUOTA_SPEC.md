# Painel interno — especificação da área financeira e liberação de convites

**Status:** especificação funcional/técnica para revisão; não é interface implementada nem migration.  
**Branch:** `feature/painel-cliente-mvp`  
**Relacionados:** `ADMIN_PANEL_SPEC.md`, `PAINEL_CLIENTE_PAYMENT_QUOTA_TRANSACTION_DESIGN.md`, `PAINEL_CLIENTE_PHYSICAL_DATA_MODEL.md`.

## 1. Objetivo

Adicionar ao painel interno CELEBRAH uma área vinculada ao pedido/evento que permita registrar marcos financeiros e controlar a liberação de convites do Painel do Cliente. A área é interna; o contratante vê apenas o estágio e o saldo resumido do próprio evento.

A tela não deve ser exibida como operacional até que backend, Auth, permissões, RLS, auditoria e testes E2E estejam concluídos.

## 2. Separação de capacidades

Não inferir autorização financeira apenas a partir dos papéis gerais `owner`, `admin` ou `operator`. O sistema deve verificar capacidades específicas, atribuídas e revogadas por fluxo administrativo auditado.

| Capacidade lógica | Permite | Não permite |
|---|---|---|
| `payments.record_deposit` | registrar sinal recebido e autorizar produção | liberar convites iniciais ou confirmar saldo final automaticamente |
| `production.release_initial_quota` | marcar prontidão operacional e liberar tranche única de 20 | registrar recebimento de dinheiro |
| `payments.confirm_balance` | registrar quitação do saldo e liberar parcela final | alterar o valor contratado ou registrar pagamento por outro tenant |
| `quota.adjust` | registrar compensação autorizada, com motivo e referência | apagar consumo ou editar saldo diretamente |
| `payments.read` | consultar histórico financeiro mínimo do tenant autorizado | inserir, alterar ou excluir eventos financeiros |

A atribuição destas capacidades a cada role geral permanece decisão de governança interna. Até a matriz ser aprovada e implementada, a autorização deve ser negada por padrão. O dono do tenant não recebe capacidade financeira implícita só por ser owner.

## 3. Tela de detalhe do pedido/evento

A área financeira deve exibir, em blocos separados:

### Dados comerciais
- Identificação do pedido e evento.
- Pacote e itens contratados, com snapshot de quantidade e preço.
- Valor total, sinal previsto/recebido e saldo pendente, em BRL.
- Situação do pedido, sem tratar o status geral como prova de quitação.

### Histórico financeiro
- Marco: sinal recebido, saldo do pedido inicial quitado ou pagamento de pedido adicional quitado.
- Valor registrado, se aplicável.
- Referência/observação mínima.
- Ator interno autenticado.
- Data/hora gerada pelo servidor.
- Situação do registro: confirmado ou compensado por evento posterior.
- Não exibir dados bancários completos, cartões, senhas, tokens ou credenciais.

### Quota do evento
- Composição comercial: 100 convites da contratação inicial +20 de brinde único por evento + adicionais efetivamente comprados (sem repetir brinde).
- Quota contratada/acumulada do evento.
- Quota liberada.
- Quota consumida.
- Saldo atualmente disponível para compartilhamento.
- Estágio: aguardando sinal, produção autorizada, convite/painel em preparação, tranche inicial liberada, tranche inicial esgotada/aguardando saldo, saldo confirmado, quota total liberada.
- Datas e atores das liberações.

Os quatro números de quota devem ser exibidos de forma distinta. Não apresentar quota contratada como se estivesse disponível.

## 4. Ações e guardas de interface

### Registrar sinal
Botão visível somente a quem possui `payments.record_deposit`. Exige valor recebido e referência mínima, com confirmação explícita. Após sucesso, mostra registro no histórico e autoriza a produção. Não concede cota.

### Liberar 20 convites iniciais
Botão visível somente a quem possui `production.release_initial_quota`. Só fica habilitado quando:
- sinal registrado;
- convite aprovado/pronto;
- painel do contratante pronto e provisionável;
- quota contratada igual ou superior a 20;
- tranche ainda não liberada;
- pedido/evento ativos e coerentes.

A tela deve apresentar aviso de que esta ação libera exatamente 20 unidades da cota do evento, correspondentes ao brinde único da contratação inicial; a operação não pode ser repetida em pedidos adicionais. Repetições devem mostrar o resultado existente, sem nova concessão.

### Confirmar quitação do saldo
Botão visível somente a quem possui `payments.confirm_balance`. Exige referência/observação mínima e confirmação explícita do operador. Só fica habilitado quando:
- a tranche inicial de 20 foi liberada e os 20 convites foram consumidos, conforme a decisão comercial D-02;
- a quitação foi verificada fora do sistema pela equipe responsável;
- pedido/evento elegíveis;
- saldo ainda não confirmado.

A ação grava o evento financeiro do pedido selecionado e libera automaticamente somente a parcela ainda não liberada daquele snapshot, calculada no servidor. Para o pedido inicial padrão, são os 100 restantes após o gate dos 20; para pedido adicional, somente a quantidade adicional daquele pedido após sua própria quitação. A interface nunca solicita ao operador digitar a quantidade de convites a liberar.

### Ajustar quota/compensar consumo
Fora do fluxo padrão de pagamento. Ação separada, disponível somente a quem possui `quota.adjust`, exige motivo, referência ao evento original e confirmação. Não pode apagar nem editar o registro original. Não devolver crédito automaticamente ao revogar convite.

## 5. Estados e bloqueios visuais

| Situação | Ação disponível | Mensagem para equipe |
|---|---|---|
| Sem sinal | registrar sinal (se autorizado) | Produção ainda não autorizada |
| Sinal recebido; produção em andamento | atualizar produção | O sinal autoriza produzir; ainda não libera convites |
| Convite/painel prontos | liberar 20 (se autorizado) | A primeira liberação é de 20 convites |
| 20 consumidos; saldo pendente | confirmar quitação (se autorizado) | Compartilhamentos bloqueados; rascunhos preservados |
| Saldo quitado | nenhuma segunda confirmação | Quitação registrada; parcela final liberada |
| Pedido cancelado/estornado | bloquear liberações | Encaminhar para tratamento administrativo; não liberar automaticamente |
| Quota contratada menor que 20 | nenhuma liberação automática | Revisão comercial obrigatória |

## 6. Requisitos de segurança e auditoria

- Todas as ações chamam funções server-side; não gravar diretamente do navegador em ledger ou eventos de pagamento.
- Servidor identifica ator a partir da sessão validada; nunca aceitar `recorded_by`, `confirmed_by`, tenant ou role do payload.
- Backend valida a capacidade específica em toda chamada, mesmo que o botão esteja oculto.
- Cada mutação é atômica e idempotente; dupla submissão não duplica pagamento nem crédito.
- A ordem de lock da conta de quota é padronizada entre consumo e concessões.
- A trilha é append-only; correções são eventos compensatórios.
- RLS nega acesso cruzado entre tenants e entre clientes.
- A UI não expõe observações internas à conta do contratante.
- Ações devem ter feedback de sucesso/erro sem revelar detalhes SQL ou dados privados.

## 7. Critérios de aceite

1. Usuário sem `payments.record_deposit` não registra sinal.
2. Usuário sem `production.release_initial_quota` não libera os 20.
3. Usuário sem `payments.confirm_balance` não confirma quitação nem por chamada direta.
4. Usuário sem `quota.adjust` não registra compensação.
5. Contratante não visualiza controles administrativos nem dados financeiros internos.
6. Registrar sinal não aumenta quota liberada.
7. Liberar a tranche inicial cria exatamente 20, uma única vez.
8. Consumir 20 bloqueia novos compartilhamentos e mantém rascunhos editáveis.
9. Confirmar saldo libera apenas a diferença contratada ainda não liberada.
10. Clique duplo e chamadas concorrentes não duplicam evento nem crédito.
11. Pedido cancelado/estornado não recebe novas liberações.
12. Toda ação registra ator, timestamp, pedido/evento, referência/motivo e chave idempotente.
13. Os valores exibidos são consistentes com ledger e eventos financeiros.
14. O histórico não pode ser editado ou apagado pela interface.

## 8. Dependências ainda abertas

- Aprovar a matriz de capacidades por role/membro interno.
- Definir fluxo de atribuição e revogação de capacidades.
- Fechar as decisões comerciais D-02 a D-06 do registro do Painel do Cliente.
- Concluir modelo físico, migration local, pgTAP, RLS, Auth e testes E2E.
- Definir como pedidos cancelados, reembolsados ou parcialmente pagos afetam concessões já realizadas.

## 9. Limites

Esta especificação não implementa botões, permissões, tabelas ou funções. Não registra pagamentos reais. Não altera banco remoto, não publica e não autoriza merge. Qualquer operação financeira real permanece fora do sistema até a implementação e homologação completas.
