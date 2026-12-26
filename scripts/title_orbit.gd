extends Node3D
## An independent patch of space, well outside either playable sector.
## No physics, time or samples are consumed in the underlying flight.
const Hull := preload("res://scripts/fleet_hull.gd")
const Lens := preload("res://shaders/black_hole.gdshader")
const Plume := preload("res://shaders/drive_plume.gdshader")
const Flare := preload("res://shaders/signal_light.gdshader")
const VFOV := 42.0
var camera := Camera3D.new()
var lens := MeshInstance3D.new()
var lead: Node3D
var scouts: Array[Node3D] = []
var clock := 0.0
var tilt := Vector2.ZERO

func _ready() -> void:
	position = Vector3(0, 5000, 0)
	add_child(camera)
	camera.fov = VFOV
	camera.far = 380.0
	camera.make_current()
	var panel := QuadMesh.new()
	panel.size = Vector2.ONE
	var glass := ShaderMaterial.new()
	glass.shader = Lens
	glass.set_shader_parameter("inclination", 0.246)
	lens.mesh = panel
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.material_override = glass
	add_child(lens)
	lead = _ship(0)
	for i in 2:
		scouts.append(_ship(1))
	# Sunlight from the disk falls on the bow, distinct from the cold engines.
	var sunset := OmniLight3D.new()
	sunset.omni_range = 24.0
	sunset.position = Vector3(10, 4, -25)
	sunset.light_energy = 7.2
	sunset.light_color = Color("#ffae66")
	add_child(sunset)
	advance(0.0)

func _ship(kind: int) -> Node3D:
	var ship := Hull.new().build(kind, false, false)
	add_child(ship)
	ship.material_override.set_shader_parameter("detailed", true)
	for side in [-1.0, 1.0]:
		var x: float = side * Hull.SPAN[kind]
		var gas := MeshInstance3D.new()
		gas.mesh = BoxMesh.new()
		gas.position = Vector3(x, 0, 6.5)
		gas.scale = Vector3(1.5, 1.5, 4.35)
		gas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var plume := ShaderMaterial.new()
		plume.shader = Plume
		gas.material_override = plume
		ship.add_child(gas)
		var star := MeshInstance3D.new()
		star.mesh = QuadMesh.new()
		star.position = Vector3(x, 0, 4.57)
		star.scale = Vector3.ONE * 5.2
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glow := ShaderMaterial.new()
		glow.shader = Flare
		glow.set_shader_parameter("tint", Color("#6bcfff"))
		glow.set_shader_parameter("power", 1.56)
		star.material_override = glow
		ship.add_child(star)
	return ship

func advance(dt: float) -> void:
	clock += dt
	var extent := get_viewport().get_visible_rect().size
	var aspect := extent.aspect()
	var cursor := get_viewport().get_mouse_position() / extent - Vector2(0.5, 0.5)
	tilt = tilt.lerp(cursor.limit_length(0.6), 1.0 - exp(-2.7 * dt))
	var field := 2.0 * tan(deg_to_rad(VFOV * 0.5))
	# The lens stays high and behind the ship. Only the near camera travels.
	lens.position = Vector3(0.215 * aspect * field * 182.0, 0.137 * field * 182.0, -182.0)
	lens.scale = Vector3.ONE * 182.0 * field * minf(1.205, aspect * 0.85)
	lens.rotation.z = 0.095 + sin(clock * 0.051) * 0.023
	camera.position = Vector3(tilt.x * 0.79 + 0.36 * sin(clock * 0.18), -tilt.y * 0.59 + 0.19 * sin(clock * 0.22), 0)
	lead.position = Vector3(0.201 * aspect * field * 20.0, -2.46 + 0.22 * sin(clock * 0.46), -20.0)
	lead.rotation = Vector3(0.15 + sin(clock * 0.27) * 0.025, -0.93 + sin(clock * 0.12) * 0.095, -0.19 + 0.06 * sin(clock * 0.21))
	lead.scale = Vector3.ONE * clampf(aspect * 0.605, 0.72, 1.11)
	for i in scouts.size():
		var scout := scouts[i]
		var z := 45.0 + 18.0 * i
		scout.position = Vector3((-0.005 + i * 0.416) * aspect * field * z, (0.082 + i * 0.16) * field * z + 0.42 * sin(clock * 0.27 + i), -z)
		scout.rotation = Vector3(0.12, -0.71 + i * 1.3, -0.17 + i * 0.37)
		scout.scale = Vector3.ONE * 0.65
