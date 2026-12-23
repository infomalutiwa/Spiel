class_name Enemy extends Node3D
# one creature. The host thinks and moves; both clients play the same attacks and every client checks its own player.
var id := 0; var sp := ""; var th := "bluete"; var lv := 0; var tier := 0; var boss := false; var elite := false; var aff: Array = []; var title := ""
var d: Array; var atks: Array = []; var hp := 100.0; var mhp := 100.0; var dmg := 9.0; var spd := 3.0; var rad := .6; var hgt := 1.2; var scl := 1.0
var rig: Node3D; var ap: AnimationPlayer; var cur := ""; var dead := false
var st := "spawn"; var stt := 0.0; var cds: Array = []; var tgt: Player; var yaw := 0.0; var vel := Vector3.ZERO; var fly := 0.0; var home := Vector3.ZERO; var wander := Vector3.ZERO; var ph := 0.0
var act := {}; var slow := 0.0; var frozen := 0.0; var root_ := 0.0; var stun := 0.0; var burn := 0.0; var burnd := 0.0; var marks := {}; var shield := 0.0; var frost := 0.0; var aggro := false; var phase := 0
var np := Vector3.ZERO; var nyaw := 0.0; var flash := 0.0; var bar: Node3D; var barf: MeshInstance3D; var gcd := 0.0; var hidden_ := 0.0; var auraC := Color.TRANSPARENT; var hitcd := 0.0; var trail_t := 0.0; var poise := 0.0; var seed_ := 1; var afx := 3.0

func setup(o: Dictionary) -> void:
	id = o.id; sp = o.sp; th = o.th; lv = o.lv; tier = o.get("tier", 0); boss = o.get("boss", false); aff = o.get("aff", []); elite = aff.size() > 0; title = o.get("title", ""); seed_ = o.get("s", id); d = D.EN[sp]; atks = d[8].duplicate(); atks.append_array(o.get("xa", [])); ph = id * 1.7
	var pw := lv + tier * 25.0; mhp = (d[2] if not boss else (1700.0 if d[2] < 1000 else 2600.0) * (1.1 + minf(.6, lv * .02))) * (1 + .26 * pw) * (2.6 if elite else 1.0) * (1.6 if Game.I.coop() and boss else 1.25 if Game.I.coop() else 1.0) * o.get("hpk", 1.0); dmg = 9.0 * (1 + .105 * pw) * (1.25 if boss else 1.15 if elite else 1.0); spd = d[4] * (1.0 + .01 * tier * 5)
	scl = d[7 - 1] * (2.1 if boss and d[2] < 500 else 1.25 if elite else 1.0) * (1.0 + .12 * sin(seed_ * 7.7)) if not (boss and d[2] >= 500) else d[6]
	if "riesig" in aff: scl *= 1.5; mhp *= 1.5; spd *= .85
	if "flink" in aff: spd *= 1.6
	if "geist" in aff: spd *= 1.15
	var R: Array = Game.I.rules(); if "riesen" in R: scl *= 1.35; mhp *= 1.2
	if "raserei" in R: spd *= 1.3
	if "glas" in R: dmg *= 2
	rad = d[5] * scl; hp = mhp * o.get("hp0", 1.0); hgt = {"b_sandwurm": 2.6, "b_sporenwanderer": 2.4, "b_drache": 3.4, "b_nebelhirsch": 3.6, "b_yeti": 2.3, "e_golem": 2.0}.get(d[1], 1.5) * scl
	var mesh := "%s_%s" % [sp, "boss" if boss else th] if d[1].begins_with("e_") else ("%s_%s" % [sp, "elite" if (elite or boss or seed_ % 5 == 0) else "base"]) if sp != "drache" else ("drache_" + (th if th != "glut" else "base")) if sp != "nebelhirsch" else "nebelhirsch_base"
	rig = Lib.rig(d[1], mesh); add_child(rig); rig.scale = Vector3.ONE * scl; ap = rig.find_children("*", "AnimationPlayer", true, false)[0]; ap.playback_default_blend_time = .15
	if elite: auraC = Color(D.AFFIX[aff[0]][1]); Lib.param(rig, "aura", Color(auraC, .55)); if "geist" in aff: Lib.param(rig, "tint", Color(.75, .8, 1.2))
	for i in atks.size(): cds.append(1.0 + randf() * 2.0 + i * .7)
	fly = {"fly": 1.0, "swim": .7, "ghost": .3}.get(d[7], 0.0) * (0.0 if d[1].begins_with("b_") else .4); position = o.p; home = o.p; np = o.p; yaw = randf() * TAU; nyaw = yaw; play("spawn", 1, true); st = "spawn"; stt = .7
	if not boss: _bar()

func _bar() -> void:
	bar = Node3D.new(); add_child(bar); bar.position.y = hgt + .55
	for i in 2:
		var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.1 if not elite else 1.6, .13 if i == 0 else .08); m.mesh = q; var k := StandardMaterial3D.new(); k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.albedo_color = Color(.1, .08, .18, .8) if i == 0 else (auraC if elite else Color("#ff5f6e")); k.no_depth_test = true; k.disable_fog = true; k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; k.render_priority = 3 + i; m.material_override = k; m.cast_shadow = 0; bar.add_child(m); if i == 1: barf = m
	bar.visible = elite
	if elite: var l := Label3D.new(); l.text = " · ".join(aff.map(func(a): return D.AFFIX[a][0])); l.font = load("res://assets/font/nunito.woff2"); l.font_size = 40; l.pixel_size = .005; l.no_depth_test = true; l.modulate = auraC; l.outline_size = 10; l.position.y = .24; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; bar.add_child(l)

func play(a: String, s := 1.0, re := false) -> void:
	if not ap.has_animation(a): a = "idle"
	if cur == a and not re: ap.speed_scale = s; return
	cur = a; ap.speed_scale = s; if re: ap.stop(true)
	ap.play(a)
func c() -> Vector3: return global_position + Vector3(0, hgt * .55, 0)
func fwd() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func gy(p: Vector3) -> float: return Game.I.world.ground(p)

func _process(dt: float) -> void:
	var G := Game.I; dt = minf(dt, .05); ph += dt
	if flash > 0: flash -= dt * 7; Lib.param(rig, "flash", Color(1, 1, 1, clampf(flash * (.3 if boss else .65), 0, .65)))
	if dead: stt -= dt; Lib.param(rig, "dissolve", clampf(1.0 - stt / .9, 0, 1)); Lib.param(rig, "aura", Color(D.bio(D.TH.find(th), "acc"), .4)); if stt <= 0: queue_free(); return
	if dead: return
	slow = maxf(0, slow - dt); shield = maxf(0, shield - dt); root_ = maxf(0, root_ - dt); hitcd -= dt; frost = maxf(0, frost - dt * .25); poise = maxf(0, poise - dt * .4)
	for k in marks.keys(): marks[k][0] -= dt; if marks[k][0] <= 0: marks.erase(k)
	if frozen > 0: frozen -= dt; ap.speed_scale = 0; if frozen <= 0: Lib.param(rig, "tint", Color.WHITE); ap.speed_scale = 1
	if burn > 0:
		burn -= dt; trail_t -= dt; if trail_t <= 0: trail_t = .5; G.fx.burst(c(), Color("#ff8a3a"), 4, 3, .14, -4); if G.is_host(): _dmg(burnd * .5, "glut", false, null)
	if bar and bar.visible: var cam := get_viewport().get_camera_3d(); if cam: bar.global_basis = cam.global_basis; bar.scale = Vector3.ONE * clampf(cam.global_position.distance_to(global_position) / 9.0, .35, 1.6)
	if hidden_ > 0:
		hidden_ -= dt; rig.visible = false; if hidden_ <= 0: rig.visible = true
	else: rig.visible = G.cam.position.distance_to(position + Vector3(0, hgt * .5, 0)) > rad + 1.3
	if G.is_host(): _think(dt)
	else:
		position = position.lerp(np, 1 - exp(-12 * dt)) if position.distance_to(np) < 12 else np; yaw = lerp_angle(yaw, nyaw, 1 - exp(-10 * dt)); if st != "atk" and cur in ["idle", "move"]: play("move" if vel.length() > .4 else "idle")
	if not act.is_empty(): _act(dt)
	rotation.y = yaw; if fly > 0: rig.position.y = fly + .15 * sin(ph * 2.2)
	if "feurig" in aff and G.is_host():
		hitcd = minf(hitcd, .8); if hitcd <= 0 and aggro: hitcd = .8; G.cast_haz({"k": "pool", "p": position, "r": 1.2, "t": 3.0, "dmg": dmg * .35, "c": "#ff7a3a"})

func _affix(dt: float) -> void:
	var G := Game.I; afx -= dt; if "vampir" in aff: hp = minf(mhp, hp + mhp * .012 * dt)
	if afx > 0 or not tgt: return
	afx = randf_range(3.5, 5.0); var p := tgt.global_position
	if "donner" in aff: for i in 3: G.cast_haz({"k": "circle", "p": p + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)) * float(i > 0), "r": 1.7, "w": 1.0, "dmg": dmg * .8, "bolt": 1})
	if "frostig" in aff: G.cast_haz({"k": "circle", "p": position, "r": 5.0, "w": 1.1, "dmg": dmg * .4, "slow": 2.5})
	if "heiler" in aff: G.event({"t": "hl", "p": position}); for o in G.enemies.values(): if not o.dead and o.position.distance_to(position) < 9: o.hp = minf(o.mhp, o.hp + o.mhp * .08)
func _think(dt: float) -> void:
	if elite and aggro: _affix(dt)
	var G := Game.I; stt -= dt; gcd -= dt
	for i in cds.size(): cds[i] -= dt * (1.0 if slow <= 0 else .6) * (1.35 if phase > 0 else 1.0)
	if st == "spawn":
		_ground(); if stt <= 0: st = "idle"
		return
	if frozen > 0: return
	if stun > 0: stun -= dt; play("stun"); vel = Vector3.ZERO; _ground(); return
	if st == "atk":
		if stt <= 0: st = "idle"; vel = Vector3.ZERO; play("idle")
		_ground(); return
	tgt = G.closest_player(position, 60.0 if (aggro or boss) else 13.0 + 6 * int(elite))
	if tgt and not aggro: aggro = true; G.sfx("alert", position)
	if not tgt: 
		if position.distance_to(home) > 4 and aggro: _go(home, .8, dt)
		else: aggro = false; if fmod(ph, 5.0) < dt: wander = home + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		if not aggro:
			if position.distance_to(wander) > .6 and wander != Vector3.ZERO and d[7] != "still" and d[7] != "burrow": _go(wander, .35, dt)
			else: play("idle")
		_ground(); return
	var to := tgt.global_position - position; to.y = 0; var ds := to.length() - rad - .35; var want := atan2(to.x, to.z)
	if boss and hp < mhp * (.66 - .33 * phase) and phase < 2: phase += 1; G.boss_phase(self)
	var tr := 7.0 if d[7] != "wheel" else 2.5; yaw = rotate_toward(yaw, want, tr * dt * (.4 if slow > 0 else 1.0))
	if gcd <= 0 and absf(wrapf(want - yaw, -PI, PI)) < .7:
		var best := -1
		for i in atks.size(): if cds[i] <= 0 and ds <= atks[i][2] and (best < 0 or atks[i][5] > atks[best][5]): best = i
		if best >= 0: _start(best); return
	# movement styles
	var mv: String = d[7]; var pref := 0.6
	for a in atks: pref = maxf(pref, minf(a[2] * .55, 2.0))
	if root_ > 0 or mv == "still": play("idle"); _ground(); return
	match mv:
		"keep", "fly" when d[8][0][0] in ["shot", "mortar", "snipe", "spiral", "beam"] or mv == "keep":
			var side := to.normalized().cross(Vector3.UP) * (1 if id % 2 else -1); var dir := side * .8 + to.normalized() * clampf((ds - 8.0) * .4, -1, 1); _mv(dir.normalized() * spd * .8, dt)
		"blink": if fmod(ph, 2.4) < dt and ds > 2: G.fx.burst(c(), Color("#ff7a3a"), 10, 4); var a := randf() * TAU; var q := tgt.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(3, 6); if gy(q) > -500: position = q; G.fx.burst(c(), Color("#ff7a3a"), 10, 4)
		"burrow": if fmod(ph, 5.0) < dt and ds > 3: _burrow()
		"ghost": if ds > 7 and fmod(ph, 3.0) < dt: hidden_ = .5; position = tgt.global_position - tgt.fwd() * 2.4; position.y = maxf(gy(position), position.y - 2); G.fx.burst(c(), Color("#8a6aff"), 12, 4)
		else: _mv(to.normalized() * spd * .8, dt) if ds > pref else _mv(Vector3.ZERO, dt)
		"crab": var side := to.normalized().cross(Vector3.UP) * sin(ph * .7 + id); _mv((side * .9 + to.normalized() * (1.0 if ds > pref else -.3)).normalized() * spd, dt)
		"waltz": var side := to.normalized().cross(Vector3.UP); _mv((side + to.normalized() * clampf(ds - 3, -1, 1)).normalized() * spd, dt)
		"swim": var side := to.normalized().cross(Vector3.UP) * (1 if id % 2 else -1); _mv((side + to.normalized() * clampf((ds - 5) * .5, -1, 1)).normalized() * spd * .8, dt)
		"trail": _mv(to.normalized() * spd if ds > pref else Vector3.ZERO, dt); if fmod(ph, 1.1) < dt: G.cast_haz({"k": "pool", "p": position, "r": 1.3, "t": 4.0, "dmg": dmg * .4, "c": "#ff7a3a"})
		"hop": _mv(to.normalized() * spd * (1.6 if fmod(ph * 1.4, 1.0) < .55 else .1) if ds > pref else Vector3.ZERO, dt)
		_: _mv(to.normalized() * spd if ds > pref else Vector3.ZERO, dt)
	_ground()

func _burrow() -> void: Game.I.event({"t": "bur", "i": id, "p": Game.v2a(tgt.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))})
func burrow(p: Vector3) -> void:
	var G := Game.I; G.fx.burst(position, Color("#e8c07a"), 20, 7, .3); hidden_ = .9; act = {}; if gy(p) < -500: p = home
	G.haz({"k": "circle", "p": p, "r": 2.6 * scl * .8, "w": .9, "dmg": dmg, "c": "#ffb04a"}); G.fx.later(.85, func(): if is_instance_valid(self): position = Vector3(p.x, gy(p), p.z); np = position; play("spawn", 1, true); G.fx.burst(position, Color("#e8c07a"), 26, 8, .35); G.fx.quake(.3))
func _go(p: Vector3, k: float, dt: float) -> void: var to := p - position; to.y = 0; yaw = rotate_toward(yaw, atan2(to.x, to.z), 4 * dt); _mv(to.normalized() * spd * k, dt)
func _mv(v: Vector3, dt: float) -> void:
	if slow > 0: v *= .5
	vel = vel.lerp(v, 1 - exp(-7 * dt)); var q := position + vel * dt; var s := Game.I.world.at(q)
	if s: var l := Vector2(q.x - s.position.x, q.z - s.position.z); if l.length() < s.edge(l.angle()) - .8: l = s.collide(l, q.y - s.position.y, minf(rad, 1.0)) if fly < .2 else l; position.x = s.position.x + l.x; position.z = s.position.z + l.y
	for e in Game.I.enemies.values(): if e != self and not e.dead: var o: Vector3 = position - e.position; o.y = 0; var m: float = (rad + e.rad) * .85; if o.length_squared() < m * m and o.length_squared() > .001: position += o.normalized() * (m - o.length()) * .3
	play("move" if vel.length() > .35 else "idle", clampf(vel.length() / maxf(d[4], .5), .6, 1.8))
func _ground() -> void: var g := gy(position); if g > -500: position.y = lerpf(position.y, g, .3)

func _start(i: int) -> void:
	cds[i] = atks[i][5] * randf_range(.85, 1.25); gcd = (.5 if boss else .9) + randf() * .6; vel = Vector3.ZERO; Game.I.event({"t": "atk", "i": id, "k": i, "p": Game.v2a(position), "y": snappedf(yaw, .01), "g": Game.v2a(tgt.global_position), "s": randi() % 99999, "tp": tgt.pid})

# ---------------------------------------------------------------- attacks (run on both clients)
func attack(e: Dictionary) -> void:
	if dead: return
	var G := Game.I; var a: Array = atks[mini(int(e.k), atks.size() - 1)]; var P: Dictionary = a[6]; var g: Vector3 = Game.a2v(e.g); var w: float = a[3] * (1.0 - .12 * phase); var dm: float = dmg * a[4]; st = "atk"; position = Game.a2v(e.p) if not G.is_host() and position.distance_to(Game.a2v(e.p)) > 2 else position; yaw = e.y; nyaw = yaw; stt = w + .55; var r := RandomNumberGenerator.new(); r.seed = int(e.s); var f := fwd(); var k := scl if boss else 1.0
	var clip: String = a[1]; var L := ap.get_animation(clip).length if ap.has_animation(clip) else 1.0; play(clip, clampf(L * .5 / w, .5, 1.8), true); var col := Color("#ff4a3a"); var me := self; var ac := D.bio(D.TH.find(th), "acc")
	match a[0]:
		"stomp": var o := g - position; o.y = 0; G.haz({"k": "circle", "p": position + o.limit_length(a[2] * .8), "r": P.r * k + .3, "w": w, "dmg": dm, "boom": 1})
		"arc", "bite": 
			if P.get("a", 180) >= 180 : G.haz({"k": "circle", "p": position, "r": P.r * k + rad * .4, "w": w, "dmg": dm})
			else: G.haz({"k": "cone", "p": position, "y": yaw, "r": P.r * k + rad * .6, "a": P.a, "w": w, "dmg": dm, "sl": ac})
		"combo":
			for i in P.n: G.fx.later(i * .38, func(): if is_instance_valid(me) and not me.dead and me.frozen <= 0: G.haz({"k": "cone", "p": me.position + f * i * .5, "y": yaw + (i % 2 - .5) * .5, "r": P.r * k, "a": P.a, "w": w * (1.0 if i == 0 else .7), "dmg": dm, "sl": ac}))
			stt = w + .38 * P.n + .3
		"charge", "slide", "sting":
			var ln: float = P.len * (1.25 if boss else 1.0); G.fx.line(position, yaw, ln, P.w * k, w, col); act = {"k": "dash", "t": -w, "d": ln / 20.0, "v": f * 20.0, "r": P.w * k + .3, "dmg": dm, "hit": false, "stun": P.get("stun", 0)}; stt = w + ln / 20.0 + (.9 if P.has("stun") else .4)
		"leap", "divebomb", "slam":
			var q := g if a[0] != "slam" else position + f * float(P.get("fwd", 1.5)) * k; if a[0] != "slam": var o := g - position; o.y = 0; q = position + o.limit_length(a[2] + 2)
			if gy(q) < -500: q = position
			q.y = gy(q); G.haz({"k": "circle", "p": q, "r": P.r * k, "w": w + .15, "dmg": dm, "boom": 1}); if a[0] != "slam": act = {"k": "jump", "t": 0.0, "d": w + .15, "a": position, "b": q, "h": 3.5 if a[0] == "leap" else 6.0}; stt = w + .7
		"ring": G.fx.circle(position, 2.0 * k, w, Color("#ffb04a")); G.fx.later(w, func(): if is_instance_valid(me) and not me.dead: G.haz({"k": "ring", "p": me.position, "r": P.r, "v": 9.0, "dmg": dm}))
		"pop", "zap": G.haz({"k": "circle", "p": position, "r": P.r * k, "w": w, "dmg": dm, "boom": 1, "bolt": int(a[0] == "zap")})
		"roar", "gust", "hoot": G.haz({"k": "cone" if P.has("a") else "circle", "p": position, "y": yaw, "r": P.r * k, "a": P.get("a", 180), "w": w, "dmg": dm, "push": 12.0, "wind": 1})
		"breath": 
			G.fx.cone(position, yaw, P.r, P.a, w, col); act = {"k": "breath", "t": -w, "d": P.t, "r": P.r, "a": P.a, "dmg": dm, "n": 0.0, "c": ac if th != "bluete" else Color("#9fe06a")}; stt = w + P.t + .3
		"beam": act = {"k": "beam", "t": -w, "d": P.t, "r": P.len, "dmg": dm, "n": 0.0, "c": ac, "y0": yaw - .7, "y1": yaw + .7}; G.fx.line(position, yaw, P.len, .5, w, ac); stt = w + P.t + .3
		"spinn": act = {"k": "spin", "t": -w, "d": P.t, "r": P.r * k, "dmg": dm, "n": 0.0, "mv": P.get("mv", 0.0), "tp": e.tp}; G.fx.circle(position, P.r * k, w, col); stt = w + P.t + .2
		"shot", "fan", "petals", "coins", "snipe":
			var n: int = P.get("n", 1); var spread := deg_to_rad(P.get("sp", 0.0)); if a[0] in ["petals", "coins"]: spread = TAU * (1.0 - 1.0 / n)
			if a[0] == "snipe": G.fx.line(position, yaw, 22, .25, w, col)
			G.fx.later(w, func(): if is_instance_valid(me) and not me.dead and me.frozen <= 0: for i in n: var y := yaw + (0.0 if n == 1 else lerpf(-spread / 2, spread / 2, float(i) / (n - 1))); G.haz({"k": "shot", "p": me.position + Vector3(0, minf(me.hgt * .5, 1.1), 0), "v": Vector3(sin(y), 0, cos(y)) * P.v, "dmg": dm, "c": ac.to_html(false), "r": .32 if a[0] != "snipe" else .4, "m": "arrow" if a[0] == "snipe" else "coin" if a[0] == "coins" else "orb"}))
		"burst": 
			for i in P.n: G.fx.later(w + i * .11, func(): if is_instance_valid(me) and not me.dead: var y: float = yaw + r.randf_range(-.12, .12); G.haz({"k": "shot", "p": me.position + Vector3(0, minf(me.hgt * .6, 1.2), 0), "v": Vector3(sin(y), 0, cos(y)) * P.v, "dmg": dm, "c": ac.to_html(false), "r": .28}))
			stt = w + P.n * .11 + .3
		"spiral":
			for i in P.n: G.fx.later(w + (0.0 if P.has("all") else i * .07), func(): if is_instance_valid(me) and not me.dead: var y: float = yaw + i * (TAU / P.n if P.has("all") else .62); G.haz({"k": "shot", "p": me.position + Vector3(0, minf(me.hgt * .5, 1.0), 0), "v": Vector3(sin(y), 0, cos(y)) * P.v, "dmg": dm, "c": ac.to_html(false), "r": .34, "l": 4.0}))
			stt = w + (0.2 if P.has("all") else P.n * .07) + .2
		"souls", "bubbles", "hex": 
			for i in P.get("n", 1): var y := yaw + r.randf_range(-1.6, 1.6); G.fx.later(w + i * .12, func(): if is_instance_valid(me) and not me.dead: G.haz({"k": "shot", "p": me.position + Vector3(0, minf(me.hgt * .7, 1.8), 0), "v": Vector3(sin(y), 0, cos(y)) * P.get("v", 5.0), "dmg": dm, "c": {"souls": "9a8aff", "bubbles": "8ae8ff", "hex": "b8ff6a"}[a[0]], "r": .42, "home": 2.2, "l": 5.0, "slow": int(a[0] != "souls")}))
		"mortar", "ink", "snowball", "boulder":
			for i in P.get("n", 1): var q := g + (Vector3(r.randf_range(-4, 4), 0, r.randf_range(-4, 4)) if i > 0 else Vector3.ZERO); G.fx.later(w * .7 + i * .1, func(): if is_instance_valid(me) and not me.dead: G.haz({"k": "lob", "a": me.position + Vector3(0, me.hgt * .8, 0), "p": q, "r": P.get("r", 2.6), "w": .95, "dmg": dm, "c": "2a2050" if a[0] == "ink" else ac.to_html(false), "pool": P.get("pool", 3 if a[0] == "ink" else 0), "big": int(a[0] in ["snowball", "boulder"]), "th": th}))
		"rain", "bolts", "roots", "pillars":
			for i in P.n: var q = g + Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)) * (0.0 if i == 0 else 5.5) if a[0] != "pillars" else position + f * (2.0 + i * 2.0); G.fx.later(i * .12, func(): G.haz({"k": "circle", "p": q, "r": P.get("r", 1.5), "w": w, "dmg": dm, "bolt": int(a[0] == "bolts"), "grow": {"rain": "shard", "bolts": "", "roots": "node", "pillars": "ruin"}[a[0]], "th": th, "boom": 1}))
		"mines": for i in P.n: G.haz({"k": "mine", "p": position + Vector3(r.randf_range(-4, 4), 0, r.randf_range(-4, 4)), "r": P.r, "dmg": dm})
		"cloud": G.fx.later(w, func(): if is_instance_valid(me) and not me.dead: G.haz({"k": "pool", "p": me.position + (g - me.position).limit_length(a[2] * .7), "r": P.r, "t": P.t, "dmg": dm, "c": "#b8e06a"}))
		"tornado": G.fx.later(w, func(): if is_instance_valid(me) and not me.dead: G.haz({"k": "tornado", "p": me.position + f * 1.5, "v": f * 4.5, "t": P.t, "dmg": dm}))
		"gravity": G.haz({"k": "gravity", "p": g, "r": P.r, "w": w, "t": P.t, "dmg": dm})
		"pull": G.haz({"k": "line", "p": position, "y": yaw, "len": P.len, "wd": .7, "w": w, "dmg": dm, "pull": position})
		"grab": act = {"k": "jump", "t": 0.0, "d": w, "a": position, "b": g, "h": 1.5}; G.haz({"k": "circle", "p": g, "r": P.r * k, "w": w, "dmg": dm, "root": 1.2})
		"orbitbite", "blinkall": 
			for i in 3: G.fx.later(w + i * .55, func(): if is_instance_valid(me) and not me.dead and G.players.size(): var t: Player = G.player_by(e.tp); if t: var q := t.global_position + Vector3(sin(i * 2.1), 0, cos(i * 2.1)) * 1.5; G.haz({"k": "circle", "p": q, "r": P.get("r", 2.4), "w": .45, "dmg": dm, "boom": 1}); if G.is_host() and gy(q) > -500: me.position = q)
			stt = w + 2.2
		"shield": shield = P.t; G.fx.ball(c(), rad * 1.8, Color("#ffe07a"), .6); stt = .5
		"howl": G.fx.ring(position, 9, Color("#ff6a8a"), .8); if G.is_host(): for o in G.enemies.values(): if o.position.distance_to(position) < 12: o.spd = minf(o.spd * 1.25, o.d[4] * 1.8); o.aggro = true
		"heal": G.fx.ring(position, P.r, Color("#8affb0"), .8); if G.is_host(): for o in G.enemies.values(): if o.position.distance_to(position) < P.r and not o.dead: o.hp = minf(o.mhp, o.hp + o.mhp * .15)
		"croak": G.fx.ring(position, 5, Color("#9fe06a"), .8); if G.is_host() and G.enemies.size() < 12: for i in P.n: G.spawn({"sp": P.sum, "th": th, "lv": lv, "p": position + Vector3(r.randf_range(-3, 3), 0, r.randf_range(-3, 3))})

func _act(dt: float) -> void:
	var G := Game.I; var L := G.me; act.t += dt; var t: float = act.t; var on := G.is_host()
	match act.k:
		"jump":
			var k := clampf(t / act.d, 0, 1); var p: Vector3 = act.a.lerp(act.b, k); if on: position = p
			rig.position.y = fly + sin(k * PI) * act.h; if k >= 1: act = {}; G.fx.quake(.18)
			return
		"dash": 
			if t < 0: return
			if on:
				var q: Vector3 = position + act.v * dt
				if gy(q) > -500:
					var s := G.world.at(q); var l := Vector2(q.x - s.position.x, q.z - s.position.z); var l2 := s.collide(l, q.y - s.position.y, .4); position = Vector3(s.position.x + l2.x, gy(q), s.position.z + l2.y)
					if l.distance_to(l2) > .05 and act.stun: stun = 1.8; t = 99.0; G.fx.quake(.4)
				else: t = 99.0
			if int(t * 30) % 2 == 0: G.fx.burst(position + Vector3(0, .3, 0), Color(1, .95, .85), 3, 2, .3, 0)
			if not act.hit and L.near(position, act.r + .2, 1.8): act.hit = true; L.hurt(act.dmg, position, 7.0)
		"breath", "beam", "spin":
			if t < 0: return
			act.n -= dt
			if act.k == "beam": yaw = lerp_angle(act.y0, act.y1, clampf(t / act.d, 0, 1)); nyaw = yaw
			if act.k == "spin" and act.mv > 0 and on: var tp: Player = G.player_by(act.tp); if tp: var o := tp.global_position - position; o.y = 0; var q: Vector3 = position + o.limit_length(1) * act.mv * dt; if gy(q) > -500: position = q
			if act.n <= 0:
				act.n = .16; var f := fwd(); var m := position + Vector3(0, hgt * .5, 0)
				if act.k == "breath":
					for i in 3: var y: float = yaw + randf_range(-1, 1) * deg_to_rad(act.a); G.fx.beam(m + f * rad, m + Vector3(sin(y), -.05, cos(y)) * act.r, act.c, .35, .3)
				elif act.k == "beam": G.fx.beam(m, m + f * act.r, act.c, .32, .22); G.fx.burst(m + f * act.r * randf(), act.c, 3, 3)
				else: G.fx.slash(m, randf() * TAU, act.r, 150, Color(1, .8, .8), randf_range(-.1, .1))
				var to := L.global_position - position; to.y = 0; var ds := to.length(); var hit := false
				if act.k == "spin": hit = L.near(position, act.r, 2.0)
				elif act.k == "breath": hit = ds < act.r and absf(wrapf(atan2(to.x, to.z) - yaw, -PI, PI)) < deg_to_rad(act.a) and L.near(position, 99, 2.2)
				else: hit = ds < act.r and absf(to.cross(f).y) < .6 and to.dot(f) > 0 and L.near(position, 99, 1.6)
				if hit: L.hurt(act.dmg, position, 2.0)
	if t >= act.d: act = {}

# ---------------------------------------------------------------- damage (host)
func take(dm: float, el: String, crit: bool, by: Player, o := {}) -> void:
	if dead: return
	var G := Game.I
	if shield > 0 and not o.get("pierce", false): dm *= .15; G.fx.burst(c(), Color("#ffe07a"), 5, 4)
	if frozen > 0: dm *= 1.25 * o.get("fz", 1.0); if o.has("spl"): G.event({"t": "spl", "p": position}); G.splinter(self, dm * .4)
	if "schild" in aff and hp > mhp * .5: dm *= .6
	if el != "" and by: _element(el, by, dm, o)
	aggro = true; _dmg(dm, el, crit, by)
	if o.has("kb") and not boss: var v: Vector3 = position - (o.from if o.has("from") else by.global_position if by else position); v.y = 0; var q = position + v.normalized() * o.kb * .12 / maxf(1.0, scl); if gy(q) > -500 and d[7] != "still": position = q
	poise += dm / mhp * (1.0 if boss else 3.0); if poise > (.35 if boss else .55) and st != "atk" or poise > (.9 if not boss else .6): poise = 0; stun = maxf(stun, 1.6 if boss else .5); act = {}; st = "idle"; play("hit", 1, true)
	if o.has("stun"): stun = maxf(stun, o.stun * (.4 if boss else 1.0)); act = {}; st = "idle"
	if o.has("root"): root_ = maxf(root_, o.root * (.5 if boss else 1.0))
	if o.has("pull") and not boss and d[7] != "still": position = position.lerp(Vector3(o.pull.x, position.y, o.pull.z), .55 if scl < 1.6 else .2)
func _element(el: String, by: Player, dm: float, q := {}) -> void:
	var G := Game.I; var oth := ""
	for k in marks: if k != el and marks[k][1] != (by.pid if G.coop() else -9): oth = k
	marks[el] = [3.5, by.pid]
	match el:
		"glut": burn = 3.0; burnd = dm * .16 * q.get("bk", 1.0)
		"frost": slow = 2.0; frost += .22 if not boss else .07; if frost >= 1: frost = 0; frozen = (1.0 if boss else 2.4) * q.get("fd", 1.0); act = {}; st = "idle"; G.event({"t": "frz", "i": id, "d": frozen})
		"wurzel": if randf() < .18: root_ = 1.2
	if oth != "" and hitcd < 0:
		hitcd = 2.0; var pr := [el, oth]; pr.sort(); marks.clear(); G.event({"t": "duo", "k": "+".join(pr), "p": Game.v2a(position), "d": dm})
func _dmg(dm: float, el: String, _crit: bool, by: Player) -> void:
	hp -= dm; flash = 1; if bar: bar.visible = true; _hpbar()
	if hp <= 0 and not dead: Game.I.kill(self, by)
func _hpbar() -> void: if barf: var k := clampf(hp / mhp, 0, 1); barf.scale.x = maxf(k, .001); barf.position.x = -(1 - k) * barf.mesh.size.x / 2
func die() -> void:
	dead = true; act = {}; stt = .9; play("die", 1.4, true); if bar: bar.visible = false
