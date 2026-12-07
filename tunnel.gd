extends RefCounted
const K := 0.72/1450.0
const P := 15861.0*K
const XB := 4.2

const LAMPS := [Vector3(-3.18,3.98,-1.63), Vector3(-3.18,3.98,1.83), Vector3(3.19,3.98,-1.63), Vector3(3.19,3.98,1.83)]
static func chain_xf(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p != null:
		if p is Node3D: t = p.transform * t
		p = p.get_parent()
	return t

static func part_of(n: Node) -> String:
	var p := n
	while p:
		var s := String(p.name)
		if s in ["walls_low","pipes_low","decor_low","ground_low"]: return s
		p = p.get_parent()
	return ""

# returns {part: [ {arrays(baked, holder space), mat} ... ]}
static func bake(scene: PackedScene) -> Dictionary:
	var root: Node3D = scene.instantiate()
	# local inst transform like v6
	var wrap := Node3D.new()
	root.rotation.y = deg_to_rad(90)
	root.position = Vector3(0, -590*K, -592.5*K)
	root.scale = Vector3(K,K,K)
	wrap.add_child(root)
	var out := {}
	_walk(root, wrap, out)
	wrap.free()
	return out

static func _walk(n: Node, wrap: Node3D, out: Dictionary):
	for c in n.get_children(): _walk(c, wrap, out)
	if n is MeshInstance3D:
		var part := part_of(n)
		var xf := chain_xf(n)   # chain includes wrap
		var m: Mesh = n.mesh
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nv := PackedVector3Array(); nv.resize(v.size())
			for i in v.size(): nv[i] = xf * v[i]
			a[Mesh.ARRAY_VERTEX] = nv
			var b := xf.basis.orthonormalized()
			if a[Mesh.ARRAY_NORMAL] != null:
				var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var r := PackedVector3Array(); r.resize(nn.size())
				for i in nn.size(): r[i] = b * nn[i]
				a[Mesh.ARRAY_NORMAL] = r
			if a[Mesh.ARRAY_TANGENT] != null:
				var tt: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
				for i in range(0, tt.size(), 4):
					var tv := b * Vector3(tt[i], tt[i+1], tt[i+2])
					tt[i]=tv.x; tt[i+1]=tv.y; tt[i+2]=tv.z
				a[Mesh.ARRAY_TANGENT] = tt
			if not out.has(part): out[part] = []
			out[part].append({"arrays": a, "mat": m.surface_get_material(s)})

# filter triangles by predicate on centroid x; shift = x offset added to kept verts
static func slice_in(a: Array, xmin: float, xmax: float, shift: float) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var ok := true
		for q in 3:
			var x := v[idx[t+q]].x
			if x < xmin or x > xmax: ok = false
		if ok:
			keep.append(idx[t]); keep.append(idx[t+1]); keep.append(idx[t+2])
	return _reindex(a, keep, shift)

static func slice_small(a: Array, xmin: float, xmax: float, shift: float, maxedge: float) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var p0 := v[idx[t]]; var p1 := v[idx[t+1]]; var p2 := v[idx[t+2]]
		var cx := (p0.x+p1.x+p2.x)/3.0
		if cx >= xmin and cx < xmax and (p1-p0).cross(p2-p0).length()*0.5 < maxedge:
			keep.append(idx[t]); keep.append(idx[t+1]); keep.append(idx[t+2])
	return _reindex(a, keep, shift)

static func box_filter(a: Array, lo: Vector3, hi: Vector3, inside: bool) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var c := (v[idx[t]] + v[idx[t+1]] + v[idx[t+2]]) / 3.0
		var inb := c.x >= lo.x and c.x <= hi.x and c.y >= lo.y and c.y <= hi.y and c.z >= lo.z and c.z <= hi.z
		if inb == inside:
			keep.append(idx[t]); keep.append(idx[t+1]); keep.append(idx[t+2])
	return _reindex(a, keep, 0.0)

static func apply_ao(a: Array, mat: Material):
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var cols := PackedColorArray(); cols.resize(v.size())
	for i in v.size():
		var y := v[i].y
		var t := clampf((y - 0.6) / 1.8, 0.0, 1.0); t = t*t*(3.0-2.0*t)
		var ao := 0.58 + 0.42 * t
		# faint extra darkening toward the centre line seam region is not applied (keeps lamps/cables untouched)
		cols[i] = Color(ao, ao, ao, 1.0)
	a[Mesh.ARRAY_COLOR] = cols
	if mat is StandardMaterial3D: (mat as StandardMaterial3D).vertex_color_use_as_albedo = true

static func slice(a: Array, xmin: float, xmax: float, shift: float) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var cx := (v[idx[t]].x + v[idx[t+1]].x + v[idx[t+2]].x) / 3.0
		if cx >= xmin and cx < xmax:
			keep.append(idx[t]); keep.append(idx[t+1]); keep.append(idx[t+2])
	return _reindex(a, keep, shift)

static func _reindex(a: Array, keep: PackedInt32Array, shift: float) -> Array:
	var map := {}
	var out := []; out.resize(Mesh.ARRAY_MAX)
	var ov := PackedVector3Array(); var on := PackedVector3Array(); var ouv := PackedVector2Array(); var ot := PackedFloat32Array()
	var ii := PackedInt32Array()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nrm = a[Mesh.ARRAY_NORMAL]; var uv = a[Mesh.ARRAY_TEX_UV]; var tg = a[Mesh.ARRAY_TANGENT]
	for k in keep:
		if not map.has(k):
			map[k] = ov.size()
			ov.append(v[k] + Vector3(shift,0,0))
			if nrm != null: on.append(nrm[k])
			if uv != null: ouv.append(uv[k])
			if tg != null:
				for q in 4: ot.append(tg[k*4+q])
		ii.append(map[k])
	out[Mesh.ARRAY_VERTEX] = ov
	if nrm != null: out[Mesh.ARRAY_NORMAL] = on
	if uv != null: out[Mesh.ARRAY_TEX_UV] = ouv
	if tg != null: out[Mesh.ARRAY_TANGENT] = ot
	out[Mesh.ARRAY_INDEX] = ii
	return out

static func to_mesh(parts: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	for p in parts:
		var a: Array = p["arrays"]
		if (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() == 0: continue
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count()-1, p["mat"])
	return m

# Build the wide double-track tile meshes. Returns {"wide": ArrayMesh, "ground": ArrayMesh, crown_y}
static func build(scene: PackedScene) -> Dictionary:
	var baked := bake(scene)
	var wide_parts := []
	var ground_parts := []
	var rare_parts := []
	var core_parts := []
	var crown := -1e9
	for part in ["walls_low","pipes_low","decor_low"]:
		if not baked.has(part): continue
		for e in baked[part]:
			var a: Array = e["arrays"]
			var left := slice(a, -1e9, 0.0, 0.0)
			if part == "decor_low":
				var rb := box_filter(left, Vector3(-3.0, 0.45, 0.8), Vector3(-2.4, 1.15, 2.5), true)
				if (rb[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
					rare_parts.append({"arrays": rb, "mat": e["mat"]})
					left = box_filter(left, Vector3(-3.0, 0.45, 0.8), Vector3(-2.4, 1.15, 2.5), false)
			var right := slice(a, 0.0, 1e9, XB)
			if part != "pipes_low":
				apply_ao(left, e["mat"]); apply_ao(right, e["mat"])
			wide_parts.append({"arrays": left, "mat": e["mat"]})
			wide_parts.append({"arrays": right, "mat": e["mat"]})
			if part == "walls_low":
				for vv in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array): crown = max(crown, vv.y)
				# flat roof panel: UV fitted from crown vertices (affine in x,z)
				var vv0: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var uv0: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				var best := -1; var barea := 0.0
				var idx0: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for t in range(0, idx0.size(), 3):
					var p0 := vv0[idx0[t]]; var p1 := vv0[idx0[t+1]]; var p2 := vv0[idx0[t+2]]
					if min(p0.y, min(p1.y, p2.y)) > crown - 0.25 and max(p0.x, max(p1.x, p2.x)) < 0.6 and min(p0.x, min(p1.x, p2.x)) > -3.0:
						var ar: float = absf((p1.x-p0.x)*(p2.z-p0.z) - (p2.x-p0.x)*(p1.z-p0.z))
						if ar > barea: barea = ar; best = t
				if best >= 0:
					var q0 := vv0[idx0[best]]; var q1 := vv0[idx0[best+1]]; var q2 := vv0[idx0[best+2]]
					var u0 := uv0[idx0[best]]; var u1 := uv0[idx0[best+1]]; var u2 := uv0[idx0[best+2]]
					# solve uv = A*(x,z)+c from 3 points
					var dx1 := q1.x-q0.x; var dz1 := q1.z-q0.z; var dx2 := q2.x-q0.x; var dz2 := q2.z-q0.z
					var det := dx1*dz2 - dx2*dz1
					var du1 := u1-u0; var du2 := u2-u0
					var dudx := (du1*dz2 - du2*dz1)/det
					var dudz := (du2*dx1 - du1*dx2)/det
					var quad := []; quad.resize(Mesh.ARRAY_MAX)
					var pv := PackedVector3Array(); var pn := PackedVector3Array(); var puv := PackedVector2Array(); var pi := PackedInt32Array()
					var z0 := -P*0.5; var z1 := P*0.5
					for c in [Vector2(-0.3, z0), Vector2(XB+0.3, z0), Vector2(XB+0.3, z1), Vector2(-0.3, z1)]:
						pv.append(Vector3(c.x, crown - 0.02, c.y)); pn.append(Vector3(0,-1,0))
						puv.append(u0 + dudx*(c.x-q0.x) + dudz*(c.y-q0.z))
					pi.append_array(PackedInt32Array([0,2,1, 0,3,2]))
					quad[Mesh.ARRAY_VERTEX] = pv; quad[Mesh.ARRAY_NORMAL] = pn; quad[Mesh.ARRAY_TEX_UV] = puv; quad[Mesh.ARRAY_INDEX] = pi
					wide_parts.append({"arrays": quad, "mat": e["mat"]})
					print("ROOF tri fit area ", barea, " dudx ", dudx, " dudz ", dudz)
	for e0 in baked.get("ground_low", []):
		var gm0 = e0["mat"]
		if gm0 is StandardMaterial3D:
			gm0.roughness = 0.55
			gm0.metallic_specular = 0.7
	var fm := StandardMaterial3D.new()
	var rm := StandardMaterial3D.new(); rm.albedo_color = Color("aab0b6"); rm.metallic = 0.9; rm.roughness = 0.3
	for e in baked.get("ground_low", []):
		var ga: Array = e["arrays"]
		# track A: left side (incl. its outer ledge beam) + rail zone
		ground_parts.append({"arrays": slice(ga, -1e9, 1.5, 0.0), "mat": e["mat"]})
		# track B: rail zone + outer right ledge beam
		ground_parts.append({"arrays": slice(ga, -1.3, 1e9, XB), "mat": e["mat"]})
		core_parts.append({"arrays": slice(ga, -1.7, 1.5, 0.0), "mat": e["mat"]})
		core_parts.append({"arrays": slice(ga, -1.3, 1.7, XB), "mat": e["mat"]})
		for sgn in [-1.0, 1.0]:
			core_parts.append({"arrays": slice(ga, -0.55, 0.55, XB*0.5 + sgn*0.45), "mat": e["mat"]})
		var bar_a: Array = slice_in(ga, -1.5, -1.27, XB*0.5 + 1.38)
		var bv: PackedVector3Array = bar_a[Mesh.ARRAY_VERTEX]
		if bv.size() > 0 and DIVIDER:
			var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.36,0.37,0.36); dm.roughness = 1.0; dm.metallic_specular = 0.0
			core_parts.append({"arrays": bar_a, "mat": dm}); ground_parts.append({"arrays": bar_a, "mat": dm})
		elif not DIVIDER:
			core_parts.append({"arrays": bar_a, "mat": e["mat"]})
		# inner rail-bed copies fill the gap between the two beds
		for sgn in [-1.0, 1.0]:
			ground_parts.append({"arrays": slice(ga, -0.55, 0.55, XB*0.5 + sgn*0.45), "mat": e["mat"]})
		# centre divider: the original dark box-beam (orig x=-1.38, 0.19 wide, 0.19 tall), same piece at its original height
		if not DIVIDER:
			ground_parts.append({"arrays": slice_in(ga, -1.5, -1.27, XB*0.5 + 1.38), "mat": e["mat"]})
	return {"wide": to_mesh(wide_parts), "ground": to_mesh(ground_parts), "rare": to_mesh(rare_parts), "core": to_mesh(core_parts), "crown_y": crown}

const DIVIDER := true

static func fence_parts_add(parts: Array, arr: Array, mat: Material):
	parts.append({"arrays": arr, "mat": mat})

static func _box(a: Vector3, b: Vector3) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := [Vector3(a.x,a.y,a.z),Vector3(b.x,a.y,a.z),Vector3(b.x,b.y,a.z),Vector3(a.x,b.y,a.z),Vector3(a.x,a.y,b.z),Vector3(b.x,a.y,b.z),Vector3(b.x,b.y,b.z),Vector3(a.x,b.y,b.z)]
	var faces := [[0,2,1,0,3,2],[4,5,6,4,6,7],[0,4,7,0,7,3],[1,2,6,1,6,5],[3,7,6,3,6,2],[0,1,5,0,5,4]]
	for f in faces:
		for i in f: st.add_vertex(c[i])
	st.generate_normals()
	st.index()
	var m := st.commit()
	return m.surface_get_arrays(0)
