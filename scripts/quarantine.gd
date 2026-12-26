extends Node

const SIZE := 32
const LIMIT := 0.38
const TRACKS := [
	[Vector2(0.05, 0.45), Vector2(0.95, 0.45)],
	[Vector2(0.05, 0.45), Vector2(0.26, 0.82), Vector2(0.76, 0.82), Vector2(0.95, 0.45)],
]
const FLIGHT_LAYER := 15
var route := 0
var layer := FLIGHT_LAYER
var peak := 0.0
var peak_at := Vector2.ZERO
var _volume: ImageTexture3D
var _grid := PackedFloat32Array()
var slice_texture: ImageTexture

func _ready() -> void:
	_grid.resize(SIZE * SIZE * SIZE)
	for z in SIZE:
		for y in SIZE:
			for x in SIZE:
				var p := Vector3(x, y, z) / (SIZE - 1)
				var d := (p - Vector3(0.51, 0.45, 0.50)) / Vector3(0.23, 0.22, 0.30)
				_grid[_index(x, y, z)] = 0.06 + 0.88 * exp(-d.length_squared())
	update_map()

func sample(at: Vector3) -> float:
	var p := at.clamp(Vector3.ZERO, Vector3.ONE) * (SIZE - 1)
	var base := Vector3i(mini(floori(p.x), SIZE - 2), mini(floori(p.y), SIZE - 2), mini(floori(p.z), SIZE - 2))
	var f := p - Vector3(base)
	var total := 0.0
	for z in 2:
		for y in 2:
			var a := _grid[_index(base.x, base.y + y, base.z + z)]
			var b := _grid[_index(base.x + 1, base.y + y, base.z + z)]
			total += lerpf(a, b, f.x) * (f.y if y else 1.0 - f.y) * (f.z if z else 1.0 - f.z)
	return total

func select_route(value: int) -> void:
	route = posmod(value, TRACKS.size())
	update_map()

func update_map() -> void:
	var path: Array = TRACKS[route]
	peak = 0.0
	for segment in path.size() - 1:
		for step in 65:
			var xy: Vector2 = path[segment].lerp(path[segment + 1], step / 64.0)
			var density := sample(Vector3(xy.x, xy.y, float(FLIGHT_LAYER) / (SIZE - 1)))
			if density > peak:
				peak_at = xy
				peak = density
	# Changing the observed slice must never change the navigation constraint.
	var image := Image.create_empty(144, 65, false, Image.FORMAT_RGB8)
	for y in image.get_height():
		for x in image.get_width():
			var density := sample(Vector3(x / 143.0, 1.0 - y / 64.0, float(layer) / (SIZE - 1)))
			var base := Color("#0c2638").lerp(Color("#348087"), smoothstep(0.055, LIMIT, density))
			base = base.lerp(Color("#db5329"), smoothstep(LIMIT - 0.1, LIMIT + 0.2, density))
			base = base.lerp(Color("#ffbb68"), smoothstep(0.65, 0.96, density))
			var isoline := 1.0 - smoothstep(0.006, 0.023, absf(density - LIMIT))
			image.set_pixel(x, y, base.lerp(Color("#ffdfae"), isoline))
	if slice_texture == null:
		slice_texture = ImageTexture.create_from_image(image)
	else:
		slice_texture.update(image)

func clear() -> bool:
	return peak < LIMIT

func _index(x: int, y: int, z: int) -> int:
	return (z * SIZE + y) * SIZE + x

func volume() -> ImageTexture3D:
	if _volume != null or DisplayServer.get_name() == "headless": return _volume
	var stack: Array[Image] = []
	for z in SIZE:
		var layer_data := _grid.slice(z * SIZE * SIZE, (z + 1) * SIZE * SIZE)
		stack.append(Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RF, layer_data.to_byte_array()))
	_volume = ImageTexture3D.new()
	var err := _volume.create(Image.FORMAT_RF, SIZE, SIZE, SIZE, false, stack)
	if err != OK: push_error("Concentration grid: " + error_string(err))
	return _volume
