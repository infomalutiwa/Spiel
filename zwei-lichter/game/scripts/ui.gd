class_name UI extends Control
# menus, messages, touch
const INK := Hud.INK; const CREAM := Hud.CREAM; const GOLD := Hud.GOLD
var hud = Hud.new(); var touch := false; var scr := ""; var pan: Control; var toasts := VBoxContainer.new(); var big_: Control; var fB: Font; var fN: Font; var tj := -1; var tl := -1; var tbtn := {}; var title: Control; var sel_ := {"k": "w", "i": 0, "sl": -1, "b": 0, "m": 0}
var tw_: Texture2D = load("res://assets/tex/weapons.webp"); var tc_: Texture2D = load("res://assets/tex/creatures.webp"); var tb_: Texture2D = load("res://assets/tex/buildings.webp"); var bb: Control; var pv: SubViewport; var pvh: Hero; var status: Label; var codef: LineEdit; var tab := "hero"; var th_: Texture2D = load("res://assets/tex/heroes.webp"); var hsel := ""; var pvz := false; var note := ""
func G() -> Game: return Game.I
func setup() -> void:
	fB = load("res://assets/font/fredoka.woff2"); fN = load("res://assets/font/nunito.woff2"); set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; theme = _theme(); add_child(hud); hud.position = Vector2.ZERO
	toasts.set_anchors_and_offsets_preset(PRESET_CENTER_TOP); toasts.position.y = 92; toasts.alignment = BoxContainer.ALIGNMENT_BEGIN; toasts.grow_horizontal = GROW_DIRECTION_BOTH; toasts.mouse_filter = MOUSE_FILTER_IGNORE; add_child(toasts); touch = DisplayServer.is_touchscreen_available() and (OS.has_feature("web_android") or OS.has_feature("web_ios")); show_title()
static func sb(c: Color, r := 14, m := 12, line := Color.TRANSPARENT, lw := 2) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_content_margin_all(m); s.border_color = line; s.set_border_width_all(lw if line.a > 0 else 0); return s
func _theme() -> Theme:
	var t := Theme.new(); t.default_font = fN; t.default_font_size = 17; t.set_color("font_color", "Label", INK)
	for q in [["normal", Color("#ffffff")], ["hover", Color("#fff3d6")], ["pressed", GOLD], ["disabled", Color("#e6e0d6")], ["focus", Color(0, 0, 0, 0)]]: var s := sb(q[1], 12, 9, Color("#e2d6bf") if q[0] != "focus" else Color(GOLD, .9)); s.content_margin_left = 16; s.content_margin_right = 16; t.set_stylebox(q[0], "Button", s)
	for q in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: t.set_color(q, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, .4)); t.set_font("font", "Button", fB); t.set_font_size("font_size", "Button", 17)
	t.set_stylebox("normal", "LineEdit", sb(Color.WHITE, 12, 10, Color("#e2d6bf"))); t.set_stylebox("focus", "LineEdit", sb(Color.WHITE, 12, 10, GOLD)); t.set_color("font_color", "LineEdit", INK); t.set_color("font_placeholder_color", "LineEdit", Color(INK, .45)); t.set_color("caret_color", "LineEdit", INK); t.set_font_size("font_size", "LineEdit", 19)
	t.set_stylebox("scroll", "VScrollBar", sb(Color(INK, .06), 4, 3)); t.set_stylebox("grabber", "VScrollBar", sb(Color(INK, .28), 4, 3)); t.set_stylebox("grabber_highlight", "VScrollBar", sb(Color(INK, .4), 4, 3)); t.set_stylebox("grabber_pressed", "VScrollBar", sb(GOLD, 4, 3)); return t

# ---- small builders
func lab(s: String, sz := 17, c := INK, bold := false, wrap := 0.0) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", c); if bold: l.add_theme_font_override("font", fB)
	if wrap > 0: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = wrap
	l.mouse_filter = MOUSE_FILTER_IGNORE; return l
func but(s: String, f: Callable, prim := false, w := 0.0) -> Button:
	var b := Button.new(); b.text = s; b.custom_minimum_size = Vector2(w, 46); b.focus_mode = FOCUS_NONE; b.pressed.connect(func(): G().sfx("click"); f.call())
	if prim: for q in [["normal", GOLD], ["hover", Color("#ffd484")], ["pressed", Color("#e0a840")]]: var st := sb(q[1], 12, 9); st.content_margin_left = 18; st.content_margin_right = 18; b.add_theme_stylebox_override(q[0], st)
	return b
func row(L: Array, sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", sep); for n in L: h.add_child(n)
	return h
func col(L: Array, sep := 8) -> VBoxContainer:
	var h := VBoxContainer.new(); h.add_theme_constant_override("separation", sep); for n in L: h.add_child(n)
	return h
func ex(n: Control) -> Control: n.size_flags_horizontal = SIZE_EXPAND_FILL; return n
func at_(t: Texture2D, i: int, cols: int, px: int) -> AtlasTexture: var a := AtlasTexture.new(); a.atlas = t; a.region = Rect2(i % cols * px, i / cols * px, px, px); return a
func wtex(w: Dictionary) -> AtlasTexture: return at_(tw_, D.WEAPON.keys().find(w.type) * 10 + D.TH.find(w.th), 10, 96)
func ctex(sp: String) -> AtlasTexture: return at_(tc_, D.EN.keys().find(sp), 7, 128)
func btex(k: String) -> AtlasTexture: return at_(tb_, D.BUILD.keys().find(k), 7, 112)
func pic(t: Texture2D, s: float) -> TextureRect: var r := TextureRect.new(); r.texture = t; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.custom_minimum_size = Vector2(s, s); r.mouse_filter = MOUSE_FILTER_IGNORE; return r
func gl(k: String, s: float, c: Color) -> Control: var n := Control.new(); n.custom_minimum_size = Vector2(s, s); n.mouse_filter = MOUSE_FILTER_IGNORE; n.draw.connect(func(): Hud.glyph(n, k, n.size / 2, s * .36, c)); return n
func tile(inner: Control, on: bool, f: Callable, s := 74.0, line := Color.TRANSPARENT) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(s, s); b.focus_mode = FOCUS_NONE; var c := Color.WHITE if not on else Color("#fff0c8"); var l := GOLD if on else line if line.a > 0 else Color("#e2d6bf")
	for q in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(q, sb(c if q == "normal" else c.darkened(.04), 12, 4, l, 3 if on else 2))
	b.pressed.connect(func(): G().sfx("click"); f.call()); inner.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 5); b.add_child(inner); return b
func scroll(n: Control, h := 0.0) -> ScrollContainer: var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.size_flags_vertical = SIZE_EXPAND_FILL; s.size_flags_horizontal = SIZE_EXPAND_FILL; s.custom_minimum_size.y = h; n.size_flags_horizontal = SIZE_EXPAND_FILL; s.add_child(n); return s
func grid(cols: int) -> GridContainer: var g := GridContainer.new(); g.columns = cols; g.add_theme_constant_override("h_separation", 7); g.add_theme_constant_override("v_separation", 7); return g

# ---- title and co-op
func show_title() -> void:
	if title: title.queue_free()
	var s: Dictionary = G().sv; title = Control.new(); title.set_anchors_and_offsets_preset(PRESET_FULL_RECT); title.mouse_filter = MOUSE_FILTER_IGNORE; add_child(title)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", sb(Color(CREAM, .96), 24, 26)); p.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT); p.grow_vertical = GROW_DIRECTION_BOTH; p.position.x = 60; p.offset_left = 60; title.add_child(p)
	var nm := LineEdit.new(); nm.placeholder_text = "Dein Name"; nm.text = s.name; nm.max_length = 14; nm.text_changed.connect(func(t): s.name = t.strip_edges()); codef = LineEdit.new(); codef.placeholder_text = "Code"; codef.max_length = 4; codef.custom_minimum_size.x = 108; codef.text_changed.connect(func(t): var c := codef.caret_column; codef.text = t.to_upper(); codef.caret_column = c)
	status = lab("", 15, Color("#8a6a3a"), false, 330); var els := row([]); 
	for e in D.EL: els.add_child(tile(gl(e, 50, Color(D.ELC[e]).darkened(.05)), s.el == e, func(): s.el = e; G().push_profile(); show_title(), 60))
	p.add_child(col([lab("Zwei Lichter", 50, INK, true), lab("Ein Abenteuer für euch zwei über den Wolken", 17, Color(INK, .75)), nm, row([els, col([lab(D.ELN[s.el], 18, INK, true), lab({"glut": "Feuer, viel Schaden", "frost": "Eis, friert Gegner ein", "wurzel": "Ranken, heilt euch", "sturm": "Blitze, blitzschnell"}[s.el], 14, Color(INK, .75))], 0)], 12), but("Weiterspielen" if s.lit.size() or s.lvl > 1 else "Losfliegen", func(): begin(), true), row([ex(but("Raum für zwei öffnen", func(): status.text = "Verbinde …"; G().net.start("host"))), codef, but("Beitreten", func(): _join(codef.text))]), status], 11))
func _join(c: String) -> void:
	if c.length() != 4: status.text = "Der Code hat vier Zeichen."; return
	status.text = "Verbinde …"; G().net.start("guest", c)
func join_link(c: String) -> void: codef.text = c.to_upper().left(4); _join(codef.text)
func begin() -> void:
	if OS.has_feature("web"): JavaScriptBridge.eval("window.zlTitle&&zlTitle(false)")
	if title: title.queue_free(); title = null
	var g := G(); g.playing = true; g.push_profile(); g.cam_yaw = .6; g.cam_p = .3; if g.net.role != "guest": region("Zuhause", "Eure Insel")
	if g.net.role == "host": toast("Raumcode: " + g.net.code)
	if not touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func on_net(s: String) -> void:
	match s:
		"code": 
			var c := G().net.code; print("CODE ", c); note = "Raumcode: " + c
			if title: status.text = "Dein Code: %s\nSchick ihn deinem Partner. Du kannst schon loslegen." % c
			else: toast("Raumcode: " + c)
			if OS.has_feature("web"): JavaScriptBridge.eval("try{history.replaceState(0,'','?join=%s')}catch(e){}" % c) if false else null
		"join":
			if title: begin()
			G().sfx("light")
		"left": toast("Dein Partner ist gegangen")
		"fail", "closed": 
			if title: status.text = "Keine Verbindung zum Server."
			else: toast("Verbindung getrennt")
		_: if s.begins_with("err:"): (status.set_text(s.substr(4)) if title else toast(s.substr(4)))
func on_partner(on: bool) -> void: if on: toast(G().other.pname + " ist da!")

# ---- messages
func toast(m: String, ic: Texture2D = null, line := Color.TRANSPARENT) -> void:
	for c in toasts.get_children(): if c.get_meta("m", "") == m: return
	if toasts.get_child_count() > 3: toasts.get_child(0).queue_free()
	var p := PanelContainer.new(); p.set_meta("m", m); p.add_theme_stylebox_override("panel", sb(Color(INK, .82), 18, 10, line)); p.size_flags_horizontal = SIZE_SHRINK_CENTER; p.mouse_filter = MOUSE_FILTER_IGNORE; var h := row([lab(m, 17, Color.WHITE)]); if ic: h.add_child(pic(ic, 34)); h.move_child(h.get_child(1), 0)
	p.add_child(h); toasts.add_child(p); p.modulate.a = 0; var t := p.create_tween(); t.set_ignore_time_scale(); t.tween_property(p, "modulate:a", 1.0, .18); t.tween_interval(2.6); t.tween_property(p, "modulate:a", 0.0, .4); t.tween_callback(p.queue_free)
func item(it: Dictionary) -> void: toast(iname(it), wtex(it) if it.has("type") else null, Color(D.RARC[it.r]))
func iname(it: Dictionary) -> String: return "%s %s" % [D.WEAPON[it.type].n, D.WTHEME[D.TH.find(it.th)]] if it.has("type") else "%s: %s" % [D.RSLOT[it.slot], D.RSET[it.set][0]]
func reward(a: String, b: String, _c := "") -> void: big(a, b)
func big(a: String, b := "", c := Color("#fff4d8"), dur := 2.6) -> void:
	if is_instance_valid(big_): big_.queue_free()
	big_ = Control.new(); big_.set_anchors_and_offsets_preset(PRESET_FULL_RECT); big_.mouse_filter = MOUSE_FILTER_IGNORE; add_child(big_); var v := col([lab(a, 46, c, true), lab(b, 20, Color.WHITE)], 0); for l in v.get_children(): l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_constant_override("outline_size", 10); l.add_theme_color_override("font_outline_color", Color(INK, .8))
	v.set_anchors_and_offsets_preset(PRESET_CENTER_TOP); v.grow_horizontal = GROW_DIRECTION_BOTH; v.offset_top = size.y * .24; v.mouse_filter = MOUSE_FILTER_IGNORE; big_.add_child(v); big_.modulate.a = 0; var t := big_.create_tween(); t.set_ignore_time_scale(); t.tween_property(big_, "modulate:a", 1.0, .3); t.tween_interval(dur); t.tween_property(big_, "modulate:a", 0.0, .7); t.tween_callback(big_.queue_free)
func region(a: String, b: String) -> void: if not is_instance_valid(big_): big(a, b, Color("#fff4d8"), 1.8)
func ult_banner(n: String, a: String, c: Color) -> void:
	var p := Control.new(); p.set_anchors_and_offsets_preset(PRESET_FULL_RECT); p.mouse_filter = MOUSE_FILTER_IGNORE; add_child(p); var y := size.y * .66; p.draw.connect(func(): p.draw_colored_polygon(PackedVector2Array([Vector2(0, y), Vector2(size.x, y - 60), Vector2(size.x, y + 30), Vector2(0, y + 90)]), Color(c.darkened(.45), .72)); p.draw_string(fB, Vector2(70, y + 58), a, 0, -1, 54, Color.WHITE); p.draw_string(fN, Vector2(74, y + 14), n, 0, -1, 19, c.lerp(Color.WHITE, .4)))
	p.position.x = -size.x; var t := p.create_tween(); t.set_ignore_time_scale(); t.tween_property(p, "position:x", 0.0, .16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.tween_interval(.75); t.tween_property(p, "position:x", size.x, .22).set_ease(Tween.EASE_IN); t.tween_callback(p.queue_free)
func levelup() -> void: toast("Stufe %d! Ein Talentpunkt wartet" % G().sv.lvl, null, GOLD); if int(G().sv.asc) < 6 and G().sv.lvl == Rise.STAGE[G().sv.asc][0]: toast("Aufstieg „%s“ ist jetzt möglich" % Rise.STAGE[G().sv.asc][2], null, GOLD)
func gain(m: String, n: int) -> void:
	for g in hud.gains: if g[0] == m: g[1] += n; g[2] = 2.6; return
	hud.gains.append([m, n, 2.6])
func prompt(s: String) -> void: hud.promptT = s
func hurt() -> void: hud.hurtA = 1.0
func boss(_e) -> void: hud.bhp = 1.0
# first steps
func tutorial() -> Array:
	var g := G(); var h := g.world.here; var t: bool = touch
	if h and h.kind == "level" and g.lvl.lit.has(str(h.level)) and g.me.st != "boat": return ["Insel erleuchtet", "Sammelt Beute und Kisten", "Ruft das Boot am Inselrand für die nächste Insel"]
	if g.sv.lit.size() == 0 and not g.homeb.has("schmiede") and g.sv.tut == 0 and h and h.kind == "home":
		var m: Dictionary = g.sv.mats; if m.holz < 20 or m.stein < 20: return ["Willkommen zuhause", "Sammle Holz und Stein (%s)" % ("Handknopf" if t else "Taste E"), "Holz %d / 20   Stein %d / 20" % [mini(20, m.holz), mini(20, m.stein)]]
		return ["Baut eure Schmiede", "Öffne das Baumenü" + ("" if t else " mit B"), "Danach könnt ihr Waffen verbessern"]
	if g.lvl.lit.size() < 50: var n := next_isl(); return ["Bringt das Licht zurück", ("Ruf das Boot am Inselrand" if g.me.st != "boat" else "Folge der Lichtsäule"), "Nächstes Ziel: Insel %d, %s" % [n.level + 1, D.BIOME[n.biome].n]] if n else []
	return ["Nebelflut", "Fordert erleuchtete Inseln erneut heraus", "Jede Stufe wird härter und bringt mehr"]
func next_isl() -> Island:
	for i in 50: if not G().lvl.lit.has(str(i)): for s in G().world.islands: if s.kind == "level" and s.level == i: return s
	return null
func next_goal() -> Vector3: var n := next_isl(); return n.position + Vector3(0, 9, 0) if n else Vector3.INF

# ---- windows
func blocking() -> bool: return scr != "" or title != null
func over_ui() -> bool: return bb != null and get_viewport().gui_get_hovered_control() != null
func esc() -> void:
	if scr != "": close()
	elif G().homeb.active: G().homeb.toggle()
	elif G().playing: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; tab = "opt"; open("char")
func toggle(k: String) -> void:
	if title: return
	if scr == k: close()
	else: open(k)
func close() -> void:
	scr = ""; if is_instance_valid(pan): pan.queue_free()
	pan = null; pv = null; G().push_profile(); G().sfx("open"); if not touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func open(k: String) -> void:
	if k == "look": tab = "look"; k = "char"
	if scr == "": G().sfx("open")
	scr = k; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; hud.promptT = ""; refresh()
func refresh() -> void:
	if bb: _bar_fill()
	if scr == "": return
	var keep := 0; if is_instance_valid(pan): var s := pan.find_children("*", "ScrollContainer", true, false); keep = s[-1].scroll_vertical if s.size() else 0; pan.queue_free()
	pv = null; pan = Control.new(); pan.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(pan); var bg := ColorRect.new(); bg.color = Color(INK, .42); bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT); pan.add_child(bg)
	if scr == "emote": bg.color.a = .15; _emotes(); return
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", sb(CREAM, 24, 20)); p.set_anchors_and_offsets_preset(PRESET_FULL_RECT); var mx := maxf(24, (size.x - 1120) / 2); var my := maxf(18, (size.y - 660) / 2); p.offset_left = mx; p.offset_right = -mx; p.offset_top = my; p.offset_bottom = -my; pan.add_child(p)
	var body: Control; var head = {"char": {"hero": "Helden", "rise": "Aufstieg", "gear": "Ausrüstung", "skill": "Fähigkeiten", "tal": "Talente", "look": "Aussehen", "pet": "Begleiter", "opt": "Optionen"}.get(tab, ""), "map": "Karte", "forge": "Schmiede"}[scr]
	match scr:
		"char": body = {"hero": _heroes, "rise": _rise, "gear": _gear, "skill": _skills, "tal": _talents, "look": _look, "pet": _pets, "opt": _opts}[tab].call()
		"map": body = _map()
		"forge": body = _forge()
	var top := row([ex(lab(head, 30, INK, true))]); if scr == "char" and tab in ["gear"] or scr == "forge": top.add_child(lab("%d Lichtstaub" % G().sv.mats.staub, 18, Color("#a8772a"), true))
	top.add_child(but("Schließen", close)); body.size_flags_vertical = SIZE_EXPAND_FILL; body.size_flags_horizontal = SIZE_EXPAND_FILL; var main: BoxContainer = col([top, body], 12); main.size_flags_horizontal = SIZE_EXPAND_FILL
	if scr == "char":
		var nav := col([], 6); nav.custom_minimum_size.x = 150
		for q in [["hero", "Helden"], ["rise", "Aufstieg"], ["gear", "Ausrüstung"], ["skill", "Fähigkeiten"], ["tal", "Talente"], ["look", "Aussehen"], ["pet", "Begleiter"], ["opt", "Optionen"]]: var b := but(q[1] + (" (%d)" % G().sv.pts if q[0] == "tal" and G().sv.pts > 0 else " (!)" if q[0] == "rise" and Rise.ready(G().sv, G().homeb.pay_ok) else ""), func(): tab = q[0]; refresh(), tab == q[0]); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; nav.add_child(b)
		main = row([nav, main], 20); main.get_child(1).size_flags_horizontal = SIZE_EXPAND_FILL
	p.add_child(main); if keep: await get_tree().process_frame; if is_instance_valid(pan): var s := pan.find_children("*", "ScrollContainer", true, false); if s.size(): s[-1].scroll_vertical = keep
func preview(w: float) -> Control:
	var c := SubViewportContainer.new(); c.stretch = true; c.custom_minimum_size = Vector2(w, 0); c.size_flags_vertical = SIZE_EXPAND_FILL; pv = SubViewport.new(); pv.own_world_3d = true; pv.transparent_bg = true; pv.msaa_3d = Viewport.MSAA_4X; c.add_child(pv); var cam := Camera3D.new(); cam.position = Vector3(0, 1.0, 4.3) if not pvz else Vector3(0, 1.50, 1.75); cam.fov = 28; cam.rotation.x = -.03; pv.add_child(cam); var l := DirectionalLight3D.new(); l.rotation = Vector3(-.6, -.5, 0); l.light_energy = 1.35; l.light_color = Color(1, .97, .92); pv.add_child(l); pvh = Hero.new(); pv.add_child(pvh); pvh.rotation.y = .35; pvh.ready.connect(_pvup)
	c.gui_input.connect(func(e): if e is InputEventMouseMotion and e.button_mask: pvh.rotation.y += e.relative.x * .01); return c
func _pvup() -> void:
	pvh.fx.call_deferred("lift", 1.36)
	var s: Dictionary = G().sv; if tab == "hero" and hsel != "": var h: Array = Rise.HEROES[hsel]; pvh.apply(h[6].merged({"theme": h[2], "cut": h[3], "asc": s.asc, "glow": D.ELC[h[4]]})); pvh.set_weapon(h[5], h[2]); pvh.face(1, 1.5); return
	pvh.apply(G().prof().look); pvh.set_weapon(s.weapons[s.w].type, s.weapons[s.w].th); G().push_profile()

func _gear() -> Control:
	var g := G(); var s: Dictionary = g.sv; var isw: bool = sel_.k == "w"; var L: Array = s.weapons if isw else s.relics; var gr := grid(5); var order := range(L.size()); order.sort_custom(func(a, b): return L[a].lv + L[a].r * 4 > L[b].lv + L[b].r * 4)
	for i in order:
		var it: Dictionary = L[i]; if not isw and sel_.sl >= 0 and it.slot != sel_.sl: continue
		var inn: Control = pic(wtex(it), 60) if isw else _rel(it); var b := tile(inn, sel_.i == i, func(): sel_.i = i; it.erase("new"); refresh(), 76, Color(D.RARC[it.r])); var eq: bool = i == s.w if isw else i in s.eq; var l := lab(("• " if eq else "") + "St. %d" % (it.lv + 1), 13, INK, true); l.position = Vector2(8, 55); l.add_theme_constant_override("outline_size", 6); l.add_theme_color_override("font_outline_color", Color.WHITE); b.add_child(l); gr.add_child(b)
	var det := col([], 6); if sel_.i >= L.size(): sel_.i = 0
	if L.size(): det = _detail(L[sel_.i], isw)
	else: det.add_child(lab("Noch keine Relikte. Truhen und Elitegegner lassen welche fallen.", 17, Color(INK, .7), false, 260))
	var eqr := row([], 6); for i in 4: var r: Dictionary = s.relics[s.eq[i]] if s.eq[i] >= 0 else {}; eqr.add_child(tile(_rel(r) if r.size() else _cl(lab(D.RSLOT[i], 11, Color(INK, .6))), not isw and sel_.sl == i, func(): sel_.k = "r"; sel_.sl = i if sel_.sl != i else -1; sel_.i = s.eq[i] if s.eq[i] >= 0 else 0; refresh(), 54, Color(D.RARC[r.r]) if r.size() else Color.TRANSPARENT))
	var S: Dictionary = g.me.S; var left := col([preview(226), lab("Schaden %d    Leben %d\nKrit %d %%    Tempo %d %%" % [int(S.dmg), int(g.me.mhp), int(S.crit * 100), int(S.spd * 100)], 15, Color(INK, .8)), eqr], 8)
	var tabs := row([but("Waffen", func(): sel_.k = "w"; sel_.i = s.w; refresh(), isw), but("Relikte", func(): sel_.k = "r"; sel_.sl = -1; sel_.i = 0; refresh(), not isw)]); return row([left, col([tabs, scroll(gr)], 10), ex(scroll(det))], 18)
func _cl(l: Label) -> Label: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; return l
func _rel(r: Dictionary) -> Control: var n := Control.new(); n.mouse_filter = MOUSE_FILTER_IGNORE; var h := D.RSET.keys().find(r.set) / 10.0; n.draw.connect(func(): var c := n.size / 2; var c1 := Color.from_hsv(h, .55, .95); var R := minf(n.size.x, n.size.y) * .3; _reld(n, int(r.slot), c, R, c1)); return n
func _reld(n: Control, k: int, c: Vector2, R: float, col_: Color) -> void:
	match k:
		0: n.draw_arc(c - Vector2(0, R * .5), R * .7, PI * 1.05, TAU * .975, 20, Color("#c99a45"), 3, true); n.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -R * .3), c + Vector2(R * .7, R * .3), c + Vector2(0, R * 1.25), c + Vector2(-R * .7, R * .3)]), col_); n.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -R * .3), c + Vector2(R * .7, R * .3), c + Vector2(0, R * .3)]), col_.lightened(.35))
		1: n.draw_arc(c + Vector2(0, R * .2), R * .8, 0, TAU, 32, Color("#d8a850"), 5, true); n.draw_circle(c - Vector2(0, R * .7), R * .42, col_); n.draw_circle(c - Vector2(R * .12, R * .82), R * .14, Color.WHITE)
		2:
			var a := PackedVector2Array(); for i in 11: var t := i / 10.0; a.append(c + Vector2(-R * .8 + 1.6 * R * t, R - 2 * R * t) + Vector2(-1, -1) * sin(t * PI) * R * .42)
			for i in range(1, 10): var t := 1 - i / 10.0; a.append(c + Vector2(-R * .8 + 1.6 * R * t, R - 2 * R * t) + Vector2(1, 1) * sin(t * PI) * R * .3)
			n.draw_colored_polygon(a, col_); n.draw_line(c + Vector2(-R, R * 1.25), c + Vector2(R * .7, -R * .85), Color.WHITE, 2, true)
		3: n.draw_rect(Rect2(c - Vector2(R, R * .2), Vector2(R * 2, R * 1.1)), Color("#a8703c")); n.draw_rect(Rect2(c - Vector2(R * 1.1, R * .5), Vector2(R * 2.2, R * .4)), col_); n.draw_circle(c + Vector2(0, R * .35), R * .28, Color("#f2d080"))
func _detail(it: Dictionary, isw: bool) -> VBoxContainer:
	var g := G(); var s: Dictionary = g.sv; var i: int = sel_.i; var v := col([lab(iname(it), 23, INK, true, 218), lab("%s · Stufe %d" % [D.RARN[it.r], it.lv + 1], 16, Color(D.RARC[it.r]).darkened(.35), true)], 6)
	if isw:
		v.add_child(lab("Grundschaden %d" % int(10 * (1 + .25 * it.lv) * (1 + .13 * it.r)), 17)); for q in it.pk: v.add_child(lab(D.PERK[q[0]][0], 17, INK, true)); v.add_child(lab(D.PERK[q[0]][1].replace("{}", str(int(q[1]))), 15, Color(INK, .8), false, 218))
		if i != s.w: v.add_child(but("Ausrüsten", func(): s.w = i; _new(); refresh(), true)); v.add_child(but("Zerlegen", func(): g.salvage(true, i); sel_.i = 0; refresh()))
	else:
		for q in it.st: v.add_child(lab("%s %s%s %%" % [D.RSTAT[q[0]][0], "−" if q[0] == "cd" else "+", str(q[1]).replace(".", ",")], 17))
		v.add_child(lab(D.RSET[it.set][1].replace(" · ", "\n"), 15, Color(INK, .8), false, 218)); var on: bool = s.eq[int(it.slot)] == i
		v.add_child(but("Ablegen" if on else "Anlegen", func(): s.eq[int(it.slot)] = -1 if on else i; _new(); refresh(), not on)); if not on: v.add_child(but("Zerlegen", func(): g.salvage(false, i); sel_.i = 0; refresh()))
	return v
func _new() -> void: G().calc(); G().push_profile(); G().sfx("item")
func _skills() -> Control:
	var g := G(); var s: Dictionary = g.sv; var v := col([], 8); var els := row([]); for e in D.EL: els.add_child(but(D.ELN[e], func(): s.el = e; _new(); refresh(), s.el == e))
	v.add_child(lab("Dein Element", 18, INK, true)); v.add_child(els)
	for K in [["Fähigkeit", D.SKILL[s.el], "skill"], ["Ulti", D.ULTI[s.el], "ult"], ["Lichtband", D.BAND, "band"]]:
		v.add_child(lab(K[0], 18, INK, true)); var r := grid(2)
		for i in K[1].size():
			var a: Dictionary = K[1][i]; var on: bool = (s.band == i) if K[2] == "band" else s[K[2]].get(s.el, 0) == i; var need: int = [0, 3, 7, 12][i] if K[2] != "ult" else [0, 6][i]; var ok: bool = s.lvl >= need; var c := Color(D.ELC[s.el]) if K[2] != "band" else GOLD
			var inn := row([gl({"skill": s.el, "ult": "ult", "band": "band"}[K[2]], 46, c.darkened(.1) if ok else Color(INK, .3)), col([lab(a.n, 17, INK if ok else Color(INK, .5), true), lab(a.d if ok else "Ab Stufe %d" % need, 14, Color(INK, .75), false, 270)], 0)], 8); var b := tile(inn, on, func(): if ok: (s.set("band", i) if K[2] == "band" else s[K[2]].set(s.el, i)); refresh(), 84); b.custom_minimum_size = Vector2(385, 78); r.add_child(b)
		v.add_child(r)
	return scroll(v)
func _talents() -> Control:
	var g := G(); var s: Dictionary = g.sv; var v := col([lab("Freie Punkte: %d" % s.pts, 19, Color("#a8772a"), true)], 12)
	for e in D.EL:
		var r := row([gl(e, 50, Color(D.ELC[e]).darkened(.1))], 8)
		for i in 6: 
			var have: bool = i in s.tal.get(e, []); var a: Array = D.TALENT[e][i]; var free: bool = s.pts > 0 and not have and (i == 0 or (i - 1) in s.tal.get(e, [])); var b := tile(col([lab(a[0], 14, INK if have or free else Color(INK, .55), true, 108), lab(a[1], 12, Color(INK, .8 if have or free else .5), false, 108)], 0), have, func(): if free: s.pts -= 1; s.tal[e] = s.tal.get(e, []) + [i]; _new(); refresh(), 90, Color("#7ed86a") if free else Color.TRANSPARENT); b.custom_minimum_size = Vector2(124, 96); r.add_child(b)
		v.add_child(r)
	v.add_child(lab("Talente wirken nur im Element, das du gerade trägst. Jede Reihe geht von links nach rechts.", 15, Color(INK, .7))); return scroll(v)
const HC := ["#f2b0c0", "#f6d98a", "#8a5a3c", "#3a2f3a", "#e8edf5", "#c0503a", "#7ab4e8", "#a88ae0", "#7ac8a0", "#f08a5a", "#6a2c34", "#3a4a80", "#5a8a6a", "#4a3a70", "#e2543c", "#7fd8d8"]; const SC := ["#fff1e8", "#f6dcc6", "#ecc6ac", "#c9987a", "#a47a66", "#7e5a4c"]; const EC := ["#5aa7ff", "#5ac88a", "#c87a4a", "#a87af0", "#ff7a9a", "#f2c04a", "#ff4a5a", "#38b8c0"]
const HN := ["Lang", "Wild", "Zwei Zöpfe", "Pferdeschwanz", "Bob", "Zwei Knoten", "Flechtzopf", "Stacheln", "Lange Wellen", "Seitenpony", "Glatt", "Tiefer Zopf", "Wolfsschnitt", "Korkenzieher", "Locken", "Schulterzopf"]
func _look() -> Control:
	var s: Dictionary = G().sv; var v := col([], 8)
	if s.look.has("scan"):
		v.add_child(lab("%s trägt ein festes Aussehen." % Rise.HEROES[s.hero][0], 20, INK, true)); v.add_child(lab("Frisur, Farben und Kleidung kannst du bei allen anderen Helden frei mischen.", 16, Color(INK, .8), false, 420))
		v.add_child(but("Helden ansehen", func(): tab = "hero"; refresh(), false)); return row([preview(300), ex(v)], 20)
	var sw := func(k: String, L: Array):
		var r := grid(8); for c in L: r.add_child(tile(_dot(Color(c)), s.look.get(k, "") == c, func(): s.look[k] = c; _pvup(); refresh(), 44))
		return r
	var pick := func(k: String, L: Array, w: float, n: int):
		var r := grid(n); for i in L.size(): r.add_child(but(L[i], func(): s.look[k] = i; refresh(), int(s.look.get(k, 0)) == i, w))
		return r
	v.add_child(lab("Frisur", 18, INK, true)); v.add_child(pick.call("hair", HN, 138, 3)); v.add_child(lab("Haarfarbe", 18, INK, true)); v.add_child(sw.call("hc", HC)); v.add_child(row([ex(lab("Farbe der Haarspitzen", 18, INK, true)), but("Wie das Haar", func(): s.look.erase("hc2"); refresh(), not s.look.has("hc2"))])); v.add_child(sw.call("hc2", HC))
	v.add_child(lab("Augenform", 18, INK, true)); v.add_child(pick.call("eyes", ["Rund", "Sanft", "Scharf"], 138, 3)); v.add_child(lab("Augenfarbe", 18, INK, true)); v.add_child(sw.call("ec", EC)); v.add_child(lab("Haut", 18, INK, true)); v.add_child(sw.call("sc", SC)); v.add_child(lab("Statur", 18, INK, true)); v.add_child(pick.call("body", ["Schmal", "Breit"], 138, 3))
	v.add_child(lab("Outfit (Bosse schalten neue frei)", 18, INK, true)); var o := grid(2)
	for t in D.TH: for c in 2: var ok: bool = (t + str(c)) in s.outfits; var b := but(D.BIOME[D.TH.find(t)].n + (" I" if c == 0 else " II"), func(): s.look.theme = t; s.look.cut = c; refresh(), s.look.theme == t and int(s.look.cut) == c, 205); b.disabled = not ok; o.add_child(b)
	v.add_child(o); v.add_child(lab("Boot", 18, INK, true)); var bo := grid(2); for t in s.boats: bo.add_child(but(D.BIOME[D.TH.find(t)].n, func(): s.boat = t; G().push_profile(); refresh(), s.boat == t, 205))
	v.add_child(bo); return row([col([preview(330), but("Ganze Figur" if pvz else "Gesicht näher ansehen", func(): pvz = not pvz; refresh())], 8), ex(scroll(v))], 20)
func htex(k: String) -> AtlasTexture: return at_(th_, Rise.HEROES.keys().find(k), 5, 200)
func _heroes() -> Control:
	var g := G(); var s: Dictionary = g.sv; if hsel == "": hsel = s.hero if s.hero != "" else "liora"
	var gr := grid(5)
	for k in Rise.HEROES:
		var h: Array = Rise.HEROES[k]; var own := Rise.owned(s, k); var p := pic(htex(k), 112); if not own: p.modulate = Color(.30, .32, .48, .8)
		var b := tile(p, hsel == k, func(): hsel = k; refresh(), 112, Color(D.ELC[h[4]])); b.custom_minimum_size = Vector2(112, 124); var l := _cl(lab(h[0], 15, INK if own else Color(INK, .6), true)); l.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); l.offset_top = -27; l.offset_bottom = -5; l.add_theme_constant_override("outline_size", 7); l.add_theme_color_override("font_outline_color", Color.WHITE); b.add_child(l); gr.add_child(b)
	var H: Array = Rise.HEROES[hsel]; var own := Rise.owned(s, hsel); var on: bool = s.hero == hsel
	var inf := col([row([gl(H[4], 34, Color(D.ELC[H[4]]).darkened(.1)), col([lab(H[0], 26, INK, true), lab(H[1], 15, Color(INK, .75))], 0)], 10), lab(H[8], 16, INK, true, 280), lab("Lieblingswaffe: %s (+10 %% Schaden)" % D.WEAPON[H[5]].n, 15, Color(INK, .8), false, 280)], 4)
	if own: inf.add_child(but("Spielt gerade" if on else "Mit %s spielen" % H[0], func(): if not on: Rise.wear(s, hsel); _new(); refresh(), not on))
	else: inf.add_child(lab("Besiege den Boss von %s, dann kommt %s mit." % [D.BIOME[D.TH.find(H[2])].n, H[0]], 15, Color("#a8472a"), true, 280))
	return row([col([preview(290), inf], 8), ex(scroll(col([gr, lab("Aussehen und Element kannst du danach frei ändern.", 15, Color(INK, .7))], 10)))], 20)
func _rise() -> Control:
	var g := G(); var s: Dictionary = g.sv; var v := col([], 8); var a := int(s.asc); var ec := Color(D.ELC[s.el]).darkened(.1); var vc := func(b: Button) -> Button: b.size_flags_vertical = SIZE_SHRINK_CENTER; return b
	var stg := Control.new(); stg.custom_minimum_size = Vector2(300, 34); stg.draw.connect(func(): for i in 6: var c := Vector2(18 + i * 42, 17); var q := PackedVector2Array([c + Vector2(0, -15), c + Vector2(11, 0), c + Vector2(0, 15), c + Vector2(-11, 0)]); stg.draw_colored_polygon(q, GOLD if i < a else Color(INK, .14)); if i < a: stg.draw_colored_polygon(PackedVector2Array([q[0], q[1], c]), Color(1, 1, 1, .5)))
	v.add_child(stg)
	if a < 6:
		var n: Array = Rise.STAGE[a]; var ok := Rise.ready(s, g.homeb.pay_ok); var b := but("Aufsteigen", func(): _ascend(), ok, 150); b.disabled = not ok
		v.add_child(row([vc.call(b), col([lab("%d. Aufstieg: %s" % [a + 1, n[2]], 19, INK, true), lab(n[3] + ". +6 % Schaden, +6 % Leben, Fähigkeiten bis Stufe " + str(mini(10, 5 + a)), 15, Color(INK, .85), false, 430), lab(("Ab Stufe %d  ·  " % n[0] if s.lvl < n[0] else "") + cost(n[1]), 14, Color(INK, .7), false, 430)], 0)], 12))
	else: v.add_child(lab("Du hast alle sechs Aufstiege geschafft.", 18, INK, true))
	v.add_child(lab("Fähigkeiten stärken", 18, INK, true))
	for k in ["skill", "ult", "band"]:
		var n := Rise.base(s, k); var c := Rise.price(n) if n < Rise.MAXL else {}; var ok: bool = n < Rise.cap(s) and g.homeb.pay_ok(c); var b := but("Verbessern", func(): g.homeb.pay(c); s.sl[Rise.skey(s.el, k)] = n + 1; _new(); g.sfx("level"); refresh(), ok, 150); b.disabled = not ok
		v.add_child(row([vc.call(b), gl({"skill": s.el, "ult": "ult", "band": "band"}[k], 38, ec if k != "band" else GOLD), col([lab("%s · Stufe %d" % [g.me.adef(k).n, Rise.level(s, k)], 17, INK, true), lab("Höchste Stufe erreicht" if n >= Rise.MAXL else "Nächster Aufstieg nötig" if n >= Rise.cap(s) else "+8 % Schaden  ·  " + cost(c), 14, Color(INK, .7), false, 390)], 0)], 12))
	var C: Array = Rise.CONST[s.el]; var st := Rise.stars(s); var P: Array = C[1]; var sky := Control.new(); sky.custom_minimum_size = Vector2(216, 262)
	sky.draw.connect(func():
		sky.draw_style_box(sb(Color("#232a4a"), 16), Rect2(Vector2.ZERO, sky.size)); var at := func(i: int) -> Vector2: return Vector2(20 + P[i][0] * (sky.size.x - 40), 18 + P[i][1] * (sky.size.y - 36))
		for i in 34: sky.draw_circle(Vector2(fmod(i * 73.7, sky.size.x - 16) + 8, fmod(i * 41.3 + i * i * 3.1, sky.size.y - 16) + 8), .6 + fmod(i * .37, 1.0), Color(1, 1, 1, .28))
		for l in C[2]: sky.draw_line(at.call(l[0]), at.call(l[1]), Color(ec.lightened(.4), .95 if maxi(l[0], l[1]) < st else .25), 2.0, true)
		for i in 6: var q: Vector2 = at.call(i); if i < st: sky.draw_circle(q, 13, Color(ec, .35)); Hud.glyph(sky, "ult", q, 11.0 if i < st else 7.0, Color("#fff4d0") if i < st else Color(1, 1, 1, .4)))
	var L := col([], 3); for i in 6: L.add_child(lab("%d  %s" % [i + 1, C[3][i][0]], 15, INK if i < st else Color(INK, .6), true)); L.add_child(lab(C[3][i][1], 13, Color(INK, .8 if i < st else .55), false, 260))
	v.add_child(lab("Sternbild: " + C[0], 18, INK, true)); v.add_child(row([sky, L], 14))
	if st < 6: var pr := {"stern": Rise.STARP[st]}; var ok: bool = g.homeb.pay_ok(pr); var b := but("Stern entzünden", func(): g.homeb.pay(pr); s.star[s.el] = st + 1; _new(); g.sfx("light"); refresh(), ok, 150); b.disabled = not ok; v.add_child(row([b, lab(cost(pr), 14, Color(INK, .7))], 12))
	v.add_child(lab("Lichtkerne lassen Bosse und Elitegegner fallen. Sternensplitter bekommt ihr für erleuchtete Inseln und Bosse. Jedes Element hat sein eigenes Sternbild und eigene Stufen.", 14, Color(INK, .7), false, 520))
	var gz: bool = s.opt.get("glanz", true); return row([col([preview(270), but("Lichtschwingen: " + ("sichtbar" if gz else "versteckt"), func(): s.opt.glanz = not gz; refresh())], 8), ex(scroll(v))], 20)
func _ascend() -> void:
	var g := G(); var s: Dictionary = g.sv; if not Rise.ready(s, g.homeb.pay_ok): return
	var n: Array = Rise.STAGE[s.asc]
	g.homeb.pay(n[1]); s.asc += 1; _new(); g.me.hp = g.me.mhp; close(); g.save(); g.event({"t": "rise", "pid": g.me.pid, "a": s.asc}); big(n[2], "%d. Aufstieg. %s" % [s.asc, n[3]], GOLD)
func _dot(c: Color) -> Control: var n := Control.new(); n.mouse_filter = MOUSE_FILTER_IGNORE; n.draw.connect(func(): n.draw_circle(n.size / 2, minf(n.size.x, n.size.y) * .42, c); n.draw_arc(n.size / 2, minf(n.size.x, n.size.y) * .42, 0, TAU, 24, Color(INK, .2), 1, true)); return n
func _pets() -> Control:
	var s: Dictionary = G().sv; var v := col([lab("Dein Begleiter", 18, INK, true)], 8); var r := grid(6); r.add_child(tile(lab("Keiner", 14, INK), s.pet == "", func(): s.pet = ""; G().set_pet(""); refresh(), 104))
	for p in s.pets: r.add_child(tile(pic(ctex(p.split(":")[0]), 80), s.pet == p, func(): s.pet = p; G().set_pet(p); refresh(), 104))
	v.add_child(r); if s.pets.is_empty(): v.add_child(lab("Elitegegner und Bosse schließen sich manchmal als Begleiter an.", 15, Color(INK, .7)))
	v.add_child(lab("Entdeckte Gegner: %d von %d" % [s.kills.size(), D.EN.size()], 18, INK, true)); var b := grid(7)
	for k in D.EN:
		var n: int = s.kills.get(k, 0); var c := col([pic(ctex(k), 72), lab(D.EN[k][0] if n else "???", 12, INK, true), lab("%d besiegt" % n if n else " ", 11, Color(INK, .65))], 0); c.get_child(0).modulate = Color.WHITE if n else Color(.12, .14, .25, .35); for q in [1, 2]: c.get_child(q).horizontal_alignment = 1; c.get_child(q).custom_minimum_size.x = 106; c.get_child(q).clip_text = true
		b.add_child(c)
	v.add_child(b); return scroll(v)
func _opts() -> Control:
	var g := G(); var s: Dictionary = g.sv; var v := col([], 12); for q in [["Geräusche", "vol", 1.0], ["Musik", "mus", 1.0], ["Kameratempo", "sens", 2.5]]: var h := HSlider.new(); h.min_value = 0 if q[1] != "sens" else .2; h.max_value = q[2]; h.step = .05; h.value = s.opt[q[1]]; h.custom_minimum_size = Vector2(320, 40); h.value_changed.connect(func(x): s.opt[q[1]] = x); var l := lab(q[0], 17); l.custom_minimum_size.x = 150; v.add_child(row([l, h]))
	v.add_child(lab("Zu zweit spielen", 18, INK, true)); var n := g.net
	if g.coop(): v.add_child(row([lab("Verbunden mit %s" % g.other.pname), but("Trennen", func(): g.net.stop(); g.on_state("closed"); refresh())]))
	elif n.role == "host" and n.code != "": v.add_child(lab("Raumcode %s. Dein Partner gibt ihn am Startbildschirm ein." % n.code))
	else: v.add_child(but("Raum öffnen", func(): n.start("host"); close(), true, 200))
	v.add_child(lab("Steuerung", 18, INK, true)); v.add_child(lab("WASD laufen · Maus umsehen und zuschlagen · Leertaste springen, halten zum Gleiten · Umschalt ausweichen · Alt rennen\nQ Fähigkeit · R Ulti · F Lichtband · E benutzen · X Trank · Tab Menü · M Karte · B bauen · T Gesten\nGamepad wird auch erkannt.", 15, Color(INK, .8), false, 700)); v.add_child(but("Zurück zur Heimatinsel", func(): close(); home_warp(), false, 260)); return scroll(v)
func home_warp() -> void:
	var g := G(); if g.combat > 0: toast("Erst wenn der Kampf vorbei ist"); return
	g.me.st = "free"; g.me.position = Vector3(3, 3, 9); g.me.vel = Vector3.ZERO; g.me.air = true; g.pots = g.max_pots(); g.fx.ring(g.me.position, 3, GOLD)
func _forge() -> Control:
	var g := G(); var s: Dictionary = g.sv; var gr := grid(5); if sel_.i >= s.weapons.size(): sel_.i = s.w
	for i in s.weapons.size(): var it: Dictionary = s.weapons[i]; var b := tile(pic(wtex(it), 60), sel_.i == i, func(): sel_.i = i; refresh(), 76, Color(D.RARC[it.r])); var l := lab(("• " if i == s.w else "") + "St. %d" % (it.lv + 1), 13, INK, true); l.position = Vector2(8, 55); l.add_theme_constant_override("outline_size", 6); l.add_theme_color_override("font_outline_color", Color.WHITE); b.add_child(l); gr.add_child(b)
	var w: Dictionary = s.weapons[sel_.i]; var e := "e%d" % D.TH.find(w.th); var c1 := {"staub": int(20 * pow(1.13, w.lv) + 6 * w.lv), "stein": 3 + w.lv}; if w.lv >= 5: c1[e] = 1 + w.lv / 5
	var c2 := {"staub": 40 + 14 * g.sv.lvl, e: 3 + w.r}; var c3 := {"staub": [120, 420, 1400, 0][w.r], e: [6, 12, 24, 0][w.r]}; var v := col([row([pic(wtex(w), 110), col([lab(iname(w), 22, INK, true, 260), lab("%s · Stufe %d" % [D.RARN[w.r], w.lv + 1], 16, Color(D.RARC[w.r]).darkened(.35), true)], 2)])], 8); for q in w.pk: v.add_child(lab(D.PERK[q[0]][0] + ": " + D.PERK[q[0]][1].replace("{}", str(int(q[1]))), 15))
	var act := func(t: String, d: String, c: Dictionary, f: Callable, en := true): var ok: bool = en and g.homeb.pay_ok(c); var b := but(t, func(): g.homeb.pay(c); f.call(); _new(); g.sfx("mine"); g.save(); refresh(), ok, 160); b.disabled = not ok; v.add_child(row([b, col([lab(d, 15), lab(cost(c), 14, Color(INK, .7))], 0)], 12))
	act.call("Verbessern", "+1 Stufe, mehr Schaden", c1, func(): w.lv += 1, w.lv < 80); act.call("Neu würfeln", "Neue Eigenschaften", c2, func(): var ks := D.PERK.keys(); ks.shuffle(); w.pk = range(w.r).map(func(i): return [ks[i], int(ceil(D.PERK[ks[i]][2] * randf_range(.7, 1.3)))]), w.r > 0)
	act.call("Aufwerten", "Nächste Seltenheit und neue Eigenschaft" if w.r < 3 else "Schon legendär", c3, func(): w.r += 1; var ks := D.PERK.keys().filter(func(k): return not w.pk.any(func(q): return q[0] == k)); ks.shuffle(); w.pk.append([ks[0], int(ceil(D.PERK[ks[0]][2] * randf_range(.8, 1.3)))]), w.r < 3)
	v.add_child(lab("Neue Waffe schmieden", 18, INK, true)); var ty: String = D.WEAPON.keys()[sel_.b % 10]; var th: String = D.TH[sel_.m % 10]; v.add_child(row([but("‹", func(): sel_.b += 9; refresh()), lab(D.WEAPON[ty].n, 16, INK, true, 120), but("›", func(): sel_.b += 1; refresh()), but("‹", func(): sel_.m += 9; refresh()), lab(D.WTHEME[sel_.m % 10], 16, INK, true, 120), but("›", func(): sel_.m += 1; refresh())], 4))
	act.call("Schmieden", "%s %s" % [D.WEAPON[ty].n, D.WTHEME[sel_.m % 10]], {"holz": 10, "stein": 10, "staub": 60 + 12 * s.lvl, "e%d" % (sel_.m % 10): 3}, func(): var r := g.rar(.4); var ks := D.PERK.keys(); ks.shuffle(); g.give({"type": ty, "th": th, "r": r, "lv": maxi(0, s.lvl - 2), "pk": range(r).map(func(i): return [ks[i], int(D.PERK[ks[i]][2])])})); return row([col([scroll(gr)]), ex(scroll(v))], 20)
func cost(c: Dictionary) -> String:
	var L := []; for k in c: L.append("%s %d/%d" % [Hud.matn(k), G().sv.mats.get(k, 0), c[k]])
	return "  ·  ".join(L)
func _map() -> Control:
	var n := Control.new(); n.clip_contents = true; var z := {"o": Vector2(G().me.position.x, G().me.position.z), "s": 0.0, "h": null}
	var P := func(p: Vector3) -> Vector2: return (Vector2(p.x, p.z) - z.o) * z.s + n.size / 2
	n.draw.connect(func():
		if z.s == 0.0: z.s = minf(n.size.x, n.size.y) / 620.0
		n.draw_style_box(sb(Color("#bfe0f2"), 16, 0), Rect2(Vector2.ZERO, n.size)); var g := G()
		for s in g.world.islands:
			var p: Vector2 = P.call(s.position); var a := PackedVector2Array(); for i in 22: var t := TAU * i / 22 - PI; a.append(p + Vector2.from_angle(t) * s.edge(t) * z.s)
			var on: bool = s.kind != "level" or g.lvl.lit.has(str(s.level)); var c := D.bio(s.biome, "g0"); if not on: c = c.lerp(Color("#5a6488"), .62)
			var a2 := PackedVector2Array(); for q in a: a2.append(q + Vector2(0, 5))
			n.draw_colored_polygon(a2, Color(INK, .22)); n.draw_colored_polygon(a, c)
			if s.kind == "level": n.draw_string(fB, p + Vector2(-20, 6), str(s.level + 1), 1, 40, 18, Color.WHITE); if s.ltype == "boss": Hud.glyph(n, "ult", p + Vector2(0, -18), 8, GOLD if on else Color("#ff6a7e"))
			if s.kind == "home": n.draw_string(fB, p + Vector2(-50, 6), "Zuhause", 1, 100, 17, INK)
			if s == z.h: n.draw_polyline(a + PackedVector2Array([a[0]]), Color.WHITE, 3, true)
		for q in g.players: n.draw_circle(P.call(q.position), 9, Color.WHITE); n.draw_circle(P.call(q.position), 6.5, Color(D.ELC[q.el])); 
		var t: Vector3 = next_goal(); if t != Vector3.INF: n.draw_arc(P.call(t), 34 * z.s + 8 + 3 * sin(Time.get_ticks_msec() * .005), 0, TAU, 32, GOLD, 3, true)
		if z.h: var s: Island = z.h; var lit: bool = s.kind != "level" or g.lvl.lit.has(str(s.level)); var r := Rect2(14, n.size.y - 92, 440, 78); n.draw_style_box(sb(CREAM, 14, 0), r); n.draw_string(fB, r.position + Vector2(16, 30), "Insel %d · %s" % [s.level + 1, D.BIOME[s.biome].n] if s.kind == "level" else "Zuhause" if s.kind == "home" else "Kleine Insel", 0, 410, 20, INK); n.draw_string(fN, r.position + Vector2(16, 56), ("%s · empfohlen ab Stufe %d%s" % [D.LEVEL[s.ltype][0], maxi(1, int(s.level * .9)), " · Nebelflut %d" % g.lvl.lit[str(s.level)] if lit else ""]) if s.kind == "level" else "Eine Truhe und ein paar Gegner" if s.kind == "islet" else "Bauen, schmieden, ausruhen", 0, 410, 16, Color(INK, .8)))
	n.gui_input.connect(func(e):
		if e is InputEventMouseMotion: if e.button_mask: z.o -= e.relative / z.s
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP: z.s = minf(3, z.s * 1.15)
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: z.s = maxf(.3, z.s / 1.15)
			else: z.h = null; for s in G().world.islands: if P.call(s.position).distance_to(e.position) < maxf(18, s.R * z.s): z.h = s; break)
	var tm := Timer.new(); tm.wait_time = .05; tm.autostart = true; tm.timeout.connect(n.queue_redraw); n.add_child(tm); return n
func _emotes() -> void:
	var h := row([]); for q in [["Winken", "wave"], ["Jubeln", "cheer"], ["Tanzen", "dance"], ["Umarmen", "hug"], ["Sitzen", "sit"]]: h.add_child(but(q[0], func(): close(); _emo(q[1]), false, 110))
	h.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM); h.grow_horizontal = GROW_DIRECTION_BOTH; h.offset_top = -190; h.offset_bottom = -140; pan.add_child(h); pan.get_child(0).gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: close())
func _emo(a: String) -> void: var g := G(); g.event({"t": "emote", "pid": g.me.pid, "a": a}); if a == "hug" and g.coop() and g.other.position.distance_to(g.me.position) < 2.5: g.event({"t": "heart", "p": (g.me.position + g.other.position) / 2 + Vector3(0, 1.2, 0)}); g.me.heal(g.me.mhp)
# ---- building
func build_bar(on: bool) -> void:
	if is_instance_valid(bb): bb.queue_free()
	bb = null; if on: _bar_fill(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _bar_fill() -> void:
	var sx := 0; if is_instance_valid(bb): sx = bb.get_node("s").scroll_horizontal; bb.queue_free()
	var g := G(); var p := Control.new(); p.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); p.offset_top = -132; p.mouse_filter = MOUSE_FILTER_IGNORE; add_child(p); bb = p; var r := row([], 8); for k in D.BUILD: var b: Array = D.BUILD[k]; var ok: bool = g.homeb.pay_ok(b[1]) and not (b[4] and g.homeb.has(k)); var t := tile(pic(btex(k), 70), g.homeb.sel == k, func(): g.homeb.sel = k; _bar_fill(), 88); t.modulate.a = 1.0 if ok else .6; r.add_child(t)
	var s := ScrollContainer.new(); s.name = "s"; s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.set_anchors_and_offsets_preset(PRESET_FULL_RECT); s.offset_left = 20; s.offset_right = -20; s.offset_top = 34; s.add_child(r); p.add_child(s); var d: Array = D.BUILD[g.homeb.sel]; var l := lab("%s   %s%s" % [d[0], cost(d[1]), "   " + d[3] if d[3] != "" else ""], 18, Color.WHITE, true); l.add_theme_constant_override("outline_size", 7); l.add_theme_color_override("font_outline_color", Color(INK, .8)); l.position = Vector2(24, 2); p.add_child(l); s.set_deferred("scroll_horizontal", sx)
# ---- touch
func touch_input(e: InputEvent) -> bool:
	if e is InputEventScreenTouch: if not touch: touch = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not touch or not G().playing or blocking(): 
		if e is InputEventScreenTouch and not e.pressed: tj = -1; tl = -1; hud.joy = Vector2.INF; G().inp.tmove = Vector2.ZERO; G().inp.td.clear(); tbtn.clear()
		return false
	if e is InputEventScreenTouch:
		if e.pressed:
			for k in hud.btn: if e.position.distance_to(hud.btn[k][0]) < hud.btn[k][1] + 10: G().inp.td[k] = true; G().inp.lat[k] = true; tbtn[e.index] = k; return true
			if e.position.x < size.x * .42 and tj < 0: tj = e.index; hud.joy = e.position; hud.joyv = Vector2.ZERO
			elif tl < 0: tl = e.index
		else:
			if tbtn.has(e.index): G().inp.td.erase(tbtn[e.index]); tbtn.erase(e.index)
			if e.index == tj: tj = -1; hud.joy = Vector2.INF; hud.joyv = Vector2.ZERO; G().inp.tmove = Vector2.ZERO
			if e.index == tl: tl = -1
		return true
	if e is InputEventScreenDrag:
		if e.index == tj: hud.joyv = ((e.position - hud.joy) / 58.0).limit_length(1); G().inp.tmove = hud.joyv if hud.joyv.length() > .15 else Vector2.ZERO; G().inp.td.sprint = hud.joyv.length() > .98 and (e.position - hud.joy).length() > 95
		elif e.index == tl or tbtn.has(e.index): G().look(e.relative * .0055)
		return true
	return e is InputEventMouse
