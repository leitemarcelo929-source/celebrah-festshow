# Uso operacional do briefing de WhatsApp — CELEBRAH FESTSHOW

**Estado:** padrão de atendimento aprovado; este documento orienta a coleta, não implementa formulário, portal ou automação.
**Aplicação:** futuros atendimentos e o primeiro caso-piloto autorizado.
**Regra de dados:** registrar somente informações fornecidas ou confirmadas pelo contratante. Campo desconhecido permanece como “A definir” ou “Pendente de informação”.

## 1. Canal e sequência de atendimento

1. Enviar a mensagem de apresentação da CELEBRAH.
2. Enviar o “Briefing Oficial do Evento” aprovado para WhatsApp.
3. Receber as respostas e identificar campos ausentes, contraditórios ou que precisam de confirmação.
4. Devolver ao contratante um resumo objetivo das informações essenciais para conferência.
5. Só considerar o briefing completo após confirmação dos dados necessários ao escopo.
6. Registrar a data/hora de recebimento, conferência e confirmação no controle interno do caso.

O envio do briefing não significa contratação, aprovação de escopo, disponibilidade automática de recursos ou autorização para publicar materiais.

## 2. Mapeamento para o registro interno do caso

| Grupo do briefing | Registro operacional | Critério de conferência |
|---|---|---|
| Dados do responsável | Identificador do caso e contato mínimo necessário | Responsável e canal de retorno confirmados |
| Informações do evento | Tipo, homenageado, data e horários | Nomes, data e horários confirmados |
| Local da celebração | Local e endereço/link fornecidos | Endereço e rota conferidos com o contratante |
| Tema e identidade visual | Tema, cores, estilo e referências | Materiais recebidos e autorização de uso verificada |
| Texto do convite | Texto, anfitrião, orientações e dress code | Ortografia e conteúdo aprovados pelo contratante |
| Recursos desejados | Solicitações registradas separadamente das funcionalidades disponíveis | Disponibilidade técnica e escopo confirmados antes de prometer |
| Quantidade de convites | Estimativa e regra de contagem por envio | Quantidade e agrupamento confirmados |
| Prazos e observações | Data desejada e dependências | Prazo aceito pela operação, sem promessa automática |
| Confirmação | Evidência de conferência e aprovação | Registro de quem confirmou e quando |

## 3. Estados internos sugeridos para o briefing

- **Aguardando envio:** briefing encaminhado, sem respostas completas.
- **Recebido — em conferência:** respostas recebidas, ainda não validadas.
- **Pendente de informação:** faltam dados essenciais ou há divergências.
- **Aguardando confirmação:** resumo enviado ao contratante para conferência.
- **Completo e confirmado:** informações essenciais conferidas e confirmadas.
- **Suspenso:** existe impedimento, autorização ausente ou risco que impede prosseguir.

Esses estados são uma proposta de controle operacional. Não representam estados já implementados no painel ou banco de dados.

## 4. Gate para iniciar produção

Não iniciar produção até que estejam registrados:
- identificação do responsável e canal de contato;
- tipo de evento, homenageado, data e horário essenciais;
- conteúdo e endereço necessários ao entregável contratado;
- tema/referências suficientes para a criação, quando aplicável;
- materiais necessários e autorização de uso;
- quantidade estimada e escopo contratado/autorizado;
- prazo confirmado pela operação;
- recursos solicitados separados dos recursos efetivamente disponíveis;
- confirmação do contratante sobre o resumo do briefing.

Se algum item não for aplicável, registrar “Não se aplica” e o motivo. Não preencher lacunas por suposição.

## 5. Privacidade e segurança

- Não copiar telefones, endereços residenciais, nomes de crianças, fotos, links privados ou conversas para issues, pull requests, commits ou documentação pública.
- Manter dados do cliente somente no ambiente operacional autorizado, com acesso limitado e finalidade definida.
- Para imagens, voz e materiais de terceiros, confirmar autorização antes de utilizar.
- Não usar dados reais em testes técnicos; utilizar dados fictícios claramente identificados.
- Definir retenção e descarte de dados antes do piloto; não manter cópias sem necessidade.
- Não automatizar mensagens a convidados sem fluxo implementado, testado e consentimento aplicável.

## 6. Evidências mínimas no teste operacional

Para cada caso, registrar apenas um identificador interno não identificável publicamente e:
- data/hora do envio do briefing;
- data/hora do recebimento;
- número de rodadas para completar informações;
- itens que mais geraram dúvidas ou retrabalho;
- data/hora da confirmação do contratante;
- tempo total até briefing completo;
- campos pendentes e como foram resolvidos;
- divergências identificadas antes da produção.

Não declarar o briefing aprovado sem confirmação verificável. Não inventar medições retroativamente.

## 7. Relação com o protocolo de teste prolongado

Este documento complementa `docs/OPERATIONAL_REAL_CASE_TEST.md` e o roteiro do piloto em `docs/PILOT_RUNBOOK.md`. O primeiro caso real autorizado deverá usar o briefing aprovado para WhatsApp, respeitando todas as pré-condições de autorização, escopo, privacidade e capacidade técnica.

**Limite:** este padrão organiza a entrada de informações. Não comprova que portal, painel, RSVP, automações ou bloqueios de etapa estejam implementados.
