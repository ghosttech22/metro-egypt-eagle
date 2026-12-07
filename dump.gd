extends SceneTree
func _init():
	var tr = load("res://assets/train_orig.glb").instantiate()
	root.add_child(tr)
	_w(tr)
	quit()
func _w(n):
	for c in n.get_children(): _w(c)
	if n is MeshInstance3D and n.mesh:
		var a: AABB = n.global_transform * n.get_aabb()
		for i in n.mesh.get_surface_count():
			var m = n.get_active_material(i)
			var nm = String(m.resource_name) if m else "none"
			var col = m.albedo_color if m is StandardMaterial3D else Color()
			var tex = (m is StandardMaterial3D and m.albedo_texture != null)
			if a.position.y > 1.0 and a.size.length() < 3.0 and not tex:
				print("S ", n.name, " ", nm, " ", col, " c=", a.get_center().snapped(Vector3(.1,.1,.1)), " sz=", a.size.snapped(Vector3(.1,.1,.1)))
