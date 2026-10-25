
import numpy as np, math
def Rx(a): c,s=math.cos(a),math.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def Ry(a): c,s=math.cos(a),math.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def Rz(a): c,s=math.cos(a),math.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def eul(p,y,r): return Ry(math.radians(y))@Rx(math.radians(p))@Rz(math.radians(r))
def CF(x,y,z,*r):
    M=np.eye(4); M[:3,3]=[x,y,z]
    if r: M[:3,:3]=np.array(r).reshape(3,3)
    return M
def rot4(R,t=(0,0,0)): M=np.eye(4); M[:3,:3]=R; M[:3,3]=t; return M
inv=np.linalg.inv
QROOT=(-1,0,0,0,0,1,0,1,0); QRS=(0,0,1,0,1,0,-1,0,0); QLS=(0,0,-1,0,1,0,1,0,0)
# standard R6 motors: name -> (part0, part1, C0, C1, joint key)
MOTORS={
 'Torso':('HRP',CF(0,0,0,*QROOT),CF(0,0,0,*QROOT),'root'),
 'Head':('Torso',CF(0,1,0,*QROOT),CF(0,-0.5,0,*QROOT),'head'),
 'Right Arm':('Torso',CF(1,0.5,0,*QRS),CF(-0.5,0.5,0,*QRS),'ra'),
 'Left Arm':('Torso',CF(-1,0.5,0,*QLS),CF(0.5,0.5,0,*QLS),'la'),
 'Right Leg':('Torso',CF(1,-1,0,*QRS),CF(0.5,1,0,*QRS),'rl'),
 'Left Leg':('Torso',CF(-1,-1,0,*QLS),CF(-0.5,1,0,*QLS),'ll'),
}
ORDER=['Torso','Head','Right Arm','Left Arm','Right Leg','Left Leg']
def transform(jv,C0):
    "joint values -> Motor6D.Transform (= Pose.CFrame) for a motor with this C0"
    if len(jv)==6: p,y,r,x,h,z=jv
    else: (p,y,r),(x,h,z)=jv,(0,0,0)
    D=rot4(eul(p,y,r),(x,h,z))
    Q=rot4(C0[:3,:3])
    return inv(Q)@D@Q
def world(frame,hrp=None):
    hrp=CF(0,3,0) if hrp is None else hrp
    W={'HRP':hrp}
    for n in ORDER:
        p0,C0,C1,j=MOTORS[n]
        W[n]=W[p0]@C0@transform(frame[j],C0)@inv(C1)
    return W
REST=world({j:[0]*(6 if j=='root' else 3) for j in ['root','head','ra','la','rl','ll']})
