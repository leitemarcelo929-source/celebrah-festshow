# CELEBRAH FESTSHOW — arquitetura inicial da plataforma

**Estado:** desenho técnico inicial versionado; migrations aplicadas e testadas somente em Supabase local descartável no GitHub Actions. Não implantado em infraestrutura remota.  
**Objetivo:** plataforma de operação de convites e eventos, preparada para múltiplos clientes/empresas sem cruzamento de dados.

## Princípios

1. **Multiempresa desde a primeira tabela operacional.** Cada registro operacional pertence a um `tenant_id`; chaves estrangeiras compostas impedem associar registros de empresas diferentes.
2. **Privacidade por padrão.** RLS em todas as tabelas expostas. Usuários autenticados só consultam dados dos tenants dos quais são membros. `viewer` consulta; `owner`, `admin` e `operator` podem operar os registros nos limites das policies.
3. **Público separado do administrativo.** Não há política `anon` nas tabelas. Página de convite e RSVP serão servidos por Edge Functions com tokens aleatórios/opacos, armazenados somente como hash, validação de publicação, limitação de tentativas e logs.
4. **Sem segredos no navegador.** Chaves secretas/service role ficam exclusivamente em ambiente server-side. O cliente usa somente chave publishable e sessão Auth.
5. **Histórico comercial imutável.** Itens de pedido guardam nome e preço de snapshot, para que alterações futuras no catálogo não mudem contratos antigos.
6. **Valores monetários em centavos inteiros.** Preços podem permanecer nulos enquanto não aprovados; nenhum preço é inventado nesta etapa.

## Módulos do núcleo

| Módulo | Tabelas | Responsabilidade |
|---|---|---|
| Empresas e acessos | `tenants`, `memberships` | Separação por cliente/empresa e papéis |
| Cadastro | `clients` | Contratantes e contatos |
| Eventos | `events` | Data, local, tema e estado da festa |
| Catálogo | `service_packages`, `add_on_services` | Pacotes e adicionais, sem ativar ofertas não validadas |
| Comercial | `orders`, `order_items` | Pedido, escopo e valores congelados no momento da venda |
| Convites | `invitations` | Página, slug, conteúdo e publicação |
| Convidados | `guests` | Lista, contatos, tamanho do grupo e resposta RSVP |
| Arquivos | `media_assets` | Referência segura a arquivos no Storage |
| Comunicação | `reminder_jobs` | Fila de lembretes com tentativas e retorno do provedor |
| Auditoria | `activity_logs` | Registro de ações administrativas |

## Fluxos que serão implementados sobre o núcleo

- **Briefing:** cadastro do contratante, evento, tema, data, local, preferências e materiais.
- **Produção:** pedido, pacote/adicionais, tarefas internas, revisão e aprovação.
- **Publicação:** convite em rascunho, prévia privada, checklist, publicação e arquivamento.
- **RSVP:** convidado acessa link individual; Edge Function valida token; resposta é gravada sem expor a tabela.
- **Lembretes:** operador agenda; worker/Edge Function envia; status, tentativas e ID do provedor ficam registrados.
- **Painéis:** visão operacional por tenant; painel do evento com convidados, confirmações, pendências e métricas.

## Papéis iniciais

- `owner`: titular da conta/empresa.
- `admin`: gestão de equipe e operação.
- `operator`: produção e atendimento operacional.
- `viewer`: consulta sem alteração.

A gestão de vínculos e os registros de auditoria ficam restritos ao servidor. O provisionamento inicial foi especificado como Edge Function autenticada que chama uma RPC transacional estreita; a RPC usa somente `auth.uid()` como identidade, papel inicial fixo `owner`, `search_path` vazio e EXECUTE restrito. A especificação está em `docs/PROVISIONING_SPEC.md`; nenhuma função foi implementada ou publicada. A matriz fina de permissões será validada antes da abertura a clientes.

## Validação já executada

Em 28/11/2026, o GitHub Actions iniciou um stack Supabase local descartável, aplicou as quatro migrations e executou as cinco suítes pgTAP: **90/90 testes passaram**. A cobertura inclui estrutura/privilégios, isolamento multiempresa, constraints, catálogo/snapshot/ciclo de vida dos itens e reconciliação dos totais dos pedidos. Evidências: [run #39 — 75/75](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46181801814) e [run #46 — 84/84 (marco anterior)](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46183284199) e [run #72 — 88/88 (marco anterior)](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46185251337) e [run #83 — 90/90 (validação mais recente)](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46186262270). O resultado valida somente os cenários expressamente cobertos pelos testes. Não significa implantação remota, auditoria independente, validação de Storage/Auth/Edge Functions ou prontidão para produção.

## Limites e pendências antes de produção

- Ainda não há projeto Supabase dedicado à CELEBRAH FESTSHOW. O projeto Supabase identificado para o convite Minecraft é independente e não será reutilizado.
- As migrations foram aplicadas somente ao banco local descartável no CI; não há banco remoto do projeto.
- Os testes não cobrem Storage, Auth completo, provisionamento server-side, Edge Functions, RSVP público, lembretes, integrações externas, carga ou revisão independente.
- Faltam políticas do Storage e rotinas de privacidade/retensão/descarte.
- Não ativar pagamentos, mensagens reais ou divulgação comercial nesta fase.

## Critérios de aceite do primeiro núcleo

1. Dois tenants de teste não conseguem ler nem alterar dados um do outro nos cenários cobertos e em testes de integração complementares.
2. `viewer` não consegue inserir/alterar/excluir dados operacionais.
3. Operadores não conseguem gerir memberships nem forjar auditoria.
4. Chaves estrangeiras compostas rejeitam referências cruzadas entre tenants.
5. Não existe acesso anônimo direto às tabelas operacionais.
6. Atualização de catálogo não altera snapshots de pedidos.
7. Nenhum preço ou recurso é marcado como comercialmente ativo sem aprovação e validação.

## Próxima sequência

1. Revisar visualmente a página institucional e concluir a revisão de acessibilidade.
2. Criar ambiente Supabase dedicado somente com autorização e plano de configuração; nunca reutilizar o projeto do convite Minecraft.
3. Implementar provisionamento seguro do tenant/owner conforme `docs/PROVISIONING_SPEC.md`.
4. Implementar Auth e painel administrativo básico com dados sintéticos.
5. Implementar políticas de Storage conforme `docs/STORAGE_SECURITY_SPEC.md` antes de habilitar uploads.
6. Implementar clientes, eventos e pedidos antes de convites públicos.
7. Adicionar convites, RSVP e lembretes com endpoints server-side e testes ponta a ponta.
