# Auditoria de compatibilidade — Painel do Cliente x núcleo de dados

**Data da análise:** 20/12/2026  
**Branch:** `feature/painel-cliente-mvp`  
**Estado:** análise documental; nenhuma migration, banco remoto, Auth ou Storage foi alterado.

## Resultado executivo

O núcleo SQL existente é uma boa base multiempresa, mas **ainda não sustenta o Painel do Cliente com segurança**. Não conectar o protótipo diretamente às tabelas atuais nem liberar acesso de contratantes usando apenas as memberships existentes.

## O que já existe

- `tenants`, `memberships`, `clients`, `events`, `orders` e `order_items`.
- `guests` já representa um registro por pessoa responsável/grupo e contém `party_size`, telefone e estado RSVP.
- `invitations` representa o convite/publicação do evento; possui estado de publicação e hash de token público.
- RLS está habilitada nas tabelas do núcleo; acesso anônimo às tabelas operacionais foi revogado.
- As policies operacionais autorizam membros por **tenant**, com papéis owner/admin/operator para escrita.
- O contrato de provisionamento ainda é somente especificação; não existe função server-side implementada.

## Lacunas que bloqueiam o portal do contratante

### 1. Acesso limitado ao evento contratado
As memberships atuais concedem escopo por tenant, não por evento. As policies de leitura/escrita de `guests`, `events` e demais dados operacionais verificam vínculo com o tenant. Isso é adequado como ponto de partida para equipe interna, mas não comprova que um contratante só veja o evento que contratou.

**Necessário:** modelo explícito de autorização do contratante por evento/pedido, com vínculo verificável no servidor e políticas que não ampliem o acesso aos demais eventos do tenant.

### 2. Estado de envio e consumo da cota
A tabela `guests` não possui estado de entrega/envio, data de envio, ator que confirmou o envio ou trilha de auditoria da transição. Portanto, o banco atual não consegue distinguir rascunho de convite efetivamente enviado.

**Necessário:** registrar a transição de envio de forma auditável e transacional. O cliente não pode atualizar diretamente a cota nem declarar envio sem validação. A operação deve impedir concorrência que ultrapasse o saldo.

### 3. Cota contratada e blocos adicionais
`orders` e `order_items` registram valores e itens, mas o núcleo analisado não contém uma fotografia imutável da quantidade de convites incluída no contrato, do bônus +20 concedido uma única vez, nem dos blocos adicionais +30/+50/+100 autorizados.

**Necessário:** persistir a entitlement/cota autorizada no pedido ou em estrutura vinculada, com origem, quantidade, status e histórico de alterações. A cota-base aprovada é 100 + 20 bônus; blocos adicionais são cumulativos. A contagem comercial é por convite/grupo enviado, nunca por número de pessoas.

### 4. Convite individual/familiar
`guests.party_size` permite contar pessoas separadamente, mas não substitui o registro do envio. A relação entre cada grupo e a publicação do convite precisa ser definida sem confundir o convite mestre do evento com cada destinatário/grupo.

### 5. Auditoria e exclusões
Existe `activity_logs`, mas não há no núcleo uma operação de envio de convite com auditoria obrigatória. Exclusão/edição de destinatários precisa preservar histórico suficiente para explicar consumo, reversões autorizadas e correções, sem apagar silenciosamente evidências.

## Arquitetura recomendada para a próxima etapa

1. Manter `tenants/memberships` para equipe CELEBRAH.
2. Criar autorização específica do contratante vinculada ao pedido e ao evento, sem conceder membership amplo no tenant.
3. Definir a cota contratada a partir do pedido confirmado e guardar sua composição: base 100, bônus +20 único e blocos adicionais efetivamente comprados/aprovados.
4. Representar cada destinatário/grupo como uma unidade de convite; manter `party_size` apenas para o total de pessoas.
5. Implementar envio por função server-side: validar sessão e evento autorizado, conferir cota, gravar estado/data/ator e auditoria na mesma transação.
6. Tratar reenvio, cancelamento, exclusão e correção como operações explícitas e auditáveis; não liberar cota por simples alteração feita no navegador.
7. Criar testes negativos: contratante A não acessa evento B; usuário não autenticado não acessa painel; cota não pode ser forjada; duas marcações simultâneas não excedem o saldo; rascunho não consome cota; família com várias pessoas consome um convite.

## Sequência de implementação

- [x] Localizar e revisar migrations, modelo de dados e especificação de provisionamento.
- [x] Identificar lacunas de autorização por evento e controle de cota/envio.
- [ ] Definir contrato de dados e transições de estado do convite enviado.
- [ ] Projetar autorização do contratante por pedido/evento.
- [ ] Escrever testes pgTAP para isolamento por evento, cota e concorrência.
- [ ] Só então propor migration e implementação server-side.
- [ ] Implementar Auth/portal e executar E2E em ambiente local descartável.
- [ ] Revisão de segurança e homologação antes de qualquer publicação.

## Limites e segurança

Esta auditoria não cria tabelas, policies, usuários, buckets ou projeto Supabase. Nenhuma credencial foi solicitada ou alterada. A implementação deve continuar em ambiente local/teste até haver autorização explícita para qualquer recurso remoto ou custo.
