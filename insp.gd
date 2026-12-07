extends SceneTree
func dump(n: Node, d: int):
	var s := n.name + " " + n.get_class()
	if n is MeshInstance3D:
		var m: Mesh = n.mesh
		s += " surf=%d aabb=%s" % [m.get_surface_count(), str(m.get_aabb())]
		for i in m.get_surface_count():
			var mat = m.surface_get_material(i)
			s += "\n    s%d %s" % [i, mat.resource_name if mat else "nomat"]
	print("  ".repeat(d), s, " pos=", n.position if n is Node3D else "", " rot=", n.rotation_degrees if n is Node3D else "", " sc=", n.scale if n is Node3D else "")
	for c in n.get_children(): dump(c, d+1)
func _init():
	var n = load("res://assets/tube_orig.glb").instantiate()
	dump(n, 0)
	quit()
