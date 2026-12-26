extends Node3D

const Rock = preload("res://assets/materials/rock.tres")
const SUBDIVISIONS := [3, 1, 0]
const TRIANGLES := [1280, 80, 20]
const SHAPE_COUNT := 3
const CRATERS := [
	Vector4(0.48, 0.55, 0.68, 0.31), Vector4(-0.77, 0.49, -0.22, 0.25),
	Vector4(0.13, -0.88, 0.53, 0.29), Vector4(0.84, -0.26, -0.46, 0.22),
]
const MODE_NAMES := ["INSTANCED LOD", "INSTANCED HIGH", "INDIVIDUAL HIGH"]
const FACES := [
	Vector3i(0, 11, 5), Vector3i(0, 5, 1), Vector3i(0, 1, 7), Vector3i(0, 7, 10), Vector3i(0, 10, 11),
	Vector3i(1, 5, 9), Vector3i(5, 11, 4), Vector3i(11, 10, 2), Vector3i(10, 7, 6), Vector3i(7, 1, 8),
	Vector3i(3, 9, 4), Vector3i(3, 4, 2), Vector3i(3, 2, 6), Vector3i(3, 6, 8), Vector3i(3, 8, 9),
	Vector3i(4, 9, 5), Vector3i(2, 4, 11), Vector3i(6, 2, 10), Vector3i(8, 6, 7), Vector3i(9, 8, 1)
]

var total := 0
var submitted_triangles := 0
var bands := Vector3i.ZERO
var mode := 0

var _poses: Array[Transform3D] = []
var _tints := PackedColorArray()
var _batches: Array[MultiMeshInstance3D] = []
var _lod_meshes: Array[ArrayMesh] = []
var _individual: Node3D
var _surface_noise := FastNoiseLite.new()
var _crater_rotation := Basis.IDENTITY
var _last_view := Vector3(INF, INF, INF)

func build(seed_value: int, count: int, sector: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_surface_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_surface_noise.frequency = 1.0
	for i in count:
		var z := rng.randf_range(-1380.0, 210.0)
		var x := rng.randf_range(-440.0, 440.0)
		var y := rng.randfn(-27.0 + 0.15 * x, 44.0)
		if absf(x) < 37.0 and absf(y) < 25.0:
			x += 39.0 if x >= 0.0 else -39.0
		# Keep a clear approach, while preserving distant silhouettes in two
		# orbital bands. The population and seed remain the same for all LODs.
		var near := 1.0 - smoothstep(175.0, 630.0, absf(z))
		var spread := 1.0 - smoothstep(12.0, 120.0, absf(y))
		y += (11.0 if i % 5 == 0 else -29.0) * spread
		y += 8.0 * sin(x * 0.018 + z * 0.011)
		if absf(x) < 35.0 and absf(y) < 32.0:
			y = -35.0 - absf(y) * 0.5
		if sector == 0 and z > -45.0 and x < -20.0 and y > -35.0:
			y -= 82.0
		var rock_size := exp(rng.randf_range(-0.37, 2.27)) * (0.61 + 0.18 * near)
		var axes := Vector3(rock_size, rock_size * rng.randf_range(0.52, 0.98), rock_size * rng.randf_range(0.70, 1.30))
		var orientation := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU))
		_poses.append(Transform3D(orientation.scaled_local(axes), Vector3(x, y, z)))
		var tone := rng.randf_range(0.0, 1.0)
		var dark := Color("#8d9699") if sector == 0 else Color("#8e7263")
		var pale := Color("#cbc3b4") if sector == 0 else Color("#d4b9a1")
		_tints.append(dark.lerp(pale, tone))

	# A few silhouettes frame the departure lane and the exit point.
	for item: Vector4 in [
		Vector4(-54, -22, -29, 7), Vector4(89, -19, -85, 6), Vector4(-113, 31, -97, 8),
		Vector4(79, -28, -119, 15), Vector4(-60, -40, 77, 9), Vector4(43, 47, 49, 8)
	]:
		var orientation := Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()))
		_poses.append(Transform3D(orientation.scaled_local(Vector3(1.0, 0.72, 1.16) * item.w), Vector3(item.x, item.y, item.z)))
		_tints.append(Color("#91a9bf") if sector == 0 else Color("#c1a19b"))
	total = _poses.size()
	_build_batches(seed_value)

func _build_batches(seed_value: int) -> void:
	var capacity := ceili(float(total) / SHAPE_COUNT)
	for shape in SHAPE_COUNT:
		_surface_noise.seed = seed_value + shape * 211
		_crater_rotation = Basis.from_euler(Vector3(0.51, 1.19, 0.82) * shape)
		for level: int in SUBDIVISIONS:
			var rock := _rock_mesh(level)
			_lod_meshes.append(rock)
			var instances := MultiMesh.new()
			instances.transform_format = MultiMesh.TRANSFORM_3D
			instances.use_colors = true
			instances.mesh = rock
			instances.instance_count = capacity
			instances.visible_instance_count = 0
			instances.custom_aabb = AABB(Vector3(-1000, -450, -1780), Vector3(2000, 900, 2330))
			var batch := MultiMeshInstance3D.new()
			batch.multimesh = instances
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(batch)
			_batches.append(batch)

func set_mode(value: int) -> void:
	mode = value
	_last_view = Vector3(INF, INF, INF)
	if mode == 2 and _individual == null:
		_individual = Node3D.new()
		add_child(_individual)
		var palette: Array[StandardMaterial3D] = []
		for i in 8:
			var paint := Rock.duplicate() as StandardMaterial3D
			paint.albedo_color = _tints[0].lerp(_tints[-1], float(i) / 7.0)
			palette.append(paint)
		for i in total:
			var rock := MeshInstance3D.new()
			rock.mesh = _lod_meshes[(i % SHAPE_COUNT) * SUBDIVISIONS.size()]
			rock.transform = _poses[i]
			rock.material_override = palette[i % palette.size()]
			rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_individual.add_child(rock)
	if _individual != null:
		_individual.visible = mode == 2
	for batch in _batches:
		batch.visible = mode != 2

func update_view(view: Vector3) -> void:
	if _last_view.distance_squared_to(view) < 64.0:
		return
	_last_view = view
	bands = Vector3i.ZERO
	if mode == 2:
		bands.x = total
		submitted_triangles = total * TRIANGLES[0]
		return
	var visible_counts := PackedInt32Array()
	visible_counts.resize(_batches.size())
	for i in total:
		var d2 := view.distance_squared_to(_poses[i].origin)
		var band := 0
		if mode == 0:
			if d2 >= 270.0 * 270.0:
				band = 2
			elif d2 >= 112.0 * 112.0:
				band = 1
		var batch_index := (i % SHAPE_COUNT) * SUBDIVISIONS.size() + band
		var mm := _batches[batch_index].multimesh
		var instance_index := visible_counts[batch_index]
		mm.set_instance_transform(instance_index, _poses[i])
		mm.set_instance_color(instance_index, _tints[i])
		visible_counts[batch_index] += 1
		bands[band] += 1
	for i in _batches.size():
		_batches[i].multimesh.visible_instance_count = visible_counts[i]
	submitted_triangles = bands.x * TRIANGLES[0] + bands.y * TRIANGLES[1] + bands.z * TRIANGLES[2]

func _rock_mesh(subdivision: int) -> ArrayMesh:
	var phi := (1.0 + sqrt(5.0)) * 0.5
	var points := [
		Vector3(-1, phi, 0), Vector3(1, phi, 0), Vector3(-1, -phi, 0), Vector3(1, -phi, 0),
		Vector3(0, -1, phi), Vector3(0, 1, phi), Vector3(0, -1, -phi), Vector3(0, 1, -phi),
		Vector3(phi, 0, -1), Vector3(phi, 0, 1), Vector3(-phi, 0, -1), Vector3(-phi, 0, 1)
	]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(Rock)
	var normals: Dictionary[Vector3, Vector3] = {}
	for face: Vector3i in FACES:
		_triangle(surface, points[face.x].normalized(), points[face.y].normalized(), points[face.z].normalized(), subdivision, normals)
	return surface.commit()

func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, level: int, normals: Dictionary[Vector3, Vector3]) -> void:
	if level > 0:
		var ab := (a + b).normalized()
		var bc := (b + c).normalized()
		var ca := (c + a).normalized()
		_triangle(surface, a, ab, ca, level - 1, normals)
		_triangle(surface, ab, b, bc, level - 1, normals)
		_triangle(surface, ca, bc, c, level - 1, normals)
		_triangle(surface, ab, bc, ca, level - 1, normals)
		return
	var pa := _rock_point(a)
	var pb := _rock_point(b)
	var pc := _rock_point(c)
	var face_normal := (pb - pa).cross(pc - pa).normalized()
	var directions := [a, c, b]
	var points := [pa, pc, pb]
	for i in directions.size():
		var radial: Vector3 = directions[i]
		if not normals.has(radial):
			normals[radial] = _rock_normal(radial)
		var shade := 0.81 + 0.14 * _surface_noise.get_noise_3dv(radial * 3.2 + Vector3(12, 4, 7))
		surface.set_color(Color(shade, shade * 0.98, shade * 0.95))
		surface.set_normal(face_normal.lerp(normals[radial], 0.80).normalized())
		surface.add_vertex(points[i])

func _rock_normal(direction: Vector3) -> Vector3:
	# Estimate the normal of the displaced surface on either side of the vertex.
	var axis := Vector3.UP if absf(direction.y) < 0.9 else Vector3.RIGHT
	var tangent := direction.cross(axis).normalized() * 0.025
	var bitangent := direction.cross(tangent)
	var across := _rock_point((direction + tangent).normalized()) - _rock_point((direction - tangent).normalized())
	var along := _rock_point((direction + bitangent).normalized()) - _rock_point((direction - bitangent).normalized())
	return across.cross(along).normalized()

func _rock_point(direction: Vector3) -> Vector3:
	var p := direction * 1.75
	var ridge := 1.0 - absf(_surface_noise.get_noise_3dv(p * 2.55 + Vector3(5, 8, 9)))
	var bump := 1.0 + _surface_noise.get_noise_3dv(p * 0.73) * 0.45 + (ridge * ridge - 0.45) * 0.11
	for crater: Vector4 in CRATERS:
		var center := _crater_rotation * Vector3(crater.x, crater.y, crater.z).normalized()
		var distance := (direction - center).length() / crater.w
		if distance < 1.36:
			var bowl := 1.0 - smoothstep(0.0, 0.88, distance)
			var rim := 1.0 - smoothstep(0.0, 0.36, absf(distance - 1.0))
			bump += crater.w * (0.26 * rim - 0.45 * bowl)
	return direction * bump
