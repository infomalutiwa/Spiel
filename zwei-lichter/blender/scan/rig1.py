# labels + skin weights + un-posing, scan space. out: r1.npz
import numpy as np,sys,time,fast_simplification as fs
from PIL import Image; from scipy.spatial import cKDTree
import scipy.sparse as sp; from scipy.sparse.csgraph import dijkstra
o=sys.argv[1]; z=np.load(o+'/w.npz'); HV,HC,HT=z['V'].astype(float),z['C']/255,z['T']
# the face gets more triangles: blow it up before reducing, shrink it back afterwards
fc=np.array([.032,.715,.085]); rr=np.linspace(0,3,6001); rp=rr+1.9*np.where(rr<.07,rr,.07+.05*np.tanh((rr-.07)/.05))
def warp(X,a,b): d=X-fc; r=np.linalg.norm(d,axis=1)+1e-9; return fc+d*(np.interp(r,a,b)/r)[:,None]
V,T=fs.simplify(warp(HV,rr,rp).astype(np.float32),HT.astype(np.int32),target_count=int(sys.argv[2]) if len(sys.argv)>2 else 84000,agg=3); V=warp(V.astype(float),rp,rr); T=T.astype(int); n=len(V)
kd=cKDTree(HV); C=HC[kd.query(V,8,workers=4)[1]].mean(1); bl=C[:,2]-(C[:,0]+C[:,1])/2; wm=C[:,0]-C[:,2]
A=lambda *a:np.array(a,float); x,y,zz=V.T
J={'armR':A(-.128,.535,.012),'foreR':A(-.158,.245,-.002),'handR':A(-.345,.035,.05),'finR':A(-.385,-.02,.065),'armL':A(.178,.535,.015),'foreL':A(.166,.235,-.005),'handL':A(.297,.0,.010),'finL':A(.335,-.055,-.01),
'legR':A(-.105,.0,.075),'shinR':A(-.071,-.40,.072),'footR':A(-.040,-.815,.035),'legL':A(.095,.0,.090),'shinL':A(.064,-.40,.158),'footL':A(.114,-.815,-.005),
'hips':A(0,.035,.085),'spine':A(.0,.13,.092),'chest':A(.010,.26,.090),'neck':A(.031,.575,.012),'head':A(.029,.645,.004)}
def seg(P,a,b):
    d=b-a; t=((P-a)@d)/(d@d); return t,np.linalg.norm(P-a-np.clip(t,0,1)[:,None]*d,axis=1)
L=dict(head=0,hair=1,torso=2,armL=3,armR=4,legL=5,legR=6,skirt=7); sd=np.full(n,-1)
def put(k,m): sd[m&(sd<0)]=L[k]
for s in 'LR':
    a,e,h,f=[J[b+s] for b in ('arm','fore','hand','fin')]; tip=f+(f-h)*1.6
    m=np.zeros(n,bool)
    for p,q,r in ((a*.6+e*.4,e,.052),(e,h,.052),(h,f,.05),(f,tip,.06)): m|=(seg(V,p,q)[1]<r)
    m&=(wm>.17)|((y<.05)&(wm>.14)); m&=zz>-.09; put('arm'+s,m)
legd=np.minimum(*[np.minimum(seg(V,J['leg'+s],J['shin'+s])[1],seg(V,J['shin'+s],J['foot'+s])[1]) for s in 'LR'])
put('legL',(y<-.27)&np.where(y<-.84,x>.0385,np.where(y<-.75,x>.05,(y<-.45)&(x>.03)|(y>-.45)&(x>-.012)&(zz>.13)|(x>.02)))); put('legR',(y<-.27)&(sd<0)&np.where(y<-.84,x<.034,x<.012)); 
for s in 'LR': t,d=seg(V,J['leg'+s],J['shin'+s]); put('leg'+s,(y<-.05)&(d<.088)&(wm>.12)&(zz>0))
put('skirt',(y<-.02)&(y>-.3)&(legd>.125)&(wm<.17))
put('hair',((zz<-.12)&(y>.02))|((np.abs(x-.02)>.26)&(y>.12)&(zz<.02))|(y>.86)|((y>.55)&(zz<-.1)))
for c in (A(.065,.54,.141),A(.08,.5,.177),A(-.084,.62,.079),A(.091,.62,.091),A(-.057,.54,.114),A(.124,.46,.215),A(.128,.36,.2)): put('hair',np.linalg.norm(V-c,axis=1)<.022)
put('head',(x>-.02)&(x<.07)&(y>.64)&(y<.755)&(zz>.07)); put('torso',(x>-.02)&(x<.03)&(y>.08)&(y<.6)&(zz>-.07)); put('torso',(np.hypot(x-.033,zz-.01)<.055)&(y>.56)&(y<.64)&(zz>-.05))
# geodesic propagation, colour steps and creases cost extra
E=np.unique(np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1),axis=0); a,b=E.T
fn=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); N=np.zeros_like(V)
for k in range(3): np.add.at(N,T[:,k],fn)
N/=np.linalg.norm(N,axis=1)[:,None]+1e-12; d=V[b]-V[a]; ln=np.linalg.norm(d,axis=1)+1e-9
conc=np.clip(((N[b]-N[a])*-d).sum(1)/ln,0,2); cd=np.abs(wm[a]-wm[b])+np.abs(C[a]-C[b]).max(1)*.5; w=ln*(1+14*conc+30*cd)
G=sp.coo_matrix((np.r_[w,w],(np.r_[a,b],np.r_[b,a])),(n,n)).tocsr(); D=np.stack([dijkstra(G,indices=np.where(sd==i)[0],min_only=True) for i in range(8)],1); lab=D.argmin(1)
lab[~np.isfinite(D.min(1))]=1
from scipy.sparse.csgraph import connected_components as cc
for _ in range(3):
    for i in (3,4,5,6,7,2,0):                    # stray islands join the part around them
        m=lab==i; e=E[m[a]&m[b]]; l=cc(sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)),False)[1]; sz=np.bincount(l[m],minlength=l.max()+1); isl=m&(sz[l]<sz.max()*.12)
        if not isl.any(): continue
        q=isl[a]!=isl[b]; ii=np.where(isl[a[q]],a[q],b[q]); jj=np.where(isl[a[q]],b[q],a[q]); vt=np.zeros((l.max()+1,8)); np.add.at(vt,(l[ii],lab[jj]),1); ok=vt.sum(1)>0; w_=isl&ok[l]; lab[w_]=vt.argmax(1)[l[w_]]
        print('islands',i,int(isl.sum()))
# necks: below the skirt line everything skirt-coloured stays cloth
print({k:int((lab==i).sum()) for k,i in L.items()},'seeds',int((sd>=0).sum()))
np.savez(o+'/r1.npz',V=V,T=T,N=N,lab=lab,C=C,E=E,**{'J_'+k:v for k,v in J.items()})
PAL=np.array([[255,190,150],[230,190,60],[90,140,240],[240,60,60],[60,200,80],[160,60,220],[20,170,190],[250,120,200]],np.uint8)
def tri(V,T,col,yaw,H=1100,W=620,sc=2.0,zc=0):
    P=V[T]; k=6; bc=np.random.default_rng(1).dirichlet((1,1,1),k); Q=np.einsum('kj,tjc->tkc',bc,P).reshape(-1,3); q=np.repeat(col[T[:,0]],k,0); fn=np.repeat(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),k,0); fn/=np.linalg.norm(fn,axis=1)[:,None]+1e-12
    cy,sy=np.cos(yaw),np.sin(yaw); X=Q[:,0]*cy-Q[:,2]*sy; Z=Q[:,0]*sy+Q[:,2]*cy; nz=fn[:,0]*sy+fn[:,2]*cy; q=(q*(.45+.55*np.clip(nz,0,1))[:,None]).astype(np.uint8); px=(X/sc*H+W/2).astype(int); py=((zc-Q[:,1])/sc*H+H/2).astype(int); ok=(px>0)&(px<W-1)&(py>0)&(py<H-1); od=np.argsort(Z[ok]); im=np.full((H,W,3),255,np.uint8)
    for u in (0,1):
        for v in (0,1): im[py[ok][od]+u,px[ok][od]+v]=q[ok][od]
    return im
Image.fromarray(np.concatenate([tri(V,T,PAL[lab],t) for t in (0,.8,2.3,3.9)],1)).save(o+'/lab.png')
