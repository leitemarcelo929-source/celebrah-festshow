# Prontidão para publicação institucional — CELEBRAH FESTSHOW

**Data da revisão:** 20/12/2026  
**Branch revisada:** `feature/painel-cliente-mvp` e comparação com `main`  
**Escopo:** site institucional estático. Não inclui liberação comercial nem painel do cliente.

## 1. Resultado

A página institucional já existe em `index.html`. O README do projeto registra publicação anterior pelo GitHub Pages após a integração do PR #8, em 06/12/2026. Entretanto, nesta revisão não foi possível confirmar o estado atual da configuração do GitHub Pages nem obter uma URL pública verificada: a API de Pages não está disponível nesta conexão e o campo `homepage` do repositório está vazio.

O repositório contém:
- `index.html`, com navegação interna entre as seções Início, Convites, Pacotes, Modelos, Como Funciona, Sobre Nós e Contato.
- `assets/css/home-reference.css`.
- A imagem de referência usada pelo CSS da homepage na raiz do repositório.

O site é estático. Não depende de banco Supabase para apresentar a página institucional.

## 2. O que já está protegido na comunicação

A página informa que:
- os pacotes estão em preparação e ainda não estão disponíveis para contratação;
- preços, limites e funcionalidades só serão divulgados após definição e validação;
- RSVP e painel de convidados serão oferecidos apenas após implementação e testes;
- o WhatsApp de orçamento ainda está em configuração e nenhum pedido é enviado por botão provisório.

Essas ressalvas devem ser preservadas até que o atendimento e as entregas estejam operacionais.

## 3. Pendências antes de divulgar o endereço publicamente

1. **Confirmar publicação:** conferir em Settings → Pages qual branch/pasta está publicada, estado do último deployment e URL atribuída.
2. **Conferir o endereço:** abrir a URL pública em janela anônima e confirmar resposta HTTP, HTTPS e carregamento de todos os recursos.
3. **Conferir apresentação:** validar desktop e celular; navegação por todas as seções; rolagem; âncoras; contraste; foco de teclado; zoom e leitor de tela básico.
4. **Conferir recursos visuais:** validar carregamento da imagem de referência e do CSS em produção, sem erro 404.
5. **Conferir comunicação:** manter claro que a área de contato é informativa e que ainda não recebe pedidos; não exibir promessa de RSVP, painel ou automação como recurso disponível.
6. **Domínio:** domínio próprio é opcional para uma primeira publicação pelo endereço GitHub Pages. Não comprar domínio ou serviço sem aprovação explícita.

## 4. Observações técnicas

- O campo `homepage` do repositório está vazio.
- Não foi encontrado workflow de deploy do GitHub Pages no diretório `.github/workflows` da branch principal. Isso não prova que a página esteja fora do ar: a publicação pode estar configurada diretamente nas configurações do repositório.
- O projeto Lovable consultado é um projeto separado de painel interno/editor de convite, não é a hospedagem do site institucional. Está marcado `needs_attention` por falta de créditos e não publicado. Não usar esse projeto como dependência para publicar o site.
- O painel do cliente continua protótipo e não deve ser anunciado como serviço disponível.

## 5. Próxima ordem de execução

1. Obter confirmação visual da configuração GitHub Pages e URL pública.
2. Fazer QA visual/funcional da URL pública.
3. Corrigir apenas os defeitos confirmados, em branch e com revisão, sem substituir a página institucional.
4. Publicar a versão revisada somente após os testes e o fluxo de aprovação do repositório.
5. Em paralelo, continuar a implementação segura do painel do cliente em branch separada, sem conectar dados reais antes de concluir autorização, quota e testes.

## 6. Limites desta revisão

Esta é uma análise de arquivos e metadados disponíveis no GitHub. Não houve alteração de `index.html`, configuração de Pages, DNS, domínio, hospedagem, Supabase remoto, publicação, compra ou merge. A disponibilidade pública atual ainda precisa ser confirmada no navegador/configuração do GitHub Pages.
