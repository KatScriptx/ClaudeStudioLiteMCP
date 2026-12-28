import numpy as np, wave
rng=np.random.default_rng(234)
sr=44100
mix=np.zeros(sr*68)
def tvec(d):return np.arange(round(d*sr))/sr
def add(start,x):
 a=round(start*sr)
 mix[a:a+len(x)]+=x
def hz(n):return 440*2**((n-69)/12)
def note(at,n,d,v,style='pluck'):
 t=tvec(d)
 phase=2*np.pi*hz(n)*t
 if style=='slide': phase+=.13*np.sin(34*t)-1.1*(1-np.exp(-38*t))
 y=np.zeros_like(t)
 partials={'pluck':[1,.49,.26,.36,.15,.14,.05],'slide':[1,.22,.11,.035],'bass':[1,.39,.13],'bell':[1,.18,.34,.1]}[style]
 for j,q in enumerate(partials):
  y+=q*np.sin(phase*(j+1.0003*j*j+1)*(.9999 if style!='bell' else 1+j*.023))*np.exp(-t*(j+1)*1.7/d)
 env=np.minimum(1,t*(35 if style=='slide' else 290))*np.minimum(1,(d-t)*18)
 if style=='pluck': y+=rng.normal(size=len(t))*.18*np.exp(-130*t)
 add(at,v*y*env)
beat=.625
chords=[(48,[67,60,64,69]),(45,[67,60,64,69]),(41,[69,60,65,72]),(43,[67,62,65,71]),(40,[67,64,67,71]),(45,[69,60,64,69]),(38,[69,62,65,72]),(43,[67,62,65,71])]
mel=[[76,79,81,79],[76,72,69],[69,72,76,77],[74,71],[71,74,76],[81,79,76],[74,77,81,84],[83,79,74],[79,81,84],[81,76,72],[77,76,72,69],[71,74],[76,79,83],[81,76],[77,81,79,77],[74,71]]
for bar in range(16):
 base=bar*2.5
 bass,ch=chords[bar%8]
 for b,v in [(0,.065),(1,.031),(1.54,.056),(2.53,.053),(3,.024),(3.53,.05)]:
  for j,n in enumerate(ch if b%1==0 else ch[::-1]):
   note(base+b*beat+j*.011,n,.43 if b%1 else .57,v,'pluck')
 for b,n in [(0,bass),(2,bass+7)]:note(base+b*beat,n,.9,.128,'bass')
 for b in range(8):
  t=tvec(.087)
  add(base+b*beat/2,np.diff(rng.normal(size=len(t)+1))*.012*np.exp(-49*t))
 for j,n in enumerate(mel[bar]):
  a=base+[.03,.79,1.26,1.61][j]
  note(a,n,.63 if j==0 else .45,.088,'slide')
  note(a+.19,n,.38,.017,'slide')
mix[:40*sr]=.84*np.tanh(1.7*mix[:40*sr])
t=tvec(18)
surf=np.zeros(len(t))
for width,v in [(6,.052),(55,.064),(500,.053),(1400,.03)]:
 y=rng.normal(size=len(t)+width)
 y=np.cumsum(y)
 surf+=(y[width:]-y[:-width])*v/np.sqrt(width)
env=.58+.28*np.sin(2*np.pi*t/6)+.1*np.sin(2*np.pi*t/3+.6)+.079*np.sin(2*np.pi*t/9)
add(41,surf*env*np.minimum(1,np.minimum(t,18-t)*5))
for i,ns in enumerate([[77,81,84],[81,74],[88],[76,79,84,88],[60,55],[72,76,79,84,88,91],[84,88,91],[69,72]]):
 for j,n in enumerate(ns):note(60+i+j*.076,n,.13 if i==2 else .36,.21,'bell')
 if i in [0,1,5]:
  t=tvec(.6);add(60+i,rng.normal(size=len(t))*.043*np.sin(np.pi*t/.6)**3)
with wave.open('MiningUI/Tidepool.wav','wb') as w:
 w.setparams((1,2,sr,0,'NONE','NONE'))
 w.writeframes((np.clip(mix,-1,1)*30500).astype('<i2').tobytes())
