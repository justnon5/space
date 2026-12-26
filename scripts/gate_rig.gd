extends Node3D
## The concentric frames are shared between both gates. Each is one indexed
## surface, including the lamp rails and segmented shields.
const Steel := preload("res://shaders/gate_frame.gdshader")
const SPAR := Color(0.081, 0.127, 0.174)
const PLATE := Color(0.44, 0.46, 0.43)
const JOINT := Color(0.019, 0.031, 0.048)
const ORANGE := Color(0.77, 0.22, 0.047)
const PILOT := Color(0.79, 0.91, 1.0, 0.4)
const RUNNER := Color(1.0, 0.64, 0.215, 0.1)
static var _fixed_mesh: ArrayMesh
static var _moving_mesh: ArrayMesh
var _rotor := MeshInstance3D.new()
var _material := ShaderMaterial.new()
var _surface: SurfaceTool
var _unlock := 0.0

func assemble(sector: int) -> void:
	if not _fixed_mesh:
		_fixed_mesh = _outer()
		_moving_mesh = _inner()
	var stator := MeshInstance3D.new()
	stator.mesh = _fixed_mesh
	_rotor.mesh = _moving_mesh
	_material.shader = Steel
	_material.set_shader_parameter("sector", float(sector))
	for part: MeshInstance3D in [stator, _rotor]:
		part.material_override = _material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	rotation.z = 0.29 if sector == 0 else -0.23

func tick(dt: float, charge: float, ready_to_enter: bool) -> void:
	_unlock = move_toward(_unlock, 1.0 if ready_to_enter else 0.0, 3.8 * dt)
	_rotor.rotation.z = fposmod(_rotor.rotation.z + (0.036 + charge * charge * 0.10) * dt, TAU)
	_material.set_shader_parameter("unlock", _unlock)
	_material.set_shader_parameter("charge", charge)

func _start() -> void:
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface.set_smooth_group(-1)

func _finish() -> ArrayMesh:
	_surface.generate_normals()
	_surface.index()
	var out := _surface.commit()
	_surface = null
	return out

func _outer() -> ArrayMesh:
	_start()
	for n in 3:
		var a := TAU * n / 3.0 + PI / 6.0
		# Three open trusses leave gaps through which the refracted sky is visible.
		_arc(a, 1.37, 30.1, -0.4, 0.74, 1.02, SPAR, 32)
		_arc(a, 1.39, 30.5, 0.0, 0.21, 1.32, PLATE, 32)
		_arc(a, 1.15, 32.1, -0.25, 0.19, 0.35, PLATE, 25)
		_arc(a, 1.14, 32.14, -0.01, 0.096, 0.13, PILOT, 25)
		for j in range(-6, 7):
			var angle := a + j * 0.097
			_arc(angle, 0.071, 30.23, 0.29, 0.93, 0.42, PLATE if j % 3 == 0 else SPAR, 2)
			_arc(angle, 0.011, 31.18, 0.0, 1.92, 0.41, JOINT, 1)
			_arc(angle, 0.012, 31.48, 0.19, 1.24, 0.22, ORANGE if j % 3 == 0 else PLATE, 1)
		_arc(a, 0.24, 31.35, 0.11, 4.63, 2.53, JOINT, 8)
		_arc(a, 0.18, 32.4, 0.78, 4.09, 1.86, SPAR, 5)
		_arc(a, 0.135, 33.3, 1.76, 2.34, 0.15, PLATE, 4)
		_arc(a, 0.071, 32.2, 1.89, 1.08, 0.24, JOINT, 2)
		_arc(a, 0.052, 32.2, 2.05, 0.54, 0.15, RUNNER, 2)
		for sign_x in [-1.0, 1.0]:
			_arc(a + sign_x * .132, .031, 31.15, 0.84, 4.7, 1.03, ORANGE, 1)
			_arc(a + sign_x * .687, .043, 30.13, 0.2, 1.31, 1.63, PLATE, 1)
			_arc(a + sign_x * .687, .019, 30.13, 1.07, 1.43, 0.27, RUNNER, 1)
			for k in 5:
				_arc(a + sign_x * (.19 + k * .052), .023, 30.28, .54, .41, .18, PILOT, 1)
	return _finish()

func _inner() -> ArrayMesh:
	_start()
	for n in 6:
		var a := n * TAU / 6.0
		_arc(a, .84, 28.55, -0.85, 0.41, 0.69, JOINT, 19)
		_arc(a, .83, 28.68, -0.52, 0.37, 0.25, SPAR, 19)
		_arc(a, .79, 28.46, -0.39, 0.155, 0.22, PILOT, 19)
		for j in 8:
			_arc(a + (j - 3.5) * 0.096, 0.029, 28.21, -0.36, 0.71, 0.42, SPAR if j % 3 else PLATE, 1)
		_arc(a + 0.39, .032, 28.30, -0.21, 1.32, .76, ORANGE, 1)
		_arc(a + 0.39, .014, 28.15, .21, 1.10, .17, RUNNER, 1)
	return _finish()

func _section(a: float, radius: float, depth: float, w: float, h: float) -> PackedVector3Array:
	var axis := Vector3(cos(a), sin(a), 0)
	var pts := PackedVector3Array()
	for v: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		pts.append(axis * (radius + w * v.x * .5) + Vector3.BACK * (depth + v.y * h * .5))
	return pts

func _arc(a: float, arc: float, radius: float, z: float, width: float, depth: float, finish: Color, sections: int) -> void:
	_surface.set_color(finish)
	var p := _section(a - arc * 0.5, radius, z, width, depth)
	_quad(p[0], p[1], p[2], p[3])
	for k in sections:
		var q := _section(a + arc * ((k + 1.0) / sections - .5), radius, z, width, depth)
		for i in 4:
			var j := (i + 1) % 4
			_quad(p[i], q[i], q[j], p[j])
		p = q
	_quad(p[3], p[2], p[1], p[0])

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p: Vector3 in [a, b, c, a, c, d]:
		_surface.add_vertex(p)
