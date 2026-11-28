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
6. Confira que os arquivos 001_core_security_contract.test.sql, 002_multi_tenant_rls.test.sql e 003_constraints_integrity.test.sql estão presentes em supabase/tests/.
7. Ao terminar:
   ```bash
   supabase stop
   ```

## Estado confirmado e limites

- Em 28/11/2026, as duas migrations foram aplicadas com sucesso a um stack Supabase local e descartável no GitHub Actions.
- As cinco suítes foram executadas na validação final: 001 (contrato estrutural/privilégios), 002 (isolamento multiempresa), 003 (constraints/integridade), 004 (catálogo/snapshot/ciclo de vida) e 005 (reconciliação de totais).
- Resultado registrado no workflow [46171175888](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46171175888): `Files=3, Tests=59`, `All tests successful`, `Result: PASS`.
- O workflow não usa nem vincula projeto Supabase hospedado; nenhuma migration foi aplicada remotamente.
- Storage, Auth ponta a ponta, Edge Functions, RSVP e integrações de mensagens continuam fora da cobertura executada.
- Para repetir a validação, registrar versão da CLI e resultado integral; não contornar falhas vinculando o projeto Minecraft ou usando credenciais de produção.

## Gate para ambiente hospedado

Somente depois de validar localmente, revisar a migration, concluir os testes de isolamento e confirmar um projeto Supabase dedicado de desenvolvimento é que se deve considerar qualquer implantação remota. A implantação remota exige projeto correto, backup/ambiente descartável e revisão explícita das migrations.

## Execução automatizada no GitHub Actions

O repositório agora contém `supabase/config.toml` e o workflow `.github/workflows/database-tests.yml`. Em cada push ou pull request para `main`, o GitHub Actions deve:

1. iniciar um Supabase local e descartável no runner;
2. aplicar as migrations com `supabase db reset`;
3. executar as suítes com `supabase test db`;
4. publicar o log de testes como artefato por 14 dias;
5. encerrar o stack local sem backup de containers.

Esse workflow não usa nem vincula qualquer projeto Supabase hospedado. A execução mais recente de 28/11/2026 [#61](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46184546364) terminou com sucesso: 88/88 testes passaram (`Files=5, Tests=88`; `Result: PASS`). A execução #46 (84/84) é o marco anterior. As quatro migrations foram aplicadas somente ao stack local descartável. Execuções futuras devem ser avaliadas individualmente. Se o workflow falhar antes de iniciar o banco, isso não conta como falha de assertion: é uma falha de ambiente/infraestrutura e deve ser diagnosticada separadamente.
