# Roteiro de homologação operacional — portal CELEBRAH

**Estado em 12/12/2026:** roteiro preparado; homologação ainda não iniciada.  
**Branch:** `feat/client-portal-access-sequence`  
**PR:** #15 (rascunho, não mesclada).  
**Regra:** executar somente em ambiente Supabase dedicado de homologação, com dados sintéticos. Não usar o projeto do convite Minecraft, produção ou dados de clientes reais.

## 1. Bloqueios que precisam ser resolvidos antes de abrir o portal

| Bloqueio | Evidência no código/documentação | Condição para liberar o teste |
|---|---|---|
| Projeto Supabase exclusivo | A documentação de segurança registra que não existe projeto separado de homologação da CELEBRAH. O único projeto encontrado é do convite Minecraft e está fora de escopo. | Criar/selecionar projeto dedicado, confirmar organização e custo antes de qualquer criação. |
| Variáveis do painel | `admin/src/lib/supabase.ts` exige `VITE_SUPABASE_URL` e `VITE_SUPABASE_PUBLISHABLE_KEY`. | Configurar somente no ambiente de homologação e validar URL/chave pública. |
| Turnstile no navegador | `VITE_TURNSTILE_SITE_KEY` é obrigatória; sem ela, cadastro/login ficam bloqueados. | Criar chave de site para os domínios de homologação e testar o desafio. |
| CAPTCHA no Auth | O stack local usa chave de teste da Cloudflare em `supabase/config.toml`. | Configurar o segredo correspondente no Auth hospedado; não reutilizar chave de teste como chave real. |
| URL e origem das funções | `CLIENT_PORTAL_BASE_URL` e `CLIENT_PORTAL_ALLOWED_ORIGINS` são lidas pelas funções de convite/CORS. | Definir URL HTTPS exata e origens permitidas do ambiente de homologação. |
| Segredos das Edge Functions | `_shared/portal.ts` exige `SUPABASE_URL`, `SUPABASE_ANON_KEY` e `SUPABASE_SERVICE_ROLE_KEY` no servidor. | Confirmar configuração segura no ambiente hospedado; jamais expor service role no navegador ou Git. |
| E-mail e redirecionamentos | O fluxo depende de confirmação por e-mail e links de recuperação. | Configurar provedor de e-mail, remetente e URLs permitidas para `/client`; testar recebimento e retorno. |
| Primeiro owner interno | Cadastro Auth não concede papel administrativo. Existe roteiro de bootstrap controlado, ainda não executado. | Revisar e executar somente após criar o projeto dedicado e confirmar a conta/e-mail. |
| Preços-base | A regra de descontos está codificada, mas os preços comerciais dos pacotes não foram aprovados/cadastrados. | Não testar cobrança real nem aprovar adicionais com preço comercial até haver tabela aprovada. |

## 2. Configuração necessária — sem preencher valores neste documento

### Painel web (variáveis públicas)

- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_PUBLISHABLE_KEY`
- `VITE_TURNSTILE_SITE_KEY`

Essas variáveis são incorporadas ao painel web. Nunca colocar nelas chaves secretas.

### Edge Functions (segredos do servidor)

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `CLIENT_PORTAL_BASE_URL` — endereço HTTPS do portal de homologação.
- `CLIENT_PORTAL_ALLOWED_ORIGINS` — lista separada por vírgulas com as origens HTTPS autorizadas.

O segredo `SUPABASE_SERVICE_ROLE_KEY` deve existir somente no ambiente server-side das funções. Não enviar por mensagem, não colocar em arquivos versionados e não usar no navegador.

### Supabase Auth

- CAPTCHA Turnstile habilitado com segredo do ambiente de homologação.
- URL principal e URLs de redirecionamento permitidas.
- Confirmação de e-mail habilitada.
- Recuperação de senha com retorno para o portal.
- Provedor de e-mail testado com caixa controlada.

## 3. Sequência de homologação — executar na ordem

| ID | Teste | Resultado esperado | Estado |
|---|---|---|---|
| HML-01 | Abrir o endereço de homologação sem sessão | Tela de acesso do portal, sem dados de evento | Bloqueado pelo ambiente |
| HML-02 | Tentar login/cadastro sem CAPTCHA | Ação não prossegue | Código prevê bloqueio; falta teste hospedado |
| HML-03 | Criar conta com e-mail controlado | E-mail de confirmação recebido | Não executado |
| HML-04 | Confirmar e-mail e retornar ao portal | Sessão reconhecida corretamente | Não executado |
| HML-05 | Recuperar senha | Link recebido, retorno seguro e troca de senha | Não executado |
| HML-06 | Abrir convite válido com e-mail correspondente | Associação ao evento correto e acesso ao portal | Não executado |
| HML-07 | Tentar aceitar convite com outro e-mail | Acesso recusado sem revelar dados do evento | Não executado |
| HML-08 | Reutilizar, expirar ou revogar convite | Convite recusado | Não executado |
| HML-09 | Cadastrar, editar e excluir convidado | Alterações somente no próprio evento | Não executado |
| HML-10 | Buscar, filtrar e exportar CSV | Lista alfabética coerente com filtros | Não executado |
| HML-11 | Registrar envio/reenvio | Registro manual com data/hora; sem afirmar entrega | Não executado |
| HML-12 | Preparar lembrete WhatsApp | Abre mensagem individual para revisão e envio manual | Não executado |
| HML-13 | Cadastrar 120 convidados | 100 incluídos +20 bônus; 120 aceitos; convidado 121 bloqueado | Não executado |
| HML-14 | Solicitar adicional de 30/50/100 | Solicitação pendente; vagas ainda bloqueadas | Não executado |
| HML-15 | Equipe autorizada ativa adicional | Capacidade aumenta pelo bloco contratado | Não executado |
| HML-16 | Repetir com quantidade personalizada +500 | Cálculo e capacidade conferidos; sem teto fixo | Não executado |
| HML-17 | Duas contas e dois eventos | Cada contratante enxerga somente seu evento | Não executado |
| HML-18 | Revogar acesso de contratante | Próximas operações são recusadas | Não executado |
| HML-19 | Conta sem membership tenta abrir painel interno | Continua sem acesso administrativo | Não executado |
| HML-20 | Conta interna owner acessa fila de adicionais | Somente papéis autorizados consultam e ativam | Não executado |

## 4. Critérios para encerrar a homologação

A homologação só pode ser considerada aprovada quando:
- todos os testes HML-01 a HML-20 forem executados e registrados;
- isolamento entre clientes/eventos for confirmado;
- convite, confirmação de e-mail, recuperação e revogação forem testados;
- bloqueio de capacidade e aprovação de adicionais forem confirmados;
- exportação, controle manual de envio e lembrete forem observados na interface;
- erros e resultados forem documentados;
- a tabela comercial dos pacotes estiver aprovada antes de qualquer cobrança ou liberação comercial.

## 5. Proteções que permanecem ativas

- Não conectar nem migrar o projeto do convite Minecraft.
- Não executar migrations em projeto remoto antes de revisão explícita.
- Não criar contas reais de clientes para teste.
- Não enviar convites reais ou mensagens de WhatsApp durante QA.
- Não mesclar a PR #15 nem publicar o portal por causa da conclusão deste roteiro.
- Manter `index.html` institucional sem alterações.
- Usar apenas nomes, e-mails e telefones sintéticos/controlados.

**Conclusão:** o código e os testes automatizados estão prontos para a próxima fase de validação, mas a homologação operacional está bloqueada pela ausência de ambiente dedicado e configuração segura. O próximo passo técnico é preparar esse ambiente sem tocar no projeto Minecraft e sem assumir custos sem aprovação.
