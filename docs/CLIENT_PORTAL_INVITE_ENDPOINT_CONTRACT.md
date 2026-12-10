# Contrato técnico — convite e ativação do portal do cliente

**Status:** especificação de implementação; ainda não há Edge Functions nem fluxo funcional de ativação.
**Base:** `feat/admin-frontend-shell` no commit `592b6f72e04ce43c801e026b41f6e410754d2236`.
**Execução:** somente desenvolvimento local/CI. Não conectar banco remoto, publicar, mesclar ou liberar link.
**Custo:** usar apenas recursos gratuitos já disponíveis.

Este documento detalha as duas primeiras operações do portal. Não libera acesso direto às tabelas operacionais e não resolve nem ativa o limite de convites contratados.

## 1. Princípios obrigatórios

- A autenticação identifica a pessoa; a tabela privada `private.client_event_access` autoriza acesso a um evento específico.
- O cliente nunca recebe tenant, membership, papel de equipe ou acesso direto às tabelas operacionais.
- A autorização é validada no servidor em toda chamada. IDs enviados pelo navegador nunca são prova de propriedade.
- Somente equipe autenticada e autorizada pode emitir ou revogar convites.
- O token bruto existe somente no momento da emissão/aceitação; o banco armazena apenas SHA-256 hexadecimal.
- Erros externos não devem revelar se um cliente, evento ou e-mail de outra pessoa existe.
- Nenhuma chave privilegiada pode chegar ao navegador.
- Não incluir tokens, cabeçalhos Authorization, e-mails completos ou payloads pessoais em logs.

## 2. Formato do token e do link

- Gerar 32 bytes criptograficamente aleatórios (256 bits) no runtime da Edge Function.
- Codificar em base64url sem padding para transporte.
- Calcular SHA-256 do token bruto e persistir somente os 64 caracteres hexadecimais em `token_hash`.
- Comparar hashes em tempo constante quando a comparação ocorrer na aplicação.
- Não usar UUID, número sequencial, ID de evento ou e-mail como token.
- O link deve apontar para a rota pública de ativação do portal; não deve apontar para o painel administrativo.
- Preferir transportar o token no fragmento da URL (`#...`) para que ele não seja enviado automaticamente em requisições HTTP e cabeçalhos Referer. A aplicação deve removê-lo do endereço assim que capturá-lo.
- O frontend deve manter o token apenas durante o fluxo de ativação, em memória ou armazenamento temporário de sessão estritamente necessário, e apagá-lo após sucesso, erro definitivo ou cancelamento. Nunca registrar o token no console/analytics.
- Prazo de validade configurável e limitado no servidor. O valor padrão comercial ainda precisa ser definido antes da implementação; não aceitar validade enviada livremente pelo navegador.

## 3. Edge Function: create-client-portal-invite

### Autenticação e autorização

1. Aceitar somente POST e OPTIONS; rejeitar outros métodos.
2. Validar Origin contra a origem permitida, com CORS restrito.
3. Exigir JWT Bearer e validar a sessão com `auth.getUser(token)`; não confiar em claims de `user_metadata`.
4. Confirmar que o usuário está ativo e possui membership no tenant do evento.
5. Verificar membership no tenant do evento e permitir somente os papéis `owner`, `admin` e `operator`, coerentes com as políticas atuais de escrita da equipe. O papel `viewer` não pode emitir nem revogar convites. Não aceitar `tenant_id`, `created_by` ou papel fornecido pelo cliente.
6. Consultar o evento no servidor e confirmar que está ligado a um cliente com e-mail cadastrado. Nesta primeira versão, exigir correspondência exata com `public.clients.email` após normalização. Não aceitar e-mail alternativo até existir campo/registro de aprovação auditável; isso evita uma autorização informal impossível de verificar depois.
7. Aplicar rate limit por usuário e por evento. Falha do mecanismo de rate limit deve bloquear a emissão.

### Entrada permitida

```json
{
  "event_id": "UUID",
  "recipient_email": "cliente@example.com"
}
```

- Rejeitar propriedades inesperadas, corpo excessivo, e-mail inválido e strings fora do tamanho permitido.
- Não aceitar tenant_id, client_id, token, token_hash, created_by, expires_at ou role como parâmetros de autoridade.
- `event_id` serve apenas como seletor; a função deriva tenant e client do registro verificado.

### Operação atômica

- Gerar token aleatório e hash.
- Inserir em `private.client_portal_invites` com tenant/client/event derivados do banco, e-mail normalizado, hash, expiração calculada no servidor e usuário autenticado como criador.
- Não sobrescrever convite anterior. Se houver convite pendente, revogá-lo explicitamente na mesma transação antes de criar o novo, ou recusar e exigir ação explícita de reemissão. A política final deve ser única e testada.
- Não devolver o hash nem dados internos da linha.

### Resposta de sucesso

```json
{
  "data": {
    "invite_url": "https://<origem-permitida>/portal/ativar#token=<token-bruto>",
    "expires_at": "timestamp ISO-8601"
  }
}
```

O token bruto é retornado uma única vez. A equipe copia e compartilha manualmente pelo canal que já utiliza; não há envio automático de WhatsApp ou serviço pago.

### Erros

- 400: corpo ou formato inválido.
- 401: sessão ausente, inválida ou expirada.
- 403: usuário sem permissão, origem não permitida ou e-mail não confirmado quando exigido pela política.
- 404: evento não disponível para aquele usuário (resposta genérica, sem confirmar existência externa).
- 409: convite pendente ou acesso já existente exige tratamento explícito.
- 413: corpo acima do limite.
- 429: excesso de tentativas, com Retry-After quando aplicável.
- 503: dependência de segurança indisponível; falhar fechado.

## 4. Edge Function: accept-client-portal-invite

### Autenticação

1. Aceitar somente POST e OPTIONS, com CORS restrito.
2. Exigir JWT Bearer e validar o usuário com `auth.getUser(token)`.
3. Exigir e-mail confirmado antes de conceder acesso.
4. Normalizar o e-mail verificado pelo Supabase Auth e comparar com `email_normalized` do convite. Não aceitar e-mail fornecido no corpo como identidade.
5. Nunca aceitar `user_id`, tenant, client ou event do navegador.

### Entrada permitida

```json
{
  "token": "<token-bruto>"
}
```

Rejeitar token ausente, tamanho inesperado, formato inválido, corpo excessivo e propriedades extras.

### Consumo atômico e proteção contra replay

A validação e o consumo devem ocorrer em uma única transação no banco. A implementação deve respeitar o fato de que o schema `private` não é exposto automaticamente pelo Data API: não chamar `private.*` diretamente por `supabase.rpc()` sem expor o schema. Preferir uma função interna em `private` e um wrapper mínimo no schema `public`, com `EXECUTE` revogado de `PUBLIC`, `anon` e `authenticated`, concedido somente a `service_role`; o wrapper não pode retornar dados sensíveis além do resultado mínimo. Fixar `search_path = ''`, qualificar todos os objetos e testar os privilégios efetivos. Alternativamente, usar conexão Postgres server-side já existente e segura, sem expor credenciais. A operação executa os passos abaixo em uma única transação:

1. Calcular SHA-256 do token recebido.
2. Localizar o convite pelo hash e bloquear a linha com `FOR UPDATE`.
3. Confirmar que não está expirado, revogado ou consumido.
4. Confirmar que o usuário Auth está confirmado e o e-mail normalizado coincide.
5. Revalidar o vínculo tenant/client/event do convite com o evento atual.
6. Criar `private.client_event_access` com os IDs derivados do convite e o usuário Auth validado.
7. Marcar `used_at` no mesmo commit.
8. Em caso de falha em qualquer etapa, não criar autorização nem consumir parcialmente o convite.

A restrição composta já existente entre convite e autorização deve continuar garantindo que a associação use exatamente o mesmo tenant, cliente e evento. A unicidade por evento/usuário impede duplicidade.

### Idempotência

- Repetição da mesma requisição após sucesso não pode criar outra associação.
- Se a mesma conta já possui acesso ativo ao mesmo evento, responder com sucesso idempotente sem criar nova linha.
- Se o convite estiver consumido por outra conta, expirado ou revogado, recusar com mensagem genérica.
- Não permitir que um convite consumido seja reaproveitado para outro usuário, mesmo que o token seja conhecido.

### Resposta de sucesso

```json
{
  "data": {
    "status": "active",
    "next": "/portal/evento"
  }
}
```

Não retornar IDs internos, token_hash, tenant_id, client_id, created_by, notas, pedidos ou dados financeiros.

## 5. Revogação e reemissão

- Revogação deve ser ação autenticada de membro `owner`, `admin` ou `operator`, com permissão validada no servidor; `viewer` não pode revogar.
- A operação marca `revoked_at` no convite pendente e `revoked_at` na autorização ativa correspondente, dentro de transação.
- Cada endpoint do portal verifica a autorização ativa em tempo real; não confiar em estado salvo no frontend nem apenas em claims JWT.
- Revogar deve bloquear a próxima requisição, mesmo que o cliente mantenha sessão Auth válida.
- Reemissão gera novo token e novo hash; token anterior fica inutilizável.
- Registrar auditoria mínima (ator, evento, ação, horário e resultado), sem token bruto nem conteúdo pessoal desnecessário.

## 6. Contrato das respostas do portal após ativação

As Edge Functions de leitura e manutenção de convidados devem usar listas positivas de campos, nunca serializar linhas completas das tabelas `events` ou `guests`.

Antes de definir o DTO final, inspecionar o schema real e separar campos operacionais de campos internos. Em qualquer caso:
- Derivar evento autorizado da associação ativa do usuário; não aceitar event_id arbitrário como autorização.
- Restringir cada consulta ao único evento autorizado.
- Não expor notas internas, dados de equipe, tenant, memberships, pedidos, pagamentos, custos, logs, tokens ou auditoria.
- Cliente pode manter cadastro de convidados dentro do escopo autorizado e consultar status/resumo de RSVP.
- Cliente não pode alterar resposta de RSVP, limite contratual, registro de envio, evento, cliente ou dados financeiros.
- O limite de envios permanece bloqueado até aprovação das regras comerciais e implementação do snapshot/ledger descritos em `INVITATION_SEND_ENTITLEMENT_SPEC.md`.

## 7. Matriz mínima de testes HTTP + banco

| Caso | Resultado esperado |
|---|---|
| Sem JWT ou JWT inválido | 401; nenhuma gravação |
| Usuário sem membership/permissão de equipe emite convite | 403; nenhuma gravação |
| Equipe tenta emitir para evento de outro tenant | 404/403 genérico; nenhuma gravação |
| Origem não permitida | 403; nenhuma gravação |
| Rate limit indisponível | 503; falha fechada |
| Token válido + usuário com e-mail confirmado correspondente | uma autorização para um evento |
| E-mail Auth diferente do convite | recusado; convite permanece não consumido |
| E-mail Auth não confirmado | recusado; convite permanece não consumido |
| Token adulterado, expirado ou revogado | recusado; nenhuma autorização |
| Mesmo token aceito simultaneamente por duas contas | no máximo uma conta recebe autorização |
| Repetição pelo mesmo usuário após sucesso | idempotente; uma única associação |
| Token já consumido por outra conta | recusado |
| Reemissão | token anterior inválido; novo token único |
| Revogação | chamadas seguintes do cliente são negadas |
| Resposta do endpoint | não contém token_hash, IDs internos nem campos privados |
| Cliente tenta enviar tenant_id/user_id/client_id no corpo | propriedade rejeitada ou ignorada sem afetar autorização |

Testes devem usar duas empresas, dois clientes e pelo menos dois eventos por empresa. Incluir chamadas concorrentes reais para a aceitação e verificar o estado final no banco.

## 8. Bloqueios e ordem de implementação

1. Confirmar matriz de papéis da equipe e política de e-mail alternativo.
2. Definir prazo de validade e política de reemissão.
3. Implementar RPC transacional privada para consumo do convite.
4. Implementar as duas Edge Functions e testes unitários/HTTP locais.
5. Adicionar revogação e auditoria.
6. Só então criar a interface interna para gerar/copiar link.
7. Integrar o cadastro/entrada do cliente após confirmação de e-mail.
8. Testar o ciclo completo local/CI antes de qualquer link real.

**Ainda não fazer:** criar endpoint ativo, liberar link de cadastro, permitir acesso direto às tabelas públicas, implementar contagem de envios sem regra contratual, conectar Supabase remoto, pagar serviços, mesclar PR ou publicar.
