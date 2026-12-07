extends Node3D
# Slides the two leaves of the inter-car door apart (and back).
# Parts are selected by name only. The window panes (dwin*) were exported with their
# geometry in world space and no node translation, so their base z comes from the mesh
# AABB; every other door part is placed by its node position.

const PARTS := ["dleaf", "dwin", "dst", "dstr", "dsts", "dhs", "dgt", "dgo"]
const SLIDE := 0.55

var _parts := []      # [node, base_z, side]  side = +1 / -1

func _ready() -> void:
	_collect(get_parent())
	print("door parts: ", _parts.size())
	_hide_placeholder(get_parent())

func _is_part(nm: String) -> bool:
	for p in PARTS:
		if nm == p or nm.begins_with(p + "_") or nm.begins_with(p + "."):
			return true
	return false

func _collect(n: Node) -> void:
	for c in n.get_children():
		if c is Node3D and _is_part(String(c.name)):
			var pz: float = c.position.z
			if absf(pz) < 0.01 and c is MeshInstance3D and c.mesh != null:
				pz = c.get_aabb().get_center().z
			var side := 1.0 if pz > -0.255 else -1.0
			_parts.append([c, c.position.z, side])
		_collect(c)

func set_open(k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	for e in _parts:
		e[0].position.z = e[1] + e[2] * SLIDE * k

func _hide_placeholder(n: Node) -> void:
	for c in n.get_children():
		var nm := String(c.name)
		if nm.begins_with("enddoor") or nm.begins_with("endw_b") or nm.begins_with("endwall"):
			if c is Node3D:
				c.visible = false
		_hide_placeholder(c)
