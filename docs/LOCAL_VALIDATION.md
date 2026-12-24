# Validação local segura — CELEBRAH FESTSHOW

**Objetivo:** preparar um ambiente PostgreSQL/Supabase local e isolado para validar o núcleo antes de qualquer conexão com um projeto hospedado.

## Regras de segurança

- Não vincular este repositório ao projeto Supabase do convite Minecraft.
- Não executar `supabase link`, `supabase db push` ou aplicar migrations em projeto hospedado nesta etapa.
- Não inserir dados pessoais reais; usar somente dados sintéticos.
- Nunca colocar `service_role`, secret keys ou senhas no código, no navegador ou no Git.
- Não criar projeto hospedado pago nem habilitar serviços pagos como parte desta validação local.

## Preparação local

Pré-requisitos: Git, Supabase CLI e Docker instalados e funcionando.

1. Abra um terminal na raiz deste repositório.
2. Confira as opções e a versão instalada:
   ```bash
   supabase --version
   supabase --help
   ```
3. Inicialize a configuração local do Supabase, caso ainda não exista:
   ```bash
   supabase init
   ```
   Isso prepara a configuração local. Não escolha nem informe um project ref hospedado.
4. Inicie o stack local:
   ```bash
   supabase start
   ```
5. Aplique as migrations apenas no banco local e execute os testes:
   ```bash
   supabase db reset
   supabase test db
   ```
6. Confira os seis arquivos `001_core_security_contract.test.sql` a `006_production_tasks.test.sql` em `supabase/tests/`.
7. Ao terminar:
   ```bash
   supabase stop
   ```

## Estado esperado e limites

- As quatro migrations foram aplicadas com sucesso em Supabase local descartável pelo GitHub Actions em 06/12/2026; não foram aplicadas em projeto remoto/produção.
- A suíte 001 contém 28 verificações: existência das 13 tabelas, RLS, ausência de SELECT para `anon` e presença dos dez índices adicionais de FK. Resultado em 06/12/2026: **28/28 aprovados**.
- A suíte 002 contém 20 verificações comportamentais para owner, admin, operator e viewer, incluindo leitura, escrita, auditoria, tentativas de mover registros entre tenants e alterar/excluir membership. Resultado em 06/12/2026: **20/20 aprovados**.
- A suíte 003 contém 26 verificações de FKs compostas, constraints de pedidos/eventos/convidados e unicidade de tokens/slugs. Resultado no CI do HEAD `5828db60f37e23a061625d23c737aa15fb2d283d`: **26/26 aprovados**.
- A suíte 004 cobre 16 verificações de catálogo ativo, imutabilidade de snapshots e ciclo de vida de pedidos; resultado **16/16 aprovados**.
- A suíte 005 cobre 11 verificações de subtotal, desconto e total derivados dos itens; resultado **11/11 aprovados**.
- A suíte 006 contém 12 verificações de RLS, vínculos, auditoria e ciclo de vida das tarefas de produção. Resultado no CI do HEAD `5828db60f37e23a061625d23c737aa15fb2d283d`: **12/12 aprovados**.
- Total atual da regressão: **113/113 verificações planejadas** em seis arquivos (28 + 20 + 26 + 16 + 11 + 12).
- Storage, Auth ponta a ponta, Edge Functions, RSVP e integrações de mensagens continuam fora da cobertura executada.
- Se algum comando falhar, registrar a versão da CLI e a mensagem de erro; não contornar vinculando o projeto Minecraft ou usando credenciais de produção.

## Gate para ambiente hospedado

Somente depois de validar localmente, revisar a migration, concluir os testes de isolamento e confirmar um projeto Supabase dedicado de desenvolvimento é que se deve considerar qualquer implantação remota. A implantação remota exige projeto correto, backup/ambiente descartável e revisão explícita das migrations.

## Execução automatizada no GitHub Actions

O repositório agora contém `supabase/config.toml` e o workflow `.github/workflows/database-tests.yml`. Em cada push ou pull request para `main`, o GitHub Actions deve:

1. iniciar um Supabase local e descartável no runner;
2. aplicar as migrations com `supabase db reset`;
3. executar as suítes com `supabase test db`;
4. publicar o log de testes como artefato por 14 dias;
5. encerrar o stack local sem backup de containers.

Esse workflow não usa nem vincula qualquer projeto Supabase hospedado. No HEAD `5828db60f37e23a061625d23c737aa15fb2d283d`, a execução [51490707865](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/51490707865) concluiu com sucesso: stack local iniciado, migrations aplicadas, pgTAP executado, artefato enviado e stack encerrado. A suíte atual contém seis arquivos e 113 assertions planejadas. A execução automatizada no runner não comprova que Docker/CLI estejam instalados ou funcionais no computador do usuário. Se uma execução futura falhar antes de iniciar o banco, classificar como falha de ambiente/infraestrutura, não como falha de assertion.
