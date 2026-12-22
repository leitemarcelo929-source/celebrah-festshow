const { test, expect } = require('@playwright/test');

test.beforeEach(async ({ page }) => {
  page.on('pageerror', error => console.log('BROWSER_PAGE_ERROR:', error.stack || error.message));
  page.on('console', message => { if (message.type() === 'error') console.log('BROWSER_CONSOLE_ERROR:', message.text()); });
  page.on('dialog', dialog => dialog.accept());
  // Cada teste começa com o conjunto de demonstração; dados de uma execução anterior não podem contaminar a próxima.
  await page.addInitScript(() => localStorage.removeItem('celebrah_painel_cliente_demo_v1'));
  await page.goto('/prototipos/painel-cliente/');
});

test('mostra a cota contando somente convites enviados', async ({ page }) => {
  await expect(page.locator('#quota')).toHaveText('120');
  await expect(page.locator('#used')).toHaveText('3');
  await expect(page.locator('#remaining')).toHaveText('117');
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
  await row.getByRole('button', { name: 'Marcar enviado' }).click();
  await expect(page.locator('#used')).toHaveText('4');
  await expect(page.locator('#remaining')).toHaveText('116');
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
  await expect(page.locator('#remaining')).toHaveText('117');
});

test('rascunho pode ser excluído sem alterar o consumo da cota', async ({ page }) => {
  const row = page.locator('tr').filter({ hasText: 'Pedro Demonstração' });
  await row.getByRole('button', { name: 'Excluir' }).click();
  await expect(row).toHaveCount(0);
  await expect(page.locator('#used')).toHaveText('3');
  await expect(page.locator('#remaining')).toHaveText('117');
});
