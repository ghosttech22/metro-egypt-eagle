extends SceneTree
const TB = preload("res://tunnel.gd")
func find(p: Array, i: int) -> int:
	while p[i] != i:
		p[i] = p[p[i]]; i = p[i]
	return i
func _init():
	var baked = TB.bake(load("res://assets/tube_orig.glb"))
	for part in ["decor_low","pipes_low","walls_low","ground_low"]:
		for e in baked[part]:
			var a: Array = e["arrays"]
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			# weld by position
			var key := {}; var id := PackedInt32Array(); id.resize(v.size())
			for i in v.size():
				var k := Vector3i(roundi(v[i].x*500), roundi(v[i].y*500), roundi(v[i].z*500))
				if not key.has(k): key[k] = key.size()
				id[i] = key[k]
			var par := []; par.resize(key.size())
			for i in par.size(): par[i] = i
			for t in range(0, idx.size(), 3):
				var r0 := find(par, id[idx[t]])
				for q in [1, 2]:
					var r := find(par, id[idx[t+q]])
					if r != r0: par[r] = r0
			var comp := {}
			for t in range(0, idx.size(), 3):
				var r := find(par, id[idx[t]])
				if not comp.has(r): comp[r] = [Vector3(1e9,1e9,1e9), Vector3(-1e9,-1e9,-1e9), 0]
				for q in 3:
					var p := v[idx[t+q]]
					comp[r][0] = Vector3(minf(comp[r][0].x,p.x), minf(comp[r][0].y,p.y), minf(comp[r][0].z,p.z))
					comp[r][1] = Vector3(maxf(comp[r][1].x,p.x), maxf(comp[r][1].y,p.y), maxf(comp[r][1].z,p.z))
				comp[r][2] += 1
			print("PART ", part, " mat ", e["mat"].resource_name, " comps ", comp.size())
			for r in comp:
				var c = comp[r]; var sz: Vector3 = c[1]-c[0]
				if sz.z > 0.5 and absf((c[0].x+c[1].x)*0.5) < 3.2 and c[2] > 3:
					print("SMALL ", part, " ctr ", snapped((c[0]+c[1])*0.5, Vector3(0.01,0.01,0.01)), " size ", snapped(sz, Vector3(0.01,0.01,0.01)), " tris ", c[2])
	quit()
