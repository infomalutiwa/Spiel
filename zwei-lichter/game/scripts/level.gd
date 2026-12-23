class_name Level extends Node
# island quests. The host runs them; `st` is the shared state both clients draw from.
var st := {}; var lit := {}; var objs: Array = []; var ids: Array = []; var isl: Island; var wild := {}; var tb := 0.0; var beams := {}; var carry: Array = [null, null]; var tch := 0.0; var pushT := 0.0
func G() -> Game: return Game.I
func active() -> bool: return not st.is_empty() and not st.get("end", false)
func pos(l: Vector2) -> Vector3: return isl.position + Vector3(l.x, isl.h(l.x, l.y), l.y)
func inside(s: Island, m := 0.0) -> bool: 
	for p in G().players: if p.st not in ["boat", "ride"] and Vector2(p.position.x - s.position.x, p.position.z - s.position.z).length() < s.R + m and absf(p.position.y - s.position.y) < 45: return true
	return false

func start(s: Island, tier: int) -> void:
	var ty := s.ltype; var ru := []; var g := G()
	if tier > 0:
		if s.ltype != "boss": ty = ["laternen", "jagd", "scherben", "wacht", "band", "ansturm", "seelen"].pick_random()
		var k := D.RULE.keys(); k.shuffle(); ru = k.slice(0, 1 + tier / 2 if tier < 5 else 3)
	var n: int = {"laternen": 3, "jagd": 3, "scherben": 7, "wacht": 1, "band": 4, "ansturm": 1, "seelen": 5, "boss": 1}[ty]; var on := []; on.resize(n); on.fill(0)
	st = {"id": s.id, "lv": s.level + tier * 5, "type": ty, "tier": tier, "rules": ru, "on": on, "p": 0, "n": n, "end": false, "go": ty not in ["wacht", "boss"], "t": 150.0, "hp": 100.0, "wave": 0, "txt": ""}; ids.clear(); isl = s; push()
	match ty:
		"laternen": _pack(s.spots[1], 3); _pack(s.spots[5], 3)
		"jagd": for i in 3: _elite(s.spots[i * 2]); _pack(s.spots[i * 2], 2)
		"scherben": for i in [0, 2, 4, 6]: _pack(s.spots[i], 2 + int(i == 2))
		"band": _pack(s.spots[1], 3); _pack(s.spots[4], 2)
		"ansturm": st.wave = 1; for i in 4: _pack(s.spots[i], 3)
		"seelen": for i in [0, 2, 4]: _pack(s.spots[i], 2)
	if ty == "ansturm": st.n = ids.size() * 2
	push(); if ru.size(): g.event({"t": "say", "m": "Regeln: " + ", ".join(ru.map(func(r): return D.RULE[r][0]))})
func push() -> void: G().event({"t": "lv", "s": st.duplicate(true)})
func _sp(o := {}) -> void: ids.append(G().spawn(o))
func _pack(l: Vector2, n: int, near := 3.0) -> void:
	var P: Array = D.POOL[isl.biome]; var a := randi() % P.size()
	for i in n:
		var sp: String = P[randi() % P.size()] if i % 3 == 2 or st.lv > 12 else P[a]; var q := l + Vector2.from_angle(i * TAU / n + randf()) * near; q = q.limit_length(isl.R * .85)
		if D.EN[sp][2] > 125 and i > 1: sp = P[a] if D.EN[P[a]][2] < 125 else "nebling"
		var o := {"sp": sp, "th": D.TH[isl.biome], "lv": st.lv, "p": pos(q)}; if randf() < (.04 + .003 * st.lv + (.25 if "elite" in st.rules else 0.0)): o.aff = _aff(1)
		if "herz" in st.rules: o.hpk = 1.4
		_sp(o)
func _aff(n: int) -> Array: var k := D.AFFIX.keys(); k.shuffle(); return k.slice(0, n)
func _elite(l: Vector2) -> void: var P: Array = D.POOL[isl.biome]; _sp({"sp": P[randi() % P.size()], "th": D.TH[isl.biome], "lv": st.lv, "p": pos(l), "aff": _aff(2 if st.lv < 20 else 3)})
func alive() -> int:
	var n := 0; for i in ids: if G().enemies.has(i): n += 1
	return n

func tick(dt: float) -> void:
	var g := G(); if not g.playing: return
	_draw(dt); _chests(); if not g.is_host(): return
	# choose level by where the players are
	if st.is_empty():
		for p in g.players:
			var s := g.world.at(p.position)
			if not s or p.st in ["boat", "ride"] or p.air: continue
			if s.kind == "level" and s.built and not lit.has(str(s.level)): start(s, 0); break
			if s.kind == "islet" and s.built and not wild.has(s.id): _wild(s)
		return
	if not is_instance_valid(isl) or isl.id != st.id: isl = g.world.islands[st.id]
	if not inside(isl, 35.0) and g.players.all(func(p): return p.st != "down"): reset(); return
	if st.end: return
	if "blitz" in st.rules: tb -= dt; if tb <= 0: tb = 1.5; var p: Player = g.players.pick_random(); g.cast_haz({"k": "circle", "p": p.position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), "r": 2.0, "w": 1.1, "dmg": 9.0 * (1 + .1 * st.lv), "bolt": 1})
	var ch := false
	match st.type:
		"laternen": 
			for i in 3: if st.on[i] == 1 and alive() == 0: st.on[i] = 2; st.p += 1; ch = true; _tone(isl.spots[i * 2])
		"scherben": 
			for i in 7: if not st.on[i]: for p in g.players: if not st.on[i] and p.near(pos(isl.spots[i]), 1.5, 3): st.on[i] = 1; st.p += 1; ch = true; _tone(isl.spots[i]); if st.p in [3, 6]: _pack(isl.spots[(i + 1) % 7], 3); 
		"wacht": 
			if st.go:
				var n := 0; for e in g.enemies.values(): if not e.dead and Vector2(e.position.x - isl.position.x, e.position.z - isl.position.z).length() < 4.5 + e.rad: n += 1
				if n: st.hp -= n * 1.1 * dt; 
				tch -= dt; if tch <= 0: tch = .5; ch = true
				if st.hp <= 0: g.event({"t": "say", "m": "Das Licht ist erloschen … neuer Versuch!"}); _fail(); return
				if alive() == 0: 
					if st.wave >= 3: st.p = 1
					else: st.wave += 1; ch = true; g.event({"t": "say", "m": "Welle %d von 3" % st.wave}); (_elite(isl.spots[0]) if st.wave == 3 else null); for i in 2 + int(st.wave > 1): _pack(Vector2.from_angle(randf() * TAU) * isl.R * .62, 2 + st.wave)
		"band": 
			var o := g.partner_or_spirit(); var a := g.me.position; var b := o.global_position; var ok := a.distance_to(b) < 30 and g.me.st not in ["down", "boat", "ride"]
			for i in 4:
				if st.on[i] >= 1.0: continue
				if ok and Player._seg(pos(isl.spots[i]), a, b) < 1.4 and a.distance_to(b) > 3.0:
					st.on[i] = minf(1.0, st.on[i] + dt / 1.6); tch -= dt; if tch <= 0: tch = .15; ch = true
				elif st.on[i] > 0: st.on[i] = maxf(0.0, st.on[i] - dt * .3)
				if st.on[i] >= 1.0: st.p += 1; ch = true; _tone(isl.spots[i]); _pack(isl.spots[(i + 2) % 7], 2 + int(st.lv > 10))
		"ansturm": 
			st.t -= dt; tch -= dt; if tch <= 0: tch = .5; ch = true
			if st.wave == 1 and alive() < 5: st.wave = 2; for i in 4: _pack(isl.spots[i + 2], 3)
			if st.t <= 0: g.event({"t": "say", "m": "Die Zeit ist um … gleich nochmal!"}); _fail(); return
			if st.wave == 2 and alive() == 0: st.p = st.n
		"seelen":
			for i in 5:
				if st.on[i] == 0:
					for q in g.players: if carry[q.pid] == null and q.st == "free" and q.near(pos(isl.spots[i]), 1.5, 3): carry[q.pid] = i; st.on[i] = 1 + q.pid; ch = true; _pack(isl.spots[i], 2, 5.0); g.sfx("heart", q.position); break
				elif st.on[i] < 3:
					var p: Player = g.player_by(st.on[i] - 1)
					if p.st == "down": st.on[i] = 0; carry[p.pid] = null; ch = true
					elif Vector2(p.position.x - isl.position.x, p.position.z - isl.position.z).length() < 3.0: st.on[i] = 3; carry[p.pid] = null; st.p += 1; ch = true; _tone(Vector2.ZERO)
	if st.p >= st.n: _finish(); return
	if ch: push()
func _tone(l: Vector2) -> void: G().event({"t": "tone", "p": pos(l)})
func _fail() -> void: _wipe_mobs(); st = {}; carry = [null, null]; push(); var g := G(); g.wipe_all()
func _wipe_mobs() -> void: G().event({"t": "clr"})
# a boss stays wounded after you fall, so every try counts
var wound := {}
func reset() -> void:
	var b = G().bossE
	if st.get("type", "") == "boss" and is_instance_valid(b) and not b.dead: wound["%d-%d" % [st.id, st.tier]] = minf(1.0, b.hp / b.mhp + .1)
	_wipe_mobs(); ids.clear(); st = {}; carry = [null, null]; push()
func _wild(s: Island) -> void:
	wild[s.id] = 1; if s.level < 0: return
	st = {"id": s.id, "lv": maxi(0, s.level - 1), "type": "wild", "rules": [], "on": [], "p": 0, "n": 1, "end": true, "tier": 0}; isl = s; ids.clear(); _pack(Vector2.ZERO, 3); push()
func on_kill(k: Dictionary) -> void:
	if not active(): return
	if st.type == "jagd" and k.el: st.p = mini(3, st.p + 1); push()
	elif st.type == "ansturm": st.p = mini(st.n - 1, st.p + 1)
	elif st.type == "boss" and k.b: st.p = 1
func _finish() -> void: st.end = true; var g := G(); g.event({"t": "done", "id": st.id, "tier": st.tier, "lv": st.lv, "type": st.type}); push(); for e in g.enemies.values(): if not e.dead: g.kill(e, null)

# interaction points
func near_use(p: Vector3) -> Dictionary:
	var g := G(); var h := g.world.here; if not h or h.kind != "level" or not h.built: return {}
	var c := h.position + Vector3(0, h.h(0, 0), 0); var o := {}
	if st.get("id", -1) == h.id and active():
		if st.type == "laternen": for i in 3: if st.on[i] == 0 and not 1 in st.on and p.distance_to(pos(h.spots[i * 2])) < 3.0: o = {"n": "Laterne entzünden", "i": i}
		if st.type == "wacht" and not st.go and p.distance_to(c) < 3.6: o = {"n": "Lichtwacht beginnen", "i": 0}
		if st.type == "boss" and not st.go and p.distance_to(c) < 5.0: o = {"n": "Wächter rufen", "i": 0}
	elif lit.has(str(h.level)) and p.distance_to(c) < 3.6: o = {"n": "Nebelflut Stufe %d" % lit[str(h.level)], "i": -1, "id": h.id}
	if o.is_empty(): return o
	return {"n": o.n, "f": func(): use(o, 0) if g.is_host() else g.tx({"t": "use", "o": o})}
func use(o: Dictionary, _who: int) -> void:
	var g := G()
	if o.i == -1: var s: Island = g.world.islands[o.id]; _wipe_mobs(); start(s, lit.get(str(s.level), 1)); return
	if not active() or st.go and st.type != "laternen": return
	match st.type:
		"laternen":
			if st.on[o.i] == 0 and not 1 in st.on: st.on[o.i] = 1; for i in ids.duplicate(): if g.enemies.has(i) and g.enemies[i].position.distance_to(pos(isl.spots[o.i * 2])) > 25: ids.erase(i)
			_pack(isl.spots[o.i * 2], 4 + mini(3, st.lv / 12), 6.0); if st.lv > 8 and o.i == 2: _elite(isl.spots[o.i * 2] * .7)
		"wacht": st.go = true
		"boss": st.go = true; var b: Array = D.BOSS[isl.biome]; var dr: bool = st.tier > 0 and st.tier % 2 == 1 and isl.biome != 9; _sp({"sp": b[0] if not dr else "drache", "th": D.TH[isl.biome], "lv": st.lv, "boss": true, "hp0": wound.get("%d-%d" % [st.id, st.tier], 1.0), "title": b[1] if not dr else "Drache " + D.WTHEME[isl.biome], "p": pos(Vector2(0, -9)), "xa": _bossmoves(isl.biome)}); g.event({"t": "say", "m": "Der Wächter ist noch verletzt!" if wound.has("%d-%d" % [st.id, st.tier]) else "Der Wächter erwacht!"}); wound.erase("%d-%d" % [st.id, st.tier])
	push()
func _bossmoves(b: int) -> Array:
	var A := [[["petals", "attack2", 16, .8, .8, 6, {"n": 14, "v": 9}], ["roots", "special", 18, .9, 1.0, 7, {"n": 8, "r": 1.8}]], [["ring", "special", 14, .9, 1.1, 7, {"r": 14}], ["rain", "special", 18, .8, .9, 6, {"n": 9, "r": 1.7}]], [["mortar", "special", 20, .9, 1.0, 6, {"n": 7, "r": 2.2, "pool": 4}], ["pillars", "attack2", 16, .8, 1.2, 6, {"n": 8}]], [["rain", "special", 18, .8, .9, 5, {"n": 12, "r": 1.7}], ["spiral", "attack2", 16, .8, .6, 7, {"n": 30, "v": 6}]], [["ink", "special", 18, .7, .8, 6, {"n": 5, "r": 2.6}], ["spinn", "attack2", 7, .6, .7, 6, {"r": 3.0, "t": 2.4, "mv": 6}]], [["tornado", "special", 18, .8, .7, 6, {"t": 5}], ["divebomb", "attack2", 16, .8, 1.5, 6, {"r": 3.4}]], [["bolts", "special", 20, .9, 1.2, 4, {"n": 8, "r": 2.0}], ["gust", "attack2", 12, .8, .6, 8, {"r": 12, "a": 45}]], [["mines", "special", 14, .6, 1.3, 7, {"n": 7, "r": 2.4}], ["burst", "attack2", 18, .6, .6, 5, {"n": 14, "v": 16}], ["blinkall", "attack1", 16, .5, 1.2, 8, {"r": 3.4}]], [["gravity", "special", 16, .9, .4, 9, {"r": 7, "t": 3}], ["beam", "attack2", 20, 1.0, .5, 6, {"len": 20, "t": 2.2}], ["rain", "special", 20, .8, .9, 6, {"n": 12, "r": 1.8}]], []]
	return A[b]
func done(e: Dictionary) -> void:                       # both clients
	var g := G(); var s: Island = g.world.islands[e.id]; var c := s.position + Vector3(0, s.h(0, 0), 0); g.sfx("light"); g.fx.quake(.8); g.fx.beam(c, c + Vector3(0, 60, 0), Color("#fff0c0"), 1.6, 3.0); g.fx.ring(c, 20, Color("#ffe8b0"), 1.6)
	if s.mat: g.fx.run(5.0, func(t, _d): s.mat.set_shader_parameter("wave", Vector3(0, 0, t * 16.0)), func(): s.mat.set_shader_parameter("wave", Vector3(0, 0, -1)))
	var first: bool = not lit.has(str(s.level)); lit[str(s.level)] = maxi(lit.get(str(s.level), 0), e.tier + 1); g.last_reg = ""; var bossy: bool = s.ltype == "boss"
	g.gain_xp(60.0 * (1 + .25 * e.lv) * (2.0 if bossy else 1.0)); g.me.heal(g.me.mhp); g.pots = g.max_pots(); for i in 14: g.pick("staub", c + Vector3(0, 2, 0), 4 + int(e.lv * 1.2)); g.pick("e%d" % s.biome, c + Vector3(0, 2, 0), 1) if i % 4 == 0 else null
	for i in 2 + int(bossy) + mini(2, e.tier / 2): g.fx.later(.6 + i * .3, func(): g.pick_item(g.roll(e.lv + 1, .5 + .1 * e.tier, D.TH[s.biome]), c + Vector3(0, 2, 0)))
	g.ui.big("Insel erleuchtet" if first else "Nebelflut %d geschafft" % e.tier, "%d von 50 Inseln leuchten" % lit.size() if first else "Stufe %d ist jetzt offen" % (e.tier + 1)); g.me.hero.play("cheer", 1, .15, true); g.me.ct = 1.6; g.me.hero.face(1, 3)
	for i in (3 if bossy else 1) if first else int(bossy): g.pick("stern", c + Vector3(0, 2, 0), 1)
	g.pick("kern", c + Vector3(0, 2, 0), (4 if bossy else 1) + e.tier / 2)
	if bossy: for k in ["0", "1"]: _unlock("outfits", D.TH[s.biome] + k, "Neue Helden und Outfits")
	if bossy: _unlock("boats", D.TH[s.biome], "Neues Boot: " + D.BIOME[s.biome].n)
	if s.biome == 9 and bossy and first: g.fx.later(4.0, func(): g.ui.big("Der Nebel lichtet sich", "Ihr zwei habt den Himmel gerettet. Die Nebelflut wartet noch auf euch."))
	g.save()
func _unlock(k: String, v: String, t: String) -> void: var g := G(); if v not in g.sv[k]: g.sv[k].append(v); g.ui.toast(t)

# ---------------------------------------------------------------- shared visuals
func sync(s: Dictionary) -> void:
	var re: bool = s.get("id", -1) != st.get("id", -2) or s.get("type", "") != st.get("type", "x") or s.get("tier", 0) != st.get("tier", -1) or objs.is_empty(); if not G().is_host() or s.is_empty(): st = s
	if s.is_empty(): clear(); return
	isl = G().world.islands[s.id]; if re: _build()
func clear() -> void: 
	for o in objs: if is_instance_valid(o.n): o.n.queue_free()
	objs.clear(); if is_instance_valid(isl): isl.extra.clear()
func _build() -> void:
	clear(); var g := G(); if st.is_empty() or st.type == "wild": return
	var put := func(f: String, m: String, l: Vector2, s: float, k: String, i: int, col := 0.0): var n := Lib.model(f, m); add_child(n); n.position = pos(l); n.scale = Vector3.ONE * s; objs.append({"n": n, "k": k, "i": i, "l": l, "y": n.position.y}); if col > 0: isl.extra.append(Vector3(l.x, l.y, col))
	var e = "env_" + D.TH[isl.biome]; put.call(e, "lantern", Vector2.ZERO, 1.9, "center", 0, .6)
	match st.type:
		"laternen": for i in 3: put.call(e, "lantern", isl.spots[i * 2], 1.35, "lamp", i, .5); put.call(e, "flame", isl.spots[i * 2], 1.35, "flame", i)
		"scherben": for i in 7: put.call(e, "shard", isl.spots[i], .9, "shard", i)
		"band": for i in 4: put.call(e, "pillar", isl.spots[i], .8, "pil", i, .7); put.call(e, "shard", isl.spots[i], .8, "crys", i)
		"seelen": for i in 5: put.call("common", "spirit", isl.spots[i], 1.3, "soul", i)
func _draw(dt: float) -> void:
	var g := G(); var t := Time.get_ticks_msec() * .001
	for o in objs:
		if not is_instance_valid(o.n): continue
		var i: int = o.i; var n: Node3D = o.n; if st.is_empty() or st.on.size() <= i: continue
		if o.k == "center" and st.type == "boss":
			var dn: bool = st.go and not st.end; n.position.y = move_toward(n.position.y, o.y - (9.0 if dn else 0.0), dt * 6); isl.extra.clear()
			if not dn: isl.extra.append(Vector3(0, 0, .6))
		match o.k:
			"center": Lib.param(n, "tint", Color(1.25, 1.2, 1.0) if st.end or st.type in ["wacht", "seelen"] else Color(.55, .55, .7)); if st.type == "wacht" and st.go and randf() < dt * 2: g.fx.ring(n.position, 4.5, Color("#ffe0a0"), .8)
			"flame": n.visible = st.on[i] == 2 or (st.on[i] == 1 and fmod(t, .4) < .2)
			"shard": n.visible = not st.on[i]; n.position.y = o.y + .9 + .15 * sin(t * 2 + i); n.rotation.y = t * 1.5 + i
			"crys": n.position.y = o.y + 1.6 + .1 * sin(t * 2 + i); n.rotation.y = t * (1 + 6 * st.on[i]); Lib.param(n, "aura", Color(1, .9, .5, st.on[i])); n.scale = Vector3.ONE * (.7 + .4 * st.on[i])
			"soul": var s: int = int(st.on[i]); n.visible = s < 3; var p: Vector3 = pos(o.l) + Vector3(0, 1.1 + .15 * sin(t * 2 + i), 0) if s == 0 else g.player_by(s - 1).position + Vector3(0, 2.5, 0); n.position = n.position.lerp(p, 1 - exp(-10 * dt)); n.rotation.y = t + i
	# pillars of light over dark islands guide the way
	for s in g.world.islands:
		if s.kind != "level": continue
		if not beams.has(s.id):
			var m := FX.sh("glow"); m.set_shader_parameter("col", D.bio(s.biome, "acc").lerp(Color.WHITE, .3)); m.set_shader_parameter("a", .32); var c := CylinderMesh.new(); c.top_radius = 1.2; c.bottom_radius = 2.4; c.height = 170; c.radial_segments = 10; c.rings = 1; c.cap_top = false; c.cap_bottom = false
			var n := MeshInstance3D.new(); n.mesh = c; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.position = s.position + Vector3(0, 86, 0); beams[s.id] = n
		beams[s.id].visible = not lit.has(str(s.level)) and s != g.world.here
func _chests() -> void: var h := G().world.here; if h and h.built: for c in h.chests: if not c.open and G().sv.chests.has("%d_%d" % [h.id, c.i]): _flip(h, c)
func _flip(h: Island, c: Dictionary) -> void: c.open = true; if is_instance_valid(c.node): c.node.mesh = Lib.mesh("env_" + D.TH[h.biome], "chestopen")
func open_chest(id: int, i: int, _mine: bool) -> void:
	var g := G(); var h: Island = g.world.islands[id]; var k := "%d_%d" % [id, i]; if g.sv.chests.has(k): return
	g.sv.chests[k] = 1; var p := h.position; for c in h.chests: if c.i == i: _flip(h, c); p = pos2(h, c.p)
	g.sfx("chest", p); g.fx.burst(p + Vector3(0, .6, 0), Color("#ffe08a"), 26, 6); for j in 8: g.pick("staub", p + Vector3(0, .6, 0), 4 + h.level)
	for j in 3: g.pick(["holz", "stein", "e%d" % h.biome][j], p + Vector3(0, .6, 0), 3)
	g.pick_item(g.roll(h.level + 1, .35, D.TH[h.biome]), p + Vector3(0, .6, 0))
func pos2(h: Island, l: Vector2) -> Vector3: return h.position + Vector3(l.x, h.h(l.x, l.y), l.y)
# text for the quest line
func quest() -> Array:
	var g := G(); if not active(): return []
	var L: Array = D.LEVEL[st.type]; var s := "%d / %d" % [int(st.p), int(st.n)]
	match st.type:
		"wacht": s = "Geh zur großen Laterne" if not st.go else "Welle %d / 3   Licht %d %%" % [st.wave, int(st.hp)]
		"ansturm": s += "   %d:%02d" % [int(st.t) / 60, int(st.t) % 60]
		"boss": s = "Geh in die Mitte und ruf ihn" if not st.go else "Besiegt ihn!"
		"band": s += "" if g.coop() else "   Lumi steht in der Mitte: Kristall zwischen euch bringen"
	return [L[0], L[1], s]
# next goal for the compass
func goals() -> Array:
	var R := []; if not active() or not is_instance_valid(isl): return R
	match st.type:
		"laternen": for i in 3: if st.on[i] < 2: R.append(pos(isl.spots[i * 2]))
		"scherben": for i in 7: if not st.on[i]: R.append(pos(isl.spots[i]))
		"band": for i in 4: if st.on[i] < 1: R.append(pos(isl.spots[i]))
		"seelen": 
			for i in 5: if st.on[i] == 0: R.append(pos(isl.spots[i]))
			if carry[Game.I.me.pid] != null or (Game.I.me.pid + 1) in st.on: R = [isl.position + Vector3(0, isl.h(0, 0), 0)]
		"jagd", "ansturm": for e in Game.I.enemies.values(): if e.elite or st.type == "ansturm": R.append(e.position)
		_: R.append(isl.position + Vector3(0, isl.h(0, 0), 0))
	return R
