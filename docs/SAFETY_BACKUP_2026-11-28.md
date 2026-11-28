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
- três suítes pgTAP (28 + 16 + 15 = 59 verificações escritas);
- workflow GitHub Actions e configuração local Supabase.

## Estado de validação

- As três suítes foram conferidas estaticamente quanto à contagem de asserts.
- A suíte 003 teve dois delimitadores SQL corrigidos e recebeu um fixture adicional para validar referência cruzada de pedido entre tenants.
- **As 59 verificações ainda não foram executadas com sucesso confirmado em PostgreSQL/Supabase.**
- A execução conhecida do workflow 46160782640 foi cancelada durante a inicialização do stack Supabase local; não chegou a aplicar migrations nem executar pgTAP.
- As migrations ainda não foram aplicadas em banco da CELEBRAH FESTSHOW.
- Auth, Storage, Edge Functions e painéis operacionais ainda não estão implementados.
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
