extends Node3D
func _ready() -> void:
	_walk(get_parent().get_node("Cab"))
	get_tree().quit()
func _walk(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh != null:
			var nm := String(c.name)
			var a: AABB = c.global_transform * c.get_aabb()
			var ctr: Vector3 = a.get_center()
			if absf(ctr.x - 8.067) < 0.95 and ctr.z > 1.30 and ctr.y < 2.35:
				var m = c.get_active_material(0)
				print("%s | %s | c=(%.2f,%.2f,%.2f) sz=(%.2f,%.2f,%.2f)" % [nm, String(m.resource_name) if m != null else "-", ctr.x, ctr.y, ctr.z, a.size.x, a.size.y, a.size.z])
		_walk(c)
