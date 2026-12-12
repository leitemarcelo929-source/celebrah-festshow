# Preparação do ambiente de homologação — CELEBRAH

**Situação:** guia de preparação; nenhum serviço hospedado foi criado ou configurado.
**Objetivo:** separar completamente o portal CELEBRAH do projeto Supabase do convite Minecraft e manter os testes sem custo até a validação.

## 1. Constatação da conta Supabase em 12/12/2026

A conexão Supabase disponível mostra:
- Organização encontrada: `Convite Minecraft`.
- Plano dessa organização: **Free**.
- Projeto encontrado: `convite-minecraft`, região `us-east-1`, estado `ACTIVE_HEALTHY`.

**Decisão de segurança:** não criar tabelas, usuários, tenants, migrations ou funções CELEBRAH nessa organização/projeto. O ambiente CELEBRAH deve ter organização e projeto próprios, para evitar mistura de configuração, permissões e dados.

## 2. Possibilidade de começar sem mensalidade

A documentação oficial do Supabase informa que o plano Free permite até dois projetos ativos gratuitos, com 500 MB de banco por projeto, 1 GB de Storage e 5 GB de egress. Projetos Free podem ser pausados após uma semana de baixa atividade; portanto, é adequado para homologação e piloto controlado, mas não oferece a mesma continuidade de um plano pago.

Fontes oficiais consultadas em 12/12/2026:
- https://supabase.com/pricing
- https://supabase.com/docs/guides/platform/free-project-pausing
- https://supabase.com/docs/guides/platform/billing-on-supabase

Não há garantia de que a conta tenha uma vaga gratuita disponível em outra organização sem verificar o painel do titular. O projeto dedicado só deve ser criado depois de confirmar que a organização CELEBRAH está no plano Free e que o custo apresentado para o projeto é R$ 0 / US$ 0. Se a ferramenta apresentar qualquer valor, interromper e pedir autorização antes de prosseguir.

## 3. Criar a organização separada

A ferramenta conectada permite listar organizações e projetos, mas não oferece criação de organização. O titular deverá criar uma organização chamada **CELEBRAH FESTSHOW** no painel Supabase, selecionar o plano Free e não adicionar cartão/plano pago por engano.

Depois da criação, a equipe poderá conferir a organização pela integração antes de criar o projeto. Não reutilizar a organização Convite Minecraft.

## 4. Projeto dedicado

Após a organização exclusiva aparecer na conta:
- Nome sugerido: `celebrah-festshow-hml`.
- Região sugerida: `sa-east-1` (São Paulo), por proximidade com os usuários no Brasil.
- Plano: Free, se o orçamento exibido for zero.
- Dados: exclusivamente sintéticos durante homologação.
- Não importar dados de clientes, convidados ou festas reais.

Antes de confirmar a criação, conferir organização, plano, região e custo total apresentado. Não aceitar upgrade automático nem recurso adicional pago.

## 5. Variáveis do painel web

Arquivo de referência: `admin/.env.example`.

Variáveis públicas exigidas pelo código:
- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_PUBLISHABLE_KEY`
- `VITE_TURNSTILE_SITE_KEY`

A chave publishable é apropriada ao navegador, mas não substitui RLS nem autorização server-side. Nunca usar chave `service_role` ou secret key no painel.

## 6. Segredos exclusivos das Edge Functions

Configurar no gerenciador de segredos do projeto hospedado, nunca no frontend ou em arquivos versionados:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `CLIENT_PORTAL_BASE_URL`
- `CLIENT_PORTAL_ALLOWED_ORIGINS`

A service role deve permanecer apenas no servidor. Não compartilhar seu valor em mensagens, commits, capturas de tela ou arquivos de configuração do navegador.

## 7. Auth, e-mail e CAPTCHA

Antes de qualquer conta de teste:
- Habilitar confirmação de e-mail.
- Configurar URLs principais e URLs de redirecionamento para o domínio de homologação e o caminho `/client`.
- Configurar provedor de e-mail e testar entrega em caixa controlada.
- Criar chave Cloudflare Turnstile para os domínios de homologação e configurar chave pública no painel e segredo correspondente no Auth.
- Não desativar CAPTCHA para contornar erros.
- Manter cadastro público sem privilégios administrativos; o primeiro owner exige o procedimento controlado documentado em `docs/CLIENT_PORTAL_SECURITY_DECISIONS.md`.

## 8. Hospedagem do painel

O painel é uma aplicação Vite independente dentro de `admin/`. O build é executado com `npm run build` nesse diretório.

A hospedagem ainda não foi escolhida nem configurada. O provedor escolhido deverá:
- Servir o conteúdo de `admin/dist`.
- Permitir configurar as três variáveis públicas no ambiente de build.
- Reescrever rotas de aplicação para `index.html`, especialmente `/client` e `/client/accept`, para que o convite abra diretamente sem erro 404.
- Fornecer HTTPS.
- Ter um plano gratuito suficiente para homologação; confirmar limites antes de ativar.

Não presumir que o GitHub Pages institucional já hospeda o painel Vite. A página institucional `index.html` permanece separada e não deve ser substituída.

## 9. Sequência segura depois de o titular criar a organização

1. Confirmar que a organização CELEBRAH aparece na integração e está no plano Free.
2. Consultar o custo do projeto nessa organização.
3. Se o custo for zero, criar projeto de homologação; se houver cobrança, parar e pedir autorização.
4. Aguardar estado `ACTIVE_HEALTHY`.
5. Conferir URL e chave publishable.
6. Configurar Auth, e-mail, CAPTCHA, segredos e hospedagem.
7. Revisar as migrations da branch e só então planejar aplicação no projeto dedicado.
8. Executar bootstrap controlado do primeiro owner.
9. Rodar os testes HML-01 a HML-20 de `docs/CLIENT_PORTAL_HOMOLOGATION_CHECKLIST.md`.

**Nenhuma etapa desta lista autoriza deploy público, merge da PR #15, uso de dados reais ou abertura comercial.**

## 10. Alterações de plataforma consideradas

O changelog Supabase registra:
- Desde 30/10/2026, tabelas novas em `public` não são expostas automaticamente pela Data API; revisar grants/exposição explicitamente.
- CLI v3 usa o stack local por padrão e pede confirmação antes de alterações hospedadas. Em automações, revisar os comandos e flags antes de atualizar workflows.

Fontes:
- https://supabase.com/changelog?types=breaking-change
- https://supabase.com/changelog/supabase-cli-v3
