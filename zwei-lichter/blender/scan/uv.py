import numpy as np,sys,time,xatlas
o=sys.argv[1]; q=np.load(o+'/r2.npz'); V,V0,T,lab,Rh,jh=[q[k] for k in ('V','V0','T','lab','Rh','jh')]; t=time.time(); nf=int(q['nf']); FT=T[len(T)-nf:]; T=T[:len(T)-nf]
X=(V0-jh)@Rh.T; fn=np.cross(X[T[:,1]]-X[T[:,0]],X[T[:,2]]-X[T[:,0]]); fn/=np.linalg.norm(fn,axis=1)[:,None]+1e-12
sk=(lab==0)|((lab==2)&(X[:,1]>-.03)); c=X[T].mean(1); f=sk[T].all(1)&(fn[:,2]>.18)&(c[:,2]>.0)&(c[:,1]>-.03)&(np.abs(c[:,0])<.115)
P=X[np.unique(T[f])]; lo,hi=P.min(0),P.max(0); print('face tris',f.sum(),'box',lo.round(3),hi.round(3))
cx=(lo[0]+hi[0])/2; s=max(hi[0]-lo[0],hi[1]-lo[1])*1.04; y0=(lo[1]+hi[1])/2
def sub(m):
    u,i=np.unique(T[m],return_inverse=True); return u,i.reshape(-1,3)
uf,Tf=sub(f); Uf=np.stack([(X[uf,0]-cx)/s+.5,(X[uf,1]-y0)/s+.5],1)
ub,Tb=sub(~f); fnp=V0[ub].astype(np.float32)
a=xatlas.Atlas(); a.add_mesh(fnp,Tb.astype(np.uint32)); co=xatlas.ChartOptions(); co.max_iterations=1; co.max_cost=3.0; po=xatlas.PackOptions(); po.resolution=2048; po.padding=3; po.bruteForce=False; po.create_image=False; a.generate(co,po); vm,Ti,Ub=a[0]; print('xatlas',time.time()-t,a.chart_count,a.utilization,a.width,a.height,len(vm))
# closing patches take one flat colour from their rim, away from the hair
UB=ub[vm]; first={}
for i,v in enumerate(UB): first.setdefault(int(v),i)
ex=FT.ravel(); C=q['C']; eu=[]
for t3 in FT:
    c=[int(v) for v in t3 if int(v) in first]; b=max(c,key=lambda v:(lab[v]!=1,C[v].sum())) if c else UB[0]; eu+=[Ub[first[int(b)]]]*3
Tb=np.concatenate([Ti.astype(int),np.arange(len(ex)).reshape(-1,3)+len(UB)]); UB=np.concatenate([UB,ex]); Ub=np.concatenate([Ub,np.array(eu).reshape(-1,2)]); print('patch tris',len(FT))
np.savez(o+'/uv.npz',uf=uf,Tf=Tf,Uf=Uf,ub=UB,Tb=Tb,Ub=Ub,nb=len(Ti),s=s,cx=cx,y0=y0)
