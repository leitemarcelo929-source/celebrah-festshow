# Arquivo de segurança — CELEBRAH FESTSHOW

- **Data do ponto de restauração:** 28/11/2026
- **Repositório:** `leitemarcelo929-source/celebrah-festshow`
- **Branch de segurança:** `backup-2026-11-28-1534`
- **Branch de trabalho:** `main`
- **Commit-base original preservado:** `461e0c1860116557ba5589f95288f07bd5135610` (inclui o pacote mestre de continuidade).
- **Atualização de cobertura:** 28/11/2026 — adicionados base de conhecimento, inventário de lacunas e manual de recuperação; README atualizado para indexá-los. A branch de segurança é alinhada ao snapshot consolidado de `main`; consulte a página da branch para o SHA vigente.
- **Projeto:** desenvolvimento interno; não é ambiente de produção.
- **Credenciais:** nenhuma senha, chave secreta, token privado ou dado pessoal real deve ser incluído neste arquivo ou em arquivos de backup.

## Conteúdo preservado no snapshot

- Página institucional `index.html` e README;
- pacote mestre de continuidade;
- base de conhecimento com decisões e histórico resumido;
- inventário de backup e lacunas;
- manual de recuperação de desastre;
- arquitetura e especificações do painel administrativo e catálogo;
- plano de QA, revisão de segurança e roteiro do piloto de março de 2027;
- especificações de provisionamento e segurança do Storage;
- diretrizes de ciclo de vida e privacidade;
- migrations SQL do núcleo e dos índices;
- cinco suítes pgTAP (84 verificações na execução final; inclui catálogo/snapshot/ciclo de vida e reconciliação dos totais);
- workflow GitHub Actions e configuração local Supabase.

## Estado de validação

- Em 28/11/2026, o workflow GitHub Actions [run #46](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46183284199) executou as cinco suítes em um stack Supabase local descartável.
- As quatro migrations foram aplicadas ao banco local e as **84/84 verificações passaram** (`Files=5, Tests=84`; `Result: PASS`). Execuções anteriores: 59/59 (#22) e 75/75 (#39). Nenhuma migration foi aplicada a banco remoto.
- O teste ocorreu no contexto do pull request #1 e não aplica alterações a banco Supabase remoto.
- A branch de backup documenta o snapshot de segurança anterior; o resultado do CI não altera nem substitui esse snapshot.
- Auth completo, Storage, Edge Functions, RSVP, lembretes e painéis operacionais ainda não estão implementados/testados ponta a ponta.
- O único projeto Supabase conectado identificado anteriormente pertence ao projeto separado do convite Minecraft e não deve ser usado para este projeto.

## Materiais que não estão incluídos

A árvore Git inspecionada em 28/11/2026 não continha fotos, imagens, vídeos, áudios ou outros ativos binários. Materiais externos não foram recuperados nem verificados. A base de conhecimento é um resumo, não uma exportação integral das conversas. Banco remoto, contas externas e credenciais também não fazem parte do backup.

## Como restaurar

1. Baixar o ZIP da branch de segurança:
   https://github.com/leitemarcelo929-source/celebrah-festshow/archive/refs/heads/backup-2026-11-28-1534.zip
2. Extrair em uma pasta nova; não sobrescrever a única cópia de trabalho.
3. Ler `PACOTE_MESTRE_CONTINUIDADE.md`, `knowledge/DECISOES_E_HISTORICO.md` e `docs/DISASTER_RECOVERY_RUNBOOK.md`.
4. Para preservar o histórico Git, clonar o repositório em vez de usar apenas ZIP.
5. Manter cópias independentes fora do GitHub (nuvem pessoal e mídia externa).
6. Nunca colocar credenciais em ZIP, README, documentação, histórico Git ou screenshots. Segredos devem ser guardados em gerenciador apropriado e configurados como variáveis/segredos do ambiente.

## Limites

O backup preserva o conteúdo versionado no Git. Não inclui banco de dados operacional, uploads privados, arquivos fora do repositório, credenciais, transcrição integral de conversas ou dados de serviços externos. O inventário `docs/BACKUP_INVENTORY_AND_GAPS.md` e o manual `docs/DISASTER_RECOVERY_RUNBOOK.md` descrevem as lacunas e as ações necessárias. Este checkpoint não substitui uma cópia externa independente.
