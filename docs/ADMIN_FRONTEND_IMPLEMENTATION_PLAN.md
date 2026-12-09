# Plano de implementação — aplicação administrativa CELEBRAH

**Estado:** planejamento técnico; nenhuma interface funcional foi criada por este documento.
**Data:** 09/12/2026
**Regra principal:** manter custo zero e não publicar nem conectar a serviços remotos sem autorização explícita.

## Situação encontrada no repositório

- `index.html` é a página institucional estática existente e deve permanecer intacta.
- Não existe `package.json` na raiz nem estrutura de aplicação administrativa versionada.
- `docs/ADMIN_PANEL_SPEC.md` define o MVP funcional, mas é uma especificação, não código executável.
- A PR #13 contém a fundação do backend de provisionamento; ela não entrega login, cadastro, painel ou portal do cliente.
- O protótipo Lovable é apenas demonstração visual, sem autenticação ou banco conectado. Não reutilizar como cadastro funcional nem consumir créditos pagos.
- Nenhum projeto Supabase exclusivo da CELEBRAH está autorizado/criado.

## Decisão de arquitetura proposta

Criar a aplicação administrativa isolada em `admin/`, sem substituir nem modificar `index.html`.

- Frontend: Vite + React + TypeScript, usando dependências open-source e gratuitas.
- Rotas: login, recuperar senha e área autenticada; rotas privadas verificam sessão antes de renderizar.
- Integração: cliente oficial `@supabase/supabase-js`, somente com URL e chave publishable; nunca incluir service_role ou secrets no bundle.
- Configuração: variáveis públicas de build documentadas em `.env.example`; arquivo real de ambiente ignorado pelo Git.
- Testes: Vitest/Testing Library para componentes e lógica; testes de integração com Supabase local e usuários/tenants sintéticos.
- A aplicação deverá compilar como site estático; qualquer hospedagem gratuita só será escolhida e configurada após confirmar limites, domínio/rotas e compatibilidade com redirects de Auth.

Essa proposta não autoriza instalar serviços, criar projeto hospedado, configurar domínio, publicar ou consumir qualquer crédito.

## Fases de implementação

### Fase A — estrutura sem conexão remota
1. Criar branch de frontend separada da PR #13.
2. Criar `admin/` com Vite, React e TypeScript.
3. Criar layout responsivo e páginas de login/recuperação em estado de desenvolvimento claramente identificado.
4. Implementar testes de rotas e estados de sessão usando mocks, sem simular autenticação real como se estivesse conectada.
5. Adicionar `.env.example`, regras de segurança e instruções locais em português.
6. Garantir que o build não altere nem substitua a página institucional.

### Fase B — Auth local
1. Usar somente Supabase local descartável.
2. Implementar login, logout, recuperação e atualização de senha.
3. Integrar CAPTCHA nativo do Supabase Auth, passando token em `options.captchaToken`.
4. Integrar widget Turnstile independente ao fluxo de provisionamento de tenant; não presumir que token de Auth possa ser reutilizado.
5. Testar sessão expirada, token ausente/inválido, e-mail não confirmado, redirect indevido e falhas de rede.
6. Garantir que erros não revelem tokens, SQL, chaves ou detalhes internos.

### Fase C — tenant e autorização
1. Depois de usuário autenticado e e-mail confirmado, chamar a Edge Function de provisionamento com o token Turnstile próprio do endpoint.
2. O navegador nunca escolhe `user_id`, papel, membership ou tenant autorizado.
3. Carregar tenants somente por membership validado; não confiar no tenant selecionado como autorização.
4. Aplicar RLS em todas as operações e testar isolamento entre dois tenants.
5. Não liberar CRUD antes de as migrations e policies correspondentes estarem implementadas e testadas.

### Fase D — MVP operacional
1. Visão geral com estados vazios reais, sem números fictícios.
2. Clientes e eventos com validação e arquivamento.
3. Pedidos e itens com valores em centavos e snapshots.
4. Catálogo permanece oculto/inativo até aprovação comercial de escopo e preço.
5. Equipe e permissões só depois dos endpoints server-side e auditoria.
6. RSVP, WhatsApp, lembretes, galeria, música, pagamentos e portal de autoatendimento permanecem fora deste primeiro corte.

## Portões obrigatórios antes de cadastro público

- Interface real integrada e testada ponta a ponta.
- CAPTCHA nativo do Supabase Auth e Turnstile do provisionamento configurados separadamente.
- CORS/redirect URLs e comportamento no runtime hospedado verificados.
- Fonte confiável de IP definida antes de limitar por IP; nunca confiar em cabeçalho arbitrário do cliente.
- Projeto Supabase dedicado da CELEBRAH, sem reutilizar o projeto do convite Minecraft.
- Revisão de RLS, sessão, autorização, logs e exposição de dados.
- Testes automatizados e manuais aprovados.
- Verificação de limites e custo do ambiente escolhido; não aceitar upgrade ou cobrança automática.
- Aprovação explícita antes de qualquer deploy, publicação ou abertura a clientes.

## Estado de custo e publicação

Nenhuma assinatura, compra, crédito, projeto remoto, domínio ou hospedagem paga está autorizada. O desenvolvimento deve permanecer local/CI e em branches até que a validação comercial e as aprovações necessárias permitam avançar.
