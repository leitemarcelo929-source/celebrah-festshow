# Homologação — Painel Operacional CELEBRAH

## Estado
- Tela: `prototipos/painel-interno/painel-operacional.html`
- Backend: projeto Supabase CELEBRAH FESTSHOW.
- Autenticação: Supabase Auth por e-mail e senha.
- Autorização: vínculo em `public.memberships` para o tenant CELEBRAH.
- Perfis aceitos na entrada: owner, admin, operator e viewer.
- Dados reais: nenhum cliente, evento ou tarefa de produção foi criado por esta homologação.
- Publicação: não realizada. Este arquivo está apenas na branch de desenvolvimento.

## Roteiro de teste manual

### 1. Acesso
1. Abrir o painel no endereço de homologação aprovado.
2. Entrar com a conta criada no Supabase.
3. Confirmar que a tela Central de operações aparece.
4. Sair e confirmar que o painel retorna à tela de login.
5. Tentar entrar com senha incorreta e confirmar que o acesso é recusado.
6. Confirmar que uma conta sem membership CELEBRAH não entra no painel.

### 2. Leitura
1. Confirmar que os indicadores de clientes, eventos e tarefas carregam.
2. Confirmar que listas vazias são exibidas sem erro.
3. Atualizar os dados e confirmar que a tela permanece funcional.

### 3. Cadastros controlados
Após aprovação para usar dados de teste, criar um cliente explicitamente fictício.
1. Cadastrar cliente de teste e confirmar que aparece na lista.
2. Atualizar a página e confirmar persistência.
3. Criar evento de teste vinculado ao cliente.
4. Criar tarefa de teste vinculada ao evento.
5. Atualizar a página e confirmar persistência dos três registros.
6. Excluir os registros de teste por procedimento administrativo aprovado, se necessário.

## Critérios de aprovação
- Login funciona e sessão é encerrada corretamente.
- Conta sem vínculo não acessa dados.
- Dados são lidos somente no tenant CELEBRAH.
- Cadastros são persistidos no Supabase e reaparecem após recarga.
- Erros de validação ou de rede são apresentados sem informar segredos.
- Nenhum dado real de cliente é usado nos testes iniciais.

## Limites conhecidos desta versão
- Não possui fluxo de recuperação de senha na interface.
- Não possui gestão de usuários/equipe dentro do painel.
- Não possui edição/arquivamento de clientes, eventos ou tarefas pela interface.
- Não possui pedidos, pagamentos, catálogo comercial, cotas, convites, RSVP ou portal de cliente conectados.
- O painel ainda não foi publicado; não compartilhar o arquivo como sistema operacional com clientes.
- O primeiro teste deve ser feito com dados fictícios, não com dados da festa real.

## Segurança
- A chave publishable do Supabase é destinada ao navegador; não incluir service-role key ou segredo administrativo.
- A segurança dos dados depende de RLS e grants no banco, não de esconder elementos da interface.
- A tabela memberships é provisionada por administração confiável e não pode ser alterada pelo papel authenticated via API.
- Não enviar senha ou token por mensagem, captura de tela ou chamado de suporte.
