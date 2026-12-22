const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

const html = fs.readFileSync('prototipos/central-projetos/index.html', 'utf8');
const scriptStart = html.indexOf('<script>');
const scriptEnd = html.indexOf('</script>', scriptStart);
const embeddedScript = scriptStart >= 0 && scriptEnd > scriptStart
  ? html.slice(scriptStart + '<script>'.length, scriptEnd)
  : '';

test('protótipo existe e declara português do Brasil', () => {
  assert.ok(html.includes('<html lang="pt-BR">'));
  assert.ok(html.includes('CELEBRAH · Central de Projetos'));
});

test('demonstração identifica dados fictícios e recursos não habilitados', () => {
  assert.ok(html.includes('DEMONSTRAÇÃO — DADOS FICTÍCIOS'));
  assert.ok(html.includes('Uploads, mensagens e integrações estão desativados'));
  assert.ok(html.includes('disabled title="Cadastro será habilitado após autenticação e backend"'));
});

test('não oferece upload, formulário ou persistência local', () => {
  assert.ok(!html.includes('type="file"'));
  assert.ok(!html.includes('<form'));
  for (const forbidden of ['localStorage', 'sessionStorage', 'indexedDB', 'XMLHttpRequest', 'WebSocket']) {
    assert.ok(!html.includes(forbidden), 'recurso não permitido encontrado: ' + forbidden);
  }
  assert.ok(!/\bfetch\s*\(/i.test(html));
});

test('usa somente registros demonstrativos identificados', () => {
  for (const id of ['demo-001', 'demo-002', 'demo-003']) assert.ok(html.includes(id), 'fixture ausente: ' + id);
  assert.ok(html.includes('Cliente demonstração A'));
  assert.ok(html.includes('Cliente demonstração B'));
  assert.ok(html.includes('Cliente demonstração C'));
});

test('controles de busca, filtros, ordenação e detalhe estão presentes', () => {
  for (const token of ['id="search"', 'id="sort"', 'data-filter="work"', 'data-filter="review"', 'data-filter="done"', 'id="detail"', 'aria-live="polite"']) {
    assert.ok(html.includes(token), 'controle ausente: ' + token);
  }
});

test('JavaScript embutido tem sintaxe válida', () => {
  assert.ok(embeddedScript.length > 0, 'bloco script não encontrado');
  assert.doesNotThrow(() => new vm.Script(embeddedScript));
});
