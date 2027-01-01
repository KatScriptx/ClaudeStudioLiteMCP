import sys,numpy as np
from PIL import Image,ImageDraw
from collections import defaultdict
SZ=[(2,2,1),(1.25,1.25,1.25),(1,2,1),(1,2,1),(1,2,1),(1,2,1)]
COL=[(104,92,70),(226,186,130),(128,112,84),(128,112,84),(84,74,58),(84,74,58)]
fr=defaultdict(lambda:defaultdict(dict))
for l in open('/tmp/lab.txt'):
    p=l.split()
    if not p: continue
    if p[0]=='S': print(l.strip()); continue
    v=list(map(float,p[4:])); fr[p[1]][int(p[2])][int(p[3])-1]=(np.array(v[:3]),np.array(v[3:]).reshape(3,3))
FACES=[((0,1,3,2),(-1,0,0)),((4,6,7,5),(1,0,0)),((0,4,5,1),(0,-1,0)),((2,3,7,6),(0,1,0)),((0,2,6,4),(0,0,-1)),((1,5,7,3),(0,0,1))]
def cam(az,el):
    a,e=np.radians(az),np.radians(el); f=np.array([-np.sin(a)*np.cos(e),-np.sin(e),-np.cos(a)*np.cos(e)]); r=np.cross(f,(0,1,0)); r/=np.linalg.norm(r); return r,np.cross(r,f),f
def render(fm,az,el,W=150,H=190,k=23):
    r,u,f=cam(az,el); im=Image.new('RGB',(W,H),(190,194,198)); d=ImageDraw.Draw(im); c=fm[0][0]*np.array((1,0,1)); P=lambda w:(W/2+np.dot(w-c,r)*k,H-46-np.dot(w-c,u)*k)
    # floor grid, fixed in the world
    x0,z0=np.floor(c[0]),np.floor(c[2])
    for i in range(-4,5):
        for a,b in (((x0+i,0,z0-4),(x0+i,0,z0+5)),((x0-4,0,z0+i),(x0+5,0,z0+i))):
            g=(150,154,158) if round(a[0] if a[0]==b[0] else a[2])%2==0 else (176,180,184); d.line([P(np.array(a)),P(np.array(b))],fill=g)
    q=[]
    boxes=[(fm[i][0],fm[i][1],SZ[i],COL[i],i) for i in range(6)]
    gp,gr=fm[6]; boxes+=[(gp+gr@np.array((0,-.3,-.75)),gr,(.2,.24,4.2),(60,44,36),6),(gp+gr@np.array((0,-.5,1.3)),gr,(.2,.42,1.1),(92,58,38),6),(gp+gr@np.array((0,-.16,-4.1)),gr,(.06,.12,1.7),(225,228,232),6)]
    hp,hr=fm[1]; boxes+=[(hp+hr@np.array((0,.36,0)),hr,(1.9,.12,1.9),(70,78,74),7),(hp+hr@np.array((0,.62,0)),hr,(1.4,.45,1.4),(70,78,74),7),(hp+hr@np.array((0,.05,-.64)),hr,(.8,.16,.04),(20,16,14),7)]
    for i in(4,5): p,R=fm[i]; boxes.append((p+R@np.array((0,-.78,-.05)),R,(1.06,.46,1.14),(36,28,24) if i==4 else (70,50,40),i))
    L=np.array((.35,.8,.48))
    for p,R,s,col,_ in boxes:
        C=[p+R@(np.array((x,y,z))*np.array(s)/2) for x in(-1,1) for y in(-1,1) for z in(-1,1)]
        for idx,n in FACES:
            n=R@np.array(n,float)
            if np.dot(n,f)>=0: continue
            pts=[C[i] for i in idx]; q.append((np.dot(sum(pts)/4,f),[P(w) for w in pts],tuple(int(min(255,v*(.55+.5*max(0,np.dot(n,L))))) for v in col)))
    for _,pts,c2 in sorted(q,key=lambda a:-a[0]): d.polygon([tuple(p) for p in pts],fill=c2,outline=tuple(int(v*.7) for v in c2))
    return im
def sheet(names,out,every=3,az=-60,el=12,start=0,cols=15,W=150,H=190):
    rows=[]
    for n in names:
        k=sorted(fr[n])[start::every]; ims=[render(fr[n][i],az,el,W,H) for i in k]
        for a in range(0,len(ims),cols): rows.append((n if a==0 else '',ims[a:a+cols]))
    o=Image.new('RGB',(cols*W,len(rows)*H),(190,194,198)); d=ImageDraw.Draw(o)
    for y,(n,ims) in enumerate(rows):
        for x,i in enumerate(ims): o.paste(i,(x*W,y*H))
        if n: d.text((4,y*H+4),n,fill=(0,0,0))
    o.save(out)
if __name__=='__main__':

    sheet(['turn90','turn180','charge'],'/tmp/l2.png',3,az=-60)

    sheet(['strafe','sneak','back'],'/tmp/l4.png',4,az=-150)
