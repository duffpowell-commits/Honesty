from contact import *
poses=[json.loads(l) for l in open("evidence/pose.txt")]
def xyz(n,mask):
 x=np.array([poses[n][k] for k in names])
 return (np.c_[pos[mask],pos[mask,0]*0+1][:,None,:]@((x[j[mask]]*weights[mask,:,None,None]).sum(1))).squeeze(1)*1000
from scipy.spatial.transform import Rotation
from scipy.spatial import cKDTree
mask=(pos[:,0]>.235)&(pos[:,1]>.020)&(pos[:,1]<.330)
a=np.where(mask)[0]
pairs=cKDTree(pos[mask]).query_pairs(.00001,output_type='ndarray')
p=xyz(61,mask)
print('near-coincident vertices (10 micron radius), pairs, peak-bend largest separation mm',len(pairs),np.max(np.linalg.norm(p[pairs[:,0]]-p[pairs[:,1]],axis=1)))
for name in ['upperarm_l','lowerarm_l','upperarm_r','lowerarm_r']:
 r=Rotation.from_matrix(np.array([x[name][:3] for x in poses]))
 a=np.degrees((r[1:]*r[:-1].inv()).magnitude())
 print(name,'maximum step degrees',a.max(),'from frame',a.argmax())
m=(pos[:,0]<-.24)&(pos[:,1]>-.25)
pts=[]
for n in range(121):
 p=xyz(n,m)
 sub=p[(p[:,2]>=350)&(p[:,2]<=740)]
 pt=sub[sub[:,1].argmin()]
 pts.append(pt)
assert min(np.array(pts)[:,1])>=23
print('Free paw lowest skinned vertex across 121 frames in desk Z range plus 6mm near-edge margin, world mm',np.min(pts,0),np.max(pts,0))
print('gap to desk top mm',min(np.array(pts)[:,1])-23,max(np.array(pts)[:,1])-23)
