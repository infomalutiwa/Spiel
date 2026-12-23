class_name Hero extends Node3D
# anime figure assembled from parts; spring bones for hair, cape and skirt; blinking; expressions; weapon in hand or on the back
const SPR := {"hair1": [.55, 9.0], "hair2": [.9, 7.0], "hair3": [1.2, 6.0], "hairL": [.5, 9.0], "hairR": [.5, 9.0], "cape1": [.7, 8.0], "cape2": [1.0, 6.5], "cape3": [1.3, 5.5], "skF": [.5, 9.0], "skB": [.8, 8.0]}
var look := {"hair": 0, "hc": "#f2c46b", "sc": "#fff1e8", "ec": "#5aa7ff", "theme": "bluete", "cut": 0}
var skel: Skeleton3D
var ap: AnimationPlayer
var parts := {}
var mats: Array[ShaderMaterial] = []
var hand_r: BoneAttachment3D
var hand_l: BoneAttachment3D
var back: BoneAttachment3D
var weapon: Node3D
var weapon2: Node3D
var wtype := ""
var wtheme := ""
var drawn := false
var _sp := {}
var _lastp := Vector3.ZERO
var _vel := Vector3.ZERO
var _yaw := 0.0
var _t := 0.0
var _blink := 2.0
var _face := 0
var _face_t := 0.0
var cur := ""

func _ready() -> void:
	if not skel: build()

func build() -> void:
	var sc: Node3D = Lib.scene("hero").instantiate(); add_child(sc)
	skel = sc.find_children("*", "Skeleton3D", true, false)[0]; ap = sc.find_children("*", "AnimationPlayer", true, false)[0]
	ap.playback_default_blend_time = .12
	for m in skel.find_children("*", "MeshInstance3D", true, false): parts[str(m.name)] = m; _mat(m)
	for a in [["handR", "hand_r"], ["handL", "hand_l"], ["chest", "back"]]:
		var b := BoneAttachment3D.new(); b.bone_name = a[0]; skel.add_child(b); set(a[1], b)
	for b in SPR: _sp[b] = [skel.find_bone(b), Vector3.ZERO, Vector3.ZERO]
	apply(look); face(0); play("idle"); _lastp = global_position if is_inside_tree() else Vector3.ZERO

func _mat(m: MeshInstance3D, c := Color.WHITE, thin := 1.0) -> ShaderMaterial:
	var k := Lib.toon(c, thin); m.material_override = k; mats.append(k); m.extra_cull_margin = 1.0; return k

func _wear(key: String, file: String, mesh: String, c := Color.WHITE) -> void:
	if parts.has(key): mats.erase(parts[key].material_override); parts[key].queue_free(); parts.erase(key)
	var src: Node = Lib.scene(file).instantiate(); var m: MeshInstance3D = src.find_child(mesh, true, false)
	if m: m.owner = null; m.get_parent().remove_child(m); m.name = key; skel.add_child(m); m.skeleton = NodePath(".."); parts[key] = m; _mat(m, c)
	src.free()

func apply(d: Dictionary) -> void:
	look = look.merged(d, true)
	_wear("hair", "hair", "hair_%d" % int(look.hair), Color(look.hc)); _wear("outfit", "o_" + str(look.theme), "outfit_%s_%s" % [look.theme, "ab"[int(look.cut)]])
	parts.skin.material_override.set_shader_parameter("tint", Color(look.sc)); parts.iris.material_override.set_shader_parameter("tint", Color(look.ec)); parts.brows.material_override.set_shader_parameter("tint", Color(look.hc).darkened(.35))

func set_weapon(type: String, theme: String) -> void:
	if type == wtype and theme == wtheme: return
	wtype = type; wtheme = theme
	for w in [weapon, weapon2]: if is_instance_valid(w): w.queue_free()
	weapon = null; weapon2 = null
	if type == "": return
	weapon = Lib.model("w_" + type, "%s_%s" % [type, theme]); weapon2 = Lib.model("w_" + type, "%s_%s" % [type, theme]) if type in ["doppelklingen", "faeuste"] else null
	add_child(weapon); if weapon2: add_child(weapon2)
	_place()

func draw(on: bool) -> void:
	if on != drawn: drawn = on; _place()

func _place() -> void:
	if not is_instance_valid(weapon): return
	var bow := wtype == "bogen"; var fist := wtype == "faeuste"
	for i in 2:
		var w: Node3D = [weapon, weapon2][i]
		if not is_instance_valid(w): continue
		if drawn or fist:
			w.reparent(hand_l if (i == 1 or bow) else hand_r, false)
			w.transform = Transform3D(Basis.from_euler(Vector3(PI, 0, 0) if fist else Vector3(PI / 2, PI if bow else 0.0, 0)), Vector3(0, -.05, .02))
			if bow: w.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(90), 0, 0)), Vector3(0, -.05, .02))
		else:
			var long: bool = wtype in ["speer", "stab", "sense", "grossschwert", "hammer"]
			w.reparent(back, false); w.transform = Transform3D(Basis.from_euler(Vector3(0, 0, (.7 if i == 0 else -.7) + (PI if not long and not bow and wtype != "chakram" else 0.0))), Vector3((-.12 if long else .20) * (1 if i == 0 else -1) if wtype != "chakram" else 0.0, .10 if not long else .0, -.24))

func play(a: String, speed := 1.0, blend := .12, restart := false) -> void:
	if cur == a and not restart: ap.speed_scale = speed; return
	if not ap.has_animation(a): return
	cur = a; ap.speed_scale = speed
	if restart: ap.stop(true)
	ap.play(a, blend)

func length(a: String) -> float: return ap.get_animation(a).length if ap.has_animation(a) else .5

func face(i: int, dur := 0.0) -> void:
	_face = i; _face_t = dur
	for k in 3: if parts.has("mouth%d" % k): parts["mouth%d" % k].visible = k == i

func fx(name_: String, v: Variant) -> void:
	for m in mats: m.set_shader_parameter(name_, v)
	for w in [weapon, weapon2]: if is_instance_valid(w): Lib.param(w, name_, v)

func _process(dt: float) -> void:
	if not skel: return
	_t += dt; dt = clampf(dt, .001, .05)
	if _face_t > 0: _face_t -= dt; if _face_t <= 0: face(0)
	_blink -= dt
	var ey := 1.0
	if _blink < .16: ey = clampf(absf(_blink - .08) / .08, .08, 1.0)
	if _blink < 0: _blink = randf_range(1.6, 5.0)
	if cur in ["down"]: ey = .1
	for e in ["eyeL", "eyeR"]: skel.set_bone_pose_scale(skel.find_bone(e), Vector3(1, ey, 1))
	var v := (global_position - _lastp) / dt; _lastp = global_position
	if v.length() > 40: v = Vector3.ZERO
	_vel = _vel.lerp(v, 1.0 - exp(-10 * dt)); var lv := global_basis.orthonormalized().inverse() * _vel
	var yaw := global_rotation.y; var dy := wrapf(yaw - _yaw, -PI, PI) / dt; _yaw = yaw
	var air := clampf(-lv.y * .10, -.5, 1.2)
	for b in _sp:
		var s: Array = _sp[b]; if s[0] < 0: continue
		var k: float = SPR[b][0]; var f: float = SPR[b][1]
		var tg := Vector3(clampf(lv.z * .055, -.25, .5) + maxf(air, 0) * .8 + .03 * sin(_t * 2.1 + s[0]), 0, clampf(-lv.x * .05, -.4, .4) + clampf(dy * .035, -.35, .35) + .03 * sin(_t * 1.7 + s[0] * .7)) * k
		if b == "skF": tg.x = minf(tg.x, .05) - .25 * clampf(lv.z * .1, 0, 1)
		s[2] += ((tg - s[1]) * f * f - s[2] * f * 1.1) * dt; s[1] += s[2] * dt
		skel.set_bone_pose_rotation(s[0], Quaternion.from_euler(s[1]))
