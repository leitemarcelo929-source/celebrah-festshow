# Manual de recuperação de desastre — CELEBRAH FESTSHOW

**Versão:** 1.0 — 28/11/2026  
**Objetivo:** recuperar os arquivos e retomar o desenvolvimento em outro computador após pane, perda, roubo ou reinstalação do equipamento.

> Este manual restaura o estado versionado do projeto. Não recupera automaticamente contas externas, senhas, banco remoto, conversas integrais nem arquivos que nunca foram enviados ao repositório.

## 1. Onde está o backup

- Repositório: https://github.com/leitemarcelo929-source/celebrah-festshow
- Branch de trabalho: `main`
- Branch de segurança: `backup-2026-11-28-1534`
- ZIP da branch de segurança: https://github.com/leitemarcelo929-source/celebrah-festshow/archive/refs/heads/backup-2026-11-28-1534.zip
- ZIP da branch principal: https://github.com/leitemarcelo929-source/celebrah-festshow/archive/refs/heads/main.zip
- Pacote mestre: https://github.com/leitemarcelo929-source/celebrah-festshow/blob/main/PACOTE_MESTRE_CONTINUIDADE.md
- Base de conhecimento: https://github.com/leitemarcelo929-source/celebrah-festshow/blob/main/knowledge/DECISOES_E_HISTORICO.md
- Inventário: https://github.com/leitemarcelo929-source/celebrah-festshow/blob/main/docs/BACKUP_INVENTORY_AND_GAPS.md

## 2. Recuperação rápida pelo ZIP (sem Git)

Use este caminho se a prioridade for recuperar os arquivos rapidamente.

1. Em outro computador, acesse o link do ZIP da branch de segurança.
2. Baixe o arquivo ZIP.
3. Extraia em uma pasta nova, por exemplo `C:\Projetos\celebrah-festshow`.
4. Abra a pasta e confira se existem `README.md`, `PACOTE_MESTRE_CONTINUIDADE.md`, `index.html`, `docs\` e `supabase\`.
5. Abra primeiro `PACOTE_MESTRE_CONTINUIDADE.md`, depois `knowledge\DECISOES_E_HISTORICO.md` e este manual.
6. Para continuar o desenvolvimento, prefira obter a branch `main` atualizada pelo método Git abaixo. A branch de segurança é o ponto de restauração congelado.

**Atenção:** o ZIP não inclui histórico de commits Git.

## 3. Recuperação recomendada com Git (preserva histórico)

### Pré-requisitos
- Instalar Git for Windows: https://git-scm.com/download/win
- Ter acesso à internet e à conta/permissão do repositório.

### Clonar a versão de trabalho
Abra PowerShell ou Git Bash e execute:

```powershell
git clone https://github.com/leitemarcelo929-source/celebrah-festshow.git
cd celebrah-festshow
git status
git branch -a
```

A branch padrão será clonada. Para acessar a branch de segurança:

```powershell
git fetch origin
git switch --track origin/backup-2026-11-28-1534
```

Para voltar ao desenvolvimento atual:

```powershell
git switch main
git pull origin main
```

Não faça alterações diretamente na branch de segurança; crie uma branch de trabalho a partir de `main`.

## 4. Abrir a página institucional

O arquivo `index.html` é uma página estática. Para uma inspeção inicial, abra-o no navegador com duplo clique. Isso não substitui a validação da versão publicada, dos links externos, do celular ou do compartilhamento em WhatsApp.

## 5. Preparar ambiente local de banco/testes

**Faça somente ambiente local e descartável. Não vincule a um projeto hospedado.**

### Pré-requisitos
- Docker Desktop instalado e em execução: https://www.docker.com/products/docker-desktop/
- Supabase CLI instalado: https://supabase.com/docs/guides/cli
- Git instalado.

Não é necessário usar o projeto Supabase do convite Minecraft. Não executar `supabase link`, `supabase db push` ou qualquer migration remota nesta etapa.

### Executar a validação local
Na raiz do repositório:

```powershell
supabase --version
supabase start
supabase db reset
supabase test db
supabase stop
```

A configuração local usa o identificador `celebrah-festshow-local`, PostgreSQL major version 17 e desabilita Studio/Analytics. O comando `supabase db reset` recria o banco local e aplica as migrations versionadas; use apenas no ambiente local descartável.

### Evidências necessárias
- Registrar versões de Git, Docker e Supabase CLI.
- Guardar o resultado integral de `supabase db reset` e `supabase test db`.
- Confirmar que as cinco suítes pgTAP (001 a 005) foram encontradas.
- Anotar quantos testes passaram/falharam e o código de saída.
- Não dizer que os testes passaram se o comando não terminou com sucesso.

**Estado confirmado em 28/11/2026:** a execução mais recente GitHub Actions [#72](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46185251337) iniciou um stack Supabase local descartável, aplicou as quatro migrations e executou as cinco suítes pgTAP. Resultado: **88/88 testes aprovados** (`Files=5, Tests=88`; `Result: PASS`). As execuções #22 (59/59), #39 (75/75), #46 (84/84) e #61 (88/88) são marcos anteriores. Nenhuma migration foi aplicada a banco remoto.

## 6. Retomar o trabalho na ordem segura

1. Ler `PACOTE_MESTRE_CONTINUIDADE.md` e `knowledge/DECISOES_E_HISTORICO.md`.
2. Ler `docs/BACKUP_INVENTORY_AND_GAPS.md` e conferir se há materiais externos a recuperar.
3. Conferir `git status`, branch e último commit antes de editar.
4. Consultar a execução confirmada 46171175888 e repetir a suíte local quando houver mudanças em migrations/testes.
5. Manter a documentação sincronizada com os resultados reais de cada execução.
6. Implementar Auth, Storage, Edge Functions, RSVP, lembretes e painéis somente seguindo os documentos de segurança e as dependências.
7. Validar o fluxo completo antes do piloto gratuito previsto para março de 2027.
8. Não anunciar nem vender serviços antes da implementação e validação ponta a ponta.

## 7. Recuperar fotos, artes e outros ativos

A árvore do repositório verificada em 28/11/2026 não continha arquivos de mídia (imagens, fotos, vídeos ou áudios). Se esses materiais estiverem no computador antigo, celular, WhatsApp, Canva ou outro serviço, o GitHub não os recuperará automaticamente.

Quando encontrados:
1. Copiar os originais para uma pasta de ativos do projeto.
2. Separar por evento, modelo, identidade visual e tipo de arquivo.
3. Registrar origem, autorização/licença e restrições de uso.
4. Excluir duplicatas e arquivos temporários.
5. Não versionar fotos de crianças, convidados ou clientes, nem dados pessoais, sem necessidade, autorização e proteção adequadas.
6. Adicionar ao repositório apenas materiais aprovados para versionamento; manter originais sensíveis em armazenamento privado e com acesso controlado.

## 8. Recuperar o conhecimento e conversas

A base de conhecimento neste repositório contém um resumo das decisões e do histórico que estavam disponíveis em 28/11/2026. Ela **não é o histórico integral das conversas**.

Para preservar conversas completas, o proprietário precisa solicitar a exportação dos dados da conta ChatGPT pelas configurações da conta. Guardar a exportação em local privado, com acesso restrito. Antes de compartilhá-la com outro programa ou equipe, revisar e remover credenciais, dados pessoais e informações de terceiros. Não colocar uma exportação integral no repositório público.

## 9. Credenciais e contas externas

- Não colocar senhas, tokens, chaves API, service-role keys ou códigos de recuperação neste repositório ou ZIP.
- Usar um gerenciador de senhas/cofre seguro, com cópia de recuperação protegida.
- Se credenciais forem perdidas, redefinir/rotacionar pelos provedores oficiais; não tentar recuperá-las a partir do código.
- A conta GitHub, o acesso ao domínio/hospedagem e outros serviços externos precisam ser recuperados diretamente com seus provedores.
- Não há banco remoto da CELEBRAH confirmado neste contexto; não presumir que existe backup de banco.

## 10. Regra 3-2-1 e teste de restauração

Manter, sempre que possível:
- 3 cópias dos arquivos importantes;
- em 2 tipos de armazenamento;
- 1 cópia fora do computador principal.

Exemplo: repositório GitHub + cópia em nuvem pessoal + disco externo. O repositório não substitui as duas cópias independentes.

Pelo menos a cada trimestre e após mudanças importantes:
- baixar o ZIP;
- verificar se abre e contém os arquivos esperados;
- clonar em pasta limpa ou outro computador;
- abrir a página;
- tentar iniciar o ambiente local de teste;
- registrar o resultado e corrigir lacunas.

## 11. Checklist de recuperação

- [ ] Acesso à conta GitHub recuperado.
- [ ] ZIP baixado ou clone concluído.
- [ ] Branch e commit de referência conferidos.
- [ ] Pacote mestre e base de conhecimento lidos.
- [ ] Ativos externos localizados e restaurados.
- [ ] Credenciais recuperadas/rotacionadas por meios seguros.
- [ ] Git, Docker e Supabase CLI instalados, se necessários.
- [ ] Ambiente Supabase local iniciado isoladamente.
- [ ] Migrations locais aplicadas.
- [ ] pgTAP executado e resultado registrado.
- [ ] Site e arquivos essenciais verificados.
- [ ] Cópia independente adicional criada.

**Critério de encerramento:** a recuperação só deve ser considerada validada depois que os arquivos forem restaurados em um ambiente limpo e as verificações aplicáveis forem executadas com resultados registrados.
