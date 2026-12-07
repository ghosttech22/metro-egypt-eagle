extends Node3D
func _ready() -> void:
	var cam: Camera3D = get_parent().get_node("Camera3D")
	cam.fov = 42.0
	cam.global_position = Vector3(8.067, 1.62, -1.42)
	cam.look_at(Vector3(8.067, 1.52, 1.4275), Vector3.UP)
	print("cam fixed at ", cam.global_position)
	pass
