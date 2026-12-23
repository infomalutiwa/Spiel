class_name Player extends Node3D
# a hero in the world. local = steered here; the partner's hero is interpolated and replays events
var pid := 0; var local := false; var hero := Hero.new(); var pname := "Licht"; var el := "glut"
var st := "free"; var stt := 0.0; var vel := Vector3.ZERO; var vy := 0.0; var yaw := 0.0; var air := false; var jumps := 0; var gliding := false; var stam := 100.0
var phx := 0; var hp := 100.0; var mhp := 100.0; var shield := 0.0; var inv := 0.0; var slow := 0.0; var root_ := 0.0; var ult := 0.0; var cd := {"skill": 0.0, "band": 0.0, "dash": 0.0, "pot": 0.0}; var cdm := {"skill": 1.0, "band": 1.0}; var charges := 2
var combo := 0; var ct := 0.0; var queued := false; var held := 0.0; var fight := 0.0; var safe := Vector3.ZERO; var buff := {}; var rev := 0.0; var S := {}   # stats
var np := Vector3.ZERO; var nyaw := 0.0; var nanim := "idle"; var boat: Node3D; var bs := {"v": 0.0, "roll": 0.0}; var boat_t := "bluete"; var ride: Player; var emote := ""; var pushv := Vector3.ZERO; var fails := 0; var stepT := 0.0; var wtype := "schwert"; var trail_t := 0.0; var tagl: Label3D; var ghost_i := 0

func _ready() -> void:
	add_child(hero)
	if not local: tagl = Label3D.new(); tagl.font = load("res://assets/font/fredoka.woff2"); tagl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tagl.font_size = 44; tagl.pixel_size = .005; tagl.outline_size = 12; tagl.position.y = 2.05; tagl.no_depth_test = true; add_child(tagl); tagl.text = pname
func fwd() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func c() -> Vector3: return global_position + Vector3(0, 1.0, 0)
func near(p: Vector3, r: float, h := 1.6) -> bool: var d := global_position - p; return Vector2(d.x, d.z).length() < r + .3 and d.y < h and d.y > -3.5 and st not in ["down", "boat", "ride"]

func apply(o: Dictionary) -> void:        # look + weapon
	pname = o.get("name", pname); el = o.get("el", el); hero.apply(o.look); var w: Dictionary = o.w; wtype = w.type; hero.set_weapon(w.type, w.th); boat_t = o.get("boat", "bluete"); if tagl: tagl.text = pname; tagl.modulate = Color(D.ELC[el]).lerp(Color.WHITE, .4)
func elc() -> Color: return Color(D.ELC[el])

func _process(dt: float) -> void:
	dt = minf(dt, .05); var G := Game.I
	for k in cd: cd[k] = maxf(0, cd[k] - dt)
	for b in buff.keys(): buff[b] -= dt; if buff[b] <= 0: buff.erase(b)
	shield = maxf(0, shield - dt * mhp * .02); inv = maxf(0, inv - dt); slow = maxf(0, slow - dt); root_ = maxf(0, root_ - dt); fight = maxf(0, fight - dt)
	if local: _control(dt)
	else:
		if st != "ride": position = position.lerp(np, 1 - exp(-14 * dt)) if position.distance_to(np) < 15 else np
		yaw = lerp_angle(yaw, nyaw, 1 - exp(-14 * dt)); ct -= dt; if ct <= 0 and st in ["free", "down"]: hero.play(nanim)
	if st == "ride" and is_instance_valid(ride): position = ride.position + ride.global_basis * Vector3(0, .25, -.9); yaw = ride.yaw; hero.play("sit")
	hero.draw(fight > 0 or ct > 0); rotation.y = yaw; _boat(dt)
	if "phoenix" in buff and randf() < dt * 30: G.fx.burst(c() + Vector3(randf_range(-.6, .6), .4, 0), Color("#ff8a3a"), 2, 3, .25, -6)
	if "thunder" in buff and randf() < dt * 14: G.fx.beam(c() + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)), c(), Color("#c8a0ff"), .04, .12)
	hero.fx("aura", Color(elc(), .5 if ("phoenix" in buff or "thunder" in buff) else .35 if shield > 0 else 0.0))

func _control(dt: float) -> void:
	var G := Game.I; var I := G.inp; var w := G.world
	if G.paused_ui(): I = G.no_inp
	if st == "down":
		hero.play("down"); var p := G.partner(); var close: bool = p and p.st != "down" and p.position.distance_to(position) < 2.6
		if close or (not G.coop() and G.spirit_ready()):
			rev += dt / 3.0; if rev >= 1: revive(.5)
		else: rev = maxf(0, rev - dt * .3); stt += dt; if stt > (12.0 if G.coop() else 3.0): G.wipe()
		return
	if st == "boat": _sail(dt, I); return
	if st == "ride": if I.hit("use") or I.hit("jump"): G.leave_boat(self); return
	if st == "sit": if I.move.length() > .3 or I.hit("jump"): st = "free"; G.send_state(true)
	if st == "sit": return
	stt -= dt; ct -= dt; if I.hit("attack"): queued = true; held = 0
	if I.down("attack"): held += dt
	if st == "atk" and stt <= 0: st = "free"
	if st == "dash" and stt <= 0: st = "free"
	if st == "hurt" and stt <= 0: st = "free"
	# --- movement
	var cy := G.cam_yaw; var mv := Vector3(I.move.x, 0, I.move.y).rotated(Vector3.UP, cy); var sprint: bool = I.down("sprint") and stam > 1 and mv.length() > .5 and st == "free"; var sp: float = (5.2 if not sprint else 8.4) * S.get("spd", 1.0) * (1.35 if "thunder" in buff else 1.0) * (.55 if slow > 0 else 1.0)
	if root_ > 0: mv = Vector3.ZERO
	var acc := 12.0 if not air else 4.5; if "eis" in G.rules() and not air: acc = 1.6
	match st:
		"free": vel = vel.lerp(mv * sp, 1 - exp(-acc * dt)); if mv.length() > .1: yaw = lerp_angle(yaw, atan2(mv.x, mv.z), 1 - exp(-13 * dt)); if mv.length() > .1: emote = ""
		"atk": vel = vel.lerp(mv * 1.2, 1 - exp(-9 * dt))
		"hurt": vel = vel.lerp(Vector3.ZERO, 1 - exp(-6 * dt))
	stam = clampf(stam + (-16.0 * dt if sprint else -7.0 * dt if gliding else 26.0 * dt), 0, 100)
	if charges < 2: cd.dash -= 0.0; if cd.dash <= 0: charges += 1; cd.dash = 1.1 if charges < 2 else 0.0
	# --- actions
	if I.hit("dash") and charges > 0 and st != "hurt" and root_ <= 0: _dash(mv)
	elif I.hit("jump") and jumps < 2 and st != "dash":
		if not air or jumps < 2: vy = (8.2 if jumps == 0 else 7.6) * (1.5 if "leicht" in G.rules() else 1.0); jumps += 1; air = true; hero.play("jump", 1.2, .05, true); G.sfx("jump", position); st = "free"; if jumps == 2: G.fx.ring(position, 1.0, elc(), .3)
	gliding = air and I.down("jump") and vy < -1.0 and jumps >= 1 and stam > 0 and st == "free"
	if st != "dash" and st != "hurt" and not G.building():
		if I.hit("skill") and cd.skill <= 0: cast("skill"); return
		if I.hit("ult") and ult >= 100: cast("ult"); return
		if I.hit("band") and cd.band <= 0: cast("band"); return
		if I.hit("potion"): G.potion()
		if (queued or held > .25) and ct <= 0 and st == "free" or (queued or held > .3) and st == "atk" and ct <= .06: _attack(I)
	if I.hit("attack"): pass
	# --- integrate
	var g0 := w.ground(position); var v := vel + pushv; pushv = pushv.lerp(Vector3.ZERO, 1 - exp(-7 * dt)); var q := position + v * dt; var g1 := w.ground(q)
	if g1 > -500 and g1 - position.y > maxf(.45, v.length() * dt * 1.7) and not (air and position.y > g1 - .5): var qx := position + Vector3(v.x * dt, 0, 0); var qz := position + Vector3(0, 0, v.z * dt); q = qx if w.ground(qx) - position.y < .45 else qz if w.ground(qz) - position.y < .45 else position; g1 = w.ground(q)
	var s := w.at(q)
	if s and s.built: var l := s.collide(Vector2(q.x - s.position.x, q.z - s.position.z), position.y - s.position.y, .32); q.x = s.position.x + l.x; q.z = s.position.z + l.y; g1 = w.ground(q)
	if s and st != "dash": for e in G.enemies.values(): if not e.dead and e.fly < .3 and e.hidden_ <= 0: var o: Vector3 = q - e.position; var m: float = e.rad * .8 + .3; if absf(o.y) < e.hgt and Vector2(o.x, o.z).length() < m: var n := Vector2(o.x, o.z).normalized() * m; q.x = e.position.x + n.x; q.z = e.position.z + n.y
	position.x = q.x; position.z = q.z
	if not air and g1 > -500 and position.y - g1 < .75: position.y = lerpf(position.y, g1, 1 - exp(-22 * dt)); vy = 0; jumps = 0
	else:
		if not air: air = true; jumps = maxi(jumps, 1)
		vy = maxf(vy - 22 * dt, -26); if gliding: vy = maxf(vy, -1.7)
		position.y += vy * dt
		if g1 > -500 and position.y <= g1 and vy <= 0 and position.y > g1 - 3.5: position.y = g1; air = false; jumps = 0; gliding = false; if vy < -9: hero.play("land", 1, .05, true); ct = maxf(ct, .12); G.fx.burst(position, Color(1, 1, .9), 8, 3, .2); G.sfx("land", position); vy = 0
	if not air and s and root_ <= 0: var l := Vector2(position.x - s.position.x, position.z - s.position.z); if l.length() < s.edge(l.angle()) - 2.5: safe = position
	if position.y < -30: position = safe + Vector3(0, .3, 0); vy = 0; air = false; vel = Vector3.ZERO; hurt(mhp * .12, position, 0, true); G.fx.ring(position, 2, elc()); G.ui.toast("Lumi fängt dich auf!")
	# --- animation
	if emote != "" and st == "free" and ct <= 0: hero.play(emote)
	elif st == "free" and ct <= 0:
		var sv := Vector2(vel.x, vel.z).length()
		if air: hero.play("glide" if gliding else "jump" if vy > 1 else "fall")
		elif sv > 6.4: hero.play("sprint", sv / 8.4)
		elif sv > 2.6: hero.play("run", sv / 5.2)
		elif sv > .4: hero.play("walk", maxf(.7, sv / 1.8))
		else: hero.play("guard" if fight > 0 else "idle")
		if sv > 2 and not air: stepT -= dt * sv; if stepT < 0: stepT = 1.7; G.sfx("step", position); if sprint: G.fx.burst(position + Vector3(0, .1, 0), Color(1, 1, .9), 3, 1.6, .18, 0)

func _dash(mv: Vector3) -> void:
	var G := Game.I; charges -= 1; if cd.dash <= 0: cd.dash = 1.1
	st = "dash"; stt = .24; ct = 0; inv = maxf(inv, .34); combo = 0; var f := mv.normalized() if mv.length() > .2 else fwd(); yaw = atan2(f.x, f.z); vel = f * 17.0 * S.get("spd", 1.0); vy = 0; hero.play("dash", 1.2, .04, true); G.sfx("dash", position); G.tx({"t": "pa", "a": "dash", "y": yaw}); G.fx.burst(position + Vector3(0, .6, 0), elc(), 8, 3, .2, 0)
	for i in 3: G.fx.later(i * .06, func(): G.fx.ball(c(), .5, elc(), .25, 1.0, .8))
	if S.get("p_dash", 0) > 0: for e in G.foes(position + f * 2, 2.6): G.hit(e, S.p_dash / 100.0, el)
	if S.get("set_sturm", 0) >= 4: for e in G.foes(position, 4).slice(0, 3): G.fx.beam(c(), e.c(), Color("#c8a0ff"), .1); G.hit(e, .5, "sturm")

func _attack(I) -> void:
	var G := Game.I; queued = false; var W: Dictionary = D.WEAPON[wtype]; if combo >= W.c.size() or ct < -.7: combo = 0
	var a: Array = W.c[combo]; var last: bool = combo == W.c.size() - 1; var sp: float = S.get("aspd", 1.0) * (1.4 if "thunder" in buff else 1.0); var rng: float = a[2]; var t := G.aim(position, yaw if I.move.length() < .3 else atan2(Vector3(I.move.x, 0, I.move.y).rotated(Vector3.UP, G.cam_yaw).x, Vector3(I.move.x, 0, I.move.y).rotated(Vector3.UP, G.cam_yaw).z), rng + (3.0 if not W.has("r") else 0.0))
	if t: var o: Vector3 = t.position - position; yaw = atan2(o.x, o.z)
	elif W.has("r"): yaw = G.cam_yaw + PI if I.move.length() < .3 else yaw
	st = "atk"; var L := hero.length(a[0]); ct = (L * .62) / sp; stt = (L * .92) / sp; fight = 5.0; hero.play(a[0], sp, .06, true); G.sfx("swing" if not W.has("r") else "bow", position, .9 + combo * .1)
	var lg: float = a[5]; if t and lg > 0: var ds := position.distance_to(t.position) - t.rad - 1.0; lg = clampf(ds * 5, 0, lg * 2.2)
	vel = fwd() * lg; if air: vy = maxf(vy, 1.5)
	G.tx({"t": "pa", "a": a[0], "y": yaw, "s": sp, "i": combo, "g": t.id if t else -1}); var cb := combo; combo += 1; G.fx.later(a[1] / sp, func(): if st != "down" and st != "dash": swing(cb, last, true, t))

func swing(cb: int, last: bool, real: bool, t: Enemy) -> void:   # the moment a blow lands; also replayed for the partner
	var G := Game.I; var W: Dictionary = D.WEAPON[wtype]; var a: Array = W.c[mini(cb, W.c.size() - 1)]; var col := elc(); var f := fwd(); var m := position + Vector3(0, 1.05, 0); var th := D.bio(maxi(0, D.TH.find(hero.wtheme)), "acc").lerp(col, .5)
	if "phoenix" in buff: _wave(m, f, 2.0, 16, Color("#ff8a3a"), .6, real)
	if W.has("r") and a[3] == 0: 
		var n := 1; if last and W.r == "orb": n = 3
		for i in n: var y := yaw + (i - (n - 1) / 2.0) * .22; shoot(m + f * .5, Vector3(sin(y), 0, cos(y)) * (30.0 if W.r == "arrow" else 17.0), a[4] / (1.0 if n == 1 else 1.7), real, W.r, t if i == (n - 1) / 2 else null, last)
		return
	var half: float = a[3]; var R: float = a[2]
	if half <= 30: G.fx.thrust(m, yaw, R + .6, .22 if not last else .4, th); G.fx.slash(m, yaw, R, 24, th)
	else: G.fx.slash(m, yaw, R + .25, minf(half * 1.15, 172), th, [-.35, .3, -.9, .2][cb % 4] if half < 170 else 0.0, cb % 2 == 1, .26)
	if last and wtype in ["hammer", "grossschwert"]: G.fx.quake(.35); G.fx.ring(position + f * 1.5, 2.6, th); G.fx.burst(position + f * 1.6, th, 14, 6)
	if not real: return
	var hits := 0
	for e in G.enemies.values():
		if e.dead or e.hidden_ > 0: continue
		var o: Vector3 = e.position - position; var dy := o.y; o.y = 0; if o.length() - e.rad < R and absf(dy) < 2.4 + e.hgt * .5 and (absf(wrapf(atan2(o.x, o.z) - yaw, -PI, PI)) < deg_to_rad(half) + e.rad * .3 or o.length() < e.rad + .5): hits += 1; G.hit(e, a[4], el if last or randf() < .34 else "", {"kb": 5.0 if last else 1.5, "last": last, "w": 1})
	if hits: G.hitstop(.045 if not last else .08); G.fx.quake(.10 if not last else .22)
	if last and S.get("p_blade", 0) > 0: _wave(m, f, 1.6, 13, th, S.p_blade / 100.0, real)

func shoot(p: Vector3, v: Vector3, mult: float, real: bool, kind: String, t: Enemy, big := false) -> void:
	var G := Game.I; var col := elc(); var n: Node3D
	if kind == "disc": n = Lib.model("w_chakram", "chakram_" + hero.wtheme); G.fx.add_child(n)
	else: n = Lib.model("common", "arrow" if kind == "arrow" else "orb"); G.fx.add_child(n); Lib.param(n, "tint", col.lerp(Color.WHITE, .3)); n.scale = Vector3.ONE * (1.7 if big else 1.0) * (1.4 if kind == "arrow" else 1.3)
	n.position = p; var hit := {}; var o := {"v": v, "back": false, "t": 0.0}; var me := self
	G.fx.run(1.5 if kind != "disc" else 1.3, func(tt, dt):
		if is_instance_valid(t) and not t.dead and not o.back: var w: Vector3 = (t.c() - n.position).normalized() * o.v.length(); o.v = o.v.lerp(w, 1 - exp(-(9.0 if kind != "arrow" else 14.0) * dt))
		if kind == "disc" and tt > .5: o.back = true; o.v = (me.c() - n.position).normalized() * 24; if n.position.distance_to(me.c()) < .8: n.visible = false
		if not n.visible: return
		n.position += o.v * dt
		if kind == "disc": n.rotation.y += dt * 25; n.rotation.x = PI / 2
		elif o.v.length() > .1: n.look_at(n.position - o.v, Vector3.UP)
		if G.world.ground(n.position) > n.position.y + .2: n.visible = false; return
		if fmod(tt, .06) < dt: G.fx.ball(n.position, .22 if not big else .4, col, .22, 0.0, .8)
		if real: for e in G.enemies.values(): if not e.dead and e.hidden_ <= 0 and (not hit.has(e.id) or (o.back and hit[e.id] == 1)) and n.position.distance_to(e.c()) < e.rad + .45 + e.hgt * .25: hit[e.id] = 2 if o.back else 1; G.hit(e, mult, el if big or randf() < .4 else "", {"kb": 2.0, "last": big, "w": 1}); if kind != "disc" and not (big and kind == "arrow"): n.visible = false; G.fx.burst(n.position, col, 8, 4); return
		, func(): n.queue_free())

# ---------------------------------------------------------------- abilities
func adef(kind: String) -> Dictionary:
	var s: Dictionary = Game.I.sv; if kind == "band": return D.BAND[s.band]
	var A: Dictionary = (D.SKILL[el][s.skill.get(el, 0)] if kind == "skill" else D.ULTI[el][s.ult.get(el, 0)]).duplicate(); A.m = A.get("m", 1.0) * Rise.power(s, kind); return A
func cast(kind: String) -> void:
	var G := Game.I; var A := adef(kind); var p := G.partner_or_spirit()
	if kind == "band" and (not p or p.global_position.distance_to(position) > 30): G.ui.toast("Dein Licht ist zu weit weg"); return
	var t := G.aim(position, yaw, 16); if t: var o: Vector3 = t.position - position; yaw = atan2(o.x, o.z)
	var g: Vector3 = t.position if t else position + fwd() * 7; fight = 6.0; inv = maxf(inv, .4 if kind != "ult" else 2.0)
	if kind == "ult": ult = 0; G.used_ult()
	else: cd[kind] = A.cd * (1 - S.get("cd", 0.0)); cdm[kind] = cd[kind]
	if S.get("six", false):
		if el == "sturm" and kind == "ult": buff["drache"] = 10.0
		if el == "frost" and kind == "skill": shield = maxf(shield, mhp * .22)
		if el == "wurzel" and kind == "skill": heal(mhp * .14)
	if S.get("set_fels", 0) >= 4: shield = maxf(shield, mhp * .12)
	var e := {"t": "cast", "pid": pid, "k": kind, "p": position, "y": yaw, "g": g, "s": randi() % 9999, "el": el, "A": A, "o": p.global_position if p else position}
	G.event(e); if kind == "skill" and S.get("set_stern", 0) >= 4 and randf() < .2: G.fx.later(.5, func(): G.event(e))
func do_cast(e: Dictionary) -> void:     # both clients; damage only by the owner
	var G := Game.I; var fx := G.fx; var real := local; var A: Dictionary = e.A; var col := Color(D.ELC[e.el]); var g: Vector3 = e.g; yaw = e.y; var f := fwd()
	var gy := func(q: Vector3) -> Vector3: var h: float = G.world.ground(q); return Vector3(q.x, h if h > -500 else position.y, q.z)
	g = gy.call(g); var r := RandomNumberGenerator.new(); r.seed = e.s; var m: float = A.get("m", 1.0); var elm: String = e.el; var me := self
	var anim: String = {"wave": "hieb", "leap": "hieb", "orbit": "cast", "spikes": "stab3", "nova": "wirbel", "homing": "cast", "pull": "cast", "shield": "cast", "zone": "cast", "blink": "dash", "chain": "cast", "tornado": "wirbel"}.get(A.p, "band" if e.k == "band" else "ulti"); hero.play(anim, 1.15, .06, true); hero.face(1, 1.2); ct = hero.length(anim) * (.75 if e.k != "ult" else .8); st = "atk"; stt = ct; vel = Vector3.ZERO; G.sfx(e.k, position)
	if e.k == "ult": G.ult_show(self, A)
	var dmg := func(p: Vector3, R: float, k: float, o := {}): if real: for en in G.foes(p, R): G.hit(en, k, elm, o.merged({"sk": 1}))
	match A.p:
		"wave": fx.later(.3, func(): _wave(position + Vector3(0, .9, 0), f, A.w, 18, col, m, real))
		"leap": var a0 := position; var b: Vector3 = g - (g - position).normalized() * .8; fx.run(.42, func(t, _d): var k: float = minf(1, t / .42); if real: position = a0.lerp(b, k) + Vector3(0, sin(k * PI) * 3.2, 0); vy = 0; air = false, func(): fx.ball(g, A.r, col, .5, .5); fx.ring(g, A.r * 1.2, col); fx.burst(g, col, 30, 10, .3); fx.quake(.6); G.sfx("boom", g); if real: position = gy.call(b); dmg.call(g, A.r, m, {"kb": 6.0}))
		"orbit": 
			var B := []; for i in 3: B.append(fx.node(Lib.mesh("common", "orb"), FX.sh("glow"), position)); B[i].material_override.set_shader_parameter("col", col); B[i].scale = Vector3.ONE * 3
			var hc := {"n": 0.0}; fx.run(A.t, func(t, dt): 
				for i in 3: B[i].position = me.position + Vector3(cos(t * 4 + i * TAU / 3) * A.r, 1.0, sin(t * 4 + i * TAU / 3) * A.r); 
				hc.n -= dt; if hc.n <= 0: hc.n = .35; fx.burst(B[randi() % 3].position, col, 3, 2, .2, -2); dmg.call(me.position, A.r + .8, m), func(): for b in B: b.queue_free())
		"spikes": for i in 9: var q: Vector3 = gy.call(position + f * (1.5 + i * 1.4)); fx.later(.18 + i * .05, func(): fx.burst(q, col, 5, 4); dmg.call(q, A.w * .8, m * (.5 if i % 2 else .6), {"kb": 1.0}); for j in 2: fx.grow("env_frost", "tree2" if false else "shard", q + Vector3(r.randf_range(-.7, .7), -.1, r.randf_range(-.7, .7)), r.randf_range(1.4, 2.4), 1.0, r.randf() * 6, Color.WHITE, Vector3(r.randf_range(-.3, .3), 0, r.randf_range(-.3, .3))))
		"nova": fx.later(.2, func(): fx.ball(position, A.r, col, .5, 1.0); fx.ring(position, A.r, col, .6); fx.quake(.3); dmg.call(position, A.r, m, {"kb": 2.0}); if real: for en in G.foes(position, A.r): G.hit(en, .1, "frost", {}); G.hit(en, .1, "frost", {}))
		"homing": 
			var T := G.foes(position, 18); for i in A.n_: fx.later(.15 + i * .09, func(): var y = yaw + (i - 2) * .5; shoot(position + Vector3(0, 1.5, 0), Vector3(sin(y), .15, cos(y)) * 15, m, real, "orb", T[i % T.size()] if T.size() else null, true))
		"pull": fx.later(.2, func(): fx.ring(g, A.r, col, .7, 1.0); dmg.call(g, A.r, m, {"pull": g, "root": 2.2}); for i in 8: fx.grow("env_bluete", "node", gy.call(g + Vector3(cos(i * .8), 0, sin(i * .8)) * A.r * .55), 1.3, 1.6, i))
		"shield": for p in G.players: if p.position.distance_to(position) < 20: p.shield = p.mhp * .35; fx.ball(p.c(), 1.5, col, .7); p.buff["thorn"] = A.t
		"zone": var zp := position; fx.circle(zp, A.r, A.t, col); var z := {"n": 0.0}; fx.run(A.t, func(_t, dt): z.n -= dt; if z.n <= 0: z.n = .7; fx.burst(gy.call(zp + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * A.r * .7), Color("#ffb0d0"), 6, 3, .25, -3); G.me.heal(G.me.mhp * .03) if G.me.position.distance_to(zp) < A.r else null; dmg.call(zp, A.r, m)); for i in 9: fx.grow("env_bluete", "flower%d" % (i % 3), gy.call(zp + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * A.r * .33 * sqrt(i)), 1.6, A.t, i)
		"blink":
			var a := position; var b := _reach(f, A.r)
			if real: position = b; vy = 0
			fx.beam(a + Vector3(0, 1, 0), b + Vector3(0, 1, 0), col, .5, .35); fx.burst(a, col, 14, 6); fx.burst(b, col, 14, 6); if real: for en in G.enemies.values(): if not en.dead and _seg(en.position, a, b) < 1.4 + en.rad: G.hit(en, m, elm, {"stun": .5, "sk": 1})
		"chain": 
			var T := G.foes(g, 13); T.sort_custom(func(x, y): return x.position.distance_to(position) < y.position.distance_to(position)); var q := c(); for i in mini(A.n_, T.size()): var en: Enemy = T[i]; var q0 := q; q = en.c(); var q1 := q; fx.later(i * .07, func(): fx.beam(q0, q1, col, .14, .3); fx.burst(q1, col, 8, 5); if real and is_instance_valid(en): G.hit(en, m * (1 + (.6 if T.size() == 1 else 0.0)), elm, {"stun": .3, "sk": 1}))
		"tornado": _tornado(position + f * 1.5, f * 5.0, A.t, A.r, m, real, col)
		"cut": band_cut(e.o, 3.2, real)
		"recall": var a := position; var b: Vector3 = e.o; fx.run(.22, func(t, _d): if real: position = a.lerp(b, minf(1, t / .2)); vy = 0, func(): fx.ring(b, 3, Color("#ffe0a0")); G.me.heal(G.me.mhp * .18); fx.ball(b, 2.5, Color("#ffe0a0")); dmg.call(b, 3.5, 1.4, {"kb": 5.0}))
		"sling":
			var a := position; var b := _reach(f, 13)
			fx.run(.32, func(t, _d): if real: position = a.lerp(b, minf(1, t / .3)) + Vector3(0, sin(minf(1, t / .3) * PI) * 1.2, 0); vy = 0; fx.ball(me.c(), .8, col, .2), func(): fx.quake(.5); fx.ball(b, 4, col, .5); fx.burst(b, col, 24, 9); if real: position = b; band_cut(a, 1.6, true); dmg.call(b, 4.0, 2.8 * S.get("band", 1.0), {"kb": 7.0, "band": 1}))
		"bind": for en in G.foes(e.o.lerp(position, .5), 9): fx.beam(c(), en.c(), Color("#ffe0a0"), .1, .8); fx.ring(en.position, 1.4, Color("#ffe0a0"), 1.0, 1.0); if real: G.hit(en, 1.0 * S.get("band", 1.0), "", {"stun": 2.4, "band": 1})
		"sun": var top := g + Vector3(0, 16, 0); var sn := fx.node(Lib.mesh("common", "ball"), FX.sh("glow"), top); sn.material_override.set_shader_parameter("col", col); sn.material_override.set_shader_parameter("a", 1.6); fx.circle(g, A.r, 1.6, col); fx.run(1.6, func(t, _d): sn.scale = Vector3.ONE * minf(1, t / .9) * 6; sn.position = top.lerp(g, pow(clampf((t - .9) / .7, 0, 1), 2)), func(): sn.queue_free(); fx.ball(g, A.r * 1.2, Color("#ffd08a"), .9, 0.0); fx.ball(g, A.r, col, .7); fx.ring(g, A.r * 1.6, col, .8); fx.burst(g, col, 60, 16, .5); fx.quake(1); G.sfx("boom", g); dmg.call(g, A.r, m, {"kb": 8.0}))
		"phoenix": buff["phoenix"] = A.t; fx.ball(c(), 4, col, .8); dmg.call(position, 5, 2.0)
		"thunder": buff["thunder"] = A.t; dmg.call(position, 5, 2.0); for i in 4: fx.bolt(gy.call(position + Vector3(cos(i * 1.6), 0, sin(i * 1.6)) * 2))
		"freeze": fx.later(.7, func(): fx.ball(position, A.r, Color("#dff4ff"), 1.2); fx.ring(position, A.r, col, 1.0); G.snow(6.0); if real: for en in G.foes(position, A.r): G.hit(en, m, "frost", {"stun": A.t, "sk": 1}))
		"palace":
			for i in 26: var q: Vector3 = gy.call(g + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * A.r * sqrt(i / 26.0)); fx.later(.5 + i * .03, func(): fx.grow("env_frost", "shard", q, r.randf_range(2.5, 5.0), 1.6 - i * .03, i, Color.WHITE, Vector3(r.randf_range(-.25, .25), 0, r.randf_range(-.25, .25))))
			fx.later(.7, func(): dmg.call(g, A.r, m * .35, {"stun": 1.4})); fx.later(2.0, func(): fx.ball(g, A.r, col, .6); fx.burst(g, col, 50, 14, .4); fx.quake(.8); G.sfx("boom", g); dmg.call(g, A.r, m * .65, {"kb": 6.0}))
		"tree": var tp := position + f * 2; fx.grow("home", "herzbaum", gy.call(tp), 1.3, A.t); fx.circle(tp, A.r, A.t, col); var z := {"n": 0.0}; fx.run(A.t, func(_t, dt): z.n -= dt; if z.n <= 0: z.n = .8; fx.ring(tp, A.r, col, .7); dmg.call(tp, A.r, m); G.me.bless(tp, A.r))
		"thorns": for w in 5: fx.later(.4 + w * .3, func(): fx.quake(.3); dmg.call(g, A.r, m / 5.0, {"root": .8}); for i in 9: var q: Vector3 = gy.call(g + Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)) * A.r * .8); fx.grow("env_nebel" if i % 3 == 0 else "env_bluete", "tree2" if i % 3 == 0 else "node", q, 1.0 if i % 3 == 0 else 2.0, 1.0, i, Color("#a8e08a")))
		"storm": G.fx.quake(.4); for i in A.n_: fx.later(.4 + i * .12, func(): var T := G.foes(position, A.r); var q: Vector3 = T[r.randi() % T.size()].position if T.size() else gy.call(position + Vector3(r.randf_range(-8, 8), 0, r.randf_range(-8, 8))); fx.bolt(q); G.sfx("zap", q); dmg.call(q, 2.4, m, {"stun": .3}))
func _wave(p: Vector3, f: Vector3, w: float, v: float, col: Color, mult: float, real: bool) -> void:
	var G := Game.I; var m := FX.sh("slash"); m.set_shader_parameter("col", col); m.set_shader_parameter("t", .66); var n := G.fx.node(G.fx.arc_mesh(75, .55), m, p); n.rotation.y = atan2(f.x, f.z); var hit := {}; var e_ := el
	G.fx.run(.85, func(t, dt): n.position += f * v * dt; n.scale = Vector3.ONE * w * (.7 + t); m.set_shader_parameter("a", 1.6 * (1 - t / .85)); if real: _wavehit(n.position, w * (.7 + t), hit, mult, e_); if fmod(t, .05) < dt: G.fx.burst(n.position - Vector3(0, .6, 0), col, 3, 3, .25, -2), func(): n.queue_free())
func _wavehit(q: Vector3, w: float, hit: Dictionary, mult: float, e_: String) -> void:
	for e in Game.I.enemies.values(): if not e.dead and not hit.has(e.id) and Vector2(e.position.x - q.x, e.position.z - q.z).length() < w + e.rad: hit[e.id] = 1; Game.I.hit(e, mult, e_, {"kb": 3.0, "sk": 1})
func _tornado(p: Vector3, v: Vector3, t_: float, r: float, m: float, real: bool, col: Color) -> void:
	var G := Game.I; var s := {"p": p, "n": 0.0}; var e_ := el
	G.fx.run(t_, func(t, dt): s.p += v * dt; var g: float = G.world.ground(s.p); if g > -500: s.p.y = g; s.n -= dt; if s.n <= 0: s.n = .14; s.k = s.get("k", 0) + 1; (G.hit_all(G.foes(s.p, r), m, e_, {"pull": s.p, "sk": 1}) if real and s.k % 3 == 0 else null); for i in 4: G.fx.slash(s.p + Vector3(0, .3 + i * .8, 0), t * 9 + i, r * (.35 + .25 * i), 150, col, randf_range(-.15, .15), false, .3))
func band_cut(o: Vector3, m: float, real: bool) -> void:
	var G := Game.I; var a := c(); var b := o + Vector3(0, 1, 0); G.fx.beam(a, b, Color("#fff0c0"), .5, .4); G.fx.beam(a, b, elc(), .9, .3); G.band_flash = 1.0; for i in 8: G.fx.burst(a.lerp(b, i / 7.0), Color("#ffe0a0"), 4, 4)
	if real: for e in G.enemies.values(): if not e.dead and _seg(e.position, a, b) < 1.3 + e.rad: G.hit(e, m * S.get("band", 1.0), el, {"kb": 3.0, "band": 1})
static func _seg(p: Vector3, a: Vector3, b: Vector3) -> float: var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z)); return q.distance_to(Vector2(p.x, p.z))

# ---------------------------------------------------------------- life
func hurt(dm: float, from: Vector3, kb := 4.0, raw := false) -> void:
	if not local or st in ["down", "boat", "ride"]: return
	var G := Game.I
	if inv > 0 and not raw:
		if st == "dash" and not ("perfect" in buff): buff["perfect"] = 3.0 if not (G.tal("sturm", 4)) else 5.0; G.fx.ball(c(), 1.6, Color("#dff0ff"), .5); G.fx.number(c(), "Perfekt!", Color("#bfe8ff"), 1.1); G.sfx("perfect", position); ult = minf(100, ult + 8); G.slowmo()
		return
	if not raw:
		dm *= S.get("def", 1.0); if shield > 0: var a := minf(shield, dm); shield -= a; dm -= a
		if "thorn" in buff or S.get("thorns", 0) > 0: for e in G.foes(position, 3.5).slice(0, 2): G.hit(e, .5 + S.get("thorns", 0), "wurzel")
		if S.get("set_dorn", 0) >= 4 and randf() < .4: G.fx.ball(position, 4, Color("#9ae06a")); for e in G.foes(position, 4): G.hit(e, .8, "wurzel")
	hp -= dm; inv = .5; G.hud_hurt(); G.fx.number(c(), str(int(dm)), Color("#ff7a7a"), .9); G.fx.quake(.25); G.sfx("hurt", position); hero.fx("flash", Color(1, .4, .4, .6)); G.fx.later(.09, func(): hero.fx("flash", Color(1, 1, 1, 0))); fight = 5
	if kb > 0: var v := position - from; v.y = 0; pushv = v.normalized() * kb
	if hp <= 0 and el == "glut" and S.get("six", false) and Time.get_ticks_msec() > phx: phx = Time.get_ticks_msec() + 90000; revive(.5); G.fx.ball(c(), 4, Color("#ff9a4a"), .8); G.ui.toast("Wiedergeburt!"); return
	if hp <= 0: hp = 0; st = "down"; stt = 0; rev = 0; vel = Vector3.ZERO; hero.play("down", 1, .15, true); G.sfx("down", position); G.ui.toast("Du bist am Boden – " + ("dein Partner kann dich aufheben" if G.coop() else "Lumi hilft dir")); G.send_state(true); return
	if dm > mhp * .12 and st != "dash" and "phoenix" not in buff: st = "hurt"; stt = .28; ct = .28; hero.play("hurt", 1.2, .04, true); hero.face(2, .5)
func heal(v: float) -> void:
	if not local or st == "down" or hp >= mhp: return
	hp = minf(mhp, hp + v); if v > mhp * .015: Game.I.fx.number(c(), "+" + str(int(v)), Color("#8affa0"), .8)
func bless(p: Vector3, r: float) -> void:
	if position.distance_to(p) < r:
		if st == "down": revive(.6)
		else: heal(mhp * .07)
func _reach(f: Vector3, d: float) -> Vector3:
	var w := Game.I.world; var b := position + f * d
	while d > 0 and w.ground(b) < -500: d -= 1.0; b = position + f * d
	return Vector3(b.x, maxf(w.ground(b), position.y - 12), b.z)
func revive(k: float) -> void: st = "free"; hp = mhp * k; inv = 2.0; rev = 0; var G := Game.I; G.fx.ring(position, 4, Color("#ffe0a0"), .8); G.fx.ball(c(), 2, Color("#ffe0a0"), .7); G.sfx("revive", position); G.spirit_used(); hero.play("cheer", 1.4, .1, true); ct = .7; G.send_state(true)

# ---------------------------------------------------------------- flying boat
func board() -> void: st = "boat"; bs = {"v": 0.0, "roll": 0.0}; hero.play("idle"); hero.draw(false); fight = 0; vel = Vector3.ZERO; Game.I.sfx("boat", position); Game.I.send_state(true)
func _boat(dt: float) -> void:
	var on := st == "boat"
	if on and not is_instance_valid(boat): boat = Lib.model("boats", boat_t); add_child(boat); boat.position.y = -.25; boat.scale = Vector3.ONE * .01; hero.position = Vector3(0, -.18, -1.2)
	if not on and is_instance_valid(boat): boat.queue_free(); boat = null; hero.position = Vector3.ZERO; hero.rotation = Vector3.ZERO
	if on: boat.scale = boat.scale.lerp(Vector3.ONE, 1 - exp(-9 * dt)); var tr: float = wrapf(nyaw - yaw, -.6, .6) if not local else bs.roll; boat.rotation.z = lerpf(boat.rotation.z, tr, 1 - exp(-4 * dt)); hero.rotation.z = boat.rotation.z; boat.position.y = -.25 + .12 * sin(Time.get_ticks_msec() * .0018); hero.position.y = boat.position.y + .07; trail_t -= dt; if trail_t < 0 and (bs.v > 6 or not local): trail_t = .05; var b := global_basis; for sg in [-1, 1]: Game.I.fx.ball(position + b * Vector3(sg * 2.0, .4, -1.4), .28, elc(), .7, 0.0, .8)
func _sail(dt: float, I) -> void:
	var G := Game.I; var th: float = clampf(-I.move.y, -.4, 1); var tv := 19.0 * th * (1.75 if I.down("sprint") or I.down("dash") else 1.0) * G.boat_speed(); bs.v = lerpf(bs.v, tv, 1 - exp(-1.3 * dt)); yaw -= I.move.x * dt * 1.35; bs.roll = lerpf(bs.roll, I.move.x * .38, 1 - exp(-3 * dt)); var lift := (1.0 if I.down("jump") else 0.0) - (1.0 if I.down("down") else 0.0); var want := position.y + lift * 9 * dt
	position += fwd() * bs.v * dt; var near_i := G.world.nearest(position)
	if near_i:
		var o := position - near_i.position; var l := Vector2(o.x, o.z); var e := near_i.edge(l.angle()); if l.length() < e + 55 and lift == 0: want = lerpf(position.y, near_i.position.y + 3.0, 1 - exp(-.9 * dt))
		if l.length() < e + 2.6 and position.y < near_i.position.y + 13 and position.y > near_i.position.y - 24: var n := l.normalized() * (e + 2.6); position.x = near_i.position.x + n.x; position.z = near_i.position.z + n.y; bs.v *= exp(-3 * dt)
	position.y = clampf(want, -14, 60); hero.play("idle"); if I.hit("use"): G.leave_boat(self)
	if Vector2(position.x, position.z).length() > 1050: yaw = lerp_angle(yaw, atan2(-position.x, -position.z), dt)
