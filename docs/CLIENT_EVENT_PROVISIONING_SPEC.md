# Provisionamento reutilizável de projetos de festa — CELEBRAH

**Status:** especificação de arquitetura para implementação futura.  
**Branch de referência:** `feature/painel-cliente-mvp`  
**Objetivo:** criar um processo único e repetível para abrir um painel independente para cada pedido/evento, sem reconstruir o sistema para cada novo cliente.

## 1. Decisão arquitetural

A CELEBRAH mantém uma estrutura central de empresa/equipe (tenant). Cada contratação cria um novo projeto de evento dentro dessa estrutura. **Não criar um tenant novo para Lorenzo, Rafael ou cada contratante.**

O núcleo reutilizável contém autenticação, autorização, painel, convidados, RSVP, controle de quota, histórico, pagamentos, modelos de produção e ferramentas internas. Cada projeto de evento recebe seus próprios dados, conteúdo, permissões e situação comercial.

Exemplo:
- Lorenzo contrata um convite para uma festa: cria-se o projeto/painel do evento Lorenzo.
- Rafael contrata depois: executa-se o mesmo fluxo de provisionamento e cria-se outro projeto/painel Rafael.
- O código, as tabelas e os componentes do painel são os mesmos; os registros e arquivos de cada evento são independentes.

## 2. Entidades e fronteiras

| Entidade | Reutilização / escopo |
|---|---|
| `tenants` | Organização CELEBRAH e sua equipe; não é uma entidade por cliente ou festa |
| `clients` | Cadastro do contratante, reaproveitável quando a identidade estiver confirmada |
| `orders` | Uma contratação/pedido; guarda snapshot comercial |
| `events` | Evento específico contratado |
| `event_client_access` | Vínculo de Auth limitado ao pedido/evento exato |
| `invite_quota_accounts` | Conta estável agregadora de quota por evento; contratos e pagamentos preservam o pedido de origem |
| `invite_quota_ledger` | Histórico financeiro imutável de concessões/compensações |
| `guests` | Convidados/grupos do evento; nunca compartilhados entre eventos |
| Projeto de produção | Briefing, fotos, vídeos, referências, aprovações e entregáveis associados ao evento |

Uma mesma pessoa poderá contratar mais de um evento. Isso gera pedidos/eventos distintos e vínculos de acesso específicos; não amplia automaticamente o acesso a todos os eventos de um tenant.

## 3. Fluxo operacional padrão

1. **Cadastrar/confirmar contratante:** registrar apenas informações fornecidas ou confirmadas. Não fundir cadastros apenas por semelhança de nome ou telefone.
2. **Registrar contratação:** criar pedido e snapshot dos serviços, quantidades, preço e condições efetivamente contratados.
3. **Criar/associar evento:** criar o evento e associá-lo ao pedido. Validar no servidor que ambos pertencem ao mesmo tenant e que `orders.event_id` aponta para esse evento.
4. **Criar projeto de produção:** atribuir identificador estável ao projeto; organizar briefing, mídias, referências, rascunhos, aprovações e entregas sem misturar arquivos de outros eventos.
5. **Preparar acesso do cliente:** verificar identidade e provisionar o vínculo de acesso somente quando o fluxo seguro de primeiro acesso estiver definido. D-06 permanece pendente; não inventar canal de envio nem senha provisória.
6. **Preparar quota:** criar ou recuperar a conta estável agregadora do evento e registrar o snapshot imutável do pedido. A conta agrega todos os pedidos do evento; o snapshot mantém os componentes e a quantidade de cada pedido. A criação da conta não libera convites.
7. **Registrar sinal:** equipe autorizada registra o sinal recebido e autoriza o início da produção; isso não libera quota.
8. **Produzir e revisar:** equipe cria os entregáveis contratados usando os dados e arquivos daquele projeto.
9. **Marcar prontidão:** quando convite e painel estiverem prontos, funcionário autorizado registra a prontidão e libera exatamente 20 convites, desde que a quota contratada seja de pelo menos 20.
10. **Uso inicial e quitação:** após o consumo dos 20, compartilhamentos ficam bloqueados conforme a regra comercial, cuja implementação aguarda D-02. Funcionário com capability financeira confirma a quitação do pedido inicial e o backend libera somente os 100 restantes daquele snapshot. Cada pedido adicional exige confirmação do pagamento daquele próprio pedido e libera somente sua quantidade; quitar o pedido inicial não libera adicionais pendentes.
11. **Concluir e arquivar:** preservar histórico, aprovações e entregáveis conforme política de retenção a definir.

Os marcos de pagamento e quota seguem a especificação transacional vigente. Nenhum estado financeiro deve ser inferido apenas do status genérico do pedido.

## 4. Idempotência e recuperação

O provisionamento deve poder ser repetido sem duplicar projeto, acesso, conta de quota ou concessões.

- Uma restrição única deve impedir mais de uma conta agregadora por tenant/evento. Snapshots e liberações devem ter unicidade por pedido e origem idempotente; a tranche de brinde é única por evento.
- Vínculo de acesso deve ter unicidade e histórico definidos no modelo físico; reativação de acesso continua sujeita à decisão D-05/D-06.
- Repetir a criação do projeto para o mesmo pedido/evento deve retornar o projeto existente ou continuar etapas incompletas, sem gerar um segundo projeto.
- Falha em uma etapa não pode deixar quota liberada ou acesso ampliado indevidamente.
- Provisionamento de dados relacionais deve ser transacional; operações de Storage/arquivos devem usar etapas recuperáveis, com estado e reconciliação, pois não participam da mesma transação PostgreSQL.
- Atores e timestamps devem ser determinados no servidor, não aceitos do navegador.

## 5. Isolamento obrigatório

O isolamento deve ser testado entre dois eventos no mesmo tenant e entre tenants diferentes.

- Contratante Lorenzo acessa apenas o pedido/evento Lorenzo.
- Contratante Rafael acessa apenas o pedido/evento Rafael.
- A equipe CELEBRAH acessa projetos conforme suas permissões internas.
- Alterar `event_id`, `order_id`, `tenant_id`, caminho de arquivo ou payload no navegador não pode ampliar acesso.
- Convidados, RSVP, quota, pagamentos, mídias e aprovações devem sempre ser filtrados pelo evento autorizado.
- Não adicionar contratante à tabela `memberships` como atalho: o membership atual representa acesso operacional ao tenant e pode expor dados de outros clientes.

## 6. Templates e personalização

A estrutura de produção deve usar modelos versionados. Atualizar um template central não pode sobrescrever silenciosamente um projeto já em produção.

- Cada projeto registra a versão do template de briefing/pasta/processo usada na criação.
- Campos e listas padrão podem ser copiados como estrutura; dados do cliente nunca são preenchidos por suposição.
- Convite, mini-filme, música e demais peças são personalizados por evento, conforme pacote, briefing e materiais fornecidos.
- Entregáveis reutilizáveis (componentes, layouts, estilos e automações) pertencem à biblioteca central; conteúdo e aprovações pertencem ao projeto específico.
- Dados de teste devem ser fictícios e identificados como teste; não usar dados de clientes reais em QA.

## 7. Decisões pendentes que bloqueiam partes do fluxo

- **D-02:** marco exato de consumo de quota e semântica de “compartilhado”.
- **D-03:** se revogação pode gerar compensação de quota.
- **D-04:** quem pode ajustar quota e sob qual aprovação.
- **D-05:** política de reativação de convite revogado.
- **D-06:** canal e fluxo de primeiro acesso do contratante.
- Governança: matriz final de atribuição/revogação das capabilities internas.
- Cancelamento, reembolso e efeitos sobre quota já liberada.

Essas pendências não impedem documentar a arquitetura reutilizável, mas impedem ativar as operações correspondentes no backend.

## 8. Critérios de aceite antes de atender clientes

1. Provisionar dois eventos independentes no mesmo tenant usando o mesmo fluxo.
2. Confirmar que cada contratante só acessa seu próprio pedido/evento.
3. Confirmar que uma mesma identidade com dois vínculos só visualiza os eventos explicitamente autorizados.
4. Garantir que quota contratada, liberada, consumida e disponível são independentes por evento.
5. Garantir que retry de provisionamento não duplica registros nem concessões.
6. Garantir que arquivos, mídias, convites e aprovações não cruzam entre projetos.
7. Rodar testes de RLS, grants, Auth, concorrência e E2E com fixtures sintéticas.
8. Demonstrar o fluxo de pagamento faseado: sinal sem quota; prontidão libera 20; consumo dos 20 bloqueia; quitação administrativa libera apenas o restante.
9. Não depender de localStorage para persistência operacional.
10. Manter projeto remoto, publicação, custos e merge bloqueados até autorização explícita.

## 9. Estado atual

Este documento define o desenho reutilizável; não significa que o provisionamento já esteja implementado. O protótipo atual do painel é local e demonstrativo. O schema ainda não possui o vínculo de acesso do contratante, conta/ledger de quota ou trilha estruturada de pagamentos; Auth, Storage privado, funções server-side e fluxo de provisionamento real ainda precisam ser implementados e testados.

**Resultado esperado:** depois de concluída e homologada a plataforma central, abrir o painel de um novo cliente será uma operação de cadastro/provisionamento e produção personalizada — não um novo projeto de programação.
