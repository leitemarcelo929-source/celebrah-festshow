# PACOTE MESTRE DE CONTINUIDADE — CELEBRAH FESTSHOW

**Documento de transferência para outro programa, agente de IA ou equipe técnica**  
**Data de consolidação:** 28/11/2026  
**Repositório oficial:** https://github.com/leitemarcelo929-source/celebrah-festshow  
**Backup de segurança:** branch `backup-2026-11-28-1534`

---

## 1. Instrução principal para quem receber este pacote

Você está assumindo a continuidade do projeto **CELEBRAH FESTSHOW**. Leia este documento inteiro e, em seguida, examine o repositório completo, especialmente `README.md`, `docs/`, `supabase/migrations/`, `supabase/tests/` e `.github/workflows/`.

Não trate este documento como autorização para publicar, vender, contratar serviços pagos, alterar sistemas externos ou executar mudanças irreversíveis. Preserve o trabalho existente, faça cópias antes de alterações estruturais e registre cada mudança no repositório.

Trabalhe de forma proativa e contínua, sem pedir confirmação para cada pequena etapa. Interrompa somente quando houver bloqueio real, risco relevante, necessidade de credenciais/acesso do proprietário ou decisão comercial que não esteja registrada. Não afirme que algo foi implementado ou testado sem evidência verificável.

**Regra de verdade:** diferencie sempre:
- IMPLEMENTADO: existe no código ou serviço e foi verificado;
- DOCUMENTADO/ESPECIFICADO: existe apenas como projeto, requisito ou desenho;
- TESTADO: executado de fato, com resultado registrado;
- PENDENTE/BLOQUEADO: ainda não realizado ou depende de acesso/decisão.

## 2. Identidade e propósito da empresa

- **Nome:** CELEBRAH FESTSHOW
- **Slogan:** “SUA FESTA. SEU ESPETÁCULO.”
- **Área inicial:** convites digitais e soluções digitais para festas e eventos.
- **Identidade visual definida:** roxo, dourado e branco.
- **Visão futura:** tornar-se uma empresa de soluções digitais para pessoas e pequenos negócios. Esta é uma visão de longo prazo; não desviar a execução atual para outros serviços antes de consolidar festas e eventos.

### Origem do negócio

Os filhos do fundador fazem aniversário em dezembro. Sua esposa comentou sobre um convite que havia recebido, no qual os convidados podiam confirmar presença clicando em um botão. O fundador decidiu criar um convite semelhante para a festa dos filhos. Criou o convite e todos os convidados foram convidados por meio dele. A experiência despertou a ideia de transformar essa solução em um negócio profissional de convites digitais e experiências para festas, dando origem à CELEBRAH FESTSHOW.

## 3. Diretrizes de trabalho e decisões já tomadas

1. Não iniciar anúncios, divulgação comercial, campanhas ou vendas antes de tudo o que será oferecido estar implementado e testado de ponta a ponta.
2. Não anunciar funcionalidades que ainda não estejam realmente funcionando.
3. A prioridade atual é estruturar a plataforma: biblioteca de modelos, motor central, banco de dados multi-cliente, painéis e processos operacionais.
4. Está previsto um segundo evento-piloto gratuito para **março de 2027**, usando o pacote mais completo. O objetivo é testar a plataforma e todas as funcionalidades de ponta a ponta antes de iniciar as vendas.
5. O catálogo de serviços deve ser construído de forma proativa, mas não deve ser considerado oferta comercial liberada até que os serviços estejam prontos e validados.
6. A comissão por indicação é de **5%**, vinculada a uma venda específica, e só pode ser paga depois que a CELEBRAH FESTSHOW receber o pagamento do cliente correspondente. A comissão incide sobre o valor efetivamente recebido.
7. O proprietário prefere avanço autônomo e relatórios consolidados, sem atualizações desnecessárias nem pedidos de aprovação a cada etapa pequena.
8. Não inventar preços, prazos, recursos, políticas comerciais ou funcionalidades. Se não houver decisão documentada, marcar como “a definir”.
9. Evitar custos. Não criar serviços pagos, planos pagos ou infraestrutura de produção sem autorização explícita.
10. Não misturar este projeto com o projeto separado do convite Minecraft.

## 4. Escopo do produto em desenvolvimento

A visão técnica é uma plataforma central que permita operar vários clientes/contratantes e eventos, com isolamento de dados entre clientes. O escopo documentado inclui:

- Cadastro e gestão de clientes/tenants;
- Usuários e membros com papéis e permissões;
- Cadastro de eventos;
- Pacotes de serviços e adicionais;
- Pedidos e itens de pedido;
- Convites digitais;
- Lista de convidados e confirmações;
- Ativos de mídia;
- Agendamento/fila de lembretes;
- Registro de atividades;
- Painel administrativo e processos de operação;
- Fluxos públicos de convite/RSVP mediados por funções seguras e tokens opacos;
- Biblioteca de modelos e motor central para reutilização e personalização.

A existência de um item nesta lista no escopo não significa que ele já esteja implementado. Consulte o quadro de situação abaixo e os documentos específicos.

## 5. Situação técnica consolidada em 09/12/2026

### 5.1 Repositório e arquivos existentes

Repositório: https://github.com/leitemarcelo929-source/celebrah-festshow

Arquivos presentes no snapshot consolidado:

- `README.md` — visão geral e índice da documentação;
- `index.html` — página inicial/site estático;
- `.github/workflows/database-tests.yml` — automação de validação de banco;
- `supabase/config.toml` — configuração local do Supabase;
- `supabase/migrations/20261128150000_initial_core.sql` — estrutura inicial do banco;
- `supabase/migrations/20261128170000_add_fk_indexes.sql` — índices de chaves estrangeiras;
- `supabase/tests/001_core_security_contract.test.sql` — testes de contrato de segurança;
- `supabase/tests/002_multi_tenant_rls.test.sql` — testes de isolamento multi-tenant;
- `supabase/tests/003_constraints_integrity.test.sql` — testes de integridade e restrições;
- Documentação listada na seção 6.

### 5.2 Banco de dados

A migração inicial descreve 13 tabelas:
1. tenants;
2. memberships;
3. clients;
4. events;
5. service_packages;
6. add_on_services;
7. orders;
8. order_items;
9. invitations;
10. guests;
11. media_assets;
12. reminder_jobs;
13. activity_logs.

O desenho inclui papéis owner/admin/operator/viewer, isolamento por tenant via RLS, viewer somente leitura, registros de atividade com acesso restrito, catálogo global ativo somente para leitura, ausência de políticas anônimas diretas e integridade referencial composta para impedir cruzamento indevido de tenant/evento/convidado. O acesso público a convites e RSVP foi pensado para ocorrer por Edge Functions e tokens opacos, não por exposição direta das tabelas.

Há uma migração adicional com 10 índices para chaves estrangeiras.

**Estado real:** as migrações estão versionadas no repositório, mas não foram aplicadas a um banco de produção nem a um projeto remoto da CELEBRAH FESTSHOW. Não existe projeto Supabase remoto próprio da CELEBRAH FESTSHOW confirmado neste contexto.

### 5.3 Testes automatizados

Foram escritos 7 conjuntos pgTAP:
- 001: 28 asserts — contrato estrutural;
- 002: 20 asserts — isolamento e permissões multi-tenant;
- 003: 15 asserts — integridade e constraints;
- 004: 16 asserts — catálogo, snapshots e ciclo de vida dos pedidos;
- 005: 11 asserts — reconciliação de subtotal, desconto e total;
- 006: 12 asserts — provisionamento seguro;
- 007: 18 asserts — rate limiting;
- **Total: 120 asserts na branch de provisionamento.**

Em 06/12/2026, a regressão completa foi executada em PostgreSQL/Supabase local descartável pelo GitHub Actions após as quatro migrations. A execução [47693207932](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/47693207932) iniciou o Supabase local, aplicou as quatro migrations, executou as cinco suítes e encerrou o stack. O artefato confirmou `Files=5, Tests=90` e `Result: PASS`.

**Resultado atual: 120/120 testes pgTAP aprovados em ambiente local descartável na branch `feat/auth-provisioning-foundation` (execução #196).** As proteções de snapshots/ciclo de vida e reconciliação de totais foram integradas à `main` pela PR #6. Isso não significa que o banco esteja implantado em projeto remoto ou pronto para produção.

### 5.4 Site, autenticação, armazenamento e painéis

- `index.html` existe no repositório como página estática. A verificação visual e funcional completa não está confirmada neste registro.
- Autenticação de usuários: ainda não implementada/validada como fluxo completo.
- Storage: regras e desenho de segurança documentados; bucket e políticas ainda não criados/validados.
- Painel administrativo: existe especificação, mas não há comprovação de interface funcional implementada.
- Provisionamento de tenants e membros: backend inicial implementado na branch de trabalho e validado em CI local; não implantado em produção.
- Rotinas de retenção, exclusão, solicitações de titulares e resposta a incidentes: documentadas como desenho; não estão implementadas.
- Edge Functions para convites/RSVP e lembretes: não há comprovação de implementação funcional neste snapshot.

Não transformar especificações em alegações de produto pronto.

### 5.5 Primeira implementação de provisionamento (branch em validação)

Na branch `feat/auth-provisioning-foundation` foi preparada a primeira camada de provisionamento: migration com RPC atômico restrito a `service_role`, Edge Function que valida JWT pelo Supabase Auth e teste pgTAP adicional. A implementação cria tenant, primeiro membership fixo como `owner` e log de auditoria em uma única transação. O RPC não concede execução a `anon` ou `authenticated`.

**Estado:** código versionado na branch e validado pelo CI em ambiente local descartável; PR #13 permanece aberta, em rascunho e não mesclada. Não implantado e não conectado a projeto Supabase remoto. O backend inclui RPC atômico de provisionamento, Edge Function com JWT/e-mail confirmado/Turnstile, rate limiting por usuário (5 tentativas/15 minutos) e resposta fail-closed. A execução [#196](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48421975242) aprovou type-check Deno, migrações, 120/120 testes pgTAP, 27/27 verificações HTTP, 4/4 verificações concorrentes do limitador e 1/1 teste fail-closed. Continuam pendentes a interface real de cadastro/login, CAPTCHA nativo do Supabase Auth, proteção por IP com origem confiável, ambiente remoto dedicado e revisão final. Não publicar nem habilitar para clientes.

## 6. Documentação técnica existente

Ler todos estes documentos antes de alterar arquitetura:

- `docs/ARCHITECTURE.md` — arquitetura multi-tenant inicial;
- `docs/ADMIN_PANEL_SPEC.md` — escopo do painel administrativo (especificação);
- `docs/CATALOG_SPEC.md` — proposta preliminar de seis pacotes e quatro adicionais; sem preços e sem liberação comercial;
- `docs/PILOT_RUNBOOK.md` — roteiro do piloto de março de 2027;
- `docs/SECURITY_REVIEW.md` — revisão estática de segurança, não teste de runtime;
- `docs/PROVISIONING_SPEC.md` — contrato de provisionamento seguro de tenants/membros;
- `docs/INDEX_REVIEW.md` — revisão estática dos índices de chaves estrangeiras;
- `docs/STORAGE_SECURITY_SPEC.md` — desenho de segurança de armazenamento; bucket/policies não criados;
- `docs/QA_PLAN.md` — matriz de testes;
- `docs/LOCAL_VALIDATION.md` — instruções de validação local e workflow;
- `docs/DATA_LIFECYCLE_PRIVACY.md` — privacidade, minimização, dados de crianças, retenção proposta, direitos e incidentes; prazos são propostas e não parecer jurídico;
- `docs/SAFETY_BACKUP_2026-11-28.md` — manifesto do backup de segurança;
- `knowledge/DECISOES_E_HISTORICO.md` — base de conhecimento e decisões consolidadas; síntese, não transcrição integral;
- `docs/BACKUP_INVENTORY_AND_GAPS.md` — inventário de arquivos preservados e lacunas de mídia, conversas e serviços externos;
- `docs/DISASTER_RECOVERY_RUNBOOK.md` — manual passo a passo para recuperar o projeto em outro computador.

## 7. Proteção de dados, segurança e limites obrigatórios

- Tratar dados de convidados e especialmente dados de crianças com minimização e acesso restrito.
- Não expor tabelas diretamente ao público.
- Não enfraquecer RLS para “fazer funcionar”.
- Não compartilhar service-role keys, senhas, tokens, chaves privadas ou segredos em código, documentação pública, prompts ou commits.
- Usar variáveis de ambiente/secret manager para credenciais.
- Não aplicar migrações remotas sem projeto correto, backup e autorização.
- Não reutilizar o projeto Supabase do convite Minecraft.
- Validar isolamento entre tenants, permissões por papel, integridade referencial, acesso público via tokens e segurança de mídia.
- Não considerar prazos propostos de retenção como conclusão jurídica; obter revisão especializada quando necessário antes de produção.

## 8. Regra crítica: projeto Minecraft é separado

Existe um projeto independente do convite Minecraft, com outro repositório/ambiente Supabase. O projeto Supabase conectado anteriormente pertence ao convite Minecraft, **não** à CELEBRAH FESTSHOW.

É proibido usar, alterar, migrar, apagar ou configurar esse projeto para a CELEBRAH FESTSHOW. Criar um ambiente próprio somente quando houver autorização e credenciais adequadas.

## 9. Backup e recuperação

- Branch de backup: `backup-2026-11-28-1534`
- SHA consolidado em 28/11/2026 após adicionar as três camadas de recuperação: `ee2ea0153c2a477a88e84caa075cbabc20e0d270`
- URL do backup ZIP: https://github.com/leitemarcelo929-source/celebrah-festshow/archive/refs/heads/backup-2026-11-28-1534.zip
- Manifesto: https://github.com/leitemarcelo929-source/celebrah-festshow/blob/main/docs/SAFETY_BACKUP_2026-11-28.md
- Repositório: https://github.com/leitemarcelo929-source/celebrah-festshow

O backup versionado preserva os arquivos do repositório no commit indicado pela branch. A base de conhecimento é um resumo das decisões e do histórico disponíveis, não uma exportação integral de conversas. A árvore Git inspecionada não continha arquivos de mídia; fotos, artes, vídeos, áudios e arquivos externos não adicionados ao Git não estão incluídos. O backup também não contém banco remoto, credenciais ou contas externas. Não presumir que o ZIP substitui backup de banco ou cópia de segredos. Consulte `docs/BACKUP_INVENTORY_AND_GAPS.md` e `docs/DISASTER_RECOVERY_RUNBOOK.md`. Segredos não devem ser incluídos no ZIP.

Após cada marco importante:
1. verificar alterações;
2. executar validações disponíveis;
3. atualizar documentação de status;
4. criar commit;
5. atualizar a branch de backup;
6. registrar SHA, data e resultado.

## 10. Próxima sequência recomendada de trabalho

Executar na ordem, mantendo evidências:

1. Concluir revisão de segurança da base de provisionamento implementada na branch feat/auth-provisioning-foundation.
2. Concluir os gates antiabuso restantes: CAPTCHA nativo do Supabase Auth, integração do widget Turnstile na interface e definição segura de limite por IP; o backend Turnstile + rate limit por usuário + fail-closed já está implementado e testado na branch.
3. Criar aplicação administrativa separada e implementar Auth, sessão e rotas protegidas; este repositório ainda não contém o frontend do painel.
4. Criar ambiente Supabase exclusivo da CELEBRAH somente após autorização; configurar Auth, redirects e CORS no domínio definitivo.
5. Implementar Storage privado, buckets e políticas com testes de acesso.
6. Implementar Edge Functions para acesso público por token, RSVP e lembretes.
7. Implementar painéis administrativos e operacionais.
8. Implementar biblioteca de modelos e motor central de convites.
9. Realizar QA ponta a ponta, incluindo isolamento multi-tenant, dispositivos móveis, links, RSVP, lembretes, mídia, permissões e falhas.
10. Preparar e executar o evento-piloto gratuito de março de 2027 com o pacote mais completo.
11. Só depois da validação integral, revisar catálogo, preços e estratégia comercial com o proprietário e considerar divulgação/vendas.

A ordem pode ser ajustada por dependências técnicas, mas não se pode pular os controles de segurança nem declarar pronto o que não foi testado.

## 11. Como reportar ao proprietário

Ao apresentar atualizações, usar linguagem simples e direta em português do Brasil. Relatórios devem separar:
- o que foi efetivamente concluído;
- o que foi testado e qual foi o resultado;
- o que existe apenas como documentação;
- o que falta;
- bloqueios que exigem intervenção do proprietário.

Não enviar mensagens frequentes apenas para dizer que está trabalhando. Consolidar resultados. Não prometer datas sem base.

## 12. Prompt de continuidade para copiar e usar

“Você está assumindo o projeto CELEBRAH FESTSHOW. Leia integralmente o arquivo PACOTE_MESTRE_CONTINUIDADE.md e examine todos os arquivos do repositório/ZIP. Preserve o histórico e não misture com o projeto do convite Minecraft. Trabalhe de forma autônoma, econômica e segura, sem pedir aprovação para cada pequena etapa. Não publique, venda, contrate serviços pagos, altere sistemas remotos ou execute ações irreversíveis sem autorização. Primeiro confirme o estado real dos arquivos; depois continue pela sequência de trabalho registrada. Diferencie sempre implementado, especificado, testado e pendente. Nunca declare testes aprovados sem execução real e evidência. Não inicie divulgação ou vendas antes da implementação e validação ponta a ponta de tudo o que será oferecido. O piloto gratuito está previsto para março de 2027. Faça commits e atualize o backup em cada marco importante. Informe o proprietário apenas com resultados consolidados e bloqueios reais.”

---

**Fim do pacote mestre.** Este documento é a referência de transferência; as atualizações técnicas posteriores abaixo prevalecem sobre snapshots históricos anteriores.


## Atualização técnica — 09/12/2026 (testes HTTP)

- Criado `scripts/provisioning-http-e2e.ts` para testar a Edge Function por HTTP contra Supabase local descartável.
- Workflow atualizado para manter `verify_jwt = true`, servir a função local, criar usuários de teste via Auth local e verificar CORS, autenticação, e-mail confirmado, validações, criação, duplicidade, identidade forjada e persistência.
- Type-check do harness e relatório HTTP adicionados ao CI. Primeira execução dessa etapa aguarda resultado; não declarar testes HTTP aprovados antes do CI verde.
- Execução anterior #146 aprovou Supabase local, Deno, migrations e pgTAP: 102/102 verificações.
- PR #13 permanece em rascunho e sem merge. Nenhum banco remoto foi acessado; `main` e `index.html` permanecem preservados.


## Atualização técnica — 09/12/2026 (provisionamento E2E aprovado)

- Execução GitHub Actions #158 concluída com sucesso integral.
- Testes pgTAP: 102/102 aprovados.
- Testes HTTP de ponta a ponta: 25/25 aprovados, incluindo OPTIONS/preflight, bloqueio de Origin no POST, JWT ausente/inválido, e-mail não confirmado, payloads inválidos, criação, slug duplicado, identidade forjada e persistência tenant/membership/auditoria.
- Relatório: https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48315233742/artifacts/16288714696
- Execução #159 repetiu com sucesso as etapas principais; execução #160 está pendente para validar o commit documental mais recente.
- Documentos de implementação e especificação atualizados para refletir o estado real.
- O inventário do workspace Lovable mostrou somente o projeto “Convite Minecraft Joao Victor Victor Hugo”; nenhum projeto de aplicação CELEBRAH foi localizado. O projeto Minecraft e seu banco permanecem proibidos para reutilização.
- Próximo bloqueio de produto: criar uma aplicação administrativa própria da CELEBRAH. O repositório atual contém a página institucional e backend/migrations/docs, mas não contém frontend de painel.
- PR #13 continua draft e sem merge. Nenhum Supabase remoto criado/alterado; main e index.html preservados.

## Atualização técnica — 09/12/2026 (execução #161 e revisão de segurança)

- Execução GitHub Actions [#161](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48315916302) concluída com sucesso no HEAD atual da PR #13.
- Type-check da Edge Function e do harness: aprovado; migrations locais aplicadas; pgTAP: 102/102; HTTP E2E: 25/25.
- A PR #13 permanece aberta e em rascunho. Nenhum merge, deploy ou acesso a Supabase remoto foi realizado.
- Revisão estática confirmou que a Edge Function valida JWT com Auth, exige e-mail confirmado, deriva o usuário do token validado e usa a chave privilegiada apenas no servidor para chamar o RPC restrito.
- **Bloqueio de segurança antes de cadastro público:** Turnstile e rate limiting distribuído ainda estão apenas documentados no plano antiabuso; não foram implementados nem testados. O endpoint não deve ser publicado/ativado para clientes até essa proteção e seus testes de falha segura estarem concluídos.
- O frontend administrativo próprio da CELEBRAH também continua pendente. O protótipo Lovable é separado, visual e não está conectado ao backend.
- Regra de custo zero mantida: nenhum plano, crédito, domínio, hospedagem ou serviço pago foi contratado nesta etapa.

## Atualização técnica — 09/12/2026 (Turnstile antirobô)

- A Edge Function `provision-tenant` passou a exigir `turnstile_token` e validar o token diretamente no Siteverify da Cloudflare antes de autenticar/provisionar.
- Timeout externo de 5 segundos; falha fechada: segredo ausente ou serviço indisponível retorna 503; token inválido/reutilizado retorna 403; token ausente/malformado retorna 400.
- O hostname pode ser fixado via `TURNSTILE_EXPECTED_HOSTNAME`; a chave secreta é somente server-side.
- O CI usa a chave oficial de teste da Cloudflare exclusivamente no Supabase local descartável. Não usar chave de teste em produção.
- Harness HTTP ampliado para testar token ausente e inválido. Execução #165 estava em andamento e #166 aguardava a fila no momento deste registro; ainda não declarar os novos testes aprovados.
- A interface pública ainda não tem widget Turnstile conectado porque o frontend administrativo próprio não existe no repositório.
- Rate limiting distribuído por usuário/IP permanece pendente e obrigatório antes de qualquer cadastro público. Nenhum endpoint foi implantado ou habilitado.
- Fontes técnicas: Supabase Cloudflare Turnstile e Cloudflare server-side validation/testing. A solução deve permanecer dentro do plano gratuito; não contratar créditos/serviços pagos.

## Correção de validação — 09/12/2026 (Turnstile)

- A execução #165 falhou no type-check Deno porque o tipo do payload ainda não declarava `turnstile_token`. O log foi consultado; não houve falha nos testes funcionais, pois eles foram ignorados após o erro de compilação.
- Corrigido no commit `f45b9098b625ea34bc9d5863e581dc556c501619`, incluindo o campo opcional no tipo do payload.
- Execuções #166 (HEAD com correção de tipagem) e #167 (atualização documental posterior) ficaram aguardando a fila no momento deste registro. Não declarar a integração Turnstile aprovada até a conclusão de uma dessas execuções.


## Atualização de continuidade — 09/12/2026, execução #196

Esta atualização prevalece sobre registros históricos anteriores que ainda indiquem CAPTCHA/Turnstile, rate limiting ou testes HTTP como inteiramente pendentes.

- CI #196 aprovado: 120/120 pgTAP, 27/27 HTTP E2E, 4/4 verificações de rate limit concorrente, 1/1 fail-closed e rejeição de token Turnstile inválido.
- Backend de provisionamento, desafio Turnstile server-side, rate limit por usuário (5/15 min) e falha segura estão implementados na branch `feat/auth-provisioning-foundation`.
- PR #13 permanece draft, aberta e não mesclada. Nenhum deploy ou projeto Supabase remoto foi criado/alterado.
- Pendências para cadastro público: interface real de cadastro/login, widget Turnstile no frontend, CAPTCHA nativo do Supabase Auth, fonte confiável para rate limit por IP, ambiente dedicado e revisão final.
- O CORS exato no runtime hospedado ainda não foi validado; o gateway Supabase local (Kong 2.8.1) sobrescreve o cabeçalho CORS. O bloqueio de POST com Origin não permitida foi testado separadamente.
- Regra de custo zero permanece: não contratar, assinar, comprar créditos ou criar infraestrutura paga. Não usar o projeto Supabase do convite Minecraft.
- Não fornecer link de cadastro funcional nem abrir cadastro público enquanto as pendências acima não forem concluídas e testadas.

Evidência CI: https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/48421975242
