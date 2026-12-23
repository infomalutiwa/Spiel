import bpy,sys,time,numpy as np
o=sys.argv[1]; what=sys.argv[2]; t=time.time()
bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene
bpy.ops.import_scene.gltf(filepath=o+'/m.glb'); hi=[x for x in s.objects if x.type=='MESH'][0]; hm=hi.data
from mathutils import Matrix
hi.matrix_world=Matrix.Identity(4) if hi.parent is None else hi.matrix_world
co=np.empty(len(hm.vertices)*3,np.float32); hm.vertices.foreach_get('co',co); co=co.reshape(-1,3); M=np.array(hi.matrix_world); print('hv',len(co),co.min(0),co.max(0),time.time()-t,flush=True)
z=np.load(o+'/mask.npz'); g=np.stack([co[:,0],co[:,2],-co[:,1]],1)   # blender z-up to y-up
from scipy.spatial import cKDTree
i=cKDTree(z['V']).query(g,workers=4); assert i[0].max()<1e-4,i[0].max(); col=z['col'][i[1]]
a=hm.color_attributes.new('mk','FLOAT_COLOR','POINT'); a.data.foreach_set('color',col.ravel())
s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.use_denoising=False; s.view_settings.view_transform='Standard'
hmat=hm.materials[0]; nt=hmat.node_tree; tex=[n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'][0].inputs['Base Color'].links[0].from_socket
at=nt.nodes.new('ShaderNodeAttribute'); at.attribute_name='mk'
if what=='alb':
    gm=nt.nodes.new('ShaderNodeGamma'); gm.inputs[1].default_value=2.2; nt.links.new(at.outputs['Color'],gm.inputs[0]); mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; nt.links.new(at.outputs['Alpha'],mx.inputs[0]); nt.links.new(tex,mx.inputs[6]); nt.links.new(gm.outputs[0],mx.inputs[7]); em=nt.nodes.new('ShaderNodeEmission'); nt.links.new(mx.outputs[2],em.inputs[0]); nt.links.new(em.outputs[0],[n for n in nt.nodes if n.type=='OUTPUT_MATERIAL'][0].inputs[0])
if what=='ao':
    ao=nt.nodes.new('ShaderNodeAmbientOcclusion'); ao.samples=8; ao.inputs['Distance'].default_value=.05; em=nt.nodes.new('ShaderNodeEmission'); nt.links.new(ao.outputs['AO'],em.inputs[0]); nt.links.new(em.outputs[0],[n for n in nt.nodes if n.type=='OUTPUT_MATERIAL'][0].inputs[0])
u=np.load(o+'/uv.npz'); r=np.load(o+'/r2.npz'); V0=r['V0']
def low(n,ix,T,U,res):
    P=V0[ix]; P=np.stack([P[:,0],-P[:,2],P[:,1]],1); k0=T.max()+1; P=P[:k0]; ix=ix[:k0]; m=bpy.data.meshes.new(n); m.from_pydata(P.tolist(),[],T.tolist()); uv=m.uv_layers.new(name='u'); uv.data.foreach_set('uv',U[T.ravel()].astype(np.float32).ravel()); m.shade_smooth()
    # shared normals across the uv seams
    N=np.zeros_like(V0); F=r['T']; fn=np.cross(V0[F[:,1]]-V0[F[:,0]],V0[F[:,2]]-V0[F[:,0]])
    for k in range(3): np.add.at(N,F[:,k],fn)
    N/=np.linalg.norm(N,axis=1)[:,None]+1e-12; q=N[ix]; m.normals_split_custom_set_from_vertices(np.stack([q[:,0],-q[:,2],q[:,1]],1).tolist())
    ob=bpy.data.objects.new(n,m); s.collection.objects.link(ob); im=bpy.data.images.new(n,res,res,float_buffer=False); im.colorspace_settings.name='sRGB' if what=='alb' else 'Non-Color'; ma=bpy.data.materials.new(n); ma.use_nodes=True; ti=ma.node_tree.nodes.new('ShaderNodeTexImage'); ti.image=im; ma.node_tree.nodes.active=ti; m.materials.append(ma); return ob,im
s.cycles.samples={'alb':4,'nor':4,'ao':6}[what]
for n,ix,T,U,res in (('body',u['ub'],u['Tb'],u['Ub'],2048),('face',u['uf'],u['Tf'],u['Uf'],1024)):
    ob,im=low(n,ix,T[:int(u['nb'])] if n=='body' else T,U,res); bpy.ops.object.select_all(action='DESELECT'); hi.select_set(True); ob.select_set(True); bpy.context.view_layer.objects.active=ob
    k=dict(use_selected_to_active=True,cage_extrusion=.006,max_ray_distance=.016,margin=6)
    bpy.ops.object.bake(type='NORMAL' if what=='nor' else 'EMIT',normal_space='TANGENT',**k) if what=='nor' else bpy.ops.object.bake(type='EMIT',**k)
    im.filepath_raw=f'{o}/{n}_{what}.png'; im.file_format='PNG'; im.save(); print(n,what,time.time()-t,flush=True)
