// Tests the version for browsers in Chromium: the rules (tests/run_tests.gd), start, playing offline,
// updates, sound, keyboard and two windows at once. Run after "tools/build_web.sh" and "tools/build_web.sh tests":
//   node tools/test_web.cjs
// Needs Node and Playwright (npm install playwright-core). CHROME: path of the browser, if
// Playwright did not install one itself. Writes dist/web*.png.
const { createHash } = require('crypto');
const { readFileSync, existsSync } = require('fs');
const { createServer } = require('http');
const { extname, join } = require('path');
const { chromium } = (() => {
  try { return require('playwright'); } catch { return require('playwright-core'); }
})();

const DIST = join(__dirname, '..', 'dist');
const PLACE = '/christbaumkugeln/spielen/';
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png',
  '.webmanifest': 'application/manifest+json' };
let failed = 0;

function check(ok, what) {
  console.log(`${ok ? 'ok' : 'FAILED'}: ${what}`);
  if (!ok) failed++;
}

/** Serves a build like GitHub Pages does. replaced: file name -> other content */
async function serve(folder) {
  const replaced = {};
  const server = createServer((request, response) => {
    const name = request.url.split('?')[0].slice(PLACE.length) || 'index.html';
    const path = join(DIST, folder, name);
    if (!request.url.startsWith(PLACE) || name.includes('..') || !existsSync(path)) {
      response.writeHead(404).end();
      return;
    }
    response.writeHead(200, { 'Content-Type': TYPES[extname(name)] ?? 'application/octet-stream', 'Cache-Control': 'max-age=600' });
    response.end(replaced[name] ?? readFileSync(path));
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  return { url: `http://127.0.0.1:${server.address().port}${PLACE}`, replaced, close: () => server.close() };
}

async function open(context, url) {
  const page = await context.newPage();
  page.on('pageerror', (error) => check(false, `error in the page: ${error.message}`));
  page.on('console', (message) => {
    if (/SCRIPT ERROR/.test(message.text())) check(false, message.text());
  });
  await page.goto(url);
  return page;
}

const started = (page) => page.waitForFunction(() => !document.getElementById('status'), null, { timeout: 60000 });

async function testRules(browser) {
  const server = await serve('web-tests');
  const context = await browser.newContext();
  const page = await context.newPage();
  const result = await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('the tests of the rules did not finish')), 240000);
    page.on('crash', () => reject(new Error('the page crashed')));
    page.on('console', (message) => {
      const text = message.text();
      if (/FAILED|SCRIPT ERROR/.test(text)) check(false, text);
      if (/^\d+ checks, \d+ failed/.test(text)) {
        clearTimeout(timer);
        resolve(text);
      }
    });
    page.goto(server.url).catch(reject);
  });
  check(/^[1-9]\d\d+ checks, 0 failed/.test(result), `rules in the browser: ${result.trim()}`);
  await context.close();
  server.close();
}

/** Sound that got stuck, like in Safari after a break, has to come back without a tap. */
async function testSound(browser) {
  const server = await serve('web');
  const context = await browser.newContext({ hasTouch: true, isMobile: true });
  await context.addInitScript(() => {
    const Original = window.AudioContext;
    window.stuck = false;
    window.AudioContext = class extends Original {
      constructor(...options) {
        super(...options);
        window.sound = this;
      }
      get currentTime() { return window.stuck ? 1 : super.currentTime; }
      suspend() {
        window.stuck = false;
        return super.suspend();
      }
    };
  });
  const page = await open(context, server.url);
  await started(page);
  await page.touchscreen.tap(5, 300);
  const plays = () => page.waitForFunction(() => sound.state === 'running' && !stuck, null, { timeout: 8000 });
  await plays();
  await page.waitForTimeout(1500);
  await page.evaluate(() => { stuck = true; });
  await plays();
  check(true, 'sound that stands still is woken');
  await page.evaluate(() => sound.suspend());
  await plays();
  check(true, 'sound that was interrupted is woken');
  await page.evaluate(() => {
    Object.defineProperty(document, 'hidden', { configurable: true, get: () => true });
    document.dispatchEvent(new Event('visibilitychange'));
  });
  await page.waitForTimeout(2500);
  check(await page.evaluate(() => sound.state) === 'suspended', 'silent in the background');
  await page.evaluate(() => {
    delete document.hidden;
    document.dispatchEvent(new Event('visibilitychange'));
  });
  await plays();
  check(true, 'and back again afterwards');
  await context.close();
  server.close();
}

/** The caret and the on-screen keyboard while a PIN is entered. Taps where things are in a window of 390 x 664. */
async function testKeyboard(browser) {
  const server = await serve('web');
  const context = await browser.newContext({ viewport: { width: 390, height: 664 }, hasTouch: true, isMobile: true, locale: 'de-DE' });
  await context.addInitScript(() => {
    localStorage.setItem('christbaumkugeln-install-hint', '1');
    // Chromium has no on-screen keyboard here: pretend that it covers the lower part.
    window.typing = () => /INPUT|TEXTAREA/.test(document.activeElement?.tagName);
    Object.defineProperty(visualViewport, 'height', { get: () => (typing() ? 364 : 664) });
    window.events = [];
    document.addEventListener('focusout', (event) => events.push(event.target.tagName));
    document.addEventListener('DOMContentLoaded', () => {
      document.getElementById('canvas').addEventListener('blur', () => events.push('the game lost its focus'));
    });
  });
  const page = await open(context, server.url);
  await started(page);
  await page.waitForTimeout(700);
  const tap = async (x, y, time = 600) => {
    await page.touchscreen.tap(x, y);
    await page.waitForTimeout(time);
  };
  const seen = () => page.evaluate(() => events.splice(0).join());
  const typing = () => page.evaluate(() => typing());
  const enter = async (pin) => {
    await page.keyboard.type(pin, { delay: 40 });
    await page.keyboard.press('Enter');
    await page.waitForTimeout(2500);
  };
  await tap(332, 23);  // management
  await tap(180, 100);  // protection and files
  await tap(96, 250);  // set PIN
  check(await typing() && await seen() === 'CANVAS', 'the caret stays when the keyboard opens');
  await tap(190, 122);
  await tap(190, 122);
  check(await typing() && await seen() === '', 'tapping the text field again keeps the keyboard');
  await page.keyboard.type('4711', { delay: 40 });
  await tap(190, 195);  // repeat
  check(await typing() && await seen() === '', 'and so does tapping the next text field');
  await page.screenshot({ path: join(DIST, 'web-keyboard.png') });
  await enter('4711');
  check(!await typing(), 'the keyboard closes with the dialog');
  await page.evaluate(() => history.back());
  await page.waitForTimeout(600);
  await tap(332, 23);  // management, asks for the PIN now
  await enter('0000');
  check(await typing(), 'a wrong PIN can be corrected at once');
  await enter('4711');
  check(!await typing(), 'the right PIN is accepted');
  await page.screenshot({ path: join(DIST, 'web-pin.png') });
  await context.close();
  server.close();
}

async function testPage(browser) {
  const server = await serve('web');
  const context = await browser.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true });
  const page = await open(context, server.url);
  await started(page);
  check(true, 'starts');
  await page.waitForTimeout(1000);
  await page.screenshot({ path: join(DIST, 'web.png') });
  await page.evaluate(() => navigator.serviceWorker.ready);

  await context.setOffline(true);
  await page.reload();
  await started(page);
  check(true, 'starts offline');
  await context.setOffline(false);

  // Publish a new version: another page, listed with its checksum.
  const html = readFileSync(join(DIST, 'web', 'index.html'), 'utf8').replace('</title>', ' NEW</title>');
  const hash = createHash('sha256').update(html).digest('base64');
  server.replaced['sw.js'] = readFileSync(join(DIST, 'web', 'sw.js'), 'utf8')
    .replace(/const VERSION = '/, "$&new-").replace(/"index.html": "[^"]+"/, `"index.html": "${hash}"`);
  server.replaced['index.html'] = html;
  await page.evaluate(async () => {
    const registration = await navigator.serviceWorker.getRegistration();
    await registration.update();
    while (!registration.waiting) await new Promise((resolve) => setTimeout(resolve, 100));
  });
  check(!(await page.title()).includes('NEW'), 'an update does not disturb the running game');
  await page.reload();
  await page.waitForFunction(() => document.title.includes('NEW'), null, { timeout: 30000 });
  await started(page);
  check((await page.evaluate(() => caches.keys())).length === 1, 'the next start uses the new version and removes the old one');

  const second = await open(context, server.url);
  await started(second);
  await page.waitForURL(/paused/);
  check(await page.locator('#status button').isVisible(), 'the first window makes way for the second');
  await page.locator('#status button').click();
  await started(page);
  await second.waitForURL(/paused/);
  check(true, 'and can take over again');
  await context.close();
  server.close();
}

(async () => {
  const browser = await chromium.launch({
    executablePath: process.env.CHROME || undefined,
    args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'],
  });
  const results = await Promise.allSettled([testRules(browser), testPage(browser), testSound(browser), testKeyboard(browser)]);
  for (const result of results) if (result.status === 'rejected') check(false, result.reason.stack);
  await browser.close();
  process.exit(failed ? 1 : 0);
})();
