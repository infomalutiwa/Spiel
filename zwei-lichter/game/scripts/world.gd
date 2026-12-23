class_name World extends Node3D
# sky archipelago: layout, streaming, sky, clouds, day and night
var islands: Array[Island] = []
var home: Island
var sun := DirectionalLight3D.new(); var env := Environment.new(); var sky: MeshInstance3D; var skym := ShaderMaterial.new(); var sea: MeshInstance3D; var seam := ShaderMaterial.new(); var cards: Array = []
var tday := .34                                  # 0..1, .25 = sunrise, .5 = noon
var here: Island                                 # island under the player
var sat := 1.0; var fogk := 1.0; var bio_mix := {"sky": Color("#6cb8f0"), "fog": Color("#cfeaf6")}
var quality := 1.0
var _q: Array = []; var _busy := false
var weather: GPUParticles3D; var amb: CPUParticles3D; var amb_b := -1

static func layout() -> Array:                   # same on every client
	var L := [{"id": 0, "kind": "home", "biome": 0, "R": 44.0, "sd": 5, "pos": Vector3.ZERO}]; var r := RandomNumberGenerator.new(); r.seed = 2207
	var types := ["laternen", "jagd", "scherben", "wacht", "band", "ansturm", "seelen"]
	for b in 10:
		var a := .5 + b * 2.399963; var rad := 235.0 + 62.0 * b; var c := Vector2.from_angle(a) * rad; var toward := (-c).normalized()
		for i in 5:
			var o := toward.rotated((i - 1.5) * .95) * (105.0 if i % 2 == 0 else 92.0) if i < 4 else -toward * 62.0
			var p := c + o; L.append({"id": 1 + b * 5 + i, "kind": "level", "biome": b, "R": (r.randf_range(35, 44) if i < 4 else 42.0), "sd": 100 + b * 17 + i * 3, "pos": Vector3(p.x, r.randf_range(-6, 12) + b * .8, p.y), "level": b * 5 + i, "type": types[(b * 3 + i * 2 + (b * i) % 3) % 7] if i < 4 else "boss"})
	for t in 900:                                # separate overlapping islands
		var ok := true
		for i in range(1, L.size()):
			for j in i:
				var d: Vector3 = L[i].pos - L[j].pos; d.y = 0; var m: float = (L[i].R + L[j].R) * 1.12 + 22
				if d.length() < m: ok = false; var s := d.normalized() * (m - d.length()) * .55; L[i].pos += s; if j > 0: L[j].pos -= s
		if ok: break
	var n := L.size(); var tr := 0
	while L.size() < n + 60 and tr < 3000:
		tr += 1; var p := Vector2.from_angle(r.randf() * TAU) * (70 + 800 * sqrt(r.randf())); var q := Vector3(p.x, r.randf_range(-12, 26), p.y); var rr := r.randf_range(9, 15); var ok := true
		for o in L: if Vector2(o.pos.x - q.x, o.pos.z - q.z).length() < o.R * 1.15 + rr + 12: ok = false; break
		if ok:
			var bb := 0; var bd := 1e9
			for o in L: if o.kind == "level" and o.pos.distance_to(q) < bd: bd = o.pos.distance_to(q); bb = o.biome
			L.append({"id": L.size(), "kind": "islet", "biome": bb, "R": rr, "sd": 900 + L.size() * 13, "pos": q, "level": bb * 5 + 2})
	return L

func _ready() -> void:
	for d in layout(): var s := Island.new(); s.setup(d); islands.append(s); add_child(s)
	home = islands[0]
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 48; sun.shadow_bias = .05; sun.shadow_normal_bias = 1.4; sun.shadow_opacity = .92; add_child(sun)
	env.background_mode = Environment.BG_COLOR; env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_depth_begin = 60; env.fog_depth_end = 620; env.fog_depth_curve = 1.0; env.fog_sky_affect = 0
	env.adjustment_enabled = true; env.glow_enabled = false; var w := WorldEnvironment.new(); w.environment = env; add_child(w)
	sky = MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1; sm.height = 2; sm.radial_segments = 24; sm.rings = 12; sky.mesh = sm; skym.shader = load("res://shaders/sky.gdshader"); sky.material_override = skym; sky.extra_cull_margin = 16000; sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sky)
	sea = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(2600, 2600); sea.mesh = pm; seam.shader = load("res://shaders/clouds.gdshader"); sea.material_override = seam; sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sea)
	for i in 11:
		var c := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(520, 130) * (1.0 + .35 * (i % 3)); c.mesh = q; var m := ShaderMaterial.new(); m.shader = load("res://shaders/card.gdshader"); m.set_shader_parameter("tex", load("res://assets/tex/cloud%d.webp" % (i % 3))); m.set_shader_parameter("haze", .25 + .08 * (i % 3)); c.material_override = m; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.extra_cull_margin = 2000; add_child(c); cards.append([c, m, i * TAU / 11, 820.0 + 60 * (i % 3), -8.0 + 26 * (i % 3)])
	amb = CPUParticles3D.new(); amb.amount = 46; amb.lifetime = 6; amb.preprocess = 5; amb.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; amb.emission_box_extents = Vector3(16, 6, 16); amb.direction = Vector3(1, -.3, .4); amb.spread = 30; amb.gravity = Vector3(0, -.25, 0); amb.initial_velocity_min = .5; amb.initial_velocity_max = 1.6; amb.angular_velocity_min = -90; amb.angular_velocity_max = 90; amb.scale_amount_min = .5; amb.scale_amount_max = 1.2; var qm := QuadMesh.new(); qm.size = Vector2(.13, .09); var pmx := StandardMaterial3D.new(); pmx.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pmx.vertex_color_use_as_albedo = true; pmx.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; pmx.cull_mode = BaseMaterial3D.CULL_DISABLED; qm.material = pmx; amb.mesh = qm; amb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(amb)

func at(p: Vector3) -> Island:                   # island below a point
	for s in islands:
		var d := Vector2(p.x - s.position.x, p.z - s.position.z)
		if d.length() < s.R * 1.25 and d.length() < s.edge(d.angle()): return s
	return null
func ground(p: Vector3) -> float:
	var s := at(p); return -1000.0 if not s else s.position.y + s.h(p.x - s.position.x, p.z - s.position.z)
func nearest(p: Vector3, kinds := ["home", "level", "islet"]) -> Island:
	var b: Island; var bd := 1e9
	for s in islands: if s.kind in kinds: var d := Vector2(p.x - s.position.x, p.z - s.position.z).length() - s.R; if d < bd: bd = d; b = s
	return b

func stream(p: Vector3) -> void:
	for s in islands:
		var d := Vector2(p.x - s.position.x, p.z - s.position.z).length() - s.R
		if not s.far and d < (430 if s.kind != "islet" else 200) and not _busy: _busy = true; s.build_far(); _busy = false; break
		if s.built and d > 150 and s != here: s.unbuild()
	if _busy: return
	var best: Island; var bd := 62.0
	for s in islands: if not s.built: var d := Vector2(p.x - s.position.x, p.z - s.position.z).length() - s.R; if d < bd: bd = d; best = s
	if best: _busy = true; await best.build(quality); _busy = false

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d(); if not cam: return
	var cp := cam.global_position; sky.global_position = cp; sea.global_position = Vector3(cp.x, minf(-34, cp.y - 30), cp.z)
	tday = fposmod(tday + dt / 600.0, 1.0); var el := sin((tday - .25) * TAU); var day := smoothstep(-.12, .30, el); var dusk := clampf(1.0 - absf(el - .06) / .30, 0, 1); var night := smoothstep(.02, -.22, el)
	var b := here.biome if here and here.kind != "home" else (0 if here else -1); var tsky := D.bio(b, "sky") if b >= 0 else Color("#6cb8f0"); var tfog := D.bio(b, "fog") if b >= 0 else Color("#d2ebf8")
	bio_mix.sky = bio_mix.sky.lerp(tsky, 1 - exp(-dt * .8)); bio_mix.fog = bio_mix.fog.lerp(tfog, 1 - exp(-dt * .8))
	var top: Color = (bio_mix.sky as Color).darkened(.28).lerp(Color("#5a5aa8"), dusk * .6).lerp(Color("#0e1540"), night); var mid: Color = bio_mix.sky.lerp(Color("#f0a0a0"), dusk * .75).lerp(Color("#26356e"), night); var hor: Color = bio_mix.fog.lerp(Color("#ffd2a0"), dusk * .8).lerp(Color("#4a5f9c"), night)
	var sd := Vector3(cos((tday - .25) * TAU) * .8, maxf(el, .0) * 1.1 + .12, .45).normalized(); var ld := sd if night < .5 else Vector3(-.4, .8, -.45).normalized()
	skym.set_shader_parameter("top", top); skym.set_shader_parameter("mid", mid); skym.set_shader_parameter("hor", hor); skym.set_shader_parameter("sun", sd); skym.set_shader_parameter("night", night); skym.set_shader_parameter("sunc", Color("#fff2cc").lerp(Color("#ff9a5a"), dusk) * (1 - night))
	seam.set_shader_parameter("lit", Color.WHITE.lerp(Color("#ffc8a8"), dusk).lerp(Color("#7a8cc8"), night)); seam.set_shader_parameter("dark", (bio_mix.sky as Color).lerp(Color.WHITE, .42).lerp(Color("#b47aa8"), dusk * .7).lerp(Color("#2a3570"), night)); seam.set_shader_parameter("hor", hor)
	for c in cards: c[0].global_position = Vector3(cp.x + cos(c[2] + Time.get_ticks_msec() * .0000012) * c[3], cp.y * .55 + c[4], cp.z + sin(c[2] + Time.get_ticks_msec() * .0000012) * c[3]); c[0].look_at(Vector3(cp.x, c[0].global_position.y, cp.z), Vector3.UP, true); c[1].set_shader_parameter("tint", Color.WHITE.lerp(Color("#ffc4a4"), dusk).lerp(Color("#6a7cc0"), night)); c[1].set_shader_parameter("hor", hor)
	sun.basis = Basis.looking_at(-ld, Vector3.UP); sun.light_color = Color("#fff4dc").lerp(Color("#ffb37a"), dusk * .8).lerp(Color("#9ab4ff"), night); sun.light_energy = lerpf(.95, .55, night)
	RenderingServer.global_shader_parameter_set("zl_shadow", Color(.62, .68, .88).lerp(Color(.74, .56, .66), dusk * .7).lerp(Color(.30, .36, .66), night)); RenderingServer.global_shader_parameter_set("zl_rim", Color(.75, .85, 1).lerp(Color(1, .7, .5), dusk).lerp(Color(.45, .6, 1), night))
	env.fog_light_color = hor; env.background_color = hor; env.fog_depth_end = lerpf(env.fog_depth_end, 620.0 * fogk, 1 - exp(-dt)); env.fog_depth_begin = lerpf(env.fog_depth_begin, 60.0 * fogk * fogk, 1 - exp(-dt)); env.adjustment_saturation = lerpf(env.adjustment_saturation, sat * 1.02, 1 - exp(-dt * 1.6)); env.adjustment_contrast = 1.05
	amb.global_position = cp - cam.global_basis.z * 10
	if b != amb_b: amb_b = b; amb.color = D.bio(maxi(b, 0), "acc").lerp(Color.WHITE, .35); amb.gravity = Vector3(0, .35 if b in [2, 3, 8, 9] else -.3, 0); amb.emitting = b >= 0
