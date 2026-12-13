from pathlib import Path
from playwright.sync_api import sync_playwright
from http.server import SimpleHTTPRequestHandler,ThreadingHTTPServer
from functools import partial
import threading,time
class Static(SimpleHTTPRequestHandler):
 def do_GET(self):
  if self.path=="/favicon.ico":self.send_response(204);self.end_headers()
  else:super().do_GET()
 def log_message(self,*a): pass
h=ThreadingHTTPServer(("127.0.0.1",0),partial(Static,directory="web"))
threading.Thread(target=h.serve_forever,daemon=True).start()
with sync_playwright() as pw:
 b=pw.chromium.launch(headless=True,executable_path='/usr/bin/chromium',args=['--enable-unsafe-swiftshader'])
 page=b.new_page(viewport={'width':390,'height':844},has_touch=True,is_mobile=True,device_scale_factor=1)
 print('Chromium',b.version,flush=True)
 log=[]
 start=time.time()
 def write(msg):
  print(round(time.time()-start,2),msg,flush=True)
  log.append(msg)
 page.on("console",lambda e:write(e.text[:240]))
 page.on("pageerror",lambda e:write("pageerror "+str(e)[:220]))
 def expect(key,timeout=65):
  deadline=time.time()+timeout
  while not any(key in text for text in log):
   if time.time()>deadline:raise ValueError(key)
   page.wait_for_timeout(80)
  log.clear()
 def shot(name):
  page.screenshot(path='shots/'+name+'.png',timeout=45000)
 def tap(x,y):
  write('tap %d,%d'%(x,y))
  page.touchscreen.tap(x,y)
 page.goto('http://127.0.0.1:%d/'%h.server_port)
 expect('phase=0')
 page.wait_for_timeout(1900)
 shot('first')
 print(page.locator("canvas").bounding_box(),flush=True)
 tap(176,662)
 expect('phase=1')
 page.wait_for_timeout(1900)
 shot('sip')
 expect('phase=2')
 page.wait_for_timeout(420)
 shot('second')
 tap(160,701)
 expect('phase=3')
 expect('HANDOFF skipped=false planted=true closed=true exits=1')
 shot('return')
 tap(70,659)
 expect('phase=0')
 page.wait_for_timeout(400)
 tap(155,333)
 expect('phase=1')
 page.wait_for_timeout(1500)
 tap(341,33)
 expect('HANDOFF skipped=true planted=true closed=true exits=1')
 page.wait_for_timeout(1200)
 shot('skip')
 tap(70,659)
 expect('phase=0')
 page.set_viewport_size({'width':844,'height':390})
 page.wait_for_timeout(1250)
 shot('wide')
 tap(792,28)
 expect('HANDOFF skipped=true planted=true closed=true exits=1')
 shot('wide-skip')
 print('PASS touch',flush=True)
 b.close()
h.shutdown()
