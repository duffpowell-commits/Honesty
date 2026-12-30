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
//   unreadable  A new campaign over a save nobody can read: that one is moved aside, which with
//   aside       New game in the opening over one, is the only time a player's tap takes a save's file away.
//   prologue    The campaign, a step onto the map, PROLOGUE, and all of that again, in one tab, which has to live through it.
// The first four each say, in order: the old run is there and a copy that lists its file is waiting, before anything is
// tapped that starts over; that same copy, let go, writes what it had listed and commits without an error; and a later one
// leaves the browser with exactly the save the game has now, a newer one, of the new run.
// To see it fail, put State.erase() after the answer to START OVER? in campaign/campaign.gd: the campaign part then says
// that the waiting copy stopped with that same error, and the new run is there, so the taps did land. As it is now,
// nothing a player taps may call SaveFile.erase() in a browser; only autoplay and tests do.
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
let fails = 0, checks = 0;
const check = (ok, what) => { console.log((ok ? 'PASS  ' : 'FAIL  ') + what); checks++; fails += ok ? 0 : 1; };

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
			window.copies = [];          // each copy Godot has begun: what it wrote, whether that was committed, and what went wrong
			// Godot goes from the last answer straight into the copying, so what is begun while a copy's answer is being given is
			// that copy's own: its transaction, and with it every write in there.
			let running = null;
			const owner = new WeakMap(), put = IDBObjectStore.prototype.put, begin = IDBDatabase.prototype.transaction, error = console.error;
			IDBDatabase.prototype.transaction = function (stores, mode, ...a) {
				const t = begin.call(this, stores, mode, ...a), c = running;
				if (mode === 'readwrite' && c) {
					owner.set(t, c);
					for (const end of ['complete', 'abort']) t.addEventListener(end, () => { c.ended = end; });
				}
				return t;
			};
			IDBObjectStore.prototype.put = function (v, k) {
				const q = put.call(this, v, k), c = owner.get(this.transaction);
				if (c && v && v.contents) { const text = new TextDecoder().decode(v.contents); q.addEventListener('success', () => { c.wrote[String(k).split('/').pop()] = text; }); }
				return q;
			};
			console.error = (...a) => { const c = running || window.copies.at(-1); if (c && /IDB|sync/i.test(a.join(' '))) c.errors.push(a.join(' ').slice(0, 160)); error(...a); };
			const real = IDBIndex.prototype.openKeyCursor;
			IDBIndex.prototype.openKeyCursor = function (...a) {
				const copy = { wrote: {}, ended: '', errors: [] };
				window.copies.push(copy);
				const hold = window.hold;    // one that had begun before the test said so goes on as it was
				if (hold && !window.held.length) window.the_held = window.copies.length - 1;
				const q = real.apply(this, a), out = {};
				const last = () => { const was = running; running = copy; try { out.onsuccess({ target: { result: null } }); } finally { running = was; } };
				q.onsuccess = e => { if (e.target.result) out.onsuccess(e); else if (hold && window.hold) window.held.push(last); else last(); };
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
	// One save as both of them hold it, read in the same moment.
	both(file) {
		return this.page.evaluate(file => new Promise((ok, no) => {
			const o = indexedDB.open('/userfs');
			o.onerror = no;
			o.onsuccess = () => {
				let slow = '';
				o.result.transaction('FILE_DATA').objectStore('FILE_DATA').openCursor().onsuccess = e => {
					const c = e.target.result;
					if (!c) { o.result.close(); return ok({ slow, quick: localStorage.getItem('save:user://' + file) || '' }); }
					if (c.value.contents && c.key.split('/').pop() === file) slow = new TextDecoder().decode(c.value.contents);
					c.continue();
				};
			};
		}), file);
	}
	async until(test, secs) {
		for (const began = Date.now(); Date.now() - began < secs * 1000; await wait(0.2)) if (await test()) return true;
		return false;
	}
	// Writes a file straight into the browser's store, as an earlier visit would have left it, and loads the game from it alone.
	async leave_behind(files) {
		await this.tap(NEW, 5);                 // the first save makes the folder in there
		if (!await this.until(async () => (await this.slow())[OPENING], 25)) throw new Error('no save ever got to IndexedDB');
		// The page's own copies (web/shell.html, KEEP) go too: with one of those left the game would rather have it.
		await this.page.evaluate(async () => {
			if (!(await indexedDB.databases()).some(d => d.name === 'fox-crew-saves')) return;
			await new Promise((ok, no) => {
				const o = indexedDB.open('fox-crew-saves');
				o.onerror = no;
				o.onsuccess = () => {
					const t = o.result.transaction('saves', 'readwrite');
					t.objectStore('saves').clear();
					t.oncomplete = () => { o.result.close(); ok(); };
				};
			});
		});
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
	// From here on the next copy lists its files and then waits. Copies come in twos and threes, the last with nothing left to
	// write, so what an earlier save set off has to be over first, or the one that waits could be one of those.
	async hold() {
		let n = -1;
		await this.until(async () => { const was = n; n = await this.page.evaluate(() => window.copies.length); await this.run(2); return n === was; }, 60);
		await this.page.evaluate(() => { window.hold = true; });
	}
	waiting() { return this.page.evaluate(() => window.held.length); }
	quick(file) { return this.page.evaluate(k => localStorage.getItem(k) || '', 'save:user://' + file); }
	// Before starting over: the old run is there, in `text`, and a copy set off by `by` waits. Without this the copy could as
	// well have begun afterwards, and the part would test nothing.
	async ready(what, by, old, text) {
		check(old.test(text), `${what}: before starting over, the old run is there`);
		check(await this.waiting() === 1, `${what}: and a copy has listed its files and not copied them yet`);
		this.by = by;
	}
	async let_go(what) {
		check(await this.waiting() === 1, `${what}: started over, with that copy still waiting`);
		await this.page.evaluate(() => window.let_go());
		const it = () => this.page.evaluate(() => window.copies[window.the_held]);
		await this.until(async () => { const c = await it(); return c.ended || c.errors.length; }, 25);
		const c = await it();
		check(c.ended === 'complete' && !c.errors.length && c.wrote[this.by], `${what}: that same copy wrote ${this.by} and was committed${c.errors.length ? ': ' + c.errors.join(' | ') : ''}`);
	}
	async leave() { await this.browser.close().catch(() => {}); fs.rmSync(this.profile, { recursive: true, force: true }); }
}

const rev = text => Number(/^rev=(\d+)/m.exec(text)?.[1] || 0);
// The browser ends up with exactly the save the game has now: the new run, newer than `old`.
async function settled(g, what, file, fresh, old) {
	let now = { slow: '', quick: '' };
	const same = () => fresh.test(now.quick) && now.slow === now.quick, newer = () => rev(now.slow) > rev(old);
	await g.until(async () => { now = await g.both(file); return same() && newer(); }, 25);
	check(same(), `${what}: the browser's own copy is the new run, letter for letter what the game saved`);
	check(newer(), `${what}: and, in that same look, a newer save than the old one (${rev(old)}, then ${rev(now.slow)})`);
	const wrong = await g.page.evaluate(() => window.copies.flatMap(c => c.errors));
	check(wrong.length === 0 && g.errors.length === 0, `${what}: no copy stopped halfway${wrong.length ? ': ' + wrong.join(' | ') : ''}`);
}

const HERE = path.dirname(new URL(import.meta.url).pathname), ON_THE_MAP = fs.readFileSync(path.join(HERE, 'qa_saves', 'on_the_map.cfg'), 'utf8');
// The opening's title: Menu, Settings, Sound on or off, and out again.
async function sound(g) {
	await g.tap([612, 361], 2);
	await g.tap([565, 41], 2);
	await g.tap([422, 198], 2, 'sound');
	await g.tap([651, 41], 2);
}
async function kept_beside(g, what, file, old) {
	check(await g.until(async () => (await g.slow())[file + '.unreadable'] === old, 15), `${what}: the one nobody could read is beside it, byte for byte`);
}
async function quit_to_title(g) {
	await g.tap([70, 350], 3, 'menu');
	await g.tap([572, 309], 9, 'quit');         // Save and quit to title, the last of the five
}
const parts = {
	async campaign(g) {
		await g.open();
		await g.leave_behind([[CAMPAIGN, ON_THE_MAP]]);
		await g.tap([422, 361], 9);                 // The campaign
		await g.hold();
		await g.tap([147, 345], 6, 'map');          // Continue: it saves as it comes to the map
		await quit_to_title(g);
		await g.tap([422, 345], 3, 'start_over');   // New campaign
		const old = await g.quick(CAMPAIGN);
		await g.ready('campaign', CAMPAIGN, /"lead": "torque"/, old);
		await g.tap([572, 168], 3, 'erased');       // Erase and start
		await g.let_go('campaign');
		await g.tap([572, 141], 5, 'lead');         // Normal
		await g.tap([100, 250], 3, 'new');          // Vig leads
		await settled(g, 'campaign', CAMPAIGN, /"lead": "vig"/, old);
	},
	async opening(g) {
		await g.open();
		await g.tap(NEW, 6);
		await g.tap([798, 88], 4);                  // Skip, to the grill
		await g.hold();
		await g.tap([420, 354], 5, 'looked');       // Look inside both: a step, saved
		await g.tap([798, 35], 2);                  // Menu
		await g.tap([565, 41], 2, 'settings');
		await g.tap([545, 246], 6, 'title');        // Title screen
		await g.tap([328, 361], 3, 'start_over');   // New game
		const old = await g.quick(OPENING);
		await g.ready('opening', OPENING, /"lunch": 1/, old);
		await g.tap([312, 234], 5, 'new');          // Erase and start
		await g.let_go('opening');
		await settled(g, 'opening', OPENING, /chapter="opening"[^]*"lunch": 0/, old);
	},
	async unreadable(g) {
		const old = ON_THE_MAP.slice(0, 900);
		await g.open();
		await g.leave_behind([[CAMPAIGN, old]]);
		await g.hold();
		await sound(g);                             // a save, and the copy it starts is held
		await g.tap([422, 361], 9, 'title');        // The campaign, with no Continue
		await g.tap([290, 345], 3);                 // New campaign
		await g.tap([572, 141], 5, 'lead');         // Normal
		await g.ready('unreadable', OPENING, /"difficulty": "normal"/, (await g.slow())[CAMPAIGN]);
		await g.tap([100, 250], 3, 'new');          // Vig leads: the old file is moved aside and the new one written
		await g.let_go('unreadable');
		await settled(g, 'unreadable', CAMPAIGN, /"lead": "vig"/, old);
		await kept_beside(g, 'unreadable', CAMPAIGN, old);
	},
	async aside(g) {
		const old = '[run]\n\nchapter="patty"\nstats={"turns": 4, "mis';
		await g.open();
		await g.leave_behind([[CAMPAIGN, ON_THE_MAP], [OPENING, old]]);
		await g.tap([422, 361], 9);                 // The campaign: the prologue's title can't save beside a file it can't read
		await g.hold();
		await g.tap([147, 345], 6);
		await quit_to_title(g);
		await g.tap([697, 345], 9, 'title');        // Prologue, with no Continue
		await g.ready('aside', CAMPAIGN, /chapter="patty"/, (await g.slow())[OPENING]);
		await g.tap(NEW, 5, 'new');                 // New game: the old file is moved aside and the new one written
		await g.let_go('aside');
		await settled(g, 'aside', OPENING, /chapter="opening"/, old);
		await kept_beside(g, 'aside', OPENING, old);
	},
	async prologue(g) {
		await g.open();
		await g.leave_behind([[CAMPAIGN, ON_THE_MAP]]);
		for (const time of ['first', 'second']) {
			const before = rev(await g.quick(CAMPAIGN));
			await g.tap([422, 361], 9, 'campaign_' + time);
			await g.tap([147, 345], 6);             // Continue: a save only the campaign makes
			const after = await g.quick(CAMPAIGN);
			check(/"lead": "torque"/.test(after) && rev(after) > before, `prologue: the ${time} time, the campaign is up and saves (${before}, then ${rev(after)})`);
			await quit_to_title(g);
			await g.tap([697, 345], 9, 'prologue_' + time);
			const said = async () => /sound=(\w+)/.exec(await g.quick(OPENING))?.[1] || '', was = await said();
			await sound(g);                         // a save only the prologue's title makes
			check(await said() !== was, `prologue: the ${time} time, the prologue's title is up and answers`);
			check(g.errors.length === 0, `prologue: the ${time} time, no errors on the way${g.errors.length ? ': ' + g.errors.join(' | ') : ''}`);
		}
	},
};
const unknown = (only || []).filter(k => !Object.hasOwn(parts, k));
if (unknown.length || only?.length === 0) { console.log(`WEB RESTART FAIL (no such part: ${unknown.join(', ')})`); process.exit(1); }
for (const k of Object.keys(parts).filter(k => !only || only.includes(k))) {
	const g = new Game(k);
	const before = checks;
	await parts[k](g).catch(e => check(false, `${k}: ${e.message}`));
	if (checks === before) check(false, `${k}: it checked nothing`);
	await g.leave();
}
server.close();
console.log(fails || !checks ? `WEB RESTART FAIL (${fails} of ${checks})` : 'WEB RESTART PASS');
process.exit(fails || !checks ? 1 : 0);
