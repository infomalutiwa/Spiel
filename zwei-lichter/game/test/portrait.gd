extends SceneTree
# godot -s test/portrait.gd -- out=x.png [v=hair:theme:cut:haircol:eyecol:bodytype,..] mode=full|bust|face|back|side|wire yaw= anim= t= w= sun=
func _initialize() -> void:
	var o := {"out": "x.png", "v": "0:bluete:0:#f2b0c0:#5aa7ff", "mode": "full", "yaw": ".35", "anim": "idle", "t": ".3", "w": "1600", "h": "1000", "sun": "-.6", "sunh": "-.7", "gap": "0"}
	for a in OS.get_cmdline_user_args(): var i := a.find("="); o[a.left(i)] = a.substr(i + 1)
	root.size = Vector2i(int(o.w), int(o.h)); root.msaa_3d = Viewport.MSAA_4X; var w := Node3D.new(); root.add_child(w)
	var cam := Camera3D.new(); w.add_child(cam); cam.current = true; cam.fov = 20
	var l := DirectionalLight3D.new(); l.rotation = Vector3(float(o.sunh), float(o.sun), 0); l.light_color = Color(1, .96, .88); l.shadow_enabled = true; l.directional_shadow_max_distance = 12; w.add_child(l)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("#9fb6d0"); w.add_child(e)
	var V: PackedStringArray = o.v.split(","); var n := V.size(); var gap: float = float(o.gap) if float(o.gap) > 0 else {"full": 1.05, "bust": .62, "face": .40}.get(o.mode, 1.05)
	var W := ["schwert", "stab", "bogen", "grossschwert", "speer", "hammer", "doppelklingen", "sense", "faeuste", "chakram"]
	for i in n:
		var hk := V[i].begins_with("@"); var kk := V[i].substr(1).split("/"); var p: PackedStringArray = "0:bluete:0:#fff:#fff".split(":") if hk else V[i].split(":"); var h := Hero.new(); w.add_child(h); if not h.skel: h.build()
		var d := {"hair": int(p[0]), "theme": p[1], "cut": int(p[2]), "hc": p[3], "ec": p[4]}; if p.size() > 5: d.body = int(p[5])
		if hk: var H: Array = Rise.HEROES[kk[0]]; d = H[6].merged({"theme": H[2], "cut": H[3], "asc": int(kk[1]) if kk.size() > 1 else 0, "glow": D.ELC[H[4]]})
		h.apply(d); h.position.x = (i - (n - 1) / 2.0) * gap; h.rotation.y = float(o.yaw) + (PI if o.has("back") else 0.0)
		if o.has("wp"): h.set_weapon(o.wp if o.wp != "1" else (W[i % 10] if not hk else Rise.HEROES[kk[0]][5]), str(d.theme)); h.draw(o.has("draw"))
		h.play(o.anim, 1, 0, true); h.ap.seek(float(o.t), true); h.ap.pause(); if o.has("face"): h.face(int(o.face))
	var asp := float(o.w) / float(o.h); var need: float = maxf({"full": 1.85, "bust": .72, "face": .36}[o.mode], (n * gap) / asp); var cy: float = {"full": .86, "bust": 1.36, "face": 1.50}[o.mode]
	if o.has("cy"): cy = float(o.cy)
	if o.has("hh"): need = float(o.hh)
	cam.position = Vector3(0, cy + .02, need / 2 / tan(deg_to_rad(10))); cam.look_at(Vector3(0, cy, 0))
	for i in 20: await process_frame
	root.get_texture().get_image().save_png(o.out); quit()
