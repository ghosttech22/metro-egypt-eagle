extends SceneTree
func walk(n: Node, out: Array):
	if n is MeshInstance3D: out.append(n)
	for c in n.get_children(): walk(c, out)
func _init():
	var tr = load("res://assets/train_orig.glb").instantiate()
	get_root().add_child(tr)
	await process_frame
	var ms := []
	walk(tr, ms)
	print("NMESH ", ms.size())
	for m in ms:
		var a: AABB = m.global_transform * m.get_aabb()
		if a.position.z > -1.2 or a.position.x > -9.0 or a.end.x < -17.0: continue
		var mats := []
		for i in m.mesh.get_surface_count():
			var mt = m.mesh.surface_get_material(i)
			mats.append(String(mt.resource_name) if mt != null else "-")
		print("TN ", m.name, " par ", m.get_parent().name, " x ", snappedf(a.position.x, 0.01), "..", snappedf(a.end.x, 0.01), " y ", snappedf(a.position.y, 0.01), "..", snappedf(a.end.y, 0.01), " z ", snappedf(a.position.z, 0.01), "..", snappedf(a.end.z, 0.01), " ", mats)
	quit()
