import numpy as np
from scipy.spatial.transform import Rotation as R
from gl import *
A,B,C=[np.linalg.inv(ib[i])[:3,3] for i in [9,10,11]]
l=np.linalg.norm(B-A);r=np.linalg.norm(C-B)
def unit(v):return v/np.linalg.norm(v)
def angle(a,b):return np.rad2deg(np.arccos(np.clip(unit(a)@unit(b),-1,1)))
def align(a,b):
 a=unit(a);b=unit(b);v=np.cross(a,b)
 return R.from_rotvec(unit(v)*np.arccos(np.clip(a@b,-1,1))).as_matrix()
def turn(axis,deg):return R.from_rotvec(unit(axis)*np.deg2rad(deg)).as_matrix()
def smooth(t):
 x=np.clip(t,0,1);return x*x*(3-2*x)
def ease(x,amount=.45):
 # Blend cubic and quintic ease, retaining the original contact endpoints.
 u=np.clip(x,0,1)
 return (1-amount)*smooth(u)+amount*u**3*(10-15*u+6*u*u)
def pose(n,before=False):
 t=n/30
 hold=smooth((n-18)/10.8)*(1-ease((n-101)/12,.65))
 # Draw back 2 mm before reaching. Keep the paw still until release is complete.
 reach=ease((n-2)/16,.25)-.032*np.sin(np.pi*np.clip(n/5,0,1))**2
 reach*=1-ease((n-113)/19)
 # Start the transfer during lift, leaving the downstroke and sheet dwell intact.
 travel=ease((n-37)/18,.35)*(1-ease((n-76)/17,.35))
 lift=ease((n-31)/13,.65)*(1-smooth((t-1.87)/.23))
 lift+=ease((n-69.6)/9.4)*(1-ease((n-88)/12,.8))
 pad=np.array([.19,-.035,.395])
 dock=np.array([.40,-.035,.361])
 center=dock+(pad-dock)*travel+np.array([0,.0002*travel+.031*lift,0])
 # Solve the original wrist orientation before lowering the IK target.
 lower=np.array([0,.0248*travel,0])
 target=center+[0,.233,0]+lower
 contact=np.array([.391,-.128,.149])
 # point hand along forearm with modest pronation
 def hinge(c):
  u=unit(c-A);d=np.linalg.norm(c-A)
  h=(l*l-r*r+d*d)/(2*d)
  pole=np.array([.32,-1.,-.37])
  return A+u*h+unit(pole-u*(u@pole))*np.sqrt(max(0,l*l-h*h))
 q=turn(np.array([1.,0,0]),-90.)
 target+=np.array([.003,.005,-.066])*(1-reach)
 for _ in range(18):
  c=target+q@(C-contact)
  b=hinge(c)
  up=np.array([0,1,0])
  fwd=unit(c-b);fwd=unit(np.array([fwd[0],.145*np.hypot(fwd[0],fwd[2]),fwd[2]]))
  xx=unit(np.cross(up,fwd));zz=np.cross(fwd,xx)
  q=np.stack([xx,-fwd,zz],axis=1)@turn(np.array([0,0,1.]),-23.)@turn(np.array([1.,0,0]),8.)
 if travel>0:
  # Turn the hand and die together to clear the thumb at the lower target.
  q=turn(np.array([0.,1.,0.]),5.5*travel)@q
  c=target-lower+q@(C-contact)
  b=hinge(c)
 if before:
  q=turn(np.array([1.,0,0]),-90.)
  c=target-lower+q@(C-contact);b=hinge(c)
 qa=align(B-A,b-A)
 qb=align(C-B,c-b)
 twist=R.from_matrix(q@qb.T).as_quat();axis=unit(c-b)
 deg=np.rad2deg(2*np.arctan2(twist[:3]@axis,twist[3]))
 deg=(deg+180)%360-180
 qb=turn(axis,deg*.85)@qb
 qa=turn(b-A,deg*.35)@qa
 return [qa,qb,q],b,c,center,hold
if __name__=='__main__':
 for before in [True,False]:
  for i in [0,25,48,58,66,88,104,132]:
   (qa,qb,q),b,c,d,h=pose(i,before)
   print(i,'shoulder',round(angle(B-A,b-A),1),'elbow',np.round(b,3),'wrist',np.round(c,3),'wrist bend',round(angle(q@(C-B),c-b),2),'length',round(np.linalg.norm(c-b),3))
