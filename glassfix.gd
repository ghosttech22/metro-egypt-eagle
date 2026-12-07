extends Node3D
# Test: make the door glass transparent/reflective and un-mirror the door sticker textures.
func _ready() -> void:
	var seen := {}
	_fix(get_parent().get_node("Cab"), seen)
	print("materials touched: ", seen.keys())

func _fix(n: Node, seen: Dictionary) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh != null:
			var a: AABB = c.global_transform * c.get_aabb()
			var ctr: Vector3 = a.get_center()
			if absf(ctr.x - 8.07) < 0.5 and ctr.z > 1.35 and ctr.y < 2.3:
				var mm = c.get_active_material(0)
				print("DOORPART %s mat=%s c=(%.2f,%.2f,%.2f) sz=(%.2f,%.2f)" % [String(c.name), String(mm.resource_name) if mm != null else "-", ctr.x, ctr.y, ctr.z, a.size.x, a.size.y])
		if c is MeshInstance3D and c.mesh != null:
			var m: Material = c.get_active_material(0)
			if m != null:
				var nm := String(m.resource_name)
				if nm == "dglass" or nm == "glass" or nm == "glass2" or nm == "leafwin" or String(c.name).begins_with("leafG"):
					var g := StandardMaterial3D.new()
					g.resource_name = "dglass_fixed"
					g.albedo_color = Color(0.80, 0.86, 0.92, 0.30)
					g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					g.roughness = 0.05
					g.metallic = 0.35
					g.metallic_specular = 0.85
					g.cull_mode = BaseMaterial3D.CULL_DISABLED
					c.material_override = g
					seen["dglass"] = true
				elif nm.begins_with("dstk_"):
					var s: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
					s.uv1_scale = Vector3(-1.0, 1.0, 1.0)
					s.uv1_offset = Vector3(1.0, 0.0, 0.0)
					c.material_override = s
					seen[nm] = true
		_fix(c, seen)
