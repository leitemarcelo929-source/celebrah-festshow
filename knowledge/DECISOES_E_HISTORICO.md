# Base de conhecimento e histórico de decisões — CELEBRAH FESTSHOW

**Consolidação:** 09/12/2026  
**Finalidade:** preservar o conhecimento do projeto para recuperação e transferência de continuidade.

> **Limite importante:** este documento é uma síntese estruturada das decisões e do histórico que estavam disponíveis no contexto de trabalho na data da consolidação. Não é uma exportação integral de todas as conversas do ChatGPT, não contém transcrições completas e não substitui o histórico original da conta. Não inventar falas, datas ou decisões que não estejam registradas.

## 1. Identidade e origem

- Nome: **CELEBRAH FESTSHOW**.
- Slogan: **SUA FESTA. SEU ESPETÁCULO.**
- Identidade visual definida: roxo, dourado e branco.
- Foco inicial: convites digitais e soluções digitais para festas e eventos.
- Origem: os filhos do fundador fazem aniversário em dezembro. A esposa comentou sobre um convite recebido que permitia confirmar presença por um botão. O fundador criou um convite com essa ideia para a festa dos filhos e os convidados foram convidados por meio dele. A experiência inspirou a criação da empresa.
- Visão de longo prazo: evoluir futuramente para soluções digitais para pessoas e pequenos negócios. Essa visão não deve desviar o foco atual de festas e eventos.

## 2. Decisões de negócio que devem ser preservadas

1. Não iniciar anúncios, divulgação comercial, campanhas ou vendas antes de todos os serviços anunciados estarem implementados e testados de ponta a ponta.
2. Não prometer funcionalidades apenas porque aparecem em uma especificação, catálogo, protótipo ou planejamento.
3. Prioridade atual: plataforma, biblioteca de modelos, motor central, banco de dados multi-cliente, painéis e processos operacionais.
4. Está previsto um segundo evento-piloto gratuito em **março de 2027**, no pacote mais completo, para validar a experiência de ponta a ponta antes das vendas.
5. A construção do catálogo deve avançar proativamente, mas nenhum pacote está liberado para venda enquanto escopo, entregáveis, limites, custos, preços, capacidade e testes não estiverem validados.
6. Comissão por indicação: **5%**, paga somente depois de a CELEBRAH FESTSHOW receber o pagamento do cliente daquela venda específica. Base de cálculo: valor efetivamente recebido.
7. Evitar custos e serviços pagos. Não criar infraestrutura de produção paga, contratar planos ou habilitar serviços pagos sem autorização explícita.
8. Não misturar este projeto com o convite Minecraft. O Supabase anteriormente conectado pertence ao projeto Minecraft e não pode ser reutilizado.
9. O proprietário autorizou condução autônoma e contínua do trabalho, sem confirmações intermediárias para pequenas tarefas. Interromper apenas diante de bloqueio real, risco relevante, credencial/acesso necessário ou decisão que pertença ao proprietário.
10. Relatórios em português do Brasil, consolidados e objetivos, separando concluído, testado, documentado, pendente e bloqueado.
11. Não afirmar que uma integração, site, banco ou teste funciona sem evidência real.
12. O proprietário quer receber o resultado quando o trabalho estiver pronto, não mensagens frequentes apenas de progresso.

## 3. Catálogo em estruturação

O documento `docs/CATALOG_SPEC.md` contém seis pacotes em estudo:
- Arte Digital;
- Essencial;
- Interativo;
- RSVP;
- Completo;
- Premium.

E quatro adicionais em avaliação:
- Mini Filme;
- Convite Animado;
- Galeria de Fotos;
- Agradecimento Digital.

**Todos permanecem como estruturação interna.** Não há preços aprovados nem autorização de venda. RSVP, automações, galeria, música, pagamentos e demais recursos não podem ser anunciados como disponíveis sem implementação e teste real.

## 4. Arquitetura e decisões técnicas

- Plataforma projetada para múltiplos clientes/empresas (multi-tenant), com isolamento de dados.
- Núcleo relacional inicial de 13 tabelas: tenants, memberships, clients, events, service_packages, add_on_services, orders, order_items, invitations, guests, media_assets, reminder_jobs e activity_logs.
- Papéis iniciais: owner, admin, operator e viewer.
- RLS e chaves estrangeiras compostas planejadas para impedir acesso e referências cruzadas entre tenants.
- Acesso público a convites/RSVP deverá ser mediado por funções server-side e tokens opacos; não expor tabelas operacionais diretamente ao público.
- Segredos e service-role keys nunca devem ir para o navegador, repositório, ZIP ou documentação.
- Valores monetários em centavos inteiros; preços não devem ser inventados.
- Storage privado, Auth, Edge Functions, RSVP, lembretes e painéis precisam de implementação e validação antes de produção.
- Migrações e testes devem ser executados primeiro em ambiente local isolado. Não vincular ao projeto Minecraft nem aplicar migrations remotamente sem projeto dedicado, backup e autorização.

## 5. Histórico técnico consolidado

### 28/11/2026 — ponto de restauração documentado
- Repositório oficial: https://github.com/leitemarcelo929-source/celebrah-festshow
- Foi consolidado o documento `PACOTE_MESTRE_CONTINUIDADE.md`.
- Foram versionadas duas migrations SQL: núcleo inicial e índices de chaves estrangeiras.
- Foram criadas três suítes pgTAP, com 28 + 16 + 15 = **59 verificações escritas**.
- A terceira suíte passou por revisão estática: correção de delimitadores SQL e inclusão de fixture do tenant B para tornar significativo o teste de referência cruzada de pedidos.
- O workflow GitHub Actions para Supabase local foi criado.
- A documentação de privacidade/ciclo de vida, segurança do Storage, provisionamento, painel, catálogo, QA e piloto descreve planos e especificações, não prova de implementação.

### 06/12/2026 — validação de banco e proteções de pedidos
- Quatro migrations aplicadas em Supabase local descartável; cinco suítes pgTAP passaram com **90/90 verificações** (28 + 20 + 15 + 16 + 11).
- Evidência: workflow [47693207932](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/47693207932), artefato `Files=5, Tests=90`, `Result: PASS`.
- Proteções de snapshots/ciclo de vida e reconciliação de totais integradas à `main` pela PR #6.
- Nenhuma migration aplicada a projeto Supabase remoto/produção.

### 09/12/2026 — provisionamento seguro validado em CI local
- Criada a branch isolada `feat/auth-provisioning-foundation`, sem alterar `main` ou `index.html`.
- Implementados RPC atômico restrito a `service_role` e Edge Function com validação JWT server-side.
- Adicionada suíte 006 com 12 verificações de acesso, criação de tenant/owner, auditoria e rejeição de dados inválidos.
- GitHub Actions [48311293961](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48311293961) aprovou inicialização do Supabase local, type-check Deno, migrações e seis suítes pgTAP: **102/102 verificações**.
- PR #13 permanece aberta e em rascunho; não houve merge, deploy ou alteração de projeto Supabase remoto.
- Próximas barreiras: testes HTTP ponta a ponta, proteção antiabuso, configuração Auth, telas de cadastro/login e projeto Supabase dedicado.

## 6. Regras de segurança, privacidade e operação

- Minimizar coleta de dados; cuidado reforçado com dados e imagens de crianças.
- Não usar dados pessoais reais em testes técnicos.
- Não enfraquecer RLS para contornar falhas.
- Não expor tokens, senhas, chaves privadas ou credenciais em arquivos versionados.
- Não fazer envio real de mensagens, pagamentos ou campanhas sem implementação, autorização e homologação.
- No piloto, obter autorizações necessárias para uso de imagens, voz, fotos e materiais; manter contingência manual.
- Prazos de retenção presentes na documentação são propostas internas, não parecer jurídico.
- Não tratar o piloto de março de 2027 como autorização automática para abrir vendas.

## 7. Documentos que devem ser lidos na retomada

1. `PACOTE_MESTRE_CONTINUIDADE.md` — instrução principal e visão geral.
2. `README.md` — índice do repositório.
3. `docs/ARCHITECTURE.md` — arquitetura.
4. `docs/ADMIN_PANEL_SPEC.md` — especificação do painel.
5. `docs/CATALOG_SPEC.md` — catálogo em estudo.
6. `docs/PROVISIONING_SPEC.md` — provisionamento.
7. `docs/SECURITY_REVIEW.md` — revisão estática de segurança.
8. `docs/STORAGE_SECURITY_SPEC.md` — desenho de Storage.
9. `docs/DATA_LIFECYCLE_PRIVACY.md` — privacidade e ciclo de vida.
10. `docs/QA_PLAN.md` e `docs/LOCAL_VALIDATION.md` — qualidade e execução local.
11. `docs/PILOT_RUNBOOK.md` — piloto de março de 2027.
12. `docs/SAFETY_BACKUP_2026-11-28.md` — ponto de restauração.

## 8. O que este histórico não contém

- Transcrição integral de todas as conversas;
- mensagens apagadas ou conteúdo que não estava disponível no contexto;
- arquivos externos, fotos, vídeos, áudios e artes que não foram adicionados ao repositório;
- senhas, tokens, chaves e credenciais;
- dados de contas ou serviços externos;
- banco remoto ou dados operacionais de clientes.

Para completar o arquivo histórico, o proprietário deve exportar o histórico da conta ChatGPT e guardar o arquivo em local privado. Antes de incorporar qualquer exportação ao repositório, remover dados sensíveis e informações pessoais desnecessárias. Não publicar conversas integrais ou dados de convidados no GitHub.

## 9. Instrução de continuidade

Quem assumir deve ler o pacote mestre, este histórico e o manual de recuperação. Em seguida, inspecionar o repositório e verificar o estado atual no GitHub antes de agir. Prioridade técnica seguinte: implementar e testar Auth/provisionamento server-side e Storage privado, mantendo regressão automatizada. O banco continua validado apenas em ambiente local descartável; não declarar prontidão para produção antes dos testes ponta a ponta. Manter o piloto gratuito de março de 2027 como marco de validação e não abrir vendas antes da validação ponta a ponta.


## 10. 09/12/2026 — início do provisionamento seguro

- Criada branch isolada `feat/auth-provisioning-foundation`, baseada no estado de `main`; a branch principal não foi alterada.
- Adicionada migration para RPC atômico que cria tenant, membership owner e auditoria; EXECUTE concedido somente a `service_role`.
- Adicionada Edge Function `provision-tenant`, com validação de JWT via Auth e credencial privilegiada somente no servidor.
- Adicionada suíte pgTAP 006 com verificações de ACL, criação de owner, auditoria, slug inválido/duplicado e usuário inexistente.
- CI aprovado na execução 48311293961 com 102/102 verificações; nenhuma infraestrutura remota foi criada ou alterada.


## 09/12/2026 — harness HTTP E2E do provisionamento

- Implementado `scripts/provisioning-http-e2e.ts` com usuários descartáveis e tokens emitidos pelo Auth local.
- Integrado ao workflow CI com `supabase functions serve --env-file`, mantendo validação JWT ativa e usando apenas chaves do stack local.
- Cobertura automatizada inclui CORS/origem, métodos, autenticação, e-mail confirmado, corpo inválido/grande, cadastro, slug duplicado, identidade forjada e persistência tenant/membership/auditoria.
- Type-check do harness e artefato de relatório adicionados. A primeira execução do novo passo HTTP ainda precisa passar antes de ser considerado validado.
- Execução #146 aprovou 102/102 verificações pgTAP, migrations e type-check da Edge Function.
- PR #13 continua aberta, em rascunho e não mesclada; sem alterações em `main`, `index.html` ou projeto Supabase remoto.


## 11. 09/12/2026 — provisionamento seguro validado por HTTP

- A execução #158 do GitHub Actions passou integralmente: type-check da Edge Function e do harness, migrações locais, 102/102 verificações pgTAP e 25/25 verificações HTTP E2E.
- O HTTP E2E validou preflight, bloqueio de Origin no POST, JWT ausente/inválido, e-mail não confirmado (sem criação de tenant), JSON/corpo inválido, limite de tamanho, cadastro válido, papel owner, slug duplicado, campos de identidade forjados ignorados e persistência de tenant/membership/auditoria.
- Artefato de evidências: https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48315233742/artifacts/16288714696
- A execução #159 também completou as etapas de validação com sucesso. A #160 está pendente para o commit documental mais recente.
- Documentos AUTH_PROVISIONING_IMPLEMENTATION, PROVISIONING_SPEC e ARCHITECTURE foram atualizados. PACOTE_MESTRE_CONTINUIDADE registra os gates e a próxima sequência.
- A inspeção do workspace Lovable encontrou apenas o projeto do convite Minecraft. Não há projeto Lovable CELEBRAH identificado. Não reutilizar o projeto ou banco Minecraft.
- O repositório atual não contém frontend do painel: mantém index.html institucional, migrations, Edge Function, testes e documentação. A próxima etapa de produto é criar uma aplicação administrativa CELEBRAH separada, sem publicar nem conectar a banco remoto sem autorização.
- Rate limiting distribuído e Turnstile seguem somente especificados. Auth real, projeto Supabase exclusivo, telas de cadastro/login e rotas protegidas continuam pendentes.
- PR #13 permanece draft, sem merge. Nenhuma alteração em main, index.html ou Supabase remoto.
