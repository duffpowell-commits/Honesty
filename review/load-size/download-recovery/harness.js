// Runs Godot 4.8's own web Preloader (copied verbatim from the exported index.js) against the server.
process.on('unhandledRejection', (e) => console.log('  (browser would log only: Uncaught in promise: ' + e.message + ')'));
const Preloader = require('./preloader_from_index_js.js');
const SIZE = 3 * 1024 * 1024;
async function trial(path) {
  const p = new Preloader();
  const t0 = Date.now();
  const watchdog = new Promise((r) => setTimeout(() => r('NO RESULT after 20 s (silent stall: no error, no retry)'), 20000));
  const run = p.loadPromise('http://127.0.0.1:8765' + path, SIZE).then((buf) => `loaded ${buf.byteLength} bytes`, (e) => `error: ${e.message}`);
  const out = await Promise.race([run, watchdog]);
  console.log(`${path.padEnd(11)} ${out}  (${((Date.now() - t0) / 1000).toFixed(1)} s)`);
}
(async () => { for (const p of ['/ok', '/fail-once', '/reset', '/stall']) await trial(p); process.exit(0); })();
