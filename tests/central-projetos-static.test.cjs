const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

const html = fs.readFileSync('prototipos/central-projetos/index.html', 'utf8');
const scriptMatch = html.match(/<script>([\\s\\S]*?)<\\/script>/i);

test('protótipo existe e declara português do Brasil', () => {
  assert.match(html, /<html lang="pt-BR">/);
  assert.match(html, /CELEBRAH · Central de Projetos/);
});

test('demonstração identifica dados fictícios e recursos não habilitados', () => {
  assert.match(html, /DEMONSTRAÇÃO — DADOS FICTÍCIOS/);
  assert.match(html, /Uploads, mensagens e integrações estão desativados/);
  assert.match(html, /disabled title="Cadastro será habilitado após autenticação e backend"/);
});

test('não oferece upload, formulário ou persistência local', () => {
  assert.doesNotMatch(html, /<input[^>]+type=["']file["']/i);
  assert.doesNotMatch(html, /<form\\b/i);
  assert.doesNotMatch(html, /localStorage|sessionStorage|indexedDB|fetch\\s*\\(|XMLHttpRequest|WebSocket/i);
});

test('usa somente registros demonstrativos identificados', () => {
  for (const id of ['demo-001', 'demo-002', 'demo-003']) assert.ok(html.includes(id), 'fixture ausente: ' + id);
  assert.match(html, /Cliente demonstração A/);
  assert.match(html, /Cliente demonstração B/);
  assert.match(html, /Cliente demonstração C/);
});

test('controles de busca, filtros, ordenação e detalhe estão presentes', () => {
  assert.match(html, /id="search"/);
  assert.match(html, /id="sort"/);
  assert.match(html, /data-filter="work"/);
  assert.match(html, /data-filter="review"/);
  assert.match(html, /data-filter="done"/);
  assert.match(html, /id="detail"/);
  assert.match(html, /aria-live="polite"/);
});

test('JavaScript embutido tem sintaxe válida', () => {
  assert.ok(scriptMatch, 'bloco script não encontrado');
  assert.doesNotThrow(() => new vm.Script(scriptMatch[1]));
});
