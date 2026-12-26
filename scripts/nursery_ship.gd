extends Node3D
## Rescue craft. A rotating habitat and two warm running lights distinguish it
## from the gunships. The receiver's signal and the mast share the same cadence.
const FleetHull := preload("res://scripts/fleet_hull.gd")
const Light := preload("res://shaders/signal_light.gdshader")
const Plume := preload("res://shaders/drive_plume.gdshader")
const Chapter := preload("res://scripts/story.gd").Chapter
const View := preload("res://scripts/phenomena.gd").View
const ARK_SPAN := 2.52
const MAST := Vector3(0.0, 2.39, 3.38)
const FLASH := Color("#ffb35a")
var ship := Node3D.new()
var _habitat := Node3D.new()
var _lantern: MeshInstance3D
var _search: MeshInstance3D
var _jets: Array[MeshInstance3D] = []
var _bearing: float = 0.0
var _last_lock := false
var _signal_time := 0.0

class Hull extends FleetHull:
	const PEARL := Color(0.74, 0.79, 0.76)
	const OCHRE := Color(0.90, 0.33, 0.043)
	const WINDOW := Color(1.0, 0.62, 0.17, 0.27)
	const INLAY := Color(0.019, 0.15, 0.18)

	func keel() -> MeshInstance3D:
		_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surface.set_smooth_group(-1)
		_loft(Vector3(0, 0, -10.4), 0.54, 0.42, Vector3(0, 0, -8), 1.42, 1.16, PEARL)
		_loft(Vector3(0, 0, -8), 1.42, 1.16, Vector3(0, 0, -6), 1.28, 1.04, INLAY)
		_block(Vector3(0, 0, -2.0), Vector3(1.82, 1.60, 10.3), KEEL)
		_block(Vector3(0, 0, 2.3), Vector3(2.37, 2.0, 2.54), PEARL)
		_block(Vector3(0, 0, 3.39), Vector3(2.43, 1.46, 0.68), INLAY)
		_block(Vector3(0, 1.66, 3.10), Vector3(0.17, 1.58, 0.23), BRASS)
		_block(Vector3(0, 2.31, 3.12), Vector3(1.04, 0.13, 0.26), KEEL)
		_block(Vector3(0, 2.4, 3.13), Vector3(0.39, 0.16, 0.26), WINDOW)
		for side in [-1.0, 1.0]:
			_drive(side, ARK_SPAN, true)
			_loft(Vector3(0.66 * side, 0, -0.72), 0.55, 0.74, Vector3(2.39 * side, 0, 3.46), 0.83, 0.56, PEARL)
			_loft(Vector3(1.7 * side, 0.4, 1.14), 0.29, 0.37, Vector3(3.81 * side, 0.98, 3.74), 0.24, 0.43, OCHRE)
			_block(Vector3(side * 2.56, 0.7, 2.35), Vector3(0.78, 0.29, 2.84), PEARL)
			for i in 5:
				_block(Vector3(side * 1.31, 0.38, -7.79 + i * 0.32), Vector3(0.12, 0.16, 0.18), WINDOW)
				_block(Vector3(side * 0.52, -0.32 + i * 0.16, 3.78), Vector3(0.65, 0.071, 0.09), WINDOW)
		for i in 7:
			_block(Vector3(0, 0, -5.8 + i * 0.94), Vector3(2.15, 1.99, 0.42), OCHRE if i in [0, 6] else STEEL)
		return _finish()

	func carousel() -> MeshInstance3D:
		_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surface.set_smooth_group(-1)
		# Rotate the vertices of the entire truss, including its recessed windows.
		for i in 12:
			_bearing = TAU * i / 12.0
			if i % 2 == 0:
				_block(Vector3(0, 1.99, 0), Vector3(0.32, 2.60, 0.50), STEEL)
				_block(Vector3(0, 2.17, 0), Vector3(0.14, 2.03, 0.61), OCHRE)
			_block(Vector3(0, 3.29, 0), Vector3(1.79, 0.74, 3.65), INLAY)
			_block(Vector3(0, 3.76, 0.0), Vector3(1.78, 0.40, 3.04), PEARL)
			_block(Vector3(0, 3.75, -1.43), Vector3(1.97, 0.49, 0.21), OCHRE)
			for j in 4:
				_block(Vector3(0, 3.96, -0.85 + j * 0.57), Vector3(1.53, 0.10, 0.27), INLAY)
				for col in 3:
					_block(Vector3(-0.47 + col * 0.47, 4.025, -0.85 + j * 0.57), Vector3(0.38, 0.054, 0.14), WINDOW)
			for end in [-1, 1]:
				_block(Vector3(0, 3.18, end * 1.78), Vector3(1.63, 0.66, 0.29), PEARL)
				_block(Vector3(0, 3.25, end * 1.95), Vector3(1.64, 0.23, 0.09), OCHRE)
				_block(Vector3(0, 3.25, end * 2.01), Vector3(1.17, 0.081, 0.08), WINDOW)
		return _finish()

	var _bearing := 0.0
	func _section(center: Vector3, w: float, h: float) -> PackedVector3Array:
		var ring := super._section(center, w, h)
		if _bearing == 0.0: return ring
		var frame := Basis(Vector3.BACK, _bearing)
		for i in ring.size():
			ring[i] = frame * ring[i]
		return ring

	func _finish() -> MeshInstance3D:
		_surface.generate_normals()
		_surface.index()
		var out := MeshInstance3D.new()
		out.mesh = _surface.commit()
		var paint := ShaderMaterial.new()
		paint.shader = FleetSkin
		paint.set_shader_parameter("span", ARK_SPAN)
		paint.set_shader_parameter("radius", 0.72)
		paint.set_shader_parameter("detailed", true)
		out.material_override = paint
		return out

func _ready() -> void:
	add_child(ship)
	ship.add_child(Hull.new().keel())
	ship.add_child(_habitat)
	_habitat.position.z = -3.06
	_habitat.add_child(Hull.new().carousel())
	_lantern = _light(ship, 11.0)
	_lantern.position = MAST
	_search = _light(self, 32.0)
	_search.material_override.render_priority = 4
	for side in [-1, 1]:
		var gas := MeshInstance3D.new()
		gas.mesh = BoxMesh.new()
		gas.position = Vector3(ARK_SPAN * side, 0, 5.38)
		gas.scale = Vector3(1.67, 1.67, 2.34)
		var paint := ShaderMaterial.new()
		paint.shader = Plume
		paint.set_shader_parameter("tint", Color("#87e5d9"))
		gas.material_override = paint
		gas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ship.add_child(gas)
		_jets.append(gas)
	ship.hide()
	_search.hide()

func _light(parent: Node, width: float) -> MeshInstance3D:
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * width
	quad.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = Light
	material.set_shader_parameter("tint", FLASH)
	quad.material_override = material
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(quad)
	return quad

static func flash_pair(seconds: float) -> float:
	var t := fposmod(seconds, 3.85)
	var delta := minf(absf(t - 0.43), absf(t - 1.19))
	return 1.0 - smoothstep(0.04, 0.275, delta)

func follow(flight: Node, dt: float) -> void:
	var stage: int = flight.chapter
	_search.visible = stage == Chapter.FIND_ROUTE and flight.scan.confirmed
	if _search.visible:
		if not _last_lock: _signal_time = 0.0
		_signal_time += dt
		var lens: Node3D = flight.phenomena._lens
		# The distant source follows the projected disk, not the screen center.
		_search.position = lens.to_global(Vector3(26.5, -31.5, -3.0))
		_search.material_override.set_shader_parameter("power", 0.09 + 7.0 * flash_pair(_signal_time))
	_last_lock = _search.visible
	ship.visible = stage in [Chapter.ACCORD, Chapter.RETURNED] and flight.phenomena.mode == View.FLIGHT
	if not ship.visible: return
	var t: float = flight._chapter_clock
	var lead: Node3D = flight.player
	var join := smoothstep(0.0, 3.3, t) if stage == Chapter.ACCORD else 1.0
	var berth := Vector3(-11.0, 4.5 + 0.53 * sin(t * 0.8), -16.0)
	var approach := Vector3(-29.0, 9.0, -44.0).lerp(berth, join)
	var desired := lead.to_global(approach)
	# On emergence, take the new sector's transform while the tunnel is opaque.
	var snap: bool = t < dt * 1.5 or ship.position.distance_to(desired) > 85.0 or flight.transit.active
	var blend := 1.0 if snap else 1.0 - exp(-4.8 * dt)
	ship.position = ship.position.lerp(desired, blend)
	ship.basis = ship.basis.slerp(lead.basis * Basis(Vector3.UP, -0.49 * (1.0 - join)), blend).orthonormalized()
	_bearing = fposmod(_bearing + dt * 0.17, TAU)
	_habitat.rotation.z = _bearing
	_lantern.material_override.set_shader_parameter("power", 0.12 + 5.6 * flash_pair(t))
	for jet in _jets:
		jet.scale.z = 1.15 + 0.082 * flight.player.speed
		jet.position.z = 4.21 + jet.scale.z * 0.5
