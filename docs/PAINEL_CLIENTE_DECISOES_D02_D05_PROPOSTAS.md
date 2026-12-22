# Painel do Cliente — propostas de decisão D-02 a D-05

**Data:** 22/12/2026  
**Status:** propostas para deliberação do responsável pelo negócio; **nenhuma decisão abaixo está aprovada**.  
**Branch de destino:** `feature/painel-cliente-mvp`  
**Objetivo:** transformar as pendências de consumo, revogação, compensação e reativação em escolhas comerciais explícitas, com impactos operacionais e técnicos.

## 1. Limites que permanecem válidos

- D-01 continua aprovada: sinal autoriza produção; após convite e painel prontos, a equipe libera 20 convites iniciais; consumidos os 20, o compartilhamento bloqueia até confirmação administrativa da quitação; o saldo correspondente é então liberado.
- A contratação inicial padrão permanece 100 convites +20 de brinde único por evento.
- Um destinatário ou grupo corresponde a uma unidade de convite; quantidade de pessoas no grupo não altera o consumo.
- Rascunhos e edição não consomem quota.
- Reenvio do mesmo convite não deve consumir uma segunda unidade, desde que seja realmente o mesmo convite/destinatário e não uma nova contratação ou novo destinatário.
- Nenhuma das propostas libera implementação de consumo, revogação ou reativação antes da aprovação formal da decisão correspondente.
- Nenhuma recomendação altera o banco remoto ou autoriza migrations, grants, policies, RPCs, Auth, deploy ou merge.

## 2. D-02 — Marco que consome um convite

### Problema
Abrir o WhatsApp não prova que a mensagem foi enviada ou entregue. Sem integração oficial que forneça confirmação confiável, o sistema não deve afirmar que o WhatsApp entregou a mensagem.

### Opções

| Opção | Marco de consumo | Vantagem | Risco/limitação |
|---|---|---|---|
| A | Ao clicar em “Compartilhar no WhatsApp” | Simples e automatizável no painel | Pode consumir mesmo se o usuário cancelar antes de enviar |
| B | Após voltar ao painel e confirmar “Compartilhei o convite” | Evita consumir quando o usuário apenas abre e cancela o WhatsApp; linguagem honesta | É uma declaração do usuário, não prova técnica de entrega |
| C | Confirmação por operador CELEBRAH | Maior controle humano | Alto trabalho operacional e demora; operador também não prova entrega sem evidência externa |

### Recomendação técnica/comercial para o MVP
**Opção B.** O painel abre o compartilhamento e, ao retornar, apresenta a confirmação explícita “Compartilhei o convite”. Só depois da confirmação registra um evento de consumo. O estado exibido deve ser “compartilhamento confirmado pelo usuário” ou “marcado como enviado”, nunca “entregue pelo WhatsApp”.

### Regras de proteção propostas
1. Um único consumo por convite/destinatário dentro do evento.
2. O consumo é registrado no servidor, com ator, instante, evento, destinatário e chave idempotente.
3. Duplo clique, duas abas ou chamadas concorrentes não podem consumir duas unidades.
4. Fechar/cancelar o WhatsApp sem confirmar não consome.
5. Reenvio do mesmo convite não consome outra unidade.
6. Se o cliente confirmar por engano, a correção não apaga o evento: segue D-03/D-04 e exige compensação autorizada.

**Impacto de aprovação:** libera a definição do evento de consumo e os testes de idempotência/concorrência; não libera, por si só, grants nem a implementação antes de fechar as autoridades internas.

## 3. D-03 — Revogação devolve a unidade?

### Opções

| Opção | Tratamento | Vantagem | Risco/limitação |
|---|---|---|---|
| A | Nunca devolver automaticamente | Evita abuso e mantém regra simples | Erro operacional comprovado pode prejudicar o cliente |
| B | Devolver automaticamente ao revogar | Simples para o cliente | Permite ciclos de revogação/recriação para contornar a quota |
| C | Não devolver automaticamente; permitir compensação excepcional auditada | Equilibra proteção e correção de erro real | Exige autoridade específica e processo de revisão |

### Recomendação
**Opção C.** Revogar não devolve crédito automaticamente. Uma compensação excepcional só pode ocorrer quando a CELEBRAH comprovar erro operacional próprio ou duplicidade técnica. Arrependimento, troca de nome ou desistência do convidado não geram crédito automático.

### Regras de proteção propostas
- Revogação preserva o consumo original e acrescenta um evento de revogação.
- Compensação cria novo lançamento positivo no ledger, referenciando o consumo original; nunca altera ou apaga o histórico.
- A justificativa deve identificar o erro, a evidência e o responsável.
- Repetir a mesma compensação deve ser idempotente; compensar duas vezes o mesmo consumo deve ser impossível.
- Se não houver prova suficiente, não conceder compensação.

**Impacto de aprovação:** define a política comercial de estorno de unidade; a implementação depende também de D-04.

## 4. D-04 — Quem pode corrigir/devolver crédito?

### Opções

| Opção | Autoridade | Vantagem | Risco/limitação |
|---|---|---|---|
| A | Qualquer administrador do sistema | Operação simples | Privilégio amplo e mistura de administração técnica com decisão comercial |
| B | Pessoa financeira designada, sem capability granular | Responsabilidade identificável | Cargo/função pode mudar; permissões difíceis de limitar por operação |
| C | Funcionário CELEBRAH com capability específica de compensação de quota | Menor privilégio, auditoria e separação de funções | Exige catálogo, custodiante e governança de grants aprovados |

### Recomendação
**Opção C.** Somente funcionário autenticado e formalmente autorizado por capability granular poderá lançar compensação. A capability deve ser criada/definida no catálogo após aprovação da governança; este documento não inventa nome definitivo, não concede grant e não presume que owner/admin/operator tenha essa permissão.

### Controles mínimos propostos
- motivo obrigatório e categoria padronizada;
- referência ao consumo original e ao evento/pedido;
- evidência de erro operacional ou duplicidade;
- ator e timestamp gerados/validados no servidor;
- chave de idempotência;
- ledger append-only;
- auditoria independente da projeção de saldo;
- bloqueio de autoaprovação quando a governança exigir segregação.

**Impacto de aprovação:** permite especificar a autoridade e os testes; a ativação continua bloqueada até aprovação de D-08/D-10 e da governança de capabilities aplicável.

## 5. D-05 — Reativar convite revogado?

### Opções

| Opção | Tratamento | Vantagem | Risco/limitação |
|---|---|---|---|
| A | Permitir reativar diretamente o registro revogado | Fácil e rápido | Reescreve a história operacional e pode gerar dúvida sobre consumo |
| B | Proibir reativação direta; criar novo registro/compartilhamento | Histórico claro | Pode parecer novo consumo se a regra não distinguir reposição |
| C | Permitir operação administrativa explícita de restauração, vinculada ao registro revogado, com validação de quota e auditoria | Rastreabilidade e controle | Mais complexa e depende de D-03/D-04 |

### Recomendação para o MVP
**Opção B, com regra explícita de não duplicar consumo para reenvio do mesmo convite ainda válido.** O registro revogado não é reescrito. Se for necessário convidar novamente a mesma pessoa/grupo após revogação, o sistema deve criar um novo evento de compartilhamento vinculado ao histórico anterior e aplicar uma regra clara de quota: não cobrar outra unidade quando for mera correção/reemissão do mesmo convite por erro CELEBRAH comprovado; nos demais casos, exigir decisão/compensação conforme D-03/D-04 antes de liberar.

A proposta não permite contornar o bloqueio dos 20 iniciais nem liberar envio sem saldo. Não permitir reativação direta no MVP reduz a ambiguidade até que o fluxo administrativo esteja testado.

### Controles mínimos propostos
- conservar registro e motivo da revogação;
- vincular o novo registro ao anterior;
- manter identidade do destinatário/grupo e trilha de alterações;
- impedir que um usuário crie registros sucessivos para contornar limite;
- não alterar consumo ou saldo no frontend;
- qualquer exceção de quota deve passar pela compensação auditada de D-03/D-04.

**Impacto de aprovação:** define o comportamento de reemissão; a implementação depende de D-02, D-03 e D-04.

## 6. Dependências e ordem de decisão

1. **D-02 primeiro:** sem marco de consumo, não há como implementar compartilhamento, bloqueio após os 20 ou testes de saldo.
2. **D-03 e D-04 em conjunto:** política de devolução e autoridade para compensar formam um único controle comercial/financeiro.
3. **D-05 depois:** a reativação depende de saber se o consumo permanece, se existe compensação e quem pode autorizá-la.

## 7. O que continua bloqueado mesmo após estas propostas

- Consumo efetivo de convite e mudança de saldo.
- Compartilhamento real pelo portal e integração de WhatsApp.
- Revogação/compensação com efeito sobre quota.
- Reativação/reemissão com efeito sobre quota.
- Migrations, RPCs, triggers, policies e grants dessas operações.
- Auth/onboarding real do contratante (D-06).
- Governança interna de QA, custodiante, quitação e validade de grants (D-07 a D-10).

## 8. Registro de aprovação

| Decisão | Proposta recomendada | Estado |
|---|---|---|
| D-02 | B — confirmação explícita pelo usuário após abrir WhatsApp | PENDENTE DE APROVAÇÃO |
| D-03 | C — sem devolução automática; compensação excepcional auditada | PENDENTE DE APROVAÇÃO |
| D-04 | C — capability granular de compensação, sem privilégio automático por cargo | PENDENTE DE APROVAÇÃO |
| D-05 | B — sem reativação direta; novo registro vinculado e regra de quota explícita | PENDENTE DE APROVAÇÃO |

**Regra de interpretação:** silêncio, continuidade do trabalho ou aprovação deste documento como material de estudo não equivalem à aprovação comercial das opções. O responsável pelo negócio deve aprovar, rejeitar ou alterar cada decisão antes da implementação.
