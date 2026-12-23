extends Node
func _ready() -> void:
	var c := Camera3D.new(); c.position = Vector3(0, 1, 4); add_child(c)
	var m := MeshInstance3D.new(); m.mesh = TorusMesh.new(); add_child(m)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-1, .5, 0); add_child(l)
	print("ZL ready ", RenderingServer.get_video_adapter_name())
