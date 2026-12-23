class_name Island extends Node3D
# one floating island: analytic height function, terrain mesh, scattered props, obstacles, level spots
var id := 0; var kind := "level"; var biome := 0; var R := 40.0; var sd := 1; var level := 0; var ltype := ""; var lit := false
var n1 := FastNoiseLite.new(); var n2 := FastNoiseLite.new()
var amp := 2.6; var terr := 0.0
var obst: Array = []          # Vector3(x, z, r) local
var obst_h: Array = []
var extra: Array = []         # quest objects and buildings: Vector3(x, z, r)
var mat: ShaderMaterial; var gmat: ShaderMaterial
var built := false; var far: MeshInstance3D; var body: Node3D
var gather: Array = []        # {n, p, node, kind, hp}
var chests: Array = []
var spots: Array = []         # level spots (local xz)
var dock := Vector2(0, 1)
var flat_r := 9.0

func setup(d: Dictionary) -> void:
	id = d.id; kind = d.kind; biome = d.biome; R = d.R; sd = d.sd; position = d.pos; level = d.get("level", 0); ltype = d.get("type", "")
	n1.seed = sd; n1.frequency = .035; n1.fractal_octaves = 2; n2.seed = sd + 7; n2.frequency = .9; n2.fractal_octaves = 2
	amp = [2.6, 5.5, 4.0, 2.2, 1.8, 4.5, 5.0, 3.0, 4.2, 3.6][biome]; terr = [.0, .5, .55, .2, .0, .15, .75, .7, .5, .3][biome]
	if kind == "home": amp = 1.6; terr = 0.0; flat_r = 16.0
	if kind == "islet": amp *= .5; flat_r = 3.0
	if ltype == "boss": amp *= .35; flat_r = 20.0; terr = 0
	if ltype != "" and ltype != "boss":
		var r := RandomNumberGenerator.new(); r.seed = sd * 31; var a0 := r.randf() * TAU
		for i in 7: spots.append(Vector2.from_angle(a0 + i * TAU / 7 + r.randf_range(-.2, .2)) * R * r.randf_range(.48, .66))
	dock = Vector2.from_angle(sd * 1.7)

func edge(a: float) -> float: return R * (1.0 + .16 * n2.get_noise_2d(cos(a) * 1.1, sin(a) * 1.1) + .05 * n2.get_noise_2d(cos(a) * 4 + 9, sin(a) * 4))
func h(x: float, z: float) -> float:            # local height, -1000 outside
	var r := sqrt(x * x + z * z); var e := edge(atan2(z, x))
	if r > e: return -1000.0
	return hi(x, z, r, e)
func hi(x: float, z: float, r: float, e: float) -> float:
	var v := n1.get_noise_2d(x, z) * .5 + .5; v = smoothstep(.2, .85, v)
	if terr > 0: var q := v * 4.0; v = lerpf(v, (floorf(q) + smoothstep(.72, .98, q - floorf(q))) / 4.0, terr)
	var f := smoothstep(flat_r, flat_r + 9.0, r)
	for s in spots: f *= smoothstep(2.6, 6.5, Vector2(x, z).distance_to(s))
	return lerpf(.35 * amp, v * amp, f) - 1.1 * smoothstep(.86, 1.0, r / e) + .06 * n2.get_noise_2d(x * .5, z * .5)
func pathw(x: float, z: float) -> float:
	var p := Vector2(x, z); var w := smoothstep(flat_r * .75, flat_r * .45, p.length()) * .75 if kind != "islet" else 0.0
	for s in spots + [dock * R * .95]: w = maxf(w, smoothstep(1.9, .6, Geometry2D.get_closest_point_to_segment(p + Vector2(n1.get_noise_2d(z * 3, x * 3), n1.get_noise_2d(x * 3, z * 3)) * 3.0, Vector2.ZERO, s).distance_to(p)))
	if kind == "home": w = maxf(w, smoothstep(1.3, .5, absf(p.length() - 17.0)))
	return w

func terrain(rings: int, secs: int) -> ArrayMesh:
	var V := PackedVector3Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var es := []
	for s in secs: es.append(edge(TAU * s / secs if s <= secs / 2 else TAU * s / secs - TAU))
	var under := [[1.0, 0.0], [1.012, -.55], [.965, -1.9], [.93, -4.2], [.80, -7.5], [.60, -11.5], [.36, -17.0], [.12, -23.0], [.0, -27.0]]; var k := R / 40.0
	for i in rings + under.size():
		for s in secs:
			var a := TAU * s / secs; var e: float = es[s]; var ca := cos(a); var sa := sin(a)
			if i < rings: var r := e * pow(float(i) / (rings - 1), .85) * .999; var x := ca * r; var z := sa * r; var y := hi(x, z, r, e); V.append(Vector3(x, y, z)); C.append(Color(pathw(x, z), 0, 1))
			else:
				var u: Array = under[i - rings]; var j := i - rings; var r: float = e * u[0] * (1 + (.10 * n2.get_noise_2d(s * 1.3, j * 2.1) if j > 1 else 0.0)); var y0 := hi(ca * e * .999, sa * e * .999, e * .999, e); V.append(Vector3(ca * r, y0 + u[1] * k * (1 + .22 * n2.get_noise_2d(s * .9 + 40, j)), sa * r)); C.append(Color(0, 0 if j == 0 else 1, 1.0 if j < 3 else 1.0 - .09 * j))
	var tot := rings + under.size()
	for i in tot - 1:
		for s in secs: var a := i * secs + s; var b := i * secs + (s + 1) % secs; I.append_array([a, a + secs, b, b, a + secs, b + secs])
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in V.size(): st.set_color(C[i]); st.set_smooth_group(0); st.add_vertex(V[i])
	for i in I: st.add_index(i)
	st.generate_normals(); return st.commit()

func make_mat() -> void:
	if mat: return
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/terrain.gdshader"); gmat = ShaderMaterial.new(); gmat.shader = load("res://shaders/grass.gdshader")
	for k in ["g0", "g1", "path", "rock", "rock2", "acc"]: mat.set_shader_parameter(k, D.bio(biome, k))
	gmat.set_shader_parameter("g0", D.bio(biome, "g0")); gmat.set_shader_parameter("g1", D.bio(biome, "g1"))
func build_far() -> void:
	if far: return
	make_mat(); far = MeshInstance3D.new(); far.mesh = terrain(9, 40); far.material_override = mat; far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(far)
	if kind != "home" and kind != "islet":           # landmark: beam above unlit islands is added by the world
		var m := MultiMeshInstance3D.new(); m.multimesh = MultiMesh.new(); m.multimesh.transform_format = MultiMesh.TRANSFORM_3D; m.multimesh.mesh = Lib.mesh("env_" + D.TH[biome], "tree0"); m.multimesh.instance_count = 14; m.material_override = Lib.shared(); var r := RandomNumberGenerator.new(); r.seed = sd
		for i in 14: var p := Vector2.from_angle(r.randf() * TAU) * R * r.randf_range(.5, .85); m.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(1.2, 1.9)), Vector3(p.x, maxf(h(p.x, p.y), 0) - .1, p.y)))
		far.add_child(m)

func free_spot(p: Vector2, r: float) -> bool:
	for o in obst: if Vector2(o.x, o.y).distance_to(p) < o.z + r: return false
	return true
func scatter(mesh: String, xf: Array, vis := 0.0, shadow := true) -> void:
	if xf.is_empty(): return
	var m := MultiMeshInstance3D.new(); m.multimesh = MultiMesh.new(); m.multimesh.transform_format = MultiMesh.TRANSFORM_3D; m.multimesh.mesh = Lib.mesh("env_" + D.TH[biome], mesh); m.multimesh.instance_count = xf.size()
	for i in xf.size(): m.multimesh.set_instance_transform(i, xf[i])
	m.material_override = Lib.shared(); if vis > 0: m.visibility_range_end = R + vis
	if not shadow: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(m)
func prop(mesh: String, p: Vector2, rot := 0.0, s := 1.0, col := 0.0, file := "") -> Node3D:
	var m := Lib.model(file if file != "" else "env_" + D.TH[biome], mesh, false); body.add_child(m); m.position = Vector3(p.x, maxf(h(p.x, p.y), -2) - .04, p.y); m.rotation.y = rot; m.scale = Vector3.ONE * s
	if col > 0: obst.append(Vector3(p.x, p.y, col)); obst_h.append(m.position.y + 6)
	return m

func build(quality := 1.0) -> void:           # coroutine: spreads work over frames
	if built: return
	built = true; make_mat(); body = Node3D.new(); add_child(body); obst.clear(); obst_h.clear(); gather.clear(); chests.clear()
	var g := MeshInstance3D.new(); g.mesh = terrain(int(20 + R * .22), int(52 + R * .7)); g.material_override = mat; body.add_child(g); if far: far.visible = false
	await get_tree().process_frame
	if not is_instance_valid(body): return
	var r := RandomNumberGenerator.new(); r.seed = sd * 101
	for s in spots: obst.append(Vector3(s.x, s.y, 2.6)); obst_h.append(-99)
	obst.append(Vector3(0, 0, flat_r + (0.0 if kind != "home" else 5.0))); obst_h.append(-99); var keep := obst.size()
	var X := {}
	var area := R * R / 1600.0
	for spec in [["tree0", 9, 1.25, 1.0, 2.2, .38], ["tree1", 9, 1.1, .9, 2.0, .36], ["tree2", 7, 1.1, .9, 1.9, .36], ["rock1", 4, 1.2, .8, 1.8, 1.0], ["rock0", 6, .9, .6, 1.5, .75], ["rock2", 14, .9, .7, .8, 0], ["bush", 16, 1.0, .8, 1.0, 0], ["flower0", 26, 1.0, .8, .5, 0], ["flower1", 22, 1.0, .8, .5, 0], ["flower2", 18, 1.0, .8, .5, 0]]:
		var L := []
		for i in int(spec[1] * area * (1.6 if kind == "islet" else .7 if ltype == "boss" and spec[5] > 0 else .8 if kind == "home" else 1.0)):
			for t in 6:
				var p := Vector2.from_angle(r.randf() * TAU) * R * sqrt(r.randf()) * .93; var hh := h(p.x, p.y)
				if hh < -10 or pathw(p.x, p.y) > .25 or not free_spot(p, spec[4] if spec[5] > 0 else .1): continue
				var s: float = spec[2] * r.randf_range(spec[3], 1.35); L.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, hh - .08, p.y)))
				if spec[5] > 0: obst.append(Vector3(p.x, p.y, spec[5] * s)); obst_h.append(hh + (1.1 * s if spec[0] == "rock0" else 4.0 * s))
				break
		X[spec[0]] = L
	for k in X: scatter(k, X[k], 60.0 if k.begins_with("flower") or k == "rock2" else 0.0, not k.begins_with("flower"))
	if not is_inside_tree(): return
	await get_tree().process_frame
	if not is_instance_valid(body): return
	# landmarks and resources
	if kind == "level": var ap := dock * R * .80; prop("arch", ap, -dock.angle() + PI / 2, 1.1); var sidev := dock.orthogonal() * 2.3; for sg in [-1, 1]: obst.append(Vector3(ap.x + sidev.x * sg, ap.y + sidev.y * sg, .6)); obst_h.append(9)
	for i in (3 if kind == "level" else 1 if kind == "islet" else 0):
		var p := Vector2.from_angle(r.randf() * TAU) * R * r.randf_range(.3, .8)
		if free_spot(p, 1.2): prop("ruin", p, r.randf() * TAU, r.randf_range(.8, 1.3), .6)
	for i in (12 if kind == "level" else 7 if kind == "home" else 4):
		for t in 5:
			var p := Vector2.from_angle(r.randf() * TAU) * R * r.randf_range(.25, .88)
			if not free_spot(p, 1.0) or h(p.x, p.y) < -10: continue
			var kd: String = ["ore", "node", "tree1", "ore"][i % 4] if kind != "home" else ["ore", "tree1"][i % 2]; var m := prop(kd, p, r.randf() * TAU, .85 if kd != "tree1" else 1.0); gather.append({"i": i, "p": p, "node": m, "kind": kd, "hp": 3}); obst.append(Vector3(p.x, p.y, .55)); obst_h.append(m.position.y + 1.2); break
	for i in (3 if kind == "level" else 1 if kind == "islet" else 0):
		for t in 6:
			var p := Vector2.from_angle(r.randf() * TAU) * R * (r.randf_range(.45, .86) if kind == "level" else .3)
			if free_spot(p, .8) and h(p.x, p.y) > -10: chests.append({"i": i, "p": p, "node": prop("chest", p, r.randf() * TAU), "open": false}); obst.append(Vector3(p.x, p.y, .6)); obst_h.append(h(p.x, p.y) + .8); break
	for i in keep: obst[i] = Vector3(0, 0, -99)
	# grass
	var cnt := int(6500 * area * quality * [1.3, .5, .35, 1.1, .3, .35, 1.2, .7, 1.0, .8][biome])
	if cnt > 0:
		var gm := MultiMeshInstance3D.new(); gm.multimesh = MultiMesh.new(); gm.multimesh.transform_format = MultiMesh.TRANSFORM_3D; gm.multimesh.mesh = tuft(); var L := []
		for i in cnt:
			var p := Vector2.from_angle(r.randf() * TAU) * R * sqrt(r.randf()) * .95; var hh := h(p.x, p.y)
			if hh < -10 or pathw(p.x, p.y) > .4: continue
			L.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1.3, r.randf_range(.7, 1.35), 1.3)), Vector3(p.x, hh - .03, p.y)))
			if i % 900 == 899:
				await get_tree().process_frame
				if not is_instance_valid(body): return
		gm.multimesh.instance_count = L.size()
		for i in L.size(): gm.multimesh.set_instance_transform(i, L[i])
		gm.material_override = gmat; gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; body.add_child(gm)
	built_done.emit()
static var _tuft: ArrayMesh
static func tuft() -> ArrayMesh:
	if _tuft: return _tuft
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 8:
		var a := i * 2.4; var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(.05, .42); var t := Vector3(cos(a * 1.7), 0, sin(a * 1.7)) * .034; var hh := r.randf_range(.24, .46); var l := Vector3(cos(a * 2.3), 0, sin(a * 2.3)) * hh * .35
		var P := [o - t, o + t, o - t * .8 + l * .35 + Vector3(0, hh * .55, 0), o + t * .8 + l * .35 + Vector3(0, hh * .55, 0), o + l + Vector3(0, hh, 0)]; var U := [0.0, 0.0, .55, .55, 1.0]
		for k in [0, 1, 2, 1, 3, 2, 2, 3, 4]: st.set_uv(Vector2(0, U[k])); st.set_normal(Vector3.UP); st.add_vertex(P[k])
	_tuft = st.commit(); return _tuft
signal built_done

func unbuild() -> void:
	if not built: return
	built = false; body.queue_free(); body = null; obst.clear(); obst_h.clear(); gather.clear(); chests.clear(); if far: far.visible = true
# move with collision: returns corrected local xz
func collide(p: Vector2, y: float, rad: float) -> Vector2:
	for i in obst.size():
		var o: Vector3 = obst[i]
		if o.z <= 0 or y > obst_h[i]: continue
		var d := p - Vector2(o.x, o.y); var m := o.z + rad
		if d.length_squared() < m * m and d.length_squared() > .0001: p = Vector2(o.x, o.y) + d.normalized() * m
	for o in extra:
		var d := p - Vector2(o.x, o.y); var m: float = o.z + rad
		if o.z > 0 and d.length_squared() < m * m and d.length_squared() > .0001: p = Vector2(o.x, o.y) + d.normalized() * m
	return p
