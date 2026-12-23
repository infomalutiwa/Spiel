extends SceneTree
# godot -s test/heroicons.gd -- out=x.png : portraits of all named heroes, 5 per row
func _initialize() -> void:
	var out := "x.png"; for a in OS.get_cmdline_user_args(): out = a.trim_prefix("out=")
	const N := 200; var ks := Rise.HEROES.keys(); var im := Image.create(N * 5, N * ceili(ks.size() / 5.0), false, Image.FORMAT_RGBA8); var vs := []
	for k in ks:
		var v := SubViewport.new(); v.size = Vector2i(N * 2, N * 2); v.own_world_3d = true; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
		var cam := Camera3D.new(); cam.fov = 14; cam.position = Vector3(0, 1.575, 2.75); v.add_child(cam); var l := DirectionalLight3D.new(); l.rotation = Vector3(-.6, -.55, 0); l.light_color = Color(1, .96, .9); l.light_energy = 1.45; v.add_child(l)
		var h := Hero.new(); v.add_child(h); if not h.skel: h.build()
		var H: Array = Rise.HEROES[k]; h.apply(H[6].merged({"theme": H[2], "cut": H[3]})); h.rotation.y = .36; h.fx("lift", 1.45 if h.scan == "" else 1.0); h.play("idle", 1, 0, true); h.ap.seek(.4, true); h.ap.pause(); vs.append(v)
	for i in 12: await process_frame
	for i in vs.size(): var p: Image = vs[i].get_texture().get_image(); p.convert(Image.FORMAT_RGBA8); p.resize(N, N, Image.INTERPOLATE_LANCZOS); im.blit_rect(p, Rect2i(0, 0, N, N), Vector2i(i % 5 * N, i / 5 * N))
	im.save_png(out); quit()
