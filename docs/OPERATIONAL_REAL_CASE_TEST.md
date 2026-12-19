# Protocolo de teste operacional prolongado — CELEBRAH FESTSHOW

**Estado:** preparação documental; ainda não executado com pedidos reais.  
**Objetivo:** acompanhar a operação real de ponta a ponta, registrar tempos, falhas, retrabalho, custos e decisões antes de implementar os bloqueios automáticos de etapas.  
**Regra:** este protocolo não autoriza divulgação, campanha, contratação paga ou venda. O repositório permanece em desenvolvimento interno e os recursos não homologados não podem ser prometidos.

## 1. O que conta como teste real

É considerado evidência operacional real:
- um pedido legítimo de cliente, somente quando a CELEBRAH estiver autorizada e apta a recebê-lo; ou
- o evento-piloto real, gratuito e autorizado, previsto no roteiro do projeto.

Dados fictícios servem apenas para testar fórmulas, telas e cenários técnicos. Não contam como teste operacional real.

Não iniciar o acompanhamento com dados pessoais até haver finalidade definida, informação ao titular/contratante e coleta mínima necessária. Para evento infantil, confirmar autorizações aplicáveis para nomes, fotos, voz e materiais.

## 2. Pré-condições para iniciar

- [ ] Confirmar se o caso é pedido real autorizado ou evento-piloto gratuito.
- [ ] Identificar responsável pelo contratante e obter concordância sobre escopo e acompanhamento.
- [ ] Registrar somente informações fornecidas ou confirmadas; campos desconhecidos ficam como Pendente de informação.
- [ ] Delimitar entregáveis, itens fora do escopo, revisões e forma de aprovação.
- [ ] Confirmar que cada recurso incluído está implementado e testado; recurso não homologado fica fora da entrega.
- [ ] Definir responsável por briefing, produção, revisão, atendimento e encerramento.
- [ ] Preparar cópia de segurança dos arquivos de trabalho e controle de versões.
- [ ] Preparar contingência manual para qualquer etapa que dependa de recurso ainda não implementado.

**Gate de início:** não começar produção até que escopo, informações essenciais, autorizações aplicáveis e responsáveis estejam registrados.

## 3. Registro cronológico por caso

Criar um registro separado para cada pedido/evento, com identificador interno não identificável publicamente. Não colocar telefones, endereços residenciais, nomes de crianças ou links privados em relatórios públicos ou commits.

| Marco | Data/hora | Responsável | Evidência | Situação/observação |
|---|---|---|---|---|
| Primeiro contato/entrada | Pendente | Pendente | Pendente | Pendente |
| Escopo e contratação/autorização | Pendente | Pendente | Pendente | Pendente |
| Briefing recebido | Pendente | Pendente | Pendente | Pendente |
| Materiais recebidos | Pendente | Pendente | Pendente | Pendente |
| Briefing considerado completo | Pendente | Pendente | Pendente | Pendente |
| Início da produção | Pendente | Pendente | Pendente | Pendente |
| Revisão interna | Pendente | Pendente | Pendente | Pendente |
| Envio para aprovação | Pendente | Pendente | Pendente | Pendente |
| Retorno do contratante | Pendente | Pendente | Pendente | Pendente |
| Ajustes/retrabalho | Pendente | Pendente | Pendente | Pendente |
| Aprovação final | Pendente | Pendente | Pendente | Pendente |
| Entrega/encerramento | Pendente | Pendente | Pendente | Pendente |
| Pós-evento/feedback | Pendente | Pendente | Pendente | Pendente |

Registrar cada ocorrência com data/hora, etapa, descrição objetiva, impacto, solução aplicada, tempo gasto e se houve repetição.

## 4. Métricas obrigatórias

- Tempo entre entrada e briefing completo.
- Tempo efetivo de produção por entregável.
- Tempo de revisão interna e aprovação do contratante.
- Quantidade de rodadas de revisão e motivo.
- Tempo de atendimento e quantidade de solicitações.
- Falhas técnicas, indisponibilidades e soluções manuais.
- Retrabalho e causa raiz.
- Custos diretos e horas de trabalho por função.
- Atrasos, dependências e informações que chegaram incompletas.
- Divergências entre o combinado e o que foi entregue.
- Feedback do contratante e confirmação de recebimento.

Não preencher métricas com estimativas apresentadas como fatos. Se não houver medição, registrar Não medido.

## 5. Registro de ocorrência

Para cada problema, preencher:
1. ID da ocorrência.
2. Caso/pedido relacionado (identificador interno).
3. Etapa em que ocorreu.
4. O que deveria acontecer.
5. O que aconteceu de fato.
6. Impacto no cliente, prazo, custo, segurança ou qualidade.
7. Contorno aplicado.
8. Causa provável e evidência.
9. Correção definitiva necessária.
10. Reteste realizado e resultado.

Classificar como crítico, alto, médio ou baixo, justificando a classificação. Falhas de privacidade, isolamento de dados, exposição de segredos ou entrega indevida são bloqueadores críticos.

## 6. Relação com os bloqueios automáticos de etapas

Durante o teste, registrar toda tentativa ou situação em que uma etapa avançou sem que seus pré-requisitos estivessem atendidos. Não implementar bloqueios antes de conhecer o fluxo real e revisar os requisitos.

A matriz inicial para validação é:

| Transição pretendida | Condições que precisam ser verificadas | Evidência exigida |
|---|---|---|
| Entrada → briefing completo | Campos essenciais e autorizações aplicáveis recebidos | Briefing conferido |
| Briefing → produção | Escopo congelado, materiais necessários e responsáveis definidos | Checklist de início |
| Produção → revisão interna | Entregáveis previstos concluídos | Arquivos/versões |
| Revisão interna → aprovação do contratante | Revisão interna concluída e pendências críticas resolvidas | Registro de revisão |
| Aprovação → entrega/publicação | Aprovação explícita e verificações aplicáveis concluídas | Registro de aprovação e checklist |
| Entrega → encerramento | Entrega confirmada, pendências e destino dos dados registrados | Confirmação de recebimento |

A matriz é uma proposta de trabalho, não uma funcionalidade implementada. As condições finais devem ser ajustadas com base nas ocorrências reais e nas regras comerciais aprovadas.

## 7. Critérios para encerrar o teste prolongado

O teste só poderá ser considerado concluído quando:
- os casos reais acompanhados percorrerem o ciclo completo definido;
- todas as etapas tiverem registros e evidências suficientes;
- tempos, custos, revisões e retrabalho estiverem medidos ou explicitamente marcados como não medidos;
- falhas e desvios tiverem causa, impacto e encaminhamento documentados;
- não houver incidente crítico de segurança ou privacidade sem solução;
- o fluxo operacional revisado estiver aprovado para servir de base aos bloqueios automáticos.

A quantidade de casos e a janela mínima de observação devem ser definidas antes de declarar a amostra suficiente. Não declarar o teste prolongado aprovado com base em um caso incompleto ou em simulações.

## 8. Próxima etapa: bloqueios automáticos

Após o encerramento e a análise do teste operacional:
1. consolidar o fluxo real e suas exceções legítimas;
2. aprovar a matriz final de pré-requisitos por transição;
3. implementar validações no servidor, não apenas desabilitar botões na interface;
4. registrar motivo do bloqueio e usuário/ação responsável;
5. testar tentativas de avanço indevido, concorrência e permissões;
6. executar regressão e retestar o fluxo completo.

**Regra de segurança:** não enfraquecer RLS, autenticação ou validações server-side para permitir avanço de etapa.

## 9. Estado atual

- Planilha de controle v1.2: fórmulas e cenários sintéticos testados; não é sistema operacional integrado.
- Banco multiempresa: 90/90 verificações pgTAP aprovadas em ambiente local descartável; não implantado em projeto remoto da CELEBRAH.
- Painel operacional, autenticação ponta a ponta e fluxo completo de pedidos: ainda não comprovados como implementados.
- Teste operacional prolongado com pedido/evento real: pendente de caso real autorizado.
- Bloqueios automáticos: pendentes; dependem da análise do teste operacional e da implementação do fluxo operacional.
- Recursos adicionais (RSVP, painel de convidados, música, galeria, lembretes, envio integrado, links individuais, mapa e presentes): continuam fora da homologação até a conclusão das prioridades anteriores.
