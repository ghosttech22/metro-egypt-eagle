extends Node3D
func _ready() -> void:
	_walk(get_parent().get_node("Cab"))
	get_tree().quit()
func _walk(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh != null:
			var nm := String(c.name)
			if nm.begins_with("dstk_") or nm.begins_with("dplate"):
				var a: AABB = c.global_transform * c.get_aabb()
				var ctr: Vector3 = a.get_center()
				if absf(ctr.x - 8.067) < 0.95:
					print("%s | c=(%.2f,%.2f,%.2f) | node_scale=%s | gscale=%s" % [nm, ctr.x, ctr.y, ctr.z, str(c.scale), str(c.global_transform.basis.get_scale())])
		_walk(c)
