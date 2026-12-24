# CELEBRAH RELACIONAMENTO — especificação funcional e de dados

**Data:** 23/12/2026  
**Status:** proposta arquitetural/documental; não implementada.  
**Branch de referência:** `feature/painel-cliente-mvp`  
**Dependências:** `docs/ARCHITECTURE.md`, `docs/PAINEL_CLIENTE_OPERATION_AUTHORIZATION_MATRIX.md`, política de privacidade e governança de acesso.

## 1. Objetivo

Criar o módulo **CELEBRAH RELACIONAMENTO**, um CRM interno para manter relacionamento de longo prazo com pessoas que contrataram serviços da CELEBRAH FESTSHOW. O módulo deve permitir consultar o histórico comercial, organizar datas importantes fornecidas voluntariamente, programar lembretes para a equipe e, em etapa posterior, enviar comunicações autorizadas.

O CRM não é o painel do contratante, não é a lista de convidados e não é uma base para marketing indiscriminado. Seu propósito é ajudar a empresa a prestar um atendimento melhor e estimular recompra sem invadir a privacidade.

## 2. Decisão arquitetural proposta

1. Reutilizar `clients` como cadastro mestre do contratante. Não criar uma segunda tabela de pessoas/contratantes nem duplicar nome, telefone e e-mail em um cadastro paralelo.
2. Manter o CRM como domínio lógico separado do fluxo operacional de eventos, convites, convidados, pagamentos e cotas.
3. Destino previsto: projeto Supabase cloud dedicado à CELEBRAH, ainda não criado/configurado. O CRM e a operação poderão compartilhar esse projeto, com tabelas, políticas, permissões e funções separadas.
4. Não usar o projeto `convite-minecraft`, que é independente.
5. Não implantar integração com WhatsApp, e-mail marketing, automações ou campanhas até que fornecedor, custos, consentimentos, segurança e fluxo de descadastramento sejam avaliados.
6. Nenhuma alteração de banco, migration, Auth, RLS, Storage, função, integração ou envio real é autorizada por esta especificação.

## 3. Escopo funcional

### 3.1 Cadastro e histórico do contratante

O CRM consulta o registro mestre em `clients` e apresenta, conforme permissões:
- nome e meios de contato necessários ao atendimento;
- contratações/pedidos e eventos associados;
- serviços efetivamente contratados;
- último contato registrado;
- tarefas de relacionamento em aberto;
- preferências que o próprio cliente informou e que sejam úteis ao atendimento.

O histórico deve ser obtido por relações com pedidos e eventos existentes. Não copiar dados de convidados ou familiares para o perfil comercial do contratante.

### 3.2 Datas importantes

Permitir registrar datas que o próprio contratante forneça e escolha compartilhar, como:
- aniversário do próprio contratante;
- aniversário de casamento;
- outra data especial escolhida pelo cliente.

Para datas relacionadas a crianças ou outros familiares, coletar somente quando houver necessidade clara, informação voluntária, finalidade definida e salvaguardas apropriadas. Não criar cadastro de crianças, não importar datas da lista de convidados e não inferir datas a partir de convites/eventos. Preferir não armazenar ano de nascimento quando mês/dia bastar para o lembrete.

Cada data deve registrar: cliente, tipo/categoria, mês/dia ou data completa quando necessária, origem, finalidade, data de inclusão, estado ativo/inativo e base/registro de autorização aplicável. O cliente/equipe deve poder corrigir ou remover a data.

### 3.3 Agenda e tarefas de relacionamento

A primeira versão deve funcionar como agenda interna, sem disparo automático:
- criar lembrete para a equipe;
- indicar cliente, motivo e data prevista;
- atribuir responsável;
- marcar como pendente, concluído ou cancelado;
- registrar resultado mínimo do contato;
- evitar criar tarefas duplicadas para a mesma ocasião.

Exemplos: preparar uma mensagem de aniversário, agradecer após evento, fazer acompanhamento pós-venda ou lembrar de apresentar um serviço novo a um cliente que demonstrou interesse.

### 3.4 Mensagens e campanhas — fase posterior

Somente depois de aprovação específica, poderá existir envio de:
- mensagens de serviço ligadas a uma contratação ativa;
- mensagens de relacionamento individuais;
- campanhas promocionais para clientes que tenham autorizado esse tipo de comunicação.

Mensagem operacional necessária à execução de um contrato deve ter finalidade e canal próprios e não pode ser usada como pretexto para propaganda. Marketing e promoções devem ter autorização/base legal apropriada, transparência, identificação da CELEBRAH e mecanismo simples de descadastramento.

O CRM deve manter lista de supressão: um pedido de não receber marketing deve impedir novos envios promocionais por todos os canais integrados, sem impedir mensagens estritamente necessárias ao contrato quando legalmente cabíveis.

## 4. Modelo lógico proposto

As entidades abaixo são propostas conceituais; nomes finais, FKs e constraints dependem da revisão do schema real.

| Entidade lógica | Responsabilidade |
|---|---|
| `clients` (existente) | Cadastro mestre do contratante; não duplicar |
| `client_relationship_preferences` | Preferências de canal/frequência e estado de relacionamento |
| `client_important_dates` | Datas especiais fornecidas voluntariamente, com finalidade e origem |
| `client_communication_consents` | Histórico append-only de autorização, alteração e retirada por finalidade/canal |
| `client_contact_suppression` | Bloqueio de marketing/descadastramento, com escopo e data |
| `relationship_tasks` | Lembretes internos e tarefas de acompanhamento |
| `outbound_message_records` | Registro de mensagens futuras, finalidade, template, destinatário, provedor e resultado; sem guardar conteúdo excessivo |
| `campaigns` (fase posterior) | Segmentação e campanhas aprovadas, com critérios transparentes e exclusão de quem não autorizou |

Todas as tabelas devem ter escopo de tenant e integridade referencial composta com o cliente. Tabelas expostas exigem RLS; tabelas internas sensíveis devem preferencialmente ficar em schema não exposto e ainda ter defesa em profundidade. Nenhuma política pode confiar em tenant_id, papel, finalidade ou consentimento enviados livremente pelo navegador.

## 5. Consentimento, privacidade e proteção de dados

1. Registrar autorização de marketing separadamente por canal (por exemplo, WhatsApp e e-mail) e finalidade; não presumir consentimento porque a pessoa contratou.
2. Guardar evidência mínima: quem registrou, quando, origem, texto/versão apresentado, finalidade, canal e estado. Retirada deve ser registrada como novo evento, sem apagar o histórico.
3. Não enviar campanha a cliente sem estado válido e verificável para o canal/finalidade.
4. Respeitar descadastramento e lista de supressão antes de cada envio, inclusive em campanhas já preparadas.
5. Coletar somente dados necessários, definir retenção e permitir correção/eliminação conforme obrigações legais e contratuais.
6. Não registrar dados sensíveis, informações íntimas ou dados de crianças sem necessidade e avaliação específica. Datas de crianças não devem ser requisito do MVP.
7. Aplicar menor privilégio, trilha de auditoria, proteção contra exportação em massa e acesso restrito a listas de clientes.
8. Não compartilhar dados com fornecedores de mensagens sem avaliar contrato, finalidade, segurança, localização/tratamento dos dados e papéis de controlador/operador.
9. Definir política de privacidade clara e canal para solicitações do titular antes de abrir o CRM a uso real.

## 6. Regras de comunicação

- Categorizar cada mensagem como `transactional_service`, `relationship` ou `marketing`.
- O sistema deve validar finalidade, canal, consentimento e supressão no servidor imediatamente antes do envio.
- Mensagens de marketing devem ter identificação da CELEBRAH e opção clara de parar de receber.
- Configurar limites de frequência, horário de silêncio e prevenção de duplicidade; valores exatos ficam pendentes de política operacional.
- Registrar tentativa, provedor, ID externo, status e falha sem armazenar dados desnecessários.
- Retry deve ser idempotente; timeout exige consulta do estado antes de repetir o disparo.
- Não prometer entrega/leitura apenas porque a API aceitou a solicitação.
- Na primeira fase, a ferramenta apenas cria lembretes para uma pessoa da equipe; o envio é manual e só ocorre após verificação da autorização e do canal.

## 7. Permissões internas propostas

Separar leitura de CRM, edição cadastral, gestão de consentimento e disparo:
- `crm.read`: consultar perfil comercial mínimo e histórico autorizado;
- `crm.manage`: atualizar preferências e datas;
- `crm.consent.manage`: registrar autorização/retirada com evidência;
- `crm.task.manage`: criar e concluir tarefas de relacionamento;
- `crm.message.prepare`: preparar mensagem sem enviar;
- `crm.message.send`: enviar por canal aprovado, com escopo e verificações adicionais;
- `crm.export`: exportação excepcional, restrita e auditada.

Esses nomes são sugestões, não capabilities existentes ou concedidas. A governança deve definir quem pode conceder cada permissão, escopo por tenant/cliente, segregação de funções e auditoria. Não herdar acesso de `client.read` ou `client.manage` sem revisão formal.

## 8. Etapas recomendadas

| Etapa | Entrega | Gate |
|---|---|---|
| CRM-01 | Inventário do cadastro `clients`, relações e permissões existentes | Leitura documental/schema; sem alteração |
| CRM-02 | Modelo lógico, campos mínimos e política de retenção | Revisão de privacidade e integridade |
| CRM-03 | Agenda interna e tarefas manuais | Auth/RLS/capabilities e testes |
| CRM-04 | Preferências e registro de consentimento/retirada | Evidência e auditoria aprovadas |
| CRM-05 | Preparação de mensagens sem envio | Templates revisados e controles |
| CRM-06 | Integração com provedor e envio real | Aprovação específica de fornecedor, custo, segurança, LGPD e teste E2E |
| CRM-07 | Campanhas segmentadas e relatórios | Política de frequência, descadastro e medição aprovada |

## 9. Critérios de aceite antes de produção

- Um contratante não consegue consultar o CRM de outro tenant.
- A equipe só vê os clientes conforme tenant, função e escopo.
- Nenhuma data ou preferência é copiada automaticamente da lista de convidados.
- Retirada de autorização impede novo marketing no canal correspondente.
- Mensagem sem finalidade/canal/autorização aplicável é bloqueada.
- Duplicidade, concorrência e retry não causam envio duplicado.
- Descadastro funciona também para campanhas agendadas.
- Auditoria identifica quem consultou, alterou consentimento, preparou, aprovou ou enviou.
- Exportação é restrita, justificada e auditada.
- Políticas de retenção, correção e eliminação foram testadas.

## 10. Fora do escopo e bloqueios

Não fazem parte desta etapa:
- criar projeto Supabase ou banco remoto;
- executar migrations ou alterar tabelas existentes;
- importar lista de convidados ou contatos de terceiros;
- disparar mensagens reais;
- contratar WhatsApp Business API, ferramenta de e-mail ou serviço pago;
- automatizar campanhas;
- armazenar datas de crianças como padrão;
- ativar segmentação baseada em dados inferidos.

**Conclusão:** CELEBRAH RELACIONAMENTO fica incluído no desenho futuro da plataforma, usando `clients` como cadastro mestre e separando tarefas, preferências, consentimentos e comunicações. A primeira entrega recomendada é uma agenda interna manual. Automação e campanhas ficam para uma fase posterior, condicionadas a privacidade, consentimento, fornecedor e homologação.
