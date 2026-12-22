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


test('interações do protótipo funcionam com DOM simulado', () => {
  class FakeElement {
    constructor(tag = 'div') {
      this.tagName = tag.toUpperCase();
      this.children = [];
      this.listeners = {};
      this.attributes = {};
      this.dataset = {};
      this.value = '';
      this.className = '';
      this._text = '';
      this._html = '';
      this.classList = {
        add: name => { if (!this.className.split(/\\s+/).includes(name)) this.className = (this.className + ' ' + name).trim(); },
        remove: name => { this.className = this.className.split(/\\s+/).filter(x => x !== name).join(' '); }
      };
    }
    set innerHTML(value) { this._html = value; this.children = []; }
    get innerHTML() { return this._html; }
    set textContent(value) { this._text = String(value); this.children = []; }
    get textContent() { return this._text + this.children.map(child => child.textContent).join(''); }
    append(...items) { this.children.push(...items); }
    addEventListener(type, callback) { (this.listeners[type] ||= []).push(callback); }
    dispatch(type) { for (const callback of this.listeners[type] || []) callback({ target: this }); }
    setAttribute(name, value) { this.attributes[name] = String(value); }
    scrollIntoView() {}
  }

  const ids = ['project-list', 'search', 'sort', 'detail', 'detail-title', 'detail-sub',
    'deliverables', 'detail-fields', 'close-detail'];
  const elements = Object.fromEntries(ids.map(id => [id, new FakeElement()]));
  const filterButtons = ['all', 'work', 'review', 'done'].map(value => {
    const button = new FakeElement('button');
    button.dataset.filter = value;
    return button;
  });
  const document = {
    getElementById: id => elements[id],
    createElement: tag => new FakeElement(tag),
    querySelectorAll: selector => selector === '[data-filter]' ? filterButtons : []
  };

  vm.runInNewContext(embeddedScript, { document, Intl, Date });
  const list = elements['project-list'];
  assert.equal(list.children.length, 3, 'a lista inicial deve mostrar os três projetos fictícios');

  elements.search.value = 'Jardim';
  elements.search.dispatch('input');
  assert.equal(list.children.length, 1, 'a busca deve filtrar pelo nome do projeto');

  elements.search.value = '';
  filterButtons.find(button => button.dataset.filter === 'review').dispatch('click');
  assert.equal(list.children.length, 1, 'o filtro deve exibir somente projetos em revisão');
  assert.match(list.children[0].textContent, /Casamento Luz & Afeto/);

  filterButtons.find(button => button.dataset.filter === 'all').dispatch('click');
  elements.sort.value = 'name';
  elements.sort.dispatch('change');
  assert.match(list.children[0].textContent, /Aniversário Jardim Encantado/,
    'a ordenação por nome deve reorganizar os projetos');

  const openButton = list.children[0].children[4];
  openButton.dispatch('click');
  assert.equal(elements['detail'].className, 'visible');
  assert.equal(elements['detail-title'].textContent, 'Aniversário Jardim Encantado');
  assert.equal(elements['deliverables'].children.length, 3);

  elements['close-detail'].dispatch('click');
  assert.equal(elements['detail'].className, '', 'o botão fechar deve ocultar os detalhes');
});
