from pose import *
for before in [True,False]:
 data=[]
 for i in range(133):
  (qa,qb,q),b,c,d,h=pose(i,before)
  bones=[R.from_matrix(mat@np.linalg.inv(ib[j])[:3,:3]).as_quat().tolist() for mat,j in zip([qa,qb,q],[9,10,11])]
  data.append([bones,d.tolist(),float(h),float(angle(q@(C-B),c-b)),float(np.arctan2(-q[0,1],-q[2,1]))])
 Path('mini/'+('fixed' if before else 'path')+'.json').write_text(json.dumps(data))
