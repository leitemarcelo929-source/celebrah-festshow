# Central de Projetos por Cliente — especificação funcional e técnica

**Status:** primeira etapa documentada; não habilita uploads nem acesso a dados reais.
**Objetivo:** concentrar briefing, arquivos, referências, produção, aprovações e entregas de cada evento em um espaço independente.

## 1. Decisão de modelagem
A pasta de trabalho será vinculada a um evento e ao respectivo cliente, dentro do tenant CELEBRAH. Reutilizar clients, events, orders, order_items, production_tasks, media_assets e activity_logs existentes. Um cliente poderá ter vários eventos; cada evento terá seu próprio espaço de trabalho.

Nome exibido: [Cliente] — [Evento] — [Data]. Identificador interno: UUID do evento. Nunca usar nome/telefone do cliente como caminho de armazenamento.

## 2. Estrutura lógica da pasta
1. 00 — Resumo do projeto: cliente, evento, data, pacote/adicionais contratados, responsável e status.
2. 01 — Briefing e dados confirmados: nomes, idade quando necessária, tema, textos, data, horário, local, mapa e preferências.
3. 02 — Fotos e vídeos recebidos: originais, origem, autorização aplicável e observações.
4. 03 — Referências e identidade visual: imagens de referência, paleta, estilo e materiais fornecidos.
5. 04 — Convite digital: rascunhos, prévias, versão aprovada e entrega final.
6. 05 — Música personalizada: briefing, letra, versões, autorização/licença aplicável e arquivo aprovado.
7. 06 — Mini filme: seleção de mídia, roteiro, versões de revisão e arquivo final.
8. 07 — Outros entregáveis: itens previstos no pedido, sem criar promessa fora do contrato.
9. 08 — Aprovações e alterações: solicitações, responsável, data, versão e decisão.
10. 09 — Entrega e encerramento: checklist final, arquivos entregues, aceite e status de arquivamento.
Estas são categorias lógicas dentro do projeto; não exigem diretórios públicos ou armazenamento separado por tipo.

## 3. Fluxo operacional
1. Criar projeto: selecionar/cadastrar cliente, criar evento e associar pedido/itens contratados.
2. Receber materiais: registrar cada arquivo e sua categoria; não presumir dados ausentes.
3. Consolidar briefing: gerar ficha única com campos confirmados, pendentes e divergentes.
4. Planejar produção: criar tarefas somente para entregáveis contratados, com responsável, prazo e estado.
5. Produzir: trabalhar com materiais vinculados ao evento e manter versões identificadas.
6. Revisar: enviar prévia privada ao contratante; registrar aprovação ou pedido de alteração.
7. Entregar: marcar cada entregável como aprovado/entregue e guardar referência da versão final.
8. Encerrar: checklist, retenção e descarte conforme política aprovada.

## 4. Ficha consolidada e regras de verdade
- Confirmado: informado pelo cliente ou confirmado expressamente.
- Pendente: ainda não fornecido.
- Divergente: fontes diferentes apresentam valores conflitantes.
- Não aplicável: não faz parte do evento/serviço.

A IA pode resumir e criar materiais somente a partir de informações confirmadas. Nunca completar nome, idade, data, endereço, contato, preferências ou autorização por suposição. Antes de gerar artefato final, alertar sobre campos obrigatórios pendentes ou divergentes.

Toda saída criada por IA registra: evento de origem, entregável, versão, arquivos/fontes utilizados, data e estado (rascunho, revisão, aprovado, entregue). Aprovação humana obrigatória antes de enviar/publicar ao cliente.

## 5. Segurança e privacidade — bloqueios antes de upload real
- Exige autenticação e autorização por tenant/evento; RLS nas tabelas e policies próprias em storage.objects.
- Bucket privado event-media; nenhum upload anônimo ou link público permanente.
- Servidor valida JWT, membership, papel, evento, tamanho e MIME real antes de autorizar upload.
- Caminho gerado no servidor: <tenant_uuid>/<event_uuid>/<asset_uuid>/<random_filename.ext>.
- Não confiar em tenant_id, caminho, nome de arquivo ou categoria enviados pelo navegador.
- Owner/admin/operator podem operar; viewer somente consulta; clientes finais recebem apenas prévias explicitamente compartilhadas.
- Registrar origem e autorização aplicável para fotos, vídeos, música e uso de imagem. Eventos infantis exigem revisão específica antes de qualquer publicação.
- Registrar a autorização por finalidade: produção interna, entrega privada e divulgação pública são escopos distintos; receber um arquivo ou autorizar a produção não autoriza portfólio, redes sociais ou anúncios.
- Para pessoas menores de idade, verificar a autorização aplicável do responsável legal e registrar apenas evidência mínima necessária, sem coletar documentos pessoais desnecessários.
- Definir e aprovar política de retenção, acesso, exportação, correção, eliminação e tratamento de backups antes de receber materiais reais; enquanto a política não estiver definida, esse gate permanece bloqueado.
- URLs temporárias e escopadas; revogação e exclusão devem ser testadas.
- Não usar materiais reais de clientes em fixtures, testes ou demonstrações.

Gate: docs/STORAGE_SECURITY_SPEC.md deve ser implementada e testada antes de habilitar upload real. Até lá, usar somente dados sintéticos e arquivos de teste sem dados pessoais.

## 6. Integração com o núcleo existente
- clients: contratante e contatos necessários.
- events: evento que ancora a pasta de trabalho.
- orders/order_items: fonte do escopo contratado; não produzir entregável não contratado sem aprovação.
- production_tasks: tarefas, prazos e estado de produção.
- media_assets: metadados e vínculo seguro dos arquivos.
- activity_logs: auditoria das alterações relevantes.
- reminder_jobs: somente lembretes operacionais aprovados; sem mensagens reais nesta etapa.

Antes de criar migrations, conferir os schemas atuais e os campos já disponíveis para evitar duplicação. Qualquer coluna/tabela nova precisa de migration, RLS e testes pgTAP.

## 7. Telas do MVP
1. Projetos: lista por evento com busca por cliente, nome do evento, data e status.
2. Visão do projeto: resumo, pacote contratado, prazos, responsável e pendências.
3. Arquivos: categorias, prévia, metadados e autorização; upload só após gate de Storage.
4. Briefing: ficha estruturada com estado de confirmação por campo.
5. Produção: entregáveis e tarefas com status não iniciado, em produção, revisão, aprovado, entregue ou bloqueado.
6. Histórico: aprovações, alterações e versões.
Estados vazios orientam o próximo passo. Não mostrar botões para recursos ainda não implementados.

## 8. Critérios de aceite
- Um cliente pode ter múltiplos eventos, cada um com espaço de trabalho isolado.
- Usuários de tenant A não descobrem nem acessam projetos, metadados ou arquivos de tenant B.
- Um operador só acessa eventos do tenant autorizado.
- Arquivo não pode ser lido sem registro media_assets correspondente e autorização válida.
- Ficha distingue confirmado, pendente e divergente.
- Pedido controla os entregáveis; itens não contratados não aparecem como promessa.
- Cada versão e aprovação possui trilha de auditoria.
- Prévia privada não se torna pública por acidente.
- Exclusão/revogação de mídia invalida o objeto de forma verificável.
- Testes cobrem RLS, Storage, papéis, limites de arquivo e isolamento cross-tenant.

## 9. Sequência de implementação
Fase A — hoje: aprovar estrutura, preparar modelo de briefing e checklist, conferir schema e identificar reaproveitamento.
Fase B: implementar telas de projetos/briefing/tarefas com dados sintéticos, sem upload real, no branch próprio.
Fase C: implementar Storage privado, policies, fluxo server-side e testes de segurança.
Fase D: integrar uploads, prévias, versões, aprovações e histórico.
Fase E: validar fluxo completo com evento-piloto; só então habilitar dados reais e produção.

## 10. Limites desta entrega
Este documento é especificação. Não afirma que telas, uploads, IA integrada, Auth ou Storage estejam implementados. Não altera banco remoto, não publica recursos, não libera vendas e não modifica index.html.