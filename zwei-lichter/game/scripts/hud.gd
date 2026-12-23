class_name Hud extends Control
# everything on the playfield is drawn here in one go
const INK := Color("#2f3650"); const CREAM := Color("#fbf5e9"); const GOLD := Color("#f2c063")
var fB: Font = load("res://assets/font/fredoka.woff2"); var fN: Font = load("res://assets/font/nunito.woff2")
var btn := {}; var hurtA := 0.0; var gains: Array = []; var promptT := ""; var joy := Vector2.INF; var joyv := Vector2.ZERO; var bhp := 1.0; var hpv := 1.0; var ohp := 1.0
func G() -> Game: return Game.I
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(PRESET_FULL_RECT)
func _process(dt: float) -> void:
	visible = G().playing and not G().ui.blocking(); hurtA = maxf(0, hurtA - dt * 1.6); for g in gains.duplicate(): g[2] -= dt; if g[2] <= 0: gains.erase(g)
	hpv = lerpf(hpv, G().me.hp / G().me.mhp, 1 - exp(-8 * dt)); if G().coop(): ohp = lerpf(ohp, G().other.hp / maxf(1, G().other.mhp), 1 - exp(-8 * dt))
	if visible: _lay(); queue_redraw()
func _lay() -> void:
	var s := size; btn.clear(); var t: bool = G().ui.touch; var b := homeb()
	btn.bag = [Vector2(s.x - 44, 44), 25]; btn.map = [Vector2(s.x - 104, 44), 25]; btn.build = [Vector2(s.x - 164, 44), 25]
	if G().me.st in ["boat", "ride"]:
		if t: btn.use = [Vector2(s.x - 100, s.y - 110), 52]; btn.jump = [Vector2(s.x - 210, s.y - 150), 38]; btn.down = [Vector2(s.x - 210, s.y - 62), 38]; btn.sprint = [Vector2(s.x - 100, s.y - 226), 38]
		return
	if b: 
		if t: btn.use = [Vector2(s.x - 90, s.y - 210), 48]; btn.skill = [Vector2(s.x - 190, s.y - 200), 36]; btn.ult = [Vector2(s.x - 90, s.y - 310), 36]
		return
	if t:
		btn.attack = [Vector2(s.x - 106, s.y - 104), 60]; btn.jump = [Vector2(s.x - 58, s.y - 218), 38]; btn.dash = [Vector2(s.x - 220, s.y - 62), 40]; btn.skill = [Vector2(s.x - 218, s.y - 162), 42]; btn.ult = [Vector2(s.x - 150, s.y - 244), 42]; btn.band = [Vector2(s.x - 316, s.y - 112), 38]; btn.potion = [Vector2(s.x - 52, s.y - 306), 30]
		if promptT != "": btn.use = [Vector2(s.x - 330, s.y - 220), 42]
	else: btn.ult = [Vector2(s.x - 70, s.y - 74), 44]; btn.skill = [Vector2(s.x - 168, s.y - 66), 36]; btn.band = [Vector2(s.x - 252, s.y - 64), 34]; btn.dash = [Vector2(s.x - 330, s.y - 62), 30]; btn.potion = [Vector2(s.x - 402, s.y - 60), 28]
func homeb() -> bool: return G().homeb.active
func box(r: Rect2, c: Color, rad := 10.0, line := Color.TRANSPARENT) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(int(rad)); s.anti_aliasing = true; if line.a > 0: s.border_color = line; s.set_border_width_all(2)
	draw_style_box(s, r)
func txt(p: Vector2, s: String, sz := 18, c := Color.WHITE, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, f: Font = null, ol := 5) -> void:
	if f == null: f = fN
	if al == HORIZONTAL_ALIGNMENT_CENTER and w < 0: w = 1200; p.x -= 600
	if al == HORIZONTAL_ALIGNMENT_RIGHT and w < 0: w = 600; p.x -= 600
	if ol: draw_string_outline(f, p, s, al, w, sz, ol, Color(INK, .75 * c.a))
	draw_string(f, p, s, al, w, sz, c)
func bar(r: Rect2, k: float, c: Color, shield := 0.0) -> void:
	box(r, Color(INK, .62), r.size.y / 2); k = clampf(k, 0, 1); if k > .01: box(Rect2(r.position + Vector2(2, 2), Vector2(maxf(r.size.y - 4, (r.size.x - 4) * k), r.size.y - 4)), c, r.size.y / 2)
	if shield > .01: box(Rect2(r.position + Vector2(2, 2), Vector2(maxf(r.size.y - 4, (r.size.x - 4) * minf(1, shield)), (r.size.y - 4) * .4)), Color("#ffe9a8", .9), 3)
func _draw() -> void:
	var g := G(); var me := g.me; var s := size; var tch: bool = g.ui.touch
	if hurtA > 0 or me.hp < me.mhp * .28: var a := maxf(hurtA * .5, (.18 + .08 * sin(Time.get_ticks_msec() * .006)) if me.hp < me.mhp * .28 else 0.0); for i in 8: draw_rect(Rect2(Vector2.ONE * i * 7, s - Vector2.ONE * i * 14), Color(1, .25, .3, a * (1 - i / 8.0)), false, 7.5)
	_markers()
	# own bars
	var L := Vector2(22, 20); draw_circle(L + Vector2(24, 24), 25, Color(INK, .7)); draw_circle(L + Vector2(24, 24), 22, Color(D.ELC[me.el])); icon(me.el, L + Vector2(24, 24), 13, Color.WHITE)
	txt(L + Vector2(58, 17), me.pname, 19, Color.WHITE, 0, -1, fB); txt(L + Vector2(58 + fB.get_string_size(me.pname, 0, -1, 19).x + 10, 16), "St. %d" % g.sv.lvl, 14, GOLD)
	bar(Rect2(L + Vector2(58, 24), Vector2(230, 17)), hpv, Color("#7ee081") if hpv > .3 else Color("#ff6a6a"), me.shield / me.mhp); txt(L + Vector2(173, 38), "%d / %d" % [int(me.hp), int(me.mhp)], 13, Color.WHITE, 1, -1, null, 3)
	draw_rect(Rect2(L + Vector2(66, 44), Vector2(214, 3)), Color(INK, .5)); draw_rect(Rect2(L + Vector2(66, 44), Vector2(214 * clampf(g.sv.xp / g.xpn(), 0, 1), 3)), GOLD)
	if me.stam < 99: draw_arc(s / 2 + Vector2(60, 0), 17, -PI / 2, -PI / 2 + TAU * me.stam / 100, 28, Color("#ffe27a") if me.stam > 25 else Color("#ff7a5a"), 5, true)
	if g.coop(): var o := g.other; var P := L + Vector2(12, 62); draw_circle(P + Vector2(12, 12), 14, Color(D.ELC[o.el])); icon(o.el, P + Vector2(12, 12), 8, Color.WHITE); txt(P + Vector2(34, 9), o.pname, 14, Color.WHITE, 0, -1, fB); bar(Rect2(P + Vector2(34, 13), Vector2(150, 11)), ohp, Color("#7ee081") if ohp > .3 else Color("#ff6a6a"))
	# boss
	if is_instance_valid(g.bossE):
		var e := g.bossE; bhp = lerpf(bhp, clampf(e.hp / e.mhp, 0, 1), .15); var w := minf(560, s.x * .42); var x := s.x / 2 - w / 2; txt(Vector2(s.x / 2, 44), e.title, 24, Color("#fff1d0"), 1, -1, fB, 7); bar(Rect2(x, 54, w, 16), bhp, Color("#ff5a6e")); for i in [1, 2]: draw_rect(Rect2(x + w * i / 3.0 - 1, 56, 2, 12), Color(1, 1, 1, .5))
	else: bhp = 1.0
	# quest
	var q: Array = g.lvl.quest(); if q.is_empty(): q = g.ui.tutorial()
	if q.size(): var w := maxf(250.0, maxf(fN.get_string_size(q[1], 0, -1, 16).x, fN.get_string_size(q[2], 0, -1, 16).x) + 34); w = minf(w, 400); var r := Rect2(s.x - w - 20, 84, w, 78); box(r, Color(INK, .58), 14); draw_rect(Rect2(r.position + Vector2(0, 14), Vector2(4, 50)), GOLD); txt(r.position + Vector2(17, 25), q[0], 18, GOLD, 0, -1, fB, 0); draw_string(fN, r.position + Vector2(17, 46), q[1], 0, w - 26, 15, Color.WHITE); draw_string(fN, r.position + Vector2(17, 67), q[2], 0, w - 26, 15, Color("#bfe6ff"))
	# round buttons
	for k in btn: _button(k, btn[k][0], btn[k][1], tch)
	# prompt
	if promptT != "" and not (tch and btn.has("use")): var w := fB.get_string_size(promptT, 0, -1, 20).x + 66; var r := Rect2(s.x / 2 + 70, s.y * .56, w, 40); box(r, Color(CREAM, .95), 20); box(Rect2(r.position + Vector2(6, 6), Vector2(28, 28)), INK, 9); txt(r.position + Vector2(20, 27), "E", 18, CREAM, 1, -1, fB, 0); draw_string(fB, r.position + Vector2(44, 27), promptT, 0, -1, 20, INK)
	elif promptT != "" and btn.has("use"): txt(btn.use[0] + Vector2(0, -52), promptT, 18, Color.WHITE, 1, -1, fB)
	for i in gains.size(): var a := clampf(gains[i][2], 0, 1); txt(Vector2(26, s.y - 34 - i * 25 - (190 if tch else 0)), "+%d  %s" % [gains[i][1], matn(gains[i][0])], 17, Color(1, 1, 1, a))
	if joy != Vector2.INF: draw_circle(joy, 62, Color(1, 1, 1, .16)); draw_arc(joy, 62, 0, TAU, 40, Color(1, 1, 1, .5), 2, true); draw_circle(joy + joyv * 46, 27, Color(CREAM, .85))
	elif tch: draw_arc(Vector2(140, s.y - 130), 58, 0, TAU, 40, Color(1, 1, 1, .28), 2, true)
	if me.st == "down": box(Rect2(s.x / 2 - 130, s.y * .62, 260, 14), Color(INK, .7), 7); box(Rect2(s.x / 2 - 128, s.y * .62 + 2, maxf(10, 256 * me.rev), 10), GOLD, 6)
	if me.st == "boat": txt(Vector2(s.x / 2, s.y - 26), "" if tch else "W Schub · A D lenken · Leertaste hoch · C runter · Umschalt schneller · E anlegen", 16, Color(1, 1, 1, .85), 1)
	if homeb() and not tch: txt(Vector2(s.x / 2, s.y - 150), "E bauen · Q drehen · R abreißen · B fertig", 16, Color.WHITE, 1)
static func matn(k: String) -> String: return {"holz": "Holz", "stein": "Stein", "staub": "Lichtstaub", "kern": "Lichtkern", "stern": "Sternensplitter"}.get(k, D.BIOME[int(k.substr(1))].mat if k.begins_with("e") else k)
const KEY := {"skill": "Q", "ult": "R", "band": "F", "dash": "Shift", "potion": "X", "bag": "Tab", "map": "M", "build": "B"}
func _button(k: String, p: Vector2, r: float, tch: bool) -> void:
	var g := G(); var me := g.me; var small := k in ["bag", "map", "build"]; draw_circle(p, r, Color(INK, .55 if not small else .5)); var c := Color.WHITE; var K := k
	if not homeb():
		match k:
			"skill": c = Color(D.ELC[me.el]).lerp(Color.WHITE, .25); K = me.el
			"ult": var f := me.ult / 100.0; if f >= 1: draw_circle(p, r, Color(Color(D.ELC[me.el]), .9)); draw_arc(p, r + 5 + 2 * sin(Time.get_ticks_msec() * .006), 0, TAU, 48, Color("#fff2c0"), 3, true)
			else: c = Color(1, 1, 1, .45); draw_arc(p, r - 3, -PI / 2, -PI / 2 + TAU * f, 40, Color(D.ELC[me.el]), 6, true)
			"band": c = GOLD
			"dash": for i in 2: draw_circle(p + Vector2(-7 + i * 14, r * .64), 3.5, GOLD if i < me.charges else Color(1, 1, 1, .25))
			"potion": c = Color("#8affa0") if g.pots > 0 else Color(1, 1, 1, .3); txt(p + Vector2(r * .62, r * .8), str(g.pots), 15, Color.WHITE, 1, -1, fB)
	else: K = {"use": "build", "skill": "turn", "ult": "trash"}.get(k, k)
	draw_arc(p, r, 0, TAU, 48, Color(1, 1, 1, .75), 2, true); icon(K, p, r * .5, c)
	if k in ["skill", "band"] and not homeb(): var cd: float = me.cd[k]; if cd > 0: draw_circle(p, r, Color(INK, .55)); draw_arc(p, r - 2, -PI / 2, -PI / 2 + TAU * (1 - cd / maxf(me.cdm[k], .1)), 40, Color.WHITE, 3, true); txt(p + Vector2(0, 8), "%.1f" % cd if cd < 3 else str(int(ceil(cd))), 22, Color.WHITE, 1, -1, fB)
	if not tch and KEY.has(k): var w := 24.0 if k not in ["bag", "dash"] else 40.0; box(Rect2(p + Vector2(-w / 2, r - 7), Vector2(w, 19)), CREAM, 6); txt(p + Vector2(0, r + 8), KEY[k], 13, INK, 1, -1, fB, 0)
	if k == "bag" and g.sv.pts > 0: draw_circle(p + Vector2(18, -18), 7, Color("#ff5f6e"))
func _markers() -> void:
	var g := G(); var cam := g.cam; var c := size / 2; var L := []; for q in g.lvl.goals(): L.append([q + Vector3(0, 2.4, 0), GOLD])
	if L.is_empty() and not g.lvl.active(): var n := g.ui.next_goal(); if n != Vector3.INF: L.append([n, GOLD])
	if g.coop() and g.other.position.distance_to(g.me.position) > 14: L.append([g.other.position + Vector3(0, 2.2, 0), Color(D.ELC[g.other.el])])
	for m in L:
		var d: float = g.me.position.distance_to(m[0]); if d < 4: continue
		var b := cam.is_position_behind(m[0]); var p := cam.unproject_position(m[0]) * (size / Vector2(get_viewport().get_visible_rect().size)); if b: p = c - (p - c); p.y = size.y
		var o := p - c; var mx := size / 2 - Vector2(70, 90); var k := maxf(absf(o.x) / mx.x, absf(o.y) / mx.y); if k > 1 or b: p = c + o / maxf(k, .001)
		var r := 8.0; draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 2), p + Vector2(r + 2, 0), p + Vector2(0, r + 2), p + Vector2(-r - 2, 0)]), Color(INK, .8)); draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), m[1]); if d > 9: txt(p + Vector2(0, 26), "%d m" % int(d), 14, Color.WHITE, 1)
func icon(k: String, p: Vector2, r: float, c: Color) -> void: glyph(self, k, p, r, c)
static func glyph(n: CanvasItem, k: String, p: Vector2, r: float, c: Color) -> void:
	var W := maxf(2, r * .2)
	var pl := func(a: Array, w := W):
		var v := PackedVector2Array(); for q in a: v.append(p + q * r)
		n.draw_polyline(v, c, w, true)
	var pg := func(a: Array):
		var v := PackedVector2Array(); for q in a: v.append(p + q * r)
		n.draw_colored_polygon(v, c)
	var V := func(x: float, y: float) -> Vector2: return Vector2(x, y)
	match k:
		"glut": pg.call([V.call(0, -1.1), V.call(.45, -.4), V.call(.55, -.65), V.call(.8, .1), V.call(.6, .75), V.call(0, 1.05), V.call(-.6, .75), V.call(-.8, .1), V.call(-.4, -.4)])
		"frost": for i in 3: var a := i * PI / 3 + PI / 2; var d := Vector2.from_angle(a); pl.call([d, -d]); for s in [-1, 1]: for u in [-1, 1]: pl.call([d * s * .55, d * s * .55 + d.rotated(u * .8) * s * .4], W * .75)
		"wurzel":
			var a := []; for i in 13: var t := i / 12.0; a.append(V.call(-.75 + 1.5 * t, .75 - 1.5 * t - sin(t * PI) * .62))
			for i in range(1, 12): var t := 1 - i / 12.0; a.append(V.call(-.75 + 1.5 * t + sin(t * PI) * .62, .75 - 1.5 * t))
			pg.call(a)
		"sturm": pg.call([V.call(.25, -1.1), V.call(-.65, .15), V.call(-.05, .15), V.call(-.3, 1.1), V.call(.68, -.25), V.call(.08, -.25)])
		"ult":
			var a := []; for i in 8: a.append(Vector2.from_angle(i * PI / 4 - PI / 2) * (1.15 if i % 2 == 0 else .42))
			pg.call(a)
		"band": for s in [-1, 1]: n.draw_arc(p + Vector2(s * r * .48, 0), r * .46, 0, TAU, 24, c, W, true)
		"dash": for i in 3: pl.call([V.call(-.8 + i * .55, -.6), V.call(-.3 + i * .55, 0), V.call(-.8 + i * .55, .6)])
		"sprint": for i in 2: pl.call([V.call(-.5 + i * .55, -.7), V.call(.1 + i * .55, 0), V.call(-.5 + i * .55, .7)], W * 1.3)
		"jump": pl.call([V.call(-.7, .1), V.call(0, -.7), V.call(.7, .1)], W * 1.3); pl.call([V.call(-.7, .75), V.call(0, -.05), V.call(.7, .75)], W)
		"down": pl.call([V.call(-.7, -.4), V.call(0, .4), V.call(.7, -.4)], W * 1.3)
		"attack": pl.call([V.call(-.55, .55), V.call(.95, -.95)], W * 1.5); pl.call([V.call(-.75, .1), V.call(-.1, .75)], W * 1.2); pl.call([V.call(-.5, .5), V.call(-.9, .9)], W * 1.2)
		"potion": n.draw_circle(p + Vector2(0, r * .3), r * .62, c); pl.call([V.call(0, -.2), V.call(0, -.85)], W * 2); pl.call([V.call(-.3, -.9), V.call(.3, -.9)], W)
		"use": n.draw_circle(p, r * .32, c); n.draw_arc(p, r * .8, 0, TAU, 28, c, W, true)
		"bag": pg.call([V.call(-.8, -.3), V.call(.8, -.3), V.call(.7, .9), V.call(-.7, .9)]); n.draw_arc(p + Vector2(0, -r * .3), r * .42, PI, TAU, 16, c, W, true)
		"map": pl.call([V.call(-.9, -.6), V.call(-.3, -.85), V.call(.3, -.6), V.call(.9, -.85), V.call(.9, .6), V.call(.3, .85), V.call(-.3, .6), V.call(-.9, .85), V.call(-.9, -.6)], W * .8); pl.call([V.call(-.3, -.85), V.call(-.3, .6)], W * .7); pl.call([V.call(.3, -.6), V.call(.3, .85)], W * .7)
		"build": pl.call([V.call(-.8, .9), V.call(.25, -.2)], W * 1.4); pg.call([V.call(-.25, -.7), V.call(.2, -1.0), V.call(.95, -.2), V.call(.6, .2), V.call(.3, -.1), V.call(.1, .08), V.call(-.15, -.2), V.call(.0, -.45)])
		"turn": n.draw_arc(p, r * .75, -.6, PI * 1.4, 28, c, W * 1.1, true); pg.call([V.call(.35, -.9), V.call(1.0, -.55), V.call(.4, -.15)])
		"trash": pl.call([V.call(-.7, -.7), V.call(.7, .7)], W * 1.4); pl.call([V.call(.7, -.7), V.call(-.7, .7)], W * 1.4)
