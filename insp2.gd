extends SceneTree
const TB = preload("res://tunnel.gd")
func _init():
	var baked = TB.bake(load("res://assets/tube_orig.glb"))
	for e in baked["ground_low"]:
		var a: Array = e["arrays"]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		print("SURF mat ", e["mat"].resource_name, " verts ", v.size(), " tris ", idx.size()/3)
		var bins := {}
		for t in range(0, idx.size(), 3):
			var cx := (v[idx[t]].x+v[idx[t+1]].x+v[idx[t+2]].x)/3.0
			var cy := (v[idx[t]].y+v[idx[t+1]].y+v[idx[t+2]].y)/3.0
			var b := int(floor(cx*2.0))
			if not bins.has(b): bins[b] = [0, 1e9, -1e9]
			bins[b][0] += 1; bins[b][1] = minf(bins[b][1], cy); bins[b][2] = maxf(bins[b][2], cy)
		var ks := bins.keys(); ks.sort()
		for k in ks: print("BIN x=", k/2.0, " n=", bins[k][0], " y ", snappedf(bins[k][1],0.01), "..", snappedf(bins[k][2],0.01))
	quit()
