class_name Hero extends Node3D
# anime figure assembled from parts; spring bones for hair, cape and skirt; blinking; expressions; weapon in hand or on the back
const SPR := {"hair1": [.5, 9.0], "hair2": [.85, 7.0], "hair3": [1.2, 6.0], "hairL": [.45, 9.0], "hairR": [.45, 9.0], "cape1": [.7, 8.0], "cape2": [1.0, 6.5], "cape3": [1.3, 5.5]}
const SK := ["F", "FL", "L", "BL", "B", "BR", "R", "FR"]
var look := {"hair": 0, "hc": "#f2c46b", "sc": "#fff1e8", "ec": "#5aa7ff", "theme": "bluete", "cut": 0, "eyes": 0, "body": 0}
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
var _gz := Vector2.ZERO
var _gzt := Vector2.ZERO
var _gzn := 1.0
var _sk := []
var _bn := {}
var _grip := 0.0
var _face_t := 0.0
var cur := ""
var aur: Node3D
var _au := ""
var scan := ""                                         # name of the sculpted model, "" = built from parts
var _rest := []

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
	for i in 8: _sk.append([skel.find_bone("sk1" + SK[i]), skel.find_bone("sk2" + SK[i]), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, i * TAU / 8])
	for b in ["finL", "finR", "handL", "handR", "legL", "legR", "chest", "neck", "hips", "head"]: _bn[b] = skel.find_bone(b)
	apply(look); face(0); play("idle"); _lastp = global_position if is_inside_tree() else Vector3.ZERO

func _mat(m: MeshInstance3D) -> ShaderMaterial:
	var k := Lib.hero(); m.material_override = k; mats.append(k); m.extra_cull_margin = 1.0; return k

func _wear(key: String, file: String, mesh: String) -> void:
	if parts.has(key): mats.erase(parts[key].material_override); parts[key].queue_free(); parts.erase(key)
	var src: Node = Lib.scene(file).instantiate(); var m: MeshInstance3D = src.find_child(mesh, true, false)
	if m: m.owner = null; m.get_parent().remove_child(m); m.name = key; skel.add_child(m); m.skeleton = NodePath(".."); parts[key] = m; _mat(m)
	src.free()

func _drop(key: String) -> void:
	if parts.has(key): mats.erase(parts[key].material_override); parts[key].queue_free(); parts.erase(key)

func _body(n: String) -> void:                              # swap between the built figure and a sculpted one, bones included
	if _rest.is_empty(): for i in skel.get_bone_count(): _rest.append(skel.get_bone_rest(i))
	scan = n; parts.face.visible = n == ""; _drop("hair"); _drop("outfit"); var R := _rest
	if n != "":
		var src: Node = Lib.scene("s_" + n).instantiate(); var sk: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]; R = []
		for i in skel.get_bone_count(): var j := sk.find_bone(skel.get_bone_name(i)); R.append(sk.get_bone_rest(j) if j >= 0 else _rest[i])
		for q in [["outfit", "body"], ["hair", "face"]]:
			var m: MeshInstance3D = src.find_child("scan_" + q[1], true, false); m.owner = null; m.get_parent().remove_child(m); m.name = q[0]; skel.add_child(m); m.skeleton = NodePath(".."); parts[q[0]] = m
			var k := Lib.scan(n, q[1]); m.material_override = k; mats.append(k); m.extra_cull_margin = 1.0
		src.free()
	for i in R.size(): skel.set_bone_rest(i, R[i]); skel.reset_bone_pose(i)
	skel.motion_scale = R[_bn.hips].origin.y / _rest[_bn.hips].origin.y; var c := cur; cur = ""; if c != "": play(c, ap.speed_scale, 0, true)

func apply(d: Dictionary) -> void:
	look = look.merged(d, true); var th := maxi(D.TH.find(str(look.theme)), 0); var sn := str(d.get("scan", ""))
	if sn != scan: _body(sn)
	if scan == "": _wear("hair", "hair", "hair_%d" % int(look.hair)); _wear("outfit", "o_" + D.TH[th], "outfit_%s_%s" % [D.TH[th], "ab"[int(look.cut)]])
	var hc := Color(look.hc); var ec := Color(look.ec); var tp := Color.from_hsv(fposmod(hc.h + (.045 if hc.h < .16 or hc.h > .62 else -.045), 1.0), hc.s * .80, minf(1.0, hc.v * 1.12 + .05)) if not look.has("hc2") else Color(look.hc2)
	fx("tint", hc); fx("tip", tp); fx("skin", Color(look.sc)); fx("acc", Color(D.FIG[th][0])); fx("met", Color(D.FIG[th][1]))
	fx("eye1", Color.from_hsv(ec.h, minf(1.0, ec.s * 1.15), ec.v * .74)); fx("eye2", Color.from_hsv(fposmod(ec.h - .06, 1.0), ec.s * .80, 1.0)); fx("eye_shape", int(look.eyes)); fx("blush", .30 if int(look.body) == 1 else .55); fx("eyeh", .86 if int(look.body) == 1 else 1.0); skel.scale = Vector3.ONE * (1.055 if int(look.body) == 1 and scan == "" else 1.0)
	_line("skin", Color(look.sc)); _line("tint", hc); var au := "%d%s" % [int(look.get("asc", 0)), look.get("glow", "#ffe08a")]
	if au != _au:
		_au = au; if aur: aur.queue_free()
		aur = Rise.light(int(look.get("asc", 0)), Color(look.get("glow", "#ffe08a")).lerp(Color("#ffdf9a"), .25)); add_child(aur)

func _line(k: String, v: Variant) -> void:
	for m in mats: if m.next_pass: m.next_pass.set_shader_parameter(k, v)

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
			w.transform = Transform3D(Basis.from_euler(Vector3(PI, 0, 0) if fist else Vector3(PI / 2, PI if bow else 0.0, 0)), Vector3(.010 * (-1 if i == 1 or bow else 1), -.082, .006))
			if bow: w.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(90), 0, 0)), Vector3(-.010, -.082, .006))
		else:
			var long: bool = wtype in ["speer", "stab", "sense", "grossschwert", "hammer"]
			w.reparent(back, false); w.transform = Transform3D(Basis.from_euler(Vector3(0, 0, (.7 if i == 0 else -.7) + (PI if not long and not bow and wtype != "chakram" else 0.0))), Vector3((-.12 if long else .14) * (1 if i == 0 else -1) if wtype != "chakram" else 0.0, .13 if not long else .0, -.215))
		if w.get_parent() != back: w.scale /= 1.0 if scan != "" else .95 if int(look.body) == 1 else .86

func play(a: String, speed := 1.0, blend := .12, restart := false) -> void:
	if cur == a and not restart: ap.speed_scale = speed; return
	if not ap.has_animation(a): return
	cur = a; ap.speed_scale = speed
	if restart: ap.stop(true)
	ap.play(a, blend)

func length(a: String) -> float: return ap.get_animation(a).length if ap.has_animation(a) else .5

# expressions: mouth, eyes (0 open 1 closed 2 happy), brow raise, brow angle
const FACE := [[0, 0, 0.0, 0.0], [1, 2, .004, -.10], [2, 0, .005, -.22], [3, 0, -.003, .20], [4, 0, -.004, .30], [5, 0, .001, .06], [1, 0, .003, -.05], [3, 1, .001, -.12]]
func face(i: int, dur := 0.0) -> void:
	_face = i; _face_t = dur; if not parts.has("face"): return
	var f: Array = FACE[i]; var m: ShaderMaterial = parts.face.material_override; m.set_shader_parameter("mouth", f[0]); m.set_shader_parameter("eye_mode", f[1]); m.set_shader_parameter("brow", Vector2(f[2], f[3])); if scan != "": parts.hair.material_override.set_shader_parameter("eye_mode", f[1])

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
	if cur in ["down"]: ey = .0
	_gzn -= dt; if _gzn < 0: _gzn = randf_range(.8, 3.2); _gzt = Vector2(randf_range(-.035, .035), randf_range(-.012, .016)) if randf() < .6 else Vector2.ZERO
	_gz = _gz.lerp(_gzt, 1.0 - exp(-22 * dt)); var fm: ShaderMaterial = parts.face.material_override; fm.set_shader_parameter("open", ey); fm.set_shader_parameter("gaze", _gz); if scan != "": parts.hair.material_override.set_shader_parameter("open", ey)
	var v := (global_position - _lastp) / dt; _lastp = global_position
	if v.length() > 40: v = Vector3.ZERO
	_vel = _vel.lerp(v, 1.0 - exp(-10 * dt)); var lv := global_basis.orthonormalized().inverse() * _vel
	var yaw := global_rotation.y; var dy := wrapf(yaw - _yaw, -PI, PI) / dt; _yaw = yaw
	var air := clampf(-lv.y * .10, -.5, 1.2)
	for b in _sp:
		var s: Array = _sp[b]; if s[0] < 0: continue
		var k: float = SPR[b][0]; var f: float = SPR[b][1]
		var tg := Vector3(clampf(lv.z * .055, -.25, .5) + maxf(air, 0) * .8 + .03 * sin(_t * 2.1 + s[0]), 0, clampf(-lv.x * .05, -.4, .4) + clampf(dy * .035, -.35, .35) + .03 * sin(_t * 1.7 + s[0] * .7)) * k
		s[2] += ((tg - s[1]) * f * f - s[2] * f * 1.1) * dt; s[1] += s[2] * dt
		skel.set_bone_pose_rotation(s[0], Quaternion.from_euler(s[1]))
	# skirt and coat tails: eight chains that swing and are pushed out by the thighs
	var ql := skel.get_bone_pose_rotation(_bn.legL); var qr := skel.get_bone_pose_rotation(_bn.legR); var dl := ql * Vector3.DOWN; var dr := qr * Vector3.DOWN
	var wind := Vector2(clampf(-lv.x * .035, -.35, .35), clampf(-lv.z * .045, -.42, .3)); var puff := clampf(maxf(air, 0) * .55, 0, .7)
	for c in _sk:
		if c[0] < 0: continue
		var o := Vector2(sin(c[5]), cos(c[5])); var push := 0.0
		for q in [[dl, .30], [dr, -.30]]: var v2 := Vector2(q[0].x, q[0].z).normalized() * Vector3.DOWN.angle_to(q[0]); var near := clampf(1.15 - absf(o.x - q[1] * 1.6) * .75, 0, 1); push = maxf(push, v2.dot(o) * near)
		var tg := wind + o * (puff + .02 + clampf(dy * dy * .004, 0, .5) + .018 * sin(_t * 1.9 + c[5] * 2.0)); var out := tg.dot(o); if out < push * .95: tg += o * (push * .95 - out)
		c[3] += ((tg - c[2]) * 110.0 - c[3] * 15.0) * dt; c[2] += c[3] * dt; var hard: float = c[2].dot(o); if hard < push * .92: c[2] += o * (push * .92 - hard)
		c[4] = c[4].lerp(c[2], 1.0 - exp(-9 * dt)); var d2: Vector2 = c[4] * 1.35 - c[2] - o * maxf(0, push - .65) * 1.1
		skel.set_bone_pose_rotation(c[0], Quaternion.from_euler(Vector3(-c[2].y, 0, c[2].x))); skel.set_bone_pose_rotation(c[1], Quaternion.from_euler(Vector3(-d2.y, 0, d2.x)))
	if aur: Rise.move(aur, _t, dt, skel.get_bone_global_pose(_bn.chest).origin + Vector3(0, .10, 0), skel.get_bone_global_pose(_bn.head) * Vector3(0, .30, 0), _vel.length())
	_grip = move_toward(_grip, 1.0 if drawn and cur not in ["wave", "cheer", "hug", "sit"] else .12, dt * 7); var fl: float = _grip if wtype in ["bogen", "doppelklingen", "faeuste"] or cur == "guard" else maxf(.12, _grip * .45)
	skel.set_bone_pose_rotation(_bn.finL, Quaternion.from_euler(Vector3(0, 0, -1.25 * fl))); skel.set_bone_pose_rotation(_bn.finR, Quaternion.from_euler(Vector3(0, 0, 1.25 * _grip)))
	if scan != "": return
	var man := int(look.body) == 1; skel.set_bone_pose_scale(_bn.head, Vector3(1.04, 1.08, 1.07) if man else Vector3.ONE * 1.12); for h in ["handL", "handR"]: skel.set_bone_pose_scale(_bn[h], Vector3.ONE * (.95 if man else .86))
	var bk := 1.11 if int(look.body) == 1 else 1.0; skel.set_bone_pose_scale(_bn.chest, Vector3(bk, 1.0 + (bk - 1) * .4, 1.0 + (bk - 1) * .7)); skel.set_bone_pose_scale(_bn.neck, Vector3(1 / bk, 1 / (1.0 + (bk - 1) * .4), 1 / (1.0 + (bk - 1) * .7)))
