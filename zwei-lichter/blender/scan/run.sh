#!/bin/bash
# run.sh model.glb workdir name : turns a sculpted, unrigged GLB into a game figure
# load (weld) -> rig1 (parts) -> rig2 (weights, straight pose) -> uv + mask -> bake -> out (s_<name>.glb + textures)
# Joints and seed points in rig1.py / rig2.py and the cloth colours in mask.py belong to one model; measure them again for the next.
set -e; H=$(cd "$(dirname "$0")"; pwd); P=${PYTHON:-python3}; W=$2; mkdir -p "$W"; cp "$1" "$W/m.glb"; cd "$H"
$P - "$W" <<'PY'
import json,struct,sys
o=sys.argv[1]; f=open(o+'/m.glb','rb'); f.read(12); n,_=struct.unpack('<II',f.read(8)); j=json.loads(f.read(n)); b0=f.tell()+8
b=j['bufferViews'][j['images'][0]['bufferView']]; f.seek(b0+b.get('byteOffset',0)); open(o+'/img0.jpeg','wb').write(f.read(b['byteLength']))
PY
$P load.py "$W/m.glb" "$W"; $P rig1.py "$W" 86000; $P rig2.py "$W"; $P uv.py "$W"; $P mask.py "$W" "$H"
for k in alb nor ao; do $P bake.py "$W" $k; done; $P out.py "$W" "$H/../../game" "$3"
