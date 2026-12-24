# Painel do Cliente — plano de implementação da fundação backend

**Status:** plano técnico de execução; não é migration SQL, não aprova decisões comerciais pendentes e não autoriza alterações remotas.  
**Branch alvo:** `feature/painel-cliente-mvp`  
**Base de schema verificada:** oito migrations versionadas na branch; PostgreSQL 17 configurado em `supabase/config.toml`; nenhum objeto backend do contratante encontrado no projeto remoto na inspeção read-only de 22/12/2026.

## 1. Resultado desta preparação

A revisão dos documentos existentes e das regras comerciais confirma que a fundação deve ser aditiva e separar quatro fontes de verdade:

1. **Acesso:** vínculo autenticado entre usuário, pedido e evento exatos.
2. **Contrato:** snapshot imutável da quantidade contratada por pedido, com base, brinde único e adicionais em campos separados.
3. **Pagamento:** eventos append-only por pedido e marco financeiro; o status genérico do pedido não prova quitação.
4. **Cota liberada:** conta de serialização por evento e ledger append-only de concessões efetivamente liberadas/compensações.

O banco não deve aceitar que o navegador determine tenant, evento, pedido, ator, papel, quantidade, pagamento, estágio ou saldo.

## 2. Sequência de implementação proposta

### Etapa A — pré-voo do repositório e da CLI

- Trabalhar em checkout local da branch, preservando o estado e sem editar `main`.
- Confirmar `supabase --version`, `supabase --help`, `supabase migration --help` e `supabase db --help`; registrar a versão efetivamente usada.
- Confirmar Docker/stack local e que `supabase/config.toml` aponta para projeto local `celebrah-festshow-local`.
- Conferir `git status`, migrations existentes e histórico local antes de gerar arquivo.
- Criar migration somente pelo comando descoberto na CLI instalada: `supabase migration new <nome-descritivo>`. Não inventar timestamp/nome de arquivo nem criar migration via API do GitHub.
- A CLI Supabase v3 usa stack local como alvo padrão para comandos de banco; comandos remotos exigem alvo remoto explícito. Não usar `--remote` nesta etapa.

**Gate:** se não houver checkout local, CLI ou stack local funcional, parar antes de gerar migration e registrar o bloqueio. Não simular execução com commits de SQL manual.

### Etapa B — migration foundation aditiva

A migration inicial deverá conter somente estruturas que não dependem de decisões de consumo ainda pendentes:

- Constraint única compatível em `orders(tenant_id, id, event_id)`, se validada como necessária para FKs compostas.
- `event_client_access`: identidade Auth vinculada ao pedido/evento exatos, status e auditoria de provisionamento.
- `invite_quota_contracts`: snapshot por pedido com `base_quantity`, `welcome_gift_quantity`, `additional_quantity`, total validado, versão da regra e origem.
- `invite_quota_accounts`: uma linha por tenant/evento para lock/serialização e projeções reconciliáveis.
- `order_payment_events`: marcos financeiros por pedido, ator interno, referência mínima, timestamp e chave idempotente.
- `invite_quota_ledger`: somente concessões efetivamente liberadas e compensações autorizadas; sem UPDATE/DELETE para cliente.
- Índices, FKs compostas, constraints de quantidade positiva, escopo de evento e unicidade de cortesia inicial por evento.

A migration de fundação não deve, por si só, ativar o consumo de convites nem decidir se revogação devolve cota. D-02 está aprovada; a operação de geração/consumo do link deve ser implementada em etapa posterior, após revisão técnica e autorização. Revogação/compensação/novo link após revogação continuam condicionados a D-03/D-04/D-05.

### Etapa C — grants e RLS

- Habilitar RLS em toda tabela nova no schema exposto.
- Revogar privilégios padrão desnecessários de `anon` e `authenticated`; conceder apenas operações explicitamente previstas.
- Não adicionar contratantes a `memberships` do tenant.
- Não usar `user_metadata` como fonte de autorização.
- Políticas do contratante devem exigir vínculo ativo por `auth.uid()` ao pedido/evento exatos, não apenas papel authenticated ou tenant.
- Não conceder escrita direta do cliente em contratos, pagamentos, conta de cota ou ledger.
- Separar capacidades internas de produção e financeiro; cargo `owner/admin/operator` isolado não deve implicar permissão de confirmar pagamento.
- Qualquer função privilegiada precisa de justificativa documentada, schema não exposto, menor privilégio, identidade e escopo validados, `search_path` seguro e EXECUTE concedido somente aos papéis necessários. Preferir SECURITY INVOKER.

### Etapa D — testes pgTAP obrigatórios antes de integrar

1. Aplicação limpa de todas as migrations no Supabase local.
2. FK composta impede misturar pedido e evento, inclusive dentro do mesmo tenant.
3. Contratante A não lê nem altera evento/pedido/convites do contratante B, mesmo com IDs conhecidos.
4. Usuário autenticado sem vínculo não lê dados do evento.
5. Vínculo suspenso/revogado não mantém acesso.
6. `anon` não lê nem grava dados privados.
7. Cliente não grava pagamento, concessão, ajuste, contrato ou ledger.
8. Usuário interno sem capacidade financeira não confirma quitação.
9. Snapshot rejeita quantidades negativas, totais inconsistentes e segundo brinde no mesmo evento.
10. Repetição da mesma chave idempotente não duplica pagamento/concessão; chave reutilizada com payload diferente falha.
11. A conta de quota é única por tenant/evento e serializa operações concorrentes.
12. Ledger não permite UPDATE/DELETE pelos papéis da aplicação.
13. Nenhuma função exposta permite escalada de privilégios.
14. Toda policy tem teste positivo e negativo; grants e RLS são testados separadamente.

### Etapa E — Auth e provisionamento

- Cadastro público continua desabilitado.
- A identidade do cliente é provisionada pela equipe após definir o canal de convite/recuperação.
- Não gerar, enviar ou armazenar senha provisória em texto claro.
- Revisar e habilitar proteção contra senhas vazadas no Auth antes do primeiro acesso real.
- D-06 precisa definir o canal operacional antes de habilitar o envio de convites de acesso.
- Testar expiração, recuperação, revogação de vínculo e isolamento de sessão.

### Etapa F — operações financeiras e de cota

Implementar somente após migration, RLS, grants e pgTAP aprovados:

- Registrar sinal sem liberar cota.
- Registrar prontidão e liberar 20 uma única vez por evento.
- Confirmar quitação do pedido inicial e liberar somente o saldo desse snapshot.
- Confirmar cada pedido adicional separadamente e liberar somente a quantidade daquele pedido.
- Exigir capability financeira específica, chave idempotente e trilha de auditoria.
- Aplicar lock da conta de evento em ordem consistente; falha reverte toda a transação.

Geração/consumo do primeiro link segue a D-02 aprovada, mas sua implementação depende de revisão técnica, testes e autorização. Reenvio de link válido não consome novamente; revogação, compensação e emissão de novo link após revogação continuam condicionadas a D-03/D-04/D-05.

## 3. Decisões comerciais que continuam pendentes

| Decisão | Impacto | Tratamento até aprovação |
|---|---|---|
| D-02 — marco que consome convite | primeira geração do link pelo servidor | **APROVADA**; implementar somente após revisão técnica e autorização |
| D-03 — revogação devolve unidade? | compensação de cota | não creditar automaticamente |
| D-04 — quem pode corrigir cota? | capacidade administrativa | nenhuma compensação disponível |
| D-05 — convite revogado pode reativar? | ciclo de vida do convite | não reativar |
| D-06 — canal do primeiro acesso | provisionamento e recuperação | não enviar convite Auth real |
| Cancelamento/reembolso | suspensão/estorno de saldo | não automatizar efeitos financeiros |

Recomendações nos documentos de decisão são propostas, não aprovações. Nenhum canal, endereço, regra comercial ou autorização será presumido.

## 4. Compatibilidade Supabase a observar

- Supabase CLI v3 alterou o alvo padrão: comandos de banco trabalham no stack local; para alcançar o projeto hospedado é necessário alvo remoto explícito. Esta execução deve permanecer local.
- Em schemas expostos, grants e RLS são controles distintos; ambos devem ser testados. RLS não substitui REVOKE/GRANT.
- Views em PostgreSQL 15+ que precisem respeitar RLS devem usar `security_invoker = true`.
- Evitar SECURITY DEFINER como atalho. Se realmente necessário, manter função em schema não exposto, definir search_path seguro e restringir EXECUTE.
- Referências consultadas:
  - Supabase CLI v3: https://supabase.com/docs/guides/local-development/cli/migrating-to-v3
  - RLS, grants e policies: https://supabase.com/docs/guides/database/postgres/row-level-security
  - Segurança de funções: https://supabase.com/docs/guides/database/functions
  - Changelog: https://supabase.com/changelog

## 5. Critérios de conclusão desta fase

A fundação só pode ser considerada implementada quando:
- a migration tiver sido criada pela CLI e aplicada em banco local descartável;
- `supabase migration list` local confirmar o histórico esperado;
- pgTAP cobrir grants, RLS, integridade, idempotência e concorrência;
- advisors forem revisados e issues relevantes resolvidas;
- CI passar no commit exato da migration;
- diff e testes forem revisados antes de qualquer proposta de merge.

**Fora do escopo desta fase:** migration remota, alteração de Auth remoto, Storage, upload de arquivos reais, deploy, publicação, custos, merge ou uso de dados reais de clientes.