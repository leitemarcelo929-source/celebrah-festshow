# Inventário de backup, cobertura e lacunas — CELEBRAH FESTSHOW

**Data:** 28/11/2026  
**Repositório:** https://github.com/leitemarcelo929-source/celebrah-festshow  
**Branch principal:** `main`  
**Branch de segurança:** `backup-2026-11-28-1534`

## 1. Arquivos identificados no repositório

### Raiz
- `README.md`
- `index.html`
- `PACOTE_MESTRE_CONTINUIDADE.md`

### Automação
- `.github/workflows/database-tests.yml`

### Configuração e banco
- `supabase/config.toml`
- `supabase/migrations/20261128150000_initial_core.sql`
- `supabase/migrations/20261128170000_add_fk_indexes.sql`
- `supabase/migrations/20261128190000_guard_order_items.sql`
- `supabase/migrations/20261128200000_reconcile_order_totals.sql`

### Testes
- `supabase/tests/001_core_security_contract.test.sql`
- `supabase/tests/002_multi_tenant_rls.test.sql`
- `supabase/tests/003_constraints_integrity.test.sql`
- `supabase/tests/004_catalog_order_snapshot.test.sql`
- `supabase/tests/005_order_totals_reconciliation.test.sql`

### Documentação
- `docs/ADMIN_PANEL_SPEC.md`
- `docs/ARCHITECTURE.md`
- `docs/CATALOG_SPEC.md`
- `docs/DATA_LIFECYCLE_PRIVACY.md`
- `docs/INDEX_REVIEW.md`
- `docs/LOCAL_VALIDATION.md`
- `docs/PILOT_RUNBOOK.md`
- `docs/PROVISIONING_SPEC.md`
- `docs/QA_PLAN.md`
- `docs/SAFETY_BACKUP_2026-11-28.md`
- `docs/SECURITY_REVIEW.md`
- `docs/STORAGE_SECURITY_SPEC.md`

## 2. Verificação de mídia e arquivos binários

No inventário da árvore Git consultada em 28/11/2026, **não foram encontrados arquivos de imagem, foto, vídeo, áudio, fontes ou outros materiais binários de mídia**. O site `index.html` está versionado, mas isso não significa que fotos e artes externas estejam incluídas.

Portanto, a camada de backup do projeto preserva o que está no repositório, mas **não pode ser descrita como arquivo completo de todas as imagens e materiais criados**. Materiais que estejam em computador, celular, WhatsApp, Canva, armazenamento em nuvem ou outra ferramenta precisam ser reunidos pelo proprietário em uma pasta de ativos e adicionados ao backup, respeitando direitos de uso e privacidade.

## 3. Estado do que está preservado

A execução automatizada confirmada está documentada no workflow [46171175888](https://github.com/leitemarcelo929-source/celebrah-festshow/actions/runs/46171175888). As migrations foram aplicadas apenas ao banco local descartável do runner; não existe validação de banco remoto.

| Item | Situação |
|---|---|
| Código e página institucional versionados | Preservados no Git |
| Migrations SQL e configuração local | Preservadas no Git |
| 5 suítes pgTAP (88 testes na execução mais recente) | Preservadas; 88/88 aprovados no Supabase local descartável via GitHub Actions em 28/11/2026 (run #61) |
| Especificações e planos | Preservados no Git |
| Decisões de negócio conhecidas | Sintetizadas em `knowledge/DECISOES_E_HISTORICO.md` |
| Instruções de continuidade | `PACOTE_MESTRE_CONTINUIDADE.md` |
| Manual de recuperação | `docs/DISASTER_RECOVERY_RUNBOOK.md` |
| Fotos, artes, vídeos e áudios fora do Git | Não incluídos/não verificados |
| Transcrição integral das conversas | Não incluída |
| Credenciais e segredos | Intencionalmente excluídos |
| Banco de dados remoto | Não existe banco CELEBRAH confirmado neste contexto; não incluído |
| Contas e serviços externos | Não incluídos |

## 4. Limites e riscos

- Um ZIP do GitHub contém o snapshot dos arquivos versionados, não as conversas completas, contas externas, banco de dados, credenciais nem arquivos locais não enviados.
- Um clone Git preserva também o histórico de commits disponível na branch clonada; um ZIP não preserva o histórico Git.
- GitHub é uma cópia remota, mas não é por si só uma segunda cópia independente sob controle separado. Recomenda-se manter cópia adicional em nuvem pessoal e em mídia externa.
- Segredos devem ser guardados em gerenciador de senhas ou cofre seguro, nunca dentro do backup do código.
- Não publicar exportação integral de conversas; ela pode conter dados pessoais e credenciais.

## 5. Checklist para fechar a cobertura

- [ ] Baixar ZIP da branch de segurança e armazenar fora do computador principal.
- [ ] Fazer clone Git para preservar histórico de commits.
- [ ] Reunir imagens, artes, vídeos, áudios, fontes e arquivos originais do projeto.
- [ ] Identificar a origem, licença e autorização de uso de cada ativo.
- [ ] Fazer exportação privada do histórico de conversas, se o proprietário quiser preservá-lo.
- [ ] Revisar e remover segredos e dados pessoais antes de arquivar ou compartilhar a exportação.
- [ ] Manter uma cópia independente em nuvem pessoal e outra em disco externo.
- [ ] Testar a restauração em outro computador ou pasta limpa.

## 6. Política permanente

Após cada marco importante: atualizar documentos, executar as validações possíveis, registrar evidências, criar commit e atualizar a branch de backup. Periodicamente, baixar o ZIP e testar a abertura/restauração. Não declarar backup completo enquanto existirem ativos importantes fora do inventário.
