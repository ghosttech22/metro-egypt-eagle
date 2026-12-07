extends Node3D
func _aabb(n: Node, acc: Array):
	if n is MeshInstance3D and n.mesh:
		var a: AABB = n.global_transform * n.get_aabb()
		acc[0] = a if acc[0] == null else acc[0].merge(a)
	for c in n.get_children(): _aabb(c, acc)
func _ready():
	var gs = load("res://cs/cairo-subway.glb")
	var t = gs.instantiate(); add_child(t)
	var acc := [null]; _aabb(t, acc)
	print("CSBB ", acc[0])
	var cnt := {}; var tris := 0; var n := 0; var mats := {}
	var st := [t]
	while st.size() > 0:
		var x: Node = st.pop_back()
		for c in x.get_children(): st.append(c)
		if x is MeshInstance3D and x.mesh:
			n += 1
			for i in x.mesh.get_surface_count():
				var m = x.mesh.surface_get_material(i)
				var k := String(m.resource_name) if m else "none"
				var arr = x.mesh.surface_get_arrays(i)
				var tt: int = (arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX] != null else arr[Mesh.ARRAY_VERTEX].size()) / 3
				mats[k] = mats.get(k, 0) + tt
				tris += tt
			var ab: AABB = x.global_transform * x.get_aabb()
			if ab.end.x > -16 and ab.position.x < 16:
				var mn := ""
				for i in x.mesh.get_surface_count():
					var m2 = x.mesh.surface_get_material(i); mn += (String(m2.resource_name) if m2 else "none") + ","
				print("ND %s|%s|%.1f,%.1f,%.1f|%.1f,%.1f,%.1f" % [x.name, mn, ab.position.x, ab.position.y, ab.position.z, ab.size.x, ab.size.y, ab.size.z])
	var seen := {}
	st = [t]
	while st.size() > 0:
		var x2: Node = st.pop_back()
		for c in x2.get_children(): st.append(c)
		if x2 is MeshInstance3D and x2.mesh:
			for i in x2.mesh.get_surface_count():
				var m3 = x2.mesh.surface_get_material(i)
				if m3 and not seen.has(m3.resource_name) and m3 is BaseMaterial3D:
					seen[m3.resource_name] = 1
					print("MAT ", m3.resource_name, " col ", m3.albedo_color, " tex ", m3.albedo_texture != null, " nrm ", m3.normal_texture != null, " metal ", m3.metallic, " rough ", m3.roughness, " vcol ", m3.vertex_color_use_as_albedo)
	print("CSN ", n, " tris ", tris)
	print("CSMATS ", mats)
	var cam := Camera3D.new(); add_child(cam)
	var e := OS.get_environment("CAM").split(",")
	var bb: AABB = acc[0]
	cam.fov = float(e[6]) if e.size() > 6 else 70.0
	cam.position = Vector3(float(e[0]), float(e[1]), float(e[2])); cam.look_at_from_position(cam.position, Vector3(float(e[3]), float(e[4]), float(e[5])))
	var dl := DirectionalLight3D.new(); dl.rotation_degrees = Vector3(-50, 30, 0); dl.light_energy = 0.6; add_child(dl)
	var we := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color(0.2, 0.2, 0.22)
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color(1, 1, 1); en.ambient_light_energy = 0.7; we.environment = en; add_child(we)
	await get_tree().create_timer(2.0).timeout
	for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUTF"))
	get_tree().quit()
