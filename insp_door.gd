extends Node3D
func _ready() -> void:
	_walk(get_parent())
	get_tree().quit()
func _walk(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh != null:
			var a: AABB = c.global_transform * c.get_aabb()
			var ctr: Vector3 = a.get_center()
			if ctr.x > 19.0 and ctr.x < 20.6 and absf(ctr.z) < 1.25 and ctr.y < 2.45:
				var mn := ""
				if c.material_override != null:
					mn = String(c.material_override.resource_name)
				else:
					var sm = c.get_surface_override_material(0)
					if sm != null:
						mn = String(sm.resource_name)
					elif c.mesh.get_surface_count() > 0:
						var m = c.mesh.surface_get_material(0)
						if m != null:
							mn = String(m.resource_name)
				print("%s | mat=%s | c=(%.2f,%.2f,%.2f) sz=(%.2f,%.2f,%.2f) vis=%s" % [String(c.name), mn, ctr.x, ctr.y, ctr.z, a.size.x, a.size.y, a.size.z, str(c.is_visible_in_tree())])
		_walk(c)
