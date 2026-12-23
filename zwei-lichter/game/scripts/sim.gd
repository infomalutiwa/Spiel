extends Node
# headless self-check: sim=attacks|casts|weapons|levels|affix from=.. to=..
var g: Game; var out: Array = []
func w(t: float) -> void: await get_tree().create_timer(t, true, false, false).timeout
func _ready() -> void:
	g = Game.I; g.sv.opt.vol = 0.0; g.sv.opt.mus = 0.0; g.ui.begin(); await w(.3)
	match g.test.sim:
		"attacks": await attacks()
		"casts": await casts()
		"weapons": await weapons()
		"rise": await rise()
		"levels": await levels()
		"coop": await coop()
	print("SIM done"); get_tree().quit()
func arena(id := 1) -> Island:
	var s := g.world.islands[id]; if s.level >= 0: g.lvl.lit[str(s.level)] = 1
	g.me.position = s.position + Vector3(2, s.h(2, 2) + .2, 2); g.me.safe = g.me.position; while not s.built or g.world._busy: await w(.1)
	return s
func rise() -> void:                                    # growth: every hero, all stages, all stars, every tab
	await arena(1); var s: Dictionary = g.sv; var ok := 0; g.ui.begin()
	for k in Rise.HEROES: Rise.wear(s, k); g.push_profile(); ok += int(g.me.S.dmg > 0 and g.me.hero.parts.has("outfit") and g.me.hero.parts.has("hair")); await w(.05)
	print("SIM heroes ok ", ok); Rise.wear(s, "kaya"); s.asc = 0; s.lvl = 40; g.push_profile(); print("SIM base dmg %.1f hp %d" % [g.me.S.dmg, g.me.mhp])
	s.mats = {"staub": 0, "kern": 0}; print("SIM blocked ", not Rise.ready(s, g.homeb.pay_ok)); for k in ["staub", "kern", "stern"] + range(10).map(func(i): return "e%d" % i): s.mats[k] = 99999
	for i in 8: g.ui._ascend(); await w(.1)
	print("SIM asc ", s.asc, " kern used ", 99999 - s.mats.kern, " dmg %.1f hp %d" % [g.me.S.dmg, g.me.mhp])
	for el in D.EL:
		s.el = el; s.star[el] = 6; for k in ["skill", "ult", "band"]: s.sl[Rise.skey(el, k)] = 10
		g.push_profile(); g.me.st = "free"; g.me.hp = g.me.mhp * .5; g.me.shield = 0; var h0 := g.me.hp; g.me.cast("skill"); await w(1.2); var r := [g.me.shield > 0, g.me.hp > h0]; g.me.st = "free"; g.me.ult = 100; g.me.cast("ult"); await w(1.5); g.me.st = "free"; g.me.inv = 0; g.me.shield = 0; g.me.hurt(1e6, g.me.position, 0, true); print("SIM %s dmg %.1f skill x%.2f lvl %d shield/heal %s drache %s after death %s" % [el, g.me.S.dmg, g.me.adef("skill").m, Rise.level(s, "skill"), r, "drache" in g.me.buff, g.me.st]); g.me.revive(1.0)
	for k in ["hero", "rise", "gear", "skill", "tal", "look", "pet", "opt"]: g.ui.tab = k; g.ui.open("char"); await w(.1)
	for k in Rise.HEROES: g.ui.tab = "hero"; g.ui.hsel = k; g.ui.refresh(); await w(.05)
func attacks() -> void:
	var s: Island = await arena(5); var L := D.EN.keys(); g.sv.lvl = 30; g.calc()
	for sp in L.slice(int(g.test.get("from", "0")), int(g.test.get("to", "99"))):
		for i in D.EN[sp][8].size():
			g.me.hp = 1e7; g.me.position = s.position + Vector3(2, s.h(2, 2), 2); g.me.inv = 0; g.me.root_ = 0; g.me.vel = Vector3.ZERO; g.me.pushv = Vector3.ZERO
			var a: Array = D.EN[sp][8][i]; var ds: float = minf(a[2] * .6, 6.0) + D.EN[sp][5]; g.spawn({"sp": sp, "th": D.TH[(L.find(sp) + i) % 10], "lv": 2, "p": g.me.position + Vector3(0, 0, -ds)}); await w(.9)
			var e: Enemy = g.enemies.values()[-1] if g.enemies.size() else null; if not e: out.append("%s nospawn" % sp); continue
			e.aggro = true; e.gcd = 99; e.st = "idle"; for j in e.cds.size(): e.cds[j] = 99.0
			e.tgt = g.me; e.yaw = atan2(g.me.position.x - e.position.x, g.me.position.z - e.position.z); var h0 := g.me.hp; e._start(i); e.gcd = 99; await w(a[3] + 3.0 + (float(a[6].get("t", 0)) if a[0] in ["gravity", "tornado", "beam"] else 0.0)); var d := h0 - g.me.hp
			if d <= 0 and a[4] > 0: out.append("%s/%s" % [sp, a[0]])
			g.clear_enemies(); g.me.st = "free"
	print("SIM attacks without a hit on a standing target: ", out)
func dummies(n := 4, d := 4.0) -> void:
	g.clear_enemies(); for i in n: g.spawn({"sp": "golem", "th": "bluete", "lv": 40, "p": g.me.position + Vector3((i - n / 2.0) * 1.2, 0, d)})
	await w(.8); for e in g.enemies.values(): e.stun = 999; e.st = "idle"
func total() -> float:
	var h := 0.0; for e in g.enemies.values(): h += e.hp
	return h
func casts() -> void:
	var s: Island = await arena(5); g.sv.lvl = 20; g.calc(); var R := {}
	for el in D.EL:
		for k in ["skill", "ult"]:
			for i in (D.SKILL if k == "skill" else D.ULTI)[el].size():
				g.sv.el = el; g.me.el = el; g.sv[k][el] = i; g.me.position = s.position + Vector3(0, s.h(0, -4), -4); g.me.yaw = 0.0; g.me.st = "free"; await dummies(); var h := total(); g.me.cd.skill = 0; g.me.ult = 100; g.me.cast(k); await w(7.0); R["%s %s" % [el, g.me.adef(k).n]] = snappedf((h - total()) / g.me.S.dmg, .1); g.me.buff.clear()
	for i in 4: g.sv.band = i; g.me.position = s.position + Vector3(0, s.h(0, -4), -4); g.me.yaw = 0.0; g.me.st = "free"; await dummies(); g.me.fight = 5; await w(1.2); var h := total(); g.me.cast("band"); await w(1.2); R["Band " + D.BAND[i].n] = snappedf((h - total()) / g.me.S.dmg, .1)
	print("SIM damage per ability (in weapon hits): ", R)
func weapons() -> void:
	var s: Island = await arena(5); g.sv.el = "glut"; var R := {}
	for t in D.WEAPON:
		g.sv.weapons[0] = {"type": t, "th": D.TH[D.WEAPON.keys().find(t)], "r": 0, "lv": 0, "pk": []}; g.push_profile(); g.me.position = s.position + Vector3(0, s.h(0, -2), -2); g.me.yaw = 0.0; g.me.st = "free"; await dummies(1, 2.6); var h := total(); g.inp.td.attack = true; await w(8.0); g.inp.td.erase("attack"); await w(.5); R[t] = snappedf((h - total()) / g.me.S.dmg / 8.0, .01)
	print("SIM weapon hits per second (single target): ", R)
func levels() -> void:
	for id in range(int(g.test.get("from", "1")), int(g.test.get("to", "4"))):
		var s := g.world.islands[id]; g.sv.lvl = 3 + s.level; g.sv.weapons[0].lv = 2 + s.level; g.sv.weapons[0].r = 1; g.push_profile(); g.me.hp = g.me.mhp; g.pots = 9
		var p := s.position + Vector3(s.dock.x, 0, s.dock.y) * s.R * .7; p.y = g.world.ground(p) + .3; g.me.position = p; g.me.safe = p; g.me.st = "free"; g.me.air = false; var bot: Node = load("res://scripts/demo.gd").new(); bot.k = "none"; add_child(bot); var t := 0.0; var falls := 0; var dn := 0; var was := false; var stuck := false; var lp := Vector3.ZERO; var side := 0.0
		while t < float(g.test.get("max", "260")) and not g.lvl.lit.has(str(s.level)):
			bot.k = "sim"; bot.t = t; bot._bot(g); if g.lvl.st.get("type", "") == "boss" and not g.lvl.st.go: g.lvl.use({"i": 0}, 0)
			if g.lvl.st.get("type", "") == "band" and g.enemies.is_empty() and g.lvl.goals().size(): var q: Vector3 = g.lvl.goals()[0]; var c := s.position; var o := (q - c); o.y = 0; q += o.normalized() * 1.7; var m := q - g.me.position; m.y = 0; g.inp.tmove = Vector2(m.x, m.z).normalized().rotated(g.cam_yaw) if m.length() > .4 else Vector2.ZERO
			if fmod(t, 1.0) < .042: stuck = lp.distance_to(g.me.position) < .7 and g.inp.tmove.length() > .5; lp = g.me.position; side = randf_range(-1.5, 1.5)
			if stuck: g.inp.td.jump = fmod(t, .5) < .1; g.inp.tmove = g.inp.tmove.rotated(side)
			if g.test.has("v") and fmod(t, 10.0) < .05: print("SIM  ", int(t), " ", g.lvl.st.get("type"), " go ", g.lvl.st.get("go"), " hp ", g.lvl.st.get("hp"), " w ", g.lvl.st.get("wave"), " en ", g.enemies.size(), " ds ", int(g.me.position.distance_to(s.position)), " pr ", g.ui.hud.promptT, " ", g.me.st, g.me.air, g.lvl.goals(), g.inp.tmove, g.me.vel, " here ", g.world.here.id if g.world.here else -1, " ct ", g.me.ct, g.me.emote, " root ", g.me.root_, g.homeb.active, g.ui.scr, " dy ", g.world.ground(g.me.position + g.me.vel * .05) - g.me.position.y)
			if g.me.st == "down" and not was: dn += 1
			was = g.me.st == "down"; t += get_process_delta_time(); await get_tree().process_frame
		print("SIM level %d %s %s %s in %ds downs %d st %s enemies %d" % [s.level + 1, D.TH[s.biome], s.ltype, "OK" if g.lvl.lit.has(str(s.level)) else "OPEN", int(t), dn, str(g.lvl.st.get("p", "")) + "/" + str(g.lvl.st.get("n", "")), g.enemies.size()] + (" " + str(g.enemies.values().map(func(e): return [e.sp, e.st, int(e.position.distance_to(g.me.position)), int(e.position.y - g.me.position.y), int(100 * e.hp / e.mhp)])) + str(g.me.st) + str(g.lvl.st.get("on", [])) if not g.lvl.lit.has(str(s.level)) else "")); g.inp.td.clear(); g.inp.tmove = Vector2.ZERO; bot.queue_free(); g.lvl.reset(); g.lvl.lit[str(s.level)] = 1

# two processes talk through the real server: sim=coop r=host|guest f=/path/to/codefile isl=..
func coop() -> void:
	var host: bool = g.test.r == "host"; var f: String = g.test.f; var S: Array = []
	g.net.state.connect(func(x): S.append(x))
	if host:
		g.net.start("host"); while g.net.code == "": await w(.1)
		var o := FileAccess.open(f, FileAccess.WRITE); o.store_string(g.net.code); o.close()
	else:
		while not FileAccess.file_exists(f): await w(.1)
		await w(.3); g.net.start("guest", FileAccess.get_file_as_string(f))
	var t0 := Time.get_ticks_msec(); while not g.net.peer and Time.get_ticks_msec() - t0 < 8000: await w(.1)
	print("SIM %s peer %s states %s" % [g.test.r, g.net.peer, S]); await w(1.0)
	g.sv.lvl = 12; g.sv.weapons[0].lv = 9; g.push_profile(); await arena(int(g.test.get("isl", "1"))); g.lvl.lit.erase(str(int(g.test.get("isl", "1")) - 1)); await w(1.0)
	var id := g.world.islands[int(g.test.get("isl", "1"))].level; var bot: Node = load("res://scripts/demo.gd").new(); bot.k = "none"; add_child(bot); var t := 0.0; var nx := 0.0; var maxd := 0.0; var downed := false
	while t < float(g.test.get("max", "50")) and not g.lvl.lit.has(str(id)):
		bot.k = "sim"; bot.t = t; bot._bot(g); g.inp.td.potion = false
		if g.lvl.st.get("type", "") == "boss" and not g.lvl.st.go and host: g.lvl.use({"i": 0}, 0)
		if not host and t > 8 and not downed: downed = true; g.me.inv = 0; g.me.hurt(99999.0, g.me.position); print("SIM guest downed st ", g.me.st)
		if host and g.other and g.other.st == "down": var m: Vector3 = g.other.position - g.me.position; m.y = 0; g.inp.td.attack = false; g.inp.tmove = Vector2(m.x, m.z).normalized().rotated(g.cam_yaw) if m.length() > 1.0 else Vector2.ZERO
		if t >= nx:
			nx += 5.0; var hs := 0.0; for e in g.enemies.values(): hs += maxf(0, e.hp)
			print("SIM %s t%d type %s en %d hp %d me %s mate %s d %.1f st %s/%s kills %s" % [g.test.r, int(t), g.lvl.st.get("type", "-"), g.enemies.size(), int(hs), g.me.st, g.other.st if g.other else "-", g.me.position.distance_to(g.other.position) if g.other else -1.0, str(g.lvl.st.get("p", "")), str(g.lvl.st.get("n", "")), str(g.sv.kills)])
		t += get_process_delta_time(); await get_tree().process_frame
	print("SIM %s END lit %s t %d weapons %d mats %s states %s" % [g.test.r, g.lvl.lit.has(str(id)), int(t), g.sv.weapons.size(), str(g.sv.mats), S]); await w(3.0)
