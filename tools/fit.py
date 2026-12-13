from contacts import *
from functools import lru_cache
# Per-sample handle clearance solve, only for fingertip contact. No arm or skin changes.
def fit(n):
 p=deform(n,pos+actions()[0]);offsets=[deform(n,pos+act)-deform(n) for act in actions()[1:]]
 q=pose(n)[0][2];yaw=np.arctan2(-q[0,1],-q[2,1])
 if n<31 or n>99:
  rot=pose(30)[0][2];yaw=np.arctan2(-rot[0,1],-rot[2,1])
 ang=yaw+np.pi/8+np.arange(8)*np.pi/4
 axes=np.stack([np.sin(ang),np.cos(ang)])
 b=np.array([[u,v,14-u-v] for u in range(15) for v in range(15-u)])/14
 sol=[1.]
 for ids,off in zip(sets,offsets):
  ids=ids[np.linalg.norm(p[ids][:,:,[0,2]],axis=2).min(1)<65]
  a=(b@p[ids]).reshape(-1,3);d=(b@off[ids]).reshape(-1,3)
  low=0;high=1
  for _ in range(10):
   mid=(low+high)/2
   xyz=a+d*mid
   dst=np.maximum(np.abs(xyz[:,1]-220)-70,(xyz[:,[0,2]]@axes).max(1)-35*np.cos(np.pi/8)).min()
   if dst>.36:low=mid
   else:high=mid
  sol.append(low)
 return np.array(sol)
data=json.loads(Path('mini/path.json').read_text())
out=[]
for i,el in enumerate(data):
 if i<31 or i>99:el[4]=data[30][4]
 grip=fit(min(99,max(31,i)))
 grip[1:]*=el[2]
 el.append(grip.tolist())
 out.append(measure(i,grip,12))
 print(i,*np.round(grip,3),*np.round(out[-1][:,0],2),round(el[3],2),flush=True)
Path('mini/held.json').write_text(json.dumps(data))
a=np.array(out)
print('min gaps',a.min(0),'held max',a[31:100].max(0))
