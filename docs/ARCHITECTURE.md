# CELEBRAH FESTSHOW — arquitetura inicial da plataforma

**Estado:** desenho técnico inicial versionado; não implantado em infraestrutura.  
**Objetivo:** plataforma de operação de convites e eventos, preparada para múltiplos clientes/empresas sem cruzamento de dados.

## Princípios

1. **Multiempresa desde a primeira tabela operacional.** Cada registro operacional pertence a um `tenant_id`; chaves estrangeiras compostas impedem associar registros de empresas diferentes.
2. **Privacidade por padrão.** RLS em todas as tabelas expostas. Usuários autenticados só consultam dados dos tenants dos quais são membros. `viewer` consulta; `owner`, `admin` e `operator` podem operar os registros.
3. **Público separado do administrativo.** Não há política `anon` nas tabelas. Página de convite e RSVP serão servidos por Edge Functions com tokens aleatórios/opacos, armazenados somente como hash, validação de publicação, limitação de tentativas e logs.
4. **Sem segredos no navegador.** Chaves secretas/service role ficam exclusivamente em ambiente server-side. O cliente usa somente chave publishable e sessão Auth.
5. **Histórico comercial imutável.** Itens de pedido guardam nome e preço de snapshot, para que alterações futuras no catálogo não mudem contratos antigos.
6. **Valores monetários em centavos inteiros.** Preços podem permanecer nulos enquanto não aprovados; nenhum preço é inventado nesta etapa.

## Módulos do núcleo

| Módulo | Tabelas | Responsabilidade |
|---|---|---|
| Empresas e acessos | `tenants`, `memberships` | Separação por cliente/empresa e papéis |
| Cadastro | `clients` | Contratantes e contatos |
| Eventos | `events` | Data, local, tema e estado da festa |
| Catálogo | `service_packages`, `add_on_services` | Pacotes e adicionais, sem ativar ofertas não validadas |
| Comercial | `orders`, `order_items` | Pedido, escopo e valores congelados no momento da venda |
| Convites | `invitations` | Página, slug, conteúdo e publicação |
| Convidados | `guests` | Lista, contatos, tamanho do grupo e resposta RSVP |
| Arquivos | `media_assets` | Referência segura a arquivos no Storage |
| Comunicação | `reminder_jobs` | Fila de lembretes com tentativas e retorno do provedor |
| Auditoria | `activity_logs` | Registro de ações administrativas |

## Fluxos que serão implementados sobre o núcleo

- **Briefing:** cadastro do contratante, evento, tema, data, local, preferências e materiais.
- **Produção:** pedido, pacote/adicionais, tarefas internas, revisão e aprovação.
- **Publicação:** convite em rascunho, prévia privada, checklist, publicação e arquivamento.
- **RSVP:** convidado acessa link individual; Edge Function valida token; resposta é gravada sem expor a tabela.
- **Lembretes:** operador agenda; worker/Edge Function envia; status, tentativas e ID do provedor ficam registrados.
- **Painéis:** visão operacional por tenant; painel do evento com convidados, confirmações, pendências e métricas.

## Papéis iniciais

- `owner`: titular da conta/empresa.
- `admin`: gestão de equipe e operação.
- `operator`: produção e atendimento operacional.
- `viewer`: consulta sem alteração.

A gestão de vínculos e os registros de auditoria ficam restritos ao servidor. A matriz fina de permissões será validada antes da abertura a clientes.

## Limites e pendências antes de produção

- Esta migration é um primeiro núcleo, não o banco final completo.
- Ainda não há projeto Supabase dedicado à CELEBRAH FESTSHOW. O único projeto Supabase disponível identificado pertence ao projeto separado `convite-minecraft`; ele não será reutilizado.
- As quatro migrations foram aplicadas e as cinco suítes pgTAP passaram em Supabase local descartável: 90/90 verificações no workflow [47693207932](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/47693207932). Isso não equivale a implantação ou homologação em ambiente remoto.
- Os cenários RLS, constraints, snapshots e totais cobertos passaram; permanecem pendentes Auth ponta a ponta, Storage, Edge Functions, revisão independente e testes completos dos fluxos.
- Faltam Auth, convite público, RSVP, lembretes e integrações externas.
- Não ativar pagamentos, mensagens reais ou divulgação comercial nesta fase.

## Critérios de aceite do primeiro núcleo

1. Dois tenants de teste não conseguem ler nem alterar dados um do outro.
2. `viewer` não consegue inserir/alterar/excluir dados operacionais.
3. Operadores não conseguem gerir memberships nem apagar/alterar auditoria.
4. Chaves estrangeiras compostas rejeitam referências cruzadas entre tenants.
5. Não existe acesso anônimo direto às tabelas operacionais.
6. Atualização de catálogo não altera snapshots de pedidos.
7. Nenhum preço ou recurso é marcado como comercialmente ativo sem aprovação e validação.

## Próxima sequência

1. Implementar provisionamento seguro do tenant/owner conforme `docs/PROVISIONING_SPEC.md`, com transação atômica, identidade validada e auditoria server-side.
2. Implementar e testar Auth, sessão e rotas protegidas com dados sintéticos.
3. Implementar políticas de Storage conforme `docs/STORAGE_SECURITY_SPEC.md` antes de habilitar uploads.
4. Implementar clientes, eventos e pedidos no painel, mantendo RLS e testes CRUD por papel.
5. Adicionar convites, RSVP e lembretes por endpoints server-side e testes ponta a ponta.


## Ciclo operacional de produção e entrega — 22/12/2026

O fluxo ponta a ponta, gates, separação de estados e lacunas da tabela `production_tasks` estão documentados em `docs/PRODUCTION_LIFECYCLE_AND_DELIVERY_GATES.md`. A tabela atual permanece um controle genérico de tarefas, não uma máquina de estados nem evidência de prontidão. O documento é proposta; não representa implementação nem autoriza publicação ou alteração de banco.


## Central de Projetos por Cliente — 22/12/2026

A especificação funcional e a matriz de lacunas estão em `docs/CENTRAL_CLIENT_PROJECTS_SPEC.md`. A Central organiza por contratação/evento os registros já existentes (`clients`, `events`, `orders`, `media_assets`, `production_tasks`, `invitations` e `activity_logs`) e identifica lacunas de briefing versionado, materiais categorizados, artefatos/revisões, comentários, aprovações e entregas.

Não criar tabelas duplicadas de cliente, evento, arquivo ou tarefa. O documento é proposta; não representa implementação, não altera o modelo físico e não autoriza migrations, Storage, Auth, deploy ou publicação.


## Modelo técnico integrado da Central — 22/12/2026

O grafo de dados, as regras de escopo e a sequência de implementação da Central estão em `docs/CENTRAL_CLIENT_PROJECTS_INTEGRATED_DATA_MODEL.md`. A decisão arquitetural é usar `events` como workspace e `orders` como unidade comercial, sem criar uma tabela genérica `projects` que duplique a identidade do evento. Um evento pode agregar mais de um pedido, preservando snapshots e obrigações por pedido.

Novas entidades de briefing, revisões, aprovações e entregas, se necessárias após revisão, devem usar FKs compostas tenant/evento e pedido quando aplicável. Integridade pedido–evento–cliente é pré-requisito. Esta é especificação documental; não há migration nem alteração de banco.

## CELEBRAH RELACIONAMENTO — CRM de contratantes — 23/12/2026

A especificação `docs/CELEBRAH_RELACIONAMENTO_CRM_SPEC.md` define o módulo de relacionamento comercial com contratantes. O cadastro mestre continua sendo `clients`; não criar cadastro duplicado de pessoas. O CRM organiza preferências, datas especiais fornecidas voluntariamente, tarefas internas e, em fase posterior, consentimentos e registros de comunicação.

O CRM é um domínio lógico separado de eventos, convidados, convites, pagamentos e cotas. O destino previsto é o projeto Supabase cloud dedicado à CELEBRAH, ainda não criado/configurado; não usar o projeto independente `convite-minecraft`. Separar tabelas, políticas, capabilities e funções por domínio, com RLS e integridade tenant/cliente.

A primeira fase recomendada é uma agenda interna manual, sem disparo automático. Mensagens promocionais exigem autorização/base legal apropriada por finalidade e canal, registro auditável, lista de supressão e descadastramento. Datas de crianças não são requisito e não devem ser copiadas da lista de convidados. A integração com provedores, campanhas e envio real fica para fase posterior e aprovação específica.

Esta inclusão é documental: não cria tabelas, migrations, Auth, RLS, integrações, automações ou envios; não autoriza custos, deploy, merge ou publicação.
