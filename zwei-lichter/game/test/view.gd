extends SceneTree
# world view: -- out.png island dist height yaw tday [satur]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(1600, 900); var w := World.new(); root.add_child(w); w.tday = float(a[5])
	var cam := Camera3D.new(); cam.far = 3000; cam.fov = 55; root.add_child(cam); cam.current = true
	await process_frame
	var s: Island = w.islands[int(a[1])]; w.here = s; s.position.y += 0; var t0 := Time.get_ticks_msec(); await s.build(); print("build ms ", Time.get_ticks_msec() - t0)
	for o in w.islands: if o != s and o.position.distance_to(s.position) < 420: o.build_far()
	var y := float(a[4]); cam.position = s.position + Vector3(sin(y) * float(a[2]), float(a[3]), cos(y) * float(a[2])); cam.look_at(s.position + Vector3(0, 3, 0))
	for i in 3: w._process(5)
	w.tday = float(a[5]); w._process(.01)
	for i in 6: await process_frame
	root.get_texture().get_image().save_png(a[0]); quit()
