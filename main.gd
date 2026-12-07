extends Node3D
const TunnelBuilder = preload("res://tunnel.gd")
const K := 0.72/1450.0
const P := 15861.0*K
const WIDE := 2.05
func _only(n: Node, keep: Array):
	for c in n.get_children():
		_only(c, keep)
	if n is MeshInstance3D:
		var p := n.get_parent()
		var ok := false
		while p:
			if keep.has(String(p.name)): ok = true
			p = p.get_parent()
		if not ok: n.visible = false
func trackY(s: float) -> float:
	if s < 1500.0: return -8.0
	if s < 1950.0: return -8.0 + (s-1500.0)/450.0*18.0
	return 10.0
var lamp_pool: Array = []
var mcam: Camera3D
var mspool: Array = []
var msl: Array = []
var mt := float(OS.get_environment("MSTART").to_int()) / 15.0
func _process(d: float):
	if (OS.get_environment("MOVIE") != "1" and OS.get_environment("MOVIE") != "2" and OS.get_environment("MOVIE") != "3" and OS.get_environment("MOVIE") != "4" and OS.get_environment("MOVIE") != "5") or mcam == null: return
	mt += 1.0/15.0
	if OS.get_environment("MOVIE") == "5":
		var ph := 0 if mt < 23.0 else 1
		var lt := mt if ph == 0 else mt - 23.0
		var pu := clampf(lt / 21.0, 0.0, 1.0)
		var yw5 := (4.0 if ph == 0 else -4.0) * sin(lt * TAU / 10.0)
		var pt5 := -1.0
		if lt >= 18.0:
			var f5 := clampf((lt - 18.0) / 4.0, 0.0, 1.0); f5 = f5 * f5 * (3.0 - 2.0 * f5)
			var y0 := (4.0 if ph == 0 else -4.0) * sin(18.0 * TAU / 10.0)
			yw5 = lerpf(y0, (-18.0 if ph == 0 else 20.0), f5); pt5 = lerpf(-1.0, -2.0, f5)
		var px := (float(OS.get_environment("PXR")) if OS.get_environment("PXR") != "" else 9.6) if ph == 0 else (float(OS.get_environment("PXL")) if OS.get_environment("PXL") != "" else -4.4)
		mcam.fov = 55.0
		mcam.position = Vector3(px + 0.02 * sin(lt * TAU / 5.0), -5.0 + 0.02 * sin(lt * TAU * 1.8), lerpf(-214.0, -242.0, pu))
		mcam.rotation_degrees = Vector3(pt5, yw5, 0)
	elif OS.get_environment("MOVIE") == "4":
		var wu4 := clampf(mt / 36.0, 0.0, 1.0); wu4 = wu4 * wu4 * (3.0 - 2.0 * wu4)
		var yw4 := 24.0 * sin(mt * TAU / 8.5)
		var pt4 := 3.0 + 2.0 * sin(mt * TAU / 6.0)
		if mt >= 30.0 and mt < 36.0:
			var f4 := (mt - 30.0) / 6.0; f4 = f4 * f4 * (3.0 - 2.0 * f4)
			yw4 = lerpf(24.0 * sin(30.0 * TAU / 8.5), 38.0, f4); pt4 = lerpf(pt4, 11.0, f4)
		elif mt >= 36.0 and mt < 42.0: yw4 = 38.0 + 5.0 * sin((mt - 36.0) * TAU / 5.0); pt4 = 11.0 + 1.5 * sin((mt - 36.0) * TAU / 4.0)
		elif mt >= 42.0:
			var g4 := clampf((mt - 42.0) / 3.0, 0.0, 1.0); yw4 = lerpf(38.0, 0.0, g4); pt4 = lerpf(11.0, 3.0, g4)
		var wk4 := 1.0 if mt < 36.0 else 0.0
		mcam.position = Vector3(1.0 + 0.04 * sin(mt * TAU / 5.0), -6.4 + 0.02 * sin(mt * TAU * 1.8) * wk4, lerpf(-212.0, -254.0, wu4))
		mcam.rotation_degrees = Vector3(pt4, yw4, 0)
	elif OS.get_environment("MOVIE") == "3":
		var wu := clampf(mt / 36.0, 0.0, 1.0); wu = wu * wu * (3.0 - 2.0 * wu)
		var yw := 22.0 * sin(mt * TAU / 8.5)
		if mt >= 30.0 and mt < 36.0: yw = lerpf(22.0 * sin(30.0 * TAU / 8.5), 55.0, (mt - 30.0) / 6.0)
		elif mt >= 36.0 and mt < 42.0: yw = 55.0 + 8.0 * sin((mt - 36.0) * TAU / 5.0)
		elif mt >= 42.0: yw = lerpf(55.0, 0.0, clampf((mt - 42.0) / 3.0, 0.0, 1.0))
		var walking := 1.0 if mt < 36.0 else 0.0
		mcam.position = Vector3(lerpf(0.3, -0.2, wu), -4.4 + 0.025 * sin(mt * TAU * 1.8) * walking, lerpf(-212.0, -256.0, wu))
		mcam.rotation_degrees = Vector3(2.0 + 2.0 * sin(mt * TAU / 6.0), yw, 0)
	elif OS.get_environment("MOVIE") == "2":
		var uu := clampf(mt / 22.0, 0.0, 1.0); uu = uu * uu * (3.0 - 2.0 * uu)
		var amp := 38.0 if mt < 22.0 else lerpf(38.0, 22.0, clampf((mt - 22.0) / 2.0, 0.0, 1.0))
		mcam.position = Vector3(1.0, -5.0, lerpf(-222.0, -262.0, uu))
		mcam.rotation_degrees = Vector3(3.0, amp * sin(mt * TAU / 10.0), 0)
	else:
		var u := clampf(mt / 6.0, 0.0, 1.0)
		mcam.position = Vector3(0.0, -8.0+2.7, lerpf(-185.0, -285.0, u))
		mcam.rotation_degrees = Vector3(0, 0, 0)
	var cz := mcam.position.z
	var arr := msl.duplicate()
	arr.sort_custom(func(a, b): return absf(a.z - cz) < absf(b.z - cz))
	for i in mspool.size():
		if i < arr.size(): mspool[i].position = arr[i] - Vector3(0, 0.4, 0)

func _place_lamps(cz: float):
	var cands := []
	var t0 := int(floor(-cz / P)) - 1
	for t in range(t0, t0 + 5):
		var sc := (t + 0.5) * P
		for l in TunnelBuilder.LAMPS:
			var wx: float = l.x + (TunnelBuilder.XB if l.x > 0 else 0.0)
			var inward := 0.35 if l.x < 0 else -0.35
			var pos := Vector3(wx + inward, -8.0 + 0.18 + l.y - 0.1, -sc + l.z)
			if pos.z < cz + 2.0: cands.append(pos)
	cands.sort_custom(func(a, b): return absf(a.z - cz) < absf(b.z - cz))
	for i in lamp_pool.size():
		if i < cands.size(): lamp_pool[i].position = cands[i]
func _ready():
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("e0d7c3")
	env.fog_enabled = true
	env.fog_light_color = Color("e0d7c3")
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 120.0
	env.fog_depth_end = 520.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cfd6e0")
	env.ambient_light_energy = 0.62
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.1
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.1
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.05
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var B = TunnelBuilder.build(load("res://assets/tube_orig.glb"))
	print("CROWN ", B["crown_y"], " wide surf ", B["wide"].get_surface_count(), " ground surf ", B["ground"].get_surface_count())
	var SZ := -250.0
	var TSH := float(OS.get_environment("TSH")) if OS.get_environment("TSH") != "" else 0.0
	var tris := 0
	for m in [B["wide"], B["ground"]]:
		for s in m.get_surface_count():
			var ix = m.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
			if ix != null: tris += ix.size()/3
	print("TILE TRIS ", tris)
	for s2 in B["wide"].get_surface_count():
		var a2: Array = B["wide"].surface_get_arrays(s2)
		var mt2 = B["wide"].surface_get_material(s2)
		var vs2: PackedVector3Array = a2[Mesh.ARRAY_VERTEX]
		var lo := Vector3(1e9,1e9,1e9); var hi := Vector3(-1e9,-1e9,-1e9)
		for v in vs2:
			lo = Vector3(minf(lo.x,v.x),minf(lo.y,v.y),minf(lo.z,v.z)); hi = Vector3(maxf(hi.x,v.x),maxf(hi.y,v.y),maxf(hi.z,v.z))
		print("WSURF ", s2, " ", (mt2.resource_name if mt2 else "-"), " tris ", (a2[Mesh.ARRAY_INDEX] as PackedInt32Array).size()/3, " lo ", lo, " hi ", hi)
	# tile runs: A side (toward start) begins at the station box end -200, B side begins at box end -270
	var centres_ground := []; var centres_wide := []
	for j in 26: centres_wide.append(SZ + 50.0 + TSH + (j+0.5)*P)
	for j in 30: centres_wide.append(SZ - 20.0 - TSH - (j+0.5)*P)
	var cores := [SZ - 20.0 - 0.0]
	for k in ["wide","ground"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = B[k]
		mm.instance_count = centres_wide.size()
		for i in centres_wide.size():
			mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -8.0+0.18, centres_wide[i])))
		if k == "wide" and OS.get_environment("PIPECUT") != "0":
			for ti in [0, 26]:
				mm.set_instance_transform(ti, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -8.0+0.18, centres_wide[ti])))
				var trm := _trim_pipes(B["wide"], 1.0 if ti == 26 else -1.0, float(OS.get_environment("PTRIM")) if OS.get_environment("PTRIM") != "" else 0.05)
				if OS.get_environment("BORELIFT") != "": trm = _lift_bore(trm, 1.0 if ti == 26 else -1.0, float(OS.get_environment("BORELIFT")))
				var tmi := MeshInstance3D.new(); tmi.mesh = trm; tmi.position = Vector3(0, -8.0+0.18, centres_wide[ti]); tmi.visible = OS.get_environment("HIDE0") != "1"; add_child(tmi)
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; add_child(mi)
	# inside the station box: rails/bed only, one core tile every P across the 70 m
	var cm := MultiMesh.new(); cm.transform_format = MultiMesh.TRANSFORM_3D; cm.mesh = B["core"]
	cm.instance_count = 9
	for i in 9:
		cm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -8.0+0.18, SZ + 50.0 - (i+0.5)*P)))
	var cmi := MultiMeshInstance3D.new(); cmi.multimesh = cm; add_child(cmi)
	# end caps: dark ring between the tube bore outline and the station hall cross-section, at both box ends
	var cc := Vector2(TunnelBuilder.XB*0.5, 1.8)
	var bins := PackedFloat32Array(); bins.resize(90)
	for s in B["wide"].get_surface_count():
		var vs: PackedVector3Array = B["wide"].surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for v in vs:
			if v.y < 0.2: continue
			var d := Vector2(v.x, v.y) - cc
			var bi := int(fposmod(d.angle(), TAU) / TAU * 90.0) % 90
			bins[bi] = maxf(bins[bi], d.length())
	var cv := PackedVector3Array(); var ci := PackedInt32Array()
	var ry := -8.0 + 0.18
	for bi in 90:
		var ang := (bi + 0.5) / 90.0 * TAU
		var rin: float = 1.0
		for dj in range(-1, 2): rin = maxf(rin, bins[(bi + dj + 90) % 90])
		rin -= 0.12
		var dir := Vector2(cos(ang), sin(ang))
		# outer point: rectangle +-8.5 wide, up to 6.5 above floor, down 0
		var tx := 12.0 / maxf(absf(dir.x), 0.001); var ty := (9.0 if dir.y > 0 else 3.2) / maxf(absf(dir.y), 0.001)
		var rout := minf(tx, ty)
		if dir.y < 0.1: rout = rin
		cv.append(Vector3(cc.x + dir.x*rin, ry + cc.y + dir.y*rin, 0)); cv.append(Vector3(cc.x + dir.x*rout, ry + cc.y + dir.y*rout, 0))
	for bi in 90:
		var a0 := bi*2; var b0 := ((bi+1)%90)*2
		ci.append_array(PackedInt32Array([a0, a0+1, b0, b0, a0+1, b0+1]))
	var capm := ArrayMesh.new(); var ca: Array = []; ca.resize(Mesh.ARRAY_MAX)
	ca[Mesh.ARRAY_VERTEX] = cv; ca[Mesh.ARRAY_INDEX] = ci
	var cn := PackedVector3Array(); for i in cv.size(): cn.append(Vector3(0,0,1))
	ca[Mesh.ARRAY_NORMAL] = cn
	capm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ca)
	var capmat := StandardMaterial3D.new(); capmat.albedo_color = Color(0.22, 0.22, 0.21); capmat.roughness = 0.95; capmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	capm.surface_set_material(0, capmat)
	for zc in ([] if OS.get_environment("NOCAP") != "0" else [SZ + 50.0 + TSH - 0.02, SZ - 20.0 - TSH + 0.02]):
		var cmi2 := MeshInstance3D.new(); cmi2.mesh = capm; cmi2.position = Vector3(0, 0, zc); add_child(cmi2)
	var rm2 := MultiMesh.new(); rm2.transform_format = MultiMesh.TRANSFORM_3D; rm2.mesh = B["rare"]
	var rare_t := []
	var tt := 3
	while tt < 30:
		rare_t.append(tt); tt += [5, 8, 6, 11, 7][rare_t.size() % 5]
	rm2.instance_count = rare_t.size()
	for i in rare_t.size():
		rm2.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -8.0+0.18, SZ + 50.0 + (rare_t[i]+0.5)*P)))
	var rmi := MultiMeshInstance3D.new(); rmi.multimesh = rm2; add_child(rmi)
	var st = preload("res://station.gd").build(float(OS.get_environment("SHIFT")) if OS.get_environment("SHIFT") != "" else 2.8, 60)
	st.rotation_degrees = Vector3(0, 90, 0)
	st.position = Vector3(TunnelBuilder.XB, -6.85, SZ)
	add_child(st)
	if OS.get_environment("MEASURE") == "1":
		var pts := []
		for zz in [-216.0, -226.0, -246.0, -256.0]:
			for xx in [8.7, 9.2, 9.6, 10.0, 10.2, 10.3, 10.4, -2.0, -3.0, -5.0, -5.5, -6.0, -7.0]: pts.append(Vector2(xx, zz))
		var meshes := []
		var stk := [st]
		while stk.size() > 0:
			var nn: Node = stk.pop_back()
			for c in nn.get_children(): stk.append(c)
			if nn is MeshInstance3D and nn.mesh and nn.visible: meshes.append(nn)
		print("MESHES ", meshes.size())
		for p in pts:
			var hits := []
			for mi in meshes:
				var xf: Transform3D = mi.global_transform
				var f: PackedVector3Array = mi.mesh.get_faces()
				for k in range(0, f.size(), 3):
					var a: Vector3 = xf * f[k]; var b: Vector3 = xf * f[k+1]; var c2: Vector3 = xf * f[k+2]
					var o := Vector3(p.x, 100.0, p.y)
					var r = Geometry3D.ray_intersects_triangle(o, Vector3.DOWN, a, b, c2)
					if r != null: hits.append(snappedf(r.y, 0.05))
			hits.sort()
			var u := []
			for h in hits:
				if u.is_empty() or absf(u[-1] - h) > 0.04: u.append(h)
			print("HITS ", p, " ", u)
		get_tree().quit()
		return
	# filler above the end wall: closes the gap between wall top and tube crown (tunnel side showed sky)
	var gapq := MeshInstance3D.new(); var gapm := QuadMesh.new(); gapm.size = Vector2(0.14, 3.0) if OS.get_environment("NOMIRROR") != "1" else Vector2(14.0, 1.2)
	var gapmat := StandardMaterial3D.new(); gapmat.albedo_color = Color(0.17, 0.17, 0.16); gapmat.roughness = 1.0; gapmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	gapm.material = gapmat; gapq.mesh = gapm; gapq.position = Vector3(2.05, -1.55, SZ - (20.02 if OS.get_environment("NOMIRROR") == "1" else 19.97)); if OS.get_environment("NOSLIT") != "1": add_child(gapq)
	var spool := []
	for i in (0 if OS.get_environment("NOLAMP") == "1" else 8):
		var o := OmniLight3D.new(); o.light_color = Color("fff3c8"); o.light_energy = 3.0; o.omni_range = 14.0; o.omni_attenuation = 1.2
		add_child(o); spool.append(o)
	var sl := []
	for l in preload("res://station.gd").LAMPS:
		sl.append(st.global_transform * l)
	var cp := Vector3(0, 0, 0)
	cp.z = float(OS.get_environment("VIEW").split(",")[2]) if OS.get_environment("VIEW") != "" else (float(OS.get_environment("CAMZ")) if OS.get_environment("CAMZ") != "" else 1.0)
	sl.sort_custom(func(a, b): return absf(a.z - cp.z) < absf(b.z - cp.z))
	for i in spool.size():
		if i < sl.size(): spool[i].position = sl[i] - Vector3(0, 0.4, 0)
	mspool = spool; msl = sl.duplicate()
	var cam := Camera3D.new()
	cam.fov = (float(OS.get_environment("FOVV")) if OS.get_environment("FOVV") != "" else 68.0); cam.near = 0.1; cam.far = 700
	cam.position = Vector3(0, -8.0+2.7, 1.0)
	if OS.get_environment("CAMZ") != "": cam.position.z = float(OS.get_environment("CAMZ"))
	if OS.get_environment("CLOSEUP") == "1":
		cam.position = Vector3(0.0, -8.0+1.2, float(OS.get_environment("CAMZ")) if OS.get_environment("CAMZ") != "" else -3.0); cam.rotation_degrees = Vector3(-14, 50, 0)
	if OS.get_environment("VIEW") != "":
		var vp := OS.get_environment("VIEW").split(",")
		cam.position = Vector3(float(vp[0]), float(vp[1]), float(vp[2])); cam.rotation_degrees = Vector3(float(vp[4]), float(vp[3]), 0)
	mcam = cam
	add_child(cam)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50,30,0); sun.light_energy = 0.35; add_child(sun)
	var hl := OmniLight3D.new(); hl.light_color = Color("fff1d8"); hl.light_energy = 3.5; hl.omni_range = 90.0; hl.omni_attenuation = 1.2; hl.position = Vector3(0, 0.3, -1); cam.add_child(hl)
	# lamp haze: additive soft glow sprites at every real lamp position + far tunnel-end glow
	var gimg := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for yy in 64:
		for xx in 64:
			var d := Vector2(xx-31.5, yy-31.5).length()/32.0
			var a := clampf(1.0-d, 0.0, 1.0); a = a*a*a
			gimg.set_pixel(xx, yy, Color(1,1,1,a))
	var gtex := ImageTexture.create_from_image(gimg)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_texture = gtex; gm.albedo_color = Color(1.0, 0.86, 0.6, 0.28)
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gm.no_depth_test = false; gm.disable_receive_shadows = true
	var q := QuadMesh.new(); q.size = Vector2(1.1, 1.1); q.material = gm
	var gmm := MultiMesh.new(); gmm.transform_format = MultiMesh.TRANSFORM_3D; gmm.mesh = q
	gmm.instance_count = 60 * TunnelBuilder.LAMPS.size()
	var gi := 0
	for t in centres_wide.size():
		var sc: float = -centres_wide[t]
		for l in TunnelBuilder.LAMPS:
			var wx: float = l.x + (TunnelBuilder.XB if l.x > 0 else 0.0)
			var inward := 0.3 if l.x < 0 else -0.3
			var hy: float = 0.0
			if (t == 0 or t == 26) and OS.get_environment("BORELIFT") != "":
				var wsg: float = 1.0 if t == 26 else -1.0
				var dd: float = P * 0.5 - l.z * wsg
				hy = float(OS.get_environment("BORELIFT")) * (1.0 - smoothstep(0.0, P, clampf(dd, 0.0, P))) * smoothstep(3.38, 4.38, l.y)
			gmm.set_instance_transform(gi, Transform3D(Basis(), Vector3(wx + inward, -8.0 + 0.18 + l.y - 0.1 + hy, -sc + l.z)))
			gi += 1
	var gmi := MultiMeshInstance3D.new(); gmi.multimesh = gmm; gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(gmi)
	if OS.get_environment("NOSTHAZE") != "1":
		var q2 := QuadMesh.new(); q2.size = Vector2(1.5, 1.5); q2.material = gm
		var sm := MultiMesh.new(); sm.transform_format = MultiMesh.TRANSFORM_3D; sm.mesh = q2
		sm.instance_count = sl.size()
		for k in sl.size():
			sm.set_instance_transform(k, Transform3D(Basis(), sl[k] - Vector3(0, 0.15, 0)))
		var smi := MultiMeshInstance3D.new(); smi.multimesh = sm; smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(smi)
	var far := MeshInstance3D.new(); var wfill := QuadMesh.new(); wfill.size = Vector2(60, 40)
	var fm := gm.duplicate(); fm.albedo_color = Color(1.0, 0.95, 0.8, 0.9); fm.fixed_size = false; wfill.material = fm
	far.mesh = wfill; far.position = Vector3(TunnelBuilder.XB*0.5, -8.0+3.0, -59.0*P); add_child(far)
	lamp_pool = []
	for i in 8:
		var o := OmniLight3D.new(); o.light_color = Color("fff0d0"); o.light_energy = 4.0; o.omni_range = 12.0; o.omni_attenuation = 1.3
		add_child(o); lamp_pool.append(o)
	_place_lamps(0.0)
	if OS.get_environment("MOVIE") != "": return
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/shot1.png" if OS.get_environment("OUT") == "" else OS.get_environment("OUT")) if false else img.save_png("/tmp/shot1.png" if OS.get_environment("CLOSEUP") != "1" else "/tmp/shotc.png")
	print("DRAWCALLS ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " PRIMS ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()

func _trim_pipes(src: ArrayMesh, wall_sign: float, cut: float) -> ArrayMesh:
	var out := ArrayMesh.new()
	var lim := P * 0.5 - cut
	var clip := OS.get_environment("PCLIP") != "0"
	for si in src.get_surface_count():
		var a: Array = src.surface_get_arrays(si)
		var mt = src.surface_get_material(si)
		if mt != null and mt.resource_name == "pipes":
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var hn := nrm.size() == v.size(); var hu := uvs.size() == v.size(); var ht := tg.size() == v.size() * 4
			var nv := PackedVector3Array(); var nn := PackedVector3Array(); var nu := PackedVector2Array(); var nt := PackedFloat32Array(); var ni := PackedInt32Array()
			if OS.get_environment("RINGDBG") == "1" and wall_sign > 0:
				var hh := {}
				for t in range(0, idx.size(), 3):
					var c3 := (v[idx[t]] + v[idx[t+1]] + v[idx[t+2]]) / 3.0
					var dz: float = P * 0.5 - c3.z
					if dz >= 0.0 and dz < 4.5:
						var kk := Vector3(snappedf(c3.x, 0.5), snappedf(c3.y, 0.5), snappedf(dz, 0.5))
						hh[kk] = hh.get(kk, 0) + 1
				var ks := hh.keys(); ks.sort()
				for kk in ks: print("RING ", kk, " ", hh[kk])
			for t in range(0, idx.size(), 3):
				var poly: Array = []
				for q in 3:
					var k: int = idx[t+q]
					poly.append([v[k], nrm[k] if hn else Vector3.UP, uvs[k] if hu else Vector2.ZERO, [tg[k*4], tg[k*4+1], tg[k*4+2], tg[k*4+3]] if ht else [0.0, 0.0, 0.0, 1.0]])
				var res: Array = []
				if OS.get_environment("OUTX") != "0":
					var cx := ((poly[0][0] as Vector3).x + (poly[1][0] as Vector3).x + (poly[2][0] as Vector3).x) / 3.0
					var cdz := P * 0.5 - ((poly[0][0] as Vector3).z + (poly[1][0] as Vector3).z + (poly[2][0] as Vector3).z) / 3.0 * 1.0
					if wall_sign < 0: cdz = P * 0.5 + ((poly[0][0] as Vector3).z + (poly[1][0] as Vector3).z + (poly[2][0] as Vector3).z) / 3.0
					if (cx <= -2.9 or cx >= 7.4) and cdz < 4.6: continue
				if clip:
					for e in 3:
						var p0: Array = poly[e]; var p1: Array = poly[(e+1)%3]
						var in0: bool = (p0[0] as Vector3).z * wall_sign <= lim
						var in1: bool = (p1[0] as Vector3).z * wall_sign <= lim
						if in0: res.append(p0)
						if in0 != in1:
							var z0: float = (p0[0] as Vector3).z * wall_sign; var z1: float = (p1[0] as Vector3).z * wall_sign
							var f := (lim - z0) / (z1 - z0)
							var tt: Array = []
							for c in 4: tt.append(lerpf((p0[3] as Array)[c], (p1[3] as Array)[c], f))
							res.append([(p0[0] as Vector3).lerp(p1[0], f), ((p0[1] as Vector3).lerp(p1[1], f)).normalized(), (p0[2] as Vector2).lerp(p1[2], f), tt])
				else:
					var cz := ((poly[0][0] as Vector3).z + (poly[1][0] as Vector3).z + (poly[2][0] as Vector3).z) / 3.0
					if cz * wall_sign <= lim: res = poly
				if res.size() < 3: continue
				for m in range(1, res.size() - 1):
					for pp in [res[0], res[m], res[m+1]]:
						ni.append(nv.size()); nv.append(pp[0]); nn.append(pp[1]); nu.append(pp[2])
						for c in 4: nt.append((pp[3] as Array)[c])
			a[Mesh.ARRAY_VERTEX] = nv
			if hn: a[Mesh.ARRAY_NORMAL] = nn
			if hu: a[Mesh.ARRAY_TEX_UV] = nu
			if ht: a[Mesh.ARRAY_TANGENT] = nt
			a[Mesh.ARRAY_INDEX] = ni
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(out.get_surface_count()-1, mt)
	return out

func _lift_bore(src: ArrayMesh, wall_sign: float, h: float) -> ArrayMesh:
	var out := ArrayMesh.new()
	var y0 := 3.38
	var yw := float(OS.get_environment("BOREY")) if OS.get_environment("BOREY") != "" else 1.0
	for si in src.get_surface_count():
		var a: Array = src.surface_get_arrays(si)
		var mt = src.surface_get_material(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nv := PackedVector3Array(); nv.resize(v.size())
		for k in v.size():
			var p := v[k]
			var d: float = P * 0.5 - p.z * wall_sign
			var wd: float = 1.0 - smoothstep(0.0, P, clampf(d, 0.0, P))
			var wy: float = smoothstep(y0, y0 + yw, p.y)
			p.y += h * wd * wy
			nv[k] = p
		a[Mesh.ARRAY_VERTEX] = nv
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(out.get_surface_count()-1, mt)
	return out
