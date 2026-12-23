import numpy as np
from PIL import Image
def tri(V,T,col,yaw,H=1100,W=620,sc=2.0,zc=0,k=8):
    P=V[T]; bc=np.random.default_rng(1).dirichlet((1,1,1),k); Q=np.einsum('kj,tjc->tkc',bc,P).reshape(-1,3); q=np.repeat(col[T].mean(1),k,0); fn=np.repeat(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),k,0); fn/=np.linalg.norm(fn,axis=1)[:,None]+1e-12
    cy,sy=np.cos(yaw),np.sin(yaw); X=Q[:,0]*cy-Q[:,2]*sy; Z=Q[:,0]*sy+Q[:,2]*cy; nz=fn[:,0]*sy+fn[:,2]*cy; q=(q*(.45+.55*np.clip(nz,0,1))[:,None]).astype(np.uint8); px=(X/sc*H+W/2).astype(int); py=((zc-Q[:,1])/sc*H+H/2).astype(int); ok=(px>1)&(px<W-2)&(py>1)&(py<H-2); od=np.argsort(Z[ok]); im=np.full((H,W,3),255,np.uint8)
    for u in (0,1,2):
        for v in (0,1,2): im[py[ok][od]+u-1,px[ok][od]+v-1]=q[ok][od]
    return im
def sheet(V,T,col,ys,f,**k): Image.fromarray(np.concatenate([tri(V,T,col,t,**k) for t in ys],1)).save(f)
