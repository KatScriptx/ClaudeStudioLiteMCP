import math, random, wave, array
random.seed(9)
sr=44100
a=[0.]*(8*sr)
def bell(t,hz,vol=.3,d=.17):
 for ratio,amp,decay in [(1,1,1),(2.006,.3,.52),(2.71,.16,.36),(4.13,.12,.19),(1.005,.28,1)]:
  for i in range(int(6*d*decay*sr)):
   x=i/sr
   a[int(t*sr)+i]+=vol*amp*math.sin(math.tau*hz*ratio*x)*min(1,x/.003)*math.exp(-x/(decay*d))
def jingle(t):
 for j in range(7):
  bell(t+random.uniform(0,.055),random.uniform(2500,5100),.024,.048)
for i,n in enumerate([784,988,1175,1568]):
 bell(.05+i*.103,n)
jingle(.04);jingle(.36)
bell(1.55,1568,.17,.041)
bell(2.05,1175,.25,.074);bell(2.13,784,.23,.13);jingle(2.09)
for j in range(3):
 t=3.05+j*.21
 jingle(t);bell(t,392*2**(j/6),.22,.061)
for i,n in enumerate([1046,1318,1568,2093]):
 bell(4.05+i*.08,n,.24,.23)
bell(4.29,523,.24,.29);jingle(4.3)
bell(6.05,988,.22,.075);bell(6.11,1318,.24,.11)
with wave.open("MiningUI/Sleigh.wav","wb") as w:
 w.setparams((1,2,sr,0,"NONE","NONE"))
 w.writeframes(array.array("h",[int(30000*math.tanh(v*1.3)) for v in a]).tobytes())
