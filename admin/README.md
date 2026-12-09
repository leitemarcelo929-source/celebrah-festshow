# Painel administrativo CELEBRAH — prévia local

Esta pasta contém a primeira estrutura visual do painel administrativo, isolada da página institucional.

## Requisitos

- Node.js 20 ou superior
- npm

## Executar localmente

```bash
cd admin
npm install
npm run dev
```

O Vite informa o endereço local no terminal. O servidor fica limitado a `127.0.0.1`.

## Verificações

```bash
npm test
npm run build
```

## Estado real desta entrega

- Navegação visual responsiva entre Visão geral, Clientes, Eventos, Pedidos, Catálogo e Equipe.
- Estados vazios explícitos; nenhum cliente, evento, pedido ou indicador fictício é apresentado como dado real.
- Testes básicos de renderização e navegação.
- Nenhuma conexão com Supabase, Auth, banco de dados ou serviço externo.
- Nenhum formulário de cadastro/login funcional e nenhum link para clientes criarem contas.
- Nenhum botão de envio, cobrança, WhatsApp, RSVP ou publicação foi habilitado.

Esta é somente a base de interface para desenvolvimento local. A próxima fase deverá integrar autenticação real, CAPTCHA de Auth e proteção de rotas, após revisão das configurações e sem usar projeto Supabase de outro produto. Não publicar nem divulgar como painel operacional.
