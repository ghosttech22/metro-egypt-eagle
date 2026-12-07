extends Node3D
func _ready() -> void:
	var root := get_parent()
	_walk(root, 0)
	get_tree().quit()
func _walk(n: Node, d: int) -> void:
	for c in n.get_children():
		var nm := String(c.name)
		if (nm.begins_with("dwin") or nm.begins_with("dleaf") or nm.begins_with("dst") or nm.begins_with("dhs") or nm.begins_with("enddoor")) and c is MeshInstance3D:
			var a: AABB = c.global_transform * c.get_aabb()
			print("%s | pos=%s | aabb_min=%s aabb_max=%s" % [nm, str(c.global_position), str(a.position), str(a.position + a.size)])
		_walk(c, d + 1)
