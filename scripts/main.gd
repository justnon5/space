extends Node3D

const FlightConsole = preload("res://scripts/flight_console.gd")
@export var launch_menu := false
static var _next_run := ""
var _console: FlightConsole
var _on_title := false
var _from_lab := false
var _restarting := false
var _clean := false
var _trace := false

const NurseryShip = preload("res://scripts/nursery_ship.gd")
const Asteroids = preload("res://scripts/asteroids.gd")
const Craft = preload("res://scripts/craft.gd")
const FlightGuidance = preload("res://scripts/flight_guidance.gd")
const Effects = preload("res://scripts/effects.gd")
const FleetBattle = preload("res://scripts/fleet_battle.gd")
const Phenomena = preload("res://scripts/phenomena.gd")
const Sound = preload("res://scripts/sound.gd")
const GameplayMusic = preload("res://scripts/gameplay_music.gd")
const GateRig = preload("res://scripts/gate_rig.gd")
const GateWaves = preload("res://scripts/gate_waves.gd")
const BeaconScan = preload("res://scripts/beacon_scan.gd")
const CinematicGrade = preload("res://scripts/cinematic_grade.gd")
const SceneDissolve = preload("res://scripts/scene_dissolve.gd")
const FlightHUD = preload("res://scripts/flight_hud.gd")
const Story = preload("res://scripts/story.gd")
const StoryCaptions = preload("res://scripts/story_captions.gd")
const ObserverCockpit = preload("res://scripts/observer_cockpit.gd")
const FlightDeck = preload("res://scripts/flight_deck.gd")
const Quarantine = preload("res://scripts/quarantine.gd")
const Transit = preload("res://scripts/transit.gd")
const Tideworld = preload("res://shaders/ocean_world.gdshader")
const Atmosphere = preload("res://shaders/atmosphere.gdshader")
const SkyVolume = preload("res://scripts/sky_volume.gd")
const StarAtlas = preload("res://assets/sky/starmap.exr")
const Nebula = preload("res://shaders/nebula.gdshader")
const Wormhole = preload("res://shaders/wormhole.gdshader")
const Planet = preload("res://shaders/planet.gdshader")
const Rings = preload("res://shaders/planet_rings.gdshader")
const Tunnel = preload("res://shaders/voltage_tunnel.gdshader")

const SECTOR_SUNS := [Vector3(-0.7, 0.72, 0.44), Vector3(0.64, 0.56, 0.53)]
const QUALITY := [12, 22, 36]
const ROCK_COUNT := 1024
const CHASE_DISTANCE := 31.0
const CHASE_PITCH := 0.12
const GATE_CAMERA_OFFSET := Vector3(-11.0, 7.0, 14.0)
const OBSERVER_FORMATION_SLOT := Vector3(-12.3, 6.0, 5.8)
const OBSERVER_SLOT := Vector3(-15.5, 7.8, 17.6)
const OBSERVER_EYE := Vector3(0.0, 1.035, -1.64) * Craft.SIZE[1]
const CHASE_FOV := 58.0
const WIDE_FOV := 69.0
const Chapter = Story.Chapter

var sector := 0
var transit := Transit.new()
var player: Craft
var fields: Array[Asteroids] = []
var gates: Array[MeshInstance3D] = []
var _sky := ShaderMaterial.new()
var _worlds: Array[Node3D] = []
var gate_waves := GateWaves.new()
var scan := BeaconScan.new()
var quarantine := Quarantine.new()
var _rigs: Array[GateRig] = []
var _gate_materials: Array[ShaderMaterial] = []
var _escort: Array[Craft] = []
var _observer: Craft
var _opposition: Array[Craft] = []
var _camera := Camera3D.new()
var _cockpit := ObserverCockpit.new()
var _deck := FlightDeck.new()
var _departure_planet: MeshInstance3D
var _planet_materials: Array[ShaderMaterial] = []
var _ring_material: ShaderMaterial
var _effects := Effects.new()
var _battle := FleetBattle.new()
var nursery := NurseryShip.new()
var _sound := Sound.new()
var _music := GameplayMusic.new()
var phenomena := Phenomena.new()
var _environment := Environment.new()
var _key_light := DirectionalLight3D.new()
var _rim_light := DirectionalLight3D.new()
var _guidance := FlightGuidance.new()
var _aid := false:
	set(enabled):
		if _aid == enabled:
			return
		_aid = enabled
		_guidance.joining = false
		_recenter = enabled
var _quality_index := 1
var _asteroid_mode := 0
var _sector_clock := 0.0
var _skirmish_clock := 0.0
var _next_cue := 0.0
var _skirmish_index := 0
var _visited := false
var _field_clock := 0.0
var _demo := false
var chapter := Chapter.DEPARTURE
var _chapter_clock := 0.0
var _showcase := false
var _tactical := false
var _camera_yaw := 0.0
var _camera_pitch := CHASE_PITCH
var _camera_distance := CHASE_DISTANCE
var _camera_snap := true
var _recenter := false
var _head_look := Vector2.ZERO
var _gate_mix := 0.0
static var _preferred_visual_version := 5
var _visual_version := 5
var _dissolve := SceneDissolve.new()
var _manual_camera := false
var _reveal := 1.0
var _entry_position := Vector3.ZERO
var _entry_basis := Basis.IDENTITY
var _entry_sector := 0
var _entry_camera_weight := 0.0
var _hud := FlightHUD.new()
var _story := Story.new()
var _captions := StoryCaptions.new()
static var _show_story := true
var _transit_layer := CanvasLayer.new()
var _game_grade := CinematicGrade.new()
var _cinematic_lighting := true
var _exposure := 1.0
var _glare := 0.52
var _grade_clock := 0.0
var _overlay: ColorRect
var _tunnel := ShaderMaterial.new()

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var start := _next_run
	_next_run = ""
	_trace = "--trace-flight" in args
	if start.is_empty() and "--lab" in args: start = "lab"
	_demo = start == "demo" or (start.is_empty() and "--demo" in args)
	_clean = start.is_empty() and "--clean" in args
	_on_title = launch_menu and (start == "home" or (start.is_empty() and not _demo and not _clean and "--play" not in args))
	_showcase = _demo or _clean
	_captions.visible = _show_story and not _clean
	_setup_environment()
	_build_sector(0)
	_build_sector(1)
	player = _craft(0, false, Vector3(0.0, 0.0, 25.0))
	_escort.append(_craft(1, false, Vector3(-18, -5, 9)))
	_escort.append(_craft(2, false, Vector3(22, 7, 14)))
	_observer = _craft(1, false, OBSERVER_FORMATION_SLOT)
	_observer.fit_observation_hardware()
	for i in 3:
		_opposition.append(_craft(i, true, Vector3.ZERO))
	add_child(_effects)
	add_child(_battle)
	add_child(_sound)
	add_child(_music)
	_effects.fired.connect(_sound.fire)
	_effects.impacted.connect(_sound.impact)
	_battle.sound_cue.connect(_sound.battle_cue)
	add_child(phenomena)
	add_child(nursery)
	add_child(_camera)
	_camera.add_child(_cockpit)
	_camera.add_child(_deck)
	add_child(quarantine)
	gate_waves.advance(0.0)
	for material in _gate_materials:
		material.set_shader_parameter("wave_height", gate_waves.texture)
	_camera.current = true
	_camera.fov = CHASE_FOV
	set_visual_version(_preferred_visual_version)
	_camera.near = 0.26
	_camera.far = 2800.0
	transit.midpoint.connect(_mid_transit)
	transit.arrived.connect(_exit_transit)
	add_child(_hud)
	add_child(_captions)
	add_child(_dissolve)
	_setup_transit_overlay()
	_setup_game_grade()
	_apply_sector()
	_update_camera(0.0)
	fields[sector].update_view(_camera.global_position)

	if launch_menu:
		var overlay := CanvasLayer.new()
		overlay.layer = 10
		add_child(overlay)
		_console = FlightConsole.new()
		overlay.add_child(_console)
		_console.bind(self, _on_title, _clean)
		if start == "lab": begin_lab()
	if _trace:
		print("FLIGHT start=", start, " title=", _on_title, " demo=", _demo, " clean=", _clean, " chapter=", chapter)

func depart(demo: bool, guided: bool) -> void:
	_on_title = false
	_demo = demo
	_aid = guided
	_showcase = demo
	_hud.show()
	_captions.visible = _show_story
	_dissolve.begin(0.52)
	_hud.refresh(self, false, 0.0)

func begin_lab() -> void:
	_from_lab = true
	sector = 1
	_visited = true
	player.position = FlightGuidance.BEACON + Vector3(0, 0, 60)
	player.speed = 0.0
	player.throttle = 0.20
	_apply_sector()
	_story_view(Chapter.FIND_ROUTE, Phenomena.View.BLACK_HOLE)
	_hud._spectrum.chart.show()

func take_control() -> void:
	if not _demo: return
	_demo = false
	_showcase = false
	if _aid:
		player.throttle = clampf(player.speed / 36.0, 0.0, 1.0)
		_aid = false
	_hud.toast("已接手护航")

func new_run(home: bool) -> void:
	if _restarting: return
	_restarting = true
	_next_run = "home" if home else ("demo" if _demo else "fly")
	if _from_lab and not home: _next_run = "lab"
	# Keep the current viewport alive until this input event finishes dispatching.
	get_tree().reload_current_scene.call_deferred()

func _exit_tree() -> void:
	gate_waves.finish()

func _physics_process(delta: float) -> void:
	if _on_title:
		return
	transit.advance(delta)
	if phenomena.mode != Phenomena.View.FLIGHT:
		return
	_sector_clock += delta
	if transit.active:
		_entry_pose()
	else:
		if _aid:
			_follow_objective(delta)
		else:
			player.pilot(delta, _key(KEY_A) - _key(KEY_D), _key(KEY_UP) - _key(KEY_DOWN),
				_key(KEY_Q) - _key(KEY_Z), _key(KEY_W) - _key(KEY_S), not _demo and Input.is_physical_key_pressed(KEY_SHIFT))
		if chapter == Chapter.CONTACT and player.position.distance_to(FlightGuidance.BEACON) < 61.0:
			_story_view(Chapter.PHOTOID, Phenomena.View.PHOTOID)
			return
		if chapter == Chapter.ACCORD and _demo and _chapter_clock > 1.4:
			_aid = true
			if transit.eligible(gate_relative()):
				request_jump()
		if _demo and sector == 0 and not _visited:
			if _sector_clock > 1.4:
				_aid = true
			var entry_time := 6.2 if _visual_version >= 4 else 4.0
			if _visual_version >= 5:
				entry_time = 12.6
			if _sector_clock > entry_time and transit.eligible(gate_relative()):
				request_jump()
		_formation(delta)
		_cycle_skirmish(delta)

func _process(delta: float) -> void:
	if _on_title:
		_update_music(delta)
		_update_game_grade(delta)
		return
	var last_view := phenomena.mode
	phenomena.advance(delta)
	if chapter == Chapter.FIND_ROUTE:
		scan.advance(delta)
	elif not transit.active and phenomena.mode == Phenomena.View.FLIGHT:
		gate_waves.advance(delta, not _camera.is_position_behind(gates[sector].global_position))
	_advance_story(delta)
	if last_view != phenomena.mode:
		_camera_snap = true
	if phenomena.mode == Phenomena.View.FLIGHT:
		_update_camera(delta)
	else:
		_cockpit.hide()
		_deck.hide()
		_observer.hide()
	phenomena.update_view(_camera, sector)
	nursery.follow(self, delta)
	var local := gate_relative()
	var available := transit.eligible(local)
	var gate_sound := 0.0
	if not transit.active and transit.cooldown <= 0.0 and phenomena.mode == Phenomena.View.FLIGHT and local.z >= -2.0:
		var range_gain := 1.0 - smoothstep(22.0, 145.0, local.length())
		var lane_gain := 1.0 - smoothstep(14.0, 65.0, Vector2(local.x, local.y).length())
		gate_sound = range_gain * lane_gain
	_sound.update_mix(delta, gate_sound, phenomena.mode, phenomena.elapsed, phenomena.playback_rate)
	_update_music(delta)
	var charge := 1.0 if transit.active else clampf(1.0 - local.length() / 170.0, 0.0, 0.66)
	_gate_materials[sector].set_shader_parameter("charge", charge)
	_rigs[sector].tick(delta, charge, available and chapter in [Chapter.DEPARTURE, Chapter.ACCORD])
	_overlay.visible = transit.active
	if transit.active:
		_tunnel.set_shader_parameter("progress", transit.progress)
	_field_clock -= delta
	if _field_clock <= 0.0:
		fields[sector].update_view(_camera.global_position)
		_field_clock = 0.18
	_update_game_grade(delta)
	_update_story()
	_hud.refresh(self, available, delta)

func _unhandled_input(event: InputEvent) -> void:
	if _on_title or _restarting:
		return
	if _demo and event is InputEventKey and event.pressed:
		if event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
			take_control()
			return
		if chapter == Chapter.FIND_ROUTE and event.physical_keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_F, KEY_V, KEY_BRACKETLEFT, KEY_BRACKETRIGHT]:
			take_control()
		elif event.physical_keycode in [KEY_E, KEY_G, KEY_A, KEY_D, KEY_UP, KEY_DOWN, KEY_Q, KEY_Z, KEY_C, KEY_1, KEY_2, KEY_3]:
			return
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
		_manual_camera = true
		_recenter = false
		if _deck.visible or _cockpit.visible:
			_head_look.x = clampf(_head_look.x - event.relative.x * 0.006, -0.40, 0.40)
			_head_look.y = clampf(_head_look.y + event.relative.y * 0.005, -0.27, 0.27)
			return
		_camera_yaw = wrapf(_camera_yaw - event.relative.x * 0.006, -PI, PI)
		_camera_pitch = clampf(_camera_pitch + event.relative.y * 0.005, -0.75, 0.95)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_manual_camera = true
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_camera_distance = maxf(16.0, _camera_distance * 0.88)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_camera_distance = minf(110.0, _camera_distance * 1.14)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_A, KEY_D, KEY_Q, KEY_Z, KEY_UP, KEY_DOWN, KEY_C] and chapter != Chapter.FIND_ROUTE:
			_manual_camera = true
		if _aid and not _demo and event.physical_keycode in [KEY_W, KEY_S, KEY_A, KEY_D, KEY_UP, KEY_DOWN, KEY_Q, KEY_Z]:
			player.throttle = clampf(player.speed / 36.0, 0.0, 1.0)
			_aid = false
		match event.physical_keycode:
			KEY_1:
				_observe(Phenomena.View.PHOTOID)
			KEY_2:
				_observe(Phenomena.View.FOIL)
			KEY_3:
				_observe(Phenomena.View.BLACK_HOLE)
			KEY_BACKSPACE:
				if chapter != Chapter.FIND_ROUTE:
					phenomena.start(Phenomena.View.FLIGHT)
					_camera_snap = true
			KEY_F:
				if not transmit_corridor() and chapter == Chapter.FIND_ROUTE:
					_hud.toast("请先完成双峰识别" if not scan.confirmed else "污染峰值超限，请选择绕行")
			KEY_E:
				if not request_jump() and not transit.active and phenomena.mode == Phenomena.View.FLIGHT:
					if chapter == Chapter.CONTACT:
						_hud.toast("先接近共用星标")
					elif chapter != Chapter.RETURNED:
						_hud.toast("尚未进入虫洞范围，按 G 自动对准")
			KEY_G:
				if not transit.active and phenomena.mode == Phenomena.View.FLIGHT and chapter != Chapter.RETURNED:
					_aid = not _aid
			KEY_C:
				_tactical = not _tactical
				_reveal = 0.0
				_camera_snap = true
			KEY_V:
				if chapter == Chapter.FIND_ROUTE and not _showcase:
					_hud._spectrum.toggle_chart()
			KEY_TAB:
				_hud.debug_open = not _hud.debug_open
			KEY_F2:
				set_asteroid_mode((_asteroid_mode + 1) % Asteroids.MODE_NAMES.size())
				_hud.toast(Asteroids.MODE_NAMES[_asteroid_mode])
			KEY_F3:
				_quality_index = (_quality_index + 1) % QUALITY.size()
				_sky.set_shader_parameter("ray_steps", QUALITY[_quality_index])
				_hud.toast("星云采样  ·  %d 步" % QUALITY[_quality_index])
			KEY_F4:
				gate_waves.mode = (gate_waves.mode + 1) % GateWaves.MODES.size()
				for material in _gate_materials:
					material.set_shader_parameter("wave_mode", gate_waves.mode)
				_hud.toast(GateWaves.MODES[gate_waves.mode])
			KEY_LEFT, KEY_RIGHT:
				if chapter == Chapter.FIND_ROUTE:
					scan.select(scan.target + (1 if event.physical_keycode == KEY_RIGHT else -1))
			KEY_UP, KEY_DOWN:
				if chapter == Chapter.FIND_ROUTE:
					quarantine.select_route(quarantine.route + 1)
			KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
				if chapter == Chapter.FIND_ROUTE:
					var offset := 1 if event.physical_keycode == KEY_BRACKETRIGHT else -1
					quarantine.layer = clampi(quarantine.layer + offset, 0, Quarantine.SIZE - 1)
					quarantine.update_map()
			KEY_F5:
				set_cinematic_lighting(not _cinematic_lighting)
				_hud.toast("电影光影" if _cinematic_lighting else "标准光影")
			KEY_F6:
				_music.toggle()
				_hud.toast(_music.readout())
			KEY_F7:
				_music.cycle()
				_hud.toast(_music.readout())
			KEY_F8:
				set_visual_version(_visual_version % 5 + 1)
				_hud.toast("视觉版本  ·  V%d" % _visual_version)
			KEY_SPACE:
				if not transit.active and phenomena.mode == Phenomena.View.FLIGHT:
					_emit_player_trace()
			KEY_H:
				_showcase = not _showcase
			KEY_N:
				_captions.visible = not _captions.visible
				_show_story = _captions.visible
			KEY_R:
				new_run(false)
			KEY_ESCAPE:
				get_tree().quit()

func _observe(view: Phenomena.View) -> void:
	if transit.active or chapter in [Chapter.PHOTOID, Chapter.FOIL, Chapter.FIND_ROUTE]:
		return
	phenomena.start(view)
	_camera_snap = true

func _set_chapter(next: Chapter) -> void:
	if _visual_version >= 5 and next in [Chapter.PHOTOID, Chapter.FOIL, Chapter.ACCORD]:
		_dissolve.begin(0.72 if next == Chapter.PHOTOID else 0.95, not _showcase)
	if _trace:
		print("FLIGHT chapter=", Chapter.keys()[next], " sector=", sector, " peak=", snappedf(quarantine.peak, 0.001))
	chapter = next
	_chapter_clock = 0.0

func _story_view(next: Chapter, view: Phenomena.View) -> void:
	_battle.clear()
	if _visual_version < 5:
		_sound.clear_spatial()
	_aid = false
	_set_chapter(next)
	phenomena.start(view, _visual_version >= 5 and next == Chapter.FIND_ROUTE)
	_camera_snap = true
	if next == Chapter.FIND_ROUTE:
		scan.select(1 if _demo else 0)
		quarantine.select_route(1 if _demo and not _demo_chart() else 0)

func _demo_chart() -> bool:
	return _demo and launch_menu and not _clean and _visual_version >= 5

func _advance_story(delta: float) -> void:
	_chapter_clock += delta
	if chapter == Chapter.PHOTOID and phenomena.mode == Phenomena.View.FLIGHT:
		_story_view(Chapter.FOIL, Phenomena.View.FOIL)
	elif chapter == Chapter.FOIL and phenomena.mode == Phenomena.View.FLIGHT:
		_story_view(Chapter.FIND_ROUTE, Phenomena.View.BLACK_HOLE)
	elif chapter == Chapter.FIND_ROUTE and _demo:
		# Once the two flashes have played, show both measurements before transmitting.
		var explain := _demo_chart()
		if explain and _chapter_clock >= 6.1 and not _hud._spectrum.chart.visible:
			_showcase = false
			_hud._spectrum.chart.show()
			if _trace: print("FLIGHT direct=", snappedf(quarantine.peak, 0.001), " matched=", scan.confirmed)
		if quarantine.route != 1 and (not explain or _chapter_clock >= 9.15):
			quarantine.select_route(1)
		var wait := 12.25 if explain else (6.4 if _visual_version >= 5 else 4.4)
		if _chapter_clock >= wait and transmit_corridor():
			_showcase = true

func transmit_corridor() -> bool:
	if chapter != Chapter.FIND_ROUTE or not scan.confirmed or not quarantine.clear():
		return false
	_set_chapter(Chapter.ACCORD)
	phenomena.start(Phenomena.View.FLIGHT)
	_camera_snap = true
	_sound.acknowledge()
	return true

func gate_relative() -> Vector3:
	return gates[sector].to_local(player.global_position)

func request_jump() -> bool:
	if chapter in [Chapter.CONTACT, Chapter.RETURNED] or phenomena.mode != Phenomena.View.FLIGHT:
		return false
	if not transit.begin(gate_relative(), _visual_version >= 5 and chapter == Chapter.DEPARTURE):
		return false
	_entry_camera_weight = _gate_mix
	_entry_position = player.position
	_entry_basis = player.basis
	_entry_sector = sector
	_aid = false
	_tunnel.set_shader_parameter("sector", float(sector))
	var portal := Vector2(0.5, 0.5)
	var center := gates[sector].global_position
	if _visual_version >= 5 and not _camera.is_position_behind(center):
		var uv := _camera.unproject_position(center) / get_viewport().get_visible_rect().size
		portal = uv.clamp(Vector2(0.25, 0.25), Vector2(0.75, 0.75))
	_tunnel.set_shader_parameter("entrance", portal)
	_tunnel.set_shader_parameter("extended", _visual_version >= 5)
	_sound.jump(transit.duration)
	return true

func set_asteroid_mode(value: int) -> void:
	_asteroid_mode = value
	fields[sector].set_mode(value)
	fields[sector].update_view(_camera.global_position)

func _follow_objective(delta: float) -> void:
	var slow_approach := _visual_version >= 5 and _demo and chapter == Chapter.DEPARTURE
	_guidance.guide(player, gates[sector], chapter == Chapter.CONTACT, delta, 15.5 if slow_approach else 51.0)

func _drift_from_tunnel() -> void:
	# Arrive at the same exit coordinate with forward momentum already visible.
	var remaining := (1.0 - transit.progress) * transit.duration
	var z := 79.0 + player.speed * remaining / (1.0 + remaining)
	var drift := Vector3.BACK * (z - player.position.z)
	player.position += drift
	for ship in _escort:
		ship.position += drift

func _entry_pose() -> void:
	if sector != _entry_sector:
		if transit.duration == Transit.LONG_CROSSING:
			_drift_from_tunnel()
		return
	var entrance := gates[_entry_sector]
	var turn := smoothstep(0.0, 0.27, transit.progress)
	player.basis = _entry_basis.slerp(entrance.global_basis, turn).orthonormalized()
	var approach := smoothstep(0.0, 0.49, transit.progress)
	var previous := player.position
	player.position = _entry_position.lerp(entrance.global_position - entrance.global_basis.z * 16.0, approach)
	if transit.duration == Transit.LONG_CROSSING:
		var advance := player.position - previous
		var u := clampf(transit.progress / 0.49, 0.0, 1.0)
		var path_length := _entry_position.distance_to(entrance.global_position - entrance.global_basis.z * 16.0)
		player.speed = 6.0 * u * (1.0 - u) * path_length / (0.49 * transit.duration)
		player.visual_bank(0.0, get_physics_process_delta_time(), false)
		_observer.position += advance
		for escort in _escort:
			escort.position += advance
			escort.speed = player.speed
			escort.visual_bank(0.0, get_physics_process_delta_time(), false)

func _mid_transit() -> void:
	# Reset the outgoing view only while the tunnel fully covers the scene.
	_manual_camera = false
	_reveal = 1.0
	_tactical = false
	_camera_yaw = 0.0
	_camera_pitch = CHASE_PITCH
	_camera_distance = CHASE_DISTANCE
	_head_look = Vector2.ZERO
	_gate_mix = 0.0
	sector = 1 - sector
	_visited = _visited or sector == 1
	_apply_sector()
	player.position = Vector3(0.0, 0.0, 79.0 if sector == 1 else -88.0)
	player.basis = Basis.IDENTITY if sector == 1 else Basis(Vector3.UP, PI)
	player.speed = 14.0
	_place_wing()
	_camera_snap = true

func _exit_transit() -> void:
	if transit.duration == Transit.LONG_CROSSING:
		_drift_from_tunnel()
	_sound.arrive()
	player.throttle = 0.48
	_sector_clock = 0.0
	_skirmish_clock = 0.0
	_skirmish_index = 0
	_next_cue = 1.55 if _visual_version >= 5 else 0.65
	if _visual_version < 3:
		_effects.flash(player.position + player.basis.z * 12.0, sector == 1, 8.0)
	if sector == 1 and chapter == Chapter.DEPARTURE:
		_set_chapter(Chapter.CONTACT)
		if _visual_version >= 5:
			player.throttle = 0.125 if _demo else 0.235
		elif _demo and _visual_version >= 4:
			player.throttle = 0.205
	elif sector == 0 and chapter == Chapter.ACCORD:
		_set_chapter(Chapter.RETURNED)

func _apply_sector() -> void:
	_sector_clock = 0.0
	for i in _worlds.size():
		_worlds[i].visible = i == sector
	_sky.set_shader_parameter("sector", float(sector))
	_sky.set_shader_parameter("ray_steps", QUALITY[_quality_index])
	_environment.ambient_light_color = Color("#aebdce") if sector == 0 else Color("#c3a8a2")
	_environment.ambient_light_energy = 0.58
	_key_light.light_color = Color("#e3efff") if sector == 0 else Color("#ffe1c4")
	_key_light.look_at(-SECTOR_SUNS[sector])
	_rim_light.light_color = Color("#ffae76") if sector == 0 else Color("#9ea7ff")
	_rim_light.look_at(Vector3(0.78, -0.43, 0.58))
	set_cinematic_lighting(_cinematic_lighting)
	for enemy in _opposition:
		enemy.visible = sector == 1
	_effects.clear()
	_battle.clear()
	_sound.clear_spatial()
	set_asteroid_mode(_asteroid_mode)
	_place_wing()

func _place_wing() -> void:
	for i in _escort.size():
		var flank := Vector3(-14, -4, -5) if i == 0 else Vector3(16, 5, -11)
		_escort[i].basis = player.basis
		_escort[i].position = player.position + player.basis * flank
		_escort[i].speed = player.speed
	_observer.position = player.position + player.basis * _observer_slot()
	_observer.basis = player.basis
	for i in _opposition.size():
		_opposition[i].position = Vector3((i - 1) * 25.0 + 11.0, (i - 1) * 8.0 + 3.0, -31.0 - i * 11.0)
		_opposition[i].basis = Basis(Vector3.UP, PI)

func _formation(delta: float) -> void:
	for i in _escort.size():
		var flank := Vector3(-15, -4, -6) if i == 0 else Vector3(17, 5, -12)
		flank.y += sin(_sector_clock * 0.72 + i) * 1.3
		var companion := _escort[i]
		var target := player.position + player.basis * flank
		companion.position = companion.position.lerp(target, 1.0 - exp(-2.2 * delta))
		companion.basis = companion.basis.slerp(player.basis, 1.0 - exp(-2.1 * delta)).orthonormalized()
		companion.speed = player.speed
		companion.visual_bank(0.0, delta, false)
	var observer_slot := _observer_slot() + Vector3(0.0, sin(_sector_clock * 0.61) * 0.58, 0.0)
	_observer.position = _observer.position.lerp(player.position + player.basis * observer_slot, 1.0 - exp(-2.2 * delta))
	_observer.basis = _observer.basis.slerp(player.basis, 1.0 - exp(-2.1 * delta)).orthonormalized()
	_observer.speed = player.speed
	_observer.visual_bank(0.0, delta, false)
	if sector == 1:
		for i in _opposition.size():
			var rival := _opposition[i]
			var course := Vector3(sin(_sector_clock * 0.43 + i) * 0.52, cos(_sector_clock * 0.6 + i) * 0.15, 1.0)
			rival.follow(course, 7.6 + i, delta)

func _observer_slot() -> Vector3:
	if sector == 0 and chapter == Chapter.DEPARTURE:
		return OBSERVER_FORMATION_SLOT.lerp(OBSERVER_SLOT, _gate_camera_weight())
	return OBSERVER_FORMATION_SLOT

func _cycle_skirmish(delta: float) -> void:
	if sector != 1 or chapter in [Chapter.ACCORD, Chapter.RETURNED]:
		return
	if _visual_version >= 5:
		var distance := player.position.distance_to(FlightGuidance.BEACON)
		var closing := -player.basis.z.dot(player.position.direction_to(FlightGuidance.BEACON)) * player.speed
		if distance - 61.0 < closing * 1.55:
			return
	_skirmish_clock += delta
	if _skirmish_clock < _next_cue:
		return
	var rival := _opposition[_skirmish_index % _opposition.size()]
	var escort := _escort[_skirmish_index % _escort.size()]
	if _visual_version >= 3:
		# Cross the flight path so both sides remain legible in the chase view.
		rival = _opposition[2 if _skirmish_index % 2 == 0 else 0]
		if _skirmish_index % 3 == 2:
			rival = _opposition[1]
		if rival.position.distance_to(escort.position) < 240.0:
			_battle.exchange(rival, escort, _skirmish_index)
	elif rival.position.distance_to(escort.position) < 240.0:
		var hostile_motion := -rival.basis.z * rival.speed
		var escort_motion := -escort.basis.z * escort.speed
		_effects.volley(rival.to_global(Vector3(-0.95, 0.12, -5.5)), escort.to_global(Vector3(0.56, 0.54, 0.88)),
			true, hostile_motion, escort_motion, escort)
		_effects.volley(escort.to_global(Vector3(0.87, 0.14, -5.3)), rival.to_global(Vector3(-0.65, 0.49, -1.25)),
			false, escort_motion, hostile_motion, rival)
	_skirmish_index += 1
	_next_cue += [1.47, 1.26, 1.64][_skirmish_index % 3] if _visual_version >= 3 else 1.05
	if _visual_version >= 5:
		_next_cue += 0.49

func _emit_player_trace() -> void:
	if chapter in [Chapter.ACCORD, Chapter.RETURNED]:
		return
	var muzzle := player.position - player.basis.z * 7.0
	var target := muzzle - player.basis.z * 62.0
	if _visual_version >= 3:
		if sector == 0:
			_battle.trace(muzzle, target, false, false)
			return
		var closest: Craft
		var alignment := 0.83
		for rival in _opposition:
			var score := (-player.basis.z).dot(muzzle.direction_to(rival.position))
			if score > alignment and muzzle.distance_to(rival.position) < 240.0:
				closest = rival
				alignment = score
		if closest != null:
			_battle.shoot(player, closest, false, 1, false)
		else:
			_battle.trace(muzzle, target, false, false)
		return
	_effects.trace(muzzle + player.basis.x * 1.4, target + player.basis.x * 2.1, false, sector == 1)
	_effects.trace(muzzle - player.basis.x * 1.4, target - player.basis.x * 2.1, false, sector == 1)

func _craft(kind: int, hostile: bool, at: Vector3) -> Craft:
	var ship := Craft.new()
	add_child(ship)
	ship.position = at
	ship.build(kind, hostile)
	return ship

func _setup_environment() -> void:
	_sky.shader = Nebula
	if DisplayServer.get_name() != "headless":
		_sky.set_shader_parameter("density_lut", SkyVolume.density_lut())
	_sky.set_shader_parameter("star_atlas", StarAtlas)
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	_environment.sky = sky
	_environment.background_mode = Environment.BG_SKY
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var scene_environment := WorldEnvironment.new()
	scene_environment.environment = _environment
	add_child(scene_environment)
	_key_light.shadow_enabled = true
	_key_light.light_cull_mask &= ~ObserverCockpit.INTERIOR_LAYER
	_rim_light.light_cull_mask &= ~ObserverCockpit.INTERIOR_LAYER
	_key_light.directional_shadow_max_distance = 105.0
	_key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(_key_light)
	add_child(_rim_light)

func _build_sector(id: int) -> void:
	var root := Node3D.new()
	root.name = ["CinderBelt", "EmberReach"][id]
	add_child(root)
	_worlds.append(root)
	var field := Asteroids.new()
	root.add_child(field)
	field.build(802 + id * 2207, ROCK_COUNT, id)
	fields.append(field)

	var gate := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2.ONE * 76.0
	panel.subdivide_width = GateWaves.SIZE - 1
	panel.subdivide_depth = GateWaves.SIZE - 1
	var panel_material := ShaderMaterial.new()
	panel_material.shader = Wormhole
	panel_material.set_shader_parameter("star_atlas", StarAtlas)
	panel_material.set_shader_parameter("sector", float(id))
	panel_material.render_priority = -5
	gate.mesh = panel
	gate.material_override = panel_material
	gate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate.position = Vector3(0, 0, -162.0 if id == 0 else 132.0)
	gate.rotation.y = 0.0 if id == 0 else PI
	root.add_child(gate)
	gates.append(gate)
	_gate_materials.append(panel_material)
	var rig := GateRig.new()
	gate.add_child(rig)
	rig.assemble(id)
	_rigs.append(rig)

	var orb := SphereMesh.new()
	orb.radius = 123.0 if id == 0 else 184.0
	orb.height = orb.radius * 2.0
	orb.radial_segments = 96
	orb.rings = 48
	var orb_material := ShaderMaterial.new()
	orb_material.shader = Planet
	orb_material.set_shader_parameter("sector", float(id))
	orb_material.set_shader_parameter("star_direction", SECTOR_SUNS[id])
	_planet_materials.append(orb_material)
	var planet := MeshInstance3D.new()
	planet.mesh = orb
	if id == 0:
		_departure_planet = planet
	planet.material_override = orb_material
	planet.position = Vector3(340, 155, -1040) if id == 0 else Vector3(-362, 139, -890)
	planet.rotation.z = -0.30 if id == 0 else 0.38
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(planet)
	_atmosphere(planet, SECTOR_SUNS[id], Color("#5794ff") if id == 0 else Color("#ff9135"))
	if id == 0:
		var haven := MeshInstance3D.new()
		haven.name = "Tideworld"
		haven.mesh = orb
		haven.scale = Vector3.ONE * 4.32
		haven.material_override = ShaderMaterial.new()
		haven.material_override.shader = Tideworld
		haven.position = Vector3(-930, 220, 930)
		haven.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(haven)
		_atmosphere(haven, Vector3(-0.21, 0.64, -0.73), Color("#499aff"))
	if id == 1:
		var belt := MeshInstance3D.new()
		var ring_mesh := PlaneMesh.new()
		ring_mesh.size = Vector2.ONE * orb.radius * 4.05
		belt.mesh = ring_mesh
		var ring_material := ShaderMaterial.new()
		ring_material.shader = Rings
		ring_material.set_shader_parameter("sector", float(id))
		belt.material_override = ring_material
		belt.rotation.x = 0.56
		_ring_material = ring_material
		ring_material.set_shader_parameter("planet_radius", orb.radius)
		ring_material.set_shader_parameter("sun", SECTOR_SUNS[id])
		orb_material.set_shader_parameter("ring_normal", planet.basis * belt.basis.y)
		belt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		planet.add_child(belt)

func _atmosphere(planet: MeshInstance3D, star: Vector3, hue: Color) -> void:
	var air := MeshInstance3D.new()
	air.mesh = planet.mesh
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	air.scale = Vector3.ONE * 1.065
	var material := ShaderMaterial.new()
	material.shader = Atmosphere
	material.set_shader_parameter("sunlight", star)
	material.set_shader_parameter("hue", hue)
	material.render_priority = -10
	air.material_override = material
	planet.add_child(air)

func _update_camera(delta: float) -> void:
	if _recenter:
		_camera_yaw = move_toward(_camera_yaw, 0.0, delta * 2.1)
		_camera_pitch = move_toward(_camera_pitch, CHASE_PITCH, delta * 1.3)
		_head_look = _head_look.move_toward(Vector2.ZERO, delta)
		_recenter = _camera_yaw != 0.0 or _camera_pitch != CHASE_PITCH or not _head_look.is_zero_approx()
	var rotation_frame := player.basis
	var orbit := Basis(Vector3.UP, _camera_yaw) * Basis(Vector3.RIGHT, -_camera_pitch)
	var distance := _camera_distance * (1.76 if _tactical else 1.0)
	var height := 2.7 + (16.0 if _tactical else 0.0)
	var offset := orbit * Vector3(3.7, height, distance)
	# Bring the focus back to the ship as the camera orbits toward its bow.
	var lead := (31.0 if _tactical else 24.0) * maxf(0.0, cos(_camera_yaw))
	var look_offset := Vector3(0.0, 1.7, -lead)
	var wide := _visual_version >= 2
	var opening := chapter == Chapter.DEPARTURE and sector == 0
	var desired_mix := _gate_camera_weight()
	if wide and opening and not transit.active:
		# Finish the handoff even at zero throttle. Separate entry/exit thresholds
		# keep a small correction on the lane boundary from toggling the cabin.
		desired_mix *= 1.0 - smoothstep(0.45, 1.55, absf(_camera_yaw))
		if desired_mix >= 0.60 or (_gate_mix >= 0.60 and desired_mix > 0.42):
			desired_mix = 1.0
	var cabin_rate := 0.87 if _demo and _visual_version >= 5 else 1.65
	_gate_mix = desired_mix if _camera_snap else move_toward(_gate_mix, desired_mix, delta * cabin_rate)
	var gate_camera := _gate_mix
	var cockpit_amount := gate_camera if wide and opening else 0.0
	# The camera move ends before the cockpit handoff. Manual control retires
	# the move for this sector, even if the pilot immediately releases the key.
	var crane := 0.0
	var flank := 0.0
	var home := 0.0
	if _visual_version >= 4 and not _tactical:
		if _manual_camera:
			_reveal = move_toward(_reveal, 0.0, delta * 3.2)
		if opening and not transit.active:
			var pullback := 6.4 if _visual_version >= 5 else 3.95
			crane = _reveal * (1.0 - smoothstep(0.0, pullback, _sector_clock)) * (1.0 - gate_camera)
			offset = offset.lerp(Vector3(-8.9, 3.3, 9.7), crane)
			look_offset = look_offset.lerp(Vector3(0.8, 0.55, -2.65), crane)
		elif chapter == Chapter.CONTACT and not transit.active:
			flank = _reveal * smoothstep(0.0, 2.4, _sector_clock) * (1.0 - smoothstep(2.4, 6.9, _sector_clock))
			if _visual_version >= 5:
				flank = _reveal * smoothstep(0.0, 3.8, _sector_clock) * (1.0 - smoothstep(3.8, 8.8, _sector_clock))
			offset = offset.lerp(Vector3(10.3, 3.8, 27.8), flank)
			look_offset = look_offset.lerp(Vector3(-1.8, 2.9, -29.0), flank)
		elif chapter == Chapter.RETURNED:
			home = _reveal * smoothstep(0.0, 6.8, _sector_clock)
			if _visual_version >= 5:
				offset = offset.lerp(Vector3(-24.5, 7.6, -3.7), home)
				var berth := smoothstep(2.1, 7.9, _sector_clock)
				look_offset = look_offset.lerp(Vector3(-8.0, 2.7, -10.0).lerp(Vector3(-14.8, 3.65, -19.0), berth), home)
			else:
				offset = offset.lerp(Vector3(-19.0, 4.2, 7.0), home)
				look_offset = look_offset.lerp(Vector3(0.0, 0.85, -2.2), home)
	if gate_camera > 0.0 and cockpit_amount <= 0.0:
		var shoulder := Basis(Vector3.UP, _camera_yaw) * Basis(Vector3.RIGHT, CHASE_PITCH - _camera_pitch)
		var zoom := _camera_distance / CHASE_DISTANCE
		offset = offset.lerp(shoulder * GATE_CAMERA_OFFSET * zoom, gate_camera)
		look_offset = look_offset.lerp(Vector3(0.0, 0.0, -1.0), gate_camera)
	var wanted := player.position + rotation_frame * offset
	var aim := player.position + rotation_frame * look_offset
	var focus := 0.0
	if _visual_version >= 5 and chapter == Chapter.CONTACT and not _tactical:
		# Lead the cut toward the actual location of the incoming strike.
		var beacon_range := player.position.distance_to(FlightGuidance.BEACON)
		focus = _reveal * (1.0 - smoothstep(61.0, 73.0, beacon_range))
		focus *= smoothstep(0.60, 0.88, -player.basis.z.dot(player.position.direction_to(Phenomena.CENTER)))
		aim = aim.lerp(wanted + wanted.direction_to(Phenomena.CENTER) * wanted.distance_to(aim), focus)
	var up := rotation_frame.y
	up = up.rotated(rotation_frame.z, deg_to_rad(5.5 * crane - 3.5 * flank))
	if cockpit_amount > 0.0:
		var eye := _observer.to_global(OBSERVER_EYE)
		var head := Basis(Vector3.UP, _head_look.x) * Basis(Vector3.RIGHT, -_head_look.y)
		var framing_height := 0.5 if _visual_version >= 3 else 2.4
		var interest := player.position.lerp(gates[sector].global_position, 0.39) + rotation_frame * Vector3(1.3, framing_height, 0.0)
		var bank := deg_to_rad(-9.0 + 2.0 * sin(_sector_clock * 0.64))
		var rolled := _observer.basis * Basis(Vector3.FORWARD, bank) * Vector3.UP
		wanted = wanted.lerp(eye, cockpit_amount)
		aim = aim.lerp(eye + _observer.basis * head * (_observer.basis.inverse() * (interest - eye)), cockpit_amount)
		up = up.slerp(rolled, cockpit_amount)
	var blend := 1.0 if _camera_snap else 1.0 - exp(-7.0 * delta)
	# The observer already follows the formation with inertia. Avoid a second lag at the eye.
	_camera.position = _camera.position.lerp(wanted, lerpf(blend, 1.0, cockpit_amount))
	var fov := lerpf(WIDE_FOV, ObserverCockpit.REFERENCE_FOV, cockpit_amount) if wide else CHASE_FOV
	fov -= 12.0 * crane + 3.0 * flank + 9.0 * home + 16.0 * focus
	_camera.fov = lerpf(_camera.fov, fov, blend)
	_camera_snap = false
	if absf((_camera.position - aim).normalized().dot(up)) < 0.99:
		_camera.look_at(aim, up)
	var view_size := get_viewport().get_visible_rect().size
	_cockpit.frame(cockpit_amount if _visual_version == 2 else 0.0, _camera.fov, view_size.aspect())
	_deck.frame(cockpit_amount if _visual_version >= 3 else 0.0, _camera.fov, view_size.aspect())
	if _deck.visible:
		var lane := gate_relative()
		_deck.read_instruments(player.speed, lane.length(), clampf(player.speed / 51.0, 0.0, 1.0) if _aid else player.throttle, Vector2(-lane.x, lane.y) / Transit.ENTRY_LANE, _head_look)
	if _cockpit.visible:
		_cockpit.telemetry(player.speed, gate_relative().length(), player.throttle)
	if cockpit_amount == 0.0:
		_head_look = Vector2.ZERO
	_observer.visible = wide and opening and not (_deck.visible or _cockpit.visible)

func set_visual_version(version: int) -> void:
	if version != _visual_version:
		_dissolve.clear()
		_effects.clear()
		_battle.clear()
		_sound.clear_spatial()
	_visual_version = version
	_preferred_visual_version = version
	# Separate the planet's limb from the portal in the wider observation window.
	_departure_planet.position = Vector3(1100, 367, -1040) if version >= 3 else Vector3(340, 155, -1040)
	_departure_planet.scale = Vector3.ONE * (1.85 if version >= 4 else 1.0)
	for material in _planet_materials:
		material.set_shader_parameter("deep_space", version >= 4)
	_ring_material.set_shader_parameter("deep_space", version >= 4)
	for rig in _rigs: rig.visible = version >= 5
	_deck.set_version(version)
	phenomena.set_wide_framing(version >= 2)
	phenomena.extended = version >= 5
	for ship: Craft in _escort + _opposition + [player, _observer]:
		ship.set_visual_version(version)
	_update_music(0.0)
	_camera_snap = true

func _gate_camera_weight() -> float:
	if _tactical or chapter in [Chapter.CONTACT, Chapter.RETURNED]:
		return 0.0
	if transit.active:
		return _entry_camera_weight if sector == _entry_sector else 0.0
	if _aid and _guidance.joining:
		return 0.0
	var local := gate_relative()
	if local.z < -2.0:
		return 0.0
	var distance_weight := smoothstep(-2.0, 20.0, local.z) * (1.0 - smoothstep(Transit.ENTRY_RANGE, 112.0, local.z))
	var lane_weight := 1.0 - smoothstep(Transit.ENTRY_LANE, 36.0, Vector2(local.x, local.y).length())
	var heading := player.basis.z.dot(gates[sector].global_basis.z)
	return distance_weight * lane_weight * smoothstep(0.55, 0.95, heading)

func _setup_transit_overlay() -> void:
	_tunnel.shader = Tunnel
	_overlay = ColorRect.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.material = _tunnel
	_overlay.visible = false
	_transit_layer.layer = 1
	add_child(_transit_layer)
	_transit_layer.add_child(_overlay)

func _setup_game_grade() -> void:
	_game_grade.layer = 2
	add_child(_game_grade)
	_game_grade.material.set_shader_parameter("saturation", 0.93)
	_game_grade.material.set_shader_parameter("vignette_strength", 0.16)
	_game_grade.material.set_shader_parameter("grain_strength", 0.0025)

func set_cinematic_lighting(enabled: bool) -> void:
	_cinematic_lighting = enabled
	_game_grade.visible = enabled
	_key_light.light_energy = 1.17 if enabled else 1.24
	_rim_light.light_energy = 1.16 if enabled else 0.83
	_environment.ambient_light_energy = 0.53 if enabled else 0.58

func _update_game_grade(delta: float) -> void:
	if not _cinematic_lighting:
		return
	_grade_clock = fposmod(_grade_clock + delta, 120.0)
	var target_exposure := 1.035 if sector == 0 else 0.995
	var target_glare := 0.52
	if chapter == Chapter.FIND_ROUTE or phenomena.mode == Phenomena.View.BLACK_HOLE:
		target_exposure = 0.95
		target_glare = 0.66
	elif transit.active:
		target_glare = 0.72
	var weight := 1.0 - exp(-4.2 * delta)
	_exposure = lerpf(_exposure, target_exposure, weight)
	_glare = lerpf(_glare, target_glare, weight)
	_game_grade.material.set_shader_parameter("exposure", _exposure)
	_game_grade.material.set_shader_parameter("glare", _glare)
	_game_grade.material.set_shader_parameter("grain_time", floorf(_grade_clock * 30.0))

func _update_music(delta: float) -> void:
	var scored := _visual_version >= 4
	var track := GameplayMusic.Track.SOUNDINGS if scored else GameplayMusic.Track.VOYAGE
	var duck := 1.0
	if transit.active or phenomena.mode != Phenomena.View.FLIGHT:
		track = GameplayMusic.Track.PARALLAX if scored else GameplayMusic.Track.ANOMALY
		duck = 0.30 if transit.active or phenomena.mode == Phenomena.View.PHOTOID else 0.54
	elif chapter == Chapter.CONTACT:
		track = GameplayMusic.Track.REDSHIFT if scored else GameplayMusic.Track.CONTACT
		duck = 0.60 if _visual_version >= 3 and _skirmish_index > 0 else 0.72
		if _visual_version >= 5:
			var gap := _next_cue - _skirmish_clock
			duck = lerpf(0.51, 0.93, smoothstep(0.20, 0.63, gap) * (1.0 - smoothstep(0.85, 1.35, gap)))
	elif scored and chapter in [Chapter.ACCORD, Chapter.RETURNED]:
		track = GameplayMusic.Track.MOORINGS
	if _visual_version >= 5 and transit.active and transit.progress > 0.79:
		track = GameplayMusic.Track.REDSHIFT if sector == 1 else GameplayMusic.Track.MOORINGS
		duck = lerpf(0.30, 0.72, smoothstep(0.79, 1.0, transit.progress))
	_music.update_mix(delta, track, duck, _visual_version >= 5)

func _update_story() -> void:
	var preview := phenomena.mode != Phenomena.View.FLIGHT and chapter not in [Chapter.PHOTOID, Chapter.FOIL, Chapter.FIND_ROUTE]
	if transit.active or preview:
		_story.cue = []
	else:
		var seconds := phenomena.elapsed if chapter in [Chapter.PHOTOID, Chapter.FOIL] else _chapter_clock
		_story.select(chapter, seconds, scan.confirmed, _demo and _visual_version >= 5)
	_captions.display(_story, _deck.visible or _cockpit.visible, not _showcase)

func _key(key: Key) -> float:
	return float(not _demo and Input.is_physical_key_pressed(key))
