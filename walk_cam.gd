extends Camera3D
# Walkthrough camera: calm, human paced. Godot coords: +X along the car, Y up, Z = -BlenderY.

var t := 0.0
var dist := 0.0
var prev_pos := Vector3.ZERO

# each segment: t0, t1, p0, p1, ease   (p = x, y, z, yaw)
var SEG := [
	[0.0, 1.0, Vector4(3.00, 1.600, 0.05, 0.00), Vector4(4.20, 1.600, 0.02, 0.00), false],
	[1.0, 4.0, Vector4(4.20, 1.600, 0.02, 0.00), Vector4(7.90, 1.600, 0.00, 0.00), false],
	[4.0, 5.4, Vector4(7.90, 1.600, 0.00, 0.00), Vector4(8.35, 1.580, 0.12, 0.30), true],
	[5.4, 6.8, Vector4(8.35, 1.580, 0.12, 0.30), Vector4(8.45, 1.150, 0.50, 0.38), true],
	[6.8, 9.0, Vector4(8.45, 1.150, 0.50, 0.38), Vector4(8.45, 1.150, 0.50, 0.38), true],
	[9.0, 11.3, Vector4(8.45, 1.150, 0.50, 0.38), Vector4(8.45, 1.150, 0.50, -0.30), true],
	[11.3, 12.9, Vector4(8.45, 1.150, 0.50, -0.30), Vector4(8.45, 1.150, 0.50, -0.30), true],
	[12.9, 15.3, Vector4(8.45, 1.150, 0.50, -0.30), Vector4(8.45, 1.150, 0.50, 0.55), true],
	[15.3, 16.7, Vector4(8.45, 1.150, 0.50, 0.55), Vector4(8.45, 1.150, 0.50, 0.55), true],
	[16.7, 17.9, Vector4(8.45, 1.150, 0.50, 0.55), Vector4(8.45, 1.150, 0.50, 0.05), true],
	[17.9, 19.3, Vector4(8.45, 1.150, 0.50, 0.05), Vector4(8.60, 1.580, 0.10, 0.00), true],
	[19.3, 20.1, Vector4(8.60, 1.580, 0.10, 0.00), Vector4(8.90, 1.600, 0.00, 0.00), true],
	[20.1, 28.6, Vector4(8.90, 1.600, 0.00, 0.00), Vector4(17.00, 1.600, 0.00, 0.00), false],
	[28.6, 30.6, Vector4(17.00, 1.600, 0.00, 0.00), Vector4(18.60, 1.600, 0.00, 0.00), false],
	[30.6, 32.2, Vector4(18.60, 1.600, 0.00, 0.00), Vector4(19.90, 1.600, 0.00, 0.00), false],
	[32.2, 33.2, Vector4(19.90, 1.600, 0.00, 0.00), Vector4(20.10, 1.600, 0.00, 0.00), true],
]

func _smoother(x: float) -> float:
	x = clamp(x, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)

var _door: Node = null

func _ready() -> void:
	t = float(OS.get_environment("T0"))
	position = Vector3(3.00, 1.600, 0.05)
	prev_pos = position
	_door = get_parent().get_node_or_null("DoorAnim")

func _process(delta: float) -> void:
	t += delta
	var p := Vector4(1.60, 1.600, 0.05, 0.00)
	var walking := false
	for s in SEG:
		if t >= s[0] and t <= s[1]:
			var u: float = (t - s[0]) / max(s[1] - s[0], 0.0001)
			if s[4]:
				u = _smoother(u)
			p = s[2].lerp(s[3], u)
			if not s[4] and abs(s[3].x - s[2].x) > 0.2:
				walking = true
			break
		if t > s[1]:
			p = s[3]
	var np := Vector3(p.x, p.y, p.z)
	dist += np.distance_to(prev_pos)
	prev_pos = np
	# gentle walking bob: 1.5 cm, driven by distance so it stays locked to the steps
	var bob := 0.0
	var sway := 0.0
	if walking:
		bob = 0.015 * sin(dist / 0.72 * TAU)
		sway = 0.012 * sin(dist / 0.72 * PI)
	position = np + Vector3(0.0, bob, 0.0)
	if _door:
		if t < 29.6:
			_door.set_open(0.0)
		elif t < 31.0:
			_door.set_open(smoothstep(29.6, 31.0, t))
		elif t < 32.4:
			_door.set_open(1.0)
		else:
			_door.set_open(1.0 - smoothstep(32.4, 33.8, t))
	# base -90 deg so the camera looks along +X (down the car), then the yaw keys on top
	rotation = Vector3(-0.02 * sin(dist / 0.72 * TAU), -PI / 2.0 + p.w + sway * 0.5, sway * 0.25)
