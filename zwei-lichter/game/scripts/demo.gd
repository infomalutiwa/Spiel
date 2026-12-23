extends Node
# automated scenes for screenshots and checks: demo=<scene> out=<png> t=<seconds>
var t := 0.0; var done := false; var k := ""; var step := 0
func _ready() -> void:
	if k == "none": return
	var g := Game.I; k = g.test.demo; g.sv.name = "Mila"; g.sv.opt.vol = 0.0; g.sv.opt.mus = 0.0
	if k == "title": return
	if g.test.has("hero"): Rise.wear(g.sv, g.test.hero)
	g.sv.asc = int(g.test.get("asc", "0")); g.sv.lvl = int(g.test.get("lvl", "8")); g.sv.weapons[0] = {"type": g.test.get("w", "schwert"), "th": g.test.get("th", "bluete"), "r": 2, "lv": int(g.test.get("lv", "6")), "pk": [["crit", 8], ["blade", 60]]}; if not g.test.has("hero"): g.sv.el = g.test.get("el", "glut"); g.sv.look.merge({"theme": g.test.get("fit", "bluete"), "hair": int(g.test.get("hair", "2"))}, true)
	g.ui.begin(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; g.me.hp = g.me.mhp; g.world.tday = float(g.test.get("day", ".4"))
	if k == "home": return
	if k in ["hero", "rise", "char", "map", "forge", "look", "skill", "tal", "pet", "opt"]:
		for i in 22: g.give(g.roll(randi() % 12, .8))
		g.sv.mats = {"holz": 90, "stein": 80, "staub": 2400, "e0": 20, "e1": 9, "e3": 5, "e2": 14, "kern": 9, "stern": 7, "e4": 15}; g.sv.asc = int(g.test.get("asc", "1")); g.sv.sl = {"glut_skill": 4, "band": 2}; g.sv.star = {"glut": 3}; g.sv.lvl = maxi(g.sv.lvl, 10); g.sv.pts = 3; g.sv.kills = {"nebling": 12, "wolf": 3, "yeti": 2}; g.sv.pets = ["nebling:bluete", "wolf:frost"]
		if k in ["hero", "rise", "skill", "tal", "pet", "opt"]: g.ui.tab = k; g.ui.open("char")
		else: g.ui.open(k)
		return
	if k == "build": g.sv.mats = {"holz": 900, "stein": 900, "staub": 9000, "e0": 20, "e4": 20, "e3": 20, "e8": 20}; g.homeb.items = [{"k": "schmiede", "x": 12.0, "z": -5.0, "r": -1.0}, {"k": "muehle", "x": -14.0, "z": 6.0, "r": .8}, {"k": "feld", "x": 9.0, "z": 9.0, "r": .2}, {"k": "brunnen", "x": -5.0, "z": 9.0, "r": 0.0}]; g.homeb.drawn = false; g.homeb.sel = "alchemie"; return
	var id := int(g.test.get("isl", "1")); var s := g.world.islands[id]; g.me.position = s.position + Vector3(3, s.h(3, 6) + .5, 6); g.me.safe = g.me.position
	if g.test.has("lit"): g.lvl.lit[str(s.level)] = 1
	if k == "boat": g.me.position = s.position + Vector3(s.R + 30, 8, 20); g.me.yaw = -2.0; g.cam_yaw = -2.0 + PI + .5; g.me.board(); g.me.bs.v = 14.0
func _process(dt: float) -> void:
	var g := Game.I; t += dt / maxf(Engine.time_scale, .01); if done or k in ["none", "sim"]: return
	if k == "build" and step == 0 and t > 1.0: step = 1; g.homeb.toggle()
	if k == "fight" or k == "boss" or k == "auto": _bot(g)
	if t > float(g.test.get("t", "4")): 
		done = true; if g.test.has("stat"): print("ST ", Performance.get_monitor(Performance.TIME_FPS), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " enemies ", g.enemies.size(), " lit ", g.lvl.lit, " st ", g.lvl.st.get("type", ""), " p ", g.lvl.st.get("p", 0), " lvl ", g.sv.lvl, " hp ", g.me.hp, " kills ", g.sv.kills)
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(g.test.get("out", "/tmp/o.png")); get_tree().quit()
func _bot(g: Game) -> void:       # simple player that fights and follows the quest
	var me := g.me; if me.st == "down": return
	if k == "boss" and step == 0 and g.lvl.st.get("type", "") == "boss" and t > 1.5: step = 1; g.lvl.use({"i": 0}, 0)
	if k == "fight" and step == 0 and t > 1.2: step = 1; for i in int(g.test.get("n", "3")): var L: Array = D.POOL[g.world.here.biome]; var sp: String = g.test.get("sp", ""); g.spawn({"sp": sp if sp != "" else L[i % L.size()], "th": D.TH[g.world.here.biome], "lv": 3, "p": me.position + Vector3(cos(i * 2.0), 0, sin(i * 2.0)) * 5, "aff": ["flink"] if g.test.has("elite") and i == 0 else [], "boss": g.test.has("big"), "title": "Test"})
	var e := g.aim(me.position, me.yaw, 40); var to := Vector3.ZERO; g.inp.td.clear()
	if e:
		to = e.position - me.position; if to.length() < e.rad + 2.2: to = Vector3.ZERO; g.inp.td.attack = fmod(t, .3) < .15
	elif g.lvl.goals().size(): to = g.lvl.goals()[0] - me.position; g.inp.td.use = fmod(t, .6) < .2; to = Vector3.ZERO if Vector2(to.x, to.z).length() < 1.8 and g.lvl.st.type in ["laternen", "wacht", "boss"] else to
	to.y = 0; var v := Vector2(to.x, to.z).normalized().rotated(g.cam_yaw) if to.length() > .5 else Vector2.ZERO; g.inp.tmove = v
	if e and to.length() > 3: g.inp.td.attack = D.WEAPON[me.wtype].has("r") and fmod(t, .3) < .15
	g.inp.td.skill = e != null and me.cd.skill <= 0; g.inp.td.ult = e != null and me.ult >= 100; g.inp.td.band = e != null and me.cd.band <= 0 and fmod(t, 5) < 1
	g.inp.td.dash = g.haz_.any(func(h): return h.k == "circle" and h.w - h.tt < .25 and me.near(h.p, h.r)) and randf() < .4
	g.cam_yaw = lerp_angle(g.cam_yaw, me.yaw + PI + .35, .02)
	if g.me.hp < g.me.mhp * .4: g.inp.td.potion = true
