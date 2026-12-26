extends Node

const Synthesis := preload("res://scripts/sound_synthesis.gd")
const BattleAudio := preload("res://scripts/battle_audio.gd")
const Phenomena := preload("res://scripts/phenomena.gd")
const Cue := Synthesis.Cue

static var _streams: Array[AudioStreamWAV] = []
static var _battle_streams: Array[AudioStreamWAV] = []

var _bed: AudioStreamPlayer
var _lens: AudioStreamPlayer
var _transit: AudioStreamPlayer
var _event: AudioStreamPlayer
var _arrival: AudioStreamPlayer
var _ack: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer3D] = []
var _view := Phenomena.View.FLIGHT
var _previous_time := -1.0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _streams.is_empty() and not OS.has_feature("editor"):
		_load_baked_cues()
	if _streams.is_empty():
		for cue_id in Cue.size():
			_streams.append(Synthesis.render(cue_id))
		for cue_id in BattleAudio.Cue.size():
			_battle_streams.append(BattleAudio.render(cue_id))
	_bed = _player(Cue.GATE, -70.0)
	_lens = _player(Cue.LENS, -70.0)
	_transit = _player(Cue.TRANSIT, -6.0)
	_event = _player(Cue.PHOTOID_INBOUND, -8.0)
	_arrival = _player(Cue.ARRIVAL, -10.0)
	_ack = _player(Cue.ACK, -12.0)
	for i in 16:
		var voice := AudioStreamPlayer3D.new()
		voice.unit_size = 34.0
		voice.max_distance = 245.0
		voice.attenuation_filter_cutoff_hz = 4300.0
		voice.attenuation_filter_db = -10.0
		add_child(voice)
		_voices.append(voice)

func update_mix(delta: float, gate_strength: float, view: Phenomena.View, elapsed: float, playback_rate := 1.0) -> void:
	if _bed == null:
		return
	if view != _view or elapsed < _previous_time:
		_event.stop()
		_event.pitch_scale = playback_rate
		_view = view
		_previous_time = -1.0
		if view == Phenomena.View.PHOTOID:
			_play_event(Cue.PHOTOID_INBOUND)
	if view == Phenomena.View.PHOTOID and _previous_time < Phenomena.PHOTOID_HIT and elapsed >= Phenomena.PHOTOID_HIT:
		_play_event(Cue.PHOTOID_IMPACT)
	if view == Phenomena.View.FOIL and _previous_time < Phenomena.FOIL_OPEN and elapsed >= Phenomena.FOIL_OPEN:
		_play_event(Cue.FOIL)
	_previous_time = elapsed

	var lens_strength := 0.0
	if view == Phenomena.View.FOIL:
		lens_strength = 0.38 * smoothstep(6.15, float(Phenomena.DURATIONS[Phenomena.View.FOIL]), elapsed)
	elif view == Phenomena.View.BLACK_HOLE:
		lens_strength = lerpf(0.38, 1.0, smoothstep(0.0, 1.6, elapsed))
	_mix_bed(_bed, gate_strength, -12.0, delta)
	_mix_bed(_lens, lens_strength, -15.0, delta)

func jump(duration: float) -> void:
	if _transit != null:
		var cue := Cue.CROSSING if duration == Synthesis.LENGTHS[Cue.CROSSING] else Cue.TRANSIT
		_transit.stream = _streams[cue]
		_bed.volume_db = minf(_bed.volume_db, -30.0)
		_transit.play()

func arrive() -> void:
	if _arrival != null:
		_arrival.play()

func acknowledge() -> void:
	if _ack != null:
		_ack.play()

func fire(point: Vector3, hostile: bool) -> void:
	_play_at(Cue.HOSTILE_FIRE if hostile else Cue.ALLIED_FIRE, point, -8.5)

func impact(point: Vector3, _hostile: bool) -> void:
	_play_at(Cue.IMPACT, point, -6.0)

func clear_spatial() -> void:
	for voice in _voices:
		voice.stop()

func battle_cue(cue: int, point: Vector3, strength: float) -> void:
	if _battle_streams.is_empty():
		return
	var gain: float = BattleAudio.TRIM_DB[cue] + linear_to_db(strength)
	_spatial(_battle_streams[cue], point, gain, 52.0, gain)

func _player(cue: int, gain: float) -> AudioStreamPlayer:
	var node := AudioStreamPlayer.new()
	node.stream = _streams[cue]
	node.volume_db = gain
	add_child(node)
	return node

func _mix_bed(node: AudioStreamPlayer, strength: float, gain: float, delta: float) -> void:
	var target := maxf(-70.0, gain + linear_to_db(maxf(strength, 0.0001)))
	if strength > 0.005 and not node.playing:
		node.play()
	node.volume_db = move_toward(node.volume_db, target, delta * (54.0 if target < node.volume_db else 34.0))
	if node.volume_db <= -68.0 and strength <= 0.005 and node.playing:
		node.stop()

func _play_event(cue: int) -> void:
	_event.stream = _streams[cue]
	_event.play()

func _play_at(cue: int, point: Vector3, gain: float) -> void:
	if _voices.is_empty():
		return
	_spatial(_streams[cue], point, gain, 34.0)

func _spatial(stream: AudioStreamWAV, point: Vector3, gain: float, reference_distance: float, limit_db := 3.0) -> void:
	for voice in _voices:
		if not voice.playing:
			voice.stream = stream
			voice.unit_size = reference_distance
			voice.max_db = limit_db
			voice.global_position = point
			voice.volume_db = gain
			voice.pitch_scale = randf_range(0.91, 1.10)
			voice.play()
			return

# Optional release cache. Always fall back to the original synthesizers if
# any asset is missing. Source builds keep regeneration and live editing.
static func _load_baked_cues() -> void:
	var bank: Array[AudioStreamWAV] = []
	for i in Cue.size() + BattleAudio.Cue.size():
		var path := "res://assets/baked_sfx/cue_%02d.res" % i
		if not ResourceLoader.exists(path): return
		var clip := load(path) as AudioStreamWAV
		if clip == null: return
		bank.append(clip)
	_streams.assign(bank.slice(0, Cue.size()))
	_battle_streams.assign(bank.slice(Cue.size()))
