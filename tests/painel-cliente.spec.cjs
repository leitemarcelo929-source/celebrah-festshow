const { test, expect } = require('@playwright/test');

test.beforeEach(async ({ page }, testInfo) => {
  page.on('pageerror', error => console.log('BROWSER_PAGE_ERROR:', error.stack || error.message));
  page.on('console', message => { if (message.type() === 'error') console.log('BROWSER_CONSOLE_ERROR:', message.text()); });
  page.on('dialog', dialog => dialog.accept());
  // Cada teste começa com dados isolados; o caso de cota cheia recebe uma fixture própria.
  if (testInfo.title === 'cota esgotada impede novo envio, mas mantém o rascunho' || testInfo.title === 'tranche inicial de 20 esgotada bloqueia compartilhamento e preserva rascunho') {
    const fixtureSize = testInfo.title === 'tranche inicial de 20 esgotada bloqueia compartilhamento e preserva rascunho' ? 20 : 120;
    const releasedQuota = fixtureSize;
    const fullQuota = Array.from({ length: fixtureSize }, (_, i) => ({
      id: i + 1,
      name: 'Convidado fictício ' + (i + 1),
      phone: '',
      count: 1,
      rsvp: 'pending',
      delivery: 'sent'
    }));
    await page.addInitScript(({ data, released }) => { window.CELEBRAH_DEMO_RELEASED_QUOTA = released; localStorage.setItem('celebrah_painel_cliente_demo_v1', JSON.stringify(data)); }, { data: fullQuota, released: releasedQuota });
  } else {
    await page.addInitScript(() => { window.CELEBRAH_DEMO_RELEASED_QUOTA = 20; localStorage.removeItem('celebrah_painel_cliente_demo_v1'); });
  }
  await page.goto('/prototipos/painel-cliente/');
});

test('explica a liberação faseada e diferencia saldo bloqueado', async ({ page }) => {
  await expect(page.locator('#releasedQuota')).toHaveText('20');
  await expect(page.locator('#releasedUsed')).toHaveText('3');
  await expect(page.locator('#availableNow')).toHaveText('17');
  await expect(page.locator('#blockedQuota')).toHaveText('100');
});

test('aplica o tema do evento sem alterar a estrutura reutilizável do painel', async ({ page }) => {
  await expect(page.locator('#themeLabel')).toHaveText('TEMA DO EVENTO · MINECRAFT');
  await expect(page.locator('h1')).toContainText('Seu evento, organizado em um só lugar.');
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'minecraft');
});

test('mostra a cota contando somente convites enviados', async ({ page }) => {
  await expect(page.locator('#quota')).toHaveText('120');
  await expect(page.locator('#used')).toHaveText('3');
  await expect(page.locator('#remaining')).toHaveText('17');
  await expect(page.locator('#people')).toHaveText('9');
  await expect(page.locator('#confirmed')).toHaveText('4');
});

test('rascunho familiar não consome cota; marcar enviado consome um convite', async ({ page }) => {
  await page.getByRole('button', { name: '+ Novo convite' }).click();
  await page.locator('#guestName').fill('Família Teste QA');
  await page.locator('#count').fill('4');
  await page.getByRole('button', { name: 'Salvar convite' }).click();
  await expect(page.locator('#used')).toHaveText('3');
  await expect(page.locator('#people')).toHaveText('13');
  const row = page.locator('tr').filter({ hasText: 'Família Teste QA' });
  await expect(row).toContainText('Rascunho');
  await page.evaluate(() => {
    window.open = () => ({ opener: null });
    window.confirm = () => true;
  });
  await row.getByRole('button', { name: 'Compartilhar' }).click();
  await expect(page.locator('#used')).toHaveText('4');
  await expect(page.locator('#remaining')).toHaveText('16');
  await expect(row).toContainText('Enviado');
});

test('RSVP confirmado conta pessoas do grupo, sem alterar a cota', async ({ page }) => {
  const row = page.locator('tr').filter({ hasText: 'Ana Exemplo' });
  await row.getByRole('button', { name: 'Editar' }).click();
  await page.locator('#rsvp').selectOption('yes');
  await page.getByRole('button', { name: 'Salvar alterações' }).click();
  await expect(page.locator('#confirmed')).toHaveText('5');
  await expect(page.locator('#used')).toHaveText('3');
});

test('convite enviado não pode voltar a rascunho nem ser excluído pelo contratante', async ({ page }) => {
  const row = page.locator('tr').filter({ hasText: 'Família Silva' });
  await expect(row).toContainText('Enviado');
  await expect(row.getByRole('button', { name: 'Voltar a rascunho' })).toHaveCount(0);
  await expect(row.getByRole('button', { name: 'Excluir' })).toHaveCount(0);
  await expect(page.locator('#used')).toHaveText('3');
  await expect(page.locator('#remaining')).toHaveText('17');
});

test('rascunho pode ser excluído sem alterar o consumo da cota', async ({ page }) => {
  const row = page.locator('tr').filter({ hasText: 'Pedro Demonstração' });
  await row.getByRole('button', { name: 'Excluir' }).click();
  await expect(row).toHaveCount(0);
  await expect(page.locator('#used')).toHaveText('3');
  await expect(page.locator('#remaining')).toHaveText('17');
});


test('cota esgotada impede novo envio, mas mantém o rascunho', async ({ page }) => {
  await expect(page.locator('#used')).toHaveText('120');
  await expect(page.locator('#remaining')).toHaveText('0');
  await page.getByRole('button', { name: '+ Novo convite' }).click();
  await page.locator('#guestName').fill('Família Sem Cota');
  await page.locator('#count').fill('3');
  await page.getByRole('button', { name: 'Salvar convite' }).click();

  const row = page.locator('tr').filter({ hasText: 'Família Sem Cota' });
  await row.getByRole('button', { name: 'Compartilhar' }).click();
  await expect(row).toContainText('Rascunho');
  await expect(page.locator('#used')).toHaveText('120');
  await expect(page.locator('#remaining')).toHaveText('0');
});

test('nome informado é exibido como texto, sem executar HTML', async ({ page }) => {
  const payload = '<img src=x onerror=alert(1)>';
  await page.getByRole('button', { name: '+ Novo convite' }).click();
  await page.locator('#guestName').fill(payload);
  await page.getByRole('button', { name: 'Salvar convite' }).click();

  const row = page.locator('tr').filter({ hasText: payload });
  await expect(row).toHaveCount(1);
  await expect(row.locator('img')).toHaveCount(0);
  await expect(page.locator('#used')).toHaveText('3');
});

test('editar convite enviado preserva o estado e o consumo da cota', async ({ page }) => {
  const row = page.locator('tr').filter({ hasText: 'Ana Exemplo' });
  await row.getByRole('button', { name: 'Editar' }).click();
  await page.locator('#guestName').fill('Ana Exemplo Atualizada');
  await page.getByRole('button', { name: 'Salvar alterações' }).click();

  const updated = page.locator('tr').filter({ hasText: 'Ana Exemplo Atualizada' });
  await expect(updated).toContainText('Enviado');
  await expect(updated.getByRole('button', { name: 'Excluir' })).toHaveCount(0);
  await expect(page.locator('#used')).toHaveText('3');
  await expect(page.locator('#remaining')).toHaveText('17');
});

test('RSVP de rascunho não altera os indicadores de convites enviados', async ({ page }) => {
  const row = page.locator('tr').filter({ hasText: 'Pedro Demonstração' });
  await row.getByRole('button', { name: 'Editar' }).click();
  await page.locator('#rsvp').selectOption('yes');
  await page.getByRole('button', { name: 'Salvar alterações' }).click();

  await expect(page.locator('#confirmed')).toHaveText('4');
  await expect(page.locator('#pendingText')).toHaveText('1 convites aguardando resposta');
  await expect(page.locator('#used')).toHaveText('3');
});

test('compartilhamento abre WhatsApp com a mensagem codificada', async ({ page }) => {
  await page.locator('#message').fill('Olá! Convite da CELEBRAH: https://exemplo.invalid/festa');
  await page.evaluate(() => {
    window.__openedShareUrl = null;
    window.open = url => { window.__openedShareUrl = url; return null; };
  });
  await page.getByRole('button', { name: 'Abrir WhatsApp' }).click();

  const opened = await page.evaluate(() => window.__openedShareUrl);
  expect(opened).toContain('https://wa.me/?text=');
  expect(opened).toContain(encodeURIComponent('Olá! Convite da CELEBRAH: https://exemplo.invalid/festa'));
});

test('abrir WhatsApp sem confirmar o compartilhamento mantém o rascunho', async ({ page }) => {
  const row = page.locator('tr').filter({ hasText: 'Pedro Demonstração' });
  await page.evaluate(() => {
    window.open = () => ({ opener: null });
    window.confirm = () => false;
  });
  await row.getByRole('button', { name: 'Compartilhar' }).click();

  await expect(row).toContainText('Rascunho');
  await expect(page.locator('#used')).toHaveText('3');
  await expect(page.locator('#remaining')).toHaveText('17');
});

test('telefone brasileiro é normalizado para link direto do WhatsApp', async ({ page }) => {
  await page.getByRole('button', { name: '+ Novo convite' }).click();
  await page.locator('#guestName').fill('Contato QA');
  await page.locator('#phone').fill('(21) 99999-0002');
  await page.getByRole('button', { name: 'Salvar convite' }).click();

  const row = page.locator('tr').filter({ hasText: 'Contato QA' });
  await page.evaluate(() => {
    window.__openedShareUrl = null;
    window.open = url => { window.__openedShareUrl = url; return { opener: null }; };
    window.confirm = () => false;
  });
  await row.getByRole('button', { name: 'Compartilhar' }).click();

  const opened = await page.evaluate(() => window.__openedShareUrl);
  expect(opened).toContain('https://wa.me/5521999990002?text=');
  await expect(row).toContainText('Rascunho');
  await expect(page.locator('#used')).toHaveText('3');
});


test('tranche inicial de 20 esgotada bloqueia compartilhamento e preserva rascunho', async ({ page }) => {
  await expect(page.locator('#quota')).toHaveText('120');
  await expect(page.locator('#used')).toHaveText('20');
  await expect(page.locator('#remaining')).toHaveText('0');
  await page.getByRole('button', { name: '+ Novo convite' }).click();
  await page.locator('#guestName').fill('Família Aguardando Saldo');
  await page.locator('#count').fill('2');
  await page.getByRole('button', { name: 'Salvar convite' }).click();

  const row = page.locator('tr').filter({ hasText: 'Família Aguardando Saldo' });
  await row.getByRole('button', { name: 'Compartilhar' }).click();
  await expect(row).toContainText('Rascunho');
  await expect(page.locator('#used')).toHaveText('20');
  await expect(page.locator('#remaining')).toHaveText('0');
  await expect(page.locator('#quotaGate')).toContainText('aguardam a confirmação do saldo');
});

test('discrimina 100 contratados, 20 de brinde único e adicionais sem novo brinde', async ({ page }) => {
  await expect(page.locator('#baseContracted')).toHaveText('100');
  await expect(page.locator('#welcomeGift')).toHaveText('+20');
  await expect(page.locator('#additionalBought')).toHaveText('0');
  await expect(page.locator('#eventTotal')).toHaveText('120');
  await expect(page.locator('#quotaTitle')).toContainText('Minha cota de convites');
  await expect(page.locator('#quotaGate')).toContainText('20 convites de brinde liberados');
  await expect(page.locator('.quota-breakdown')).toContainText('uma única vez na contratação inicial');
  await expect(page.locator('.quota-breakdown')).toContainText('Adicionais padrão: +30, +50 ou +100 convites');
  await expect(page.locator('.quota-breakdown')).toContainText('negociar um valor justo');
  await expect(page.locator('.quota-breakdown')).toContainText('brinde de 20 não é concedido novamente');
});
