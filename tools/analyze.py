from pose import *
source=pos*1000
X,Y,Z=source.T
reg=(X>360)&(Y<10)&(Y>-230)&(Z>40)
thumb=reg&(X<424)&(Y>-114)&(Z>150)
digits=reg&(~thumb)&(Y<-65)
palm=reg&(~(thumb|digits))
def deform(i,v=pos,before=False):
 (qa,qb,q),b,c,d,h=pose(i,before)
 result=v.copy()
 for j,mat,start,end in [(9,qa,A,A),(10,qb,B,b),(11,q,C,c)]:
  result+=((v-start)@mat.T+end-v)*(w*(js==j)).sum(1)[:,None]
 return (result-d)*1000
if __name__=='__main__':
 for i in [0,20,32,58,66]:
  p=deform(i)
  for name,t in [('thumb',thumb),('palm',palm),('digits',digits)]:
   v=p[t]
   print(i,name, v.min(0).round(1),v.max(0).round(1),'min radii',np.min(np.hypot(v[:,0],v[:,2])).round(1))
