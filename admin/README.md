# Painel administrativo CELEBRAH — desenvolvimento local

Aplicação separada da página institucional. Requer Node.js 22+ e npm.

## Executar

```bash
cd admin
npm install
cp .env.example .env.local
npm run dev
```

O Vite serve somente em `127.0.0.1`. Sem variáveis Supabase, a tela de acesso permanece bloqueada e não envia requisições. Para revisar somente o layout demonstrativo, use `http://127.0.0.1:5173/?preview=1`.

## Variáveis locais

- `VITE_SUPABASE_URL`: URL de um Supabase local/dedicado da CELEBRAH.
- `VITE_SUPABASE_PUBLISHABLE_KEY`: chave pública (publishable/anon) do mesmo projeto.
- `VITE_TURNSTILE_SITE_KEY`: sitekey pública do widget Turnstile.

Nunca inserir service_role, secret key ou segredo Turnstile no frontend. Não reutilizar o projeto Supabase do convite Minecraft.

## Verificações

```bash
npm test
npm run build
```

## Estado atual

- Tela de acesso, cadastro de identidade e recuperação de senha implementadas.
- CAPTCHA obrigatório nos fluxos Auth; sem sitekey/token, os formulários ficam bloqueados.
- A sessão autenticada ainda não libera o painel: falta confirmar a associação autorizada ao tenant.
- Cadastro Auth não provisiona tenant nem cria link público de cliente pronto para divulgação.
- A prévia visual é somente demonstrativa e não contém dados reais.
- Nenhuma hospedagem, publicação, domínio, serviço pago ou conexão remota foi configurada.

Consulte `../docs/AUTHENTICATION_IMPLEMENTATION_STATUS.md` para as etapas pendentes.
