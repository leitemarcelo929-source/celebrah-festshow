# Arquivo de segurança — CELEBRAH FESTSHOW

- **Data do ponto de restauração:** 28/11/2026
- **Repositório:** `leitemarcelo929-source/celebrah-festshow`
- **Branch de segurança:** `backup/2026-11-28-1534`
- **Commit inicial preservado:** `f6a3086228a086741cf063e09b6dc381d1f96e95`
- **Última atualização do snapshot de segurança:** `5cafffb7f3557c785058997531197a46ddd05c30` (inclui configuração e workflow de testes locais)
- **Projeto:** desenvolvimento interno; não é ambiente de produção.
- **Credenciais:** nenhuma senha, chave secreta, token privado ou dado pessoal real deve ser incluído neste arquivo ou em arquivos de backup.

## Conteúdo preservado

O branch de segurança preserva o estado integral do repositório até o commit de atualização indicado acima, incluindo:

- página institucional `index.html` e `README.md`;
- arquitetura e especificações do painel administrativo e catálogo;
- plano de QA, revisão de segurança e roteiro do piloto de março de 2027;
- especificações de provisionamento e segurança do Storage;
- diretrizes de ciclo de vida e privacidade;
- migrations SQL do núcleo e dos índices;
- três suítes pgTAP (28 + 16 + 15 = 59 verificações escritas).

## Estado de validação no momento do backup

- As três suítes foram conferidas estaticamente quanto à contagem de asserts.
- A suíte 003 teve dois delimitadores SQL corrigidos e recebeu um fixture adicional para validar referência cruzada de pedido entre tenants.
- **As 59 verificações ainda não foram executadas em PostgreSQL/Supabase.**
- As migrations ainda não foram aplicadas em banco da CELEBRAH FESTSHOW.
- Auth, Storage, Edge Functions e painéis operacionais ainda não estão implementados.
- O único projeto Supabase conectado é o projeto separado do convite Minecraft e não deve ser usado para este projeto.

## Como restaurar

1. Baixar o ZIP do branch de segurança pelo GitHub.
2. Extrair em uma pasta nova; não sobrescrever a única cópia de trabalho.
3. Conferir o commit-base acima e comparar os arquivos com o repositório.
4. Para retomar o desenvolvimento, usar o branch `main` atual; para recuperar este ponto, usar `backup/2026-11-28-1534`.
5. Manter pelo menos duas cópias independentes do arquivo (por exemplo, computador e Google Drive).
6. Nunca colocar credenciais em ZIP, README, documentação, histórico Git ou screenshots. Segredos devem ser guardados em gerenciador apropriado e configurados como variáveis/segredos do ambiente.

## Limites

Este registro e o branch Git preservam o código e a documentação versionados. Não incluem banco de dados operacional, uploads privados, arquivos fora do repositório, credenciais, nem cópias locais de materiais que não estejam versionados. Este checkpoint não substitui uma cópia externa independente.
