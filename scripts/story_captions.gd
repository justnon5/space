extends CanvasLayer

const Story = preload("res://scripts/story.gd")
const FONTS := ["Microsoft YaHei", "Noto Sans CJK SC", "Noto Sans SC", "PingFang SC", "SimHei"]
const ICE := Color("#b0e9f4")
const GOLD := Color("#ffd294")
const CAPTION_HEIGHT := 88.0

var _panel := Control.new()
var _speaker := Label.new()
var _body := Label.new()
var _rules: Array[ColorRect] = []
var _font := SystemFont.new()

func _ready() -> void:
	layer = 5
	_font.font_names = PackedStringArray(FONTS)
	_font.font_weight = 500
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_panel.offset_bottom = CAPTION_HEIGHT
	_panel.hide()

	# A soft shadow keeps the type readable against clouds without boxing in the shot.
	var shade := TextureRect.new()
	var mask := GradientTexture2D.new()
	mask.gradient = Gradient.new()
	mask.gradient.colors = PackedColorArray([Color(0.004, 0.012, 0.025, 0.56), Color(0, 0, 0, 0)])
	mask.fill = GradientTexture2D.FILL_RADIAL
	mask.fill_from = Vector2(0.5, 0.5)
	mask.fill_to = Vector2(1.0, 0.5)
	mask.width = 256
	mask.height = 80
	shade.texture = mask
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.offset_top = -28
	shade.offset_bottom = 28
	for i in 2:
		var rule := ColorRect.new()
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(rule)
		rule.size = Vector2(42, 1)
		_rules.append(rule)
	_label(_speaker, 17, 0.0, 32.0)
	_label(_body, 28, 30.0, 48.0)

func _label(label: Label, font_size: int, top: float, height: float) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#fffcf4"))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_color_override("font_outline_color", Color(0.005, 0.012, 0.025, 0.86))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_panel.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = top
	label.offset_bottom = top + height

func display(story: Story, cockpit: bool, hud: bool) -> void:
	_panel.visible = not story.cue.is_empty() and story.opacity > 0.0
	if not _panel.visible:
		return
	var viewport := get_viewport().get_visible_rect().size
	# Use the roof of the flight deck, leaving both the glass and gauges clear.
	var y := 5.0 if cockpit else viewport.y - CAPTION_HEIGHT - (115.0 if hud else 54.0)
	_panel.position.y = roundf(y)
	_panel.modulate.a = story.opacity
	var speaker: String = story.cue[0]
	if _speaker.text != speaker:
		var tint := GOLD if speaker.begins_with("镜序") or speaker.begins_with("育苗船") else ICE
		_speaker.text = speaker
		_speaker.add_theme_color_override("font_color", tint)
		for rule in _rules:
			rule.color = Color(tint, 0.75)
	if _body.text != story.cue[1]:
		_body.text = story.cue[1]
	var radius := _speaker.get_minimum_size().x * 0.5 + 16.0
	_rules[0].position = Vector2(roundf(viewport.x * 0.5 - radius - 42.0), 16)
	_rules[1].position = Vector2(roundf(viewport.x * 0.5 + radius), 16)
