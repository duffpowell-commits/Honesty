from analyze import *
index=digits&(Z>183)&(Y<-91)
group=digits&(~index)
def rot(arr,mask,angle,pivot,start,end):
 off=arr-np.array(pivot)
 fac=smooth((-Y-start)/(end-start))*mask
 return ((off@turn(np.array([0,0,1]),angle).T-off)*fac[:,None]).astype('f')
def actions():
 t=smooth((-Y-30)/65)*thumb
 th=np.column_stack([-38*t,22*t,-9*t])
 opp=np.column_stack([16*t,-15*t,-2*t])
 idx=rot(source,index,-12,[456,-100,190],87,145)
 bend=rot(source,group,-25,[475,-100,140],85,155)
 return [a.astype('f')*.001 for a in [th,opp,idx,bend]]
def evalgrip(i,values):
 off=sum(v*d for v,d in zip(values,actions()))
 p=deform(i,pos+off)
 for name,m in [('thumb',thumb),('index',index),('group',group),('palm',palm)]:
  u=p[m]
  d=np.hypot(u[:,0],u[:,2])
  print(name,round(float(d.min()),2),u[d.argmin()].round(2),round(float(u[d<70,1].min(initial=300)),2))
if __name__=='__main__':
 for i in [25,66]:evalgrip(i,[1,1,1,1])
