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

## Estado esperado e limites

- As duas migrations estão versionadas, mas ainda não foram aplicadas a um banco.
- A suíte 001 contém 28 verificações: existência das 13 tabelas, RLS, ausência de SELECT para `anon` e presença dos dez índices adicionais de FK.
- A suíte 002 contém 16 verificações comportamentais para owner, admin, operator e viewer, incluindo leitura, escrita, auditoria e tentativa de mover registro entre tenants.
- A suíte 003 contém 15 verificações de FKs compostas, constraints de pedidos/eventos/convidados e unicidade de tokens/slugs.
- Storage, Auth ponta a ponta, Edge Functions, RSVP e integrações de mensagens continuam fora da cobertura executada.
- Se algum comando falhar, registrar a versão da CLI e a mensagem de erro; não contornar vinculando o projeto Minecraft ou usando credenciais de produção.

## Gate para ambiente hospedado

Somente depois de validar localmente, revisar a migration, concluir os testes de isolamento e confirmar um projeto Supabase dedicado de desenvolvimento é que se deve considerar qualquer implantação remota. A implantação remota exige projeto correto, backup/ambiente descartável e revisão explícita das migrations.
