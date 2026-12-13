"""Run from rested-review. Rebuild an independent copy from the pinned opening proof."""
from gl import *
import subprocess
source=subprocess.check_output(["git","show","48c5ca17e42f60ce1f3f842ed0600a64a56c13e2:opening/grip.glb"])
assert hashlib.sha256(source).hexdigest()=="50f07ec36d6d624bec1b94071d467058bb87d8d2afbfadb72a0f80bd31783a01"
import gl,tempfile
with tempfile.NamedTemporaryFile() as f:
 f.write(source)
 f.flush()
 gl.load(f.name)
from gl import *
weights=np.c_[w,acc(at['WEIGHTS_1'])]
def smooth(v):
 t=np.clip(v,0,1)
 return t*t*(3-2*t)
for side,a in [(1,9),(-1,13)]:
 shoulder,elbow,wrist=np.linalg.inv(ib[[a,a+1,a+2]])[:,:3,3]
 d=(wrist-elbow)/np.linalg.norm(wrist-elbow)
 s=(pos-elbow)@d
 dist=np.linalg.norm(pos-elbow-s[:,None]*d,axis=1)
 mask=(dist<.119)&(s>-.118)&(s<.227)&(pos[:,0]*side>.215)
 print(side,mask.sum(),w[mask].sum(1).min(),weights[mask,4:].max())
 blend=smooth((s+.118)/.056)*smooth((.227-s)/.055)*mask
 lower=smooth((s+.052)/.105)
 for i in np.where(blend>0)[0]:
  v=np.bincount(js[i],weights=w[i],minlength=len(names))*(1.-blend[i])
  v[a]+=blend[i]*(1.-lower[i]);v[a+1]+=blend[i]*lower[i]
  k=np.argsort(-v)[:4]
  js[i]=k;w[i]=v[k]/v[k].sum()
Path('rebuilt.glb').write_bytes(src[:len(src)-len(binbuf)]+binbuf)
