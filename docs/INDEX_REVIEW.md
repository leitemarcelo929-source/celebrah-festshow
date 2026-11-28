# Revisão de índices e integridade referencial

**Estado:** revisão estática do esquema; índices propostos versionados em migration aditiva. Nenhuma medição de desempenho foi executada.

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

## Limites

- A migration é aditiva e não altera registros nem policies RLS.
- Não foram executados EXPLAIN/ANALYZE, testes de carga ou medições com volume real.
- Índices aumentam custo de escrita e armazenamento; revisar com dados de uso após o piloto.
- A aplicação e a validação devem ocorrer primeiro em Supabase local isolado.

## Gate

Não aplicar em projeto hospedado nesta etapa. Executar `supabase db reset` e `supabase test db` localmente, conferir criação dos índices no catálogo PostgreSQL e repetir testes de integridade.