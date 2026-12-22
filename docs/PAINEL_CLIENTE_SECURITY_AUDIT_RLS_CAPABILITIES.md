# Auditoria de segurança — RLS, grants e fronteira contratante/equipe

**Data:** 22/12/2026  
**Branch:** `feature/painel-cliente-mvp`  
**Status:** análise documental do schema e migrations existentes; não é autorização para conceder acesso.

## 1. Escopo e evidências

Revisados:
- `docs/PAINEL_CLIENTE_RLS_GRANTS_MATRIX.md`
- `docs/PAINEL_CLIENTE_FUNCTIONS_AND_PERMISSIONS.md`
- `docs/PAINEL_CLIENTE_PHYSICAL_DATA_MODEL.md`
- `docs/PAINEL_CLIENTE_DECISION_REGISTER.md`
- migration `20261128150000_initial_core.sql` e as migrations de hardening/restrição citadas pela matriz.

A migration inicial confirma RLS habilitada nas tabelas core, policies de leitura por membership do tenant e policies de escrita para `owner`, `admin` e `operator` em tabelas operacionais. Isso é um modelo de equipe por tenant, não um modelo de contratante por evento.

## 2. Resultado

**Conclusão:** não criar policies nem grants de contratante ainda. A matriz existente está correta ao afirmar que o portal não possui isolamento de cliente por evento. A especificação de funções está no caminho certo, mas precisa de alguns controles adicionais antes de virar SQL.

## 3. Achados

### SEC-01 — Leitura interna por tenant é ampla demais para contratantes (crítico)

As policies atuais de leitura em `clients`, `events`, `orders`, `order_items`, `invitations`, `guests`, `media_assets` e `reminder_jobs` usam membership do tenant. Não reutilizar essas policies para contratantes. Um contratante não deve ser adicionado a `memberships` para acessar o portal.

**Requisito:** criar vínculo separado cliente-usuário-evento; policies futuras precisam validar usuário + vínculo ativo + evento + tenant e, quando aplicável, pedido. O escopo de cliente deve ser negado por padrão.

### SEC-02 — Roles genéricas não são capabilities financeiras (crítico)

As policies atuais usam roles internas genéricas para escrita. Elas não devem ser reutilizadas para confirmação de pagamento, concessão de quota, compensação, provisionamento de acesso ou mudança de status financeiro.

**Requisito:** catálogo explícito de capabilities por ator e operação, com escopo e validade. Até a governança ser aprovada, não criar grants/RPCs para ações financeiras. O nome `owner`, `admin` ou `operator` sozinho nunca autoriza essas operações.

### SEC-03 — Superfície de leitura de dados pessoais (alto)

Convidados podem incluir nomes e telefones de familiares e crianças. Leitura por tenant para a equipe pode ser necessária operacionalmente, mas o contratante deve ver somente convidados do evento autorizado. Logs, respostas RSVP, arquivos e lembretes não devem herdar acesso por simples associação ao tenant.

**Requisito:** projeções mínimas por finalidade; evitar retornar colunas internas, tokens, payloads de provedor, URLs privadas ou metadados não necessários. Definir retenção e acesso antes de dados reais.

### SEC-04 — SECURITY DEFINER e EXECUTE público (alto)

A especificação já alerta que SECURITY DEFINER pode ultrapassar RLS. Antes de qualquer função privilegiada, inventariar proprietário, schema, `search_path`, EXECUTE herdado de PUBLIC, grants explícitos e checagem de `auth.uid()`. Não criar função privilegiada em schema exposto por conveniência.

**Requisito:** preferir SECURITY INVOKER; exceções justificadas em schema não exposto, proprietário dedicado sem login, `search_path` fixo, autorização explícita no corpo e EXECUTE revogado de PUBLIC/anon. Testar chamada direta por RPC, não apenas pela interface.

### SEC-05 — Views podem contornar RLS (alto)

Qualquer view de dashboard ou projeção deve ser avaliada para o comportamento de segurança do PostgreSQL. No PostgreSQL 15+, preferir `security_invoker = true`; caso contrário, revogar acesso aos papéis expostos ou manter a view em schema não exposto e servir por função autorizada.

**Requisito:** inventário de views, owner, grants e modo de segurança; testes com dois clientes no mesmo tenant e tenants distintos.

### SEC-06 — UPDATE exige SELECT e WITH CHECK (alto)

Para policies futuras de UPDATE, exigir policy de SELECT compatível e cláusulas `USING` e `WITH CHECK` que mantenham identidade, tenant, evento e pedido. Sem isso, updates podem retornar zero linhas ou permitir reassociação indevida.

**Requisito:** teste negativo de tentativa de mudar `tenant_id`, `event_id`, `client_id`, `order_id`, autor e estado financeiro.

### SEC-07 — Grants amplos não são reduzidos por RLS (alto)

RLS filtra linhas, mas não remove privilégios de tabela/coluna. A matriz deve distinguir GRANT de policy e preferir revogar escrita direta de contratantes nas tabelas operacionais, concedendo somente EXECUTE nas funções estritamente necessárias.

**Requisito:** grants mínimos por tabela/coluna/função; revisar privilégios padrão de funções novas e schemas. Não assumir que ausência de policy substitui revisão de grants.

### SEC-08 — Storage não pode herdar autorização apenas do registro media_assets (alto)

A autorização do registro relacional não protege automaticamente o objeto no Storage.

**Requisito:** bucket privado; políticas de Storage verificam vínculo ativo ao evento e caminho canônico; upload e download validados separadamente; limites de tamanho/tipo; evitar URL pública ou signed URL duradoura. Testar ID/path de outro evento e tenant.

### SEC-09 — Revogação de acesso e tokens existentes (alto)

Revogar o vínculo no banco deve bloquear operações imediatamente nas policies/RPCs, mas não se deve assumir que apagar usuário ou vínculo invalida tokens JWT já emitidos.

**Requisito:** cada operação sensível revalida vínculo ativo no banco; planejar expiração/rotação de sessão e revogação de sessões quando necessário. Não confiar em claims editáveis de user_metadata; autorização não pode vir de metadados controlados pelo usuário.

### SEC-10 — Falta de suíte adversarial de RLS (crítico)

Os testes do protótipo e pgTAP do schema atual não comprovam isolamento do futuro portal. A nova suíte deve criar usuários A/B e tenants/eventos cruzados, testar acesso via SQL/API/RPC/Storage e validar tanto concessão quanto negação.

**Casos mínimos:**
1. anon não lê dados privados;
2. authenticated sem vínculo não lê nem altera;
3. cliente A acessa seu evento;
4. cliente A não acessa outro evento do mesmo tenant;
5. cliente A não acessa evento de outro tenant;
6. vínculo suspenso/revogado bloqueia imediatamente chamadas novas;
7. IDs adivinhados não revelam existência;
8. UPDATE não troca tenant/evento/cliente/pedido;
9. RPC direta não contorna autorização;
10. função SECURITY DEFINER não é executável por PUBLIC/anon;
11. view não expõe linhas de outro evento;
12. Storage bloqueia leitura e escrita cross-event/cross-tenant;
13. cliente não escreve pagamentos, quota, ledger, logs ou memberships;
14. operador sem capability financeira não confirma quitação;
15. falha de autorização não deixa gravação parcial.

## 4. Contrato mínimo de autorização por operação

| Operação | Contratante | Equipe |
|---|---|---|
| Ler dashboard | vínculo ativo do evento; projeção mínima | atribuição/capability de leitura |
| Ler/editar convidado em rascunho | vínculo ativo + evento; D-02 não autoriza consumo | capability operacional específica |
| Compartilhar/consumir | bloqueado até D-02 | bloqueado até D-02 |
| Confirmar quitação | nunca | bloqueado até capability financeira aprovada |
| Liberar quota | nunca | função interna, capability específica e D-01 |
| Compensar/revogar/reativar | nunca | bloqueado até D-03/D-04/D-05 |
| Provisionar acesso | nunca | bloqueado até D-06 e capability aprovada |
| Ler mídia | vínculo ativo + evento + objeto privado | atribuição e finalidade aprovadas |
| Ler logs internos | nunca acesso geral | restrito por função e escopo |

## 5. Bloqueios que permanecem

- D-02: semântica de consumo/compartilhamento.
- D-03/D-05: revogação e reativação.
- D-04: compensação/ajuste de quota.
- D-06: Auth, onboarding e provisionamento real.
- Governança de capabilities internas: não aprovada.
- Política de retenção, exportação e eliminação de dados pessoais: precisa ser fechada antes de produção.
- Configuração de Auth, sessões e proteção contra senhas vazadas: revisar antes do primeiro cliente real.

## 6. Próximo gate

1. Criar catálogo de capabilities internas com escopo por tenant/evento/pedido e trilha de concessão/revogação.
2. Definir contrato de vínculo cliente-usuário-evento e ciclo de vida sem ativar Auth.
3. Gerar matriz de grants alvo por tabela/coluna/função/schema.
4. Criar suíte pgTAP adversarial para RLS e funções, incluindo Storage quando configurado.
5. Executar tudo somente em banco local descartável.

## 7. Limites

Nenhuma policy, grant, função, view, bucket, Auth ou dado foi alterado. Nenhuma migration foi criada ou aplicada. Nenhuma alteração no Supabase remoto, merge, deploy ou publicação foi realizada.

## 5. Complemento — ameaças do ciclo de vida de capabilities (22/12/2026)

O modelo de ameaças consolidado está em `docs/PAINEL_CLIENTE_CAPABILITY_THREAT_MODEL.md`. Ele adiciona cenários para autoelevação, grant residual após desligamento, JWT preexistente, concorrência de concessão/revogação, search_path de SECURITY DEFINER, privilégios diretos de tabela, evidência QA de versão antiga, duplicidade da tranche inicial e Storage após revogação. Os controles permanecem requisitos propostos até implementação e testes locais descartáveis. D-07 a D-10 e D-02 a D-06 permanecem pendentes; nenhuma autorização é criada por esta seção.
