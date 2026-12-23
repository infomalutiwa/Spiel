import json,struct,numpy as np,sys,time
from PIL import Image; Image.MAX_IMAGE_PIXELS=None
import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
p,o=sys.argv[1:3]; f=open(p,'rb'); f.read(12); n,_=struct.unpack('<II',f.read(8)); j=json.loads(f.read(n)); base=f.tell()+8
def acc(i):
    a=j['accessors'][i]; b=j['bufferViews'][a['bufferView']]; f.seek(base+b.get('byteOffset',0)+a.get('byteOffset',0)); k={'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']]; dt={5126:np.float32,5125:np.uint32}[a['componentType']]; return np.frombuffer(f.read(a['count']*k*4),dt).reshape(-1,k)
q=j['meshes'][0]['primitives'][0]; V=acc(q['attributes']['POSITION']); N=acc(q['attributes']['NORMAL']); U=acc(q['attributes']['TEXCOORD_0']); T=acc(q['indices']).reshape(-1,3).astype(np.int64)
im=np.asarray(Image.open(o+'/img0.jpeg').convert('RGB').resize((4096,4096),Image.BOX)); C=im[np.clip((U[:,1]*4096).astype(int),0,4095),np.clip((U[:,0]*4096).astype(int),0,4095)]
k=np.round(V*1e6).astype(np.int64); _,ix,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); inv=inv.ravel(); TW=inv[T]; VW=V[ix]; m=len(ix); print('welded',m)
cw=np.stack([np.bincount(inv,C[:,i],m) for i in range(3)],1)/np.bincount(inv,minlength=m)[:,None]
g=sp.coo_matrix((np.ones(len(TW)*2,bool),(np.r_[TW[:,0],TW[:,1]],np.r_[TW[:,1],TW[:,2]])),(m,m)); nc,l=cc(g,False); s=np.bincount(l); od=np.argsort(-s)
print('comps',nc)
for c in od[:25]: a=VW[l==c]; print(s[c],a.min(0).round(2),a.max(0).round(2),cw[l==c].mean(0).round())
e=np.sort(np.concatenate([TW[:,[0,1]],TW[:,[1,2]],TW[:,[2,0]]]),1); _,ct=np.unique(e[:,0]*m+e[:,1],return_counts=True); print('edges by use',np.bincount(ct)[:6])
np.savez(o+'/w.npz',V=VW,T=TW,C=cw,L=l)
