# Ciclo de vida e privacidade dos dados

**Status:** diretriz de produto e requisitos de implementação; não é parecer jurídico nem declaração de conformidade LGPD. Deve ser revisada com orientação jurídica antes do lançamento comercial.

## 1. Princípios obrigatórios

- Coletar somente os dados necessários para executar o serviço contratado e as funcionalidades escolhidas.
- Definir finalidade, responsável interno, pessoas com acesso e prazo de retenção para cada categoria de dado antes de ativar um fluxo.
- Separar dados por tenant em consultas, arquivos, logs, exportações e rotinas de suporte.
- Não usar dados de convidados para publicidade, enriquecimento de perfil ou finalidades incompatíveis com a organização do evento.
- Não usar dados reais de crianças em desenvolvimento, demonstrações, fixtures, testes automatizados ou ambientes de homologação.
- Não considerar o consentimento como justificativa automática para qualquer tratamento; a base legal e os avisos aplicáveis devem ser avaliados por finalidade.

## 2. Inventário mínimo por categoria

| Categoria | Exemplos | Regra de minimização |
|---|---|---|
| Contratante | Nome, telefone, e-mail | Solicitar apenas canais necessários para atendimento e contrato |
| Evento | Data, local, tema, instruções | Não solicitar endereço residencial ou detalhes pessoais sem necessidade |
| Convidados | Nome, RSVP, quantidade de acompanhantes | Preferir nome e resposta; telefone/e-mail somente quando o recurso exigir |
| Crianças | Nome ou imagem eventualmente incluídos no convite | Evitar dados identificadores desnecessários; restringir acesso e exposição pública |
| Mídia | Fotos, vídeos, artes e áudios | Registrar origem, autorização aplicável, finalidade e prazo de disponibilidade |
| Operação | Usuário, papel, ações e falhas técnicas | Não registrar conteúdo de convites, tokens, credenciais ou contatos completos |

## 3. Regras especiais para dados de crianças e adolescentes

- O briefing deve explicar claramente quando o evento envolve criança e quais dados/imagens serão publicados.
- A coleta e publicação de dados ou imagens de crianças deve passar por avaliação específica de melhor interesse, base legal, transparência e autorização/representação aplicável, antes da publicação.
- Não publicar telefone, e-mail, endereço residencial, escola, rotina, localização em tempo real ou outros detalhes sensíveis no convite público.
- Oferecer prévia privada ao contratante e checklist de revisão antes de publicar.
- Evitar indexação por mecanismos de busca para páginas de convite; usar URLs não previsíveis quando apropriado e não tratar URL obscura como controle de acesso suficiente.
- Não usar imagens de crianças em portfólio, anúncios ou redes sociais sem autorização específica para essa finalidade.
- Remover ou restringir imediatamente conteúdo quando houver solicitação válida, incidente ou risco à criança, preservando apenas o que for estritamente necessário por obrigação legal ou defesa de direitos.

## 4. Acesso e segurança operacional

- Acesso administrativo por conta individual; proibir credenciais compartilhadas.
- Aplicar menor privilégio: viewer somente leitura; operador limitado às tarefas operacionais; administração e suporte com escopo documentado.
- Revisar acessos de equipe em entrada, mudança de função e desligamento.
- Não expor chaves secretas, tokens de RSVP, links de administração ou service role no navegador, em mensagens de suporte ou nos logs.
- Tokens devem ser aleatórios, de alta entropia, armazenados como hash e revogáveis. Respostas públicas devem passar por endpoint server-side com limitação de tentativas.
- Arquivos devem ficar em bucket privado por padrão, com autorização validada no servidor e caminhos vinculados ao tenant/evento.
- Exportações e cópias de suporte devem ser protegidas, limitadas no tempo e eliminadas após o atendimento.

## 5. Retenção e descarte — proposta inicial

Os prazos abaixo são **parâmetros de produto a validar** com requisitos contratuais, fiscais, consumeristas e jurídicos antes da operação. Não são prazos legais afirmados.

| Dado | Padrão proposto | Ação ao fim do prazo |
|---|---|---|
| Briefing incompleto sem contratação | 90 dias após último contato | Excluir ou anonimizar |
| Lista de convidados e RSVP | Até 90 dias após o evento | Excluir contatos e respostas individualizadas; manter apenas métricas agregadas se úteis |
| Fotos, vídeos e arquivos do evento | Até 180 dias após o evento, salvo prazo contratado diferente | Excluir objetos e metadados; confirmar exceções contratuais |
| Convite público | Despublicar até 30 dias após o evento, salvo extensão solicitada | Revogar token/link público e retirar indexação quando possível |
| Dados cadastrais e documentos contratuais | Conforme prazo de guarda definido após análise jurídica/contábil | Restringir acesso e eliminar ao término da obrigação |
| Logs de segurança | 180 dias como ponto inicial de revisão | Eliminar/anonimizar, preservando apenas evidência legalmente necessária |
| Backups | Ciclo técnico proposto de até 35 dias | Expiração automática; não restaurar dados eliminados sem reaplicar solicitações de descarte |

O sistema deverá permitir configurar exceções por obrigação legal, disputa, prevenção a fraude ou solicitação contratual documentada, com acesso restrito e prazo de revisão.

## 6. Solicitações de titulares

Criar processo interno para receber, verificar e registrar solicitações de acesso, correção, informação, oposição, portabilidade quando aplicável, eliminação ou revogação. Antes de executar, verificar identidade de forma proporcional e confirmar se existem obrigações de retenção ou direitos de terceiros. Registrar a decisão e a data, sem copiar dados excessivos para o log.

## 7. Incidentes

- Disponibilizar canal interno para reportar perda, acesso indevido, publicação errada ou exposição de dados.
- Conter o incidente, preservar evidências mínimas, identificar tenants e pessoas potencialmente afetadas e revogar credenciais/tokens quando necessário.
- Acionar responsável de privacidade/segurança e avaliar comunicação aos titulares e à autoridade competente nos termos e prazos aplicáveis.
- Documentar causa, impacto, medidas corretivas e teste de prevenção; não apagar evidências necessárias à investigação.

## 8. Requisitos técnicos antes de produção

- [ ] Inventário de dados, finalidade, base legal avaliada e responsáveis por fluxo.
- [ ] Avisos de privacidade e termos revisados para cada público.
- [ ] Consentimentos/autorização específicos quando aplicáveis, inclusive uso de imagem e portfólio.
- [ ] Políticas de acesso por tenant e papéis testadas.
- [ ] Bucket privado, políticas de Storage e exclusão de objetos testados.
- [ ] Despublicação, expiração e revogação de links testadas.
- [ ] Rotinas de retenção, anonimização e descarte implementadas e auditáveis.
- [ ] Processo de solicitação de titulares e resposta a incidentes ensaiado.
- [ ] Backups, restauração e reaplicação de exclusões testados.
- [ ] Revisão jurídica e de segurança concluída antes de receber dados reais.

## 9. Limites atuais

Esta diretriz é documental. Não existem ainda rotinas implementadas de retenção, eliminação, anonimização, gestão de solicitações ou resposta a incidentes na plataforma. Os prazos são propostas para decisão futura e não devem ser apresentados como política já operacional.
