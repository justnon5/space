extends RefCounted

# Periodic white noise, uploaded once. One hardware trilinear lookup replaces
# the eight corner hashes per value-noise sample in the ray marcher.
const EDGE := 64
static var _table: ImageTexture3D

static func density_lut() -> ImageTexture3D:
	if _table: return _table
	var generator := RandomNumberGenerator.new()
	generator.seed = 316706
	var stack: Array[Image] = []
	var data := PackedByteArray()
	data.resize(EDGE * EDGE)
	for slice in EDGE:
		for i in range(0, data.size(), 4):
			data.encode_u32(i, generator.randi())
		stack.append(Image.create_from_data(EDGE, EDGE, false, Image.FORMAT_R8, data))
	_table = ImageTexture3D.new()
	var err := _table.create(Image.FORMAT_R8, EDGE, EDGE, EDGE, false, stack)
	if err != OK: push_error("Sky lattice: " + error_string(err))
	return _table
