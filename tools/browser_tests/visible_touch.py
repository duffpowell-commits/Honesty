"""Check the rendered Godot 4.8 web export with ordinary Chromium touchscreen taps."""
import argparse
import functools
import hashlib
import io
import json
import threading
import time
import zipfile
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from PIL import Image, ImageChops
from playwright.sync_api import sync_playwright

HERE = Path(__file__).resolve().parent
SIZES = {390: 844, 844: 390, 780: 360}


class ExportHandler(SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header('Cross-Origin-Opener-Policy', 'same-origin')
        self.send_header('Cross-Origin-Embedder-Policy', 'require-corp')
        super().end_headers()

    def log_message(self, *args):
        pass


def visual_difference(frame, step, labels):
    for name, x, y in step['check']:
        expected = labels[name]
        region = frame.crop((x, y, x + expected.width, y + expected.height))
        actual = region.convert('L').point(lambda value: 255 if value >= 138 else 0, '1')
        overlap = ImageChops.logical_and(actual, expected).histogram()[255]
        pixels = actual.histogram()[255] + expected.histogram()[255]
        similarity = 2 * overlap / max(pixels, 1)
        if similarity < 0.94:
            return f'{name} text mask similarity {similarity:.3f}'
    if 'context' in step:
        wanted, x, y, width, height = step['context']
        meter = frame.crop((x, y, x + width, y + height)).convert('RGB')
        # Each pip contains at least one column of solid cyan; the gaps contain none.
        lit = [any(meter.getpixel((i, j)) == (63, 230, 255) for j in range(height))
               for i in range(width)]
        count = sum(value and not previous for value, previous in zip(lit, [False] + lit))
        if count != wanted:
            return f'Context {count}, expected {wanted}'
    return None


def run_page(browser, width, url, steps, labels, output):
    height = SIZES[width]
    folder = output / str(width)
    folder.mkdir(parents=True, exist_ok=True)
    with browser.new_context(viewport={'width': width, 'height': height}, is_mobile=True,
                             has_touch=True, device_scale_factor=1) as context:
        page = context.new_page()
        page.add_init_script("""window.tapTrace = [];
            for (const type of ['pointerdown','pointerup']) {
              document.addEventListener(type, e => window.tapTrace.push(
                [type, e.clientX, e.clientY, e.target.tagName, e.timeStamp]), true);
            }""")
        page.goto(url)
        page.wait_for_selector('#status', state='hidden', timeout=90000)
        surface = page.locator('canvas').first.evaluate("""c => {
          const r = c.getBoundingClientRect();
          return {css: [r.x,r.y,r.width,r.height], backing: [c.width,c.height],
                  viewport: [innerWidth,innerHeight], dpr: devicePixelRatio,
                  fullscreen: !!document.fullscreenElement};
        }""")
        if (surface['css'] != [0, 0, width, height] or surface['backing'] != [width, height]
                or surface['viewport'] != [width, height] or surface['dpr'] != 1):
            raise AssertionError(f'Unexpected standalone canvas mapping {surface}')
        with (folder / 'trace.jsonl').open('w', buffering=1) as trace:
            print(json.dumps({'browser': browser.version, 'surface': surface}), file=trace)
            for index, step in enumerate(steps):
                deadline = time.monotonic() + 30
                while True:
                    png = page.screenshot()
                    frame = Image.open(io.BytesIO(png))
                    if frame.size != (width, height):
                        raise AssertionError(f'Unexpected screenshot size {frame.size}')
                    mismatch = visual_difference(frame, step, labels)
                    if mismatch is None:
                        break
                    if time.monotonic() >= deadline:
                        (folder / 'failure.png').write_bytes(png)
                        raise AssertionError(f'{width} step {index} {step}: {mismatch}')
                    page.wait_for_timeout(250)
                (folder / f'{index:02}.png').write_bytes(png)
                record = dict(step)
                if 'tap' in step:
                    x, y = step['tap']
                    page.evaluate('window.tapTrace.length = 0')
                    page.touchscreen.tap(x, y)
                    events = page.evaluate('window.tapTrace')
                    record['received'] = events
                    print(json.dumps(record), file=trace)
                    if [event[:4] for event in events] != [
                        ['pointerdown', x, y, 'CANVAS'], ['pointerup', x, y, 'CANVAS']
                    ]:
                        raise AssertionError(f'Unexpected input receipt {events}')
                    page.wait_for_timeout(300)
                else:
                    print(json.dumps(record), file=trace)
                if step.get('reload'):
                    page.reload()
                    page.wait_for_selector('#status', state='hidden', timeout=90000)
            print(f'PASS {width}×{height}: {len(steps)} visible checkpoints', flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('export', type=Path)
    parser.add_argument('evidence', type=Path)
    parser.add_argument('--chromium', default='/usr/bin/chromium')
    parser.add_argument('--width', nargs='+', type=int, choices=SIZES, default=list(SIZES))
    args = parser.parse_args()
    for line in (HERE / 'runtime.sha256').read_text().splitlines():
        expected, filename = line.split()
        if hashlib.sha256((args.export / filename).read_bytes()).hexdigest() != expected:
            raise ValueError(f'Frozen runtime mismatch: {filename}')
    cases = json.loads((HERE / 'cases.json').read_text())
    with zipfile.ZipFile(HERE / 'labels.zip') as archive:
        labels = {Path(name).stem: Image.open(io.BytesIO(archive.read(name))).copy()
                  for name in archive.namelist()}
    handler = functools.partial(ExportHandler, directory=str(args.export.resolve()))
    with ThreadingHTTPServer(('127.0.0.1', 0), handler) as server, sync_playwright() as pw:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        with pw.chromium.launch(executable_path=args.chromium,
                                args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader',
                                      '--disable-frame-rate-limit']) as browser:
            for width in args.width:
                run_page(browser, width, f'http://127.0.0.1:{server.server_port}/index.html',
                         cases[str(width)], labels, args.evidence)
        server.shutdown()


if __name__ == '__main__':
    main()
