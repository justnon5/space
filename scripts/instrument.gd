extends Control
## Shared type, geometry and colors for the ship's displays.
const ICE := Color("#9ee7f1")
const MILK := Color("#f4f5f1")
const DIM := Color("#a6bec9")
const AMBER := Color("#ffb36b")
const SEA := Color("#72f0cf")
const WARN := Color("#ff9778")
const INK := Color("#09151f")
const PANEL := Color(0.016, 0.046, 0.079, 0.88)
const HAIR := Color(0.65, 0.82, 0.90, 0.27)
const FONTS := ["Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "Noto Sans SC", "SimHei"]
var body := SystemFont.new()
var bold := SystemFont.new()
var digits := SystemFont.new()
var mono := SystemFont.new()
var zones: Dictionary = {}

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	body.font_names = PackedStringArray(FONTS)
	bold.font_names = body.font_names
	bold.font_weight = 700
	digits.font_names = PackedStringArray(["Bahnschrift", "DIN Alternate", "Inter", "Segoe UI"])
	digits.font_weight = 600
	mono.font_names = PackedStringArray(["Consolas", "Menlo", "DejaVu Sans Mono"])
	for face in [body, bold, digits, mono]:
		face.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

func wide(word: String, px: int, face: Font = null) -> float:
	if not face: face = body
	return ceilf(face.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)

# Align by the baseline so the digits and CJK text sit on a common grid.
func ink(at: Vector2, word: String, px: int, color := MILK, face: Font = null, align := 0.0, shade := false) -> void:
	if not face: face = body
	if align: at.x -= align * wide(word, px, face)
	at = at.round()
	if shade:
		draw_string_outline(face, at + Vector2(0, 1), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 3, Color(0, 0.008, 0.018, 0.65))
	draw_string(face, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func letterspace(at: Vector2, word: String, px: int, step: float, color: Color, face: Font = null) -> void:
	if not face: face = digits
	for glyph in word:
		ink(at, glyph, px, color, face)
		at.x += wide(glyph, px, face) + step

func line(a: Vector2, b: Vector2, color := HAIR, weight := 1.0) -> void:
	draw_line(a, b, color, weight, true)

func diamond(at: Vector2, r: float, color: Color, fill := false) -> void:
	var p := PackedVector2Array([at + Vector2.UP * r, at + Vector2.RIGHT * r, at + Vector2.DOWN * r, at + Vector2.LEFT * r])
	if fill:
		draw_colored_polygon(p, color)
	else:
		p.append(p[0])
		draw_polyline(p, color, 1.5, true)

func plate(rect: Rect2, color := PANEL, cut := 12.0) -> void:
	var p := rect.position
	var q := rect.end
	draw_colored_polygon(PackedVector2Array([p, Vector2(q.x, p.y), q - Vector2(0, cut), q - Vector2(cut, 0), Vector2(p.x, q.y)]), color)

func keycap(center: Vector2, key: String, color := ICE, width := 34.0) -> void:
	var r := Rect2(center - Vector2(width * 0.5, 14), Vector2(width, 28))
	draw_rect(r, Color(color, 0.12))
	draw_rect(r, Color(color, 0.53), false, 1.0)
	ink(center + Vector2(0, 6), key, 17, color, digits if key.unicode_at(0) < 128 else bold, 0.5)

func region(id: String, rect: Rect2) -> bool:
	zones[id] = rect
	return rect.has_point(get_local_mouse_position())

func hit(at: Vector2) -> String:
	for id: String in zones:
		if zones[id].has_point(at):
			return id
	return ""

func chevron(p: Vector2, sign_x: float, color: Color, h := 5.0) -> void:
	draw_polyline(PackedVector2Array([p + Vector2(-sign_x * h * 0.5, -h),
		p + Vector2(sign_x * h * 0.5, 0), p + Vector2(-sign_x * h * 0.5, h)]), color, 2.0, true)

func emblem(at: Vector2, k := 1.0, color := AMBER) -> void:
	draw_set_transform(at, 0.0, Vector2.ONE * k)
	draw_arc(Vector2.ZERO, 23, -2.85, 0.37, 40, color, 2, true)
	draw_arc(Vector2.ZERO, 23, 0.64, 2.90, 36, color, 2, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-25, 8), Vector2(15, -17), Vector2(1, 1)]), color)
	draw_colored_polygon(PackedVector2Array([Vector2(-9, 18), Vector2(15, -17), Vector2(11, 4)]), color)
	draw_circle(Vector2(24, 11), 2.6, color, true, -1, true)
	draw_set_transform(Vector2.ZERO)
