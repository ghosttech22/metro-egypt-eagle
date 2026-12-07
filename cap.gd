extends Node3D
func _ready() -> void:
	for i in 30:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("OUTF"))
	print("CAP saved ", OS.get_environment("OUTF"))
	get_tree().quit()
