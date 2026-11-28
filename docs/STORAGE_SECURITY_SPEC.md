# Especificação de segurança do Storage

**Estado:** desenho de segurança; nenhum bucket ou policy de Storage foi criado. Não habilitar uploads até a validação local e a implementação destas regras.

## Objetivo

Armazenar arquivos de eventos sem tornar públicos os objetos privados e sem permitir que usuários de uma empresa leiam, sobrescrevam ou apaguem arquivos de outra.

## Buckets e visibilidade

- Bucket privado inicial: `event-media`.
- Não habilitar acesso público ao bucket.
- Limite de tamanho e MIME types permitidos devem ser configurados explicitamente no bucket e validados também no servidor.
- Arquivos destinados à página pública do convite não devem ser servidos diretamente do bucket privado. Criar uma derivação pública controlada somente depois de definir publicação, autorização, expiração e cache.
- Não armazenar executáveis, arquivos HTML/SVG ativos ou formatos não necessários ao produto.

## Convenção de caminho

Usar caminho gerado no servidor, sem nome de arquivo fornecido livremente pelo usuário:

`<tenant_uuid>/<event_uuid>/<asset_uuid>/<random_filename.ext>`

Cada upload deve ter um registro `media_assets` criado antes do objeto, com `tenant_id`, `event_id`, `storage_bucket='event-media'` e `storage_path` idêntico ao caminho final. O servidor gera UUIDs e nome aleatório; não confiar em caminho, tenant, evento ou bucket enviados pelo navegador.

## Autorização

- Leitura autenticada: membro do tenant associado ao registro de mídia, conforme política de produto aprovada.
- Upload, substituição e exclusão: owner/admin/operator do tenant; viewer não envia nem remove arquivos.
- O vínculo entre objeto e registro `media_assets` deve ser obrigatório para leitura e escrita.
- A policy de `storage.objects` deve conferir bucket, caminho completo e membership. A autorização não pode depender apenas do primeiro segmento do caminho.
- RLS da tabela `media_assets` não protege automaticamente `storage.objects`; ambas as camadas precisam de policies.
- Não criar policy `anon` no bucket privado.

## Fluxo seguro de upload

1. Usuário autenticado seleciona um evento que já pode administrar.
2. Backend valida JWT, membership, papel, evento, tamanho, MIME type e limites do tenant.
3. Backend gera asset UUID e caminho final; grava o registro `media_assets` em transação/fluxo controlado.
4. Cliente recebe autorização temporária para enviar somente ao caminho exato, ou backend recebe o arquivo por fluxo controlado.
5. Após upload, backend verifica existência, tamanho e tipo real do arquivo; falha remove objeto e registro pendente.
6. Registrar resultado mínimo na auditoria, sem gravar conteúdo, token ou URL assinada.

## Exclusão e substituição

- Não sobrescrever objetos existentes; cada versão recebe novo asset UUID.
- Para excluir, apagar primeiro o objeto do Storage usando fluxo server-side autorizado e, após confirmação, remover o registro `media_assets`.
- Se a exclusão do objeto falhar, manter o registro e sinalizar pendência; não deixar referência falsa de sucesso.
- Limpeza de arquivos órfãos deve ser uma rotina server-side revisada, com relatório antes de apagar.

## Publicação e links

- Não usar URL assinada de longa duração como substituto de política de publicação.
- Links assinados devem ter validade curta, escopo de objeto único e ser emitidos somente após verificar estado do convite/evento.
- Despublicar convite deve interromper a emissão de novos links públicos; definir política de cache e revogação antes de liberar.
- Não expor endereço de Storage privado, caminho interno, UUID de tenant ou metadados privados em páginas públicas sem necessidade.

## Testes de aceite

- Usuário A não lista, lê, baixa, substitui ou apaga objeto do tenant B.
- Viewer não faz upload, substituição ou exclusão.
- Operator do tenant A não consegue gravar objeto com caminho de tenant B.
- Objeto sem registro correspondente em `media_assets` não é legível nem gravável.
- Registro `media_assets` não autoriza objeto com bucket/caminho diferente.
- Caminho malformado não causa erro de conversão nem bypass de policy.
- Bucket privado não oferece leitura anônima.
- MIME type e tamanho são validados no servidor e no bucket.
- Falha de upload/exclusão não deixa estado inconsistente silencioso.
- URL pública/assinada só é emitida após validar convite publicado e autorização do recurso.

## Gate

Storage permanece desabilitado no MVP até existir projeto local de validação, policies executadas, testes cross-tenant e fluxo de upload/exclusão comprovados. Esta especificação não cria bucket nem habilita qualquer acesso.