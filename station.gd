extends RefCounted
# Builds the original station (train + old rails removed), baked into root space, with the left track
# group (model z < ZC) moved +SHIFT toward the right track so spacing becomes 4.2 m instead of 7.0 m.
const ZC := -3.5
const BOX0 := -49.975
const BOX1 := 20.025
const EXCL := "ArcoSeparatorio|DriverCabin|CabezaTren|LateralTren|TechoTren|PuertasLaterales|BajosExterioresTren|AsientosInteriores|TechoInterior|SueloInterior|LateralesInteriores|PuertaDelantera|Plane_Black"
const OLD_RAILS := ["Vias_LP_Vias_0"]
static func _collect(n: Node, xf: Transform3D, out: Array):
	if n is Node3D: xf = xf * (n as Node3D).transform
	if n is MeshInstance3D: out.append([n, xf])
	for c in n.get_children(): _collect(c, xf, out)
static var LAMPS: Array = []
static var ZH := {}
static var ROCK: StandardMaterial3D = null
static func _add_lamp(p: Vector3):
	for l in LAMPS:
		if (l - p).length() < 1.6: return
	LAMPS.append(p)
static var PIPEIN := float(OS.get_environment("PIPEIN") if OS.get_environment("PIPEIN") != "" else "0.3")
static var CEIL := float(OS.get_environment("CEIL")) if OS.get_environment("CEIL") != "" else 0.0
const CUTY := 2.4137
static func _uvshift(p: Array, u: Array) -> Vector2:
	var e1: Vector3 = p[1] - p[0]; var e2: Vector3 = p[2] - p[0]
	var n := e1.cross(e2)
	if n.length() < 1e-9: return Vector2.ZERO
	var nn := n.normalized()
	var v := Vector3(0, CEIL, 0)
	var vp := v - nn * nn.dot(v)
	var e11 := e1.dot(e1); var e12 := e1.dot(e2); var e22 := e2.dot(e2)
	var det := e11 * e22 - e12 * e12
	if absf(det) < 1e-12: return Vector2.ZERO
	var a := (vp.dot(e1) * e22 - vp.dot(e2) * e12) / det
	var b := (e11 * vp.dot(e2) - e12 * vp.dot(e1)) / det
	return a * (u[1] - u[0]) + b * (u[2] - u[0])
static func _clipy(poly: Array, keep_below: bool) -> Array:
	var out := []
	for a in poly.size():
		var A: Array = poly[a]; var B: Array = poly[(a + 1) % poly.size()]
		var ain: bool = (A[0].y <= CUTY) if keep_below else (A[0].y >= CUTY)
		var bin: bool = (B[0].y <= CUTY) if keep_below else (B[0].y >= CUTY)
		if ain: out.append(A)
		if ain != bin:
			var f: float = (CUTY - A[0].y) / (B[0].y - A[0].y)
			out.append([A[0].lerp(B[0], f), A[1].lerp(B[1], f).normalized(), A[2].lerp(B[2], f)])
	return out
static func _raise(vv: PackedVector3Array, vn: PackedVector3Array, vu: PackedVector2Array, stretch: bool) -> Array:
	var ov := PackedVector3Array(); var on := PackedVector3Array(); var ou := PackedVector2Array()
	var hasu: bool = vu.size() == vv.size()
	var lift := Vector3(0, CEIL, 0)
	for t in range(0, vv.size(), 3):
		var p := [vv[t], vv[t+1], vv[t+2]]
		var nr := [vn[t], vn[t+1], vn[t+2]]
		var u := [vu[t], vu[t+1], vu[t+2]] if hasu else [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
		var nab := 0
		for k in 3:
			if p[k].y > CUTY: nab += 1
		if not stretch:
			var cy: float = (p[0].y + p[1].y + p[2].y) / 3.0
			var d: Vector3 = lift if cy > CUTY else Vector3.ZERO
			for k in 3:
				ov.append(p[k] + d); on.append(nr[k]); ou.append(u[k])
			continue
		var cnt_below := 0
		for k in 3:
			if p[k].y <= CUTY: cnt_below += 1
		if cnt_below == 3:
			for k in 3:
				ov.append(p[k]); on.append(nr[k]); ou.append(u[k])
			continue
		var sh: Vector2 = _uvshift(p, u) if hasu else Vector2.ZERO
		if cnt_below == 0:
			for k in 3:
				ov.append(p[k] + lift); on.append(nr[k]); ou.append(u[k] + sh)
			continue
		var poly := [[p[0], nr[0], u[0]], [p[1], nr[1], u[1]], [p[2], nr[2], u[2]]]
		var low := _clipy(poly, true)
		var up := _clipy(poly, false)
		for j in range(1, low.size() - 1):
			for q in [low[0], low[j], low[j + 1]]:
				ov.append(q[0]); on.append(q[1]); ou.append(q[2])
		for j in range(1, up.size() - 1):
			for q in [up[0], up[j], up[j + 1]]:
				ov.append(q[0] + lift); on.append(q[1]); ou.append(q[2] + sh)
		# strip between the cut edge and its lifted copy
		var cuts := []
		for q in low:
			if absf(q[0].y - CUTY) < 1e-5: cuts.append(q)
		if cuts.size() >= 2:
			var c1: Array = cuts[0]; var c2: Array = cuts[1]
			var tri_n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
			var quad := [[c1[0], c1[1], c1[2]], [c2[0], c2[1], c2[2]], [c2[0] + lift, c2[1], c2[2] + sh], [c1[0] + lift, c1[1], c1[2] + sh]]
			var gn: Vector3 = (quad[1][0] - quad[0][0]).cross(quad[2][0] - quad[0][0])
			var order := [0, 1, 2, 0, 2, 3]
			if gn.dot(tri_n) < 0.0: order = [0, 2, 1, 0, 3, 2]
			for oi in order:
				ov.append(quad[oi][0]); on.append(quad[oi][1]); ou.append(quad[oi][2])
	var oi2 := PackedInt32Array(); oi2.resize(ov.size())
	for k in ov.size(): oi2[k] = k
	return [ov, on, ou if hasu else PackedVector2Array(), oi2]

static var PLAT := OS.get_environment("PLAT")
# ops: [outer_sign, cutA, width, remove]  (insert: outer side shifts away by width; remove: strip [cutA, cutA+o*width] deleted, outer shifts toward centre)
static func _zops() -> Array:
	if PLAT == "A": return [[1.0, 4.5, 1.0, true, 0.0], [-1.0, -8.4, 1.0, true, 0.0]]
	if PLAT == "B": return [[1.0, 4.983, 1.0, false, 0.831], [-1.0, -8.8735, 1.0, false, 0.831]]
	return []
static func _uvsv(p: Array, u: Array, v: Vector3) -> Vector2:
	var e1: Vector3 = p[1] - p[0]; var e2: Vector3 = p[2] - p[0]
	var n := e1.cross(e2)
	if n.length() < 1e-9: return Vector2.ZERO
	var nn := n.normalized()
	var vp := v - nn * nn.dot(v)
	var e11 := e1.dot(e1); var e12 := e1.dot(e2); var e22 := e2.dot(e2)
	var det := e11 * e22 - e12 * e12
	if absf(det) < 1e-12: return Vector2.ZERO
	var a := (vp.dot(e1) * e22 - vp.dot(e2) * e12) / det
	var b := (e11 * vp.dot(e2) - e12 * vp.dot(e1)) / det
	return a * (u[1] - u[0]) + b * (u[2] - u[0])
static func _clipz(poly: Array, c: float, o: float, keep_outer: bool) -> Array:
	var out := []
	for a in poly.size():
		var A: Array = poly[a]; var B: Array = poly[(a + 1) % poly.size()]
		var da: float = o * (A[0].z - c); var db: float = o * (B[0].z - c)
		var ain: bool = (da >= 0.0) if keep_outer else (da <= 0.0)
		var bin: bool = (db >= 0.0) if keep_outer else (db <= 0.0)
		if ain: out.append(A)
		if ain != bin:
			var f: float = (c - A[0].z) / (B[0].z - A[0].z)
			out.append([A[0].lerp(B[0], f), A[1].lerp(B[1], f).normalized(), A[2].lerp(B[2], f)])
	return out
static func _zop(vv: PackedVector3Array, vn: PackedVector3Array, vu: PackedVector2Array, clip: bool, op: Array, repl: bool = false) -> Array:
	var o: float = op[0]; var cA: float = op[1]; var w: float = op[2]; var rem: bool = op[3]
	var cB: float = cA + o * w if rem else cA
	var s: float = -o * w if rem else o * w
	var sv := Vector3(0, 0, s)
	var ov := PackedVector3Array(); var on := PackedVector3Array(); var ou := PackedVector2Array()
	var hasu: bool = vu.size() == vv.size()
	for t in range(0, vv.size(), 3):
		var p := [vv[t], vv[t+1], vv[t+2]]
		var nr := [vn[t], vn[t+1], vn[t+2]]
		var u := [vu[t], vu[t+1], vu[t+2]] if hasu else [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
		if not clip:
			var cz: float = (p[0].z + p[1].z + p[2].z) / 3.0
			var outer: bool = o * (cz - (cA + cB) * 0.5) > 0.0
			for k in 3:
				ov.append(p[k] + (sv if outer else Vector3.ZERO)); on.append(nr[k]); ou.append(u[k])
			continue
		if repl and not rem:
			var Lw: float = op[4]
			var poly0 := [[p[0], nr[0], u[0]], [p[1], nr[1], u[1]], [p[2], nr[2], u[2]]]
			var inner := _clipz(poly0, cA, o, false)
			var outer_p := _clipz(poly0, cA, o, true)
			var win := _clipz(outer_p, cA + o * Lw, o, false)
			var win2 := _clipz(outer_p, cA + o * (w - Lw), o, false)
			var parts := [[inner, 0.0], [win, 0.0], [win2, o * Lw], [outer_p, o * w]]
			for pr in parts:
				var pl: Array = pr[0]
				for j in range(1, pl.size() - 1):
					for q in [pl[0], pl[j], pl[j + 1]]:
						ov.append(q[0] + Vector3(0, 0, pr[1])); on.append(q[1]); ou.append(q[2])
			continue
		var nin := 0; var nout := 0
		for k in 3:
			if o * (p[k].z - cA) <= 0.0: nin += 1
			if o * (p[k].z - cB) >= 0.0: nout += 1
		if nin == 3:
			for k in 3:
				ov.append(p[k]); on.append(nr[k]); ou.append(u[k])
			continue
		var sh: Vector2 = _uvsv(p, u, sv) if hasu else Vector2.ZERO
		if nout == 3:
			for k in 3:
				ov.append(p[k] + sv); on.append(nr[k]); ou.append(u[k] + sh)
			continue
		var poly := [[p[0], nr[0], u[0]], [p[1], nr[1], u[1]], [p[2], nr[2], u[2]]]
		var low := _clipz(poly, cA, o, false)
		var up := _clipz(poly, cB, o, true)
		for j in range(1, low.size() - 1):
			for q in [low[0], low[j], low[j + 1]]:
				ov.append(q[0]); on.append(q[1]); ou.append(q[2])
		for j in range(1, up.size() - 1):
			for q in [up[0], up[j], up[j + 1]]:
				ov.append(q[0] + sv); on.append(q[1]); ou.append(q[2] + sh)
		if not rem:
			var cuts := []
			for q in low:
				if absf(q[0].z - cA) < 1e-5: cuts.append(q)
			if cuts.size() >= 2:
				var c1: Array = cuts[0]; var c2: Array = cuts[1]
				var tri_n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
				var quad := [[c1[0], c1[1], c1[2]], [c2[0], c2[1], c2[2]], [c2[0] + sv, c2[1], c2[2] + sh], [c1[0] + sv, c1[1], c1[2] + sh]]
				var gn: Vector3 = (quad[1][0] - quad[0][0]).cross(quad[2][0] - quad[0][0])
				var order := [0, 1, 2, 0, 2, 3]
				if gn.dot(tri_n) < 0.0: order = [0, 2, 1, 0, 3, 2]
				for oi in order:
					ov.append(quad[oi][0]); on.append(quad[oi][1]); ou.append(quad[oi][2])
	return [ov, on, ou if hasu else PackedVector2Array()]
static func _affuv(vv: PackedVector3Array, vu: PackedVector2Array, p: Vector2, sp: Vector2) -> Vector2:
	for t in range(0, vv.size(), 3):
		if vv[t].x < 17.0 and vv[t+1].x < 17.0 and vv[t+2].x < 17.0: continue
		var a := Vector2(vv[t].z, vv[t].y); var b := Vector2(vv[t+1].z, vv[t+1].y); var c := Vector2(vv[t+2].z, vv[t+2].y)
		var d := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
		if absf(d) < 1e-6: continue
		var l1 := ((b.y - c.y) * (sp.x - c.x) + (c.x - b.x) * (sp.y - c.y)) / d
		var l2 := ((c.y - a.y) * (sp.x - c.x) + (a.x - c.x) * (sp.y - c.y)) / d
		var l3 := 1.0 - l1 - l2
		if l1 < 0.0 or l2 < 0.0 or l3 < 0.0: continue
		var q1 := ((b.y - c.y) * (p.x - c.x) + (c.x - b.x) * (p.y - c.y)) / d
		var q2 := ((c.y - a.y) * (p.x - c.x) + (a.x - c.x) * (p.y - c.y)) / d
		var res := vu[t] * q1 + vu[t+1] * q2 + vu[t+2] * (1.0 - q1 - q2)
		if OS.get_environment("PTDBG") == "1": print("AFF tri ", a, b, c, " uv ", vu[t], vu[t+1], vu[t+2])
		return res
	return Vector2(0.1, 0.8)
static func _rock() -> StandardMaterial3D:
	if ROCK != null: return ROCK
	var nodes = JSON.parse_string(FileAccess.get_file_as_string("res://assets/station/nodes.json"))
	for i in nodes.size():
		if String(nodes[i]["name"]).begins_with("ParedTunel"):
			var inst: Node = load("res://assets/station/p%02d.glb" % i).instantiate()
			var ms := []
			_collect(inst, Transform3D.IDENTITY, ms)
			var m0: Material = (ms[0][0] as MeshInstance3D).mesh.surface_get_material(0)
			ROCK = (m0 as StandardMaterial3D).duplicate() as StandardMaterial3D
			ROCK.cull_mode = BaseMaterial3D.CULL_DISABLED
			inst.free()
			break
	return ROCK
static func _mirx(src: ArrayMesh) -> ArrayMesh:
	var o := ArrayMesh.new()
	for s in src.get_surface_count():
		var a: Array = src.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var nv := PackedVector3Array(); var nn := PackedVector3Array()
		for k in v.size():
			nv.append(Vector3(-30.0 - v[k].x, v[k].y, v[k].z))
			nn.append(Vector3(-n[k].x, n[k].y, n[k].z) if n.size() == v.size() else Vector3.UP)
		var ni := PackedInt32Array()
		if idx.size() == 0:
			for k in range(0, v.size(), 3): ni.append_array([k, k+2, k+1])
		else:
			for t in range(0, idx.size(), 3): ni.append_array([idx[t], idx[t+2], idx[t+1]])
		a[Mesh.ARRAY_VERTEX] = nv; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_INDEX] = ni
		a[Mesh.ARRAY_TANGENT] = null
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		o.surface_set_material(o.get_surface_count()-1, src.surface_get_material(s))
	return o
static func build(shift: float, count: int) -> Node3D:
	var nodes = JSON.parse_string(FileAccess.get_file_as_string("res://assets/station/nodes.json"))
	var rx := RegEx.create_from_string(EXCL)
	var root := Node3D.new()
	var tris := 0
	for i in count:
		var nm: String = nodes[i]["name"]
		if rx.search(nm) or nm in OLD_RAILS: continue
		var hid := OS.get_environment("HIDE")
		var hidden := false
		for hp in hid.split(","):
			if hp != "" and nm.begins_with(hp): hidden = true
		if nm.begins_with("Hierro1") and OS.get_environment("KEEPCASE") != "1": hidden = true
		if nm.begins_with("Coffe") and OS.get_environment("KEEPCOFFE") != "1": hidden = true
		if hidden: continue
		if nm.begins_with("Ps Export") and OS.get_environment("ADSKEEP") != "1" and OS.get_environment("ADSFILTER") == "0": continue
		var only := OS.get_environment("ONLY")
		if only != "" and not nm.begins_with(only): continue
		var inst: Node = load("res://assets/station/p%02d.glb" % i).instantiate()
		var ms := []
		_collect(inst, Transform3D.IDENTITY, ms)
		for pair in ms:
			var mi: MeshInstance3D = pair[0]; var xf: Transform3D = pair[1]
			var mesh: ArrayMesh = mi.mesh
			if mesh == null: continue
			var out := ArrayMesh.new()
			for s in mesh.get_surface_count():
				var a: Array = mesh.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				var nv := PackedVector3Array(); nv.resize(v.size())
				var nn := PackedVector3Array(); nn.resize(v.size())
				var bs := xf.basis
				var warp := nm.begins_with("TechoModular") or nm.begins_with("ParedTunel")
				for k in v.size():
					nv[k] = xf * v[k]
					nn[k] = (bs * nrm[k]).normalized() if nrm.size() == v.size() else Vector3.UP
				# rigid shift per triangle by centroid (vertices unshared across the cut are duplicated)
				var vv := PackedVector3Array(); var vn := PackedVector3Array(); var vu := PackedVector2Array(); var ii := PackedInt32Array()
				var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				for t in range(0, idx.size(), 3):
					var c := (nv[idx[t]] + nv[idx[t+1]] + nv[idx[t+2]]) / 3.0
					if nm.begins_with("ParedTunel") and (c.x < BOX0 or c.x > BOX1): continue
					if nm.begins_with("JoinedDecals.114") and OS.get_environment("KEEPDECALS") != "1":
						var dn := (nv[idx[t+1]] - nv[idx[t]]).cross(nv[idx[t+2]] - nv[idx[t]]).normalized()
						if absf(dn.y) > 0.5: continue
						if absf(c.z) < 2.2 and OS.get_environment("KEEPTRAINDEC") != "1": continue
						if OS.get_environment("DECDUMP") == "1": print("DEC ", c.snapped(Vector3(0.1,0.1,0.1)), " n ", dn.snapped(Vector3(0.1,0.1,0.1)))
					if OS.get_environment("KEEPOUT") != "1" and not nm.begins_with("TechoModular") and (c.x < BOX0 - 0.3 or c.x > BOX1 + 0.3): continue
					if (nm.begins_with("SujetaTubos") or nm.begins_with("SoporteTuberia")) and (c.x < BOX0 + PIPEIN or c.x > BOX1 - PIPEIN): continue
					if nm.begins_with("SueloVias") and c.z > -8.3 and c.z < 1.6: continue
					if OS.get_environment("REMPIL") == "2" and (nm.begins_with("Pilar") or nm.begins_with("CartelPilar")): continue
					if OS.get_environment("REMPIL") == "1" and (nm.begins_with("Pilar") or nm.begins_with("CartelPilar")) and ((c.x > -32.6 and c.x < -30.4) or (c.x > -43.2 and c.x < -40.8)): continue
					var d := Vector3(0, 0, shift if c.z < ZC else 0.0)
					if warp: d = Vector3.ZERO
					for q in 3:
						var k := idx[t+q]
						var pv := nv[k] + d
						if warp: pv.z += shift * (1.0 - clampf((nv[k].z + 8.4) / 10.1, 0.0, 1.0))
						ii.append(vv.size()); vv.append(pv)
						vn.append(nn[k])
						if q == 0 and i <= 1 and (t / 3) % 4 == 0: _add_lamp(pv)
						if uv.size() == v.size(): vu.append(uv[k])
				if OS.get_environment("ALDBG") == "2" and (nm.begins_with("ParedT") or nm.begins_with("ParedM") or nm.begins_with("TechoM")):
					var mnx := 1e9; var mxx := -1e9
					for k in vv.size(): mnx = minf(mnx, vv[k].x); mxx = maxf(mxx, vv[k].x)
					print("EXT ", nm, " s", s, " x ", mnx, " ", mxx, " n ", vv.size())
				if OS.get_environment("ALDBG") == "3" and (nm.begins_with("ParedM") or nm.begins_with("Cube")):
					for t in range(0, vv.size(), 3):
						var cc := (vv[t] + vv[t+1] + vv[t+2]) / 3.0
						if cc.x > 12.0 or cc.x < -42.0:
							var q1 := Vector3(0.05,0.05,0.05)
							print("AM ", nm.substr(0,14), " ", vv[t].snapped(q1), vv[t+1].snapped(q1), vv[t+2].snapped(q1))
				if i <= 1 and OS.get_environment("LAMPX") != "0":
					var n0 := vv.size()
					var lp := float(OS.get_environment("LAMPP")) if OS.get_environment("LAMPP") != "" else 5.5
					for t in range(0, n0, 3):
						var cc := (vv[t] + vv[t+1] + vv[t+2]) / 3.0
						if cc.x > -23.5 and cc.x < -20.3:
							for kk in range(1, 6):
								var off := Vector3(-lp * kk, 0, 0)
								for q in 3:
									ii.append(vv.size()); vv.append(vv[t+q] + off); vn.append(vn[t+q])
									if uv.size() == v.size(): vu.append(vu[t+q])
					print("LAMPX mesh ", i, " added ", (vv.size() - n0) / 3, " of ", n0 / 3)
				if OS.get_environment("ALDBG") == "5":
					var bb := {}
					for t in range(0, vv.size(), 3):
						var cc := (vv[t] + vv[t+1] + vv[t+2]) / 3.0
						var nz := (vv[t+1] - vv[t]).cross(vv[t+2] - vv[t]).normalized()
						if (cc.x < -40.0 or cc.x > 10.0) and cc.y > 2.0 and cc.y < 7.0 and absf(cc.z + 2.25) > 4.0 and absf(nz.z) > 0.8:
							var key := ("L" if cc.x < 0 else "R") + ("n" if cc.z < 0 else "p")
							var b: Array = bb.get(key, [1e9,-1e9,1e9,-1e9,1e9,-1e9,0])
							b[0] = minf(b[0], cc.x); b[1] = maxf(b[1], cc.x); b[2] = minf(b[2], cc.y); b[3] = maxf(b[3], cc.y); b[4] = minf(b[4], cc.z); b[5] = maxf(b[5], cc.z); b[6] += 1
							bb[key] = b
					for key in bb: print("SW ", nm.substr(0,16), " s", s, " ", key, " ", bb[key])
				if OS.get_environment("ALDBG") == "7" and (nm.begins_with("Suelo") or nm.begins_with("Plat") or nm.begins_with("Andén") or nm.begins_with("Cube")):
					var b2 := [1e9,-1e9,1e9,-1e9,1e9,-1e9]
					for k in vv.size():
						b2[0] = minf(b2[0], vv[k].x); b2[1] = maxf(b2[1], vv[k].x); b2[2] = minf(b2[2], vv[k].y); b2[3] = maxf(b2[3], vv[k].y); b2[4] = minf(b2[4], vv[k].z); b2[5] = maxf(b2[5], vv[k].z)
					print("FL ", nm, " s", s, " n ", vv.size(), " x ", b2[0], " ", b2[1], " y ", b2[2], " ", b2[3], " z ", b2[4], " ", b2[5])
				if OS.get_environment("ALDBG") == "8" and (nm.begins_with("Fluor") or nm.begins_with("LuzT") or nm.begins_with("BaseLuz") or nm.begins_with("PortaC")):
					var hb := {}
					for t in range(0, vv.size(), 3):
						var cc := (vv[t] + vv[t+1] + vv[t+2]) / 3.0
						var key := "%d z%d y%d" % [int(floor(cc.x / 5.0)) * 5, int(round(cc.z)), int(round(cc.y))]
						hb[key] = hb.get(key, 0) + 1
					var ks := hb.keys(); ks.sort()
					print("LM ", nm.substr(0,18), " s", s, " n ", vv.size() / 3, " ", ks.size())
					for key in ks: print("LMB ", nm.substr(0,10), " ", key, " ", hb[key])
				if OS.get_environment("ALDBG") == "B" and nm.begins_with("Fluor") and vv.size() < 40000:
					var mn := 1e9; var mx := -1e9; var xs := []
					for t in range(0, vv.size(), 3):
						var cc := (vv[t] + vv[t+1] + vv[t+2]) / 3.0
						if cc.z > 0.0: xs.append(snappedf(cc.x, 0.1))
					xs.sort()
					var segs := []; var st: float = xs[0]; var pv: float = xs[0]
					for xv in xs:
						if xv - pv > 0.3: segs.append([st, pv]); st = xv
						pv = xv
					segs.append([st, pv])
					print("SEG ", i, " ", segs)
				if OS.get_environment("ALDBG") == "A" and nm.begins_with("Fluor") and vv.size() < 40000:
					var hb := {}
					for t in range(0, vv.size(), 3):
						var cc := (vv[t] + vv[t+1] + vv[t+2]) / 3.0
						var key := "x%d z%d y%d" % [int(round(cc.x / 2.0)) * 2, int(round(cc.z)), int(round(cc.y))]
						hb[key] = hb.get(key, 0) + 1
					var ks := hb.keys(); ks.sort()
					print("FM ", i, " n ", vv.size() / 3, " keys ", ks.size())
					for key in ks: print("FMB ", i, " ", key, " ", hb[key])
				if OS.get_environment("ALDBG") == "9" and nm.begins_with("Fluor"):
					var hb := {}
					for t in range(0, vv.size(), 3):
						var cc := (vv[t] + vv[t+1] + vv[t+2]) / 3.0
						if cc.x > 8.0 and cc.y > 0.9 and cc.y < 2.95 and cc.z > -9.5:
							var key := "x%.0f z%.0f" % [cc.x, cc.z]
							var b: Array = hb.get(key, [1e9,-1e9,1e9,-1e9,1e9,-1e9,0])
							b[0] = minf(b[0], cc.x); b[1] = maxf(b[1], cc.x); b[2] = minf(b[2], cc.y); b[3] = maxf(b[3], cc.y); b[4] = minf(b[4], cc.z); b[5] = maxf(b[5], cc.z); b[6] += 1
							hb[key] = b
					for key in hb: print("HL ", s, " ", key, " ", (hb[key] as Array).map(func(v): return snappedf(v, 0.05)))
				if OS.get_environment("ALDBG") == "1":
					for t in range(0, vv.size(), 3):
						var cc := (vv[t] + vv[t+1] + vv[t+2]) / 3.0
						if cc.x > 13.0 and cc.y > 2.3 and cc.y < 6.5 and (cc.z < -4.0 or cc.z > 1.0):
							var q1 := Vector3(0.05,0.05,0.05)
							print("AL ", nm.substr(0,16), " s", s, " ", vv[t].snapped(q1), vv[t+1].snapped(q1), vv[t+2].snapped(q1))
				if OS.get_environment("ZHIST") == "1" and not (nm.begins_with("Suelo") or nm.begins_with("Techo") or nm.begins_with("ParedTunel") or nm.begins_with("Cube") or nm.begins_with("Escalera") or nm.begins_with("Fluor")):
					for k in vv.size():
						if vv[k].y < 2.4 and ((vv[k].z > -10.2 and vv[k].z < -6.0) or (vv[k].z > 4.3 and vv[k].z < 6.5)):
							var key := str(snappedf(vv[k].z, 0.1)); var hh: Dictionary = ZH.get(key, {}); hh[nm.substr(0, 12)] = hh.get(nm.substr(0, 12), 0) + 1; ZH[key] = hh
				if CEIL > 0.0 and not (nm.begins_with("Escalera") or nm.begins_with("SeparadorEscalera") or nm.begins_with("SujetaBarandilla")):
					var stretch: bool = nm.begins_with("ParedModular") or nm.begins_with("Pilar") or nm.begins_with("ParedTunel")
					var rr: Array = _raise(vv, vn, vu, stretch)
					vv = rr[0]; vn = rr[1]; vu = rr[2]; ii = rr[3]
				if OS.get_environment("UVDBG") == "1" and nm.begins_with("SueloModular"):
					var seen := {}
					for k in vv.size():
						if vn[k].y > 0.9 and vv[k].x < -14.0 and vv[k].x > -16.0:
							var key := str(snappedf(vv[k].x,0.01)) + " " + str(snappedf(vv[k].z,0.01)) + " uv " + str(snappedf(vu[k].x,0.001)) + " " + str(snappedf(vu[k].y,0.001))
							if not seen.has(key): seen[key] = 1; print("UVD ", key)
					var mt0: Material = mesh.surface_get_material(s)
					print("UVMAT ", mt0.resource_name, " ", (mt0 as StandardMaterial3D).albedo_texture.get_size() if mt0 is StandardMaterial3D and (mt0 as StandardMaterial3D).albedo_texture else "-", " uv1 ", (mt0 as StandardMaterial3D).uv1_scale if mt0 is StandardMaterial3D else "-")
				if OS.get_environment("PILDBG") == "1" and (nm.begins_with("Pilar") or nm.begins_with("CartelPilar")):
					var pc := {}
					for t in range(0, vv.size(), 3):
						var c3 := (vv[t] + vv[t+1] + vv[t+2]) / 3.0
						var kk := str(snappedf(c3.x / 1.0, 1.0)) + "/" + ("L" if c3.z < -3.5 else "R")
						pc[kk] = pc.get(kk, 0) + 1
					print("PILC ", nm, " ", pc)
				if PLAT != "" and not nm.begins_with("Ps Export"):
					var zclip: bool = nm.begins_with("Suelo") or nm.begins_with("Techo") or nm.begins_with("ParedTunel") or nm.begins_with("ParedModular") or nm.begins_with("Cube.003")
					for op in _zops():
						var zr: Array = _zop(vv, vn, vu, zclip, op, nm.begins_with("SueloModular"))
						vv = zr[0]; vn = zr[1]; vu = zr[2]
						ii = PackedInt32Array(); ii.resize(vv.size())
						for k in vv.size(): ii[k] = k
				if OS.get_environment("CABCUT") == "1" and nm.begins_with("FluorescenteLuz_LP_Cable"):
					var kv := PackedVector3Array(); var kn := PackedVector3Array(); var ku := PackedVector2Array()
					var hu2: bool = vu.size() == vv.size()
					for t in range(0, vv.size(), 3):
						var drop := false
						for q in 3:
							var zq: float = vv[t+q].z
							if vv[t+q].y > 4.7 and ((zq > 2.9 and zq < 3.95) or (zq < -6.4 and zq > -7.9)): drop = true
						if drop: continue
						for q in 3:
							kv.append(vv[t+q]); kn.append(vn[t+q])
							if hu2: ku.append(vu[t+q])
					vv = kv; vn = kn; vu = ku
					ii = PackedInt32Array(); ii.resize(vv.size())
					for k in vv.size(): ii[k] = k
				if OS.get_environment("CABFIX") == "1" and nm.begins_with("FluorescenteLuz_LP_Cable"):
					var PZ := [0.3, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.45, 3.5, 4.0, 4.05]
					var PY := [6.57, 6.57, 6.46, 6.2, 5.91, 5.54, 4.96, 4.68, 4.66, 4.66, 5.11]
					for k in vv.size():
						if vv[k].y < 4.7: continue
						var zq: float = vv[k].z
						var left := false
						if zq < -3.5 and zq > -7.6:
							zq = -3.5 - zq; left = true
						if zq < 0.3 or zq > 4.05: continue
						var yv: float = PY[PY.size() - 1]
						for j in range(PZ.size() - 1):
							if zq >= PZ[j] and zq <= PZ[j+1]:
								var f: float = (zq - float(PZ[j])) / maxf(float(PZ[j+1]) - float(PZ[j]), 0.0001)
								yv = lerpf(float(PY[j]), float(PY[j+1]), f)
						vv[k].y = yv - 0.03
				if OS.get_environment("CABDBG2") == "1" and nm.begins_with("FluorescenteLuz_LP_Cable"):
					var hz := {}
					for t in range(0, vv.size(), 3):
						var c3 := (vv[t] + vv[t+1] + vv[t+2]) / 3.0
						if c3.y < 4.0 or c3.z < 0.0: continue
						var kz := snappedf(c3.z, 0.25)
						var e: Array = hz.get(kz, [0, 999.0, -999.0, 99.0, -99.0])
						e[0] += 1; e[1] = minf(e[1], c3.x); e[2] = maxf(e[2], c3.x); e[3] = minf(e[3], c3.y); e[4] = maxf(e[4], c3.y)
						hz[kz] = e
					var kz2: Array = hz.keys(); kz2.sort()
					for kz in kz2: print("CZ ", kz, " ", hz[kz])
				if PLAT == "B" and OS.get_environment("LAMP2") == "1" and nm.begins_with("FluorescenteLuz_LP_Cable"):
					var nc := vv.size()
					var hasuv: bool = vu.size() == nc
					for t in range(0, nc, 3):
						var cy2: float = (vv[t].y + vv[t+1].y + vv[t+2].y) / 3.0
						var cz4: float = (vv[t].z + vv[t+1].z + vv[t+2].z) / 3.0
						var dz2 := 0.0
						if cy2 > 4.4 and cz4 > 3.85 and cz4 < 4.75: dz2 = 2.0
						elif cy2 > 4.4 and cz4 > -8.65 and cz4 < -7.75: dz2 = -1.6
						if dz2 != 0.0:
							for q in 3:
								vv.append(vv[t+q] + Vector3(0, 0, dz2)); vn.append(vn[t+q])
								if hasuv: vu.append(vu[t+q])
					ii = PackedInt32Array(); ii.resize(vv.size())
					for k in vv.size(): ii[k] = k
					print("CABLE2 ", nc, " -> ", vv.size())
				if PLAT == "B" and OS.get_environment("LAMP2") == "1" and nm.begins_with("FluorescenteLuz_LP_Fluorescente"):
					var n0 := vv.size()
					for t in range(0, n0, 3):
						var cz2: float = (vv[t].z + vv[t+1].z + vv[t+2].z) / 3.0
						var dz := 0.0
						if cz2 > 0.0: dz = 2.0
						elif cz2 < -5.0: dz = -1.6
						if dz != 0.0:
							for q in 3:
								vv.append(vv[t+q] + Vector3(0, 0, dz)); vn.append(vn[t+q])
								if vu.size() == n0: vu.append(vu[t+q])
					ii = PackedInt32Array(); ii.resize(vv.size())
					for k in vv.size(): ii[k] = k
				var rv := PackedVector3Array(); var rn := PackedVector3Array(); var ru := PackedVector2Array()
				if OS.get_environment("ROOFROCK") == "1" and nm.begins_with("TechoModular") and vu.size() == vv.size():
					for t in range(0, vv.size(), 3):
						var vmin := minf(vu[t].y, minf(vu[t+1].y, vu[t+2].y))
						var umax := maxf(vu[t].x, maxf(vu[t+1].x, vu[t+2].x))
						if vmin >= 0.595 and umax <= 0.67:
							for q in 3: vu[t+q] = Vector2(vu[t+q].x, vu[t+q].y - 0.55)
				if OS.get_environment("CABDBG") == "1" and (nm.begins_with("FluorescenteLuz_LP_Cable") or nm.begins_with("TechoModular")):
					var hh := {}
					for k in vv.size():
						if vv[k].x > -20.0 or vv[k].x < -45.0: continue
						if nm.begins_with("Techo") and vn[k].y > -0.5: continue
						if nm.begins_with("Fluor") and vv[k].y < 3.0: continue
						var ky := nm.substr(0,6) + " z" + str(snappedf(vv[k].z, 0.5))
						hh[ky] = [minf(hh.get(ky, [99.0, -99.0])[0], vv[k].y), maxf(hh.get(ky, [99.0, -99.0])[1], vv[k].y)]
					var kk2: Array = hh.keys(); kk2.sort()
					for ky in kk2: print("CABD ", ky, " ", hh[ky])
				if OS.get_environment("BBDBG") == "1" and vv.size() > 0:
					var mn := vv[0]; var mx := vv[0]
					for k in vv.size():
						mn = Vector3(minf(mn.x, vv[k].x), minf(mn.y, vv[k].y), minf(mn.z, vv[k].z)); mx = Vector3(maxf(mx.x, vv[k].x), maxf(mx.y, vv[k].y), maxf(mx.z, vv[k].z))
					print("BB ", nm, " tris ", vv.size()/3, " min ", mn.snapped(Vector3(0.1,0.1,0.1)), " max ", mx.snapped(Vector3(0.1,0.1,0.1)))
				if OS.get_environment("PTDBG") == "1" and nm.begins_with("ParedTunel") and vu.size() == vv.size():
					var n := 0.0; var sz := 0.0; var su := 0.0; var szz := 0.0; var szu := 0.0
					var sy := 0.0; var sv := 0.0; var syy := 0.0; var syv := 0.0
					var pz0 := 99.0; var pz1 := -99.0; var py0 := 99.0; var py1 := -99.0; var pn := 0
					for k in vv.size():
						var uu := vu[k]
						if uu.x > 0.02 and uu.x < 0.48 and uu.y > 0.66 and uu.y < 0.98 and vv[k].y < 2.4:
							n += 1.0; sz += vv[k].z; su += uu.x; szz += vv[k].z*vv[k].z; szu += vv[k].z*uu.x
							sy += vv[k].y; sv += uu.y; syy += vv[k].y*vv[k].y; syv += vv[k].y*uu.y
					print("PTFIT n ", n, " du/dz ", (n*szu - sz*su)/(n*szz - sz*sz), " dv/dy ", (n*syv - sy*sv)/(n*syy - sy*sy))
					var cnt := {}
					for t in range(0, vv.size(), 3):
						var c3 := (vv[t] + vv[t+1] + vv[t+2]) / 3.0
						var uc := (vu[t] + vu[t+1] + vu[t+2]) / 3.0
						if c3.y > 3.4 and uc.y < 0.72 and uc.y > 0.4:
							var kz := snappedf(c3.z, 1.0)
							var e: Array = cnt.get(kz, [0, 99.0, -99.0])
							e[0] += 1; e[1] = minf(e[1], c3.y); e[2] = maxf(e[2], c3.y); cnt[kz] = e
					var ks: Array = cnt.keys(); ks.sort()
					for kz in ks: print("PTPATCH z ", kz, " ", cnt[kz])
				if OS.get_environment("PTTILE") == "1" and nm.begins_with("ParedTunel") and vu.size() == vv.size():
					for t in range(0, vv.size(), 3):
						var c3 := (vv[t] + vv[t+1] + vv[t+2]) / 3.0
						var uc := (vu[t] + vu[t+1] + vu[t+2]) / 3.0
						var ymx := maxf(vv[t].y, maxf(vv[t+1].y, vv[t+2].y))
						var vmn := minf(vu[t].y, minf(vu[t+1].y, vu[t+2].y))
						var vmx := maxf(vu[t].y, maxf(vu[t+1].y, vu[t+2].y))
						if OS.get_environment("PTHIDE") != "" and c3.x > 10.0 and c3.y > 3.4 and uc.y < 0.72 and uc.y > 0.4:
							var hz := OS.get_environment("PTHIDE").split(",")
							var zlo := minf(vv[t].z, minf(vv[t+1].z, vv[t+2].z)); var zhi := maxf(vv[t].z, maxf(vv[t+1].z, vv[t+2].z))
							if zlo >= float(hz[0]) - 0.05 and zhi <= float(hz[1]) + 0.05:
								for q in 3: vv[t+q] = Vector3(vv[t+q].x, vv[t+q].y - 50.0, vv[t+q].z)
						if OS.get_environment("PTHIDEY") != "" and c3.x > 10.0 and uc.y < 0.72 and uc.y > 0.4:
							var hy := OS.get_environment("PTHIDEY").split(",")
							var ylo := minf(vv[t].y, minf(vv[t+1].y, vv[t+2].y)); var yhi := maxf(vv[t].y, maxf(vv[t+1].y, vv[t+2].y))
							if ylo >= float(hy[0]) - 0.05 and yhi <= float(hy[1]) + 0.05:
								print("HID ", vv[t].snapped(Vector3(0.1,0.1,0.1)), vv[t+1].snapped(Vector3(0.1,0.1,0.1)), vv[t+2].snapped(Vector3(0.1,0.1,0.1)))
								for q in 3: vv[t+q] = Vector3(vv[t+q].x, vv[t+q].y - 50.0, vv[t+q].z)
						if OS.get_environment("PTDBG2") == "1" and c3.y > 3.4 and uc.y < 0.72 and uc.y > 0.4 and c3.x > 10.0 and (absf(vv[t].z - vv[t+1].z) < 3.0) and minf(vv[t].y, minf(vv[t+1].y, vv[t+2].y)) > 3.3: print("PTB ", vv[t].snapped(Vector3(0.1,0.1,0.1)), vv[t+1].snapped(Vector3(0.1,0.1,0.1)), vv[t+2].snapped(Vector3(0.1,0.1,0.1)))
						if OS.get_environment("PTREMAP") == "1" and c3.x > 19.5 and maxf(vv[t].y, maxf(vv[t+1].y, vv[t+2].y)) < 4.45 and minf(vv[t].y, minf(vv[t+1].y, vv[t+2].y)) < 3.0 and (minf(vv[t].z, minf(vv[t+1].z, vv[t+2].z)) >= 6.2 or maxf(vv[t].z, maxf(vv[t+1].z, vv[t+2].z)) <= -10.1):
							if OS.get_environment("PTDBG") == "1": print("PTSEL ", vv[t].snapped(Vector3(0.1,0.1,0.1)), vv[t+1].snapped(Vector3(0.1,0.1,0.1)), vv[t+2].snapped(Vector3(0.1,0.1,0.1)))
							var zref := -13.5 if c3.z < -4.5 else -4.5
							for q in 3:
								vu[t+q] = Vector2(0.06 + (vv[t+q].z - zref) * 0.0243, 0.97 - (vv[t+q].y - 2.4) * 0.0774)
								if OS.get_environment("PTDEL") == "1": vv[t+q] = Vector3(vv[t+q].x, vv[t+q].y - 50.0, vv[t+q].z)
				if OS.get_environment("PTNDBG") == "1" and nm.begins_with("ParedTunel") and vu.size() == vv.size():
					var nc := {}
					for k2 in vv.size():
						if vv[k2].x > 19.9 and vv[k2].z < -10.5 and vv[k2].y < 4.0:
							nc[str(vn[k2].snapped(Vector3(0.05,0.05,0.05))) + " uv " + str(vu[k2].snapped(Vector2(0.02,0.02))) + " z" + str(snappedf(vv[k2].z,0.5)) + " y" + str(snappedf(vv[k2].y,0.5))] = 1
					print("PTN ", nc.keys().slice(0, 40))
				if OS.get_environment("PTQUAD") != "" and nm.begins_with("ParedTunel") and vu.size() == vv.size():
					print("PTS surf ", s, " of ", mesh.get_surface_count(), " mat ", mesh.surface_get_material(s).resource_name if mesh.surface_get_material(s) else "-", " verts ", vv.size())
					var samp: Array = []
					for sp in OS.get_environment("PTSAMP").split(";"):
						if sp != "": samp.append(Vector2(float(sp.split(",")[0]), float(sp.split(",")[1])))
					var qi := -1
					var vv0 := vv.duplicate(); var vu0 := vu.duplicate()
					for qs in OS.get_environment("PTQUAD").split(";"):
						qi += 1
						var qq := qs.split(",")
						var qz0 := float(qq[0]); var qz1 := float(qq[1]); var qy0 := float(qq[2]); var qy1 := float(qq[3])
						var zc0 := -9.8735 if qz0 < 0.0 else 4.983
						var vb := 0.7679 + 0.0773 * 3.0751 if qz0 < 0.0 else 0.7661 + 0.0773 * 3.0972
						var kc := int(floor(qz0 - zc0))
						while zc0 + kc < qz1:
							var za := maxf(qz0, zc0 + kc); var zb := minf(qz1, zc0 + kc + 1.0)
							kc += 1
							if zb - za < 0.001: continue
							var zcell := zc0 + kc - 1
							var base := vv.size()
							for c in [Vector2(za, qy0), Vector2(zb, qy0), Vector2(zb, qy1), Vector2(za, qy1)]:
								vv.append(Vector3(19.97, c.y, c.x)); vn.append(Vector3(-1, 0, 0))
								vu.append((_affuv(vv0, vu0, Vector2(c.x, c.y), samp[qi]) + Vector2((-0.0388 if qz0 < -7.5 else 0.0) + (-0.1554 if qz0 < 0.0 else -0.153) * float(OS.get_environment("PTUSH" if qz0 < 0.0 else "PTUSHR") if OS.get_environment("PTUSH" if qz0 < 0.0 else "PTUSHR") != "" else "1"), 0.0)) if samp.size() > qi else Vector2(0.3269 + 0.0777 * (c.x + 7.0815), 0.8190 - 0.0763 * (c.y - 2.4137)) if qz0 < 0.0 else Vector2(0.1893 - 0.0765 * (c.x - 4.983), 0.7661 - 0.077 * (c.y - 3.0972)))
							ii.append_array(PackedInt32Array([base, base+2, base+1, base, base+3, base+2]))
				var o: Array = []; o.resize(Mesh.ARRAY_MAX)
				o[Mesh.ARRAY_VERTEX] = vv; o[Mesh.ARRAY_NORMAL] = vn
				if vu.size() == vv.size(): o[Mesh.ARRAY_TEX_UV] = vu
				o[Mesh.ARRAY_INDEX] = ii
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
				if OS.get_environment("MWDBG") == "1" and (nm.begins_with("ParedModular") or nm.begins_with("Pilar") or nm.begins_with("JoinedDecals")):
					var hh := {}
					for t in range(0, vv.size(), 3):
						var kk := nm.substr(0,8) + " n" + str(vn[t].snapped(Vector3(0.5,0.5,0.5))) + " x" + str(snappedf(vv[t].x, 5.0))
						var e: Array = hh.get(kk, [0, 99.0, -99.0, 99.0, -99.0]); e[0] += 1
						e[1] = minf(e[1], vv[t].z); e[2] = maxf(e[2], vv[t].z); e[3] = minf(e[3], vv[t].y); e[4] = maxf(e[4], vv[t].y); hh[kk] = e
					for t in range(0, vv.size(), 3):
						if nm.begins_with("ParedModular") and vn[t].x > 0.5 and vv[t].x > 10.0:
							print("MT ", vv[t].snapped(Vector3(0.01,0.01,0.01)), vv[t+1].snapped(Vector3(0.01,0.01,0.01)), vv[t+2].snapped(Vector3(0.01,0.01,0.01)), " uv ", vu[t].snapped(Vector2(0.001,0.001)), vu[t+1].snapped(Vector2(0.001,0.001)), vu[t+2].snapped(Vector2(0.001,0.001)))
					for kk in hh: print("MW ", kk, " ", hh[kk])
				if OS.get_environment("PTWHO") == "1" and (nm.begins_with("ParedTunel") or nm.begins_with("ParedModular")):
					for t in range(0, vv.size(), 3):
						if vv[t].x < 5.0: continue
						var ap := Vector2(vv[t].z, vv[t].y); var bp := Vector2(vv[t+1].z, vv[t+1].y); var cp := Vector2(vv[t+2].z, vv[t+2].y)
						for sp: Vector2 in [Vector2(-8.4, 3.5), Vector2(-7.3, 2.2), Vector2(-7.0, 3.5)]:
							var dd: float = (bp.y - cp.y) * (ap.x - cp.x) + (cp.x - bp.x) * (ap.y - cp.y)
							if absf(dd) < 1e-6: continue
							var l1: float = ((bp.y - cp.y) * (sp.x - cp.x) + (cp.x - bp.x) * (sp.y - cp.y)) / dd
							var l2: float = ((cp.y - ap.y) * (sp.x - cp.x) + (ap.x - cp.x) * (sp.y - cp.y)) / dd
							if l1 >= 0.0 and l2 >= 0.0 and l1 + l2 <= 1.0: print("WHO ", nm, " ", sp, " x ", vv[t].x, " ", ap, bp, cp, " uv ", vu[t], vu[t+1], vu[t+2])
				if OS.get_environment("WALLDBG") == "1" and nm.begins_with("ParedModular"):
					var hz := {}
					for k in vv.size():
						if absf(vn[k].z) > 0.9: hz[snappedf(vv[k].z, 0.1)] = hz.get(snappedf(vv[k].z, 0.1), 0) + 1
					print("WALLZ ", hz)
				var mt: Material = mesh.surface_get_material(s)
				if mt is StandardMaterial3D and (mt as StandardMaterial3D).resource_name == "Techos_Modulares" and OS.get_environment("ROOFTONE") == "1":
					var rm := (mt as StandardMaterial3D).duplicate() as StandardMaterial3D
					rm.albedo_texture = null; rm.albedo_color = Color(0.70, 0.68, 0.64); rm.roughness = 0.92; rm.metallic = 0.0; rm.roughness_texture = null; rm.metallic_texture = null
					mt = rm
				if nm.begins_with("FluorescenteLuz_LP_Fluorescente") and mt is StandardMaterial3D and OS.get_environment("NOEMIT") != "1":
					var em := (mt as StandardMaterial3D).duplicate() as StandardMaterial3D
					em.emission_enabled = true
					em.emission = Color(1.0, 0.93, 0.75)
					if em.albedo_texture != null: em.emission_texture = em.albedo_texture
					em.emission_energy_multiplier = 1.6
					mt = em
				if nm.begins_with("ParedTunel") and mt is StandardMaterial3D:
					var cm := (mt as StandardMaterial3D).duplicate() as StandardMaterial3D
					cm.cull_mode = BaseMaterial3D.CULL_DISABLED
					ROCK = cm
					mt = cm
				out.surface_set_material(out.get_surface_count()-1, mt)
				if rv.size() > 0:
					var ro: Array = []; ro.resize(Mesh.ARRAY_MAX)
					ro[Mesh.ARRAY_VERTEX] = rv; ro[Mesh.ARRAY_NORMAL] = rn
					var rix := PackedInt32Array(); rix.resize(rv.size())
					for k in rv.size(): rix[k] = k
					ro[Mesh.ARRAY_INDEX] = rix
					out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ro)
					var tm := _rock().duplicate() as StandardMaterial3D
					tm.uv1_triplanar = true; tm.uv1_world_triplanar = true
					var rs := float(OS.get_environment("ROCKSC")) if OS.get_environment("ROCKSC") != "" else 0.3
					tm.uv1_scale = Vector3(rs, rs, rs)
					out.surface_set_material(out.get_surface_count()-1, tm)
				tris += idx.size() / 3
			if nm.begins_with("ParedTunel") and OS.get_environment("ALDBG") == "6":
				for s2 in out.get_surface_count():
					var sa: Array = out.surface_get_arrays(s2)
					var sv: PackedVector3Array = sa[Mesh.ARRAY_VERTEX]; var sidx: PackedInt32Array = sa[Mesh.ARRAY_INDEX]; var su2: PackedVector2Array = sa[Mesh.ARRAY_TEX_UV]
					print("PS surf ", s2, " tris ", sidx.size()/3)
					for t in range(0, sidx.size(), 3):
						var cz := (sv[sidx[t]].z + sv[sidx[t+1]].z + sv[sidx[t+2]].z) / 3.0
						var cy := (sv[sidx[t]].y + sv[sidx[t+1]].y + sv[sidx[t+2]].y) / 3.0
						if (cy > 2.3 and cy < 5.2) and (cz < -8.0 and cz > -12.0 or cz > 4.0 and cz < 9.0) and su2.size() == sv.size():
							var q := Vector3(0.05,0.05,0.05)
							print("PT s", s2, " ", sv[sidx[t]].snapped(q), sv[sidx[t+1]].snapped(q), sv[sidx[t+2]].snapped(q), " uv ", su2[sidx[t]].snapped(Vector2(0.01,0.01)), su2[sidx[t+1]].snapped(Vector2(0.01,0.01)), su2[sidx[t+2]].snapped(Vector2(0.01,0.01)))
			if nm.begins_with("ParedTunel") and OS.get_environment("ALDBG") == "4":
				var tr := []
				for s2 in out.get_surface_count():
					var sa: Array = out.surface_get_arrays(s2)
					var sv: PackedVector3Array = sa[Mesh.ARRAY_VERTEX]; var sidx: PackedInt32Array = sa[Mesh.ARRAY_INDEX]
					for t in range(0, sidx.size(), 3): tr.append([Vector2(sv[sidx[t]].z, sv[sidx[t]].y), Vector2(sv[sidx[t+1]].z, sv[sidx[t+1]].y), Vector2(sv[sidx[t+2]].z, sv[sidx[t+2]].y)])
				for yy in range(100, -1, -1):
					var y := -1.0 + yy * 0.1
					var line := ""
					for zz in range(0, 100):
						var z := -12.0 + zz * 0.2
						var hit := false
						for T in tr:
							var a: Vector2 = T[0]; var b: Vector2 = T[1]; var c: Vector2 = T[2]; var pp := Vector2(z, y)
							var d1 := (pp - b).cross(a - b); var d2 := (pp - c).cross(b - c); var d3 := (pp - a).cross(c - a)
							if not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0)): hit = true; break
						line += "#" if hit else "."
					if yy % 2 == 0: print("MAP %5.1f %s" % [y, line])
			if nm.begins_with("ParedTunel") and OS.get_environment("NOMIRROR") != "1":
				# mirrored copy of the wall's own top band above the wall top: fills the gap with the wall texture, unstretched, seamless at the edge
				var YT := 4.7492 + CEIL; var YB := float(OS.get_environment("MIRBAND")) if OS.get_environment("MIRBAND") != "" else -2.0
				var mv := PackedVector3Array(); var mn2 := PackedVector3Array(); var mu := PackedVector2Array(); var mi2 := PackedInt32Array()
				var mkept := 0; var mdrop := 0
				for s2 in out.get_surface_count():
					var sa: Array = out.surface_get_arrays(s2)
					var sv: PackedVector3Array = sa[Mesh.ARRAY_VERTEX]; var sn: PackedVector3Array = sa[Mesh.ARRAY_NORMAL]
					var su: PackedVector2Array = sa[Mesh.ARRAY_TEX_UV]; var sidx: PackedInt32Array = sa[Mesh.ARRAY_INDEX]
					for t in range(0, sidx.size(), 3):
						var ymin := minf(sv[sidx[t]].y, minf(sv[sidx[t+1]].y, sv[sidx[t+2]].y))
						if ymin < YB: mdrop += 1; continue
						mkept += 1
						for q in [0, 2, 1]:
							var k: int = sidx[t+q]
							mi2.append(mv.size())
							mv.append(Vector3(sv[k].x, 2.0*YT - sv[k].y, sv[k].z)); mn2.append(Vector3(sn[k].x, -sn[k].y, sn[k].z)); mu.append(su[k])
				print("MIRROR kept ", mkept, " dropped ", mdrop)
				var mo: Array = []; mo.resize(Mesh.ARRAY_MAX)
				mo[Mesh.ARRAY_VERTEX] = mv; mo[Mesh.ARRAY_NORMAL] = mn2; mo[Mesh.ARRAY_TEX_UV] = mu; mo[Mesh.ARRAY_INDEX] = mi2
				var mm := ArrayMesh.new(); mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mo)
				mm.surface_set_material(0, out.surface_get_material(0))
				var mmi := MeshInstance3D.new(); mmi.mesh = mm; mmi.name = "WallTopMirror"; root.add_child(mmi)
				if OS.get_environment("END2") != "0":
					var mmi2 := MeshInstance3D.new(); mmi2.mesh = _mirx(mm); mmi2.name = "WallTopMirror2"; root.add_child(mmi2)
			if nm.begins_with("Ps Export") and OS.get_environment("ADSDUMP") == "1":
				var da: Array = out.surface_get_arrays(0)
				var dv: PackedVector3Array = da[Mesh.ARRAY_VERTEX]; var di: PackedInt32Array = da[Mesh.ARRAY_INDEX]
				var par := PackedInt32Array(); par.resize(dv.size())
				for k in dv.size(): par[k] = k
				var keymap := {}
				for k in dv.size():
					var kk := Vector3i((dv[k] * 50.0).round())
					if keymap.has(kk): par[k] = keymap[kk]
					else: keymap[kk] = k
				for t in range(0, di.size(), 3):
					for q in [1, 2]:
						var ra: int = di[t]; var rb: int = di[t+q]
						while par[ra] != ra: ra = par[ra]
						while par[rb] != rb: rb = par[rb]
						if ra != rb: par[rb] = ra
				var comps := {}
				for t in range(0, di.size(), 3):
					var r: int = di[t]
					while par[r] != r: r = par[r]
					if not comps.has(r): comps[r] = [0, Vector3(1e9,1e9,1e9), Vector3(-1e9,-1e9,-1e9), Vector3.ZERO]
					var cc: Array = comps[r]; cc[0] += 1
					var nrm2 := (dv[di[t+1]] - dv[di[t]]).cross(dv[di[t+2]] - dv[di[t]])
					cc[3] += nrm2
					for q in 3:
						cc[1] = (cc[1] as Vector3).min(dv[di[t+q]]); cc[2] = (cc[2] as Vector3).max(dv[di[t+q]])
				for r in comps:
					var cc: Array = comps[r]
					print("ADSC ", cc[0], " mn ", (cc[1] as Vector3).snapped(Vector3(0.01,0.01,0.01)), " mx ", (cc[2] as Vector3).snapped(Vector3(0.01,0.01,0.01)), " n ", (cc[3] as Vector3).normalized().snapped(Vector3(0.01,0.01,0.01)))
			if nm.begins_with("Ps Export") and OS.get_environment("ADSKEEP") != "1" and OS.get_environment("ADSFILTER") != "0":
				# keep only ads mounted flat on a wall (normal along z, full poster size); drop ceiling, hanging, vertical and frame-only pieces
				var fa: Array = out.surface_get_arrays(0)
				var fv: PackedVector3Array = fa[Mesh.ARRAY_VERTEX]; var fi: PackedInt32Array = fa[Mesh.ARRAY_INDEX]
				var fp := PackedInt32Array(); fp.resize(fv.size())
				for k in fv.size(): fp[k] = k
				var fmap := {}
				for k in fv.size():
					var kk := Vector3i((fv[k] * 50.0).round())
					if fmap.has(kk): fp[k] = fmap[kk]
					else: fmap[kk] = k
				for t in range(0, fi.size(), 3):
					for q in [1, 2]:
						var ra: int = fi[t]; var rb: int = fi[t+q]
						while fp[ra] != ra: ra = fp[ra]
						while fp[rb] != rb: rb = fp[rb]
						if ra != rb: fp[rb] = ra
				var fc := {}
				for t in range(0, fi.size(), 3):
					var r: int = fi[t]
					while fp[r] != r: r = fp[r]
					if not fc.has(r): fc[r] = [0, Vector3(1e9,1e9,1e9), Vector3(-1e9,-1e9,-1e9), Vector3.ZERO]
					var cc: Array = fc[r]; cc[0] += 1
					cc[3] += (fv[fi[t+1]] - fv[fi[t]]).cross(fv[fi[t+2]] - fv[fi[t]])
					for q in 3:
						cc[1] = (cc[1] as Vector3).min(fv[fi[t+q]]); cc[2] = (cc[2] as Vector3).max(fv[fi[t+q]])
				var good := []
				for r in fc:
					var cc: Array = fc[r]
					if cc[0] >= 90 and absf((cc[3] as Vector3).normalized().z) > 0.9 and ((cc[1] as Vector3).z + (cc[2] as Vector3).z) * 0.5 > 0.0: good.append([cc[1], cc[2]])
				var keepc := {}
				for r in fc:
					var cc: Array = fc[r]
					var ok := false
					var ctr: Vector3 = ((cc[1] as Vector3) + (cc[2] as Vector3)) * 0.5
					for g in good:
						if ctr.x > g[0].x - 0.05 and ctr.x < g[1].x + 0.05 and ctr.y > g[0].y - 0.05 and ctr.y < g[1].y + 0.05 and absf(ctr.z - (g[0].z + g[1].z) * 0.5) < 0.1: ok = true
					keepc[r] = ok
				var kv := PackedVector3Array(); var kn := PackedVector3Array(); var ku := PackedVector2Array(); var ki := PackedInt32Array()
				var fn: PackedVector3Array = fa[Mesh.ARRAY_NORMAL]; var fu: PackedVector2Array = fa[Mesh.ARRAY_TEX_UV]
				var kept_t := 0
				for t in range(0, fi.size(), 3):
					var r: int = fi[t]
					while fp[r] != r: r = fp[r]
					if not keepc[r]: continue
					kept_t += 1
					for q in 3:
						var k: int = fi[t+q]
						ki.append(kv.size()); kv.append(fv[k] + (Vector3(0, 0, float(OS.get_environment("ADSZ")) if OS.get_environment("ADSZ") != "" else 4.38))); kn.append(fn[k]); ku.append(fu[k])
				if PLAT != "":
					for op in _zops():
						var ar: Array = _zop(kv, kn, ku, false, op)
						kv = ar[0]; kn = ar[1]; ku = ar[2]
						ki = PackedInt32Array(); ki.resize(kv.size())
						for k in kv.size(): ki[k] = k
				print("ADS kept tris ", kept_t, " of ", fi.size() / 3)
				var ko: Array = []; ko.resize(Mesh.ARRAY_MAX)
				ko[Mesh.ARRAY_VERTEX] = kv; ko[Mesh.ARRAY_NORMAL] = kn; ko[Mesh.ARRAY_TEX_UV] = ku; ko[Mesh.ARRAY_INDEX] = ki
				var kmesh := ArrayMesh.new(); kmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ko)
				kmesh.surface_set_material(0, out.surface_get_material(0))
				out = kmesh
			if OS.get_environment("NODEINFO") == "1": var ab := out.get_aabb(); print("NODE ", i, " ", nm, " y ", snappedf(ab.position.y,0.01), "..", snappedf(ab.end.y,0.01), " x ", snappedf(ab.position.x,0.1), "..", snappedf(ab.end.x,0.1), " z ", snappedf(ab.position.z,0.1), "..", snappedf(ab.end.z,0.1), " surf ", out.get_surface_count())
			var m2 := MeshInstance3D.new(); m2.mesh = out; m2.name = mi.name
			root.add_child(m2)
			if (nm.begins_with("Escalera") or nm.begins_with("SeparadorEscalera") or nm.begins_with("SujetaBarandilla") or nm.begins_with("Cube.003")) and OS.get_environment("END2") != "0" and OS.get_environment("ST2") != "0":
				var m5 := MeshInstance3D.new(); m5.mesh = _mirx(out); m5.name = "StairEnd2"; root.add_child(m5)
			if (nm.begins_with("ParedModular") or nm.begins_with("CamaraSeguridadB") or nm.begins_with("CartelInformativ") or nm.begins_with("CajaElectrica") or (nm.begins_with("SueloModular") and OS.get_environment("FL2") != "0")) and OS.get_environment("END2") != "0" and OS.get_environment("PM2") != "0":
				var pm := ArrayMesh.new()
				for s2 in out.get_surface_count():
					var sa: Array = out.surface_get_arrays(s2)
					var sv: PackedVector3Array = sa[Mesh.ARRAY_VERTEX]; var sidx: PackedInt32Array = sa[Mesh.ARRAY_INDEX]
					var keep := PackedInt32Array()
					for t in range(0, sidx.size(), 3):
						if (sv[sidx[t]].x + sv[sidx[t+1]].x + sv[sidx[t+2]].x) / 3.0 > 11.0: keep.append_array([sidx[t], sidx[t+1], sidx[t+2]])
					if keep.size() == 0: continue
					sa[Mesh.ARRAY_INDEX] = keep
					pm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sa)
					pm.surface_set_material(pm.get_surface_count()-1, out.surface_get_material(s2))
				if pm.get_surface_count() > 0:
					var m4 := MeshInstance3D.new(); m4.mesh = _mirx(pm); m4.name = "ParedModularEnd2"; root.add_child(m4)
			if nm.begins_with("ParedTunel") and OS.get_environment("END2") != "0":
				var m3 := MeshInstance3D.new(); m3.mesh = _mirx(out); m3.name = "ParedTunelEnd2"; root.add_child(m3)
		inst.free()
	if OS.get_environment("LAMPX") != "0":
		var lp2 := float(OS.get_environment("LAMPP")) if OS.get_environment("LAMPP") != "" else 5.5
		var base := LAMPS.duplicate()
		for l in base:
			if l.x > -23.5 and l.x < -20.3:
				for kk in range(1, 6): LAMPS.append(l + Vector3(-lp2 * kk, 0, 0))
	if CEIL > 0.0:
		for li in LAMPS.size(): LAMPS[li] = LAMPS[li] + Vector3(0, CEIL, 0)
	if PLAT == "B" and OS.get_environment("LAMP2") == "1":
		var extra := []
		for l in LAMPS:
			if l.z > 0.0: extra.append(l + Vector3(0, 0, 2.0))
			elif l.z < -5.0: extra.append(l + Vector3(0, 0, -1.6))
		LAMPS.append_array(extra)
	if OS.get_environment("ZHIST") == "1":
		var ks := ZH.keys(); ks.sort_custom(func(a, b): return float(a) < float(b))
		for kk in ks: print("ZH ", kk, " ", ZH[kk])
	print("STATION TRIS ", tris, " LAMPS ", LAMPS.size())
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.20, 0.20, 0.19); fm.roughness = 0.95
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(70.0, 13.0); pm.material = fm
	fl.mesh = pm; fl.position = Vector3(-14.975, -1.40, -2.0); fl.rotation_degrees = Vector3(0, 90, 0) * 0.0
	root.add_child(fl)
	return root
