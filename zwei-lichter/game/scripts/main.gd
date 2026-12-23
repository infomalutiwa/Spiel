class_name Game extends Node3D
static var I: Game
var world := World.new(); var fx := FX.new(); var ui: UI; var net := Net.new(); var inp := Inp.new(); var no_inp := Inp.new(); var aud := Aud.new(); var lvl = Level.new(); var homeb := Home.new()
var me := Player.new(); var other: Player; var players: Array = []; var enemies := {}; var nid := 1; var cam := Camera3D.new(); var cam_yaw := 0.6; var cam_p := .32; var cam_d := 5.5; var cam_pos := Vector3.ZERO
var sv := {}; var playing := false; var haz_: Array = []; var picks: Array = []; var band: MeshInstance3D; var bandm: ShaderMaterial; var band_flash := 0.0; var spirit: Node3D; var spirit_cd := 0.0; var spv := Vector3.ZERO; var pet: Node3D; var pett := ""
var tsend := 0.0; var tsnap := 0.0; var tsave := 0.0; var tstream := 0.0; var stop_t := 0.0; var bandn := 0.0; var pots := 3; var bstat := {}; var combat := 0.0; var bossE: Enemy; var tutor := 0; var use_t := {}; var test := {}; var last_reg := ""
const SAVE := "user://zwei_lichter.json"

static func fresh() -> Dictionary: return {"v": 1, "name": "", "look": {"hair": 0, "hc": "#f2b0c0", "sc": "#fff1e8", "ec": "#5aa7ff", "theme": "bluete", "cut": 0, "eyes": 0, "body": 0}, "el": "glut", "weapons": [{"type": "schwert", "th": "bluete", "r": 0, "lv": 0, "pk": []}], "w": 0, "relics": [], "eq": [-1, -1, -1, -1], "mats": {"holz": 12, "stein": 8, "staub": 60}, "xp": 0.0, "lvl": 1, "pts": 0, "tal": {}, "skill": {}, "ult": {}, "band": 0, "hero": "", "asc": 0, "sl": {}, "star": {}, "lit": {}, "build": [], "boats": ["bluete"], "boat": "bluete", "outfits": ["bluete0", "bluete1"], "pets": [], "pet": "", "kills": {}, "chests": {}, "time": 0, "tut": 0, "opt": {"vol": .7, "mus": .5, "q": 1, "sens": 1.0}}
func _ready() -> void:
	I = self; Inp.setup(); process_priority = -5; sv = fresh(); _dice(); load_save()
	Lib.lowq = OS.has_feature("web_android") or OS.has_feature("web_ios"); world.quality = .35 if Lib.lowq else 1.0
	for n in [world, fx, net, aud, lvl, homeb]: add_child(n)
	cam.far = 2400; cam.near = .12; cam.fov = 55; add_child(cam); cam.current = true
	me.local = true; players = [me]; add_child(me); me.position = Vector3(3, 6, 9); me.safe = me.position; me.apply(prof()); calc(); me.hp = me.mhp; if Lib.lowq: get_viewport().scaling_3d_scale = .8; get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	band = MeshInstance3D.new(); band.mesh = ImmediateMesh.new(); bandm = FX.sh("band"); band.material_override = bandm; band.extra_cull_margin = 60; band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(band)
	spirit = Lib.model("common", "spirit"); add_child(spirit); spirit.position = me.position + Vector3(1, 1.5, 0); set_pet(sv.pet)
	net.msg.connect(on_net); net.state.connect(on_state); ui = UI.new(); var cl := CanvasLayer.new(); add_child(cl); cl.add_child(ui); ui.setup(); print("ZL ready")
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("location.search"); for a in str(q).trim_prefix("?").split("&"): var kv := a.split("="); test[kv[0]] = kv[1] if kv.size() > 1 else "1"
	for a in OS.get_cmdline_user_args(): var kv := a.split("="); test[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if test.has("demo"): add_child(load("res://scripts/demo.gd").new())
	elif test.has("sim"): add_child(load("res://scripts/sim.gd").new())
	elif test.has("join"): ui.join_link(test.join)

# ---------------------------------------------------------------- roles
func coop() -> bool: return is_instance_valid(other)
func is_host() -> bool: return net.role != "guest" or not net.peer
func partner() -> Player: return other if coop() else null
func partner_or_spirit() -> Node3D: return other if coop() and other.st != "down" else spirit
func player_by(id: int) -> Player: 
	for p in players: if p.pid == id: return p
	return me
static func v2a(v: Vector3) -> Vector3: return v
static func a2v(v: Vector3) -> Vector3: return v
func rules() -> Array: return lvl.st.get("rules", []) if lvl.active() else []
func closest_player(p: Vector3, r: float) -> Player:
	var b: Player; var bd := r
	for q in players: if q.st not in ["down", "boat", "ride"]: var dd: float = q.position.distance_to(p); if dd < bd: bd = dd; b = q
	return b
func paused_ui() -> bool: return not playing or ui.blocking()
func building() -> bool: return homeb.active
func tal(el: String, i: int) -> bool: return me.el == el and i in sv.tal.get(el, [])
func boat_speed() -> float: return 1.0 + .06 * sv.boats.size()

# ---------------------------------------------------------------- events: apply here and at the partner
func tx(d: Dictionary) -> void: net.send(d)
func event(e: Dictionary) -> void: net.send(e); on_event(e)
func cast_haz(h: Dictionary) -> void: event({"t": "haz", "h": h})
func on_event(e: Dictionary) -> void:
	match e.t:
		"atk": var n: Enemy = enemies.get(e.i); if n: n.attack(e)
		"haz": haz(e.h)
		"bur": var n: Enemy = enemies.get(e.i); if n: n.burrow(e.p)
		"frz": var n: Enemy = enemies.get(e.i); if n: n.frozen = e.d; n.act = {}; Lib.param(n.rig, "tint", Color(.7, 1.1, 1.6)); fx.ball(n.c(), n.rad * 2, Color("#c8f0ff"), .5); fx.number(n.c(), "Gefroren", Color("#9ae0ff"), .9); sfx("freeze", n.position)
		"duo": _duo(e)
		"cast": player_by(e.pid).do_cast(e)
		"kill": _killed(e)
		"spawn": _spawn(e.o)
		"lv": lvl.sync(e.s)
		"done": lvl.done(e)
		"phase": var n: Enemy = enemies.get(e.i); if n: n.phase = e.n; n.st = "atk"; n.stt = 1.6; n.act = {}; n.play("special", .8, true); fx.ring(n.position, 14, Color("#ff5a6a"), 1.0); fx.quake(.8); sfx("roar", n.position); me.pushv = (me.position - n.position).normalized() * 9 if me.position.distance_to(n.position) < 9 else me.pushv; ui.toast("%s wird wütend!" % n.title if n.title != "" else "Phase %d" % (e.n + 1))
		"say": ui.toast(e.m)
		"clr": clear_enemies()
		"hl": fx.ring(e.p, 9, Color("#8affb0"), .8)
		"spl": fx.ball(e.p + Vector3(0, 1, 0), 3.5, Color("#c8f0ff"), .35); fx.burst(e.p + Vector3(0, 1, 0), Color("#c8f0ff"), 14, 8)
		"respawn": _respawn()
		"tone": sfx("light" if false else "rare", e.p); fx.ring(e.p, 6, Color("#ffe8a0"), .9); fx.beam(e.p, e.p + Vector3(0, 24, 0), Color("#ffe8a0"), .7, 1.2)
		"open": lvl.open_chest(e.id, e.i, false)
		"rise": var p := player_by(e.pid); if p: var cc := Color(p.elc()); p.hero.play("cheer", .8, .15, true); p.ct = 2.2; p.hero.face(1, 3); fx.beam(p.position, p.position + Vector3(0, 40, 0), Color("#fff0c0"), 1.4, 2.2); fx.ring(p.position, 7, cc, 1.0); fx.ball(p.c(), 3.0, cc, .9); fx.burst(p.c(), cc, 40, 8); sfx("light", p.position); fx.quake(.4)
		"emote": var p := player_by(e.pid); p.emote = e.a; if p != me: p.hero.play(e.a); p.ct = 4.0; p.hero.face(1, 4)
		"build": homeb.sync(e.b)
		"heart": _heart(e)
func on_net(d: Dictionary) -> void:
	match d.t:
		"hello": 
			if not coop(): other = Player.new(); other.pid = 1 if is_host() else 0; me.pid = 0 if is_host() else 1; add_child(other); players = [me, other]; other.position = me.position; other.np = me.position
			other.apply(d.p); other.mhp = d.get("mh", 100)
			if d.get("re", true): tx({"t": "hello", "p": prof(), "re": false, "mh": me.mhp})
			if is_host(): tx({"t": "world", "lit": sv.lit, "build": sv.build, "td": world.tday, "p": me.position, "lv": lvl.st}); for n in enemies.values(): tx({"t": "spawn", "o": n.get_meta("o")})
			ui.on_partner(true)
		"world": world.tday = d.td; lvl.lit = d.lit; homeb.sync(d.build); lvl.sync(d.lv); if me.position.distance_to(d.p) > 30: me.position = d.p + Vector3(1.2, .5, 0); me.st = "free"; me.vel = Vector3.ZERO
		"s": if coop(): other.np = d.p; other.nyaw = d.y; other.nanim = d.a; other.hp = d.h; other.mhp = d.m; other.ult = d.u; other.fight = d.f; if other.st != d.st: other.st = d.st; if d.st == "ride": other.ride = me
		"pa": if coop(): _pa(d)
		"hit": if is_host(): var n: Enemy = enemies.get(d.i); if n: n.take(d.d, d.e, d.c, other, d.o)
		"e": _snap(d.l)
		"wipe": if is_host(): lvl.reset()
		"use": if is_host(): lvl.use(d.o, 1)
		"prof": if coop(): other.apply(d.p)
		_: on_event(d)
func _pa(d: Dictionary) -> void:
	other.nyaw = d.y; other.yaw = d.y; other.fight = 5; if d.a == "dash": other.hero.play("dash", 1.2, .04, true); other.ct = .24; fx.ball(other.c(), .6, other.elc(), .3); return
	other.hero.play(d.a, d.s, .06, true); other.ct = other.hero.length(d.a) * .7 / d.s; var W: Dictionary = D.WEAPON[other.wtype]; var t: Enemy = enemies.get(d.g); fx.later(W.c[mini(d.i, W.c.size() - 1)][1] / d.s, func(): if coop(): other.swing(d.i, d.i == W.c.size() - 1, false, t))
func on_state(s: String) -> void:
	if s == "join": tx({"t": "hello", "p": prof(), "re": true, "mh": me.mhp})
	if s in ["left", "closed"]:
		if coop(): other.queue_free(); other = null; players = [me]; me.pid = 0; ui.on_partner(false)
		if s == "closed" or net.role == "guest": net.stop(); lvl.lit = sv.lit; homeb.sync(sv.build); clear_enemies(); lvl.sync({})
	ui.on_net(s)
func prof() -> Dictionary: return {"name": sv.name if sv.name != "" else Rise.HEROES[sv.hero][0] if Rise.HEROES.has(sv.hero) else "Licht", "look": sv.look.merged({"asc": sv.asc if sv.opt.get("glanz", true) else 0, "glow": D.ELC[sv.el]}, true), "el": sv.el, "w": sv.weapons[sv.w], "boat": sv.boat}
func send_state(_force := false) -> void: tsend = 0
func push_profile() -> void: me.apply(prof()); calc(); tx({"t": "prof", "p": prof()}); save()

# ---------------------------------------------------------------- main loop
# keep it smooth: render coarser when frames are slow, sharper again when there is room
var ft := .016; var fc := 3.0
func _adapt(dt: float) -> void:
	ft = lerpf(ft, minf(dt, .2), .05); fc -= dt; if fc > 0 or test.has("demo"): return
	var v := get_viewport(); var top := .85 if Lib.lowq else 1.0; var s := v.scaling_3d_scale
	if ft > .024 and s > .5: v.scaling_3d_scale = maxf(.5, s - .1); fc = 1.5
	elif ft < .0175 and s < top: v.scaling_3d_scale = minf(top, s + .05); fc = 6.0
	if ft > .03 and s <= .6 and v.msaa_3d != Viewport.MSAA_DISABLED: v.msaa_3d = Viewport.MSAA_DISABLED
func _process(dt: float) -> void:
	_adapt(dt / maxf(Engine.time_scale, .01))
	dt = minf(dt, .05); if stop_t > 0: stop_t -= dt / maxf(Engine.time_scale, .01); if stop_t <= 0: Engine.time_scale = 1.0
	inp.poll(not ui.blocking() and not ui.over_ui() and not ui.touch); fx.tick(dt); _haz(dt); _picks(dt); lvl.tick(dt); _camera(dt); _band(dt); _pet(dt); world.here = world.at(me.position); combat = maxf(0, combat - dt)
	tstream -= dt; if tstream <= 0: tstream = .25; world.stream(me.position); _region()
	if not playing: cam_yaw += dt * .05; return
	if net.peer:
		tsend -= dt; if tsend <= 0: tsend = .07; tx({"t": "s", "p": me.position, "y": me.yaw, "a": me.hero.cur, "h": me.hp, "m": me.mhp, "u": me.ult, "f": me.fight, "st": me.st})
		tsnap -= dt
		if tsnap <= 0 and is_host():
			tsnap = .1; tx({"t": "e", "l": _pack()})
	tsave -= dt; if tsave <= 0: tsave = 15; save()
	if not ui.blocking() and me.st not in ["down"]: _use()
	if inp.hit("bag"): ui.toggle("char")
	if inp.hit("map"): ui.toggle("map")
	if inp.hit("build"): homeb.toggle()
	if inp.hit("emote"): ui.toggle("emote")
	if inp.hit("esc"): ui.esc()
	bandn -= dt
func _pack() -> Array:
	var L := []; for n in enemies.values(): if not n.dead: L.append([n.id, n.position, snappedf(n.yaw, .01), n.hp, n.mhp, n.vel.length(), n.shield, n.phase])
	return L
func _region() -> void:
	var h := world.here; if not h or not playing: return
	var k := str(h.id); var un = h.kind == "level" and not lvl.lit.has(str(h.level)); world.sat = .62 if un else 1.0; world.fogk = (.42 if un else 1.0) * (.35 if "dunkel" in rules() else 1.0); aud.mood(h.biome if h.kind != "home" else -1, combat > 0, is_instance_valid(bossE))
	if k != last_reg: last_reg = k; if h.kind != "islet": ui.region("Zuhause" if h.kind == "home" else D.BIOME[h.biome].n, "Eure Insel" if h.kind == "home" else "Insel %d · %s%s" % [h.level + 1, D.LEVEL[h.ltype][0], " · erleuchtet" if not un else ""])
func _dice() -> void: Rise.wear(sv, Rise.FREE[int(Time.get_unix_time_from_system() * 1000.0) / 7 % 4])
func _unhandled_input(e: InputEvent) -> void:
	if ui and ui.touch_input(e): return
	if e is InputEventMouseMotion and playing and not ui.blocking() and e.relative.length() < 260 and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE)): look(e.relative * .0032)
	if e is InputEventMouseButton and e.pressed and playing and not ui.blocking():
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: cam_d = maxf(3.2, cam_d - .5)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: cam_d = minf(11, cam_d + .5)
		elif not ui.touch and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func look(r: Vector2) -> void: cam_yaw -= r.x * sv.opt.sens; cam_p = clampf(cam_p + r.y * sv.opt.sens, -.35, 1.25)
func _camera(dt: float) -> void:
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if j.length() > .15 and playing: look(j * dt * 2.6)
	var b := me.st in ["boat", "ride"]; if b and absf(inp.move.x) > .1: cam_yaw = lerp_angle(cam_yaw, me.yaw + PI, 1 - exp(-1.2 * dt))
	var dd := cam_d if not b else 13.0; if not playing: dd = 5.0
	if is_instance_valid(bossE): dd += 2.0
	var f := me.position + Vector3(0, 1.35 if not b else 2.2, 0); if homeb.active: f = homeb.cur; dd = 13.0; 
	cam_pos = cam_pos.lerp(f, 1 - exp(-14 * dt)) if cam_pos.distance_to(f) < 12 else f
	var p := cam_p if not homeb.active else maxf(cam_p, .7); var q := cam_pos + Vector3(sin(cam_yaw) * cos(p), sin(p), cos(cam_yaw) * cos(p)) * dd; var g := world.ground(q); if g > -500 and q.y < g + .35 and q.y > g - 8: q.y = g + .35
	var sh := fx.shake * fx.shake * .5; cam.position = q + Vector3(randf_range(-sh, sh), randf_range(-sh, sh), randf_range(-sh, sh)); cam.look_at(cam_pos if playing else cam_pos + Vector3(0, .1, 0)); cam.fov = lerpf(cam.fov, 55.0 + (9 if me.hero.cur == "sprint" else 0) + (clampf(me.bs.v * .5, 0, 16) if me.st == "boat" else 0.0), 1 - exp(-4 * dt)); sfx_listener()
	var is_ := world.here; if is_ and is_.gmat: is_.gmat.set_shader_parameter("pl", me.position); is_.gmat.set_shader_parameter("pl2", other.position if coop() else Vector3.ZERO)
func sfx_listener() -> void: aud.lp = cam_pos
func sfx(n: String, p := Vector3.INF, pitch := 1.0) -> void: aud.play(n, p, pitch)
func hitstop(t: float) -> void: if not coop(): Engine.time_scale = .08; stop_t = t
func slowmo() -> void: if not coop(): Engine.time_scale = .35; stop_t = .45
func snow(t: float) -> void:
	var c := CPUParticles3D.new(); c.amount = 160; c.lifetime = 3; c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; c.emission_box_extents = Vector3(14, 1, 14); c.gravity = Vector3(0, -1.6, 0); c.direction = Vector3.DOWN; c.initial_velocity_max = 1.5; c.scale_amount_min = .05; c.scale_amount_max = .11; var s := SphereMesh.new(); s.radius = .5; s.height = 1; s.radial_segments = 5; s.rings = 3; var m := StandardMaterial3D.new(); m.shading_mode = 0; s.material = m; c.mesh = s; fx.add_child(c); c.position = me.position + Vector3(0, 7, 0); fx.later(t, func(): c.emitting = false); fx.later(t + 3, func(): c.queue_free())

# ---------------------------------------------------------------- light band + companion light + pet
func _band(dt: float) -> void:
	spirit_cd = maxf(0, spirit_cd - dt); spirit.visible = not coop(); var o := partner_or_spirit()
	if not coop():
		var tgt := me.position + Vector3(sin(me.yaw + 2.4) * 1.1, 1.75 + .12 * sin(Time.get_ticks_msec() * .003), cos(me.yaw + 2.4) * 1.1); var e := aim(me.position, me.yaw, 9)
		if lvl.st.get("type", "") == "band" and lvl.active() and not lvl.st.get("end", false) and me.st != "boat": tgt = world.islands[lvl.st.id].position + Vector3(0, world.islands[lvl.st.id].h(0, 0) + 3.4, 0)
		elif e and me.fight > 0: var d := e.position - me.position; d.y = 0; tgt = e.position + d.normalized() * (e.rad + 2.6) + Vector3(0, 1.2, 0)
		spv = spv.lerp((tgt - spirit.position) * 6.0, 1 - exp(-6 * dt)); spirit.position += spv.limit_length(24) * dt; if spirit.position.distance_to(tgt) > 25: spirit.position = tgt
		var dl := me.position - spirit.position; if fmod(Time.get_ticks_msec() * .001, 3) < 1.5 and dl.length() > .5: spirit.rotation.y = lerp_angle(spirit.rotation.y, atan2(dl.x, dl.z), 1 - exp(-5 * dt))
	var a := me.c(); var b := o.global_position + (Vector3(0, 1, 0) if o is Player else Vector3.ZERO); var ds := a.distance_to(b); var show: bool = playing and ds < 30 and me.st not in ["down", "boat", "ride"] and not (o is Player and o.st in ["boat", "ride", "down"]); band.visible = show
	if show:
		var im: ImmediateMesh = band.mesh; im.clear_surfaces(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var n := 20; var cp := cam.position; var sag := clampf(1.2 - ds * .09, -.1, 1.0); var w := .20 + band_flash * .5
		for i in n + 1:
			var t := float(i) / n; var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * sag, 0) + Vector3(0, .08 * sin(t * 9 + Time.get_ticks_msec() * .004), 0); var s := (b - a).cross(cp - p).normalized() * w * (.35 + .65 * sin(clampf(t, .04, .96) * PI))
			im.surface_set_uv(Vector2(t, 0)); im.surface_add_vertex(p - s); im.surface_set_uv(Vector2(t, 1)); im.surface_add_vertex(p + s)
		im.surface_end(); var pw := clampf((ds - 4) / 8, 0, 1); bandm.set_shader_parameter("power", clampf(pw + band_flash, 0, 1.5)); bandm.set_shader_parameter("c0", me.elc()); bandm.set_shader_parameter("c1", other.elc() if coop() else Color("#ffe08a")); band_flash = maxf(0, band_flash - dt * 2)
		if ds < 4.5 and me.fight <= 0 or ds < 4.5 and coop(): me.heal(me.mhp * dt * .012 * (2.0 if tal("wurzel", 1) else 1.0) * (1.6 if me.S.get("set_herz", 0) >= 4 else 1.0) * (1.0 if coop() else .6))
		if ds > 4.0 and bandn <= 0 and (is_host() or me.S.get("set_band", 0) >= 4): 
			bandn = .4; var k: float = (.28 if coop() else .16) * me.S.get("band", 1.0) * (2.5 if me.S.get("set_band", 0) >= 4 or "band" in rules() else 1.0)
			for e in enemies.values(): if not e.dead and Player._seg(e.position, a, b) < e.rad + .5 and absf(e.position.y - me.position.y) < 4: hit(e, k, "", {"band": 1})
func spirit_ready() -> bool: return spirit_cd <= 0
func spirit_used() -> void: spirit_cd = 45
func set_pet(t: String) -> void:
	if is_instance_valid(pet): pet.queue_free(); pet = null
	pett = t; if t == "": return
	var q := t.split(":"); var dd: Array = D.EN[q[0]]; pet = Lib.rig(dd[1], "%s_%s" % [q[0], q[1]]); add_child(pet); pet.scale = Vector3.ONE * .42 / maxf(.7, dd[5]); pet.position = me.position; var ap: AnimationPlayer = pet.find_children("*", "AnimationPlayer", true, false)[0]; ap.play("idle"); pet.set_meta("ap", ap)
func _pet(dt: float) -> void:
	if not is_instance_valid(pet): return
	pet.visible = me.st not in ["boat", "ride"]; var d := me.position - me.fwd() * 1.1 + me.fwd().cross(Vector3.UP) * .9 - pet.position; d.y = 0; var ap: AnimationPlayer = pet.get_meta("ap")
	if d.length() > 14: pet.position = me.position
	elif d.length() > .9:
		pet.position += d.normalized() * minf(d.length() * 2.6, 9) * dt; pet.rotation.y = lerp_angle(pet.rotation.y, atan2(d.x, d.z), 1 - exp(-8 * dt)); if ap.current_animation != "move": ap.play("move", .2)
	elif ap.current_animation != "idle": ap.play("idle", .2)
	var g := world.ground(pet.position); pet.position.y = g if g > -500 else me.position.y

# ---------------------------------------------------------------- fighting
func aim(p: Vector3, y: float, r: float) -> Enemy:
	var b: Enemy; var bs := 1e9
	for e in enemies.values():
		if e.dead or e.hidden_ > 0: continue
		var d: Vector3 = e.position - p; d.y = 0; var l: float = d.length() - e.rad; if l > r: continue
		var s: float = l + 4.0 * absf(wrapf(atan2(d.x, d.z) - y, -PI, PI)); if s < bs: bs = s; b = e
	return b
func foes(p: Vector3, r: float) -> Array: return enemies.values().filter(func(e): return not e.dead and e.hidden_ <= 0 and Vector2(e.position.x - p.x, e.position.z - p.z).length() < r + e.rad and absf(e.position.y - p.y) < 6)
func hit_all(L: Array, m: float, el: String, o: Dictionary) -> void: for e in L: hit(e, m, el, o)
func hit(e: Enemy, mult: float, el: String, o := {}) -> void:       # called by the attacker
	if e.dead: return
	var S := me.S; var k: float = S.dmg * mult; var wp := o.has("w")
	if o.has("sk"): k *= S.get("skill", 1.0)
	if e.boss or e.elite: k *= S.get("giant", 1.0)
	if e.hp > e.mhp * .98: k *= S.get("first", 1.0)
	if e.hp < e.mhp * .3: k *= S.get("execute", 1.0)
	if o.get("last", false): k *= S.get("third", 1.0)
	if "perfect" in me.buff: k *= 1.5
	if "glas" in rules(): k *= 2
	if tal("glut", 1) and me.hp < me.mhp * .5: k *= 1.12
	if "drache" in me.buff: k *= 1.4
	var cr: bool = randf() < S.crit and not o.has("band"); if cr: k *= S.critd
	k *= randf_range(.93, 1.07); combat = 6
	var col := Color(D.ELC[el]) if el != "" else Color("#fff6e0"); fx.number(e.c() + Vector3(0, e.hgt * .3, 0), str(int(k)) + ("!" if cr else ""), Color("#ffd24a") if cr else col.lerp(Color.WHITE, .35), 1.35 if cr else .85 if not o.has("band") else .65)
	if not o.has("band"): fx.burst(e.c(), col, 7 if not cr else 14, 6); sfx("hit" if not cr else "crit", e.position, randf_range(.9, 1.15)); me.ult = minf(100, me.ult + (1.1 if wp else .7) * S.get("ult", 1.0) * (1.5 if o.get("last", false) else 1.0))
	if S.get("leech", 0) > 0 and wp: me.heal(minf(k * S.leech, me.mhp * .03))
	if wp:
		if randf() < S.get("burst", 0): fx.ball(e.c(), 2.4, col, .3); for q in foes(e.position, 2.4): if q != e: hit(q, .5, el, {"sk": 1})
		if randf() < S.get("chain", 0) + (.12 if tal("sturm", 2) else 0.0) + (.3 if "thunder" in me.buff else 0.0): var L := foes(e.position, 7).filter(func(q): return q != e); if L.size(): fx.beam(e.c(), L[0].c(), Color("#c8a0ff"), .1); hit(L[0], .5, "sturm", {"sk": 1})
		if randf() < S.get("slow", 0): el = "frost"
		if randf() < S.get("echo", 0): fx.later(.12, func(): if is_instance_valid(e): hit(e, mult * .6, "", {"sk": 1}))
		if cr and S.get("set_mond", 0) >= 4: me.cd.skill = maxf(0, me.cd.skill - .4)
	if "dornig" in e.aff and wp and me.st != "down" and me.hp > 20: me.hp -= me.mhp * .012
	e.flash = 1; o = o.duplicate(); o.erase("w"); o.from = me.position
	if tal("glut", 0): o.bk = 1.4
	if tal("frost", 0): o.fz = 1.25
	if tal("frost", 2) and randf() < .25: o.spl = 1
	if tal("frost", 4): o.fd = 1.4
	if is_host(): e.take(k, el, cr, me, o)
	else: tx({"t": "hit", "i": e.id, "d": k, "e": el, "c": cr, "o": o})
func splinter(e: Enemy, d: float) -> void: for n in foes(e.position, 3.5): if n != e: n.take(d, "", false, null)
func used_ult() -> void: if me.S.get("set_sonne", 0) >= 4: for e in foes(me.position, 14): hit(e, .3, "glut")
func ult_show(p: Player, A: Dictionary) -> void:
	ui.ult_banner(p.pname, A.n, p.elc()); fx.ball(p.c(), 3, p.elc(), .8); fx.ring(p.position, 6, p.elc(), .9); p.set_meta("ut", Time.get_ticks_msec()); if coop() and absi(int(me.get_meta("ut", 0)) - int(other.get_meta("ut", -99999))) < 1600: me.remove_meta("ut"); other.remove_meta("ut"); ui.ult_banner("Zusammen", "Doppellicht", Color("#ffe08a")); fx.later(1.6, func(): var m := (me.position + other.position) / 2; fx.ball(m, 16, Color("#fff0c0"), 1.2, 0.0); fx.quake(1); sfx("boom", m); for e in foes(m, 16): hit(e, 8.0, me.el))
func _duo(e: Dictionary) -> void:
	var p: Vector3 = e.p; var N := {"frost+glut": ["Dampfexplosion", "#f0f4ff"], "glut+wurzel": ["Lauffeuer", "#ffb04a"], "glut+sturm": ["Überladung", "#ff8ad0"], "frost+sturm": ["Blitzeis", "#a8d0ff"], "frost+wurzel": ["Wintergarten", "#a0f0d0"], "sturm+wurzel": ["Dornensturm", "#b8f08a"]}; var k: Array = N.get(e.k, ["Reaktion", "#fff"]); var col := Color(k[1]); fx.number(p + Vector3(0, 2.4, 0), k[0] + "!", col, 1.5); fx.ball(p + Vector3(0, 1, 0), 4.2, col, .6); fx.ring(p, 5, col, .6); fx.quake(.35); sfx("duo", p); me.ult = minf(100, me.ult + 7)
	if not is_host(): return
	for n in foes(p, 4.5):
		n.take(e.d * 2.2, "", false, null)
		match e.k:
			"frost+glut": n.stun = maxf(n.stun, .8 if not n.boss else .2)
			"glut+wurzel": n.burn = 5.0; n.burnd = e.d * .3
			"frost+sturm": n.take(e.d * 1.4, "", false, null)
			"sturm+wurzel": if not n.boss: n.position = n.position.lerp(p, .6)
			"frost+wurzel": n.root_ = 2.0; n.slow = 4.0
			"glut+sturm": n.take(e.d * .8, "", false, null, {"kb": 8.0, "from": p})
# spawning
func spawn(o: Dictionary) -> int: o.id = nid; nid += 1; o.s = randi() % 9999; var g := world.ground(o.p); o.p.y = g if g > -500 else o.p.y; event({"t": "spawn", "o": o}); return o.id
func _spawn(o: Dictionary) -> void:
	if enemies.has(o.id): return
	var e := Enemy.new(); e.set_meta("o", o); enemies[o.id] = e; add_child(e); e.setup(o); fx.burst(o.p + Vector3(0, .6, 0), D.bio(D.TH.find(o.th), "acc"), 12, 5); if e.boss: bossE = e; ui.boss(e)
func clear_enemies() -> void:
	for e in enemies.values(): e.queue_free()
	enemies.clear(); bossE = null; ui.boss(null); for h in haz_: if h.has("nd"): h.nd.queue_free()
	haz_.clear()
func _snap(L: Array) -> void:
	for a in L: var e: Enemy = enemies.get(a[0]); if e and not e.dead: e.np = a[1]; e.nyaw = a[2]; e.hp = a[3]; e.mhp = a[4]; e.vel = Vector3(a[5], 0, 0); e.shield = a[6]; e._hpbar(); if e.bar and e.hp < e.mhp: e.bar.visible = true
func kill(e: Enemy, _by) -> void: event({"t": "kill", "i": e.id, "p": e.position, "lv": e.lv, "tr": e.tier, "el": e.elite, "b": e.boss, "sp": e.sp, "th": e.th, "aff": e.aff, "bf": e.burn > 0})
func _killed(k: Dictionary) -> void:
	var e: Enemy = enemies.get(k.i); if e: e.die(); enemies.erase(k.i)
	sv.kills[k.sp] = sv.kills.get(k.sp, 0) + 1; fx.burst(k.p + Vector3(0, .8, 0), D.bio(D.TH.find(k.th), "acc"), 18, 7, .22); sfx("die", k.p); gain_xp((10.0 + 2.0 * k.lv) * (12.0 if k.b else 3.0 if k.el else 1.0)); if me.S.get("heart", 0) > 0: me.heal(me.S.heart)
	if me.S.get("set_nebel", 0) >= 4: me.ult = minf(100, me.ult + 5)
	if tal("glut", 2) and k.bf: fx.ball(k.p, 3, Color("#ff8a3a")); for n in foes(k.p, 3): hit(n, .7, "glut", {"sk": 1})
	drops(k); if e and e == bossE: bossE = null; ui.boss(null); Engine.time_scale = .3; stop_t = 1.0
	if is_host():
		if "teilend" in k.aff or ("doppelt" in rules() and not k.b and not k.el and randf() < .5): for i in 2: spawn({"sp": k.sp, "th": k.th, "lv": k.lv, "p": k.p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), "hpk": .35, "tier": k.tr})
		if "bombe" in k.aff or "bombe" in rules(): cast_haz({"k": "circle", "p": k.p, "r": 3.0, "w": .9, "dmg": 9.0 * (1 + .105 * (k.lv + k.tr * 25)) * 1.2, "boom": 1})
		lvl.on_kill(k)
func boss_phase(e: Enemy) -> void: event({"t": "phase", "i": e.id, "n": e.phase}); if enemies.size() < 8: for i in 2 + e.phase: var L: Array = D.POOL[D.TH.find(e.th)]; spawn({"sp": L[randi() % L.size()], "th": e.th, "lv": e.lv, "tier": e.tier, "p": e.position + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 6})
func wipe() -> void:
	if coop() and other.st != "down": me.stt = 6.0; return
	ui.toast("Euer Licht flackert … ihr erwacht am Steg"); if is_host(): lvl.reset()
	else: tx({"t": "wipe"})
	wipe_all()
func wipe_all() -> void: event({"t": "respawn"})
func _respawn() -> void:
	var h := world.here if world.here else world.home; var p := h.position + Vector3(h.dock.x, 0, h.dock.y) * h.R * .86; p.y = maxf(world.ground(p), h.position.y - 3) + .3; me.position = p; me.air = false; me.vy = 0; (me.revive(1.0) if me.st == "down" else me.heal(me.mhp)); pots = max_pots()

# ---------------------------------------------------------------- hazards: every client checks its own player
func haz(h: Dictionary) -> void:
	h = h.duplicate(); h.tt = 0.0; h.n = 0.0; var col := Color(h.get("c", "#ff4a3a")) if h.k in ["pool", "shot", "lob"] else Color("#ff4a3a")
	match h.k:
		"circle": fx.circle(h.p, h.r, h.w); if h.get("grow", "") != "": fx.later(h.w - .06, func(): fx.grow("env_" + h.th, h.grow, h.p - Vector3(0, .1, 0), h.r * (.55 if h.grow == "ruin" else 1.0), .9, randf() * 6))
		"cone": fx.cone(h.p, h.y, h.r, h.a, h.w)
		"line": fx.line(h.p, h.y, h.len, h.wd, h.w)
		"pool": fx.circle(h.p, h.r, h.t, col)
		"shot": h.nd = Lib.model("common", h.get("m", "orb")); fx.add_child(h.nd); Lib.param(h.nd, "tint", col.lerp(Color.WHITE, .25)); h.nd.position = h.p; h.nd.scale = Vector3.ONE * h.r * 4.2 * (.5 if h.get("m", "orb") != "orb" else 1.0); sfx("shot", h.p)
		"lob": fx.circle(h.p, h.r, h.w); h.nd = Lib.model("common", "orb") if not h.get("big", 0) else Lib.model("env_" + h.th, "rock0"); fx.add_child(h.nd); if not h.get("big", 0): Lib.param(h.nd, "tint", col.lerp(Color.WHITE, .2)); h.nd.scale = Vector3.ONE * 2.6
		"mine": h.nd = Lib.model("env_uhrwerk", "shard"); fx.add_child(h.nd); h.nd.position = Vector3(h.p.x, maxf(world.ground(h.p), h.p.y - 3), h.p.z); h.nd.scale = Vector3.ONE * .6; h.arm = 0
		"gravity": fx.circle(h.p, h.r, h.w + h.t, Color("#9a7aff"))
		"ring": sfx("boom", h.p); fx.quake(.4)
	haz_.append(h)
func _boom(h: Dictionary) -> void:
	if h.get("bolt", 0): fx.bolt(h.p, Color("#fff07a"))
	if h.has("boom"): fx.quake(.25); sfx("boom", h.p, 1.2)
func _haz(dt: float) -> void:
	for h in haz_.duplicate():
		h.tt += dt; var t: float = h.tt; var fin := false
		match h.k:
			"circle", "cone", "line":
				if t >= h.w:
					fin = true; var hit_ := false
					if h.k == "circle": hit_ = me.near(h.p, h.r - .15); fx.ring(h.p, h.r, Color("#ffb08a"), .3, .6); fx.burst(h.p + Vector3(0, .2, 0), Color("#ffd0a0"), 10 if not h.has("boom") else 20, 6 if not h.has("boom") else 9, .25); _boom(h)
					elif h.k == "cone": var o: Vector3 = me.position - h.p; o.y = 0; hit_ = me.near(h.p, h.r, 2.2) and (absf(wrapf(atan2(o.x, o.z) - h.y, -PI, PI)) < deg_to_rad(h.a) + .12 or o.length() < .7); fx.slash(h.p + Vector3(0, 1.0, 0), h.y, h.r, h.a, h.get("sl", Color("#ff9a8a")) if not h.has("wind") else Color("#dff0ff"), randf_range(-.3, .3), randf() < .5, .22); sfx("swing", h.p, .7)
					else: var f := Vector3(sin(h.y), 0, cos(h.y)); var b: Vector3 = h.p + f * h.len; hit_ = Player._seg(me.position, h.p, b) < h.wd + .3 and me.near(me.position, 1, 9); fx.beam(h.p + Vector3(0, .8, 0), b + Vector3(0, .8, 0), Color("#ffb0c0"), .3, .3)
					if hit_:
						me.hurt(h.dmg, h.p, h.get("push", 5.0) if not h.has("pull") else 0.0); if h.has("pull") and me.inv <= .5: me.pushv = (h.pull - me.position).limit_length(1.0) * minf(h.len * 2.4, 20)
						if h.has("slow"): me.slow = h.slow
						if h.has("root"): me.root_ = h.root
			"ring":
				var r: float = t * h.v; if int(t * 20) != int((t - dt) * 20): fx.ring(h.p, r + .5, Color("#ffb04a"), .2, .9)
				var d := Vector2(me.position.x - h.p.x, me.position.z - h.p.z).length(); if absf(d - r) < .55 and me.position.y - maxf(world.ground(me.position), h.p.y - 4) < .55 and not h.has("hd"): h.hd = 1; me.hurt(h.dmg, h.p, 6)
				fin = r > h.r
			"shot":
				if h.has("home") and t > .3: h.v = h.v.lerp((me.c() - h.p).normalized() * h.v.length(), 1 - exp(-h.home * dt)) if not coop() or closest_player(h.p, 40) == me else h.v.lerp((other.c() - h.p).normalized() * h.v.length(), 1 - exp(-h.home * dt))
				h.p += h.v * dt; var g := world.ground(h.p); if g > -500 and h.p.y < g + .5 and not h.has("home"): h.p.y = lerpf(h.p.y, g + .8, .3)
				h.nd.position = h.p; if h.has("m"): h.nd.rotation.y = atan2(h.v.x, h.v.z)
				if t > h.get("l", 2.6) or (g > h.p.y + .4): fin = true
				elif me.near(h.p - Vector3(0, 1.0, 0), h.r, 1.6) and me.position.y < h.p.y + .3: fin = true; if h.has("slow"): me.slow = 2.0
				if fin and t <= h.get("l", 2.6) and g <= h.p.y + .4: me.hurt(h.dmg, h.p - h.v, 3)
				if fin: fx.burst(h.p, Color(h.c), 6, 4); h.nd.queue_free()
			"lob":
				var k := clampf(t / h.w, 0, 1); h.nd.position = h.a.lerp(h.p, k) + Vector3(0, sin(k * PI) * 5.5, 0); h.nd.rotation.x += dt * 6
				if t >= h.w: fin = true; h.nd.queue_free(); fx.ball(h.p, h.r, Color(h.c).lerp(Color.WHITE, .2), .4); fx.burst(h.p, Color(h.c).lerp(Color.WHITE, .3), 16, 7); fx.quake(.2); sfx("boom", h.p, 1.3); if h.pool: haz({"k": "pool", "p": h.p, "r": h.r, "t": float(h.pool), "dmg": h.dmg * .35, "c": h.c})
				if fin and me.near(h.p, h.r - .1): me.hurt(h.dmg, h.p, 6)
			"pool": h.n -= dt; if h.n <= 0: h.n = .55; fx.burst(h.p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * h.r * .6, Color(h.c), 4, 2.5, .2, -3); if t > .5 and me.near(h.p, h.r - .2, .8): me.hurt(h.dmg, h.p, 0)
			"mine": h.nd.rotation.y += dt * 3; if t > .8 and h.arm == 0 and me.near(h.p, 1.6): h.arm = 1; haz({"k": "circle", "p": h.nd.position, "r": h.r, "w": .55, "dmg": h.dmg, "boom": 1}); h.t = t + .55
			"tornado": h.p += h.v * dt; var g := world.ground(h.p); h.p.y = g if g > -500 else h.p.y; h.n -= dt; if h.n <= 0: h.n = .15; for i in 3: fx.slash(h.p + Vector3(0, .4 + i * .9, 0), t * 8 + i, 1.0 + .5 * i, 150, Color("#dfe8ff"), 0, false, .3)
			"gravity": if t > h.w: var o: Vector3 = h.p - me.position; o.y = 0; if o.length() < h.r: me.pushv += o.normalized() * 26 * dt; h.n -= dt; if h.n <= 0: h.n = .5; fx.ring(h.p, h.r, Color("#9a7aff"), .5, 1.0); if o.length() < h.r * .5: me.hurt(h.dmg, h.p, 0)
		if h.k == "tornado" and me.near(h.p, 1.6, 3): me.hurt(h.dmg * 1.5, h.p, 0); me.vy = 7; me.air = true
		if h.k == "gravity" and t > h.w + h.t: fin = true
		if h.k in ["pool", "tornado"] and t > h.t: fin = true
		if h.k == "mine" and t > h.get("t", 14.0): fin = true; h.nd.queue_free()
		if fin: haz_.erase(h)

# ---------------------------------------------------------------- loot, experience, stats
func drops(k: Dictionary) -> void:
	var gold: float = (1.0 + me.S.get("gold", 0.0)) * (1.5 if "raserei" in rules() else 1.0); var b := D.TH.find(k.th); var n := 1 if not k.el else 4; if k.b: n = 12
	for i in n: pick("staub", k.p, int((3 + k.lv * .5) * gold * randf_range(.8, 1.3)) + 1)
	if randf() < (.12 + (.12 if tal("wurzel", 4) else 0.0) + (.3 if "herz" in rules() else 0.0)) or k.b: pick("herz", k.p, 1)
	if k.b or k.el and randf() < .5: pick("kern", k.p, 3 + k.tr if k.b else 1)
	if randf() < .22 or k.el or k.b: pick("e%d" % b, k.p, 1 if not k.b else 4)
	if randf() < (.05 if not k.el else .55) or k.b: pick_item(roll(k.lv + k.tr * 25, .1 if not k.el else .5, k.th), k.p)
	if k.b: pick_item(roll(k.lv + k.tr * 25 + 1, 1.0, k.th), k.p); pick_item(roll_relic(k.lv + k.tr * 25 + 1, 1.0), k.p)
	if k.el and randf() < .10 or k.b and randf() < .35: var pt: String = k.sp + ":" + (k.th if D.EN[k.sp][1].begins_with("e_") else "base"); if k.sp not in ["drache", "nebelhirsch"] and pt not in sv.pets: sv.pets.append(pt); ui.reward("Neuer Begleiter", D.EN[k.sp][0] + " folgt dir jetzt", "♥")
func rar(luck: float) -> int: var x := randf() - luck * .18 - (.05 if me.S.get("set_ernte", 0) >= 4 else 0.0); return 3 if x < .015 else 2 if x < .11 else 1 if x < .42 else 0
func roll(lv: int, luck := 0.0, th := "") -> Dictionary:
	if randf() < .45: return roll_relic(lv, luck)
	var r := rar(luck); var pk := []; var ks := D.PERK.keys(); ks.shuffle(); for i in r: pk.append([ks[i], int(ceil(D.PERK[ks[i]][2] * randf_range(.7, 1.25)))])
	return {"type": D.WEAPON.keys().pick_random(), "th": th if th != "" and randf() < .7 else D.TH.pick_random(), "r": r, "lv": lv, "pk": pk}
func roll_relic(lv: int, luck := 0.0) -> Dictionary:
	var r := rar(luck); var st := []; var ks := D.RSTAT.keys(); ks.shuffle(); for i in r + 1: st.append([ks[i], snappedf(D.RSTAT[ks[i]][2] * randf_range(.7, 1.2) * (1 + .02 * lv) * (1.5 if i == 0 else 1.0), .1)])
	return {"set": D.RSET.keys().pick_random(), "slot": randi() % 4, "r": r, "lv": lv, "st": st}
func gain(m: String, n: int) -> void: 
	if m != "staub": n = int(ceil(n * (1.25 if homeb.has("lager") else 1.0) * (1.4 if me.S.get("set_ernte", 0) >= 2 else 1.0)))
	sv.mats[m] = sv.mats.get(m, 0) + n; ui.gain(m, n)
func give(it: Dictionary) -> void:
	var L: Array = sv.weapons if it.has("type") else sv.relics; if L.size() >= 60:
		for i in L.size(): if L[i].r == 0 and not (it.has("type") and i == sv.w) and not (not it.has("type") and i in sv.eq): salvage(it.has("type"), i); break
	it.new = true; (sv.weapons if it.has("type") else sv.relics).append(it); ui.item(it)
func salvage(wp: bool, i: int) -> void:
	var L: Array = sv.weapons if wp else sv.relics; if L.size() <= 1 and wp or (wp and i == sv.w): return
	var it: Dictionary = L[i]; L.remove_at(i); if wp: if sv.w > i: sv.w -= 1
	if not wp: for s in 4: sv.eq[s] = -1 if sv.eq[s] == i else sv.eq[s] - int(sv.eq[s] > i)
	gain("staub", int([8, 25, 70, 200][it.r] * (1 + .05 * it.lv)))
func gain_xp(x: float) -> void:
	sv.xp += x * (1.1 if homeb.has("turm") else 1.0)
	while sv.xp >= xpn(): sv.xp -= xpn(); sv.lvl += 1; sv.pts += 1; calc(); me.hp = me.mhp; ui.levelup(); fx.ring(me.position, 4, Color("#ffe08a"), 1.0); fx.ball(me.c(), 2.4, Color("#ffe08a"), .8); sfx("level", me.position)
func xpn() -> float: return 60.0 * pow(sv.lvl, 1.45)
func calc() -> void:
	var w: Dictionary = sv.weapons[sv.w]; var s := {"dmg": 0.0, "hp": 0.0, "crit": 0.0, "critd": 0.0, "cd": 0.0, "spd": 0.0, "band": 0.0, "ult": 0.0}; var sets := {}; var S := {}
	for i in 4: if sv.eq[i] >= 0 and sv.eq[i] < sv.relics.size(): var r: Dictionary = sv.relics[sv.eq[i]]; sets[r.set] = sets.get(r.set, 0) + 1; for q in r.st: s[q[0]] += q[1]
	var pk := {}; for q in w.pk: pk[q[0]] = pk.get(q[0], 0) + q[1]
	var g := func(k: String) -> float: return pk.get(k, 0) / 100.0
	for k in sets: S["set_" + k] = sets[k]
	var has := func(k: String, n: int) -> bool: return sets.get(k, 0) >= n
	S.dmg = 10.0 * (1 + .25 * w.lv) * (1 + .13 * w.r) * (1 + s.dmg / 100 + (.15 if has.call("sonne", 2) else 0.0) + (.1 if homeb.has("haus3") else 0.0)) * (1 + .015 * sv.lvl)
	S.crit = .07 + s.crit / 100 + g.call("crit") + (.08 if has.call("mond", 2) else 0.0) + (.08 if tal("sturm", 1) else 0.0); S.critd = 1.6 + s.critd / 100 + g.call("critd") + (.15 if tal("glut", 4) else 0.0)
	S.cd = minf(.6, s.cd / 100 + (.15 if tal(sv.el, 3) else 0.0)); S.spd = 1 + s.spd / 100 + (.1 if has.call("sturm", 2) else 0.0) + (.1 if tal("sturm", 0) else 0.0); S.band = 1 + s.band / 100 + g.call("band") + (.4 if has.call("band", 2) else 0.0) + (.05 if homeb.has("statue") else 0.0); S.ult = 1 + s.ult / 100 + g.call("ult") + (.25 if tal(sv.el, 5) else 0.0)
	S.aspd = 1 + g.call("speed"); S.leech = g.call("leech"); S.burst = g.call("burst"); S.chain = g.call("chain"); S.slow = g.call("slow"); S.execute = 1 + g.call("execute"); S.first = 1 + g.call("first"); S.third = 1 + g.call("third"); S.echo = g.call("echo"); S.p_blade = pk.get("blade", 0); S.gold = g.call("gold"); S.skill = 1 + g.call("skill") + (.2 if has.call("stern", 2) else 0.0); S.p_dash = pk.get("dash", 0); S.heart = pk.get("heart", 0); S.giant = 1 + g.call("giant") + (.25 if has.call("nebel", 2) else 0.0)
	S.def = (1 - g.call("guard")) * (.88 if has.call("fels", 2) else 1.0) * (.9 if tal("frost", 1) else 1.0); S.thorns = (.6 if tal("wurzel", 2) else 0.0) + (.5 if has.call("dorn", 2) else 0.0)
	Rise.stats(sv, S)
	var h = 100.0 * S.get("hpk", 1.0) * (1 + .09 * (sv.lvl - 1)) * (1 + s.hp / 100 + (.2 if has.call("herz", 2) else 0.0) + (.2 if tal("wurzel", 0) else 0.0) + (.3 if homeb.has("haus3") else .15 if homeb.has("haus2") else 0.0)); var k := me.hp / maxf(1, me.mhp); me.mhp = h; me.hp = h * k; me.S = S
# pickups fly to the player
func pick(k: String, p: Vector3, n: int) -> void:
	if picks.size() > 70: gain(k, n) if k != "herz" else me.heal(me.mhp * .1); return
	var m: Node3D = Lib.model("common", "heart" if k == "herz" else "coin" if k == "staub" else "orb"); if k.begins_with("e"): Lib.param(m, "tint", D.bio(int(k.substr(1)), "acc"))
	if k in ["kern", "stern"]: Lib.param(m, "tint", Color("#ffd76a") if k == "kern" else Color("#b8a0ff"))
	add_child(m); m.position = p + Vector3(0, .7, 0); m.scale = Vector3.ONE * (.75 if k != "herz" else 1.0); picks.append({"n": m, "k": k, "c": n, "v": Vector3(randf_range(-3, 3), randf_range(4, 7), randf_range(-3, 3)), "t": 0.0})
func pick_item(it: Dictionary, p: Vector3) -> void:
	var m: Node3D = Lib.model("w_" + it.type, "%s_%s" % [it.type, it.th]) if it.has("type") else Lib.model("common", "gift"); add_child(m); m.position = p + Vector3(0, .8, 0); m.scale = Vector3.ONE * .8; Lib.param(m, "aura", Color(Color(D.RARC[it.r]), .8)); picks.append({"n": m, "k": "item", "it": it, "v": Vector3(randf_range(-2.5, 2.5), 7, randf_range(-2.5, 2.5)), "t": 0.0}); if it.r >= 2: sfx("rare", p); fx.beam(p, p + Vector3(0, 14, 0), Color(D.RARC[it.r]), .5, 1.6)
func _picks(dt: float) -> void:
	for q in picks.duplicate():
		q.t += dt; var n: Node3D = q.n; var g := world.ground(n.position); n.rotation.y += dt * 2.5; var to := me.c() - n.position
		if q.t > (.7 if q.k != "item" else 1.4) and to.length() < (9.0 if q.k != "herz" or me.hp < me.mhp * .98 else 0.0) and me.st != "down": q.v = to.normalized() * (7 + q.t * 7); n.position += q.v * dt
		else: q.v.y -= 16 * dt; n.position += q.v * dt; if g > -500 and n.position.y < g + .45: n.position.y = g + .45; q.v = Vector3.ZERO
		if to.length() < .8 and q.t > .5:
			match q.k:
				"herz": me.heal(me.mhp * .14); sfx("heart")
				"item": give(q.it); sfx("item")
				_: gain(q.k, q.c); sfx("coin", Vector3.INF, randf_range(.9, 1.2))
			n.queue_free(); picks.erase(q)
		elif q.t > 40 or n.position.y < -40:
			if q.k == "item": give(q.it)
			if q.k != "herz" and q.k != "item": gain(q.k, q.c)
			n.queue_free(); picks.erase(q)
func potion() -> void:
	if pots <= 0 or me.hp >= me.mhp or me.cd.pot > 0: return
	pots -= 1; me.cd.pot = 1.0; me.heal(me.mhp * .45); fx.ring(me.position, 1.6, Color("#8affa0")); sfx("heal")
func max_pots() -> int: return 3 + (2 if homeb.has("alchemie") else 0) + mini(2, homeb.count("feld"))

# ---------------------------------------------------------------- interaction (E)
func _use() -> void:
	use_t = {}
	if me.st in ["boat", "ride"]: ui.prompt("Anlegen" if me.st == "boat" and _land_spot() != Vector3.INF else "" if me.st == "boat" else "Aussteigen"); return
	var p := me.position; var h := world.here; if me.air or me.st == "sit": ui.prompt(""); return
	if coop() and other.st == "boat" and other.position.distance_to(p) < 8: use_t = {"n": "Mitfahren", "f": func(): me.ride = other; me.st = "ride"; me.hero.draw(false)}
	elif homeb.active: pass
	elif h:
		var l := Vector2(p.x - h.position.x, p.z - h.position.z)
		var o = lvl.near_use(p); if not o.is_empty(): use_t = o
		if use_t.is_empty() and h.kind == "home": use_t = homeb.near_use(p)
		if use_t.is_empty(): for c in h.chests: if not c.open and l.distance_to(c.p) < 1.9 and not sv.chests.has("%d_%d" % [h.id, c.i]): use_t = {"n": "Truhe öffnen", "f": func(): tx({"t": "open", "id": h.id, "i": c.i}); lvl.open_chest(h.id, c.i, true)}
		if use_t.is_empty(): for g in h.gather: if g.hp > 0 and l.distance_to(g.p) < 1.9: use_t = {"n": {"ore": "Abbauen", "node": "Pflücken", "tree1": "Fällen"}[g.kind], "f": func(): gather(g, h)}
		if use_t.is_empty() and l.length() > h.edge(l.angle()) - 5.5: use_t = {"n": "Boot rufen", "f": func(): me.position = h.position + Vector3(l.x, 0, l.y).normalized() * (h.edge(l.angle()) + 3.2) + Vector3(0, 2.0, 0); me.yaw = atan2(l.x, l.y); cam_yaw = me.yaw + PI; me.board()}
	ui.prompt(use_t.get("n", "")); if inp.hit("use") and use_t.has("f"): use_t.f.call()
func _land_spot() -> Vector3:
	var s := world.nearest(me.position); var o := me.position - s.position; var l := Vector2(o.x, o.z); var e := s.edge(l.angle()); if l.length() > e + 13 or absf(o.y) > 26: return Vector3.INF
	var q := l.normalized() * (e - 3.0); return s.position + Vector3(q.x, s.h(q.x, q.y) + .1, q.y)
func leave_boat(p: Player) -> void:
	var s := _land_spot(); if s == Vector3.INF: ui.toast("Fliegt näher an eine Insel"); return
	p.position = s; p.safe = s; p.st = "free"; p.vel = Vector3.ZERO; p.vy = 0; p.air = false; sfx("land", s); fx.ring(s, 1.6, me.elc()); send_state()
	if world.here and world.here.kind == "home": pots = max_pots()
func gather(g: Dictionary, h: Island) -> void:
	if me.ct > 0: return
	me.hero.play("chop" if g.kind != "node" else "pick", 1.4, .08, true); me.ct = .55; me.st = "atk"; me.stt = .5; me.vel = Vector3.ZERO; var d := Vector3(g.p.x + h.position.x, me.position.y, g.p.y + h.position.z); me.yaw = atan2(d.x - me.position.x, d.z - me.position.z)
	fx.later(.3, func():
		if not is_instance_valid(g.node): return
		g.hp -= 1 if g.kind != "node" else 3; sfx("chop" if g.kind != "ore" else "mine", d); fx.burst(d + Vector3(0, .6, 0), D.bio(h.biome, "acc"), 9, 4); var tw := create_tween(); tw.tween_property(g.node, "scale", Vector3.ONE * .78, .05); tw.tween_property(g.node, "scale", Vector3.ONE * .85, .12)
		match g.kind:
			"ore": pick("stein", d, 2); if randf() < .4: pick("e%d" % h.biome, d, 1)
			"node": pick("e%d" % h.biome, d, 2)
			_: pick("holz", d, 2)
		if g.hp <= 0: g.node.visible = false; g.p = Vector2(999, 999); fx.burst(d, D.bio(h.biome, "acc"), 16, 6))
func _heart(e: Dictionary) -> void: fx.burst(e.p, Color("#ff8aa8"), 16, 4, .3, -4); for i in 3: var m := fx.grow("common", "heart", e.p + Vector3(randf_range(-.5, .5), .5 + i * .4, randf_range(-.5, .5)), 1.2, 1.2)
func hud_hurt() -> void: ui.hurt()

# ---------------------------------------------------------------- saving
func save() -> void:
	if test.has("demo") or test.has("sim"): return
	sv.time = int(Time.get_unix_time_from_system()); if is_host(): sv.build = homeb.items; sv.lit = lvl.lit
	var f := FileAccess.open(SAVE, FileAccess.WRITE); if f: f.store_string(JSON.stringify(sv)); f.close()
func load_save() -> void:
	if OS.get_cmdline_user_args().size() or not FileAccess.file_exists(SAVE): return
	var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE)); if not j is Dictionary: return
	if not j.has("hero"): sv.hero = ""; sv.look.eyes = 0; sv.look.body = 0
	for k in j:
		if k == "opt" or k == "look": sv[k].merge(j[k], true)
		else: sv[k] = j[k]
	for k in ["w", "lvl", "pts", "band", "asc"]: sv[k] = int(sv[k])
	sv.eq = sv.eq.map(func(x): return int(x)); for L in [sv.weapons, sv.relics]: for it in L: it.r = int(it.r); it.lv = int(it.lv); if it.has("slot"): it.slot = int(it.slot)
	for k in ["mats", "kills", "lit", "sl", "star"]: for q in sv[k]: sv[k][q] = int(sv[k][q])
	for k in sv.tal: sv.tal[k] = sv.tal[k].map(func(x): return int(x))
	for k in ["skill", "ult"]: for q in sv[k]: sv[k][q] = int(sv[k][q])
