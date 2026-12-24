// Starts over in a real browser while a save is still on its way out, and looks at what the browser ends up holding.
// (Vig and Wildmade, Dec 23: START OVER removed the save file while the browser was copying it. The copy stopped with
// "Failed to save IDB file system: undefined", and the old fight came back.)
//   node tools/web_restart_check.mjs <web build folder> <chrome or chrome-headless-shell>
// Needs playwright-core, as web_close_check.mjs does. SHOTS=<folder> saves pictures, ONLY=<part,part> runs some.
//
// Godot lists the files it has, asks IndexedDB what it holds, then copies what's new, one file after another. A listed file
// that is gone by then stops the whole copy. Here IndexedDB's answer is held back until the test lets it go, so the
// starting over always happens between the list and the copy, however fast or slow the machine is.
//   campaign    A run on the map, Save and quit, NEW CAMPAIGN, Erase and start.
//   opening     A run at the grill, Title screen, New game, Erase and start.
//   unreadable  A new campaign over a save nobody can read: that one is moved aside,
//               the only time a player's tap takes a save's file away.
//   prologue    The campaign, its PROLOGUE button, the campaign and PROLOGUE again, in one tab, which has to live through it.
// Each of the first three times: the copy ends without an error, and the browser's own copy, read straight from IndexedDB, holds
// the new run and not the old one. (The quick copy in localStorage would bring the new run back anyway: web_save.gd.)
// To see it fail, put State.erase() after the answer to START OVER? in campaign/campaign.gd: the campaign part then ends with
// that same error. So nothing a player taps may call SaveFile.erase() in a browser as it is now; only autoplay and tests do.
// Last line: WEB RESTART PASS or WEB RESTART FAIL.
import { createRequire } from 'module'; import http from 'http'; import fs from 'fs'; import os from 'os'; import path from 'path';
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT_CORE || 'playwright-core');
const [dir, exe] = process.argv.slice(2), only = process.env.ONLY ? process.env.ONLY.split(',') : null;
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
const server = http.createServer((q, r) => {
	const f = path.join(dir, q.url === '/' ? 'index.html' : path.normalize(q.url.split('?')[0]));
	if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); }
	r.writeHead(200, { 'Content-Type': TYPES[path.extname(f)] || 'application/octet-stream' });
	fs.createReadStream(f).pipe(r);
});
await new Promise(ok => server.listen(0, ok));
const OPENING = 'episode_v1.cfg', CAMPAIGN = 'campaign_v1.cfg';
const SIZE = 0.5;           // of 844x390, where the places tapped below are: without a graphics card, fewer pixels is most of the speed
const NEW = [232, 361];
const wait = s => new Promise(ok => setTimeout(ok, s * 1000));
let fails = 0;
const check = (ok, what) => { console.log((ok ? 'PASS  ' : 'FAIL  ') + what); fails += ok ? 0 : 1; };

class Game {
	constructor(name) { this.name = name; this.profile = fs.mkdtempSync(path.join(os.tmpdir(), 'web-restart-')); }
	async open() {
		this.browser = await chromium.launchPersistentContext(this.profile, { viewport: { width: 844 * SIZE, height: 390 * SIZE }, hasTouch: true, executablePath: exe,
			args: ['--disable-dev-shm-usage', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
		await this.browser.addInitScript(() => {
			window.frames_run = 0;
			const raf = window.requestAnimationFrame.bind(window);
			window.requestAnimationFrame = f => raf(t => { window.frames_run++; f(t); });
			window.held = [];            // answers from IndexedDB that are being kept back
			const real = IDBIndex.prototype.openKeyCursor;
			IDBIndex.prototype.openKeyCursor = function (...a) {
				const q = real.apply(this, a), out = {}, last = () => out.onsuccess({ target: { result: null } });
				q.onsuccess = e => { if (e.target.result) out.onsuccess(e); else if (window.hold) window.held.push(last); else last(); };
				q.onerror = e => out.onerror && out.onerror(e);
				return out;
			};
			window.let_go = () => { window.hold = false; for (const f of window.held.splice(0)) f(); };
		});
		this.page = this.browser.pages()[0];
		this.errors = [];
		this.page.on('console', m => { if (/Failed to save|SCRIPT ERROR|Already syncing/.test(m.text())) this.errors.push(m.text().slice(0, 160)); });
		this.page.on('dialog', d => d.accept());
		await this.page.goto(`http://127.0.0.1:${server.address().port}/`);
		await this.page.waitForFunction(() => { const s = document.getElementById('status'); return window.frames_run > 0 && (!s || getComputedStyle(s).visibility === 'hidden' || getComputedStyle(s).display === 'none'); }, null, { timeout: 90000, polling: 200 });
		await this.run(4);
	}
	// So many seconds of the game's own time, which on a slow machine is longer.
	async run(s) {
		const frames = () => this.page.evaluate(() => window.frames_run).catch(() => 0), until = await frames() + s * 7.5, began = Date.now();
		while (Date.now() - began < 90000 && (await frames() < until || Date.now() - began < s * 1000)) await wait(0.05);
	}
	async tap(at, s, shot) {
		await this.page.touchscreen.tap(at[0] * SIZE, at[1] * SIZE);
		await this.run(s);
		if (process.env.SHOTS && shot) await this.page.screenshot({ path: path.join(process.env.SHOTS, `${this.name}-${shot}.png`) });
	}
	// The slow copies: every save the browser itself holds, by file name.
	slow() {
		return this.page.evaluate(() => new Promise((ok, no) => {
			const o = indexedDB.open('/userfs');
			o.onerror = no;
			o.onsuccess = () => {
				const store = o.result.transaction('FILE_DATA').objectStore('FILE_DATA'), out = {};
				store.openCursor().onsuccess = e => {
					const c = e.target.result;
					if (!c) { o.result.close(); return ok(out); }
					if (c.value.contents) out[c.key.split('/').pop()] = new TextDecoder().decode(c.value.contents);
					c.continue();
				};
			};
		}));
	}
	async until(test, secs) {
		for (const began = Date.now(); Date.now() - began < secs * 1000; await wait(0.2)) if (await test()) return true;
		return false;
	}
	// Writes a file straight into the browser's store, as an earlier visit would have left it, and loads the game from it alone.
	async leave_behind(files) {
		await this.tap(NEW, 5);                 // the first save makes the folder in there
		if (!await this.until(async () => (await this.slow())[OPENING], 25)) throw new Error('no save ever got to IndexedDB');
		await this.page.evaluate(files => new Promise((ok, no) => {
			localStorage.clear();
			const o = indexedDB.open('/userfs');
			o.onsuccess = () => {
				const t = o.result.transaction('FILE_DATA', 'readwrite'), s = t.objectStore('FILE_DATA');
				s.getAllKeys().onsuccess = e => {
					const home = e.target.result.find(k => /app_userdata\/[^/]+$/.test(k));
					for (const [name, text] of files) s.put({ timestamp: new Date(), mode: 0o100666, contents: new TextEncoder().encode(text) }, home + '/' + name);
				};
				t.oncomplete = () => { o.result.close(); ok(); };
				t.onerror = no;
			};
		}), files);
		await this.browser.close();
		await wait(1);
		await this.open();
	}
	// From here on the next copy lists its files and then waits.
	hold() { return this.page.evaluate(() => { window.hold = true; }); }
	waiting() { return this.page.evaluate(() => window.held.length); }
	// Said before starting over, or the copy could as well have begun after it, and the part would test nothing.
	async on_its_way(what) { check(await this.waiting() === 1, `${what}: before starting over, a copy has listed its files and not copied them yet`); }
	async let_go(what) {
		check(await this.waiting() === 1, `${what}: and it is still waiting after`);
		await this.page.evaluate(() => window.let_go());
	}
	async leave() { await this.browser.close().catch(() => {}); fs.rmSync(this.profile, { recursive: true, force: true }); }
}

// The slow copy gets the new run, and nothing went wrong on the way.
async function settled(g, what, file, fresh, old) {
	const there = await g.until(async () => fresh.test((await g.slow())[file] || ''), 25);
	check(there, `${what}: the browser's own copy is the new run`);
	check(!old.test((await g.slow())[file] || ''), `${what}: and nothing of the old one is left in it`);
	check(g.errors.length === 0, `${what}: no copy stopped halfway${g.errors.length ? ': ' + g.errors.join(' | ') : ''}`);
}

const HERE = path.dirname(new URL(import.meta.url).pathname), ON_THE_MAP = fs.readFileSync(path.join(HERE, 'qa_saves', 'on_the_map.cfg'), 'utf8');
// The opening's title: Menu, Settings, Sound on or off, and out again.
async function sound(g) {
	await g.tap([612, 361], 2);
	await g.tap([565, 41], 2);
	await g.tap([422, 198], 2, 'sound');
	await g.tap([651, 41], 2);
}
async function quit_to_title(g) {
	await g.tap([70, 350], 3, 'menu');
	await g.tap([572, 275], 9, 'quit');         // Save and quit to title
}
const parts = {
	async campaign(g) {
		await g.open();
		await g.leave_behind([[CAMPAIGN, ON_THE_MAP]]);
		await g.tap([422, 361], 9);                 // The campaign
		await g.hold();
		await g.tap([147, 345], 6, 'map');          // Continue: it saves as it comes to the map
		await g.on_its_way('campaign');
		await quit_to_title(g);
		await g.tap([422, 345], 3, 'start_over');   // New campaign
		await g.tap([572, 168], 3, 'erased');       // Erase and start
		await g.let_go('campaign');
		await g.tap([572, 141], 5, 'lead');         // Normal
		await g.tap([100, 250], 3, 'new');          // Vig leads
		await settled(g, 'campaign', CAMPAIGN, /"lead": "vig"/, /"lead": "torque"/);
	},
	async opening(g) {
		await g.open();
		await g.tap(NEW, 6);
		await g.tap([798, 88], 4);                  // Skip, to the grill
		await g.hold();
		await g.tap([420, 354], 5, 'looked');       // Look inside both: a step, saved
		await g.on_its_way('opening');
		await g.tap([798, 35], 2);                  // Menu
		await g.tap([565, 41], 2, 'settings');
		await g.tap([545, 246], 6, 'title');        // Title screen
		await g.tap([328, 361], 3, 'start_over');   // New game
		await g.tap([312, 234], 5, 'new');          // Erase and start
		await g.let_go('opening');
		await settled(g, 'opening', OPENING, /chapter="opening"/, /"lunch": 1/);
	},
	async unreadable(g) {
		await g.open();
		await g.leave_behind([[CAMPAIGN, ON_THE_MAP.slice(0, 900)]]);
		await g.hold();
		await sound(g);                             // a save, and the copy it starts is held
		await g.on_its_way('unreadable');
		await g.tap([422, 361], 9, 'title');        // The campaign, with no Continue
		await g.tap([290, 345], 3);                 // New campaign
		await g.tap([572, 141], 5);                 // Normal
		await g.tap([100, 250], 3, 'new');          // Vig leads
		await g.let_go('unreadable');
		await settled(g, 'unreadable', CAMPAIGN, /"lead": "vig"/, /"lead": "torque"/);
		check(await g.until(async () => (await g.slow())[CAMPAIGN + '.unreadable'] === ON_THE_MAP.slice(0, 900), 15), 'unreadable: the one nobody could read is beside it, byte for byte');
	},
	async prologue(g) {
		await g.open();
		for (const time of ['first', 'second']) {
			await g.tap([422, 361], 9, 'campaign_' + time);
			await g.tap([555, 345], 9, 'prologue_' + time);
			const said = () => g.page.evaluate(k => /sound=(\w+)/.exec(localStorage.getItem(k) || '')?.[1] || '', 'save:user://' + OPENING), was = await said();
			await sound(g);                         // a save only the prologue's title makes
			check(await said() !== was, `prologue: the ${time} time, the prologue's title is up and answers`);
		}
	},
};
for (const k of Object.keys(parts).filter(k => !only || only.includes(k))) {
	const g = new Game(k);
	await parts[k](g).catch(e => check(false, `${k}: ${e.message}`));
	await g.leave();
}
server.close();
console.log(fails ? `WEB RESTART FAIL (${fails})` : 'WEB RESTART PASS');
process.exit(fails ? 1 : 0);
