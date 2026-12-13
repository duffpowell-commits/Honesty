from contact import *
from itertools import product
def sample(r):
 return np.array([[a,b,r-a-b] for a in range(r+1) for b in range(r-a+1)])/r
def pick(f):
 return tris[f[tris].any(1)]
hand=(weights*np.isin(j,[26,27,28])).sum(1)
thumb=pick((weights*(j==26)).sum(1)>.01)
paw=pick((weights*(j==27)).sum(1)>.01)
face=pick((pos[:,1]>.515)&(pos[:,1]<.675)&(pos[:,2]>.2))
arm=pick(hand>.05)
def test(n,r=5):
 p=deformed(n)
 out=[]
 for k in [thumb,paw,arm,face]:
  X,Y,Z=(sample(r)@p[k]).reshape(-1,3).T
  d=np.sqrt((X-145)**2+np.maximum(np.abs(Y)-82,0)**2+Z**2)-9
  bars=np.sqrt((X-np.clip(X,64,145))**2+(np.abs(Y)-82)**2+Z**2)-9
  e=np.maximum(np.hypot(X,Z)-65.4,abs(Y)-94)
  if k is thumb or k is paw:out.append(d.min())
  if k is arm:out.extend([bars.min(),e.min(),d.min()])
  if k is face:out.extend([e.min(),bars.min()])
 return np.round(out,2)
if __name__=='__main__':
 for n in [0,15,21,30,38,44,49,54,61,90]:print(n,test(n,9))
