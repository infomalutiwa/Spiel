class_name Lib
# shared asset access: scenes, meshes and materials are cached; every model uses one toon material
static var _sc := {}
static var _me := {}
static var shader: Shader
static var outline: Shader
static var hshader: Shader
static var hline: Shader
static var _shared: ShaderMaterial
static var lowq := false
static func scene(f: String) -> PackedScene:
	if not _sc.has(f): _sc[f] = load("res://assets/models/%s.glb" % f)
	return _sc[f]
static func toon(c := Color.WHITE, thin := 1.0, line := true) -> ShaderMaterial:
	if not shader: shader = load("res://shaders/toon.gdshader"); outline = load("res://shaders/outline.gdshader")
	var m := ShaderMaterial.new(); m.shader = shader; m.set_shader_parameter("tint", c)
	if line and not lowq: var o := ShaderMaterial.new(); o.shader = outline; o.set_shader_parameter("width", .0034 * thin); m.next_pass = o
	return m
static func hero() -> ShaderMaterial:                     # characters: painted face, patterns, hair and skin shading
	if not hshader: hshader = load("res://shaders/hero.gdshader"); hline = load("res://shaders/hero_line.gdshader")
	var m := ShaderMaterial.new(); m.shader = hshader; m.set_shader_parameter("pats", load("res://assets/fig/pats.png")); m.set_shader_parameter("face_tex", load("res://assets/fig/face.png"))
	if not lowq: var o := ShaderMaterial.new(); o.shader = hline; m.next_pass = o
	return m
static func scan(n: String, part: String) -> ShaderMaterial: # sculpted character: own textures
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/scan.gdshader"); m.set_shader_parameter("alb", load("res://assets/scan/%s_%s.webp" % [n, part])); m.set_shader_parameter("nor", load("res://assets/scan/%s_%s_n.webp" % [n, part])); m.set_shader_parameter("face", 1.0 if part == "face" else 0.0); return m
static func shared() -> ShaderMaterial:
	if not _shared: _shared = toon(Color.WHITE, 1.0, false)
	return _shared
static func mesh(file: String, n: String) -> Mesh:
	var k := file + "/" + n
	if not _me.has(k):
		var s := scene(file).instantiate(); for m in s.find_children("*", "MeshInstance3D", true, false): _me[file + "/" + str(m.name)] = m.mesh
		s.free()
		if not _me.has(k): push_error("missing mesh " + k); _me[k] = BoxMesh.new()
	return _me[k]
static func names(file: String) -> Array:
	var o := []; var s := scene(file).instantiate(); for m in s.find_children("*", "MeshInstance3D", true, false): o.append(str(m.name))
	s.free(); return o
static func model(file: String, n: String, own := true) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh(file, n); m.material_override = toon() if own else shared(); return m
static func rig(file: String, n: String) -> Node3D:       # skinned creature: keeps one variant
	var s: Node3D = scene(file).instantiate(); var mat := toon()
	for m in s.find_children("*", "MeshInstance3D", true, false):
		if str(m.name) != n: m.free()
		else: m.material_override = mat; m.extra_cull_margin = 1.5
	return s
static func param(n: Node, k: String, v: Variant) -> void:
	for m in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
		if m.material_override is ShaderMaterial:
			m.material_override.set_shader_parameter(k, v)
			if k == "dissolve" and m.material_override.next_pass: m.material_override.next_pass.set_shader_parameter(k, v)
