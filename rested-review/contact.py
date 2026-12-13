import gl
gl.load('../opening/grip.glb')
from gl import *
lines=[json.loads(l) for l in open("evidence/trace.txt")]
boneids=[9,10,11,26,27,5,25,0,16,28]
# off-chain joints in rest
j=np.c_[js,acc(at['JOINTS_1'])]
weights=np.c_[w,acc(at['WEIGHTS_1'])]
def deformed(n):
 m=np.array(lines[n][1:]).reshape(-1,4,3)
 x=np.broadcast_to(m[-3],(29,4,3)).copy();x[boneids]=m
 return (np.c_[pos,pos[:,0]*0+1][:,None,:]@((x[j]*weights[:,:,None,None]).sum(1))).squeeze(1)*1000
if __name__=='__main__':
 for n in [0,15,21,30,44,54,61,90,120]:
  p=deformed(n);X,Y,Z=p.T
  h=(np.abs(Y)<84)
  print('frame',n)
  for k,mask in [('thumb',(weights*(j==26)).sum(1)>.05),('paw',(weights*(j==27)).sum(1)>.05),('whole',(weights*(j==11)).sum(1)>.05),('face',pos[:,1]>.46)]:
   d=np.hypot(X-145,Z);e=np.hypot(X,Z);t=mask&h
   print(k,'grip',round(d[t].min(initial=999)-9,1),'wall',round(e[mask&(np.abs(Y)<94)].min(initial=999)-65,1),'top',round(Y[mask&(e<65)].min(initial=999)-94,1))
