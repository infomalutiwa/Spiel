extends SceneTree
# godot -s test/heroes.gd -- out.png anim:time yaw mode(all|close|anims) [names]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(1600, 900); var w := Node3D.new(); root.add_child(w)
	var cam := Camera3D.new(); w.add_child(cam); cam.current = true; cam.fov = 24
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.75, -.6, 0); l.light_color = Color(1, .96, .88); w.add_child(l)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("#aebfd6"); w.add_child(e)
	var th := ["bluete", "frost", "glut", "pilz", "koralle", "duene", "sturm", "uhrwerk", "stern", "nebel"]; var hc := ["#f2b0c0", "#dfeaff", "#e2543c", "#8d6bd0", "#38b8c0", "#5a3a30", "#f2d24a", "#a8683a", "#b8a0ff", "#3a3560", "#f4f0e8", "#2c2a38"]
	var cl: bool = a[3] == "close"; var an: bool = a[3] == "anims"; var names := a.slice(4); var n := names.size() if an else (4 if cl else 20); var cols := 7 if an else (4 if cl else 10); var rows := ceili(n / float(cols)); var hs := []
	for i in n:
		var h := Hero.new(); w.add_child(h); h.build(); h.position = Vector3((i % cols - (cols - 1) / 2.0) * (1.5 if an else .55 if cl else 1.15), -(i / cols) * 2.1, 0); h.rotation.y = float(a[2])
		var j := (i * 5 + 3) % 10 if cl else i % 10; h.apply({"hair": i % 12 if not cl else [0, 1, 4, 7][i], "hc": hc[i % 12] if not cl else ["#f2b0c0", "#f2d24a", "#dfeaff", "#5a3a30"][i], "theme": th[j], "cut": (i / 10 if not cl else i % 2), "ec": ["#5aa7ff", "#4fc08a", "#a070ff", "#e08a30"][i % 4]})
		h.set_weapon(["schwert", "stab", "bogen", "grossschwert", "speer", "hammer", "doppelklingen", "sense", "faeuste", "chakram"][i % 10] if not an else "schwert", th[j]); var p := a[1].split(":"); h.draw(an or p[0] == "guard"); var q: PackedStringArray = names[i].split(":") if an else p
		h.play(q[0], 1, 0, true); h.ap.seek(float(q[1]), true); h.ap.pause(); hs.append(h)
	cam.position = Vector3(0, (1.42 if cl else .88) - (rows - 1) * 1.05, 2.4 if cl else 5.0 * rows if rows > 1 else 6.0)
	for i in 14: await process_frame
	root.get_texture().get_image().save_png(a[0]); quit()
