import numpy as np,json,struct,sys
from PIL import Image,ImageFilter
o,g,name=sys.argv[1:4]; r=np.load(o+'/r2.npz'); u=np.load(o+'/uv.npz'); mk=np.load(o+'/mask.npz'); V,T,W,lab,P,par=[r[k] for k in ('V','T','W','lab','P','par')]; B=[str(b) for b in r['B']]
N=np.zeros_like(V); fn=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]])
for k in range(3): np.add.at(N,T[:,k],fn)
N/=np.linalg.norm(N,axis=1)[:,None]+1e-12
from scipy.spatial import cKDTree
al=mk['col'][cKDTree(mk['V']).query(r['V0'],workers=4)[1],3]; hair=(lab==1)*1.; cl=np.maximum(al,(r['V0'][:,1]<-.76)*(r['C'][:,0]-r['C'][:,2]<.13)); sk=np.clip(1-hair-cl,0,1); K=np.stack([sk,hair*(1-cl),cl,np.ones(len(V))],1)
I=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,I,1); w/=w.sum(1,keepdims=True)
import os; os.makedirs(g+'/assets/scan',exist_ok=True)
for n in ('body','face'):
    a=np.asarray(Image.open(f'{o}/{n}_alb.png').convert('RGB')).astype(float)/255; miss=a.sum(-1)<.06; from scipy import ndimage as nd; j=nd.distance_transform_edt(miss,return_distances=False,return_indices=True); a=a[j[0],j[1]]; q=np.asarray(Image.open(f'{o}/{n}_ao.png').convert('L').filter(ImageFilter.GaussianBlur(1.2))).astype(float)[...,None]/255
    k=.44 if n=='body' else .16; m=1-k*(1-q)**1.2; m=np.concatenate([m**.72,m**1.02,m**.94],-1)  # warm shade in the folds
    if n=='body': BA=np.clip(a*m,0,1)
    Image.fromarray((np.clip(a*m,0,1)*255).astype(np.uint8)).save(f'{g}/assets/scan/{name}_{n}.webp',quality=92)
    Image.open(f'{o}/{n}_nor.png').convert('RGB').save(f'{g}/assets/scan/{name}_{n}_n.webp',quality=92)

nb=int(u['nb']); ub,Ub,Tb=u['ub'],u['Ub'].copy(),u['Tb']; nv=Tb[:nb].max()+1; h,wd=BA.shape[:2]; vc=BA[np.clip(((1-Ub[:nv,1])*h).astype(int),0,h-1),np.clip((Ub[:nv,0]*wd).astype(int),0,wd-1)]; lv=lab[ub[:nv]]; V0=r['V0']; Q=V0[ub[:nv]]; cloth=al[ub[:nv]]>.9
trees={}
import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
pt=ub[Tb[nb:]]; nn_=len(V); cl_=cc(sp.coo_matrix((np.ones(2*len(pt)),(np.r_[pt[:,0],pt[:,1]],np.r_[pt[:,1],pt[:,2]])),(nn_,nn_)),False)[1][pt[:,0]]
aoI=np.asarray(Image.open(f'{o}/body_ao.png').convert('L')).astype(float)/255; aoV=np.ones(nn_); va=aoI[np.clip(((1-Ub[:nv,1])*h).astype(int),0,h-1),np.clip((Ub[:nv,0]*wd).astype(int),0,wd-1)]; s0=np.bincount(ub[:nv],minlength=nn_); aoV=np.where(s0>0,np.bincount(ub[:nv],va,nn_)/np.maximum(s0,1),1)
hp=P[B.index('hips')]; rd=(V-hp)*np.array([1,0,1]); rd/=np.linalg.norm(rd,axis=1)[:,None]+1e-9; e_=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]); Gm=sp.coo_matrix((np.ones(len(e_)),(e_[:,0],e_[:,1])),(nn_,nn_)).tocsr(); Gm=sp.diags(1/np.maximum(np.asarray(Gm.sum(1)).ravel(),1))@Gm
hid=(np.isin(lab,(2,5,6,7))&(V[:,1]>hp[1]-.22)&(V[:,1]<hp[1]+.20)&((N*rd).sum(1)>.25)&(aoV<.33)).astype(float); print('inner layer',int(hid.sum()))
for _ in range(2): hid=np.maximum(hid,(Gm@hid)*.8)
hid*=(aoV<.5); V=V-rd*(hid*.024)[:,None]
ins=np.clip(-(N*rd).sum(1)*3,0,1)*np.isin(lab,(2,7))*(V[:,1]<hp[1]+.12)*(V[:,1]>hp[1]-.33); print('lining',int((ins>.5).sum())); V=V+N*(ins*.0085)[:,None]
for t3,ci in zip(Tb[nb:],cl_):
    gv=np.unique(pt[cl_==ci]); l=int(np.bincount(lab[gv]).argmax()); gm=V0[gv].mean(0); bod=.38<gm[1]<.50 and abs(gm[0]-.02)>.06 and gm[2]>.07 and l!=1; key=(2 if bod else l,bool(al[gv].mean()>.35) or l==7 or bod)
    if key not in trees: m=np.where((lv==l)&(cloth==key[1]))[0]; m=m if len(m) else np.where(lv==l)[0]; trees[key]=(m,cKDTree(Q[m]))
    m,k=trees[key]; q=m[np.atleast_1d(k.query(V0[gv].mean(0),min(300,len(m)))[1])]; lum=vc[q].sum(1); Ub[t3]=Ub[q[np.argsort(lum)[int(len(q)*.7)]]]
U_body=Ub; KB=K[ub].copy(); KB[nv:,3]=0; KB[nv:,2]=[float(al[i]>.5 or lab[i]==7) for i in ub[nv:]]; KB[nv:,1]=0
for t3 in Tb[nb:]: Ub[t3]=Ub[t3]+np.array([[0,0],[1,0],[0,1]])/wd
bb=bytearray(); bv=[]; ac=[]
def put(a,ty,ct,tgt=None,mm=False):
    while len(bb)%4: bb.append(0)
    v=dict(buffer=0,byteOffset=len(bb),byteLength=a.nbytes); 
    if tgt: v['target']=tgt
    bv.append(v); bb.extend(a.tobytes()); d=dict(bufferView=len(bv)-1,componentType=ct,count=len(a),type=ty)
    if mm: d.update(min=a.min(0).tolist(),max=a.max(0).tolist())
    ac.append(d); return len(ac)-1
nodes=[]; 
for i,b in enumerate(B): t=P[i]-(P[par[i]] if par[i]>=0 else 0); nodes.append(dict(name=b,translation=[float(x) for x in t]))
for i in range(len(B)):
    c=[j for j in range(len(B)) if par[j]==i]
    if c: nodes[i]['children']=c
ibm=np.tile(np.eye(4,dtype=np.float32),(len(B),1,1)); ibm[:,3,:3]=-P; ai=put(ibm.reshape(-1,16),'MAT4',5126); meshes=[]; f4=np.float32
for n,ix,t,uv in (('scan_body',u['ub'],u['Tb'],U_body),('scan_face',u['uf'],u['Tf'],u['Uf'])):
    uv=np.stack([uv[:,0],1-uv[:,1]],1); a=dict(POSITION=put(V[ix].astype(f4),'VEC3',5126,34962,True),NORMAL=put(N[ix].astype(f4),'VEC3',5126,34962),TEXCOORD_0=put(uv.astype(f4),'VEC2',5126,34962),COLOR_0=put((KB if n=='scan_body' else K[ix]).astype(f4),'VEC4',5126,34962),JOINTS_0=put(I[ix].astype(np.uint8),'VEC4',5121,34962),WEIGHTS_0=put(w[ix].astype(f4),'VEC4',5126,34962))
    meshes.append(dict(name=n,primitives=[dict(attributes=a,indices=put(t.astype(np.uint32).ravel(),'SCALAR',5125,34963))])); nodes.append(dict(name=n,mesh=len(meshes)-1,skin=0)); print(n,len(ix),len(t))
nb=len(B); J=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0,nb,nb+1])],nodes=nodes,meshes=meshes,skins=[dict(joints=list(range(nb)),inverseBindMatrices=ai,skeleton=0)],accessors=ac,bufferViews=bv,buffers=[dict(byteLength=len(bb))])
j=json.dumps(J,separators=(',',':')).encode(); j+=b' '*(-len(j)%4); bb+=b'\0'*(-len(bb)%4); open(f'{g}/assets/models/s_{name}.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(bb))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(bb),0x004E4942)+bytes(bb))
