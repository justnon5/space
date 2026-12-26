extends RefCounted

const Fourier = preload("res://scripts/fourier.gd")
const SIZE := 64
const INTERVAL := 0.075
const MODES := ["FLAT", "FFT DISPLACEMENT", "FFT DISPLACEMENT + NORMALS"]
# Wave number (x,y), height amplitude, angular frequency.
const WAVES := [
	Vector4(3, 1, 0.81, 1.21), Vector4(1, 4, 0.64, -0.91),
	Vector4(5, -2, 0.42, 1.84), Vector4(2, 6, 0.26, 2.24),
	Vector4(7, 3, 0.22, -1.94), Vector4(8, -4, 0.16, 2.64),
]
var mode := 2
var texture: ImageTexture
var _time := 0.0
var _remaining := 0.0
var _job := -1
var _offline := not Engine.get_write_movie_path().is_empty()
var _done := PackedByteArray()

func advance(delta: float, in_view := true) -> void:
	if _job >= 0 and WorkerThreadPool.is_task_completed(_job):
		finish()
		_publish()
	_time += delta
	_remaining -= delta
	if not in_view or _remaining > 0.0 or mode == 0 or _job >= 0:
		return
	_remaining = INTERVAL
	# The first frame and offline renders need a deterministic sample. During
	# flight there is at most one worker, and only this thread touches the GPU.
	if texture == null or DisplayServer.get_name() == "headless" or _offline:
		_solve(_time)
		_publish()
	else:
		_job = WorkerThreadPool.add_task(_solve.bind(_time), false, "Gate IFFT")

func finish() -> void:
	if _job < 0: return
	WorkerThreadPool.wait_for_task_completion(_job)
	_job = -1

func _solve(at: float) -> void:
	var spectrum := PackedVector2Array()
	spectrum.resize(SIZE * SIZE)
	for wave: Vector4 in WAVES:
		var x := int(wave.x)
		var y := int(wave.y)
		var phase := wave.w * at
		var coefficient := Vector2(cos(phase), sin(phase)) * (0.5 * SIZE * SIZE * wave.z)
		spectrum[posmod(y, SIZE) * SIZE + posmod(x, SIZE)] = coefficient
		spectrum[posmod(-y, SIZE) * SIZE + posmod(-x, SIZE)] = Vector2(coefficient.x, -coefficient.y)
	var samples := Fourier.inverse_square(spectrum, SIZE)
	var heights := PackedFloat32Array()
	heights.resize(samples.size())
	for index in samples.size():
		heights[index] = samples[index].x
	_done = heights.to_byte_array()

func _publish() -> void:
	var image := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RF, _done)
	if texture == null:
		texture = ImageTexture.create_from_image(image)
	else:
		texture.update(image)
