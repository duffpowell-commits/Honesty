from grip import *
sets=[tris[np.any(region[tris],axis=1)] for region in [thumb,index,group,palm]]
def measure(i,values,n=10):
 p=deform(i,pos+sum(v*d for v,d in zip(values,actions())))
 Q=pose(i)[0][2]
 yaw=np.arctan2(-Q[0,1],-Q[2,1])
 if i<31 or i>99:
  rot=pose(30)[0][2];yaw=np.arctan2(-rot[0,1],-rot[2,1])
 ang=yaw+np.pi/8+np.arange(8)*np.pi/4
 axes=np.stack([np.sin(ang),np.cos(ang)])
 b=np.array([[u,v,n-u-v] for u in range(n+1) for v in range(n-u+1)])/n
 ret=[]
 for ids in sets:
  xyz=(b@p[ids]).reshape(-1,3)
  r=xyz[:,[0,2]]
  ds=np.maximum(np.abs(xyz[:,1]-220)-70,(r@axes).max(1)-35*np.cos(np.pi/8))
  db=np.maximum(np.abs(xyz[:,1]-80)-80,np.linalg.norm(r,axis=1)-70)
  ret.append([ds.min(),db.min()])
 return np.array(ret)
if __name__=='__main__':
 for i in [0,12,18,25,33,45,53,66,84,97]:
  h=pose(i)[4]
  print(i,np.round(measure(i,[1,h,h,h],8).T,2))
