// Loses the connection while the web build downloads, in a real browser, and looks at what the player is left with.
// (Duff asked for a download that recovers. Before web/shell.html, the loading bar just stood still for ever.)
//   node tools/web_retry_check.mjs <web build folder> <chrome or chrome-headless-shell>
// Needs playwright-core, as web_close_check.mjs does. SHOTS=<folder> saves pictures, ONLY=<part,part> runs some.
//   quiet     The game's data stops coming halfway, with the connection still open. After about 20 seconds there's a Retry
//             button, a tap on it asks for that file afresh, and the game starts.
//   cut       The connection is cut halfway through the engine: Retry at once, and the game starts.
//   headers   The server takes the question and never answers it: Retry.
//   back      Cut, and then the phone says it's online again: it retries by itself, with no tap.
//   refused   The server has no such file: Godot's own four tries, then Retry and not only an error.
//   slow      A trickle that takes longer than 20 seconds but never stops: no Retry, and the game starts.
//   asleep    The page is in the background while nothing comes for 25 seconds: nothing is given up on.
// To see it fail, run it on an export with html/custom_html_shell="" in export_presets.cfg.
// Last line: WEB RETRY PASS or WEB RETRY FAIL.
import { createRequire } from 'module'; import http from 'http'; import fs from 'fs'; import path from 'path';
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT_CORE || 'playwright-core');
const [dir, exe] = process.argv.slice(2), only = process.env.ONLY ? process.env.ONLY.split(',') : null;
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
const wait = s => new Promise(ok => setTimeout(ok, s * 1000));
let fails = 0, checks = 0;
const check = (ok, what) => { console.log((ok ? 'PASS  ' : 'FAIL  ') + what); checks++; fails += ok ? 0 : 1; };

// A server of its own for each part. `trouble(name, res, file)` answers a request itself, or returns false to have it served.
async function visit(trouble, part) {
	const asked = [];
	const server = http.createServer((q, r) => {
		const name = q.url === '/' ? 'index.html' : path.normalize(q.url.split('?')[0]).replace(/^\/+/, ''), file = path.join(dir, name);
		if (!fs.existsSync(file)) { r.writeHead(404); return r.end(); }
		asked.push({ name, fresh: /no-cache/.test(q.headers['cache-control'] || '') });
		const head = { 'Content-Type': TYPES[path.extname(name)] || 'application/octet-stream', 'Content-Length': fs.statSync(file).size, 'Cache-Control': 'max-age=600' };
		if (trouble(name, r, file, head)) return;
		r.writeHead(200, head);
		fs.createReadStream(file).pipe(r);
	});
	await new Promise(ok => server.listen(0, ok));
	const browser = await chromium.launch({ executablePath: exe, args: ['--disable-dev-shm-usage', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	const context = await browser.newContext({ viewport: { width: 422, height: 195 }, hasTouch: true }), page = await context.newPage();
	const v = {
		page, context, asked,
		times: name => asked.filter(a => a.name === name).length,
		go: () => page.goto(`http://127.0.0.1:${server.address().port}/`),
		retry: page.getByRole('button', { name: 'Retry' }),
		sees: secs => v.retry.waitFor({ state: 'visible', timeout: secs * 1000 }).then(() => true, () => false),
		// The loading page takes itself away once the game has started.
		starts: secs => page.waitForFunction(() => !document.getElementById('status'), null, { timeout: secs * 1000 }).then(() => true, () => false),
		shot: name => process.env.SHOTS && page.screenshot({ path: path.join(process.env.SHOTS, `${name}.png`) }),
	};
	try { await part(v); } finally { await browser.close(); server.closeAllConnections(); server.close(); }
}
// Sends the first half, then does `then`. Only the first time the file is asked for, so that a retry finds it well.
function half(which, then) {
	let done = false;
	return (name, r, file, head) => {
		if (name !== which || done) return false;
		done = true;
		r.writeHead(200, head);
		fs.createReadStream(file, { end: head['Content-Length'] >> 1 }).on('end', () => then(r)).pipe(r, { end: false });
		return true;
	};
}
const PCK = 'index.pck', WASM = 'index.wasm';
async function taps(v, what, file) {
	const box = await v.retry.boundingBox();
	check(box.height >= 44 && box.y >= 0 && box.y + box.height <= 195, `${what}: the button is on the screen and big enough for a thumb (${Math.round(box.height)} high)`);
	await v.retry.tap();
	check(await v.starts(120), `${what}: a tap on it, and the game starts`);
	const again = v.asked.filter(a => a.name === file).at(-1);
	check(v.times(file) === 2 && again.fresh, `${what}: that file was asked for once more, and not from the browser's own copy`);
	check(await v.page.evaluate(() => !history.state?.again), `${what}: and the next visit is an ordinary one`);
}
const parts = {
	quiet: () => visit(half(PCK, () => {}), async v => {
		await v.go();
		const began = Date.now();
		check(await v.sees(60), 'quiet: there is a Retry button');
		check(Date.now() - began > 19000, `quiet: and not before 20 seconds of nothing (${Math.round((Date.now() - began) / 1000)} s)`);
		await v.shot('quiet');
		await taps(v, 'quiet', PCK);
	}),
	cut: () => visit(half(WASM, r => setTimeout(() => r.destroy(), 500)), async v => {
		await v.go();
		check(await v.sees(15), 'cut: there is a Retry button, with no 20 seconds to wait');
		await taps(v, 'cut', WASM);
	}),
	headers: () => { let first = true; return visit(name => name === PCK && first && !(first = false), async v => {
		await v.go();
		check(await v.sees(60), 'headers: no answer at all, and there is a Retry button');
		await taps(v, 'headers', PCK);
	}); },
	back: () => visit(half(PCK, r => setTimeout(() => r.destroy(), 500)), async v => {
		await v.go();
		check(await v.sees(15), 'back: cut, and there is a Retry button');
		await v.context.setOffline(true); await wait(1);
		check(await v.retry.isVisible(), 'back: offline, it stays');
		await v.context.setOffline(false);
		check(await v.starts(120), 'back: online again, the game starts by itself');
	}),
	refused: () => { let left = 4; return visit((name, r) => name === PCK && left > 0 && (left--, r.writeHead(503), r.end(), true), async v => {
		await v.go();
		check(await v.sees(30), 'refused: after the loader\'s own tries there is a Retry button');
		check(v.times(PCK) === 4, `refused: it had tried ${v.times(PCK)} times`);
		await v.retry.tap();
		check(await v.starts(120), 'refused: a tap on it, and the game starts');
	}); },
	slow: () => visit((name, r, file, head) => {
		if (name !== WASM) return false;
		const all = fs.readFileSync(file), step = Math.ceil(all.length / 30);
		r.writeHead(200, head);
		let at = 0;
		const tick = setInterval(() => { r.write(all.subarray(at, at += step)); if (at >= all.length) { clearInterval(tick); r.end(); } }, 1000);
		return true;
	}, async v => {
		await v.go();
		check(await v.starts(150) && !await v.retry.isVisible(), 'slow: 30 seconds of a trickle, no Retry, and the game starts');
	}),
	asleep: () => { let more; return visit(half(PCK, r => { more = r; }), async v => {
		await v.page.addInitScript(() => Object.defineProperty(document, 'hidden', { get: () => window.asleep !== false }));
		await v.go();
		await wait(27);
		check(more && !await v.retry.isVisible(), 'asleep: 25 seconds of nothing in the background, and no Retry');
		await v.page.evaluate(() => { window.asleep = false; });
		await wait(5);
		check(!await v.retry.isVisible(), 'asleep: back in front, it gets its 20 seconds like any other');
		check(await v.sees(40), 'asleep: and with still nothing, there is a Retry button');
	}); },
};
const run = Object.keys(parts).filter(k => !only || only.includes(k)), unknown = (only || []).filter(k => !Object.hasOwn(parts, k));
if (unknown.length) { console.log(`WEB RETRY FAIL (no such part: ${unknown.join(', ')})`); process.exit(1); }
for (const k of run) {
	const before = checks;
	await parts[k]().catch(e => check(false, `${k}: ${e.message}`));
	if (checks === before) check(false, `${k}: it checked nothing`);
}
console.log(fails || !checks ? `WEB RETRY FAIL (${fails} of ${checks})` : 'WEB RETRY PASS');
process.exit(fails || !checks ? 1 : 0);
