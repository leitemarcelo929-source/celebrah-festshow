# Painel interno CELEBRAH — MVP de prévia

## Objetivo
Centralizar a operação da CELEBRAH em um painel separado do portal do contratante.

## Áreas previstas
- Visão geral com indicadores de clientes, eventos, pedidos e tarefas pendentes.
- Clientes: cadastro básico de contratantes.
- Eventos: cadastro básico e status operacional.
- Pedidos: vínculo entre cliente, evento, pacote, valor informado e status.
- Produção: tarefas vinculadas a eventos, responsável, prazo e status.
- Pacotes: área reservada para inserir a tabela comercial vigente após conferência.

## Estado atual do protótipo
O arquivo `prototipos/painel-interno/index.html` permite navegar pelas áreas e cadastrar clientes, eventos, pedidos e tarefas em memória durante a sessão. Os indicadores são atualizados a partir desses registros.

## Limites obrigatórios
- É uma prévia de interface, não um sistema operacional.
- Os registros desaparecem ao atualizar ou fechar a página.
- Não inserir dados pessoais ou comerciais reais.
- Não há autenticação, autorização, banco persistente, trilha de auditoria, backup ou isolamento entre usuários.
- Não há ainda edição/exclusão, cobrança, emissão fiscal, notificações ou integração com o portal do cliente.
- Valores e condições comerciais não devem ser presumidos; só entram após conferência da tabela aprovada.

## Critérios para a primeira versão operacional
1. Autenticação forte e acesso restrito à equipe autorizada.
2. Persistência no banco e políticas de acesso por função.
3. Cadastro, consulta, edição e arquivamento auditável de clientes e eventos.
4. Pedidos vinculados a cliente e evento, com condições comerciais confirmadas.
5. Quadro de produção com responsáveis, prazos, estados e histórico.
6. Backup, recuperação e registro de atividades.
7. Testes de autorização, isolamento, validação de entradas e fluxos ponta a ponta.
8. Publicação somente após revisão de segurança e homologação.

## Regra de separação
O painel interno é exclusivo da equipe CELEBRAH. O painel do contratante deve permanecer separado, limitado ao evento contratado e sem acesso às funções administrativas internas.
