extends Node3D
# Frames the inter-car door window straight on, filling the frame.
var cam: Camera3D
var _aabb := AABB()
var _got := false

func _ready() -> void:
	_collect(get_parent().get_node("Cab"))
	print("WIN AABB min=", _aabb.position, " max=", _aabb.position + _aabb.size, " size=", _aabb.size)
	cam = get_parent().get_node("Camera3D")
	var h: float = _aabb.size.y
	var w: float = _aabb.size.z
	var fov := 38.0
	cam.fov = fov
	var t := tan(deg_to_rad(fov) * 0.5)
	var dist_h := (h * 0.5) / (t * 0.86)
	var dist_w := (w * 0.5) / (t * 0.86 * 16.0 / 9.0)
	var dist: float = max(dist_h, dist_w)
	var c: Vector3 = _aabb.get_center()
	cam.global_position = Vector3(_aabb.position.x - dist, c.y, c.z)
	cam.look_at(Vector3(c.x, c.y, c.z), Vector3.UP)
	print("cam=", cam.global_position, " dist=", dist, " win w=", w, " h=", h)

func _collect(n: Node) -> void:
	for ch in n.get_children():
		var nm := String(ch.name)
		if nm.begins_with("dwin") and ch is MeshInstance3D:
			var a: AABB = ch.global_transform * ch.get_aabb()
			if not _got:
				_aabb = a
				_got = true
			else:
				_aabb = _aabb.merge(a)
		_collect(ch)
