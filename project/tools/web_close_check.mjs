// Closes a real browser right after each of the opening's three taps, and comes back. (Vig, Dec 23: the step was lost.)
//   node tools/web_close_check.mjs <web build folder> <chrome or chrome-headless-shell>
// Needs playwright-core (PLAYWRIGHT_CORE=<its folder>, if it isn't installed here). It closes the tab the moment the
// save's copy is in localStorage, before Godot's own copy of the file has reached IndexedDB. Each step can only be tapped
// if the one before it came back. A browser killed outright in that moment still loses the step: Chrome hasn't written
// either copy to the disk yet.
// Last line: WEB CLOSE PASS or WEB CLOSE FAIL.
import { createRequire } from 'module'; import http from 'http'; import fs from 'fs'; import os from 'os'; import path from 'path';
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT_CORE || 'playwright-core');
const [dir, exe] = process.argv.slice(2);
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
const server = http.createServer((q, r) => {
	const f = path.join(dir, q.url === '/' ? 'index.html' : path.normalize(q.url.split('?')[0]));
	if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); }
	r.writeHead(200, { 'Content-Type': TYPES[path.extname(f)] || 'application/octet-stream' });
	fs.createReadStream(f).pipe(r);
});
await new Promise(ok => server.listen(0, ok));
const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'web-close-'));
const KEY = 'save:user://episode_v1.cfg';
let page, browser, fails = 0;
const check = (ok, what) => { console.log((ok ? 'PASS  ' : 'FAIL  ') + what); fails += ok ? 0 : 1; };
const wait = s => new Promise(ok => setTimeout(ok, s * 1000));
async function open() {
	browser = await chromium.launchPersistentContext(profile, { viewport: { width: 844, height: 390 }, hasTouch: true, executablePath: exe,
		args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	page = browser.pages()[0] || await browser.newPage();
	// when each save got to IndexedDB, to know we closed before that
	await page.addInitScript(() => {
		window.stored = [];
		const put = IDBObjectStore.prototype.put;
		IDBObjectStore.prototype.put = function (v, k) {
			if (/episode_v1\.cfg$/.test(k) && v && v.contents) window.stored.push(new TextDecoder().decode(v.contents));
			return put.call(this, v, k);
		};
	});
	await page.goto(`http://127.0.0.1:${server.address().port}/`);
	await wait(22);
}
async function close() {
	await page.close();
	await browser.close();
	await wait(1.5);
}
const NEW = [232, 361], CONTINUE = [138, 361], SKIP = [798, 88], BUTTON = [420, 354], MARKED = [325, 205];
const tap = async (at, s) => { await page.touchscreen.tap(...at); await wait(s); };
const save = () => page.evaluate(k => localStorage.getItem(k) || '', KEY).catch(() => '');
await open();
await tap(NEW, 6);
await tap(SKIP, 4);
for (const [name, at, mark] of [['Look inside', BUTTON, /"lunch": 1/], ['Mark', BUTTON, /"lunch": 2/], ['the marked burger', MARKED, /chapter="greenlight"/]]) {
	const began = Date.now();
	await tap(at, 0);
	while (!mark.test(await save()) && Date.now() - began < 8000) await wait(0.02);
	const early = await page.evaluate(m => !window.stored.some(t => new RegExp(m).test(t)), mark.source);
	check(mark.test(await save()), `${name}: saved ${Date.now() - began} ms after the tap, ${early ? 'before' : 'AFTER'} Godot's own copy`);
	await close();
	await open();
	check(mark.test(await save()), `${name}: closed at once, and it's still saved`);
	await tap(CONTINUE, 5);
	if (process.env.SHOTS) await page.screenshot({ path: path.join(process.env.SHOTS, name.replaceAll(' ', '_') + '.png') });
	if (name === 'Mark') await tap(SKIP, 3);       // past the printer's swap, to the rings
}
await browser.close().catch(() => {});
server.close();
fs.rmSync(profile, { recursive: true, force: true });
console.log(fails ? `WEB CLOSE FAIL (${fails})` : 'WEB CLOSE PASS');
process.exit(fails ? 1 : 0);
