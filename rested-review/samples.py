from surf import *
print("Sampled surface distances in mm. Thumb to vertical grip, fingers to grip, paw to handle bars, paw to cup wall, paw to vertical grip, muzzle to cup, muzzle to handle bars.")
vals=np.array([test(i,12) for i in range(121)])
print("min across 121 frames",vals.min(0))
print("held thumb and fingers, min / max",vals[30:91,:2].min(0),vals[30:91,:2].max(0))
for i,row in enumerate(vals):print(i,*row)
print('Minimum projected distance from each hand triangle to the infinite handle axis, minus 9 mm. This also bounds distance to the shorter segment.')
def exact(p,k):
 # shortest distance to edges in XZ; assert no face contains axis
 v=p[k][:,:,[0,2]]-[145.,0]
 d=np.roll(v,-1,axis=1)-v
 side=(v[:,:,0]*d[:,:,1]-v[:,:,1]*d[:,:,0])
 assert not ((side.min(1)>0)|(side.max(1)<0)).any()
 t=np.clip(-(v*d).sum(2)/np.maximum((d*d).sum(2),1.e-14),0,1)
 return np.linalg.norm(v+t[:,:,None]*d,axis=2).min()-9
gaps=[]
for i in range(121):
 v=deformed(i)
 gaps.append([exact(v,t) for t in [thumb,paw,arm]])
gaps=np.array(gaps)
print('min',gaps.min(0),'held max',gaps[30:91].max(0))
