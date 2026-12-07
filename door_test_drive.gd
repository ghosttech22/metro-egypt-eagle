extends Node
var t := 0.0
func _process(delta: float) -> void:
	t += delta
	var d := get_node("../DoorAnim")
	if t < 1.0:
		d.set_open(0.0)
	elif t < 2.4:
		d.set_open(smoothstep(1.0, 2.4, t))
	elif t < 3.6:
		d.set_open(1.0)
	else:
		d.set_open(1.0 - smoothstep(3.6, 5.0, t))
