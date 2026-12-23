extends SceneTree
# contact sheet: godot --path . -s test/gallery.gd -- out.png cols pitch yaw anim:time file.glb[:filter] ...
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var cols := int(a[1]); var root3 := Node3D.new(); root.add_child(root3); root.size = Vector2i(1600, 900)
	var toon := ShaderMaterial.new(); toon.shader = load("res://shaders/toon.gdshader"); var ol := ShaderMaterial.new(); ol.shader = load("res://shaders/outline.gdshader"); toon.next_pass = ol; ol.set_shader_parameter("width", .0022)
	var items: Array = []
	for f in a.slice(5):
		var p := f.split(":"); var sc: PackedScene = load("res://assets/models/" + p[0]); var names: Array = []
		var probe := sc.instantiate()
		for m in probe.find_children("*", "MeshInstance3D", true, false): names.append(m.name)
		probe.free()
		for n in names:
			if p.size() > 1 and not (p[1] in str(n)): continue
			var s := sc.instantiate(); root3.add_child(s)
			for m in s.find_children("*", "MeshInstance3D", true, false):
				if m.name != n: m.free()
				else: m.material_override = toon
			var ap := s.find_children("*", "AnimationPlayer", true, false); var an := a[4].split(":")
			if ap.size() and ap[0].has_animation(an[0]): ap[0].play(an[0]); ap[0].seek(float(an[1]), true); ap[0].pause()
			items.append(s)
	var rows := ceili(items.size() / float(cols)); var cw := 1600.0 / cols; var ch := 900.0 / rows
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = rows * 1.0; cam.position = Vector3(0, 0, 50); cam.far = 200; root3.add_child(cam); cam.current = true
	var aspect := cw / ch
	for i in items.size():
		var s: Node3D = items[i]; var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var bb := mi.get_aabb()
		var h := Node3D.new(); root3.add_child(h); s.reparent(h, false); h.rotation = Vector3(float(a[2]), 0, 0); s.rotation.y = float(a[3])
		var k: float = minf(.9 / maxf(bb.size.y, .001), .9 * aspect / maxf(Vector2(bb.size.x, bb.size.z).length() * .85, .001)); h.scale = Vector3.ONE * k
		var c := s.basis * bb.get_center(); h.position = Vector3((i % cols - (cols - 1) / 2.0) * aspect, ((rows - 1) / 2.0 - i / cols), 0) - (h.basis * c)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.75, -.6, 0); l.light_energy = 1.05; l.light_color = Color(1, .96, .88); root3.add_child(l)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("#aebfd6"); root3.add_child(e)
	for i in 6: await process_frame
	root.get_texture().get_image().save_png(a[0]); quit()
