# Central de Projetos por Cliente — especificação funcional e matriz de lacunas

**Data:** 22/12/2026  
**Branch de referência:** `feature/painel-cliente-mvp`  
**Status:** proposta documental; não implementada.  
**Escopo desta revisão:** mapear o schema e os documentos existentes e definir uma organização única por contratação/evento, sem criar estruturas duplicadas.

## 1. Objetivo

A Central de Projetos será o espaço operacional de cada contratação, conectado ao cadastro do cliente, pedido, evento, briefing, arquivos, tarefas, versões, aprovações e entregas.

A equipe deve conseguir responder, sem procurar informações em conversas dispersas:
- O que foi contratado e qual é o escopo vigente?
- Quais informações e materiais foram recebidos?
- O que ainda falta confirmar?
- Quem está responsável por cada atividade e qual é o prazo?
- Qual versão do convite/peça está em produção, em revisão ou aprovada?
- Quais correções foram solicitadas e em qual versão?
- O que já foi entregue, quando e por qual canal?
- Quais pendências impedem a próxima etapa?

A Central não substitui o Painel do Contratante, o financeiro, o controle de quota ou o catálogo. Ela organiza o trabalho de produção e apresenta referências a esses domínios.

## 2. Princípios de arquitetura

1. **Um projeto operacional por contratação/evento**, usando o mesmo núcleo da CELEBRAH; não criar tenant por cliente.
2. **Evento como fronteira de isolamento de conteúdo e materiais.** O pedido vinculado define escopo comercial e snapshots contratados.
3. **Não duplicar fontes de verdade.** Cliente permanece em `clients`; evento em `events`; contratação em `orders`/`order_items`; arquivos registrados em `media_assets`; tarefas em `production_tasks`.
4. **Separar estado de tarefa, artefato, revisão, QA, pedido, financeiro, quota e entrega.** Um único status genérico não representa todos esses estados.
5. **Histórico relevante é append-only ou versionado.** Não sobrescrever uma aprovação, uma revisão ou um registro de entrega para simular o passado.
6. **Escopo comercial congelado.** Mudanças de pacote, quantidade, preço ou prazo contratado exigem processo comercial próprio e snapshot/aditivo, não edição silenciosa do projeto.
7. **Acesso mínimo.** Equipe interna segue o modelo de membership/capabilities em revisão; contratante recebe somente acesso explícito ao pedido/evento autorizado. Não usar membership de tenant para contratante.
8. **Dados reais somente quando fornecidos ou confirmados.** Campos não informados permanecem pendentes; fixtures fictícias são identificadas como teste.
9. **Arquivos privados por padrão.** O registro em banco não significa que upload, preview público ou compartilhamento já estejam habilitados.
10. **Templates versionados.** Alterar o modelo central não modifica projetos existentes.

## 3. O que existe hoje — verificação das migrations da branch

| Área | Estrutura existente | O que ela cobre | Limite confirmado |
|---|---|---|---|
| Contratante | `clients` | Nome, e-mail, telefone, observações internas | Não é briefing e não guarda histórico de alterações por campo |
| Evento | `events` | Tipo, tema, datas, local, endereço, mapa e notas internas | Não organiza etapas de produção ou aprovações |
| Comercial | `orders`, `order_items` | Pedido, status geral, valores e snapshot de itens | Não substitui o escopo operacional detalhado nem aditivos de quota |
| Convite | `invitations` | Conteúdo JSON, slug, status, hash de token e publicação | Não há histórico formal de revisões/aprovações por versão |
| Convidados | `guests` | Pessoas/grupos, telefone, RSVP e tamanho do grupo | Não é a biblioteca de materiais nem o registro completo de compartilhamento |
| Arquivos | `media_assets` | Tenant/evento, bucket/caminho, tipo, texto alternativo e visibilidade | Não há briefing de upload, categoria operacional, revisão, aprovação ou entrega; Storage permanece sem bucket/policy implementados |
| Tarefas | `production_tasks` | Título, descrição, status, responsável, prazo, conclusão e arquivamento | Não tem order/snapshot, tipo de marco, dependências, checklist, artefato ou evidência de QA |
| Auditoria | `activity_logs` | Ação, ator, entidade, detalhes e timestamp | Log genérico não substitui histórico de revisão, comentários, aprovação ou comprovante de entrega |
| Acesso | `memberships` | Papel de equipe por tenant | Não autoriza contratante por evento; portal ainda não possui acesso real |
| Entrega | — | — | Não foi localizada entidade dedicada de entregáveis/entrega/recibo |
| Briefing | — | — | Não foi localizada entidade dedicada de briefing e respostas versionadas |
| Revisões | — | — | Não foi localizada entidade dedicada a versões de artefato, comentários e decisão de aprovação |

**Conclusão:** não criar outra tabela de clientes, eventos, arquivos ou tarefas. As lacunas devem ser resolvidas por especificações complementares e, somente após revisão de compatibilidade, por extensões aditivas e vinculadas às entidades existentes.

## 4. Conceito de projeto e chave de escopo

O projeto é uma visão operacional derivada da contratação e do evento, não uma nova identidade de cliente.

**Escopo mínimo obrigatório para qualquer dado de produção:**
- `tenant_id`;
- `event_id`;
- `order_id` quando o dado depender do escopo contratado;
- referência ao snapshot/versão contratual quando a operação comprovar obrigação comercial.

A relação pedido–evento–cliente precisa respeitar a integridade composta já apontada em `PAINEL_CLIENTE_ORDER_EVENT_CLIENT_INTEGRITY.md`. Não presumir que o vínculo atual entre pedido e evento garanta que ambos pertencem ao mesmo cliente: a revisão de integridade identificou essa lacuna dentro do mesmo tenant.

Um mesmo cliente pode ter mais de um evento; cada evento mantém briefing, materiais, tarefas, versões e entregas independentes. Um projeto não pode consultar arquivos ou dados de outro evento só porque o cliente ou tenant é o mesmo.

## 5. Organização funcional da Central

### 5.1 Resumo do projeto
- Identificação do evento e contratante.
- Pedido(s) associados e referência ao escopo contratado.
- Etapa operacional atual, exibida como resumo derivado e não como estado autoritativo único.
- Responsável interno, datas relevantes e pendências críticas.
- Indicadores: briefing pendente, materiais pendentes, tarefas atrasadas, revisões aguardando resposta e entregas pendentes.

### 5.2 Briefing
O briefing deve ser estruturado por seções versionadas de template, com respostas e status por campo.

Seções sugeridas para configuração do template:
- dados do evento;
- tema, estilo e referências visuais;
- textos obrigatórios do convite;
- informações de local e horário;
- materiais enviados pelo contratante;
- preferências e restrições;
- dados ainda aguardando confirmação.

Cada resposta deve distinguir: não solicitado, solicitado, recebido, confirmado, não aplicável e pendente de esclarecimento. O sistema não deve preencher automaticamente dados ausentes. Alterações relevantes precisam preservar a versão anterior e registrar ator/data.

### 5.3 Biblioteca de materiais
A Central deve apresentar os arquivos vinculados ao evento, usando `media_assets` como registro de referência existente. A experiência poderá organizar visualmente por categoria (ex.: fotos, vídeos, logotipo, referência, documento, áudio), mas essas categorias ainda não são colunas existentes e não devem ser tratadas como implementadas.

Cada material deverá futuramente apresentar:
- nome de exibição seguro;
- tipo e tamanho validados;
- categoria e finalidade;
- autor/origem (cliente ou equipe), quando verificável;
- data de recebimento;
- estado de validação;
- vínculo ao evento e, se aplicável, ao briefing/entregável.

Não armazenar URL assinada de longa duração como se fosse autorização permanente. Seguir integralmente `STORAGE_SECURITY_SPEC.md`. Upload e acesso permanecem bloqueados até implementação e testes do Storage privado.

### 5.4 Tarefas e fluxo de produção
Manter `production_tasks` como lista de trabalho. Não convertê-la em máquina de estados do projeto.

A Central poderá agrupar tarefas por etapa operacional, por exemplo:
- briefing e conferência;
- preparação de materiais;
- criação;
- revisão interna;
- revisão do contratante (quando prevista no pacote/contrato);
- ajustes;
- QA;
- preparação de entrega;
- encerramento.

Esses grupos são organização visual. O tipo formal de marco, evidência e transição precisa de contrato próprio antes de implementação. Tarefa concluída não prova que um artefato foi aprovado, que o painel passou em QA, que quota foi liberada ou que houve entrega.

### 5.5 Artefatos e revisões
Cada artefato produzido (convite, imagem, vídeo, música ou outro entregável contratado) deve possuir identidade estável e versões imutáveis.

Uma revisão deve permitir identificar:
- artefato e projeto/evento;
- número/identificador da versão;
- referência ao arquivo exato;
- hash/digest do conteúdo quando tecnicamente disponível;
- autor e timestamp;
- motivo da revisão;
- estado de revisão interna;
- comentários/correções vinculados àquela versão.

Não substituir arquivo aprovado por upload no mesmo caminho. A regra de Storage prevê novo asset UUID para cada versão. Uma nova versão não apaga nem reescreve a anterior.

### 5.6 Aprovações
Aprovação deve apontar para uma versão específica, nunca apenas para o artefato genérico. Deve distinguir:
- aprovação interna de QA;
- aprovação do contratante, somente quando exigida pelo pacote/contrato e pelo fluxo definido;
- rejeição ou pedido de correção;
- autor da decisão, timestamp e observação.

Não inventar obrigação de aceite formal do cliente para todos os pacotes. A exigência de aprovação externa depende do escopo comercial aprovado. Aprovação de peça não equivale a pagamento, liberação de quota ou publicação.

### 5.7 Entregas
Um registro de entrega deverá apontar para o artefato/versão exata, destinatário autorizado, canal efetivamente utilizado, ator, timestamp e evidência mínima de disponibilização. Não afirmar que WhatsApp/e-mail entregou tecnicamente sem retorno verificável do provedor.

O projeto deve diferenciar: preparado, disponibilizado/entregue conforme evidência, falha de entrega, substituído por nova versão e encerrado. A semântica final e retenção da evidência exigem política própria.

## 6. Acesso por perfil e separação de dados

| Ator | Acesso pretendido | Limites |
|---|---|---|
| Equipe CELEBRAH | Projetos do tenant conforme capability e atribuição | Cargos genéricos não concedem automaticamente poderes financeiros, de quota ou QA |
| Responsável de produção | Tarefas e materiais dos eventos atribuídos, conforme autorização aprovada | Não confirma pagamento nem libera quota por padrão |
| QA autorizado | Artefatos/revisões e evidências de QA no escopo autorizado | Não executa automaticamente liberação CAP-06 |
| Contratante | Visão do próprio pedido/evento: briefing permitido, materiais que lhe cabem, prévias, solicitações e entregas | Sem acesso a notas internas, outros eventos, financeiro interno, auditoria interna, quota/ledger bruto ou Storage de outros projetos |
| Público/convidados | Somente recursos públicos explicitamente publicados e validados | Sem acesso à Central ou tabelas operacionais |

O modelo detalhado de acesso do contratante permanece subordinado a `PORTAL_CLIENTE_ACCESS_MODEL.md`, `PAINEL_CLIENTE_PHYSICAL_DATA_MODEL.md`, `PAINEL_CLIENTE_RLS_GRANTS_MATRIX.md` e decisões pendentes D-02 a D-10.

## 7. Fluxo operacional proposto

1. Criar/confirmar cliente com dados fornecidos.
2. Registrar pedido e snapshot comercial.
3. Criar/associar evento e validar pedido–evento–cliente.
4. Abrir o projeto de produção como visão/registro vinculado ao evento e pedido.
5. Aplicar uma versão de template de briefing; campos vazios ficam pendentes.
6. Solicitar e receber materiais por fluxo de Storage seguro, quando implementado.
7. Distribuir tarefas e responsáveis.
8. Criar artefatos e versões.
9. Executar revisão interna e registrar QA sobre a versão exata.
10. Encaminhar prévia ao contratante somente pelo canal e pacote efetivamente suportados.
11. Registrar comentários/correções sem sobrescrever versões.
12. Repetir produção e QA nas versões alteradas.
13. Preparar entrega e registrar evidência da disponibilização.
14. Encerrar/arquivar conforme política de retenção aprovada.

A liberação dos 20 convites continua regida pelo contrato de prontidão e pela decisão D-01; a Central apenas exibe referências às evidências correspondentes. Não executar liberação de quota a partir de tarefa genérica concluída.

## 8. Matriz de lacunas e dependências

| ID | Lacuna | Situação atual | Próximo requisito | Bloqueio/dependência |
|---|---|---|---|---|
| CP-01 | Visão unificada do projeto | Dados dispersos em entidades existentes | Especificar consulta agregada por evento/pedido | Integridade pedido–evento–cliente |
| CP-02 | Briefing estruturado | Não localizado no schema | Modelo de template, respostas e versões | Definir campos mínimos e retenção |
| CP-03 | Materiais por categoria | `media_assets` guarda referência básica | Metadados/categoria e validação | Storage privado e limites ainda não implementados |
| CP-04 | Tarefas | `production_tasks` existe | Melhorias de vínculo a pedido e agrupamento, sem virar gate | Revisar capability e políticas atuais |
| CP-05 | Artefatos versionados | `invitations` guarda conteúdo atual | Identidade de artefato e versões imutáveis | Definir tipos de entregáveis e vínculo ao Storage |
| CP-06 | Comentários/correções | Não localizado fluxo dedicado | Comentários por revisão e autoria | Definir visibilidade interna/externa e retenção |
| CP-07 | Aprovação de versão | Não localizada | Decisão append-only por versão e ator autorizado | Distinguir QA interno e aceite contratual |
| CP-08 | Evidência de QA | Contrato de prontidão já especifica evidências próprias | Reutilizar `event_readiness_evidence` proposta onde aplicável | D-07/CAP-23 e gates permanecem pendentes |
| CP-09 | Entrega | Não localizada entidade dedicada | Registro de entrega por artefato/versão | Definir evidência, canal e retenção |
| CP-10 | Dependências entre tarefas | Não localizadas | Dependências explícitas ou checklist com critérios | Evitar inferir gates por status genérico |
| CP-11 | Acesso do contratante | Não implementado; memberships são por tenant | Autorização por evento/pedido | D-06 e revisão de RLS/grants |
| CP-12 | Histórico/auditoria | `activity_logs` e auditoria de tarefas existem | Histórico de domínio tipado e não destrutivo | Definir minimização de dados pessoais |
| CP-13 | Templates | Não localizado versionamento de template | Biblioteca central versionada e snapshot no projeto | Definir governança de edição |
| CP-14 | Encerramento/arquivo | Tarefas têm `archived_at`; projeto não | Política de retenção e arquivo por evento | LGPD, descarte e recuperação de backup |

## 9. Modelo lógico candidato — sem compromisso de nomes físicos

Não criar as entidades abaixo antes de conferir o modelo físico, chaves, políticas e necessidade de cada relação. Os nomes são rótulos conceituais, não aprovação de tabelas:

- template e versão de template de briefing;
- instância de briefing e respostas versionadas;
- identidade de artefato e versões;
- comentários/correções associados à versão;
- decisões de aprovação/QA;
- registros de entrega;
- dependências/checklists de produção, se tarefas simples não cobrirem o caso.

Reutilizar, sem duplicar:
- `clients`, `events`, `orders`, `order_items`;
- `media_assets` para referência de arquivo;
- `production_tasks` para trabalho operacional;
- `invitations` para conteúdo/estado do convite;
- `activity_logs` para auditoria geral, complementada por histórico tipado quando necessário.

A proposta não escolhe nomes finais de tabelas nem autoriza migrations.

## 10. Critérios de aceite para a futura implementação

1. Um cliente com dois eventos vê projetos separados e nenhum material cruzado.
2. Dois contratantes do mesmo tenant não acessam projetos um do outro.
3. Equipe de outro tenant não lê nem altera o projeto.
4. Arquivo sem registro autorizado em `media_assets` não é acessível.
5. Versão antiga permanece identificável após nova revisão.
6. Aprovação está vinculada ao digest/versão exata; alteração do arquivo invalida a aprovação anterior para a nova versão.
7. Comentário interno nunca aparece no portal do contratante.
8. Tarefa concluída não altera automaticamente estado de QA, pagamento, quota ou entrega.
9. Entrega aponta para a versão correta e não declara sucesso técnico sem evidência.
10. Retry de operações não duplica briefing, revisão, aprovação ou entrega.
11. Templates atualizados não modificam projetos já iniciados.
12. Testes incluem isolamento cross-tenant, cross-evento, autorização por pedido, concorrência e trilha de auditoria.
13. Nenhum dado real é criado em QA.
14. Não há dependência de localStorage para persistência operacional.

## 11. Ordem segura de implementação

1. Resolver a integridade pedido–evento–cliente e consolidar o escopo canônico do projeto.
2. Definir o contrato do briefing e seus templates versionados.
3. Definir metadados de materiais e implementar Storage privado com testes.
4. Definir artefatos, revisões e comentários com referências imutáveis a arquivos.
5. Definir aprovações de versão e separar QA interno de aceite contratual.
6. Definir registros de entrega e retenção.
7. Integrar tarefas sem transformá-las em máquina de estados.
8. Implementar consultas e interface da Central.
9. Implementar acesso do contratante por evento/pedido após fechar D-06 e revisar RLS/grants.
10. Executar testes automatizados e E2E local descartável antes de qualquer piloto.

## 12. Estado e limites desta revisão

- Foram inspecionadas as migrations do núcleo e de `production_tasks`, os testes da tabela de tarefas e as especificações de provisionamento, portal e Storage.
- Não foi localizada implementação de briefing estruturado, versões de artefato, comentários de revisão, aprovações de versão ou registros formais de entrega.
- Esta especificação não cria tabelas, migrations, RPCs, policies, grants, buckets, usuários Auth ou dados.
- Nenhuma alteração no Supabase remoto, deploy, publicação ou merge foi realizada.
- O protótipo do painel permanece demonstrativo; não deve ser apresentado como Central operacional nem enviado a clientes.


## 13. Modelo técnico integrado

A revisão do modelo físico e do grafo de relações foi consolidada em `docs/CENTRAL_CLIENT_PROJECTS_INTEGRATED_DATA_MODEL.md`. Essa especificação estabelece evento como workspace, pedido como unidade de escopo comercial, tenant como fronteira organizacional e define regras de escopo para briefing, mídia, tarefas, artefatos, revisões, comentários, aprovações e entregas.

A revisão também esclarece que não será criada uma tabela genérica `projects` nesta fase: `events` já é a identidade estável do workspace. Pedidos múltiplos do mesmo evento permanecem separados para obrigações comerciais. A integridade pedido–evento–cliente e a imutabilidade da associação após confirmação são pré-requisitos.

O novo documento é proposta técnica, não SQL aprovado. Os gates e as decisões pendentes permanecem em vigor.
