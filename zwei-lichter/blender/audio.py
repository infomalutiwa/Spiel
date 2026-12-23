# synthesised sound effects and music -> game/assets/audio/*.ogg
import numpy as np, subprocess, os, wave, sys
SR=44100; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets/audio'); os.makedirs(OUT,exist_ok=True); rng=np.random.default_rng(3)
def t(d): return np.arange(int(SR*d))/SR
def env(d,a=.005,p=2.0): x=t(d); return np.minimum(1,x/a)*(1-x/d)**p
def noise(d): return rng.uniform(-1,1,int(SR*d))
def filt(x,lo,hi):
    f=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/SR); f*=1/(1+(lo/np.maximum(q,1))**4)/(1+(q/hi)**4); return np.fft.irfft(f,len(x))
def sweep(f0,f1,d,shape='sin'):
    x=t(d); f=f0*(f1/f0)**(x/d); ph=2*np.pi*np.cumsum(f)/SR; return np.sin(ph) if shape=='sin' else np.sign(np.sin(ph))*.4 if shape=='sq' else np.sin(ph+1.5*np.sin(ph))
def bell(f,d,b=1.0): x=t(d); return sum(a*np.sin(2*np.pi*f*m*x)*np.exp(-x*k*b) for m,a,k in [(1,1,5),(2.0,.5,8),(3.01,.25,12),(4.2,.12,18)])
def mix(*L):
    n=max(int(o*SR)+len(x) for o,x in L); r=np.zeros(n)
    for o,x in L: i=int(o*SR); r[i:i+len(x)]+=x
    return r
def verb(x,d=1.2,w=.25):
    ir=noise(d)*np.exp(-t(d)*5); ir=filt(ir,200,6000); n=len(x)+len(ir); y=np.fft.irfft(np.fft.rfft(x,n)*np.fft.rfft(ir,n),n); y/=np.abs(y).max()+1e-9; r=np.zeros(n); r[:len(x)]=x; return r*(1-w)+y*w*np.abs(x).max()
def save(n,x,g=.8,q=4,st=False):
    x=x/(np.abs(x).max()+1e-9)*g; ch=2 if st else 1; d=(x.T if st else x); d=(np.clip(d,-1,1)*32767).astype('<i2'); w=wave.open('/tmp/_a.wav','wb'); w.setnchannels(ch); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes()); w.close()
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/_a.wav','-c:a','libvorbis','-q:a',str(q),f'{OUT}/{n}.ogg'],check=True)
E=env
S={
 'swing':filt(noise(.22),700,4200)*E(.22,.05,1.6), 'bow':mix((0,sweep(700,180,.12,'fm')*E(.12)),(0,filt(noise(.18),1500,7000)*E(.18)*.6)),
 'hit':mix((0,sweep(320,70,.16)*E(.16)),(0,filt(noise(.12),900,6000)*E(.12,.002,3)*.8)), 'crit':mix((0,sweep(480,60,.25)*E(.25)),(0,filt(noise(.2),1200,9000)*E(.2,.002,3)),(.0,bell(1400,.4)*.4)),
 'step':filt(noise(.09),200,1400)*E(.09,.004,3), 'jump':sweep(260,620,.16)*E(.16,.01), 'land':mix((0,sweep(170,60,.16)*E(.16)),(0,filt(noise(.1),200,1500)*E(.1)*.5)), 'dash':filt(noise(.28),500,5200)*E(.28,.04,1.4)+.25*sweep(900,300,.28)*E(.28),
 'shot':sweep(880,420,.18,'fm')*E(.18), 'boom':mix((0,sweep(140,32,.6)*E(.6,.003,1.8)),(0,filt(noise(.5),60,1800)*E(.5,.003,2.4)*.9)), 'zap':filt(noise(.35),900,9000)*E(.35,.002,2)*(np.sign(np.sin(2*np.pi*57*t(.35)))*.5+.7), 'freeze':mix(*[(i*.035,bell(1700+i*310,.45)*.5) for i in range(6)]),
 'skill':mix((0,sweep(300,1100,.35,'fm')*E(.35,.03)),(0,filt(noise(.4),900,7000)*E(.4,.08)*.5)), 'band':mix((0,bell(784,.6)),(.06,bell(1175,.6)),(.12,bell(1568,.7))), 'ult':verb(mix((0,sweep(90,700,.8,'fm')*E(.8,.4,1)),(.1,bell(523,1.2)),(.2,bell(784,1.2)),(.3,bell(1047,1.4)),(.55,filt(noise(.6),100,3000)*E(.6)*.8)),1.4,.3),
 'duo':verb(mix((0,bell(660,.6)),(.05,bell(990,.6)),(.0,filt(noise(.3),300,5000)*E(.3)*.8),(.0,sweep(200,50,.4)*E(.4))),.8), 'hurt':mix((0,sweep(260,120,.22,'fm')*E(.22)),(0,filt(noise(.1),300,3000)*E(.1)*.7)), 'down':verb(mix((0,bell(440,.8)),(.2,bell(349,.8)),(.4,bell(262,1.2)))), 'revive':verb(mix(*[(i*.08,bell(f,.9)) for i,f in enumerate([523,659,784,1047])])),
 'perfect':verb(mix((0,bell(1568,.7)),(.05,bell(2093,.7))),.7), 'heal':mix(*[(i*.06,bell(f,.5)) for i,f in enumerate([659,784,988])]), 'coin':mix((0,bell(1568,.18,3)),(.05,bell(2093,.28,2))), 'heart':mix((0,bell(880,.3)),(.09,bell(1175,.4))), 'item':mix(*[(i*.07,bell(f,.5)) for i,f in enumerate([784,988,1319])]), 'rare':verb(mix(*[(i*.09,bell(f,.9)) for i,f in enumerate([659,831,988,1319,1661])]),1.4,.35), 'level':verb(mix(*[(i*.1,bell(f,1.1)) for i,f in enumerate([523,659,784,1047,1319])]),1.4,.35),
 'alert':sweep(500,900,.14,'fm')*E(.14), 'die':mix((0,sweep(420,60,.4,'fm')*E(.4)),(.05,filt(noise(.4),600,5000)*E(.4)*.6),(.12,bell(1319,.5)*.4)), 'roar':verb(mix((0,filt(noise(1.1),60,900)*E(1.1,.12,1.2)*1.4),(0,sweep(130,58,1.1,'fm')*E(1.1,.1,1.2)*(1+.4*np.sin(2*np.pi*31*t(1.1))))),1,.3),
 'chop':mix((0,sweep(210,90,.12)*E(.12)),(0,filt(noise(.07),800,4000)*E(.07))), 'mine':mix((0,bell(1900,.25,2)*.7),(0,filt(noise(.08),1500,8000)*E(.08))), 'build':mix((0,sweep(180,80,.14)*E(.14)),(.13,sweep(220,100,.14)*E(.14)),(.27,bell(988,.5)*.5)), 'chest':verb(mix((0,filt(noise(.2),200,1500)*E(.2,.05)*.7),*[(.15+i*.07,bell(f,.8)) for i,f in enumerate([523,784,1047,1568])]),1.0,.3),
 'boat':verb(mix((0,filt(noise(.9),300,2600)*E(.9,.3,1.3)),(.1,bell(392,1)),(.25,bell(587,1))),.9), 'light':verb(mix(*[(i*.13,bell(f,1.8,.6)) for i,f in enumerate([262,392,523,659,784,1047,1319])]),2.2,.45), 'click':bell(1200,.07,6), 'open':mix((0,sweep(500,760,.09)*E(.09)),(.05,bell(1047,.15,4)*.5)), 'no':mix((0,sweep(240,200,.1,'fm')*E(.1)),(.1,sweep(200,160,.12,'fm')*E(.12)))}
if 'music' not in sys.argv:
    for k,v in S.items(): save(k,v,.75)
# ------- music: chords per bar, soft pads, plucks, drums
def nf(m): return 440*2**((m-69)/12)
def pad(m,d):
    x=t(d); f=nf(m); a=np.minimum(1,x/(.35*d))*np.minimum(1,(d-x)/(.25*d)); return sum(np.sin(2*np.pi*f*k*x*(1+dt)+p)*g for k,g in [(1,1),(2,.28),(3,.10)] for dt,p in [(.0015,0),(-.0015,1)])*a*.5
def pluck(m,d=.9,b=1.): return bell(nf(m),d,b)
def flute(m,d): x=t(d); v=1+.006*np.sin(2*np.pi*5.2*x)*np.minimum(1,x/.3); ph=2*np.pi*nf(m)*np.cumsum(v)/SR; return (np.sin(ph)+.22*np.sin(2*ph)+.05*filt(noise(d),1500,5000))*np.minimum(1,x/.06)*np.minimum(1,(d-x)/.10)
def stab(m,d): x=t(d); f=nf(m); return filt(sum(np.sin(2*np.pi*f*k*x)/k for k in range(1,9)),40,2600)*np.minimum(1,x/.01)*np.exp(-x*4)
def track(name,bpm,ch,scale,seed,lead,drums=0,bass=1,arp=1,swing=0,g=.7):
    r=np.random.default_rng(seed); b=60/bpm; bars=len(ch); N=int(SR*b*4*bars); M=np.zeros((2,N))
    def add(o,x,v,p=0.0):
        i=np.arange(len(x))+int(o*SR); i%=N; np.add.at(M[0],i,x*v*(1-max(0,p))); np.add.at(M[1],i,x*v*(1+min(0,p)))
    mot=[int(r.integers(0,5)) for _ in range(4)]
    for k,(root,ty) in enumerate(ch):
        o=k*b*4; tri=[root,root+(3 if ty=='m' else 4),root+7]+([root+(10 if ty=='m' else 11)] if k%2 else [])
        for j,m in enumerate(tri): add(o,pad(m+(12 if m<55 else 0),b*4.4),.16,(-.5,.5,0,.2)[j])
        if bass:
            for q in ([0,2] if not drums else [0,1.5,2,3] if drums==1 else [0,.5,1,1.5,2,2.5,3,3.5]): add(o+q*b,stab(root-12 if root>=48 else root,b*.9)*1.0,.24)
        if arp:
            P=tri+[tri[1]+12,tri[0]+12]
            for q in range(8): 
                if r.random()<.82: add(o+(q*.5+(swing if q%2 else 0))*b,pluck(P[(q*2+k)%len(P)]+12,1.0),.10,((q%4)-1.5)*.4)
        if lead and k%8<6:
            q=0
            while q<4:
                L=float(r.choice([.5,1,1,1.5,2])); L=min(L,4-q)
                if r.random()<.8:
                    step=mot[int(q)%4]+int(r.integers(-1,2)); cand=[m for m in range(67,87) if (m-scale[0])%12 in scale[1]]; near=[m for m in cand if (m-root)%12 in [(x-root)%12 for x in tri]] if q%2==0 else cand; m=near[int(np.clip(len(near)//2-2+step,0,len(near)-1))]; add(o+q*b,(flute(m,L*b*.95) if lead==1 else pluck(m,1.4,.7)),.12 if lead==1 else .2,.1)
                q+=L
        if drums:
            for q in np.arange(0,4,.5):
                if q in (0,2) or (drums==2 and q in (1.5,3.5)): add(o+q*b,sweep(130,42,.22)*E(.22,.002,1.6),.55)
                if q in (1,3): add(o+q*b,filt(noise(.16),500,6500)*E(.16,.001,2.6)+.5*sweep(240,140,.1)[:int(.1*SR)].tolist().__len__()*0,.26)
                add(o+q*b,filt(noise(.05),6000,14000)*E(.05,.001,3),.10,.3)
            if drums==2 and k%4==3:
                for q in (3,3.25,3.5,3.75): add(o+q*b,sweep(200-q*20,70,.2)*E(.2),.35,(q-3.4)*2)
    # circular reverb keeps the loop seamless
    ir=noise(2.2)*np.exp(-t(2.2)*3); ir=filt(ir,250,5000); H=np.fft.rfft(np.pad(ir,(0,N-len(ir)))) if N>len(ir) else None; ir2=np.roll(ir,500)
    H2=np.fft.rfft(np.pad(ir2,(0,N-len(ir)))); w=.012; out=np.stack([M[0]+w*np.fft.irfft(np.fft.rfft(M[0])*H,N),M[1]+w*np.fft.irfft(np.fft.rfft(M[1])*H2,N)]); save(name,out,g,2,True)
MAJ=[0,2,4,5,7,9,11]; MIN=[0,2,3,5,7,8,10]; PEN=[0,2,4,7,9]
track('m_home',76,[(48,'M'),(53,'M'),(57,'m'),(55,'M'),(48,'M'),(52,'m'),(53,'M'),(55,'M')]*2,(60,PEN),4,2,swing=.08)
track('m_day',92,[(50,'M'),(57,'M'),(59,'m'),(55,'M'),(50,'M'),(54,'m'),(55,'M'),(57,'M')]*2,(62,PEN),11,1)
track('m_cold',80,[(57,'m'),(53,'M'),(48,'M'),(55,'M'),(57,'m'),(52,'m'),(53,'M'),(55,'M')]*2,(57,[0,2,3,7,10]),21,2)
track('m_dark',74,[(50,'m'),(46,'M'),(53,'M'),(48,'M'),(50,'m'),(55,'m'),(46,'M'),(57,'m')]*2,(62,MIN),31,1)
track('m_fight',132,[(50,'m'),(50,'m'),(46,'M'),(48,'M'),(50,'m'),(55,'m'),(46,'M'),(57,'M')]*2,(62,MIN),41,1,1)
track('m_boss',152,[(52,'m'),(52,'m'),(48,'M'),(50,'M'),(52,'m'),(57,'m'),(48,'M'),(59,'M')]*2,(64,[0,2,3,5,7,8,11]),51,1,2)
