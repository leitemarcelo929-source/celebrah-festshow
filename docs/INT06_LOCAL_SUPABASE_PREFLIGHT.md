# INT-06 — Pré-voo do ambiente Supabase local

**Data:** 23/12/2026  
**Status:** inspeção remota/documental concluída; pré-voo do computador local pendente.  
**Branch:** `feature/painel-cliente-mvp`  
**Limite:** nenhuma conexão com Supabase hospedado, migration criada/aplicada, alteração de banco, deploy, merge ou publicação.

## 1. Inventário confirmado na branch

- `supabase/config.toml` existe e declara `project_id = "celebrah-festshow-local"`, PostgreSQL major version 17, migrations habilitadas e seed desabilitado.
- Há **oito migrations versionadas** em `supabase/migrations/`, da inicial `20261128150000_initial_core.sql` até `20261222141726_enforce_order_event_client_integrity.sql`.
- Há **seis suítes pgTAP** em `supabase/tests/`, numeradas 001 a 006.
- As assertions planejadas nas suítes são: 28 + 20 + 26 + 16 + 11 + 12 = **113**.
- Workflow `.github/workflows/database-tests.yml` instala Supabase CLI **3.4.0**, inicia stack local isolado, executa `supabase db reset`, `supabase test db`, publica log e encerra stack.
- O workflow não contém `supabase link`, `--project-ref` nem `db push`; o fluxo inspecionado é local no runner.

## 2. Evidência CI disponível

No commit `5828db60f37e23a061625d23c737aa15fb2d283d`, os dois workflows associados ao evento pull_request terminaram com sucesso:

- Database contract tests — run [51490707865](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/51490707865): checkout, instalação CLI, stack local, reset/migrations, pgTAP, artefato e encerramento concluídos.
- Painel do Cliente — testes do protótipo — run [51490707844](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/51490707844): instalação e Playwright concluídos.

A evidência demonstra execução no runner GitHub para aquele commit. Não comprova a instalação/funcionamento de Git, Docker Desktop ou Supabase CLI no computador local do usuário, nem valida Auth/portal real do contratante.

Após esses workflows, foram feitos commits somente documentais para corrigir inventário e registrar a especificação CRM. O HEAD atual deve ter CI próprio antes de qualquer integração; não transportar o status do commit anterior como se fosse status do HEAD.

## 3. Divergências documentais corrigidas

- `docs/LOCAL_VALIDATION.md` foi atualizado de cinco para seis suítes e de 90 para 113 assertions planejadas; corrigida a descrição da suíte 003 de 15 para 26.
- `docs/PAINEL_CLIENTE_MIGRATION_IMPLEMENTATION_PLAN.md` foi atualizado de sete para oito migrations.
- A configuração do repositório aponta para identificador local `celebrah-festshow-local`; isso não é project ref hospedado e não demonstra a existência de projeto remoto dedicado.

## 4. Bloqueios que dependem do computador local

O repositório remoto não contém `package.json` na branch consultada. Em conversa anterior, o checkout local apresentava `.gitignore`, `package.json` e `package-lock.json` como arquivos não rastreados. Esses arquivos devem ser preservados e não devem ser adicionados, removidos ou alterados sem revisão.

Ainda não há evidência atual, nesta inspeção, sobre:
- branch e HEAD efetivos do checkout local;
- arquivos modificados/não rastreados atuais;
- versões de Git, Docker Desktop e Supabase CLI;
- Docker Engine em execução;
- containers/stack Supabase local já ativos;
- eventual vínculo local com projeto hospedado.

## 5. Próximo passo seguro no PowerShell

Na janela do PowerShell, executar somente os comandos de leitura abaixo. Não executar `supabase start`, `db reset`, `migration new`, `link` ou qualquer comando de escrita até conferir a saída e o estado do checkout.

```powershell
cd C:\Users\marce\Projetos\celebrah-festshow
git status -sb
git branch --show-current
git rev-parse HEAD
git log -1 --oneline
git remote -v
git ls-files package.json package-lock.json .gitignore
Get-Item package.json,package-lock.json,.gitignore -ErrorAction SilentlyContinue | Select-Object Name,Length,LastWriteTime
git --version
docker --version
docker info
supabase --version
supabase status
```

Se algum comando não existir ou falhar, registrar a mensagem sem tentar corrigir automaticamente. `docker info` apenas consulta o daemon; se Docker Desktop estiver fechado, informar isso. `supabase status` pode indicar que não há stack local ativo; não iniciar ainda.

**Não enviar** tokens, senhas, chaves, connection strings, variáveis de ambiente ou conteúdo de arquivos `.env`. Se o resultado de `git remote -v` contiver credenciais embutidas, ocultá-las antes de compartilhar.

## 6. Critério para avançar

Somente após revisar as saídas, confirmar branch/HEAD, preservar arquivos locais não rastreados e garantir que o repositório não está ligado a projeto hospedado será decidido se é seguro iniciar o stack local descartável. A próxima execução, se autorizada pelo gate técnico, será apenas local e sintética.

**Conclusão:** a configuração e a automação CI do repositório estão presentes e foram executadas com sucesso no commit identificado. O pré-voo do computador local ainda não está concluído. Nenhuma migration nova foi criada.
