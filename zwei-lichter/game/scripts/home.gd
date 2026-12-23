class_name Home extends Node3D
# building at home: list of placed things, shared with the partner
var items: Array = []; var active := false; var sel := ""; var cur := Vector3.ZERO; var rot := 0.0; var ghost: Node3D; var nodes: Array = []; var drawn := false; var okp := false; var harvest := {}; var wheel: Node3D; var gh := ""
const BASE := [{"k": "haus1", "x": -8.0, "z": -9.0, "r": .7}, {"k": "herzbaum", "x": 0.0, "z": 0.0, "r": 0.0}, {"k": "bank", "x": 4.5, "z": 1.5, "r": -1.9}, {"k": "laterne", "x": 3.0, "z": 6.0, "r": 0.0}]
func isl() -> Island: return Game.I.world.home
func has(k: String) -> bool: return count(k) > 0
func count(k: String) -> int:
	var n := 0; for i in items: if i.k == k: n += 1
	return n
func rad(k: String) -> float: return D.BUILD[k][2] if D.BUILD.has(k) else {"haus1": 2.9, "herzbaum": 1.2}.get(k, .5)
func sync(b: Array) -> void: items = b.duplicate(true); drawn = false; if Game.I.me.S.size(): Game.I.calc()
func all() -> Array:
	var L := []; for b in BASE: if b.k != "haus1" or not (has("haus2") or has("haus3")): L.append(b)
	return L + items
func _draw_all() -> void:
	drawn = true; for n in nodes: n.queue_free()
	nodes.clear(); wheel = null; var I := isl(); I.extra.clear()
	var dk := I.dock.normalized(); var st := Lib.model("home", "steg", false); add_child(st); nodes.append(st); var e := I.edge(dk.angle()); st.position = I.position + Vector3(dk.x * (e - .5), I.h(dk.x * (e - 3), dk.y * (e - 3)) - .1, dk.y * (e - .5)); st.rotation.y = atan2(dk.x, dk.y)
	for it in all():
		var n := _mk(it.k); if not n: continue
		add_child(n); nodes.append(n); n.position = I.position + Vector3(it.x, I.h(it.x, it.z) - .05, it.z); n.rotation.y = it.r; I.extra.append(Vector3(it.x, it.z, rad(it.k) * .82 if it.k not in ["feld", "beet", "bruecke", "schaukel"] else 0.0))
		if it.k == "muehle": wheel = Lib.model("home", "muehlrad", false); n.add_child(wheel)
func _mk(k: String) -> Node3D: 
	var f := "home"; var m := k; if k == "bruecke": f = "env_bluete"; m = "arch"
	return Lib.model(f, m) if m in Lib.names(f) else null
func _process(dt: float) -> void:
	var G := Game.I; if not G.playing: return
	if not drawn and isl().built: _draw_all()
	if wheel: wheel.rotation.z += dt * .7
	if active:
		if G.world.here != isl() or G.me.st in ["boat", "ride", "down"]: toggle(); return
		var p := G.me.position + Vector3(sin(G.cam_yaw + PI), 0, cos(G.cam_yaw + PI)) * (2.6 + rad(sel)); p.x = snappedf(p.x, .25); p.z = snappedf(p.z, .25); var l := Vector2(p.x, p.z); p.y = isl().h(p.x, p.z); cur = p if p.y > -100 else cur
		if gh != sel: 
			if ghost: ghost.queue_free()
			ghost = _mk(sel); gh = sel; if ghost: add_child(ghost)
		okp = p.y > -100 and l.length() < isl().edge(l.angle()) - rad(sel) * .6 and pay_ok(D.BUILD[sel][1]) and not (D.BUILD[sel][4] and has(sel))
		for it in all(): if Vector2(it.x, it.z).distance_to(l) < (rad(it.k) + rad(sel)) * .85 and not (sel in ["haus2", "haus3"] and it.k in ["haus1", "haus2"]): okp = false
		if ghost: ghost.position = isl().position + cur; ghost.rotation.y = rot; Lib.param(ghost, "tint", Color(.8, 1.2, .8) if okp else Color(1.4, .5, .5))
		if G.inp.hit("skill"): rot += PI / 8
		if G.inp.hit("use") or G.inp.hit("attack"): place()
		if G.inp.hit("ult"): remove()
func toggle() -> void:
	var G := Game.I; if not active and G.world.here != isl(): G.ui.toast("Bauen geht nur zuhause"); return
	active = not active; if sel == "": sel = "schmiede"
	if not active and ghost: ghost.queue_free(); ghost = null; gh = ""
	G.ui.build_bar(active)
func pay_ok(c: Dictionary) -> bool:
	for k in c: if Game.I.sv.mats.get(k, 0) < c[k]: return false
	return true
func pay(c: Dictionary) -> bool:
	if not pay_ok(c): return false
	for k in c: Game.I.sv.mats[k] -= c[k]
	return true
func _push() -> void: Game.I.event({"t": "build", "b": items}); Game.I.save(); Game.I.ui.refresh()
func place() -> void:
	var G := Game.I
	if D.BUILD[sel][4] and has(sel): G.ui.toast("Davon braucht ihr nur eins"); return
	if not pay_ok(D.BUILD[sel][1]): G.ui.toast("Dafür fehlt noch Material"); G.sfx("no"); return
	if not okp: G.ui.toast("Hier ist kein Platz"); G.sfx("no"); return
	pay(D.BUILD[sel][1]); if sel in ["haus2", "haus3"]: items = items.filter(func(i): return i.k not in ["haus2", "haus3"])
	items.append({"k": sel, "x": cur.x, "z": cur.z, "r": rot}); G.sfx("build"); G.fx.burst(isl().position + cur + Vector3(0, .5, 0), Color("#ffe8b0"), 24, 5); G.fx.ring(isl().position + cur, rad(sel) + 1, Color("#ffe8b0")); _push()
func remove() -> void:
	var G := Game.I; for it in items: if Vector2(it.x, it.z).distance_to(Vector2(cur.x, cur.z)) < rad(it.k) + .5: 
		for k in D.BUILD[it.k][1]: G.gain(k, int(D.BUILD[it.k][1][k] / 2))
		items.erase(it); G.sfx("chop"); _push(); return
	G.ui.toast("Stell das Bauteil über ein Gebäude, um es abzureißen")
func near_use(p: Vector3) -> Dictionary:
	var G := Game.I; var b := {}; var bd := 99.0; var q := p - isl().position
	for i in all().size(): var it: Dictionary = all()[i]; var d := Vector2(it.x - q.x, it.z - q.z).length() - rad(it.k); if d < 1.5 and d < bd: var u := _u(it, i); if not u.is_empty(): b = u; bd = d
	return b
func _u(it: Dictionary, i: int) -> Dictionary:
	var G := Game.I; var now := int(Time.get_unix_time_from_system())
	match it.k:
		"schmiede": return {"n": "Schmieden", "f": func(): G.ui.open("forge")}
		"haus1", "haus2", "haus3": return {"n": "Kleiderschrank", "f": func(): G.ui.open("look")}
		"bank", "schaukel": return {"n": "Hinsetzen", "f": func(): _sit(it)}
		"feuer": return {"n": "Ans Feuer setzen", "f": func(): G.me.st = "sit"; G.me.hero.play("sit"); G.me.heal(G.me.mhp)}
		"feld", "muehle": 
			var t: int = G.sv.get("harv", {}).get(str(i), 0); var w := 180 if it.k == "feld" else 60; if now - t > w: return {"n": "Ernten" if it.k == "feld" else "Lichtstaub holen", "f": func(): _harv(it, i, now - t, now)}
		"brunnen": return {"n": "Trinken", "f": func(): G.me.heal(G.me.mhp); G.pots = G.max_pots(); G.sfx("heal")}
		"fernrohr": return {"n": "In die Ferne schauen", "f": func(): G.ui.open("map")}
	return {}
func _sit(it: Dictionary) -> void:
	var G := Game.I; var s := -.45; if G.coop() and G.other.st == "sit": s = .45
	var f := Vector3(sin(it.r), 0, cos(it.r)); G.me.position = isl().position + Vector3(it.x, isl().h(it.x, it.z) + .1, it.z) + f.cross(Vector3.UP) * s + f * .12; G.me.yaw = it.r; G.me.st = "sit"; G.me.vel = Vector3.ZERO; G.me.hero.play("sit"); G.send_state()
	if G.coop() and G.other.st == "sit": G.event({"t": "heart", "p": G.me.position + Vector3(0, 1.2, 0)})
func _harv(it: Dictionary, i: int, dt: int, now: int) -> void:
	var G := Game.I; if not G.sv.has("harv"): G.sv.harv = {}
	G.sv.harv[str(i)] = now; var p := isl().position + Vector3(it.x, isl().h(it.x, it.z) + 1, it.z); G.me.hero.play("pick", 1.3, .1, true); G.me.ct = .6
	if it.k == "feld":
		for j in 4: G.pick("e%d" % (randi() % 3), p, 1)
	else: for j in 8: G.pick("staub", p, int(clampf(dt / 60.0, 1, 480) * (1 + .1 * G.sv.lvl) / 4) + 1)
	if it.k == "feld": G.me.heal(G.me.mhp); G.pots = G.max_pots()
