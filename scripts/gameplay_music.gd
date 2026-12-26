extends Node

enum Track { VOYAGE, CONTACT, ANOMALY, SOUNDINGS, REDSHIFT, PARALLAX, MOORINGS }

const STREAMS := [
	preload("res://assets/music/voyage.ogg"),
	preload("res://assets/music/contact.ogg"),
	preload("res://assets/music/anomaly.ogg"),
	preload("res://assets/music/soundings.ogg"),
	preload("res://assets/music/redshift.ogg"),
	preload("res://assets/music/parallax.ogg"),
	preload("res://assets/music/moorings.ogg"),
]
const TITLES := ["VOYAGE", "CONTACT", "ANOMALY", "SOUNDINGS", "REDSHIFT", "PARALLAX", "MOORINGS"]
const LEVELS_DB := [-19.0, -21.0, -20.0, -15.0, -10.0, -16.0, -15.0]
const SETTINGS_PATH := "user://gameplay_music.cfg"
const SILENT_DB := -70.0
const FADE_SECONDS := 1.35

var enabled := true
var selection := 0

var _scene_track := Track.VOYAGE
var _players: Array[AudioStreamPlayer] = []
var _levels := PackedFloat32Array()
var _duck := 1.0

func _ready() -> void:
	# A pause in the flight simulation shouldn't cut the score on a beat.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		enabled = bool(settings.get_value("music", "enabled", true))
		selection = clampi(int(settings.get_value("music", "selection", 0)), 0, TITLES.size())
	_levels.resize(STREAMS.size())
	for resource: AudioStreamOggVorbis in STREAMS:
		var stream := resource.duplicate() as AudioStreamOggVorbis
		stream.loop = true
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)

func toggle() -> void:
	enabled = not enabled
	_store_settings()

func cycle() -> void:
	selection = (selection + 1) % (TITLES.size() + 1)
	_store_settings()

func active_track() -> int:
	return _scene_track if selection == 0 else selection - 1

func readout() -> String:
	if not enabled:
		return "MUSIC OFF"
	var title: String = TITLES[active_track()]
	return "MUSIC AUTO / " + title if selection == 0 else "MUSIC " + title

func update_mix(delta: float, scene_track: Track, duck: float, equal_power := false) -> void:
	_scene_track = scene_track
	if _players.is_empty():
		return
	_duck = lerpf(_duck, duck, 1.0 - exp(-7.0 * delta))
	var selected := active_track() if enabled else -1
	for index in _players.size():
		var target := 1.0 if index == selected else 0.0
		_levels[index] = move_toward(_levels[index], target, delta / FADE_SECONDS)
		var player := _players[index]
		if _levels[index] > 0.0:
			var gain := sin(_levels[index] * PI * 0.5) if equal_power else _levels[index]
			player.volume_db = maxf(SILENT_DB, LEVELS_DB[index] + linear_to_db(gain * _duck))
			if not player.playing:
				player.play()
		elif player.playing:
			player.stop()

func _store_settings() -> void:
	if _players.is_empty():
		return
	var settings := ConfigFile.new()
	settings.set_value("music", "enabled", enabled)
	settings.set_value("music", "selection", selection)
	var error := settings.save(SETTINGS_PATH)
	if error != OK:
		push_warning("Could not save the gameplay music settings: " + error_string(error))
