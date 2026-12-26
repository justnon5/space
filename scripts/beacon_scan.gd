extends RefCounted

const Fourier = preload("res://scripts/fourier.gd")
const RATE := 64
const SIZE := 128
const HOP := 32
const CANDIDATES := ["DOCK REFLECTION", "NURSERY SHIP", "INSPECTION BUOY"]
var target := 0
var confirmed := false
var spectrum := PackedFloat32Array()
var samples := 0
var _elapsed := 0.0
var _matches := 0
var _buffer := PackedFloat32Array()

func select(index: int) -> void:
	target = posmod(index, CANDIDATES.size())
	confirmed = false
	samples = 0
	_elapsed = 0.0
	_matches = 0
	_buffer.resize(SIZE)
	spectrum.clear()

func advance(delta: float) -> void:
	if confirmed:
		return
	_elapsed += delta
	var due := floori(_elapsed * RATE + 0.00001)
	while samples < due and not confirmed:
		var t := float(samples) / RATE
		var background := 0.5 + 0.06 * sin(TAU * 1.3 * t) + 0.025 * cos(TAU * 21.7 * t)
		var signal_value := 0.11 * sin(TAU * (6.0 if target != 2 else 9.0) * t)
		if target == 1:
			signal_value += 0.08 * cos(TAU * 11.0 * t)
		_buffer[samples % SIZE] = background + signal_value
		samples += 1
		if samples >= SIZE and (samples - SIZE) % HOP == 0:
			_analyze()

func _analyze() -> void:
	var mean := 0.0
	for sample in _buffer:
		mean += sample / SIZE
	var window := PackedVector2Array()
	window.resize(SIZE)
	for index in SIZE:
		var weight := 0.5 - 0.5 * cos(TAU * float(index) / SIZE)
		window[index] = Vector2((_buffer[(samples + index) % SIZE] - mean) * weight, 0.0)
	Fourier.transform(window)
	spectrum.resize(SIZE >> 1)
	for index in spectrum.size():
		spectrum[index] = window[index].length() * 4.0 / SIZE
	var found := _peak(12) and _peak(22)
	_matches = _matches + 1 if found else 0
	confirmed = _matches >= 2

func _peak(bin: int) -> bool:
	return spectrum[bin] > maxf(0.035, 3.0 * maxf(spectrum[bin - 2], spectrum[bin + 2]))

func waveform() -> PackedFloat32Array:
	return _buffer.slice(0, mini(SIZE, samples))

func matches() -> int:
	return _matches
