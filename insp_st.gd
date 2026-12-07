extends SceneTree
func meshes(n: Node, out: Array):
	if n is MeshInstance3D: out.append(n)
	for c in n.get_children(): meshes(c, out)
func _init():
	var nodes = JSON.parse_string(FileAccess.get_file_as_string("res://assets/station/nodes.json"))
	var rx := RegEx.create_from_string("ArcoSeparatorio|DriverCabin|CabezaTren|LateralTren|TechoTren|PuertasLaterales|BajosExterioresTren|AsientosInteriores|TechoInterior|SueloInterior|LateralesInteriores|PuertaDelantera|Ads_0|Plane_Black")
	var root := Node3D.new(); get_root().add_child(root)
	await process_frame
	var tot: AABB; var first := true; var tris := 0
	for i in 60:
		var nd = nodes[i]
		if rx.search(nd["name"]): continue
		var inst: Node3D = load("res://assets/station/p%02d.glb" % i).instantiate()
		root.add_child(inst)
		var ms := []; meshes(inst, ms)
		for m in ms:
			var a: AABB = m.global_transform * m.get_aabb()
			tot = a if first else tot.merge(a); first = false
			if i in [18,39,38,40,41,42,44,35]: print("P", i, " ", nd["name"], " ", a.position, a.size)
	print("TOTAL ", tot)
	quit()
