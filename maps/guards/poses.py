import numpy as np
from math import atan2, asin, degrees, radians
from rig import rx, ry, rz
def loc(parent, want):
    R=parent.T@want; return (degrees(atan2(-R[1,2],R[2,2])),degrees(asin(max(-1,min(1,R[0,2])))),degrees(atan2(-R[0,1],R[0,0])))
W=lambda yaw,pitch=0,roll=0: ry(radians(yaw))@rx(radians(pitch))@rz(radians(roll))
def dragon():
    B=W(58); N=W(38,-60); M_=W(-8,-76); H=W(-62,-3); T1=W(100,-4); T2=W(150,-10); T3=W(196,-16); T4=W(236,-10)
    p={"B":loc(np.eye(3),B),"N":loc(B,N),"M":loc(N,M_),"H":loc(M_,H),"J":(1,0,0),"T1":loc(B,T1),"T2":loc(T1,T2),"T3":loc(T2,T3),"T4":loc(T3,T4),"FL":(84,0,0,-1,-1,3),"BL":(84,0,0,-1,-1,1)}
    p["WI"]=WING[0]; p["WO"]=WING[1]; return p
def wing(phi, down, fold):
    # arm points back along the body, the skin hangs down beside it, the outer half is folded over like paper
    f,t=radians(phi),radians(down); x=np.array([.12,-np.sin(t),np.cos(t)]); x/=np.linalg.norm(x); z=np.array([np.cos(f),-np.sin(f),0]); z-=x*(z@x); z/=np.linalg.norm(z); y=np.cross(z,x)
    return loc(np.eye(3),np.stack([x,y,z],1)),(0,0,-fold)
WING=wing(70,8,172)
SLEEP={
"BrambleBear":({"B":(0,68,7),"H":(-12,-118,0,4.6,-3.4,1.5),"J":(-1,0,0),"T1":(-10,50,0),"FL":(84,4,0,0,0,3),"FL1":(84,10,0,.6,-.2,2),"BL":(84,4,0,.3,0,1.5),"BL1":(84,-18,0,1,-.2,0)},-4.9),
"SunLion":({"B":(0,68,6),"H":(-4,-112,0,4.6,-.4,2.4),"J":(-1,0,0),"T1":(-22,58,0,0,-4.2,0),"T2":(-38,64,0),"FL":(84,4,0,0,0,3),"FL1":(84,8,0,.4,-.2,2),"BL":(84,4,0,0,0,1.5),"BL1":(84,-18,0,1,-.2,0)},-5.3),
"FrostMammoth":({"B":(0,62,5),"H":(4,-98,0,4.2,-2,1.5),"J":(-1,0,0),"K1":(-4,0,0),"K2":(44,-16,0),"K3":(50,-24,0),"T1":(0,50,0),"FL":(84,4,0,0,0,3),"FL1":(84,6,0,.4,0,2),"BL":(84,4,0,0,0,1.5),"BL1":(84,-16,0,1,0,0)},-5.2),
"EmberDragon":(dragon(),-5.9),
}

SLEEP.update({
"Bull":({"B":(0,66,6),"H":(-14,-108,0,4.4,-3.6,2),"J":(-1,0,0),"T1":(0,40,0),"FL":(84,4,0,0,0,2),"FL1":(84,8,0,.4,-.2,1.4),"BL":(84,4,0,0,0,1),"BL1":(84,-14,0,.8,-.2,0)},-4.7),
"Gorilla":({"B":(-7,60,5),"H":(-4,-92,0,3.6,-5.4,1),"J":(-1,0,0),"FL":(84,14,0,-.8,-5.4,5),"FL1":(84,4,0,-.4,-5.6,5),"BL":(84,10,0,0,0,2),"BL1":(84,-6,0,0,0,2)},-6.5),
"Crocodile":({"B":(0,62,0),"H":(0,-52,0),"J":(-1,0,0),"T1":(0,42,0),"T2":(0,48,0),"T3":(0,46,0),"FL":(0,-20,24,0,1,0),"BL":(0,20,24,0,1,0)},-1.7),
})
