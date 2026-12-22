# Auditoria de consistência documental — Painel do Cliente

**Data:** 22/12/2026  
**Branch:** `feature/painel-cliente-mvp`  
**Status:** revisão documental; não é migration, não altera decisões comerciais e não autoriza mudanças remotas.

## Objetivo

Conferir se o modelo físico, a especificação de funções/permissões, o registro de decisões e o plano de migrations contam a mesma história antes de iniciar implementação. A revisão confirmou que há especificações suficientes para avançar na preparação, mas alguns trechos ainda se contradizem e precisam ser tratados como bloqueios de implementação.

## Regras aprovadas que prevalecem

1. Contratação inicial padrão: 100 convites contratados + 20 de brinde único por evento.
2. A tranche inicial de 20 só é liberada quando convite e painel estiverem prontos.
3. Após o consumo da tranche inicial, novos compartilhamentos ficam bloqueados até a equipe CELEBRAH confirmar administrativamente a quitação do saldo.
4. A confirmação financeira é exclusiva de equipe com permissão financeira explícita; não basta o papel genérico de operador, admin ou owner.
5. Após a quitação, liberar somente o saldo do pedido correspondente. Cada adicional precisa de quitação própria e não recebe novo brinde.
6. Rascunhos e dados dos convidados devem permanecer preservados quando a cota estiver bloqueada.
7. Nenhuma migration deve ser criada manualmente pela API do GitHub; usar Supabase CLI em checkout local e banco descartável.

## Achados de consistência

### AUD-01 — Matriz de permissões antecipa uma decisão pendente

A seção 2 de `PAINEL_CLIENTE_FUNCTIONS_AND_PERMISSIONS.md` indica que o contratante pode confirmar compartilhamento inicial. A função F-05 do mesmo documento está corretamente marcada como bloqueada até D-02.

**Tratamento:** prevalece o bloqueio F-05. Até D-02 ser aprovada, nenhuma interface, grant, policy ou função pode permitir consumo de cota por compartilhamento. A matriz deve ser corrigida antes da implementação dessa operação.

### AUD-02 — Modelo físico mistura especificação de estados e pendências

O modelo físico descreve a liberação faseada aprovada, mas contém trechos posteriores que ainda listam o marco comercial como pendência ou repetem propostas antigas. Isso pode induzir uma implementação a liberar quota contratada antes do momento aprovado.

**Tratamento:** D-01 está resolvida. A fonte de verdade é: sinal autoriza produção; prontidão libera exatamente 20; quitação administrativa libera a parcela restante do pedido inicial; pedidos adicionais liberam apenas suas próprias quantidades após quitação. Nenhuma quota bloqueada entra no ledger de créditos disponíveis.

### AUD-03 — Estado atual do convidado não pode ser escolhido implicitamente

O modelo físico apresenta duas opções para materializar estado de compartilhamento em `guests` ou derivá-lo do histórico. Não há decisão final inequívoca registrada.

**Tratamento:** não criar coluna de estado de compartilhamento nem função que a atualize antes de fechar a decisão de arquitetura. O histórico append-only continua obrigatório se e quando o fluxo de compartilhamento for aprovado.

### AUD-04 — Capacidades internas precisam de fonte de autorização definida

Os documentos reconhecem corretamente que roles genéricas não concedem autorização financeira. Porém, ainda é necessário definir onde a capability é armazenada, quem pode concedê-la/revogá-la e como isso será testado.

**Tratamento:** manter fechadas por padrão as operações `payments.record_deposit`, `production.release_initial_quota`, `payments.confirm_balance` e `quota.adjust`. Não inferir capability a partir de `owner/admin/operator`. A migration pode preparar estrutura somente após revisão do modelo de governança; não habilitar ações financeiras até haver teste positivo e negativo.

### AUD-05 — D-06 bloqueia o onboarding real, não a preparação do vínculo

O primeiro acesso seguro depende da escolha operacional do canal de convite/recuperação. Isso não impede documentar a tabela de vínculo nem seus estados, mas impede enviar convites Auth reais ou habilitar cadastro público.

**Tratamento:** manter cadastro público desabilitado. Nenhum e-mail, telefone ou canal deve ser presumido. Testes devem usar identidades sintéticas locais.

### AUD-06 — Limites de dados ainda precisam de valores de produto

Telefone, normalização nacional e limite máximo de pessoas por grupo são citados como validações necessárias, mas ainda não possuem valores finais aprovados.

**Tratamento:** não inventar limites no backend. Preparar testes para valores de fronteira depois que a regra for definida; até lá, não ativar cadastro real de convidados pelo portal.

## Matriz de implementação segura

| Componente | Pode avançar em especificação? | Pode virar migration local? | Pode ser ativado para cliente? |
|---|---:|---:|---:|
| Vínculo de acesso por pedido/evento | Sim | Após revisão de FKs, RLS e grants | Não, até Auth/provisionamento E2E |
| Snapshot contratual por pedido | Sim | Após fechar constraints e imutabilidade | Não, até fluxo administrativo testado |
| Conta agregadora por evento | Sim | Após fechar projeções e lock | Não |
| Registro financeiro append-only | Sim | Após definir capability e integridade | Não, até teste de autorização |
| Ledger de concessões liberadas | Sim | Após fechar idempotência e origem por pedido | Não, até fluxo de liberação E2E |
| Consumo/compartilhamento | Parcial | **Não, até D-02** | Não |
| Revogação/compensação/reativação | Parcial | **Não, até D-03/D-04/D-05** | Não |
| Auth e convite de primeiro acesso | Sim, em ambiente sintético | Preparação local possível | **Não, até D-06 e segurança Auth** |

## Sequência técnica consolidada

1. Corrigir as contradições AUD-01 a AUD-04 nos documentos de especificação.
2. Fechar o modelo físico mínimo: FKs compostas, constraints, índices, imutabilidade, origem de cada concessão e projeções reconciliáveis.
3. Definir a governança das capabilities internas, sem atribuir poderes por role genérica.
4. Criar migration somente via Supabase CLI em checkout local, com stack descartável; se CLI/Docker/checkout não estiverem disponíveis, parar sem simular execução.
5. Implementar primeiro a fundação sem consumo de convites; validar aplicação limpa, grants, RLS e isolamento com pgTAP.
6. Só depois de D-02 a D-05 aprovadas implementar consumo, revogação, compensação e reativação.
7. Habilitar Auth real somente após D-06, proteção contra senhas vazadas e testes E2E de provisionamento/recuperação.
8. Manter remoto, deploy, publicação, custos e merge bloqueados até autorização explícita.

## Limites desta auditoria

- Nenhuma migration ou SQL executável foi criado.
- Nenhuma tabela, policy, função ou configuração Supabase foi alterada.
- Nenhum dado real de cliente foi utilizado.
- Nenhuma PR foi mesclada e nenhum deploy/publicação foi realizado.
