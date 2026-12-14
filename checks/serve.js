// Serves the extracted web build. Port 8801: normal. Port 8802: index.pck sends 4 MB, then goes silent
// (connection stays open, no error) - the Galaxy-style stall the Gate 2 loader must turn into a visible Retry.
const http = require('http'), fs = require('fs'), path = require('path');
const root = process.argv[2];
const types = { '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.pck': 'application/octet-stream' };
function handler(stall) {
  return (req, res) => {
    const name = decodeURIComponent(req.url.split('?')[0]).replace(/^\/+/, '') || 'index.html';
    const file = path.join(root, path.basename(name));
    if (!fs.existsSync(file)) { res.writeHead(404); return res.end(); }
    const size = fs.statSync(file).size;
    res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream', 'Content-Length': size,
      'Cross-Origin-Opener-Policy': 'same-origin', 'Cross-Origin-Embedder-Policy': 'require-corp', 'Cache-Control': 'no-store' });
    if (stall && file.endsWith('.pck')) {
      const fd = fs.openSync(file, 'r'); const buf = Buffer.alloc(4 * 1024 * 1024); fs.readSync(fd, buf, 0, buf.length, 0); fs.closeSync(fd);
      res.write(buf); console.log('stalled index.pck after 4 MB'); return; // never ends
    }
    fs.createReadStream(file).pipe(res);
  };
}
http.createServer(handler(false)).listen(8801, '127.0.0.1');
http.createServer(handler(true)).listen(8802, '127.0.0.1');
console.log('serving', root);
