extends Node3D
# Slides the two leaves of the inter-car door apart (and back).
# Some door parts (the oval window frames) have their node origin at 0,0,0 with the
# geometry built in world space, so grouping uses the mesh AABB centre, not node.position.

const PARTS := ["dwin"]  # only parts that really exist at the inter-car door
const SLIDE := 0.50

var _parts := []      # [node, base_z, side]  side = +1 (near centre) / -1 (outer)
var _ready_done := false

func _ready() -> void:
	_collect(get_parent())
	print("door parts: ", _parts.size())
	_hide_placeholder(get_parent())
	_ready_done = true

func _collect(n: Node) -> void:
	for c in n.get_children():
		var nm := String(c.name)
		var hit := false
		for p in PARTS:
			if nm.begins_with(p):
				hit = true
				break
		if hit and c is Node3D:
			var centre := Vector3.ZERO
			if c is MeshInstance3D and c.mesh != null:
				centre = c.global_transform * c.get_aabb().get_center()
			else:
				centre = c.global_position
			# name-based selection: require a real mesh (the join left 2x2 placeholder meshes at the origin)
			if centre.x > 18.8 and c.mesh.get_aabb().size.length() > 0.05:
				var side := 1.0 if centre.z > -0.26 else -1.0
				_parts.append([c, c.position.z, side])
		_collect(c)

func set_open(k: float) -> void:
	k = clamp(k, 0.0, 1.0)
	for e in _parts:
		e[0].position.z = e[1] + e[2] * SLIDE * k

func _hide_placeholder(n: Node) -> void:
	for c in n.get_children():
		var nm := String(c.name)
		if nm.begins_with("enddoor") or nm.begins_with("endw_b") or nm.begins_with("endwall"):
			if c is Node3D:
				c.visible = false
		_hide_placeholder(c)
