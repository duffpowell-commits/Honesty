"""Reconstruct EXACT proof from the pinned original and delta without dependencies."""
import hashlib,struct,sys,base64,zlib
from pathlib import Path
src=Path(sys.argv[1]).read_bytes()
assert hashlib.sha256(src).hexdigest()=='c18d92b13ca65fff8d7729afeba64892538c5912ebccc3d663dbab0b7bbe7564'
delta=zlib.decompress(base64.b64decode(Path(__file__).with_name("torque.patch.b64").read_bytes()))
def start(blob): return 28+struct.unpack_from('<I',blob,12)[0]
out=delta[:start(delta)]+src[start(src):]+delta[start(delta):]
assert hashlib.sha256(out).hexdigest()=='071f6f9e93ff7dbcd7e2c336380587070a143601f9b8c8a4aa6c1bf9bcc3d98b'
with open('Torque-35k-closeup-test.glb','xb') as f:f.write(out)
print('Verified',len(out),hashlib.sha256(out).hexdigest())
