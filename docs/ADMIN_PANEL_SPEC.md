# Especificação funcional — painel administrativo inicial

**Estado:** especificação de produto e critérios de aceite. Não representa interface implementada.

## Objetivo do primeiro painel

Permitir que a equipe CELEBRAH FESTSHOW organize clientes, eventos e pedidos em um único ambiente autenticado, com separação rigorosa entre empresas (tenants). O primeiro corte deve priorizar operação interna e não expor funções incompletas aos clientes finais.

## Princípios de interface

- Interface responsiva, com prioridade para uso em notebook e celular.
- Navegação simples: Visão geral, Clientes, Eventos, Pedidos, Catálogo e Equipe (Equipe somente para owner/admin).
- Sempre mostrar o contexto da empresa ativa; nunca misturar dados de tenants.
- Estados vazios devem orientar a próxima ação sem simular dados reais.
- Ações destrutivas exigem confirmação e registro de auditoria.
- Mensagens de erro devem ser claras, sem revelar SQL, tokens, chaves ou detalhes internos.
- A interface não deve mostrar botões de recursos ainda não implementados.

## Escopo do MVP administrativo

### 1. Autenticação e sessão
- Login por e-mail e senha via Supabase Auth.
- Recuperação de senha por fluxo seguro.
- Encerramento de sessão.
- Rotas administrativas protegidas; sem sessão válida, redirecionar para login.
- Nunca armazenar service role ou secret key no navegador.

### 2. Contexto da empresa
- Carregar apenas empresas em que o usuário possua membership.
- Se houver mais de uma empresa, permitir seleção explícita.
- Toda consulta e mutação operacional deve incluir tenant ativo e continuar protegida por RLS.
- Não permitir que o navegador crie ou altere memberships diretamente.

### 3. Visão geral
- Indicadores básicos: eventos em preparação, próximos eventos, pedidos aguardando pagamento e tarefas pendentes.
- Indicadores calculados apenas a partir dos dados do tenant ativo.
- Estado vazio quando não houver registros; não inventar métricas.

### 4. Clientes
- Listar, pesquisar e cadastrar contratantes.
- Campos iniciais: nome completo, e-mail, telefone e observações internas.
- Validar formato de e-mail e normalizar telefone sem descartar o valor original informado.
- Permitir editar e arquivar conforme política operacional definida; exclusão física não deve ser padrão.
- Não exibir observações internas em páginas públicas.

### 5. Eventos
- Criar e editar evento ligado a um cliente do mesmo tenant.
- Campos: título, tipo, tema, data/hora de início e fim, nome do local, endereço, link de mapa e status.
- Validar fim igual ou posterior ao início.
- Status iniciais: rascunho, em preparação, publicado, concluído e cancelado.
- Publicação do convite não faz parte deste primeiro corte.

### 6. Pedidos
- Criar pedido para cliente e, opcionalmente, evento do mesmo tenant.
- Adicionar itens a partir do catálogo aprovado ou como item personalizado com snapshot.
- Guardar nome, quantidade, preço unitário e total no pedido.
- Valores em centavos inteiros; moeda BRL por padrão.
- Desconto não pode exceder subtotal; total deve ser subtotal menos desconto.
- Não habilitar cobrança ou pagamento online no primeiro corte.

### 7. Catálogo
- Exibir somente pacotes/adicionais marcados como ativos.
- Rascunhos e itens em avaliação não aparecem para operadores comuns.
- Gestão de preços e ativação fica restrita a owner/admin e deve ter trilha de auditoria.
- Enquanto escopo, preço, prazo, custo e margem não estiverem aprovados, os itens permanecem em rascunho.

### 8. Equipe e permissões
- Owner: titular e controle integral da empresa.
- Admin: gestão operacional e de equipe conforme regras aprovadas.
- Operator: clientes, eventos e pedidos; sem gestão de equipe ou auditoria.
- Viewer: consulta sem alteração.
- A criação, convite, alteração de papel e remoção de membership devem passar por endpoint server-side com validação de owner/admin, tenant e prevenção de autoelevação.
- Toda mudança de permissão deve gerar log de auditoria.

## Fora do primeiro corte

- Página pública de convite.
- RSVP público.
- Disparo de WhatsApp ou e-mail.
- Galeria pública, música e upload compartilhado.
- Pagamentos e emissão fiscal.
- Portal de autoatendimento para clientes.
- Aplicativo nativo.

Esses módulos só entram depois de especificação própria, implementação, testes de segurança e validação ponta a ponta.

## Critérios de aceite

1. Usuário sem sessão não acessa rotas administrativas.
2. Usuário de tenant A não visualiza nem altera dados do tenant B.
3. Viewer não cria, edita ou exclui registros operacionais.
4. Operator não administra membros nem consulta auditoria restrita.
5. Tenant ativo é explícito e não é confiado como autorização; RLS continua sendo a barreira real.
6. Erros e estados vazios são tratados sem dados fictícios.
7. Nenhum recurso fora do escopo aparece como funcional.
8. A interface funciona em larguras mobile e desktop.
9. Não há chaves secretas no bundle do frontend.
10. Fluxos críticos são cobertos por testes automatizados e manuais antes de piloto.

## Dependências técnicas

- Ambiente Supabase dedicado e validado.
- Migration revisada e aplicada primeiro em ambiente local.
- Auth configurado e políticas de sessão testadas.
- Funções server-side para provisionamento de tenant e memberships.
- Políticas de Storage definidas antes de habilitar uploads.
- Dados sintéticos para QA.

## Regra de lançamento

O painel só poderá ser considerado operacional após autenticação, permissões, isolamento multiempresa, operações CRUD, auditoria, testes mobile e regressão terem sido verificados em ambiente executável. Até lá, esta especificação é apenas planejamento versionado.


## 7. Confirmação financeira e liberação faseada — requisito aprovado em 22/12/2026

O painel interno deverá ter uma área de pagamento vinculada ao pedido/evento, separada da visão do contratante. O fluxo mínimo:

1. Registrar o recebimento do sinal com ator e timestamp; isso autoriza o início da produção, mas não libera a quota integral.
2. Quando convite e painel estiverem prontos, um operador CELEBRAH autorizado registra esse marco e o sistema concede exatamente 20 convites iniciais uma única vez.
3. Após o consumo dos 20, o painel do cliente bloqueia novos compartilhamentos e preserva os rascunhos.
4. Um usuário interno com permissão financeira específica confirma o recebimento do saldo, informando referência/observação mínima. A confirmação concede a parcela restante contratada em operação idempotente.
5. Ações, ator, pedido/evento, timestamp, referência e concessões resultantes devem ser auditáveis. Contratante e operador sem permissão financeira não podem confirmar quitação.

**Limite atual:** o schema existente tem apenas status gerais de pedido e não contém trilha estruturada de pagamentos nem entitlement do Painel do Cliente. Portanto, esta seção é requisito de projeto, não funcionalidade já disponível. A implementação deve aguardar o modelo físico, as policies e os testes de segurança; nenhuma alteração remota é autorizada.


## 8. Ciclo de produção e entrega — referência de processo

O processo de entrada, briefing, proposta, contratação, sinal, produção, QA, liberação de 20, prévia, correções, publicação e encerramento está detalhado em `docs/PRODUCTION_LIFECYCLE_AND_DELIVERY_GATES.md`.

A interface deverá separar estado do pedido, estado financeiro, tarefas, revisão do convite, QA do painel, quota e entrega. Não usar um status genérico para representar esses domínios. A tabela atual `production_tasks` não prova prontidão, não registra revisão/QA e ainda possui escrita por roles genéricas; não deve ser usada como gate CAP-06. Nenhuma etapa exige aceite formal do contratante para a tranche inicial além das regras comerciais já aprovadas.


## 9. Central de Projetos por Cliente — proposta documental

A Central deverá reunir, por evento e pedido, briefing, materiais, tarefas, versões de artefatos, revisões, aprovações e entregas. A especificação e a matriz de lacunas estão em `docs/CENTRAL_CLIENT_PROJECTS_SPEC.md`.

A Central deve reutilizar clientes, eventos, pedidos, arquivos, convites, tarefas e auditoria já existentes; não duplicar essas entidades. Briefing estruturado, versões de artefatos, comentários, aprovações e entregas ainda não foram localizados como estruturas completas no schema. A interface não pode apresentar essas capacidades como funcionais antes da implementação e QA.

O acesso do contratante permanece limitado ao pedido/evento autorizado e depende do modelo específico do portal; não adicionar contratantes a `memberships` como atalho. Upload permanece desabilitado até implementar e testar Storage privado. A Central não pode alterar pagamentos, quota ou estados financeiros por conclusão de tarefas.
