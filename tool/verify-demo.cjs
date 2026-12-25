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
    await page.goto(pathToFileURL(resolve('docs/index.html')).href + '?lang=en');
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
    if (!await page.locator('#sourceDialog').isVisible()) {
      await page.locator('#viewSource').click();
    }
    assert.equal(await page.locator('#code').inputValue(), code);
    await page.locator('#closeDialog').click();
    const checkWidth = async () => {
      assert.ok(await page.evaluate(() => {
        const frame = document.querySelector('#frame .panel');
        return document.documentElement.scrollWidth <= window.innerWidth &&
          frame.scrollWidth <= frame.clientWidth;
      }), 'ページと投票欄が画面幅に収まる');
    };
    const layout = async value => {
      await page.locator(`#layout [data-value="${value}"]`).click();
      await checkWidth();
    };
    const source = () => page.locator('#code').inputValue();
    await checkWidth();
    await page.getByRole('checkbox', {name:'Require Sam'}).check();
    await layout('cards');
    assert.equal(await page.locator('.candidate').count(), 3);
    await page.locator('#vote-Lia-0-1').click();
    assert.match(await page.locator('#best').innerText(), /Fri/);
    await layout('calendar');
    assert.equal(await page.locator('.candidate').count(), 1);
    assert.equal(await page.locator('#vote-Lia-0-1').getAttribute('aria-pressed'), 'true');
    await page.locator('#day-9').click();
    await page.locator('#guest').selectOption('Sam');
    assert.ok(await page.locator('#require-Sam').isChecked());
    await page.locator('#vote-Sam-1-1').click();
    assert.equal(await page.locator('#vote-Sam-1-1').getAttribute('aria-pressed'), 'false');
    assert.match(await source(), /PollLayout.calendar/);
    await page.getByRole('button', {name:'Violet'}).click();
    await page.getByRole('button', {name:'Icons'}).click();
    await page.getByLabel('Yes label').fill('<b>$yes');
    await layout('timeline');
    assert.equal(await page.locator('.stop').count(), 3);
    assert.equal(await page.locator('.choices .icons').count(), 9);
    assert.equal(await page.locator('.counts b').count(), 0);
    const custom = await source();
    assert.ok(custom.includes('builder: (context, entries)'));
    assert.ok(custom.includes('voteBuilder:'));
    assert.ok(custom.includes('Color(0xff6745a5)'));
    assert.ok(custom.includes('"<b>\\$yes"'));
    assert.ok(custom.includes("voterId: 'Sam'"));
    assert.ok(custom.includes("Guest('Sam', 'Sam', essential: true)"));
    await layout('table');
    assert.match(await page.locator('#vote-Sam-1-cycle').getAttribute('aria-label'), /No reply/);
    await page.setViewportSize({width: 1280, height: 850});
    await page.getByRole('button', {name:'Reset'}).click();
    await page.screenshot({path: 'group-date-poll-demo.png', fullPage:true});

    await page.goto(pathToFileURL(resolve('docs/index.html')).href + '?lang=ja');
    await page.getByRole('button', {name:'スマホ表示'}).click();
    assert.equal(await page.locator('#frame').evaluate(node => node.clientWidth), 375);
    for (const value of ['table','cards','calendar','timeline','custom']) {
      await layout(value);
    }
    // Keep the current ticket in view when a vote is cleared after scrolling.
    assert.equal(await page.locator('.ticket').count(), 3);
    await page.locator('#next').click();
    await page.locator('#vote-Lia-1-1').click();
    assert.ok(await page.locator('#tickets').evaluate(row => row.scrollLeft > 0));
    assert.equal(await page.locator('.ticket').nth(1).locator('.faces span').count(), 2);
    await page.locator('#prev').click();
    await page.getByRole('button', {name:'○ △ ×'}).click();
    assert.match(await source(), /style: 'symbols'/);
    assert.match(await source(), /Widget dinnerTickets/);
    assert.match(await source(), /entry.onChanged/);
    assert.ok(!(await source()).includes('voteBuilder:'));
    await layout('timeline');
    assert.match(await source(), /Vote.yes: '○'/);
    await page.locator('#vote-Lia-0-1').click();
    assert.match(await page.locator('#best').innerText(), /1月8日/);
    const before = await source();
    await page.getByRole('button', {name:'スマホ表示'}).click();
    assert.equal(await source(), before);
    await page.setViewportSize({width: 320, height: 740});
    for (const value of ['table','cards','calendar','timeline','custom']) {
      await layout(value);
    }
    await page.goto(pathToFileURL(resolve('docs/index.html')).href + '?lang=en&layout=custom');
    await page.locator('.ticket').first().waitFor();
    await checkWidth();
    assert.deepEqual(errors, []);
  } finally {
    await browser.close();
  }
}

main().catch(error => { console.error(error); process.exitCode = 1; });
