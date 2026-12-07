extends Node3D
# Frames one yellow side passenger door straight on.
func _ready() -> void:
	var pts := []
	_collect(get_parent().get_node("Cab"), pts)
	print("leafbord meshes: ", pts.size())
	if pts.size() == 0:
		get_tree().quit(); return
	# split by side
	var pos_side := []
	var neg_side := []
	for p in pts:
		if p["z"] > 0.0: pos_side.append(p)
		else: neg_side.append(p)
	var side := pos_side if pos_side.size() >= neg_side.size() else neg_side
	var sgn := 1.0 if side == pos_side else -1.0
	# door nearest x = 9
	var best: Dictionary = side[0]
	for p in side:
		if absf(p["x"] - 9.0) < absf(best["x"] - 9.0): best = p
	# gather meshes of that door: within 0.45 m in x, same side
	var aabb := AABB()
	var got := false
	for p in side:
		if absf(p["x"] - best["x"]) < 0.45:
			var a: AABB = p["aabb"]
			if not got: aabb = a; got = true
			else: aabb = aabb.merge(a)
	print("door centre=", aabb.get_center(), " size=", aabb.size)
	var cam: Camera3D = get_parent().get_node("Camera3D")
	var c: Vector3 = aabb.get_center()
	cam.fov = 40.0
	var t := tan(deg_to_rad(40.0) * 0.5)
	var dist: float = max((aabb.size.y * 0.5) / (t * 0.90), (aabb.size.x * 0.5) / (t * 0.90 * 16.0 / 9.0))
	dist *= 1.85
	cam.global_position = Vector3(c.x, c.y + 0.05, c.z - sgn * dist)
	cam.look_at(Vector3(c.x, c.y, c.z), Vector3.UP)
	print("cam=", cam.global_position, " dist=", dist)
	get_tree().quit()

func _collect(n: Node, out: Array) -> void:
	for ch in n.get_children():
		var nm := String(ch.name)
		if nm.begins_with("leafbord") and ch is MeshInstance3D:
			var a: AABB = ch.global_transform * ch.get_aabb()
			out.append({"x": a.get_center().x, "z": a.get_center().z, "aabb": a})
		_collect(ch, out)
