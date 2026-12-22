# Painel do Cliente — MVP CELEBRAH

**Status:** em desenvolvimento isolado; não publicado e não conectado a dados reais.

## Objetivo
Entregar ao contratante de cada evento uma área privada e simples para administrar os convites enviados e acompanhar as respostas, sem acesso aos dados de outros eventos.

## Escopo da primeira versão
1. Visão geral: cota contratada, convites cadastrados/enviados, saldo disponível, pessoas nos grupos e RSVP.
2. Cadastro de convite individual ou familiar como rascunho, com nome do responsável, telefone e quantidade de pessoas no grupo.
3. Confirmação explícita de compartilhamento pelo usuário após acionar o fluxo de envio; rascunhos não consomem cota. Essa confirmação registra a ação do usuário, não comprova entrega técnica da mensagem.
4. Edição de dados do convidado/grupo sem alterar a cota; exclusão pelo contratante somente enquanto o registro estiver em rascunho. Convites enviados não podem voltar a rascunho nem ser excluídos pelo contratante; correções exigem ação da equipe com motivo e auditoria.
5. Situação de resposta: aguardando, confirmado ou não poderá comparecer.
6. Compartilhamento por WhatsApp com mensagem editável e link de demonstração.
7. Bloqueio de novos envios quando a cota for atingida.

## Regra comercial obrigatória
- O pacote-base inclui 100 convites enviados.
- A Meta CELEBRAH +20 concede 20 convites bônus uma única vez, totalizando 120 convites disponíveis no pacote-base.
- Blocos adicionais aprovados: +30, +50 ou +100, cumulativos e sem limite máximo.
- Um convite enviado a uma família/grupo conta como **1 convite**, mesmo que contenha várias pessoas.
- Convites em rascunho não consomem cota; a contagem ocorre no estado enviado.
- O painel deve mostrar separadamente **convites** e **pessoas**. Nunca descontar o número de pessoas do grupo da cota de convites.
- A cota deve vir do pedido/contrato e dos marcos de liberação registrados no backend; o navegador não pode definir ou aumentar a própria cota.

## Segurança e privacidade
- Cada sessão autenticada só pode consultar e alterar convidados do evento autorizado.
- Isolamento por tenant/evento aplicado no banco (RLS) e validado no servidor.
- Não expor tabelas operacionais ao acesso anônimo.
- Não usar service_role no navegador.
- Links públicos de convite/RSVP serão tokens opacos, com hash armazenado, revogação e validação server-side.
- Dados infantis exigem revisão específica de privacidade e melhor interesse antes de publicação.
- Não usar dados pessoais reais em testes. Fixtures devem ser claramente fictícias.

## Critérios de aceite
- Criar rascunho não consome cota; marcar como enviado consome exatamente 1.
- Editar e excluir convite respeita a cota.
- Uma família com 4 pessoas consome 1 convite e mostra 4 pessoas.
- Atingir a quota liberada impede novos compartilhamentos; o cliente ainda pode consultar e editar rascunhos permitidos. A liberação da parcela final depende da confirmação administrativa da quitação.
- Alterar RSVP atualiza contadores sem alterar a cota.
- Cliente A não lê nem altera dados do cliente B.
- Usuário sem sessão não acessa o painel.
- Testes cobrem autorização, isolamento, limites e fluxos completos.

## Limites do protótipo visual
A pasta `prototipos/painel-cliente/` contém uma demonstração navegável com dados fictícios e armazenamento apenas no navegador. Ela serve para validar a experiência visual e as regras de contagem; **não é um portal operacional**, não oferece autenticação real, não sincroniza entre dispositivos e não deve ser enviada a clientes.

## Evidência de validação — 22/12/2026
- Protótipo: 12/12 testes Playwright aprovados no Chromium (run #54).
- Banco local descartável: migrations atuais aplicadas e 102/102 testes pgTAP aprovados em 6 arquivos (run #669).
- Essa aprovação cobre a base existente e os fluxos demonstrativos; não libera uso com clientes, pois Auth, backend do contratante, isolamento por evento e integrações reais ainda não foram implementados.

## Próximas etapas
1. Validar a experiência do painel e os rótulos com testes internos.
2. Implementar Auth, sessão e rotas protegidas.
3. Conectar os registros a um backend dedicado e aplicar RLS/isolamento.
4. Implementar endpoints server-side para provisionamento, convite e RSVP.
5. Executar testes ponta a ponta, revisão de segurança e homologação antes de liberar.

## Liberação faseada e controle de pagamento — regra aprovada em 22/12/2026

1. O recebimento do sinal autoriza a CELEBRAH a iniciar a produção; não libera a quota integral.
2. Quando o convite e o painel estiverem prontos, a equipe libera exatamente 20 convites iniciais para o evento. Essa tranche integra, e não se soma, à quota total contratada.
3. Ao consumir os 20 convites iniciais, o painel bloqueia novos compartilhamentos até a quitação do saldo. Rascunhos, convidados, respostas e histórico permanecem preservados e acessíveis conforme as permissões.
4. A quota restante só é liberada depois que um membro da equipe CELEBRAH com permissão financeira confirmar o recebimento do saldo em uma ação administrativa. O registro deve guardar pedido/evento, operador, data/hora e referência/observação mínima do pagamento.
5. A confirmação e a concessão da quota restante devem ocorrer atomicamente e ser idempotentes. O contratante não pode confirmar pagamento, alterar o estágio nem aumentar a quota.
6. Exemplo: pacote-base total de 120 (100 + Meta CELEBRAH +20): 20 liberados na primeira etapa e 100 após quitação. Blocos adicionais contratados integram a parcela final.

Estados visíveis ao cliente devem distinguir produção em andamento, painel pronto com 20 disponíveis, quota inicial esgotada/aguardando quitação e quota completa liberada. O bloqueio é de novos compartilhamentos, não de consulta ou edição permitida de rascunhos.
