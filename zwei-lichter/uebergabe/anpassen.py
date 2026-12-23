#!/usr/bin/env python3
"""Bringt ein rohes 3D-Modell auf Spielmaß: Größe, Nullpunkt, Blickrichtung, Dreiecke, Texturgröße.
Aufruf:  blender -b -P anpassen.py -- roh.glb gegner/wolf.glb [drehung_grad]      oder mit dem Python-Paket bpy:  python anpassen.py roh.glb gegner/wolf.glb [drehung_grad]
Der zweite Wert ist der Dateiname aus MODELLE.json. Ergebnis: ERGEBNIS/<dateiname>. Vorne muss nach +Z zeigen (Drehung um die Hochachse mit dem dritten Wert)."""
import json, math, os, sys
import bpy
from mathutils import Matrix, Vector
A = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]; H = os.path.dirname(os.path.abspath(__file__)); M = {r['datei']: r for r in json.load(open(os.path.join(H, 'MODELLE.json'), encoding='utf-8'))['modelle']}[A[1]]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.abspath(A[0])); O = [o for o in bpy.data.objects if o.type == 'MESH']
for o in bpy.data.objects: o.select_set(o in O)
bpy.context.view_layer.objects.active = O[0]
for o in O:
    if o.data.users > 1: o.data = o.data.copy()
    w = o.matrix_world.copy(); o.parent = None; o.matrix_world = Matrix(); o.modifiers.clear(); o.data.transform(w)
if len(O) > 1: bpy.ops.object.join()
o = bpy.context.view_layer.objects.active; me = o.data; me.transform(Matrix.Rotation(math.radians(float(A[2]) if len(A) > 2 else 0), 4, 'Z'))
for x in [x for x in bpy.data.objects if x != o]: bpy.data.objects.remove(x)
def box(): V = [v.co for v in me.vertices]; return Vector([min(v[i] for v in V) for i in range(3)]), Vector([max(v[i] for v in V) for i in range(3)])
lo, hi = box(); s = hi - lo; k = M['hoehe_m'] / s.z if M['hoehe_m'] > .5 * max(M['breite_m'], M['tiefe_m']) else max(M['breite_m'], M['tiefe_m']) / max(s.x, s.y); me.transform(Matrix.Scale(k, 4)); lo, hi = box()
frei = M['art'] in ('waffe', 'boot') or M['datei'] in ('heimat/steg.glb', 'heimat/muehlrad.glb'); me.transform(Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2 if M['datei'] != 'heimat/steg.glb' else -hi.y + .21, -lo.z + (M['unten_m'] if frei else 0))))
n = sum(len(p.vertices) - 2 for p in me.polygons)
if n > M['max_dreiecke']: d = o.modifiers.new('d', 'DECIMATE'); d.ratio = M['max_dreiecke'] / n * .98; bpy.ops.object.modifier_apply(modifier='d')
for i in bpy.data.images:
    if max(i.size) > M['textur_px']: f = M['textur_px'] / max(i.size); i.scale(int(i.size[0] * f), int(i.size[1] * f))
z = os.path.join(H, 'ERGEBNIS', *A[1].split('/')); os.makedirs(os.path.dirname(z), exist_ok=True); bpy.ops.export_scene.gltf(filepath=z, export_format='GLB', export_image_format='AUTO', export_animations=False)
print('gespeichert', z, 'Dreiecke vorher', n)
