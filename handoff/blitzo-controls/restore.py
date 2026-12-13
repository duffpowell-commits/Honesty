"""Restore a byte-exact derivative WITHOUT new art, credits, NumPy or Blender."""
import hashlib, struct, zlib
from pathlib import Path
base=Path(__file__).resolve().parent
master=base.parents[1]/'Blitzo-35k-KinemIQ-talking.glb'
src=master.read_bytes()
if hashlib.sha256(src).hexdigest()!='0c776d022da5f4f5a97c38f5ebd027995565d6f115b4c46a9bfb9cfddfddb802':
 raise ValueError('Wrong original')
patch=zlib.decompress((base/'controls.delta.zlib').read_bytes())
def start(b):
 return 28+struct.unpack_from('<I',b,12)[0]
blob=patch[:start(patch)]+src[start(src):]+patch[start(patch):]
digest=hashlib.sha256(blob).hexdigest()
if digest!='b44a7fe354f8646e7b9bc1b0f1a3230cb4a884e98c2af6e1c6dd92692ecc7bd8':
 raise ValueError('Derivative hash mismatch')
with open('Blitzo-controls-v1.glb','xb') as f:
 f.write(blob)
print(len(blob),digest)
