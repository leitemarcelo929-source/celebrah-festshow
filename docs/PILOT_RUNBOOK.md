# Roteiro operacional do evento-piloto

**Estado:** plano interno de validação. Não significa que os módulos descritos já estejam implementados.  
**Janela planejada:** março de 2027, conforme decisão do projeto.  
**Condição comercial:** piloto sem cobrança, preparado no escopo mais completo para testar a experiência integral antes de abrir vendas.

## Objetivo

Executar uma festa real de ponta a ponta como ensaio controlado da CELEBRAH FESTSHOW: do primeiro briefing ao encerramento pós-evento. O piloto deve revelar falhas de produto, operação, atendimento, comunicação, custos e capacidade de produção.

## Regra de segurança do piloto

- Não usar dados pessoais reais em testes técnicos; no evento real, coletar apenas os dados necessários e informar a finalidade.
- Obter autorização do contratante para uso de fotos, nomes e materiais, especialmente imagens de crianças.
- Não enviar mensagens automáticas ou lembretes a convidados sem consentimento e validação do fluxo.
- Não habilitar pagamentos reais, campanhas comerciais ou integrações não homologadas.
- Manter um plano manual de contingência para cada função digital crítica.
- Se uma função não estiver implementada e testada, ela não será apresentada como disponível; pode ser observada apenas como requisito futuro.

## Fase 0 — Preparação interna

- [ ] Confirmar data, local, contratante responsável e pessoa de contato.
- [ ] Registrar autorização para o piloto gratuito e delimitar o que será fornecido.
- [ ] Fazer briefing completo: tema, identidade visual, textos, horários, endereço, mapa, presentes e informações úteis.
- [ ] Definir lista de entregáveis e itens explicitamente fora do escopo.
- [ ] Registrar autorizações de uso de imagem, voz, fotos, trilhas e materiais fornecidos.
- [ ] Criar pasta do evento com estrutura de arquivos e controle de versões.
- [ ] Definir responsável por produção, revisão, suporte e registro de incidentes.
- [ ] Preparar plano manual caso convite, RSVP, mapa ou painel falhe.

**Gate:** briefing completo, autorizações registradas, escopo congelado e responsáveis definidos.

## Fase 1 — Produção do convite e experiência digital

- [ ] Criar identidade visual e primeira versão do convite.
- [ ] Conferir nomes, data, horários, endereço e demais informações com o contratante.
- [ ] Revisar ortografia, legibilidade, acessibilidade e exibição em telas pequenas.
- [ ] Validar link e prévia ao compartilhar em WhatsApp, incluindo imagem/thumbnail quando suportado.
- [ ] Testar links de localização e demais botões em Android, iPhone e navegador desktop.
- [ ] Testar carregamento em conexão móvel e comportamento em telas diferentes.
- [ ] Registrar cada revisão solicitada e o tempo gasto.

**Gate:** contratante aprova o conteúdo; nenhum link ou botão é considerado funcional sem teste real.

## Fase 2 — Convidados e RSVP

Aplicável somente se o módulo estiver implementado e aprovado em segurança.

- [ ] Cadastrar convidados e conferir duplicidades.
- [ ] Testar convite individual e proteção contra acesso indevido.
- [ ] Confirmar, recusar e alterar resposta.
- [ ] Testar acompanhantes e limites por convite, conforme regra acordada.
- [ ] Conferir totais e lista administrativa em duas contas/papéis autorizados.
- [ ] Verificar que um evento/cliente não acessa dados de outro.
- [ ] Testar encerramento do prazo de confirmação.
- [ ] Registrar divergências entre respostas digitais e lista manual de contingência.

**Gate:** respostas persistem corretamente, totais conferem e isolamento/controle de acesso passam nos testes.

## Fase 3 — Lembretes e comunicação

Aplicável somente após integração homologada e consentimento adequado.

- [ ] Validar texto, destinatários, canal e janela de envio.
- [ ] Testar primeiro em números/e-mails controlados.
- [ ] Verificar prevenção de envio duplicado.
- [ ] Conferir status enviado, falha, nova tentativa e cancelamento.
- [ ] Validar registro de quem solicitou o envio e quando.
- [ ] Confirmar que nenhum convidado recebe mensagem sem base/consentimento apropriado.
- [ ] Manter envio manual como contingência.

**Gate:** envio controlado comprovado, sem duplicidade, com rastreabilidade e tratamento de falhas.

## Fase 4 — Dia do evento

- [ ] Confirmar que os links e páginas continuam acessíveis.
- [ ] Conferir lista final de convidados e canal de suporte.
- [ ] Registrar problemas, horário, impacto e solução.
- [ ] Medir tempo de atendimento e esforço operacional.
- [ ] Não alterar conteúdo publicado sem controle de versão e validação.
- [ ] Manter alternativa offline para lista e informações essenciais.

**Gate:** operação encerrada com incidentes registrados e dados preservados.

## Fase 5 — Pós-evento

- [ ] Produzir e validar materiais de agradecimento, se estiverem no escopo e implementados.
- [ ] Disponibilizar galeria apenas se armazenamento, privacidade, moderação e permissões estiverem aprovados.
- [ ] Confirmar com o contratante quais materiais podem ser mantidos ou devem ser removidos.
- [ ] Encerrar links e acessos conforme política de retenção definida.
- [ ] Fazer reunião de avaliação e registrar feedback.
- [ ] Documentar falhas, retrabalho, dúvidas e solicitações não previstas.

**Gate:** contratante confirma recebimento; dados e arquivos recebem destinação conforme política definida.

## Métricas obrigatórias

| Métrica | Como registrar |
|---|---|
| Tempo de briefing | Minutos entre início e briefing completo |
| Tempo de criação | Horas por peça, página e módulo |
| Rodadas de revisão | Quantidade e motivo |
| Tempo de atendimento | Minutos por solicitação |
| Falhas técnicas | Tipo, frequência, impacto e resolução |
| RSVP | Convites enviados, respostas e divergências |
| Lembretes | Tentativas, entregas, falhas e duplicidades |
| Custo direto | Ferramentas, armazenamento, serviços e taxas |
| Custo de mão de obra | Horas por função × custo interno definido |
| Satisfação | Feedback do contratante e convidados, sem coletar dados excessivos |

## Critérios para considerar o piloto aprovado

- [ ] Todos os recursos incluídos no pacote piloto foram implementados e testados de ponta a ponta.
- [ ] Nenhum defeito crítico de segurança, privacidade ou isolamento permanece aberto.
- [ ] Fluxos principais funcionaram em dispositivos móveis e desktop.
- [ ] Dados e contagens conferem com os registros de contingência.
- [ ] Custos, tempo de produção, retrabalho e capacidade foram medidos.
- [ ] O contratante confirmou que recebeu os entregáveis acordados.
- [ ] Defeitos e melhorias foram priorizados, corrigidos e submetidos à regressão.
- [ ] Catálogo, limites, prazos e preços foram revistos à luz dos dados reais.

## Decisão após o piloto

O piloto não abre vendas automaticamente. A abertura comercial depende de aprovação técnica e operacional, documentação atualizada, políticas de privacidade, capacidade de suporte, custos e preços sustentáveis. Qualquer recurso que falhar permanece fora da oferta até ser corrigido e retestado.
