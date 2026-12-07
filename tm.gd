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
	var g := {}
	for m in ms:
		var a: AABB = m.global_transform * m.get_aabb()
		for i in m.mesh.get_surface_count():
			var mt = m.mesh.surface_get_material(i)
			var k := String(mt.resource_name) if mt != null else "-"
			if not g.has(k): g[k] = [0, a, 0]
			g[k][0] += 1; g[k][2] += m.mesh.surface_get_array_len(i)
			g[k][1] = g[k][1].merge(a)
	for k in g:
		var a: AABB = g[k][1]
		print("MT ", g[k][0], " verts ", g[k][2], " ", k, " x ", snappedf(a.position.x,0.1), "..", snappedf(a.end.x,0.1), " y ", snappedf(a.position.y,0.1), "..", snappedf(a.end.y,0.1), " z ", snappedf(a.position.z,0.1), "..", snappedf(a.end.z,0.1))
	quit()
