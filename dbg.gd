extends Node3D
func _ready() -> void:
	var d = get_parent().get_node_or_null("DoorAnim")
	d.set_open(1.0)
	for e in d._parts:
		if String(e[0].name).begins_with("dwin"):
			print("winslide ", e[0].name, " base=", snapped(e[1],0.0001), " now=", snapped(e[0].position.z,0.0001), " side=", e[2])
