// Headless Chrome against the served ZIP contents. Not a phone.
// launch: page loads, engine starts (performance mark engine:started), status overlay hides; screenshot.
// stall:  index.pck goes silent after 4 MB; expect the "No progress for 20 seconds" notice and a Retry button.
const puppeteer = require('/opt/npm-tools/node_modules/puppeteer-core');
const out = process.argv[2];
(async () => {
  const browser = await puppeteer.launch({ executablePath: '/usr/bin/google-chrome', headless: 'new',
    args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  let fail = 0;
  { // launch
    const page = await browser.newPage(); await page.setViewport({ width: 390, height: 844 });
    const errs = []; page.on('pageerror', e => errs.push(e.message));
    const t0 = Date.now();
    await page.goto('http://127.0.0.1:8801/index.html');
    try {
      await page.waitForFunction(() => performance.getEntriesByName('engine:started').length > 0, { timeout: 240000, polling: 500 });
      const hidden = await page.evaluate(() => { const s = document.getElementById('status'); return !s || getComputedStyle(s).display === 'none' || s.style.visibility === 'hidden'; });
      await new Promise(r => setTimeout(r, 15000));
      await page.screenshot({ path: out + '/browser_launch_390x844.png' });
      console.log(`LAUNCH engine:started after ${((Date.now() - t0) / 1000).toFixed(1)} s; status overlay hidden=${hidden}; page errors=${errs.length}`);
      if (!hidden || errs.length) fail = 1;
    } catch (e) {
      await page.screenshot({ path: out + '/browser_launch_FAIL.png' });
      const notice = await page.evaluate(() => (document.getElementById('status-notice') || {}).textContent);
      console.log('LAUNCH FAIL', e.message, 'notice:', notice, errs); fail = 1;
    }
    await page.close();
  }
  { // stall
    const page = await browser.newPage(); await page.setViewport({ width: 390, height: 844 });
    const t0 = Date.now();
    await page.goto('http://127.0.0.1:8802/index.html');
    try {
      await page.waitForFunction(() => [...document.querySelectorAll('#status-notice button')].some(b => b.textContent === 'Retry'), { timeout: 60000, polling: 250 });
      const notice = await page.evaluate(() => (document.getElementById('status-notice') || {}).textContent);
      await page.screenshot({ path: out + '/browser_stall_retry_390x844.png' });
      console.log(`STALL notice after ${((Date.now() - t0) / 1000).toFixed(1)} s: "${notice}"`);
      if (!/No progress for 20 seconds downloading the game data/.test(notice)) fail = 1;
    } catch (e) { console.log('STALL FAIL', e.message); fail = 1; }
    await page.close();
  }
  await browser.close();
  console.log(fail ? 'BROWSER CHECKS FAIL' : 'BROWSER CHECKS PASS');
  process.exit(fail);
})();
