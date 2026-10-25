
import numpy as np, cv2, sys
sys.path.insert(0,"/home/user/tab/tasks/c6cc5a96-77ad-4f08-9251-6e05a8bb45fb")
import dummy
IDC={"head":(1,0,0),"torso":(0,1,0),"armA":(0,0,1),"armB":(1,1,0),"legA":(1,0,1),"legB":(0,1,1)}
def _r(pose,yaw,pitch,px,**kw):
    im,pt=dummy.render(pose,yaw=yaw,pitch=pitch,px=px,**kw); return np.asarray(im).astype(np.float32)/255,pt
def sprite(pose,yaw=0.0,pitch=0.1,px=120,style="grey",pad=None,light=(0.35,0.55,1.0),rimcol=(1.0,0.45,0.1),hotcol=(1.0,0.93,0.75),body=(0.62,0.62,0.65),rimdir=(1,-1)):
    """returns dict(body=RGBA, rim=RGBA (separate glow layer), pts) ; style grey | ink"""
    pad=pad or int(px*0.35)
    if style=="grey":
        a,pt=_r(pose,yaw,pitch,px,color=body,amb=0.34,light=light)
    else:
        a,pt=_r(pose,yaw,pitch,px,color=(0.24,0.14,0.11),amb=0.22,light=light)
    ids,_=_r(pose,yaw,pitch,px,color=(0,0,0),amb=1.0,partcol=IDC)
    a=np.pad(a,((pad,pad),(pad,pad),(0,0))); ids=np.pad(ids,((pad,pad),(pad,pad),(0,0)))
    al=a[...,3]
    # part-separation lines: where the part id changes inside the silhouette
    idq=(ids[...,0]>0.5)*1+(ids[...,1]>0.5)*2+(ids[...,2]>0.5)*4
    e=np.zeros(al.shape,np.float32)
    for dy,dx in ((0,1),(1,0),(1,1),(1,-1)):
        sh=np.roll(np.roll(idq,dy,0),dx,1); sa=np.roll(np.roll(al,dy,0),dx,1)
        e=np.maximum(e,((sh!=idq)&(al>0.5)&(sa>0.5)).astype(np.float32))
    k=max(1,int(round(px/(45 if style=='ink' else 90))))
    e=cv2.dilate(e,np.ones((k,k),np.uint8)); e=cv2.GaussianBlur(e,(0,0),0.6)
    # 2D rim: silhouette minus shifted silhouette (light from rimdir side)
    s=max(2,int(px*(0.075 if style=='ink' else 0.05)))
    M=np.float32([[1,0,-rimdir[0]*s],[0,1,-rimdir[1]*s]])
    sh=cv2.warpAffine(al,M,(al.shape[1],al.shape[0]))
    rim=np.clip(al-sh,0,1)
    ero=cv2.erode(al,np.ones((3,3),np.uint8),iterations=max(1,px//70)); edge=np.clip(al-ero,0,1)
    out=a.copy()
    if style=="grey":
        col=out[...,:3]*(1-0.65*e[...,None])          # dark seams between limbs
        out[...,:3]=col
        rimL=np.dstack([np.ones_like(al)[...,None]*np.array(rimcol,np.float32)[None,None],np.clip(rim*1.2+0.35*edge,0,1)])
    else:
        col=out[...,:3]
        col=col*(1-e[...,None])+np.array((1.0,0.52,0.14),np.float32)*e[...,None]   # ember seams = limb separation
        col=col*(1-rim[...,None])+np.array(hotcol,np.float32)*rim[...,None]     # hot rim on the lit side
        col=col*(1-0.55*edge[...,None]*(1-rim[...,None]))+np.array(rimcol,np.float32)*0.55*edge[...,None]*(1-rim[...,None])
        out[...,:3]=col
        g=cv2.GaussianBlur(np.clip(rim+0.5*edge,0,1),(0,0),max(2,px*0.06))
        rimL=np.dstack([np.ones_like(al)[...,None]*np.array(rimcol,np.float32)[None,None],np.clip(g*1.3,0,0.9)])
    pts={kk:(v[0]+pad,v[1]+pad) for kk,v in pt.items()}
    return dict(body=out,glow=rimL,pts=pts)
