# Revisão de índices e integridade referencial

**Estado:** revisão estática complementada por aplicação das migrations e validação automatizada em Supabase local descartável. Nenhuma medição de desempenho foi executada.

## Motivação

Chaves estrangeiras não criam automaticamente índices nas colunas que as referenciam a partir da tabela filha. Em tabelas operacionais com exclusões em cascata, consultas por evento/cliente/pedido e verificações de integridade, a ausência desses índices pode aumentar varreduras e custo de manutenção.

## Índices adicionados

A migration `20261128170000_add_fk_indexes.sql` adiciona índices para:

- eventos por cliente;
- pedidos por cliente e por evento;
- itens de pedido por pedido e por referências opcionais ao catálogo;
- convites por evento;
- arquivos de mídia por evento;
- lembretes por evento e convidado;
- auditoria por usuário ator.

Índices já existentes foram considerados: `memberships_tenant_user_key` atende o prefixo tenant/user; `guests_tenant_event_rsvp_idx` atende tenant/event; índices únicos de tokens e caminhos de mídia já cobrem seus respectivos identificadores.

## Evidência de validação

- Em 28/11/2026, a migration inicial e a migration de índices foram aplicadas com sucesso a um stack Supabase local e descartável no GitHub Actions.
- A suíte estrutural/privilégios inclui verificações da existência dos dez índices adicionais de FK.
- A execução mais recente das cinco suítes terminou com 88/88 testes aprovados: [workflow run #61](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46184546364). As quatro migrations foram aplicadas somente ao Supabase local descartável; não houve análise `EXPLAIN/ANALYZE` nem teste de carga.
- Isso comprova que as migrations foram aplicadas no PostgreSQL local e que os índices esperados estavam presentes nos cenários testados. Não comprova que cada índice melhora desempenho em produção.

## Limites

- A migration é aditiva e não altera registros nem policies RLS.
- Não foram executados `EXPLAIN (ANALYZE, BUFFERS)`, testes de carga ou medições com volume representativo.
- Índices aumentam custo de escrita e armazenamento; revisar com dados de uso após o piloto.
- Não aplicar em projeto Supabase hospedado nesta etapa.
- Qualquer revisão de desempenho futura deve usar dados sintéticos representativos em ambiente isolado, registrar consultas e planos antes/depois e verificar regressão de escrita.

## Gate

A integridade estrutural e a presença dos índices foram verificadas no ambiente local descartável. A adequação de desempenho permanece **não avaliada**. Reavaliar com métricas reais somente após existir ambiente dedicado e volume de teste controlado.
