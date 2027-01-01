INK='#0a0a1e'
SPARK=lambda x,y,s:f'<path d="M{x} {y-s}L{x+s*.28} {y-s*.28}L{x+s} {y}L{x+s*.28} {y+s*.28}L{x} {y+s}L{x-s*.28} {y+s*.28}L{x-s} {y}L{x-s*.28} {y-s*.28}Z" fill="#fff"/>'
def wrap(sil,body): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256"><g fill="{INK}" stroke="{INK}" stroke-width="18" stroke-linejoin="round">{sil}</g><g stroke="{INK}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round">{body}</g></svg>'
P=lambda pts,f,extra='':f'<polygon points="{pts}" fill="{f}" {extra}/>'
def lerp(a,b,t): return (a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
def quad(A,B,C,D,u0,v0,u1,v1):
    f=lambda u,v:lerp(lerp(A,B,u),lerp(D,C,u),v)
    return ' '.join(f'{x:.1f},{y:.1f}' for x,y in (f(u0,v0),f(u1,v0),f(u1,v1),f(u0,v1)))
def crate(pl,pd,pt,fl,fd,ft,paw,glow=None):
    # front A B C D, side B E F C, top
    A,B,C,D=(30,92),(154,112),(154,232),(30,202); E,F=(226,76),(226,186); G=(104,58)
    s=P('30,92 104,58 226,76 226,186 154,232 30,202',INK)
    b=P(quad(A,B,C,D,0,0,1,1),pl)+P(quad(B,E,F,C,0,0,1,1),pd)+P('30,92 104,58 226,76 154,112',pt)
    for v in (.36,.66): b+=P(quad(A,B,C,D,0,v-.012,1,v+.012),INK,'stroke="none"')+P(quad(B,E,F,C,0,v-.012,1,v+.012),INK,'stroke="none"')
    for q,f in (((A,B,C,D),fl),((B,E,F,C),fd)):
        b+=P(quad(*q,0,.82,1,1),f)+P(quad(*q,0,0,1,.2),f)+P(quad(*q,0,0,.17,1),f)+P(quad(*q,.83,0,1,1),f)
    # top planks and frame
    T=(A,G,E,B)
    for v in (.35,.65): b+=P(quad(*T,0,v-.01,1,v+.01),INK,'stroke="none"')
    b+=P(quad(*T,0,0,.2,1),ft)+P(quad(*T,.8,0,1,1),ft)+P(quad(*T,0,0,1,.14),ft)+P(quad(*T,0,.86,1,1),ft)
    # paw on the front
    c=lambda u,v:lerp(lerp(A,B,u),lerp(D,C,u),v)
    for u,v,rx,ry in ((.5,.66,17,13),(.33,.47,6.5,9),(.44,.38,6.5,9.5),(.57,.385,6.5,9.5),(.68,.49,6.5,9)):
        x,y=c(u,v); b+=f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{rx}" ry="{ry}" fill="{paw}" stroke-width="3.5"/>'
    b+=f'<g stroke="none">{SPARK(50,106,19)}</g>'
    return wrap(s,b)
open('crate_wood.svg','w').write(crate('#c07a3c','#8f5226','#dc9a57','#8a4d24','#673618','#a9642f','#ffe2b0'))
open('crate_gold.svg','w').write(crate('#8a35d6','#5f1fa6','#a957ee','#ffc42e','#e08c10','#ffe17a','#fff0c0'))
# potion
glass='M104 72 L104 104 C66 120 44 148 44 180 C44 218 80 238 128 238 C176 238 212 218 212 180 C212 148 190 120 152 104 L152 72 Z'
liq='M52 160 C80 148 104 170 132 160 C160 150 182 152 204 160 C214 210 180 230 128 230 C76 230 42 210 52 160 Z'
body=f'<path d="{glass}" fill="#cdefff"/><path d="{liq}" fill="#6a4bea" stroke="none"/><path d="M52 160 C80 148 104 170 132 160 C160 150 182 152 204 160 C200 172 176 166 148 174 C118 182 86 168 51 176 Z" fill="#a48bff" stroke="none"/>'
body+=f'<path d="{glass}" fill="none"/>'
body+='<rect x="92" y="58" width="72" height="20" rx="6" fill="#ffc42e"/><path d="M106 20 L150 20 L146 58 L110 58 Z" fill="#b9773c"/><path d="M106 20 L122 20 L122 58 L110 58 Z" fill="#dca065" stroke="none"/><path d="M106 20 L150 20 L146 58 L110 58 Z" fill="none"/>'
def Z(x,y,s): return f'<path d="M{x} {y}H{x+s}L{x+s*.38} {y+s*.78}H{x+s}V{y+s*1.08}H{x-s*.06}V{y+s*.84}L{x+s*.55} {y+s*.28}H{x}Z" fill="#fff" stroke-width="4"/>'
body+=Z(92,178,34)+Z(138,186,26)
body+=f'<path d="M66 150 C72 134 84 124 98 118" stroke="#fff" stroke-width="9" fill="none"/><g stroke="none">{SPARK(182,140,13)}</g>'
open('potion.svg','w').write(wrap(f'<path d="{glass}"/><rect x="92" y="58" width="72" height="20"/><path d="M106 20 L150 20 L146 58 L110 58 Z"/>',body))
# fence pen with a plus
b='';s=''
for y in (112,166): s+=f'<rect x="22" y="{y}" width="212" height="26"/>'; b+=f'<rect x="22" y="{y}" width="212" height="26" rx="4" fill="#b9733a"/><rect x="25" y="{y+3}" width="206" height="8" fill="#dc9a57" stroke="none"/>'
for x in (34,104,174):
    p=f'M{x} 84 L{x+24} 58 L{x+48} 84 V226 H{x} Z'; s+=f'<path d="{p}"/>'
    b+=f'<path d="{p}" fill="#c98345"/><path d="M{x+2} 85 L{x+24} 62 V224 H{x+2} Z" fill="#e6a765" stroke="none"/><path d="{p}" fill="none"/>'
plus='M176 20 H206 V48 H234 V78 H206 V106 H176 V78 H148 V48 H176 Z'
s+=f'<path d="{plus}"/>'; b+=f'<path d="{plus}" fill="#4cc72e" stroke-width="6"/><path d="M180 24 H202 V52 H230 V62 H152 V52 H180 Z" fill="#9cf06c" stroke="none"/><g stroke="none">{SPARK(58,84,15)}</g>'
open('bigpen.svg','w').write(wrap(s,b))
