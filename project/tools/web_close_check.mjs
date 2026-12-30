// Closes a real browser right after a step, and comes back; opens the game in two tabs; and refuses it localStorage.
// (Vig and Codex, Dec 23: a step the player had seen happen was lost.)
//   node tools/web_close_check.mjs <web build folder> <chrome or chrome-headless-shell>
// Needs playwright-core (PLAYWRIGHT_CORE=<its folder>, if it isn't installed here). SHOTS=<folder> saves pictures.
//   close     Each of the opening's three taps: the tab is closed the moment the save's copy is in localStorage, and it
//             fails if Godot's own copy got to IndexedDB first, since that would test nothing. Coming back, the game
//             itself has to be at the next step: the same place on the screen now does the next thing.
//   tabs      Two tabs on one save, the one behind the other hidden and still, as a browser has it: the one
//             that has fallen behind is told, writes nothing, and loads the other's save.
//   refused   localStorage switched off: the game plays and saves on, by the slow copy alone.
//   campaign  A new campaign, closed as its first save lands: Continue is there and goes on from it. Godot's own copy is
//             kept from getting there at all, since here it is sometimes as quick as the look that would catch it late.
//   won       The first campaign fight, won by touch and closed as the win is saved: Continue comes back to its CLEAR
//             card and goes on, and the win is counted once. The save is a real one with the crew made strong and the
//             words before the fight done, so that it's short. Godot's own copy is kept back here too.
//   pay       No browser: that the check on a win's pay (won, killed) fails for a win that is only on its card.
//   saves     The two in tools/qa_saves. Three enemies: the right one picked by touch, then the left, and each time that
//             one's health bar goes down and no other. Two bond scenes after a win: closed in the second, it comes back
//             to the second (its speaker's portrait, not the first's), with cash, XP, battles and bonds as they were.
//             Then localStorage is off: the CLEAR card has more lines than it had. What they say is only in the picture,
//             and in tests/campaign_clear_card.gd: a canvas has no words to read.
//   killed    The whole browser, killed (SIGKILL) right after a step in the opening, and a third of a second after the first
//             campaign fight is won: Continue has both. Neither localStorage nor Godot's own copy is on the disk by then,
//             which is checked too: what brings them back is the page's own (web/shell.html, KEEP). For the win that takes six
//             seconds to open, and the game must not start before it's there (Codex: it would save over the win).
// Last line: WEB CLOSE PASS or WEB CLOSE FAIL.
import { createRequire } from 'module'; import http from 'http'; import fs from 'fs'; import os from 'os'; import path from 'path'; import { execFileSync } from 'child_process';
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
const KEY = 'save:user://episode_v1.cfg', CAMPAIGN_KEY = 'save:user://campaign_v1.cfg';
const only = process.env.ONLY ? process.env.ONLY.split(',') : null;
let fails = 0;
const check = (ok, what) => { console.log((ok ? 'PASS  ' : 'FAIL  ') + what); fails += ok ? 0 : 1; };
const wait = s => new Promise(ok => setTimeout(ok, s * 1000));
const NEW = [232, 361], CONTINUE = [138, 361], SKIP = [798, 88], BUTTON = [420, 354], MARKED = [325, 205], LOOK_AT_THIS = [533, 254], CLEAR_ON = [585, 194];

// A browser with a profile of its own, which stays when it's closed.
class Visitor {
	constructor(name) { this.profile = fs.mkdtempSync(path.join(os.tmpdir(), 'web-close-')); this.name = name; }
	// `refuse`: no localStorage. `late`: a save never gets as far as IndexedDB, however long the tab stays. `bare`: without the page's own copies.
	// `slow`: those copies take that many seconds to open.
	async open({ refuse = false, late = false, bare = false, slow = 0 } = {}) {
		this.browser = await chromium.launchPersistentContext(this.profile, { viewport: { width: 844, height: 390 }, hasTouch: true, executablePath: exe,
			args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
		await this.browser.addInitScript(([no, late, bare, slow]) => {
			const open = IDBFactory.prototype.open;
			if (bare) IDBFactory.prototype.open = function (name, ...a) { return open.call(this, name === 'fox-crew-saves' ? 'nothing-here' : name, ...a); };
			if (slow) IDBFactory.prototype.open = function (name, ...a) {
				const q = open.call(this, name, ...a), out = { get result() { return q.result; } };
				if (name !== 'fox-crew-saves') return q;
				q.onupgradeneeded = e => out.onupgradeneeded?.(e);
				q.onsuccess = e => setTimeout(() => { window.opened = performance.now(); window.ran_before = window.frames_run; out.onsuccess(e); }, slow * 1000);
				return out;
			};
			window.stored = [];          // each save as Godot's own copy of it gets to IndexedDB
			const put = IDBObjectStore.prototype.put;
			IDBObjectStore.prototype.put = function (v, k) {
				if (/_v1\.cfg$/.test(k) && v && v.contents) {
					if (late) return put.call(this, v, k + '.late');
					window.stored.push(new TextDecoder().decode(v.contents));
				}
				return put.call(this, v, k);
			};
			window.frames_run = 0;       // how many frames the game has had, and none while its tab is hidden
			const raf = window.requestAnimationFrame.bind(window), held = [];
			window.requestAnimationFrame = f => window.away ? held.push(f) : raf(t => { window.frames_run++; f(t); });
			window.show = () => { window.away = false; for (const f of held.splice(0)) window.requestAnimationFrame(f); };
			if (no) Storage.prototype.setItem = () => { throw new DOMException('no', 'QuotaExceededError'); };
		}, [refuse, late, bare, slow]);
		return this.tab();
	}
	async tab() {
		const page = (this.used ||= new Set()).size ? await this.browser.newPage() : this.browser.pages()[0] || await this.browser.newPage();
		this.used.add(page);
		page.visitor = this;
		await this.look(page);
		page.said = [];
		page.on('dialog', d => { page.said.push(d.message()); d.accept(); });
		await page.goto(`http://127.0.0.1:${server.address().port}/`);
		await started(page);
		return page;
	}
	// Only the tab in front gets frames, as in a real browser. This one, without a screen, would run them all.
	async look(page) {
		if (this.front === page) return;
		this.front = page;
		for (const p of this.used) if (p !== page) await p.evaluate(() => { window.away = true; }).catch(() => {});
		await page.bringToFront();
		await page.evaluate(() => window.show?.()).catch(() => {});
	}
	async close(page) { await page.close(); await this.browser.close(); this.used = this.front = null; await wait(1); }
	// No goodbyes: every process of this browser at once, as when a phone runs out of memory.
	async kill() {
		execFileSync('pkill', ['-9', '-f', this.profile]);        // throws if there was nothing to kill
		for (let k = 0; k < 50 && this.alive(); k++) await wait(0.1);
		if (this.alive()) throw new Error('the browser outlived its SIGKILL');
		await this.browser.close().catch(() => {});               // only playwright's end of it
		this.used = this.front = null;
		await wait(1);
	}
	alive() {
		try { return execFileSync('pgrep', ['-f', this.profile]).length > 0; }
		catch (e) { if (e.status === 1) return false; throw e; }        // 1 is pgrep's "none"; anything else is no answer
	}
	async leave() { await this.browser.close().catch(() => {}); fs.rmSync(this.profile, { recursive: true, force: true }); }
}
const frames = page => page.evaluate(() => window.frames_run).catch(() => 0);
// So many seconds of the game's own time. It counts 8/60 of a second a frame at most, so on a slow machine that is longer.
async function run(page, s) {
	const until = await frames(page) + s * 7.5, began = Date.now();
	while (Date.now() - began < 120000 && (await frames(page) < until || Date.now() - began < s * 1000)) await wait(0.05);
}
// The page is loaded and the title is up.
async function started(page) {
	await page.waitForFunction(() => { const s = document.getElementById('status'); return window.frames_run > 0 && (!s || getComputedStyle(s).visibility === 'hidden' || getComputedStyle(s).display === 'none'); }, null, { timeout: 90000, polling: 200 });
	await run(page, 4);
}
const tap = async (page, at, s) => { await page.visitor.look(page); await page.touchscreen.tap(...at); if (s) await run(page, s); };
const save = (page, key = KEY) => page.evaluate(k => localStorage.getItem(k) || '', key).catch(() => '');
const shot = async (page, name) => { if (process.env.SHOTS) await page.screenshot({ path: path.join(process.env.SHOTS, name + '.png') }); };
// Waits for the save to say this. How long it took, or -1.
async function until(page, mark, key = KEY, secs = 20) {
	const began = Date.now();
	while (Date.now() - began < secs * 1000) {
		if (mark.test(await save(page, key))) return Date.now() - began;
		await wait(0.02);
	}
	return -1;
}
// Looks at a box of the screen: how much of it is the colour of an enemy's health, or of the cards' words; or the box.
const look = async (page, [x, y, w, h], what) => page.evaluate(async ([png, x, y, w, h, what]) => {
	const img = await createImageBitmap(await (await fetch('data:image/png;base64,' + png)).blob());
	const c = new OffscreenCanvas(w, h).getContext('2d');
	c.drawImage(img, -x, -y);
	const d = c.getImageData(0, 0, w, h).data;
	if (what === 'box') return Array.from(d);
	let n = 0;
	for (let i = 0; i < d.length; i += 4) n += what === 'health' ? d[i] > 200 && d[i + 1] < 120 && d[i + 2] < 120 : d[i] > 200 && d[i + 1] > 190 && d[i + 2] > 170;
	return n / (w * h);
}, [(await page.screenshot()).toString('base64'), x, y, w, h, what]);
const apart = (a, b) => a.reduce((sum, v, i) => sum + Math.abs(v - b[i]), 0) / a.length;      // 0 is the same picture
const BARS = [[95, 33, 202, 4], [321, 33, 202, 4], [547, 33, 202, 4]], PORTRAIT = [56, 240, 76, 70], CARD_WORDS = [130, 222, 320, 26];
const health = async page => { const out = []; for (const b of BARS) out.push(await look(page, b, 'health')); return out; };
// A campaign save as the game holds it, or null if it can't be read. Godot writes a run's dictionary as JSON does.
const run_of = text => { try { return JSON.parse(/^data=(\{[^]*?\n\})\s*(?=^\[\w+\]$|(?![^]))/m.exec(text)[1]); } catch { return null; } };
const balances = d => ({ cash: d.cash, foxes: Object.keys(d.foxes).sort().map(id => [id, d.foxes[id].lv, d.foxes[id].xp]), bonds: Object.entries(d.bonds).sort(), battles: d.stats.battles });
const same = (a, b) => JSON.stringify(balances(a)) === JSON.stringify(balances(b));
// What is wrong with the pay for a win: what the CLEAR card promises (won.res) against what the crew has more than before the
// fight. XP fills up into levels, and a pair's points into a rank, as campaign/state.gd's add_xp and add_bond do it.
const BOND_POINTS = [0, 2, 5, 9, 14, 20], rank_for = points => BOND_POINTS.findLastIndex(p => points >= p);
const xp_to_next = lv => Math.trunc(16 + lv * lv * 1.9 + lv * 7);
function unpaid(before, after) {
	const res = after?.won?.res, no = [];
	if (!before?.foxes || !after?.foxes || !res) return ['there is no run, or no win, to read'];
	if (!(res.cash > 0) || !(res.xp > 0)) no.push('the win promises nothing');
	if (after.cash !== before.cash + res.cash) no.push(`cash ${before.cash}, then ${after.cash}, for a win of ${res.cash}`);
	if (Object.keys(before.foxes).length !== 5) no.push('not five foxes');
	for (const [id, f] of Object.entries(before.foxes)) {
		const g = after.foxes[id];
		let lv = f.lv, xp = f.xp + res.xp;
		while (xp >= xp_to_next(lv) && lv < 99) xp -= xp_to_next(lv++);
		if (g.lv !== lv || g.xp !== xp) no.push(`${id} level ${f.lv} with ${f.xp} XP, then ${g.lv} with ${g.xp}, for a win of ${res.xp}`);
	}
	const together = after.stats.batons + after.stats.duals - before.stats.batons - before.stats.duals, ups = {};
	let grew = 0, full = false;
	for (const [pair, n] of Object.entries(before.bonds)) {
		const now = after.bonds[pair];
		if (now !== n && now !== Math.min(20, n + 1)) no.push(`the bond ${pair} went from ${n} to ${now}`);
		if (rank_for(now) > rank_for(n)) ups[pair] = rank_for(now);
		grew += now > n; full ||= n === 20;
	}
	// A baton or a dual tech brings one pair closer, and a pair only once a fight.
	if (grew > together || together > 0 && !grew && !full) no.push(`${grew} bonds grew with ${together} batons and dual techs`);
	const card = Object.fromEntries((res.rank_up || []).map(([a, b, rank]) => [[a, b].sort().join('|'), rank]));
	for (const pair of new Set([...Object.keys(ups), ...Object.keys(card)])) if (ups[pair] !== card[pair]) no.push(`${pair} is at rank ${ups[pair] ?? 'no new one'}, and the card says ${card[pair] ?? 'nothing'}`);
	return no;
}
const early = (page, mark) => page.evaluate(m => !window.stored.some(t => new RegExp(m).test(t)), mark.source);

// The first campaign fight, won by touch, and the browser gone (`end`) as the win is saved. `again`: how it's opened after.
async function win(what, end, again = {}) {
	const v = new Visitor(what);
	let page = await v.open();
	await tap(page, [422, 361], 9);
	await tap(page, [290, 345], 3);
	await tap(page, [585, 136], 5);
	await tap(page, [100, 250], 0);
	check(await until(page, /"lead": "vig"/, CAMPAIGN_KEY) >= 0, `${what}: a campaign to start from`);
	await run(page, 2);
	await page.evaluate(k => localStorage.setItem(k, localStorage.getItem(k).replace('"step": "intro"', '"step": "tutorial"').replaceAll('"lv": 1,', '"lv": 40,').replace(/rev=\d+/, 'rev=99')), CAMPAIGN_KEY);
	await v.close(page);
	page = await v.open({ late: true });
	await tap(page, [422, 361], 9);
	await tap(page, [147, 345], 5);           // Continue
	await tap(page, [740, 337], 6);           // Skip the words before the fight
	await shot(page, what + '_fight');
	const before = await save(page, CAMPAIGN_KEY);
	let over = false;
	const fight = (async () => {
		while (!over) {
			await tap(page, [746, 194], 1.5);     // Attack
			await tap(page, [363, 242], 0.4);     // the Tick, if it's up
			await tap(page, [585, 190], 2);       // the Flaky Test
		}
	})().catch(() => {});                         // the browser goes away under it
	await until(page, /"won": \{/, CAMPAIGN_KEY, 240);
	over = true;
	const win = await save(page, CAMPAIGN_KEY);
	check(/"won": \{/.test(win) && /"battles": 1,/.test(win) && await early(page, /"won": /), `${what}: the win is in localStorage as it happens, and not in IndexedDB`);
	await end(v, page);
	await fight;
	page = await v.open(again);
	await tap(page, [422, 361], 9);
	await tap(page, [147, 345], 6);
	await shot(page, what + '_back');
	if (again.slow) check(await page.evaluate(() => window.opened > 5000 && window.ran_before === 0), `${what}: ${again.slow} seconds for the page's own copy to open, and the game waited for it`);
	const back = await save(page, CAMPAIGN_KEY);
	const was = run_of(before), then = run_of(win), now = run_of(back), no = unpaid(was, then);
	check(no.length === 0, `${what}: the win paid what its card says${no.length ? ': ' + no.join('; ') : ` (cash ${was.cash}, then ${then.cash}; ${then.won.res.xp} XP each)`}`);
	check(then?.stats.battles === was?.stats.battles + 1, `${what}: and counts as one battle`);
	check(now && same(now, then), `${what}: and Continue has cash, each fox's level and XP, and every bond exactly as they were`);
	check(/"won": \{/.test(back) && /"step": "tutorial"/.test(back) && /"battles": 1,/.test(back), `${what}: gone at once, Continue still has it won`);
	await tap(page, CLEAR_ON, 3);             // Continue, on the CLEAR card: only there if that is what came up
	await shot(page, what + '_on');
	await tap(page, [740, 337], 0);
	check(await until(page, /"step": "(arc_intro|field)"/, CAMPAIGN_KEY) >= 0 && /"battles": 1,/.test(await save(page, CAMPAIGN_KEY)), `${what}: and goes on to the first arc, with the win counted once`);
	const on = run_of(await save(page, CAMPAIGN_KEY));
	check(on && same(on, then), `${what}: and paid once`);
	await v.leave();
}
const parts = {
	// The check on the pay, checked, with no browser: a win whose card promises what the crew never got has to fail.
	async pay() {
		const before = run_of(fs.readFileSync(new URL('qa_saves/two_bond_scenes.cfg', import.meta.url), 'utf8')), copy = d => JSON.parse(JSON.stringify(d));
		const won = before.won, res = won.res, good = copy(before), pairs = res.rank_up.map(([a, b]) => [a, b].sort().join('|'));
		delete before.won;
		// The crew at level 1 with no XP, and one fox a level up with some, so the pay has a level in it and a plain sum.
		Object.assign(before.foxes.draper, { lv: 6, xp: 10 });
		for (const p of pairs) before.bonds[p] = 1;
		Object.assign(good, copy(before), { won, cash: before.cash + 12 });
		for (const f of Object.values(good.foxes)) Object.assign(f, f.lv === 6 ? { xp: 35 } : { lv: 2, xp: 1 });
		for (const p of pairs) good.bonds[p] = 2;
		good.stats.battles += 1; good.stats.batons += 2;
		const but = change => { const d = copy(good); change(d); return unpaid(before, d).length; };
		check(but(() => {}) === 0, 'pay: a win that paid passes');
		check(unpaid(before, { ...copy(before), won, stats: { ...before.stats, battles: before.stats.battles + 1 } }).length >= 6, 'pay: a win on the card alone, with one more battle and nothing paid, fails for the cash and for each fox');
		check(but(d => { d.cash = before.cash; }) === 1 && but(d => { d.foxes.draper.xp = before.foxes.draper.xp; }) === 1, 'pay: so does one without the cash, or without one fox\'s XP');
		check(but(d => { d.cash += res.cash; }) === 1, 'pay: and one that paid twice');
		check(but(d => { d.bonds = before.bonds; }) === res.rank_up.length + 1, 'pay: and one whose foxes grew closer on the card only');
		const [a, b] = pairs, bonded = (from, to, ups) => { const x = copy(before), y = copy(good); x.bonds[a] = from; y.bonds[a] = to; y.won.res.rank_up = ups; x.bonds[b] = y.bonds[b] = 3; return unpaid(x, y).length; };
		const up = n => [[...a.split('|'), n]];
		check(bonded(1, 2, up(1)) === 0 && bonded(4, 5, up(2)) === 0 && bonded(2, 3, []) === 0 && bonded(20, 20, []) === 0, 'pay: a bond that ranks up, one that only grows, and a full one that can\'t');
		check(bonded(0, 1, up(1)) > 0 && bonded(1, 2, up(2)) > 0 && bonded(1, 2, []) > 0 && bonded(0, 2, up(1)) > 0, 'pay: a rank the points don\'t reach, the wrong rank, a rank the card leaves out, and two points for one fight all fail');
		const all = copy(before), up10 = copy(good);
		for (const p of Object.keys(all.bonds)) { all.bonds[p] = 2; up10.bonds[p] = 3; }
		up10.won.res.rank_up = []; up10.stats.batons = all.stats.batons + 1;
		check(Object.keys(all.bonds).length === 10 && unpaid(all, up10).length === 1, 'pay: one baton that grows all ten bonds fails');
		const top = copy(before), more = copy(good);
		Object.assign(top.foxes.vig, { lv: 99, xp: 19329 }); Object.assign(more.foxes.vig, { lv: 99, xp: 19354 });
		check(unpaid(top, more).length === 0, 'pay: a fox at level 99 keeps the XP and the level');
		const turned = copy(good); turned.foxes = Object.fromEntries(Object.entries(turned.foxes).reverse()); turned.bonds = Object.fromEntries(Object.entries(turned.bonds).reverse());
		check(same(good, turned) && !same(good, { ...turned, cash: 1 }), 'pay: the same balances in another order are the same');
		check(unpaid(null, good).length && unpaid(before, run_of('nothing here')).length, 'pay: and one with no run to read');
		check(run_of('[run]\n\ndata={\n"cash": 1,\n') === null && run_of('[run]\n\ndata={\n"cash": 1,\n[save]\nrev=1\n') === null, 'pay: and half a save is no run');
	},
	async close() {
		const v = new Visitor('close');
		let page = await v.open();
		await tap(page, NEW, 6);
		await tap(page, SKIP, 4);
		for (const [name, at, mark] of [['Look inside', BUTTON, /"lunch": 1/], ['Mark', BUTTON, /"lunch": 2/], ['the marked burger', MARKED, /chapter="greenlight"/]]) {
			await tap(page, at, 0);
			const took = await until(page, mark);
			check(took >= 0, `${name}: the game took the tap from where it was, and saved it in ${took} ms`);
			check(await early(page, mark), `${name}: that's before Godot's own copy`);
			await v.close(page);
			page = await v.open();
			await tap(page, CONTINUE, 5);
			await shot(page, name.replaceAll(' ', '_'));
			if (name === 'Mark') await tap(page, SKIP, 3);       // past the printer's swap, to the rings
		}
		await tap(page, SKIP, 4);
		await tap(page, LOOK_AT_THIS, 0);
		check(await until(page, /chapter="green"/) >= 0, 'the marked burger: the game went on from serving it to Incident 1');
		await v.leave();
	},
	async tabs() {
		const v = new Visitor('tabs');
		const one = await v.open();
		await tap(one, NEW, 6);
		await tap(one, SKIP, 5);
		const two = await v.tab();                // a second tab, on the same save
		await tap(two, CONTINUE, 5);
		await shot(two, 'tab_two');
		await tap(two, BUTTON, 0);
		check(await until(two, /"lunch": 1/) >= 0, 'two tabs: the second plays on');
		await run(two, 3);
		await tap(two, SKIP, 3);
		await tap(two, BUTTON, 0);
		check(await until(two, /"lunch": 2/) >= 0, 'two tabs: and on again');
		const kept = await save(two);
		await tap(one, BUTTON, 0);
		for (let k = 0; k < 40 && !one.said.length; k++) await wait(0.25);
		check(one.said.length === 1 && /another tab/.test(one.said[0]), `two tabs: the first, now behind, says: ${one.said[0]}`);
		check(await save(two) === kept, "two tabs: and leaves the second's save alone");
		await two.close();
		await wait(2);
		await started(one);                       // it loads itself again
		await tap(one, CONTINUE, 6);
		await shot(one, 'tab_loaded_again');
		await tap(one, SKIP, 4);
		await tap(one, MARKED, 0);
		check(await until(one, /chapter="greenlight"/) >= 0 && one.said.length === 1, "two tabs: loaded again, it goes on from the second's step");
		await v.leave();
	},
	async refused() {
		const v = new Visitor('refused');
		let page = await v.open({ refuse: true });
		await tap(page, NEW, 6);
		await tap(page, SKIP, 4);
		await tap(page, BUTTON, 8);
		check(await save(page) === '' && page.said.length === 0, 'localStorage refused: nothing in it, and the game plays on');
		check(!(await early(page, /"lunch": 1/)), 'localStorage refused: a few seconds later the slow copy is there');
		await tap(page, [798, 35], 1.5);
		await shot(page, 'refused_menu');
		await v.close(page);
		page = await v.open({ refuse: true });
		await tap(page, CONTINUE, 5);
		await tap(page, BUTTON, 8);
		check(!(await early(page, /"lunch": 2/)), 'localStorage refused: and Continue goes on from it');
		await v.leave();
	},
	won: () => win('won', (v, page) => v.close(page)),
	async killed() {
		const v = new Visitor('killed');
		let page = await v.open({ late: true });
		await tap(page, NEW, 6);
		await tap(page, SKIP, 4);
		await tap(page, BUTTON, 0);
		check(await until(page, /"lunch": 1/) >= 0, 'killed: a step in the opening, and localStorage has it');
		await wait(0.1);
		await v.kill();
		page = await v.open({ bare: true });
		check(!/"lunch": 1/.test(await save(page)), 'killed: the browser had not put that on the disk');
		await v.close(page);
		page = await v.open();
		check(/"lunch": 1/.test(await save(page)), 'killed: the step is there again');
		await tap(page, CONTINUE, 5);
		await tap(page, BUTTON, 0);
		check(await until(page, /"lunch": 2/) >= 0, 'killed: and Continue goes on from it');
		await v.leave();
		await win('killed', async v => {
			await wait(0.3);
			await v.kill();
			const page = await v.open({ bare: true });
			const left = await save(page, CAMPAIGN_KEY);
			check(/"lead": "vig"/.test(left) && !/"won": \{/.test(left), 'killed: without the page\'s own copy the run is there and the win is not');
			await v.close(page);
		}, { slow: 6 });
	},
	async saves() {
		const v = new Visitor('saves');
		const with_save = async (name, how) => {
			let page = await v.open();
			await page.evaluate(([k, t]) => localStorage.setItem(k, t), [CAMPAIGN_KEY, fs.readFileSync(new URL(`qa_saves/${name}.cfg`, import.meta.url), 'utf8').replace('rev=99', 'rev=' + Date.now())]);
			await v.close(page);
			page = await v.open(how);
			await tap(page, [422, 361], 9);
			await tap(page, [147, 345], 6);       // Continue
			return page;
		};
		let page = await with_save('three_enemies');
		await run(page, 5);                       // they ambush, and go first
		await shot(page, 'three_enemies');
		let was = await health(page);
		check(was.every(h => h > 0.95), `saves: three enemies, all whole (${was.map(h => h.toFixed(2))})`);
		for (const [who, at, k] of [['Lint Gremlin, on the right', [605, 250], 2], ['Ticket Tick, on the left', [344, 278], 0]]) {
			await tap(page, [746, 194], 2);       // Attack
			await shot(page, 'three_targets_' + k);
			await tap(page, at, 4);
			const now = await health(page);
			await shot(page, 'three_hit_' + k);
			check(was.every((h, i) => i === k ? now[i] < h - 0.03 : Math.abs(now[i] - h) < 0.01), `saves: a tap on the ${who}, hits that one alone (${now.map(h => h.toFixed(2))})`);
			was = now;
		}
		await v.close(page);

		page = await with_save('two_bond_scenes');
		await shot(page, 'bonds_card');
		const plain = await look(page, CARD_WORDS, 'words'), owed = run_of(await save(page, CAMPAIGN_KEY));
		check(owed?.cash > 0 && owed.won, 'saves: the CLEAR card, with the rewards already in the save');
		await tap(page, CLEAR_ON, 3);
		check(await until(page, /"read": true,\s*"res"/, CAMPAIGN_KEY) >= 0 && /"scenes": 0/.test(await save(page, CAMPAIGN_KEY)), 'saves: past the CLEAR card, with both bond scenes to come');
		await shot(page, 'bonds_first');
		const first = await look(page, PORTRAIT, 'box');
		for (let k = 0; k < 40 && !/"scenes": 1/.test(await save(page, CAMPAIGN_KEY)); k++) await tap(page, [300, 337], 0.6);
		check(/"scenes": 1/.test(await save(page, CAMPAIGN_KEY)), 'saves: the first scene is seen, and saved as seen');
		await run(page, 0.8);
		await shot(page, 'bonds_second');
		const second = await look(page, PORTRAIT, 'box');
		check(apart(first, second) > 20, `saves: the second scene is another fox's (${apart(first, second).toFixed(0)} apart)`);
		await v.close(page);
		page = await v.open();
		await tap(page, [422, 361], 9);
		await tap(page, [147, 345], 1.5);
		await shot(page, 'bonds_second_again');
		const again = await look(page, PORTRAIT, 'box');
		check(apart(again, second) < 5 && apart(again, first) > 20, `saves: closed in the second, it's the second that comes back (${apart(again, second).toFixed(0)} from it, ${apart(again, first).toFixed(0)} from the first)`);
		for (let k = 0; k < 40 && !/"scenes": 2/.test(await save(page, CAMPAIGN_KEY)); k++) await tap(page, [300, 337], 0.6);
		check(/"scenes": 2/.test(await save(page, CAMPAIGN_KEY)) && same(run_of(await save(page, CAMPAIGN_KEY)), owed), 'saves: and is seen out, with cash, XP, levels, battles and bonds all as they were');
		await v.close(page);

		page = await with_save('two_bond_scenes', { refuse: true });
		await shot(page, 'slow_card');
		const more = await look(page, CARD_WORDS, 'words');
		check(plain < 0.001 && more > 0.02, `saves: localStorage off, the CLEAR card has more to say (${plain.toFixed(3)} of it words, then ${more.toFixed(3)})`);
		await v.leave();
	},
	async campaign() {
		const v = new Visitor('campaign');
		let page = await v.open({ late: true });
		await tap(page, [422, 361], 9);           // The campaign
		await tap(page, [290, 345], 3);           // New campaign
		await tap(page, [585, 136], 5);           // Normal
		await shot(page, 'campaign_lead');
		await tap(page, [100, 250], 0);           // Vig leads
		const took = await until(page, /"lead": "/, CAMPAIGN_KEY);
		check(took >= 0 && await early(page, /"lead": "/), `campaign: its first save is in localStorage after ${took} ms, and not in IndexedDB`);
		await v.close(page);
		page = await v.open();
		await tap(page, [422, 361], 9);
		await shot(page, 'campaign_back');
		const first = await save(page, CAMPAIGN_KEY);
		await tap(page, [147, 345], 6);           // Continue, which is only there with a run to go on with
		await shot(page, 'campaign_on');
		check(/"lead": "vig"/.test(first) && await save(page, CAMPAIGN_KEY) !== first, 'campaign: closed at once, Continue goes on from it and saves again');
		await v.leave();
	},
};
await Promise.all(Object.keys(parts).filter(k => !only || only.includes(k)).map(k => parts[k]().catch(e => check(false, `${k}: ${e.message}`))));
server.close();
console.log(fails ? `WEB CLOSE FAIL (${fails})` : 'WEB CLOSE PASS');
process.exit(fails ? 1 : 0);
