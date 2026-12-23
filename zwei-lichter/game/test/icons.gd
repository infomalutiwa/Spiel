extends SceneTree
# renders icon atlases: weapons (type x theme), creatures, buildings -> assets/tex
var pend: Array = []; var fr := 0; var fl := false
func _initialize() -> void:
	var W := []; for t in D.WEAPON: for th in D.TH: W.append(["w_" + t, "%s_%s" % [t, th], ""])
	var E := []; for s in D.EN: var f: String = D.EN[s][1]; E.append([f, "%s_%s" % [s, "bluete" if f.begins_with("e_") else "base"], "idle"])
	var B := []; for b in D.BUILD: B.append(["home", b, ""] if b != "bruecke" else ["env_bluete", "arch", ""])
	sheet("weapons", W, 10, 96, Vector3(0, .5, -.75), true); sheet("creatures", E, 7, 128, Vector3(.18, .55, 0), false); sheet("buildings", B, 7, 112, Vector3(.35, .6, 0), false)
func sheet(name_: String, L: Array, cols: int, px: int, rot: Vector3, flat: bool) -> void:
	var rows := ceili(L.size() / float(cols)); var v := SubViewport.new(); v.size = Vector2i(cols, rows) * px * 2; v.transparent_bg = true; v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = Viewport.MSAA_4X; root.add_child(v)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = rows; c.position = Vector3(0, 0, 40); c.far = 90; v.add_child(c); c.current = true
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.75, -.6, 0); l.light_color = Color(1, .97, .9); v.add_child(l)
	for i in L.size():
		var h := Node3D.new(); v.add_child(h); var m: Node3D = Lib.rig(L[i][0], L[i][1]) if L[i][2] != "" else Lib.model(L[i][0], L[i][1])
		if L[i][2] != "": var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]; h.add_child(m); ap.play("idle"); ap.seek(.3, true); ap.pause()
		else: h.add_child(m)
		var mi: MeshInstance3D = m if m is MeshInstance3D else m.find_children("*", "MeshInstance3D", true, false)[0]; var bb := mi.get_aabb(); h.basis = Basis.from_euler(Vector3(rot.x, 0, 0)) * Basis.from_euler(Vector3(0, rot.y, 0)) if not flat else Basis.from_euler(Vector3(0, 0, rot.z)) * Basis.from_euler(Vector3(0, rot.y, 0))
		var mn := Vector2(1e9, 1e9); var mx := -mn; for k in 8: var p := h.basis * bb.get_endpoint(k); mn = mn.min(Vector2(p.x, p.y)); mx = mx.max(Vector2(p.x, p.y))
		var s := .88 / maxf(mx.x - mn.x, mx.y - mn.y); if flat: s *= 1.12
		var cc := (mn + mx) / 2 * s; h.scale = Vector3.ONE * s; h.position = Vector3(i % cols - (cols - 1) / 2.0 - cc.x, (rows - 1) / 2.0 - i / cols - cc.y, 0)
	pend.append([name_, v, Vector2i(cols, rows) * px])
func _process(_d: float) -> bool:
	fr += 1
	if fr < 8: return false
	for p in pend: var im: Image = p[1].get_texture().get_image(); im.resize(p[2].x, p[2].y, Image.INTERPOLATE_LANCZOS); im.save_webp("res://assets/tex/%s.webp" % p[0], true, .9)
	return true
