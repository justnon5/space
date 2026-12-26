extends "res://scripts/instrument.gd"
## A chart, not a second model. The volume shader, slice image and flight test
## consume the same measured grid. Only the viewing transformation is local.
const Cloud = preload("res://scripts/quarantine.gd")
const Volume = preload("res://shaders/route_volume.gdshader")
const THICKNESS := 0.62
var _plane := ColorRect.new()
var _paint := ShaderMaterial.new()
var _cloud: Cloud
var _azimuth := 0.38
var _elevation := 0.57
var _spin := true
var _grab := false
var _elapsed := 0.0
var _right := Vector3.RIGHT
var _up := Vector3.UP
var _scale := 1.0

func _ready() -> void:
	_plane.mouse_filter = MOUSE_FILTER_IGNORE
	_paint.shader = Volume
	_paint.set_shader_parameter("thickness", THICKNESS)
	_plane.material = _paint
	_plane.show_behind_parent = true
	add_child(_plane)
	_plane.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visibility_changed.connect(_cancel_grab)

func _cancel_grab() -> void:
	_grab = false

func update_view(data: Cloud) -> void:
	if data != _cloud:
		_cloud = data
		_paint.set_shader_parameter("samples", _cloud.volume())
		_paint.set_shader_parameter("threshold", Cloud.LIMIT)
	_paint.set_shader_parameter("plane", _height(_cloud.layer))

func _height(layer: int) -> float:
	return (float(layer) / (Cloud.SIZE - 1) - 0.5) * THICKNESS

func _process(dt: float) -> void:
	if not is_visible_in_tree() or not _cloud: return
	_elapsed += dt
	var turn := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var rise := float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	if turn or rise:
		_rotate(Vector2(turn, rise) * 1.35 * dt)
	if _spin: _azimuth = 0.38 + 0.19 * sin(_elapsed * 0.37)
	_scale = minf(size.x / 1.68, size.y / 1.59)
	_right = Vector3(cos(_azimuth), sin(_azimuth), 0.0)
	var across := Vector3(-_right.y, _right.x, 0.0)
	var sight := across * cos(_elevation) - Vector3.BACK * sin(_elevation)
	_up = _right.cross(sight)
	_paint.set_shader_parameter("axis_x", _right)
	_paint.set_shader_parameter("axis_y", _up)
	_paint.set_shader_parameter("sight", sight)
	_paint.set_shader_parameter("extent", size / _scale)
	queue_redraw()

func _rotate(angles: Vector2) -> void:
	_spin = false
	_azimuth = wrapf(_azimuth + angles.x, -PI, PI)
	_elevation = clampf(_elevation + angles.y, 0.13, 1.46)

func pointer(event: InputEventMouse) -> bool:
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if event.pressed and get_global_rect().has_point(event.position):
			_grab = true
			return true
		if not event.pressed:
			var held := _grab
			_grab = false
			return held
	if event is InputEventMouseMotion and _grab:
		if (event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT)) == 0:
			_grab = false
			return false
		_rotate(Vector2(-event.relative.x, event.relative.y) * 0.007)
		return true
	return false

func _project(x: float, y: float, z: float) -> Vector2:
	var v := Vector3(x - 0.5, y - 0.5, z)
	return size * 0.5 + Vector2(_right.dot(v), -_up.dot(v)) * _scale

func _quad(layer: int) -> PackedVector2Array:
	var z := _height(layer)
	return PackedVector2Array([_project(0, 0, z), _project(1, 0, z), _project(1, 1, z), _project(0, 1, z), _project(0, 0, z)])

func _draw() -> void:
	if not _cloud or _scale < 10.0: return
	var base := _quad(0)
	var top := _quad(Cloud.SIZE - 1)
	draw_polyline(base, Color(ICE, 0.39), 1.3, true)
	draw_polyline(top, Color(ICE, 0.45), 1.3, true)
	for i in 4:
		line(base[i], top[i], Color(ICE, 0.43), 1.3)
		for p: Vector2 in [base[i], top[i]]:
			draw_circle(p, 2.5, ICE, true, -1, true)
		for j in range(1, 8):
			var tick := base[i].lerp(top[i], j * 0.125)
			line(tick - Vector2(2, 0), tick + Vector2(2, 0), Color(ICE, 0.51))
	draw_polyline(_quad(_cloud.layer), Color(ICE, 0.87), 1.6, true)
	var route: Array = _cloud.TRACKS[_cloud.route]
	var poly := PackedVector2Array()
	for xy: Vector2 in route:
		poly.append(_project(xy.x, xy.y, _height(Cloud.FLIGHT_LAYER)))
	var color := SEA if _cloud.clear() else Color("#ffd497")
	draw_polyline(poly, Color(0.03, 0.019, 0.028, 0.78), 6, true)
	draw_polyline(poly, color, 2.4, true)
	for pt: Vector2 in poly:
		draw_circle(pt, 6.3, INK, true, -1, true)
		draw_circle(pt, 5.1, color, false, 2, true)
	var peak := _project(_cloud.peak_at.x, _cloud.peak_at.y, _height(Cloud.FLIGHT_LAYER))
	var tint := SEA if _cloud.clear() else WARN
	draw_circle(peak, 9.5, Color(INK, 0.86), true, -1, true)
	diamond(peak, 6.4, tint, true)
	draw_arc(peak, 13 + sin(_elapsed * 3), 0, TAU, 40, tint, 1.5, true)
	var lean := -1.0 if peak.x > size.x * 0.63 else 1.0
	var anchor := peak + Vector2(34 * lean, -43 if peak.y > 105 else 43)
	line(peak, anchor, tint, 1.3)
	line(anchor, anchor + Vector2(97 * lean, 0), tint, 1.3)
	ink(anchor + Vector2(4 * lean, -9), "峰值 %.3f" % _cloud.peak, 17, tint, bold, 0.0 if lean > 0 else 1.0, true)
