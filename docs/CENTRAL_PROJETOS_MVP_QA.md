# QA do protótipo — Central de Projetos

**Estado:** protótipo demonstrativo implementado; validação estática automatizada adicionada. Não é aplicação conectada nem está liberado para operação com clientes.

## Escopo desta etapa

Arquivo de interface: `prototipos/central-projetos/index.html`.

- Lista projetos fictícios por evento.
- Busca por nome do projeto, cliente demonstrativo, pacote e tema.
- Filtros por todos, em produção, em revisão e entregues.
- Ordenação por data ou nome.
- Detalhe demonstrativo com entregáveis, responsável, prazo e pendência.
- Layout responsivo e controles com rótulos acessíveis.
- Dados ficam em memória no navegador e são recriados ao atualizar a página.

## Limites intencionais

- Não há autenticação, autorização, backend, banco ou conexão Supabase.
- Não há upload, download, armazenamento local, envio de WhatsApp/e-mail ou integração externa.
- Não há cadastro real de cliente/projeto.
- O botão “Novo projeto” permanece desabilitado.
- Nenhum dado pessoal real deve ser usado nos exemplos.
- Não habilitar materiais reais até implementar e testar Auth, RLS, Storage privado, autorização por evento, política de retenção e trilha de auditoria.

## Validação automatizada

Workflow: `.github/workflows/central-projetos-prototype.yml`.

Comando executado no CI:

```bash
node --test tests/central-projetos-static.test.cjs
```

A suíte verifica:
1. Documento HTML e idioma pt-BR.
2. Aviso explícito de demonstração e dados fictícios.
3. Ausência de campo de upload, formulário, persistência local e chamadas de rede.
4. Presença de três fixtures identificadas como demonstração.
5. Presença dos controles de busca, filtro, ordenação e detalhe.
6. Sintaxe válida do JavaScript embutido.

**Limite:** testes estáticos não substituem testes em navegador, acessibilidade assistiva, testes funcionais completos ou segurança de backend.

## Roteiro manual para homologação visual

- [ ] Abrir o HTML em navegador desktop e celular.
- [ ] Confirmar que o aviso de dados fictícios fica visível.
- [ ] Buscar por “Jardim”, por “demonstração B” e por termo sem resultado.
- [ ] Alternar todos os filtros de situação.
- [ ] Ordenar por data e por nome.
- [ ] Abrir e fechar os detalhes dos três projetos.
- [ ] Conferir que o botão “Novo projeto” não pode ser acionado.
- [ ] Atualizar a página e confirmar que os dados voltam ao conjunto fictício original.
- [ ] Conferir ausência de requisições de rede e de dados persistidos no navegador.

## Próxima etapa técnica

Depois da homologação visual, implementar a primeira versão com dados sintéticos conectada ao backend somente após o desenho de autenticação e autorização por tenant/evento estar aprovado. Uploads permanecem fora do escopo até Storage privado e suas policies/testes estarem concluídos.
