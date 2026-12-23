# per vertex colours for the bake source: cloth recolour, trim, shorts
import numpy as np,sys
from scipy.spatial import cKDTree
o=sys.argv[1]; z=np.load(o+'/w.npz'); V,C,T=z['V'].astype(float),z['C']/255.,z['T']; q=np.load(o+'/r1.npz'); k=cKDTree(q['V']); lab=q['lab'][k.query(V,workers=4)[1]]; x,y,zz=V.T
fn=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); N=np.zeros_like(V)
for i in range(3): N+=np.stack([np.bincount(T[:,i],fn[:,j],len(V)) for j in range(3)],1)
N/=np.linalg.norm(N,axis=1)[:,None]+1e-12
wm=C[:,0]-C[:,2]; ss=lambda a,b,t:(lambda u:u*u*(3-2*u))(np.clip((t-a)/(b-a),0,1))
up=(lab==2)&(y>=.36)&(y<.52)|((lab==3)|(lab==4))&(y>.27)&(y<.5); I=np.where(up)[0]; kk=cKDTree(V[I]); w2=wm[I][kk.query(V[I],40,workers=4)[1]].mean(1); m=np.zeros(len(V)); arm=(lab[I]==3)|(lab[I]==4); m[I]=np.where(arm,ss(.13,.09,w2),ss(.122,.108,w2))
m[(lab==7)|(lab==2)&(y<.36)]=1
g=cKDTree(V[::3]); Z=np.where((lab==7)&(y<.2)|(m>.9)&(lab==2)&(y>.40))[0]; 
import scipy.sparse as sp
nV=len(V); e0=np.r_[T[:,0],T[:,1],T[:,2]]; e1=np.r_[T[:,1],T[:,2],T[:,0]]; G=sp.coo_matrix((np.ones(len(e0),np.float32),(e0,e1)),(nV,nV)).tocsr(); G=G+G.T; G=sp.diags(1/np.asarray(G.sum(1)).ravel())@G; Ns,Vs=N.copy(),V.copy()
for i in range(5): Ns=G@Ns; Vs=G@Vs
cur=(1-np.linalg.norm(Ns,axis=1)); cvx=((V-Vs)*N).sum(1); cur=cur[Z]; R=Z[(cur>.085)&(cvx[Z]>.00012)&(lab[Z]==7)&(y[Z]<.13)]; print('rim',len(R),np.percentile(cur,[50,90,97]))
d=cKDTree(V[R]).query(V[Z],workers=4,distance_upper_bound=.02)[0]; tr=np.zeros(len(V)); hem=(lab[Z]==7); tr[Z]=ss(.0050,.0036,d)*hem
legs=((lab==5)|(lab==6))&(y>-.21); lg=np.where((lab==5)|(lab==6),ss(-.200,-.197,y),0); lt=np.where((lab==5)|(lab==6),ss(-.200,-.197,y)*ss(-.186,-.189,y),0)
A=lambda *a:np.array(a,float); base=A(.955,.945,.985); low=A(.62,.70,.93); col=base+(low-base)*(ss(.05,-.26,y)*.75)[:,None]; col=np.where((lab==7)[:,None]|(lab==2)[:,None],col,base)
gold=A(.90,.70,.36); col=col*(1-tr[:,None])+gold*tr[:,None]; al=np.maximum(m,tr); sc=A(.80,.83,.95)
col=np.where(lg[:,None]>0,sc*(1-lt[:,None])+gold*lt[:,None],col); al=np.maximum(al,lg)
hp=np.zeros(len(V),bool)
for b in ('handL','finL','handR','finR'): hp|=np.linalg.norm(V-q['J_'+b],axis=1)<.075
al=np.where(hp&(wm>.15),0,al)
np.savez(o+'/mask.npz',V=V.astype(np.float32),col=np.concatenate([col,al[:,None]],1).astype(np.float32),lab=lab)
import sys; sys.path.insert(0,sys.argv[2]); from prev import tri; from PIL import Image
cc=C*(1-al[:,None])+col*al[:,None]; Image.fromarray(np.concatenate([tri(V,T,cc*255,t,k=1) for t in (0,.8,3.14)],1)).save(o+'/mask.png')
