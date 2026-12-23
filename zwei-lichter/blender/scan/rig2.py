import numpy as np,sys,json
import scipy.sparse as sp
o=sys.argv[1]; q=np.load(o+'/r1.npz'); V,T,N,lab,C,E=[q[k] for k in ('V','T','N','lab','C','E')]; j={k[2:]:q[k] for k in q.files if k.startswith('J_')}
A=lambda *a:np.array(a,float); x,y,z=V.T; n=len(V); H,HA,TO,AL,AR,LL,LR,SKI=range(8)
def ss(a,b,t): t=np.clip((t-a)/(b-a),0,1); return t*t*(3-2*t)
def nz(v): return v/np.linalg.norm(v)
def ax(a,deg): a=nz(A(*a)); t=np.radians(deg); K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]); return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
def fro(u,v): u,v=nz(u),nz(v); c=np.cross(u,v); return ax(c,np.degrees(np.arctan2(np.linalg.norm(c),u@v))) if np.linalg.norm(c)>1e-9 else np.eye(3)
def part(R,k):  # fraction k of a rotation
    a=np.degrees(np.arccos(np.clip((np.trace(R)-1)/2,-1,1))); v=A(R[2,1]-R[1,2],R[0,2]-R[2,0],R[1,0]-R[0,1]); return ax(v,a*k) if a>1e-3 else np.eye(3)
B=['root','hips','spine','chest','neck','head','armL','foreL','handL','finL','legL','shinL','footL','hairL','armR','foreR','handR','finR','legR','shinR','footR','hairR','hair1','hair2','hair3','cape1','cape2','cape3']+[f'sk{i}{d}' for i in (1,2) for d in ('F','FL','L','BL','B','BR','R','FR')]
ID={b:i for i,b in enumerate(B)}
j.update(root=A(0,0,.085),hair1=A(.03,.71,-.11),hair2=A(.02,.46,-.15),hair3=A(0,.2,-.2),hairL=A(.125,.74,.05),hairR=A(-.07,.72,.06),cape1=A(0,.5,-.1),cape2=A(0,.2,-.15),cape3=A(0,-.1,-.2))
SK=['F','FL','L','BL','B','BR','R','FR']; out=[A(np.sin(i*np.pi/4),0,np.cos(i*np.pi/4)) for i in range(8)]
for i,d in enumerate(SK): j['sk1'+d]=A(0,.085,.09)+out[i]*A(.13,0,.10); j['sk2'+d]=A(0,-.10,.09)+out[i]*A(.25,0,.19)
# --- weights
W=np.zeros((n,len(B)))
def add(m,**k):
    for b,w in k.items(): W[m,ID[b]]+=np.broadcast_to(w,m.shape)[m]
def ap(b0,b1): d=j[b1]-j[b0]; return ((V-j[b0])@d)/(d@d)
hd=ss(.595,.655,y); nk=ss(.545,.595,y); ch=ss(.17,.29,y); sn=ss(.05,.15,y)
core=dict(head=hd,neck=nk*(1-hd),chest=(1-nk)*ch,spine=(1-ch)*sn,hips=1-sn)
for s,L,sg in (('L',AL,1),('R',AR,-1)):
    m=lab==L; t=ap('arm'+s,'fore'+s); e=ap('fore'+s,'hand'+s); f=ap('hand'+s,'fin'+s); wa=ss(-.08,.25,t); we=ss(-.13,.13,e); wh=ss(.86,1.08,e); wf=ss(.75,1.25,f)*wh
    add(m,**{'chest':1-wa,'arm'+s:wa*(1-we),'fore'+s:we*(1-wh),'hand'+s:wh-wf,'fin'+s:wf})
    m=(lab==LL) if s=='L' else (lab==LR); t=ap('leg'+s,'shin'+s); e=ap('shin'+s,'foot'+s); wl=ss(-.12,.12,t); we=ss(-.11,.11,e); wf=ss(.90,1.04,e); add(m,**{'hips':1-wl,'leg'+s:wl*(1-we),'shin'+s:we*(1-wf),'foot'+s:wf})
m=(lab==TO)|(lab==H); shL=ss(.12,.20,x-0)*ss(.43,.50,y)*(y<.6); shR=ss(.075,.15,-x)*ss(.43,.50,y)*(y<.6); fz=1-ss(.045,.105,z); shL=shL*fz; shR=shR*fz; r=1-shL-shR
for b,w in core.items(): add(m,**{b:w*r})
add(m,armL=shL,armR=shR)
m=lab==SKI; a=np.arctan2(x,(z-.09)*1.3)%(2*np.pi)/(np.pi/4); s1=ss(.12,.02,-(-y)) if 0 else ss(-.12,-.02,-y); s2=ss(.02,.17,-y)
for b,w in core.items(): add(m,**{b:w*(1-s1)})
for i,d in enumerate(SK): w=np.clip(1-np.abs((a-i+4)%8-4),0,1); add(m,**{'sk1'+d:w*s1*(1-s2),'sk2'+d:w*s1*s2})
m=lab==HA; hf=ss(.58,.74,-(y)+1.36-.0) if 0 else ss(-.74,-.60,-y); front=ss(-.01,.06,z)*ss(.30,.45,y); lf=ss(-.02,.07,x); b2=ss(-.50,-.32,-y); b3=ss(-.24,-.08,-y)
add(m,head=1-hf,hairL=hf*front*lf,hairR=hf*front*(1-lf),hair1=hf*(1-front)*(1-b2),hair2=hf*(1-front)*(b2-b2*b3),hair3=hf*(1-front)*b2*b3)
W/=W.sum(1,keepdims=True)+1e-12
# --- cut where parts only touch
bad=np.zeros((8,8),bool)
for p,qq in ((HA,TO),(HA,AL),(HA,AR),(HA,SKI),(AL,SKI),(AR,SKI),(SKI,LL),(SKI,LR),(LL,LR),(HA,LL),(HA,LR)): bad[p,qq]=bad[qq,p]=True
yt=y[T].mean(1); lt=lab[T]; cut=np.zeros(len(T),bool)
for a_,b_ in ((0,1),(1,2),(2,0)): cut|=bad[lt[:,a_],lt[:,b_]]
cut&=yt<.62
for a_,b_ in ((0,1),(1,2),(2,0)):
    p,qq=lt[:,a_],lt[:,b_]; ar=((p==AL)|(p==AR))&(qq==TO)|((qq==AL)|(qq==AR))&(p==TO); cut|=ar&(yt<.33)
print('cut',cut.sum()); T2=T[~cut]
# fill the small openings
def loops_of(T):
    e=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]); S=set(map(tuple,e.tolist())); nx={}
    for a,b in e.tolist():
        if (b,a) not in S: nx.setdefault(b,[]).append(a)
    out=[]
    while nx:
        s=next(iter(nx)); L=[s]
        while True:
            k=nx.get(L[-1])
            if not k: break
            v=k.pop()
            if not k: del nx[L[-1]]
            if v==s: out.append(L); break
            L.append(v)
    return out
from scipy.sparse.csgraph import connected_components as cc
_g=sp.coo_matrix((np.ones(2*len(T2)),(np.r_[T2[:,0],T2[:,1]],np.r_[T2[:,1],T2[:,2]])),(n,n)); _l=cc(_g,False)[1]; _s=np.bincount(_l[T2[:,0]],minlength=_l.max()+1); T2=T2[_s[_l[T2[:,0]]]>=90]; nk0=len(T2); add_t=[]; NV=[]
for L in loops_of(T2):
    m=len(L); 
    if m<3: continue
    Q=V[L]; c=Q.mean(0); ev=np.linalg.eigvalsh(np.cov((Q-c).T)); rnd=np.sqrt(max(ev[1],0)/max(ev[2],1e-12)); r_=np.linalg.norm(Q-c,axis=1).mean(); nn=sum(np.cross(Q[k]-c,Q[(k+1)%m]-c) for k in range(m)); nn=nn/(np.linalg.norm(nn)+1e-12)
    print('loop',m,'r',round(r_,3),'round',round(float(rnd),2),'at',c.round(2),'lab',np.bincount(lab[L]))
    if m>10 and rnd>.35:
        k0=n+len(NV)
        for q_ in range(m): NV.append((L[q_],.5,L,nn*r_*.22))
        NV.append((L[0],1.,L,nn*r_*.30)); ce=k0+m
        for a in range(m): b=(a+1)%m; add_t+=[(L[a],L[b],k0+b),(L[a],k0+b,k0+a),(k0+a,k0+b,ce)]
    else:
        s0=int(np.argmax(np.linalg.norm(Q-c,axis=1))); L=L[s0:]+L[:s0]; a,b=0,m-1; a_=1
        a,b=1,m-1; add_t.append((L[0],L[1],L[b]))
        while b-a>1:
            if np.linalg.norm(V[L[a+1]]-V[L[b]])<np.linalg.norm(V[L[a]]-V[L[b-1]]): add_t.append((L[a],L[a+1],L[b])); a+=1
            else: add_t.append((L[a],L[b-1],L[b])); b-=1
if NV:
    ext=lambda X,off=False: np.concatenate([X,np.array([X[v]*(1-t)+X[l].mean(0)*t+(o_ if off else 0) for v,t,l,o_ in NV])])
    V=ext(V,True); N=ext(N); C=ext(C); W=ext(W); lab=np.r_[lab,[np.bincount(lab[l]).argmax() for v,t,l,o_ in NV]]; n=len(V); x,y,z=V.T
FT=np.array(add_t,int).reshape(-1,3); T2=np.concatenate([T2,FT]); print('holes tris',len(FT))
e=np.unique(np.sort(np.concatenate([T2[:,[0,1]],T2[:,[1,2]],T2[:,[2,0]]]),1),axis=0); G=sp.coo_matrix((np.ones(2*len(e)),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(n,n)).tocsr(); G=sp.diags(1/np.maximum(np.asarray(G.sum(1)).ravel(),1))@G
hold=(lab==HA)|(lab==H); 
for i in range(14): W=W*.5+(G@W)*.5
# --- un-pose
lum=C.mean(1); hx=(y>.68)&(y<.80)&(z>.05)&(lum<.45); eL=V[hx&(x>.03)].mean(0); eR=V[hx&(x<.03)].mean(0); d=eL-eR; print('eyes',eL.round(3),eR.round(3),int(hx.sum()))
Rh=fro(d,A(1,0,0)); Rh=ax((1,0,0),-3)@Rh
R={b:np.eye(3) for b in B}; P={}
R['spine']=ax((0,0,1),2.5); R['chest']=ax((1,0,0),7)@ax((0,0,1),3); R['neck']=ax((1,0,0),3)@ax((0,0,1),2); R['head']=Rh
for b,k in (('hair1',.55),('hair2',.3),('hair3',.15),('hairL',.6),('hairR',.6)): R[b]=part(Rh,k)
ang=[0,0,0,0,0,14,28,20]
for i,dd in enumerate(SK):
    r=ax(np.cross(out[i],A(0,-1,0)),ang[i]); R['sk1'+dd]=r; R['sk2'+dd]=r
par=dict(hips='root',spine='hips',chest='spine',neck='chest',head='neck',hairL='head',hairR='head',hair1='head',hair2='hair1',hair3='hair2',cape1='chest',cape2='cape1',cape3='cape2')
for s in 'LR': par.update({'arm'+s:'chest','fore'+s:'arm'+s,'hand'+s:'fore'+s,'fin'+s:'hand'+s,'leg'+s:'hips','shin'+s:'leg'+s,'foot'+s:'shin'+s})
for dd in SK: par['sk1'+dd]='hips'; par['sk2'+dd]='sk1'+dd
P['root']=A(0,0,0); P['hips']=A(0,j['hips'][1],0)
order=[b for b in B if b!='root' and b!='hips']
def ln(a,b): return (np.linalg.norm(j[a+'L']-j[b+'L'])+np.linalg.norm(j[a+'R']-j[b+'R']))/2
la,lf,lh,lt_,ls=ln('arm','fore'),ln('fore','hand'),ln('hand','fin'),ln('leg','shin'),ln('shin','foot')
for b in order:
    p=par[b]; P[b]=P[p]+R[p]@(j[b]-j[p]); s=b[-1]; sg=1 if s=='L' else -1; k=b[:-1]
    if b in('spine','chest'): P[b][0]=0
    if k=='arm': P[b]=A(sg*.152,(P['chest']+R['chest']@((j['armL']+j['armR'])/2-j['chest']))[1],(P['chest']+R['chest']@((j['armL']+j['armR'])/2-j['chest']))[2])
    if k=='fore': P[b]=P[p]+nz(A(sg*.052,-.236,-.004))*la; R[p]=fro(j[b]-j[p],P[b]-P[p])
    if k=='hand': P[b]=P[p]+nz(A(sg*.032,-.222,.022))*lf; R[p]=fro(j[b]-j[p],P[b]-P[p])
    if k=='fin': P[b]=P[p]+nz(A(sg*.006,-.08,.006))*lh; R[p]=fro(j[b]-j[p],P[b]-P[p]); R[b]=R[p]
    if k=='leg': P[b]=A(sg*.10,P[b][1],0)
    if k=='shin': P[b]=P[p]+nz(A(sg*.004,-.407,.010))*lt_; R[p]=fro(j[b]-j[p],P[b]-P[p])
    if k=='foot':
        P[b]=P[p]+nz(A(sg*.004,-.4,-.028))*ls; R[p]=fro(j[b]-j[p],P[b]-P[p])
        f=(lab==(LL if s=='L' else LR))&(y<-.86); X=V[f][:,[0,2]]; X=X-X.mean(0); w,v=np.linalg.eigh(X.T@X); u=v[:,1]; u=u if u[1]>0 else -u; print('foot',b,u.round(2)); R[b]=fro(A(u[0],0,u[1]),A(sg*.10,0,1))
V2=np.zeros_like(V); N2=np.zeros_like(V)
for b in B:
    w=W[:,ID[b]]
    if w.max()<=0: continue
    V2+=w[:,None]*((V-j[b])@R[b].T+P[b])
lo=[V2[(lab==l)&(y<-.8)][:,1].min() for l in (LL,LR)]; print('soles',lo)
g0=np.mean(lo); K=.885
P={b:(p-A(0,g0,0))*K if b!='root' else p*0 for b,p in P.items()}; V2=(V2-A(0,g0,0))*K
print('height',V2[:,1].max(),'hips',P['hips'],'chin..head',P['head'],'hand',P['handL'])
np.savez(o+'/r2.npz',nf=len(FT),V=V2,V0=V,T=T2,W=W,lab=lab,C=C,P=np.stack([P[b] for b in B]),B=B,par=[ID[par[b]] if b in par else -1 for b in B],Rh=Rh,jh=j['head'],Ph=P['head'],K=K)
from importlib.machinery import SourceFileLoader
