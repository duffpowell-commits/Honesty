from analyze import *
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
a=tris.flatten();b=tris[:,[1,2,0]].flatten()
for y in [-60,-85,-100,-115,-128,-145,-160]:
 m=reg&(Y<y)
 idx=np.where(m)[0]
 graph=coo_matrix((np.ones(len(a)),(a,b)),shape=(len(X),len(X))).tocsr()[m][:,m]
 for d in [1.0]:
  arr=source[idx];k=cKDTree(arr)
  n,labels=connected_components(graph+k.sparse_distance_matrix(k,d),directed=False)
  print(y,d,[(len(p),p.min(0).round().astype(int).tolist(),p.max(0).round().astype(int).tolist()) for p in [arr[labels==i] for i in range(n)] if len(p)>12])
