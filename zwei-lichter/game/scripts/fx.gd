class_name FX extends Node3D
# effects: telegraphs, slashes, bursts, numbers, light band
var acts: Array = []
static var _sh := {}
var _quad: QuadMesh; var _arc := {}; var _pm: Mesh; var labels: Array = []; var li := 0
var shake := 0.0
func _ready() -> void:
	_quad = QuadMesh.new(); _quad.size = Vector2(2, 2); _quad.orientation = PlaneMesh.FACE_Y
	for i in 26: var l := Label3D.new(); l.font = load("res://assets/font/fredoka.woff2"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.outline_size = 14; l.font_size = 64; l.pixel_size = .0062; l.visible = false; l.outline_modulate = Color(.12, .08, .2, .9); add_child(l); labels.append([l, 0.0, Vector3.ZERO])
static func sh(n: String) -> ShaderMaterial:
	if not _sh.has(n): _sh[n] = load("res://shaders/%s.gdshader" % n)
	var m := ShaderMaterial.new(); m.shader = _sh[n]; return m
# run f(t, dt) for dur seconds, then end()
func run(dur: float, f: Callable, end := Callable()) -> Dictionary: var a := {"t": 0.0, "d": dur, "f": f, "e": end}; acts.append(a); return a
func later(t: float, f: Callable) -> void: acts.append({"t": 0.0, "d": t, "f": Callable(), "e": f})
func tick(dt: float) -> void:
	for a in acts.duplicate():
		a.t += dt
		if a.f.is_valid(): a.f.call(a.t, dt)
		if a.t >= a.d: acts.erase(a); if a.e.is_valid(): a.e.call()
	for l in labels: if l[1] > 0: l[1] -= dt; l[0].position += l[2] * dt; l[2] *= exp(-dt * 5); l[0].modulate.a = clampf(l[1] * 4, 0, 1); l[0].outline_modulate.a = l[0].modulate.a * .9; if l[1] <= 0: l[0].visible = false
	shake = maxf(0, shake - dt * 2.6)
func node(mesh: Mesh, m: Material, p: Vector3) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.position = p; return n
func _tele(shape: int, p: Vector3, yaw: float, sx: float, sz: float, dur: float, col: Color, ang := .6) -> void:
	var m := sh("tele"); m.set_shader_parameter("shape", shape); m.set_shader_parameter("col", col); m.set_shader_parameter("ang", ang); var n := node(_quad, m, p); var w: World = Game.I.world
	var f := Vector3(sin(yaw), 0, cos(yaw)); var c := p + (f * sz if shape == 2 else Vector3.ZERO); var gy := func(q: Vector3) -> float: var g := w.ground(q); return g if g > -500 else p.y
	var e := minf(1.6, sx); var nx: float = gy.call(c + Vector3(e, 0, 0)) - gy.call(c - Vector3(e, 0, 0)); var nz: float = gy.call(c + Vector3(0, 0, e)) - gy.call(c - Vector3(0, 0, e)); var up := Vector3(-nx, 2 * e, -nz).normalized(); var r := f.cross(up).normalized() * -1.0; var ff := r.cross(up).normalized()
	n.basis = Basis(r * sx, up, -(f - up * f.dot(up)).normalized() * sz); n.position = Vector3(c.x, gy.call(c) + .16, c.z); m.render_priority = 2
	run(dur, func(t, _d): m.set_shader_parameter("prog", clampf(t / dur, 0, 1)); m.set_shader_parameter("a", minf(1, t * 8)), func(): n.queue_free())
func circle(p: Vector3, r: float, dur: float, col := Color("#ff4a3a")) -> void: _tele(0, p, 0, r, r, dur, col)
func cone(p: Vector3, yaw: float, r: float, half: float, dur: float, col := Color("#ff4a3a")) -> void: _tele(1, p, yaw, r, r, dur, col, deg_to_rad(half))
func line(p: Vector3, yaw: float, len_: float, w: float, dur: float, col := Color("#ff4a3a")) -> void: _tele(2, p, yaw, w, len_ * .5, dur, col)
func arc_mesh(half: float, inner := .45) -> ArrayMesh:
	var k := "%d_%d" % [int(half), int(inner * 100)]; if _arc.has(k): return _arc[k]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := maxi(6, int(half / 5)); var a := deg_to_rad(half)
	for i in n:
		var a0 := lerpf(-a, a, float(i) / n); var a1 := lerpf(-a, a, float(i + 1) / n); var q := [[a0, inner, 0], [a0, 1, 1], [a1, 1, 1], [a0, inner, 0], [a1, 1, 1], [a1, inner, 0]]
		for v in q: st.set_uv(Vector2((v[0] + a) / (2 * a), v[2])); st.add_vertex(Vector3(sin(v[0]) * v[1], 0, cos(v[0]) * v[1]))
	_arc[k] = st.commit(); return _arc[k]
func slash(p: Vector3, yaw: float, r: float, half: float, col: Color, tilt := 0.0, flip := false, dur := .24) -> void:
	var m := sh("slash"); m.set_shader_parameter("col", col); var n := node(arc_mesh(maxf(half, 20)), m, p); n.basis = Basis.from_euler(Vector3(0, yaw, 0)) * Basis.from_euler(Vector3(0, 0, tilt)) * Basis.from_scale(Vector3(-r if flip else r, r, r)); run(dur, func(t, _d): m.set_shader_parameter("t", t / dur), func(): n.queue_free())
func thrust(p: Vector3, yaw: float, len_: float, w: float, col: Color) -> void: beam(p, p + Vector3(sin(yaw), 0, cos(yaw)) * len_, col, w, .18)
func beam(a: Vector3, b: Vector3, col: Color, w := .15, dur := .2) -> MeshInstance3D:
	var c := CylinderMesh.new(); c.top_radius = 1; c.bottom_radius = 1; c.height = 1; c.radial_segments = 10; c.rings = 1; var m := sh("glow"); m.set_shader_parameter("col", col); var n := node(c, m, (a + b) / 2); var d := b - a; if d.length() < .01: d = Vector3.UP * .01
	n.basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(w, d.length(), w)); run(dur, func(t, _d): m.set_shader_parameter("a", 1.4 * (1 - t / dur)), func(): n.queue_free()); return n
func bolt(p: Vector3, col := Color("#d8b8ff"), hgt := 16.0) -> void:
	var a := p + Vector3(randf_range(-2, 2), hgt, randf_range(-2, 2)); var q := a
	for i in 6: var k := (i + 1) / 6.0; var b := a.lerp(p, k) + (Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 1.1 if i < 5 else Vector3.ZERO); beam(q, b, col, .10 + .05 * k, .28); q = b
	burst(p, col, 12, 6); ring(p, 1.8, col, .3)
func ball(p: Vector3, r: float, col: Color, dur := .35, rim := 1.0, from := .2) -> MeshInstance3D:
	var m := sh("glow"); m.set_shader_parameter("col", col); m.set_shader_parameter("rim", rim); var n := node(Lib.mesh("common", "ball"), m, p); run(dur, func(t, _d): var k: float = 1 - pow(1 - t / dur, 3); n.scale = Vector3.ONE * 2 * r * lerpf(from, 1, k); m.set_shader_parameter("a", 1.2 * (1 - t / dur)), func(): n.queue_free()); return n
func ring(p: Vector3, r: float, col: Color, dur := .45, from := .1) -> void:
	var m := sh("glow"); m.set_shader_parameter("col", col); var n := node(Lib.mesh("common", "ring"), m, p + Vector3(0, .15, 0)); run(dur, func(t, _d): var k: float = 1 - pow(1 - t / dur, 2); var s := r * lerpf(from, 1, k); n.scale = Vector3(s, 3 * (1 - t / dur) + .5, s); m.set_shader_parameter("a", 2.0 * (1 - t / dur)), func(): n.queue_free())
func burst(p: Vector3, col: Color, n := 10, sp := 5.0, size := .16, grav := 9.0, life := .55) -> void:
	if acts.size() > 260: return
	var c := CPUParticles3D.new(); c.one_shot = true; c.explosiveness = 1; c.amount = maxi(3, int(n * (.5 if Lib.lowq else 1.0))); c.lifetime = life; c.direction = Vector3.UP; c.spread = 85; c.gravity = Vector3(0, -grav, 0); c.initial_velocity_min = sp * .4; c.initial_velocity_max = sp; c.scale_amount_min = size * .5; c.scale_amount_max = size * 1.3; c.damping_min = 1; c.damping_max = 3
	if not _pm: _pm = SphereMesh.new(); _pm.radius = .5; _pm.height = 1; _pm.radial_segments = 6; _pm.rings = 3; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.disable_fog = true; _pm.material = m
	c.mesh = _pm; c.color = col; var cv := Curve.new(); cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(1, 0)); c.scale_amount_curve = cv; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(c); c.position = p; c.emitting = true; later(life + .1, func(): c.queue_free())
func number(p: Vector3, txt: String, col := Color.WHITE, big := 1.0) -> void:
	var l: Array = labels[li]; li = (li + 1) % labels.size(); l[0].text = txt; l[0].modulate = col; l[0].font_size = int(56 * big); l[0].position = p + Vector3(randf_range(-.4, .4), randf_range(0, .4), randf_range(-.4, .4)); l[0].visible = true; l[1] = .85; l[2] = Vector3(randf_range(-1, 1), 4.2, randf_range(-1, 1))
# model that pops out of the ground, stays, and sinks again
func grow(file: String, mesh: String, p: Vector3, s: float, dur: float, yaw := 0.0, tint := Color.WHITE, tilt := Vector3.ZERO) -> Node3D:
	var n := Lib.model(file, mesh); n.material_override.set_shader_parameter("tint", tint); add_child(n); n.position = p; n.rotation = Vector3(tilt.x, yaw, tilt.z); n.scale = Vector3.ONE * .01
	run(dur, func(t, _d): var k := clampf(t / .16, 0, 1); k = 1 + 2.2 * pow(k - 1, 3) + 1.2 * pow(k - 1, 2); k *= clampf((dur - t) / .25, .02, 1); n.scale = Vector3.ONE * s * maxf(k, .02), func(): n.queue_free()); return n
func quake(v: float) -> void: shake = minf(1.0, maxf(shake, v))
