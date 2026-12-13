// Local test server: /ok serves 3 MB; /fail-once 503s the first request then serves;
// /reset sends 1 MB then destroys the socket; /stall sends 1 MB then never sends more.
const http = require('http');
const SIZE = 3 * 1024 * 1024;
const body = Buffer.alloc(SIZE, 7);
let failed = false;
http.createServer((req, res) => {
  if (req.url === '/fail-once' && !failed) { failed = true; res.writeHead(503); return res.end(); }
  res.writeHead(200, { 'Content-Length': SIZE, 'Content-Type': 'application/octet-stream' });
  if (req.url === '/ok' || req.url === '/fail-once') return res.end(body);
  res.write(body.subarray(0, 1024 * 1024));
  if (req.url === '/reset') setTimeout(() => req.socket.destroy(), 200);
  // /stall: keep the socket open and silent
}).listen(8765, () => console.log('listening'));
