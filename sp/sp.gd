extends Node3D
func _aabb(n: Node, acc: Array):
	if n is MeshInstance3D and n.mesh:
		var a: AABB = n.global_transform * n.get_aabb()
		acc[0] = a if acc[0] == null else acc[0].merge(a)
	for c in n.get_children(): _aabb(c, acc)
func _ready():
	var gs = load("res://sp/subway.glb")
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
			if false:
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
	var s3 := [t]
	while s3.size() > 0:
		var x4: Node = s3.pop_back()
		for c in x4.get_children(): s3.append(c)
		if x4 is MeshInstance3D and x4.mesh:
			for i in x4.mesh.get_surface_count():
				var m5 = x4.mesh.surface_get_material(i)
				if m5 and m5.resource_name == "metal":
					var a5: AABB = x4.global_transform * x4.get_aabb()
					var ar = x4.mesh.surface_get_arrays(i)
					print("METALND ", x4.name, " tris ", ar[Mesh.ARRAY_VERTEX].size() / 3, " ", a5)
	var s6 := [t]
	while s6.size() > 0:
		var x6: Node = s6.pop_back()
		for c in x6.get_children(): s6.append(c)
		if x6 is MeshInstance3D and x6.mesh:
			var a6: AABB = x6.global_transform * x6.get_aabb()
			var mn6 := ""
			var tr6 := 0
			for i in x6.mesh.get_surface_count():
				var m6 = x6.mesh.surface_get_material(i); mn6 += (String(m6.resource_name) if m6 else "") + ","
				var r6 = x6.mesh.surface_get_arrays(i); tr6 += r6[Mesh.ARRAY_INDEX].size() / 3
			print("ALLND %s|%s|%d|%.0f,%.0f,%.0f|%.0f,%.0f,%.0f" % [x6.name, mn6, tr6, a6.position.x, a6.position.y, a6.position.z, a6.size.x, a6.size.y, a6.size.z])
	print("CSN ", n, " tris ", tris)
	print("CSMATS ", mats)
	if OS.get_environment("CLEAN") == "1":
		var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.86, 0.84, 0.78); wm.roughness = 0.6; wm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.58, 0.64, 0.70); bm.roughness = 0.5
		var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.42, 0.42, 0.43); fm.roughness = 0.7
		var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.80, 0.80, 0.78); sm.metallic = 0.45; sm.roughness = 0.35
		var s2 := [t]
		while s2.size() > 0:
			var x3: Node = s2.pop_back()
			for c in x3.get_children(): s2.append(c)
			if x3 is MeshInstance3D and x3.mesh:
				for i in x3.mesh.get_surface_count():
					var m4 = x3.mesh.surface_get_material(i); var nm := String(m4.resource_name) if m4 else ""
					if nm == "walls" or nm == "Door__0": x3.set_surface_override_material(i, wm)
					elif nm == "bench": x3.set_surface_override_material(i, bm)
					elif nm == "floor": x3.set_surface_override_material(i, fm)
					elif nm in ["metal", "Bars", "metal_dark"]: x3.set_surface_override_material(i, sm)
	for q in get_children():
		pass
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
