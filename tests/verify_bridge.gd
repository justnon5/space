extends SceneTree
## Exercise the actual menu scene through the input dispatcher, including reloads.
const Screen = preload("res://scripts/flight_console.gd").Screen
const Chapter = preload("res://scripts/story.gd").Chapter
const Nursery = preload("res://scripts/nursery_ship.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, explanation: String) -> void:
	checks += 1
	if condition: return
	failures += 1
	push_error(explanation)

func _frames(count: int) -> void:
	for i in count: await process_frame

func _press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
	await _frames(4)

func _until(condition: Callable, limit: int) -> bool:
	for i in limit:
		if condition.call(): return true
		await process_frame
	return false

func _run() -> void:
	if change_scene_to_file("res://launch.tscn") != OK:
		quit(1)
		return
	await scene_changed
	var game: Node = current_scene
	var bridge: Control = game._console
	var start: Vector3 = game.player.position
	await _frames(10)
	_check(bridge.screen == Screen.TITLE and not paused, "Title starts live")
	_check(start.is_equal_approx(game.player.position) and game._chapter_clock == 0.0, "Flight waits for the pilot")
	await _press(KEY_F1)
	_check(bridge.screen == Screen.MANUAL and paused, "Manual over the title")
	await _press(KEY_ESCAPE)
	_check(bridge.screen == Screen.TITLE and not paused, "Close manual to title")
	await _press(KEY_ENTER)
	_check(bridge.screen == Screen.FLIGHT and not game._on_title and game._chapter_clock > 0, "Start from title")
	await _press(KEY_G)
	_check(game._aid, "Guidance can be enabled")
	await _press(KEY_ESCAPE)
	_check(bridge.screen == Screen.PAUSE and paused, "Escape pauses instead of quitting")
	start = game.player.position
	var clock: float = game._chapter_clock
	await _press(KEY_F1)
	await _press(KEY_F1)
	_check(bridge.screen == Screen.PAUSE and paused, "Guide restores the paused menu")
	_check(start.is_equal_approx(game.player.position) and clock == game._chapter_clock, "Pause freezes navigation and dialogue")
	await _press(KEY_P)
	_check(bridge.screen == Screen.FLIGHT and not paused and clock < game._chapter_clock, "Resume")
	await _press(KEY_D)
	_check(not game._aid, "Manual input takes over guidance")
	await _press(KEY_R)
	_check(current_scene != null and not is_instance_valid(game) and not current_scene._on_title, "Restart directly into flight")
	await _press(KEY_ESCAPE)
	for i in 3: await _press(KEY_DOWN)
	await _press(KEY_ENTER)
	_check(current_scene._on_title and not paused, "Return from pause to title")
	await _press(KEY_D)
	_check(current_scene._demo and current_scene._showcase, "Start cinematic demo")
	await _press(KEY_P)
	_check(current_scene._console.actions.has("take"), "Takeover action in demo pause")
	await _press(KEY_DOWN)
	await _press(KEY_ENTER)
	_check(not current_scene._demo and not paused and not current_scene._showcase, "Take over in place")
	await _press(KEY_P)
	current_scene._console._activate("home")
	await _frames(5)
	await _press(KEY_V)
	game = current_scene
	bridge = game._console
	var chart: Control = game._hud._spectrum.chart
	var field: Node = game.quarantine
	_check(game._from_lab and game.chapter == Chapter.FIND_ROUTE and game.sector == 1, "Launch route lab")
	_check(chart.is_visible_in_tree() and not game.scan.confirmed and field.route == 0, "Lab starts with raw data")
	await _press(KEY_V)
	_check(not chart.visible, "Toggle back to lens")
	await _press(KEY_V)
	_check(chart.visible, "Reopen 3D volume")
	var old_angle: float = chart._azimuth
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.position = chart.get_global_rect().get_center()
	button.pressed = true
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(70, 36)
	_check(chart.pointer(button) and chart.pointer(drag) and not is_equal_approx(old_angle, chart._azimuth), "Rotate using the real chart viewport")
	button.pressed = false
	_check(chart.pointer(button) and not chart._grab, "Release chart drag")
	await _press(KEY_UP)
	await _press(KEY_F)
	_check(field.clear() and game.chapter == Chapter.FIND_ROUTE, "Safe path alone is insufficient")
	await _press(KEY_DOWN)
	await _press(KEY_RIGHT)
	await _frames(153)
	_check(game.scan.target == 1 and game.scan.confirmed and game.nursery._search.visible, "Two FFT matches reveal the distant ship")
	var peak: float = field.peak
	var at: Vector2 = field.peak_at
	var depth: float = float(field.FLIGHT_LAYER) / (field.SIZE - 1)
	_check(absf(peak - field.sample(Vector3(at.x, at.y, depth))) < 0.00001, "3D peak marker matches flight test")
	await _press(KEY_BRACKETLEFT)
	_check(field.layer == field.FLIGHT_LAYER - 1, "Cycle the displayed plane")
	field.layer = 0
	field.update_map()
	await _press(KEY_BRACKETLEFT)
	_check(field.layer == 0 and is_equal_approx(peak, field.peak) and not field.clear(), "A clean slice cannot bypass the flight limit")
	await _press(KEY_F)
	_check(game.chapter == Chapter.FIND_ROUTE, "Confirmed ship cannot override unsafe route")
	await _press(KEY_UP)
	_check(field.clear() and field.peak < 0.12 and peak > 0.93, "Safe detour and unsafe direct peak")
	await _press(KEY_F)
	_check(game.chapter == Chapter.ACCORD and game.nursery.ship.visible and not chart.is_visible_in_tree(), "Transmit brings the nursery ship into formation")
	await _press(KEY_G)
	_check(await _until(func(): return game.transit.eligible(game.gate_relative()), 850), "Return gate within range")
	await _press(KEY_E)
	_check(game.transit.active, "Enter return gate")
	_check(await _until(func(): return game.chapter == Chapter.RETURNED, 240), "Convoy reaches home")
	_check(game.nursery.ship.visible and game.sector == 0, "Nursery ship appears on the far side")
	_check(Nursery.flash_pair(0.43) > 0.99 and Nursery.flash_pair(1.19) > 0.99 and Nursery.flash_pair(0.8) < 0.01, "Two separated signal pulses")
	_check(await _until(func(): return bridge.screen == Screen.LOG, 510) and paused, "Open debrief only after the last line")
	await _press(KEY_ENTER)
	_check(not paused and bridge.debriefed and bridge.screen == Screen.FLIGHT, "Continue into free flight")
	await _press(KEY_R)
	_check(current_scene._from_lab and not current_scene.scan.confirmed and not current_scene.quarantine.clear(), "Lab reset discards previous lock")
	print("Flight console checks: %d | failures: %d" % [checks, failures])
	quit(1 if failures else 0)
