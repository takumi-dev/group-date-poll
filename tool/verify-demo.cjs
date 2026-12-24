// Smoke-test the generated, standalone page in CI.
const { chromium } = require('playwright-core');
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const { pathToFileURL } = require('node:url');
const { resolve } = require('node:path');

async function main() {
  const browser = await chromium.launch({ channel: 'chrome', headless: true });
  try {
    const page = await browser.newPage({ viewport: {width: 375, height: 812} });
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    await page.goto(pathToFileURL(resolve('docs/index.html')).href);
    await page.getByText('Sat, Jan 9 · 19:00', {exact:true}).waitFor();
    const vote = page.getByRole('button', {name:/Lia, Fri/});
    await vote.click();
    await vote.click();
    await page.getByText('Fri, Jan 8 · 18:00', {exact:true}).waitFor();
    await page.getByRole('button', {name:/Reset/}).click();
    await page.getByText('Sat, Jan 9 · 19:00', {exact:true}).waitFor();
    const code = await page.locator('#code').inputValue();
    assert.ok(code.includes('GroupDatePoll('));
    await page.getByRole('button', {name: 'Copy code'}).click();
    await page.locator('#copyStatus').filter({hasText:/Copied|selected/}).waitFor();
    if (await page.locator('.dx details[open]').count()) {
      await page.locator('.dx summary').click();
    }
    assert.deepEqual(errors, []);
    assert.ok(await page.evaluate(() =>
      document.documentElement.scrollWidth <= window.innerWidth));
    await page.setViewportSize({width: 1280, height: 850});
    await page.screenshot({path: 'group-date-poll-demo.png', fullPage:true});
  } finally {
    await browser.close();
  }
}

main().catch(error => { console.error(error); process.exitCode = 1; });
