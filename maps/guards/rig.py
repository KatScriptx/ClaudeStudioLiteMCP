import re, numpy as np
from math import cos, sin, radians
S=open('rigs.txt').read()
NEW={}
for blk in open('specs.txt').read().split('@')[1:]:
    l=blk.strip().split('\n'); NEW[l[0]]=(l[1][6:],l[2][5:],'\n'.join(l[3:]))
S+=''.join('\t%s = {%s},\n'%(k,v[0]) for k,v in NEW.items())
def rx(a): c,s=cos(a),sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def ry(a): c,s=cos(a),sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def rz(a): c,s=cos(a),sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def M(R=np.eye(3),t=(0,0,0)): m=np.eye(4); m[:3,:3]=R; m[:3,3]=t; return m
def A(a): return rx(radians(a[0]))@ry(radians(a[1]))@rz(radians(a[2]))
BONES={}
for k,body in re.findall(r'\t(\w+) = \{(B = \{nil.*?\}\}),',S,re.S): BONES[k]={b:(None if p=='nil' else p.strip('"'),float(x),float(y),float(z)) for b,p,x,y,z in re.findall(r'(\w+) = \{("?\w+"?), ([-\d.]+), ([-\d.]+), ([-\d.]+)\}',body)}
REST={"EmberDragon":{"WI":(22,0,38),"WO":(0,0,-24)}}
def solve(kind,pose,bone,g,cache):
    d=BONES[kind][bone]
    if d[1]==0: g=1
    key=bone+str(g)
    if key in cache: return cache[key]
    p=np.array([g*d[1],d[2],d[3]]); a=pose.get(key) or pose.get(bone)
    cf=solve(kind,pose,d[0],g,cache) if d[0] else np.eye(4)
    if a:
        o=np.array([g*a[3],a[4],a[5]]) if len(a)>3 else np.zeros(3)
        cf=cf@M(t=p+o)@M(A((a[0],g*a[1],g*a[2])))@M(t=-p)
    cache[key]=cf; return cf
def look(a,b):
    z=-(b-a)/np.linalg.norm(b-a); x=np.cross([0,1,0],z); x/=np.linalg.norm(x); return np.stack([x,np.cross(z,x),z],1)
def parts(kind,which=0):
    out=[]
    if kind=="EmberDragon":
        for l in open('dragon.txt'):
            b,s,n,c,m,sz,cf=l.split(); v=[float(q) for q in cf.split(',')]; m4=M(np.array(v[3:]).reshape(3,3),v[:3]); g=int(s)
            out.append((b,g,n,c,[float(q) for q in sz.split(',')],np.linalg.inv(solve(kind,REST[kind],b,g,{}))@m4))
        return out
    cols=NEW[kind][1] if kind in NEW else re.search(kind+r' = \{"(M=.*?)",\s*"(M=.*?)"\}',S,re.S).groups()[which]; C=dict(re.findall(r'(\w)=(\w+)',cols))
    spec=NEW[kind][2] if kind in NEW else re.search(r'SPEC\.'+kind+r' = \[\[(.*?)\]\]',S,re.S).group(1)
    def box(b,c,x0,x1,y0,y1,z0,z1,g): out.append((b,g,c,C[c],[x1-x0,y1-y0,z1-z0],M(t=(g*(x0+x1)/2,(y0+y1)/2,(z0+z1)/2))))
    for l in spec.strip().split('\n'):
        t=l.split(); v=[float(q) for q in t[3:]]
        for g in ((1,-1) if t[0] in 'BS' else (1,)):
            if t[0] in 'bB': box(t[1],t[2],*v,g)
            else:
                a,b=np.array([g*v[0],v[1],v[2]]),np.array([g*v[3],v[4],v[5]]); out.append((t[1],g,t[2],C[t[2]],[v[6],v[7],np.linalg.norm(b-a)+.3],M(look(a,b),(a+b)/2)))
    if kind in NEW: return out
    x0,x1,top,fr,bk=[float(q) for q in re.search(kind+r' = \{([\d.]+, [\d.]+, [\d.]+, [-\d.]+, [\d.]+)\}',S).group(1).split(',')]
    for i,b in enumerate(("FL","BL")):
        z,e=(fr,0) if i==0 else (bk,.5)
        for g in (1,-1):
            box(b,"M",x0,x1,4,top+e,z-2.2,z+2.4+e,g); box(b,"D",x0+.3,x1-.2,1.4,4.6,z-1.9,z+1.9,g); box(b,"R",x0,x1+.1,3.4,4.3,z-2.3,z+2.2,g); box(b,"D",x0-.2,x1+.3,0,1.9,z-3,z+2.2,g)
            t=(x1-x0)/3
            for n in range(3): box(b,"C",x0+n*t+.1,x0+(n+1)*t-.3,0,1.1,z-3.9,z-2.8,g)
    return out
def posed(kind,pose,up,which=0):
    c={}; return [(b,n,col,sz,M(t=(0,up,0))@solve(kind,pose,b,g,c)@m) for b,g,n,col,sz,m in parts(kind,which)]
