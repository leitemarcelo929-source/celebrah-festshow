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

**DECISÃO COMERCIAL APROVADA EM 23/12/2026.** A cota é consumida no momento em que o servidor gera o link de compartilhamento do convite, independentemente de o contratante efetivamente enviar a mensagem pelo WhatsApp.

### Regra aprovada
1. A primeira geração do link de compartilhamento de um convite individual consome uma unidade.
2. A primeira geração do link de um convite familiar/grupo consome uma unidade, independentemente do número de pessoas vinculadas (`party_size`).
3. O servidor deve registrar a geração e o consumo como uma operação consistente, com evento de geração, tenant, pedido e convidado ou grupo, ator, instante e chave idempotente.
4. Abrir, consultar, copiar, atualizar a página ou reutilizar/reenviar o mesmo link válido não pode gerar novo consumo.
5. A geração do link não prova que o usuário enviou a mensagem pelo WhatsApp, nem que ela foi entregue ou lida. A interface deve usar linguagem como “link gerado” ou “link disponibilizado”.
6. A operação deve validar no servidor o vínculo do contratante ao evento, o estado do evento e a quota efetivamente liberada. IDs enviados pelo navegador não são autoridade.
7. A geração do link e o registro do consumo devem ser atômicos: se a geração falhar, não pode haver consumo; se o registro do consumo falhar, o link não pode ser liberado como válido.
8. Retentativas e chamadas concorrentes para o mesmo convite/grupo devem resultar em um único consumo inicial e no mesmo link válido, sem duplicidade.
9. Revogação, compensação e geração de novo link após revogação continuam pendentes de D-03/D-04/D-05. Esta aprovação não define devolução automática nem autoriza exceção de quota.

### Consequência técnica
A implementação deverá usar uma identidade de consumo estável por evento e convidado/grupo, além da chave idempotente da requisição. A unicidade de negócio é necessária mesmo quando duas chamadas concorrentes usam chaves de requisição diferentes. O evento de consumo e o histórico de geração devem ser auditáveis e transacionais.

**Impacto da aprovação:** D-02 deixa de ser bloqueio comercial para especificar e testar a geração/consumo inicial. Não autoriza, por si só, migration, SQL, RPC, trigger, policy, grant, Auth, deploy, publicação ou merge. A implementação continua condicionada à revisão técnica, à governança de acesso e às decisões D-03/D-04/D-05 aplicáveis.
 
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

1. **D-02 — concluída comercialmente:** aprovada em 23/12/2026; o marco é a primeira geração do link pelo servidor, com consumo único por convidado/grupo e idempotência. Especificação e testes podem avançar; implementação depende de revisão técnica e autorização.
2. **D-03 e D-04 em conjunto:** política de devolução e autoridade para compensar formam um único controle comercial/financeiro; continuam pendentes.
3. **D-05 depois:** a reemissão após revogação depende de saber se o consumo permanece, se existe compensação e quem pode autorizá-la; continua pendente.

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
| D-02 | Consumo na primeira geração do link pelo servidor; idempotência por convite/grupo | **APROVADA EM 23/12/2026** |
| D-03 | C — sem devolução automática; compensação excepcional auditada | PENDENTE DE APROVAÇÃO |
| D-04 | C — capability granular de compensação, sem privilégio automático por cargo | PENDENTE DE APROVAÇÃO |
| D-05 | B — sem reativação direta; novo registro vinculado e regra de quota explícita | PENDENTE DE APROVAÇÃO |

**Regra de interpretação:** D-02 foi aprovada expressamente pelo responsável pelo negócio em 23/12/2026 e registrada no comentário do PR #21. D-03, D-04 e D-05 continuam pendentes; a aprovação de D-02 não autoriza implementação de banco, permissões, Auth, deploy ou merge.
