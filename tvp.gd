extends Node3D
func walk(n: Node, out: Array):
	if n is MeshInstance3D: out.append(n)
	for c in n.get_children(): walk(c, out)
func _ready():
	var d := GLTFDocument.new(); var st := GLTFState.new()
	var err := d.append_from_file("res://tv/tevy_plain.glb", st)
	print("LOAD ", err)
	var root: Node = d.generate_scene(st)
	add_child(root)
	var ms := []; walk(root, ms)
	var bb: AABB
	var first := true
	for m in ms:
		var a: AABB = m.global_transform * m.get_aabb()
		bb = a if first else bb.merge(a); first = false
	print("BB ", bb)
	var ctr := bb.get_center()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.55, 0.62, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.7, 0.72, 0.75)
	env.ambient_light_energy = float(OS.get_environment("AMB")) if OS.get_environment("AMB") != "" else 0.5
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 30, 0); sun.light_energy = 1.6; add_child(sun)
	var cam := Camera3D.new(); cam.far = 500; cam.near = 0.05; add_child(cam)
	var ic := OS.get_environment("CAM").split(",")
	cam.fov = float(ic[6])
	cam.position = Vector3(float(ic[0]), float(ic[1]), float(ic[2]))
	if OS.get_environment("INL") == "1":
		for i in range(5):
			var o := OmniLight3D.new(); o.position = Vector3(bb.position.x + bb.size.x * (0.1 + 0.2*i), bb.position.y + 3.0, ctr.z); o.omni_range = 7.0; o.light_energy = 1.5; add_child(o)
	cam.look_at(Vector3(float(ic[3]), float(ic[4]), float(ic[5])))
	for i in 8: await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("OUTF"))
	get_tree().quit()
