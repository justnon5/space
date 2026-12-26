extends CanvasLayer
## The pilot sees one decision at a time. Diagnostic data is still available on Tab.
const Ink = preload("res://scripts/instrument.gd")
const Scope = preload("res://scripts/spectrum_view.gd")
const Chapter = preload("res://scripts/story.gd").Chapter
const View = preload("res://scripts/phenomena.gd").View
const Veil = preload("res://shaders/veil.gdshader")
const ICE := Ink.ICE
const MILK := Ink.MILK
const AMBER := Ink.AMBER
const SEA := Ink.SEA
const DIM := Ink.DIM
const PHASES := ["前往虫洞", "接近共用星标", "光粒来袭", "撤离港降维", "寻找育苗船", "护送返航", "全员归航"]
const PREVIEW := ["", "光粒打击", "二向箔降维", "黑洞透镜"]
const BUTTONS := {
	"guide": KEY_F1, "pause": KEY_ESCAPE, "pilot": KEY_G, "jump": KEY_E, "skip": KEY_BACKSPACE,
	"next": KEY_RIGHT, "prev": KEY_LEFT, "route": KEY_UP, "shallower": KEY_BRACKETLEFT,
	"deeper": KEY_BRACKETRIGHT, "transmit": KEY_F, "again": KEY_R, "volume": KEY_V,
}
var _container := Ink.new()
var _spectrum := Scope.new()
var _shade := ColorRect.new()
var _game: Node
var _available := false
var _notice := ""
var _ttl := 0.0
var debug_open := false
var _instrument := false

func _ready() -> void:
	layer = 3
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.material = ShaderMaterial.new()
	_shade.material.shader = Veil
	_shade.material.set_shader_parameter("flight", true)
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_container)
	_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_container.draw.connect(_paint)
	_container.add_child(_spectrum)
	_spectrum.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_spectrum.hide()

func toast(msg: String) -> void:
	_notice = msg
	_ttl = 2.0

func refresh(flight: Node, available: bool, dt: float) -> void:
	_game = flight
	_ttl = maxf(0.0, _ttl - dt)
	_available = available
	_container.visible = not flight._showcase
	_shade.visible = _container.visible and not flight.transit.active
	if not _container.visible: return
	_instrument = flight._deck.visible or flight._cockpit.visible
	_container.queue_redraw()
	_spectrum.visible = flight.chapter == Chapter.FIND_ROUTE
	if _spectrum.visible:
		_spectrum.demo = flight._demo
		_spectrum.read_instruments(flight.scan, flight.quarantine, flight.phenomena.elapsed)

func _input(event: InputEvent) -> void:
	if not _game or not _container.is_visible_in_tree(): return
	if event is InputEventMouse and _spectrum.chart.is_visible_in_tree() and _spectrum.chart.pointer(event):
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed): return
	var id := _spectrum.hit(event.position) if _spectrum.visible else ""
	if id.is_empty(): id = _container.hit(event.position)
	if id.is_empty(): return
	get_viewport().set_input_as_handled()
	if _game._demo and id not in ["guide", "pause", "skip"]:
		_game.take_control()
		if id == "take": return
	if id.begins_with("source"):
		_game.scan.select(int(id.right(1)))
	elif id.begins_with("path"):
		_game.quarantine.select_route(int(id.right(1)))
	elif id == "reset_layer":
		_game.quarantine.layer = _game.quarantine.FLIGHT_LAYER
		_game.quarantine.update_map()
	elif id in BUTTONS:
		var key := InputEventKey.new()
		key.physical_keycode = BUTTONS[id]
		key.pressed = true
		if id in ["guide", "pause"] and _game._console:
			_game._console._input(key)
		else:
			_game._unhandled_input(key)

func _paint() -> void:
	if not _game: return
	var d := _container
	var s := d.size
	d.zones.clear()
	if _game.transit.active:
		_crossing(s)
		return
	var view: int = _game.phenomena.mode
	var stage: int = _game.chapter
	var preview := view != View.FLIGHT and stage not in [Chapter.PHOTOID, Chapter.FOIL, Chapter.FIND_ROUTE]
	if not _instrument:
		var title: String = PREVIEW[view] if preview else PHASES[stage]
		var subheading := "星域观测" if preview else ("烬海" if _game.sector == 1 else "灰烬带")
		d.emblem(Vector2(64, 61), 0.77, AMBER)
		d.ink(Vector2(105, 54), "%s     /     %s" % [subheading, "独立预览" if preview else "%02d   —   07" % (stage + 1)], 16, ICE, d.body, 0, true)
		d.ink(Vector2(103, 91), title, 28, MILK, d.bold, 0, true)
		if not preview:
			for i in 7:
				var p := Vector2(105 + i * 23, 108)
				d.line(p, p + Vector2(18, 0), AMBER if i == stage else (ICE if i < stage else Ink.HAIR), 2)
		_help(s.x)
	if view == View.FLIGHT:
		if stage != Chapter.RETURNED:
			_objective(s)
		if not _instrument:
			_telemetry(s)
		_navigation(s)
	elif not _spectrum.visible:
		var verb := "退出预览" if preview else "跳过镜头"
		_action(Vector2(s.x * 0.5, s.y - 60), "skip", "退格", verb, DIM, false)
	if debug_open:
		_debug(s)
	elif _ttl > 0.0:
		var w := d.wide(_notice, 18) + 46
		var p := Vector2((s.x - w) * 0.5, 36 if not _instrument else 113)
		d.plate(Rect2(p, Vector2(w, 44)))
		d.ink(p + Vector2(w * 0.5, 29), _notice, 18, AMBER, d.body, 0.5)

func _help(width: float) -> void:
	var d := _container
	for i in 2:
		var x := width - 225 + i * 102
		var id := "guide" if i == 0 else "pause"
		var hovered := d.region(id, Rect2(x - 24, 31, 100, 45))
		var color := AMBER if hovered else MILK
		d.keycap(Vector2(x, 54), "F1" if i == 0 else "Esc", color, 42)
		d.ink(Vector2(x + 29, 60), "手册" if i == 0 else "暂停", 17, color, d.body, 0, true)

func _crossing(s: Vector2) -> void:
	var d := _container
	var f: float = _game.transit.progress
	var x := s.x * 0.5
	var y := 72.0
	d.ink(Vector2(x, y - 14), "穿越虫洞     %02d%%" % roundi(100.0 * f), 18, MILK, d.bold, 0.5, true)
	d.line(Vector2(x - 107, y), Vector2(x + 107, y), Ink.HAIR, 2.0)
	d.line(Vector2(x - 107, y), Vector2(x - 107 + 214 * f, y), ICE, 2.0)

func _navigation(s: Vector2) -> void:
	var center := Vector2(s.x * 0.5, s.y * (0.735 if _instrument else 1.0) - (0.0 if _instrument else 72.0))
	if _game.chapter == Chapter.RETURNED:
		if _game._console and _game._console.debriefed:
			_action(center, "again", "R", "再次护航", ICE, false)
		return
	if _game._demo: return
	var contact: bool = _game.chapter == Chapter.CONTACT
	if _available and not contact:
		_action(center, "jump", "E", "穿越虫洞", AMBER)
	elif _game._aid:
		_action(center, "pilot", "G", "接管飞行", SEA, false)
	else:
		_action(center, "pilot", "G", "导航至星标" if contact else "自动导航", AMBER)

func _action(center: Vector2, id: String, key: String, label: String, accent: Color, lit := true) -> void:
	var d := _container
	var r := Rect2(center - Vector2(111, 28), Vector2(222, 56))
	var hovering := d.region(id, r)
	if hovering: accent = MILK
	d.plate(r, Color(0.015, 0.041, 0.064, 0.91))
	d.line(r.position, Vector2(r.end.x, r.position.y), Color(accent, 0.97 if lit else 0.46), 1.5)
	d.keycap(r.position + Vector2(42, 29), key, accent, 46)
	d.ink(r.position + Vector2(138, 36), label, 21, accent, d.bold, 0.5)

func _telemetry(s: Vector2) -> void:
	var d := _container
	var left := Vector2(48, s.y - 61)
	var v: float = _game.player.speed
	var auto: bool = _game._aid or _game._demo
	var thrust: float = clampf(v / 51.0, 0.0, 1.0) if auto else _game.player.throttle
	d.ink(left + Vector2(1, -45), "演示模式" if _game._demo else ("自动导航" if auto else "手动飞行"), 17, SEA if auto else ICE, d.bold, 0, true)
	d.ink(left, "%03d" % roundi(v), 44, MILK, d.digits, 0, true)
	d.ink(left + Vector2(84, -3), "m/s", 19, DIM, d.digits, 0, true)
	for i in 24:
		var p := left + Vector2(1 + i * 7, 12)
		d.draw_rect(Rect2(p, Vector2(5, 7)), ICE if i < roundi(24 * thrust) else Ink.HAIR)
	var right := Vector2(s.x - 49, s.y - 64)
	var goal := "共用星标" if _game.chapter == Chapter.CONTACT else "虫洞入口"
	if _game.chapter == Chapter.RETURNED:
		goal = "育苗船"
		d.ink(right, "已抵达", 24, SEA, d.bold, 1, true)
	else:
		var delta: float = _game.player.position.distance_to(_target())
		d.ink(right, "%d m" % roundi(delta), 34, MILK, d.digits, 1, true)
	d.ink(right + Vector2(0, -45), goal, 17, ICE, d.bold, 1, true)

func _target() -> Vector3:
	return _game.FlightGuidance.BEACON if _game.chapter == Chapter.CONTACT else _game.gates[_game.sector].global_position

func _objective(s: Vector2) -> void:
	var d := _container
	var camera: Camera3D = _game._camera
	var local := camera.to_local(_target())
	var pos := camera.unproject_position(_target())
	var viewport := Rect2(Vector2(78, 162), s - Vector2(156, 415))
	var col := SEA if _available else AMBER
	if local.z >= -0.01 or not viewport.has_point(pos):
		var dir := Vector2(local.x, -local.y).normalized() if local.z >= -0.01 else (pos - viewport.get_center()).normalized()
		if dir.is_zero_approx(): dir = Vector2.RIGHT
		var room := viewport.size * 0.5
		var origin := viewport.get_center() + dir * minf(room.x / maxf(absf(dir.x), 0.001), room.y / maxf(absf(dir.y), 0.001))
		var tip := origin + dir * 12
		d.draw_colored_polygon(PackedVector2Array([tip, origin - dir * 9 + dir.orthogonal() * 8, origin - dir * 5, origin - dir * 9 - dir.orthogonal() * 8]), col)
		d.diamond(origin - dir * 21, 6, col)
		return
	# Keep the aperture itself clear when the cockpit fills the frame.
	if _instrument: return
	var r := 16.0 + 2.0 * sin(_game._chapter_clock * 2.3)
	for i in 4:
		var a := i * PI / 2.0 + 0.53
		d.draw_arc(pos, r, a, a + 0.51, 10, Color(0, 0.02, 0.03, 0.65), 4, true)
		d.draw_arc(pos, r, a, a + 0.51, 10, col, 2, true)
	d.diamond(pos, 3, col, true)

func _debug(s: Vector2) -> void:
	var d := _container
	var p := Vector2(s.x * 0.5 - 228, 25)
	var field: Node = _game.fields[_game.sector]
	var values := [
		"渲染诊断    ·    V%d       %d FPS" % [_game._visual_version, Engine.get_frames_per_second()],
		"%s   %d 颗 / %d 面" % [_game.Asteroids.MODE_NAMES[_game._asteroid_mode], field.total, field.submitted_triangles],
		"星云 %d 步     %s" % [_game.QUALITY[_game._quality_index], _game.GateWaves.MODES[_game.gate_waves.mode]],
		"%s    /    %s" % ["电影光影" if _game._cinematic_lighting else "标准光影", _game._music.readout()]
	]
	d.plate(Rect2(p, Vector2(456, 142)))
	for i in values.size():
		d.ink(p + Vector2(20, 35 + 28 * i), values[i], 17, ICE if i == 0 else MILK, d.body)
