extends Node3D
# In-engine lighting for the mobile renderer: one omni per ceiling fixture + brighter emissives.

const MAX_LIGHTS := 16

var _done := false

func _ready() -> void:
	_build(get_parent())

func _mat_name(mi: MeshInstance3D) -> String:
	var m = mi.get_active_material(0)
	if m == null:
		return ""
	return String(m.resource_name)

func _build(root: Node) -> void:
	if _done:
		return
	_done = true
	var lamps := {}      # rounded x -> Vector3 centre
	var emissives := {}  # material name -> count
	_scan(root, lamps, emissives)
	print("lamp clusters: ", lamps.size(), " emissive mats: ", emissives)
	var keys := lamps.keys()
	keys.sort()
	var step := 1
	if keys.size() > MAX_LIGHTS:
		step = int(ceil(float(keys.size()) / MAX_LIGHTS))
	var n := 0
	for i in range(0, keys.size(), step):
		var p: Vector3 = lamps[keys[i]]
		var l := OmniLight3D.new()
		l.position = Vector3(p.x, p.y - 0.06, p.z)
		l.light_color = Color(1.0, 0.95, 0.88)
		l.light_energy = 0.50
		l.omni_range = 3.6
		l.omni_attenuation = 1.2
		l.shadow_enabled = false
		add_child(l)
		n += 1
	print("omni lights added: ", n)

func _scan(n: Node, lamps: Dictionary, emissives: Dictionary) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			var nm := _mat_name(c)
			if nm != "":
				emissives[nm] = int(emissives.get(nm, 0)) + 1
			if nm == "light" or nm == "ledw":
				var centre: Vector3 = c.global_transform * c.get_aabb().get_center()
				if centre.x > 0.0 and centre.x < 21.0:
					var key := int(round(centre.x * 4.0))
					if not lamps.has(key):
						lamps[key] = centre
		_scan(c, lamps, emissives)
