# Modelo de ameaças — capabilities e acesso interno do Painel CELEBRAH

**Data:** 22/12/2026  
**Status:** revisão documental; requisitos propostos, não implementados.  
**Escopo:** grants internos, funções sensíveis, evidências de prontidão, liberação de quota e revogação de acesso.  
**Não escopo:** pentest executado, validação do Supabase remoto ou aprovação de decisões comerciais.

## 1. Ativos a proteger

- Identidade do colaborador e membership interno.
- Grants de capabilities, seus escopos e validade.
- Evidências de produção e QA vinculadas a evento/pedido/revisão.
- Eventos de pagamento e confirmação de quitação.
- Snapshot contratual, conta de quota, ledger e projeções de saldo.
- Trilhas append-only de auditoria e correlation IDs.
- Dados de contratantes, convidados, menores, arquivos e tokens de acesso.

## 2. Limites de confiança

1. Navegador e payloads enviados pelo cliente são não confiáveis.
2. Roles genéricas (`owner`, `admin`, `operator`, `viewer`) não substituem capability granular.
3. Claims editáveis de perfil/user metadata não são autoridade.
4. JWT pode permanecer válido após mudança/revogação; autorização sensível deve consultar estado atual no banco.
5. `service_role`, acesso ao banco e administrador técnico são privilégios de infraestrutura, não aprovação comercial.
6. Dados e evidências de um tenant/evento não podem autorizar ação em outro escopo.
7. Tarefa concluída não é evidência de QA nem de aprovação comercial.

## 3. Cenários de ameaça e controles exigidos

| ID | Ameaça | Controle preventivo | Teste negativo |
|---|---|---|---|
| TH-01 | Usuário altera payload para enviar ator/capability diferente | Derivar ator de `auth.uid()`; capability e escopo obtidos do banco | Payload com actor_uid/capability forjados é ignorado/negado |
| TH-02 | Grant de outro tenant ou evento é reutilizado | Validação de tenant e escopo exatos em toda RPC | Cross-tenant e cross-event negados |
| TH-03 | Role owner/admin/operator vira bypass | Exigir membership ativo + grant explícito | Role sem grant não executa ação sensível |
| TH-04 | Autoelevação via CAP-22 | Delegação limitada, separação solicitante/aprovador, sem self-grant | Tentativa de conceder a si mesmo ou ampliar escopo é negada |
| TH-05 | Grant expirado continua válido por JWT | Consultar grant atual no banco em cada operação | JWT ativo com grant expirado/revogado é negado |
| TH-06 | Desligamento deixa grant residual | Revogar grants e membership; verificar sessão/RPC existente | Colaborador desligado não executa RPC direta |
| TH-07 | Repetição/concorrência de concessão cria duplicidade | Chave idempotente, constraint de grant ativo e lock adequado | Duas requisições concorrentes produzem um estado único |
| TH-08 | Auditoria falha mas ação sensível prossegue | Operação e auditoria na mesma transação | Falha de insert de auditoria causa rollback |
| TH-09 | Aprovação QA de versão antiga libera painel alterado | Vincular QA a revisão imutável e invalidar quando revisão muda | Revisão divergente bloqueia CAP-06 |
| TH-10 | Produção, QA e liberação concentradas no mesmo ator | Separação de atores proposta, sujeita a aprovação D-07 | Conflito é negado quando regra aprovada estiver ativa |
| TH-11 | Sinal de outro pedido autoriza produção/liberação | FK e validação de pedido/evento/snapshot | Evento financeiro de pedido diferente é negado |
| TH-12 | Duplicidade de tranche inicial | Lock da conta, source_key única por evento e ledger idempotente | Duas liberações simultâneas resultam em apenas 20 |
| TH-13 | Função privilegiada chamada diretamente por RPC | Schema privado, EXECUTE mínimo, search_path fixo, auth check | anon/cliente sem capability não executa |
| TH-14 | SECURITY DEFINER usa objeto malicioso via search_path | search_path fixo e referências qualificadas; owner sem login | Objeto homônimo não muda o alvo da função |
| TH-15 | RLS filtrada mas GRANT de tabela amplo permite mutação | Inventário de grants por tabela/coluna/função | Cliente não grava ledger, pagamentos, grants ou logs |
| TH-16 | Revogação de acesso cliente deixa arquivo disponível | Storage privado com policy de vínculo ativo por evento/path | URL/caminho revogado não permite download novo |
| TH-17 | Logs expõem dados pessoais ou segredo | Minimização, redaction e acesso audit.read restrito | Payload de erro/log não contém tokens ou PII excessiva |
| TH-18 | Retry parcial de desligamento reativa acesso | Estado de workflow idempotente e sem compensação automática de grants | Retry não restaura grant ou membership |
| TH-19 | Concessor perde autoridade mas mantém capacidade de delegar | Revalidar grant do concedente no momento da concessão | CAP-22 revogada impede novas concessões |
| TH-20 | Escopo é ampliado por reassociação de pedido/evento | Integridade de FKs compostas e imutabilidade pós-confirmação | Alteração tenant/evento/pedido após confirmação é negada |

## 4. Requisitos de implementação segura

### 4.1 RPC e banco

- Preferir SECURITY INVOKER. Exceções SECURITY DEFINER exigem justificativa, schema não exposto, owner sem login, `search_path` fixo, nomes qualificados e EXECUTE mínimo.
- Toda RPC sensível deriva usuário de `auth.uid()`; nunca aceita actor como fonte de verdade.
- Verificar membership interno ativo, grant ativo, validade, capability, tenant e escopo exatos no banco.
- Revalidar grants na mesma transação da ação sensível para reduzir janela de corrida com revogação.
- Usar constraints e chaves únicas como defesa adicional; não depender apenas de checagem procedural.
- Escritas em ledger, grants, evidências e auditoria devem ser append-only para papéis da aplicação.
- Revogar EXECUTE de PUBLIC/anon e revisar privilégios default de funções e schemas.
- Falha de autorização, integridade, idempotência ou auditoria deve negar e reverter integralmente.

### 4.2 Concessão e revogação

- Conceder menor capability e escopo possível, com motivo, validade e aprovador.
- Concessor não pode autoatribuir, autoaprovar ou delegar além de sua própria autoridade.
- Revogação precisa invalidar operações futuras no banco sem depender do fim do JWT.
- Mudança de função, tenant, afastamento e desligamento exigem revisão ou revogação.
- Não transferir grants automaticamente a substituto.
- Eventos de concessão/suspensão/revogação são append-only e correlacionados.

### 4.3 Produção e quota

- CAP-05, CAP-23, CAP-06, CAP-07, CAP-08 e CAP-09 mantêm responsabilidades separadas.
- CAP-23 e independência de atores são propostas sujeitas a D-07.
- CAP-22 permanece bloqueada até D-08 e governança de bootstrap.
- CAP-06 só pode liberar exatamente 20 quando sinal, convite, QA do painel e snapshot estiverem válidos; não confiar em booleanos do navegador.
- D-02 bloqueia ativação do consumo/compartilhamento; D-03 a D-05 bloqueiam revogação, compensação e reativação; D-06 bloqueia provisionamento real.

## 5. Plano mínimo de testes adversariais

Executar somente em banco local descartável, após implementação autorizada:

1. Dois tenants, dois eventos no mesmo tenant, dois pedidos e usuários internos/externos distintos.
2. Chamadas diretas a cada RPC como anon, cliente, viewer, operator sem grant, owner/admin sem grant e ator autorizado.
3. Grant expirado, suspenso, revogado e fora de escopo com JWT ainda válido.
4. Concorrência de concessão, revogação, confirmação de saldo e liberação inicial.
5. Payload adulterado com actor, tenant, event, order, quantity, capability e status.
6. Falha forçada na escrita de ledger/auditoria para provar rollback.
7. Mudança de versão de artefato após QA.
8. Desligamento e mudança de função com sessão existente.
9. Tentativas de SQL injection/search_path e acesso por schema/função não expostos.
10. Storage cross-event/cross-tenant e após revogação.
11. Inspeção de logs para PII, tokens, signed URLs e dados de terceiros.
12. Verificação de constraints, RLS, grants e privilégios default.

## 6. Riscos residuais e decisões

- D-07: autoridade QA e independência de atores.
- D-08: custodiante inicial, substituto e bootstrap CAP-22.
- D-09: dupla aprovação de CAP-08.
- D-10: validade e revisão periódica.
- D-02 a D-06: consumo, revogação, compensação, reativação e provisionamento.
- Cancelamento/reembolso e efeito sobre quota continuam pendentes.
- O schema real não contém ainda todo o modelo proposto de grants/evidências/ledger; não tratar propostas como estruturas existentes.

## 7. Conclusão

O modelo de ameaça reforça que o maior risco não está apenas no botão do painel, mas na combinação de identidade, escopo, grant, evidência, estado financeiro, idempotência e auditoria no servidor. A documentação não comprova que esses controles estejam implementados. Nenhuma migration, grant, policy, RPC, Auth, Storage, alteração remota, merge ou deploy foi executado nesta revisão.
