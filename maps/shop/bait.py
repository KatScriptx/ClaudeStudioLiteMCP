from make import wrap, SPARK, INK
def berry(x,y,r,c,d,l):
    return (f'<circle cx="{x}" cy="{y}" r="{r}"/>',
     f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/><path d="M{x-r*.86} {y+r*.3}A{r*.92} {r*.92} 0 0 0 {x+r*.9} {y+r*.15}A{r*1.15} {r*1.1} 0 0 1 {x-r*.86} {y+r*.3}Z" fill="{d}" stroke="none"/><ellipse cx="{x-r*.36}" cy="{y-r*.42}" rx="{r*.3}" ry="{r*.19}" fill="{l}" stroke="none" transform="rotate(-32 {x-r*.36} {y-r*.42})"/><circle cx="{x}" cy="{y}" r="{r}" fill="none"/>')
def leaf(x,y,a,c,d): 
    p='M0 0C14 -34 54 -44 84 -30C76 2 40 22 0 0Z'
    return (f'<path d="{p}" transform="translate({x} {y}) rotate({a})"/>', f'<g transform="translate({x} {y}) rotate({a})"><path d="{p}" fill="{c}"/><path d="M0 0C30 -6 56 -16 84 -30C76 2 40 22 0 0Z" fill="{d}" stroke="none"/><path d="M0 0C30 -6 56 -16 84 -30" fill="none" stroke-width="3.5"/><path d="{p}" fill="none"/></g>')
def bait(cols,lf):
    L=[leaf(124,76,-4,*lf),leaf(132,78,196,*lf)]
    pos=[(84,122,40),(172,122,40),(128,112,42),(62,178,38),(194,178,38),(128,184,46)]
    B=[berry(*p,*cols[i%len(cols)]) for i,p in enumerate(pos)]
    s=''.join(a for a,_ in L+B); b=''.join(x for _,x in L+B)
    return wrap(s,b+f'<g stroke="none">{SPARK(70,106,15)}{SPARK(108,164,12)}</g>')
open('bait_berry.svg','w').write(bait([('#e8324a','#a8142f','#ffb3bd'),('#8a3fe0','#5a1fa8','#d9b8ff')],('#6fd63c','#3b9c22')))
open('bait_gold.svg','w').write(bait([('#ffc62e','#e08a0c','#fff3b8'),('#ffdf5e','#f0a31a','#fffbe0')],('#5fe0c8','#1d9c8c')))
