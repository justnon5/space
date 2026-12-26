extends "res://scripts/instrument.gd"

const Beacon = preload("res://scripts/beacon_scan.gd")
const Cloud = preload("res://scripts/quarantine.gd")
const Chart = preload("res://scripts/route_volume.gd")
const W := 330.0
const H := 376.0
var receiver: Beacon
var cloud: Cloud
var clock := 0.0
var chart := Chart.new()
var demo := false

func _ready() -> void:
	add_child(chart)
	chart.hide()

func toggle_chart() -> void:
	chart.visible = not chart.visible
	if chart.visible and cloud: chart.update_view(cloud)
	queue_redraw()

func read_instruments(scan: Beacon, field: Cloud, seconds: float) -> void:
	receiver = scan
	cloud = field
	clock = seconds
	if chart.visible:
		chart.size = Vector2(minf(850, size.x - 764), minf(600, size.y - 344))
		chart.position = (size - chart.size) * 0.5 - Vector2(0, 43)
		chart.update_view(cloud)
	queue_redraw()

func _draw() -> void:
	if receiver == null: return
	zones.clear()
	if chart.visible:
		var tint := Color(0.005, 0.021, 0.041, 0.77)
		var panel := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 166), Vector2(0, 166)])
		draw_polygon(panel, PackedColorArray([Color(tint, 0.0), Color(tint, 0.0), tint, tint]))
		draw_rect(Rect2(0, 166, size.x, size.y - 332), tint)
		draw_polygon(Transform2D(0, Vector2(0, size.y - 166)) * panel,
			PackedColorArray([tint, tint, Color(tint, 0.0), Color(tint, 0.0)]))
		var note := "拖动旋转    ·    亮框为切面，航线固定在第 %d 层" % (Cloud.FLIGHT_LAYER + 1)
		ink(Vector2(size.x * 0.5, chart.position.y + chart.size.y + 6), note, 16, DIM, body, 0.5, true)
	var button := Rect2(size.x - W - 44, size.y * 0.475 + H * 0.5 + 15, W, 51)
	var c := AMBER if region("volume", button) else ICE
	plate(button, PANEL)
	keycap(button.position + Vector2(37, 25), "V", c)
	ink(button.position + Vector2(70, 33), "返回黑洞观测" if chart.visible else "查看三维污染云", 18, c, bold)
	chevron(button.end - Vector2(25, 26), -1 if chart.visible else 1, c)
	var top := roundf(size.y * 0.475 - H * 0.5)
	_signal(Vector2(44, top))
	_course(Vector2(size.x - W - 44, top))
	_next(Vector2(size.x * 0.5, size.y - 72))

func _pane(p: Vector2, label: String, step: String, color: Color) -> void:
	plate(Rect2(p, Vector2(W, H)), Color(0.012, 0.041, 0.067, 0.915), 18)
	line(p, p + Vector2(W, 0), Color(color, 0.67), 1.4)
	line(p, p + Vector2(42, 0), color, 3)
	ink(p + Vector2(21, 41), label, 22, MILK, bold)
	ink(p + Vector2(W - 22, 39), step, 16, color, body if step.begins_with("航") else mono, 1)

func _tab(p: Vector2, w: float, label: String, id: String, chosen: bool) -> void:
	var r := Rect2(p, Vector2(w, 41))
	var hover := region(id, r)
	var col := AMBER if hover else (ICE if chosen else DIM)
	draw_rect(r, Color(col, 0.17 if chosen else 0.047))
	if chosen: line(p + Vector2(0, 41), p + Vector2(w, 41), col, 2.0)
	ink(p + Vector2(w * 0.5, 28), label, 18, col, bold if chosen else body, 0.5)

func _signal(p: Vector2) -> void:
	var ok := receiver.confirmed
	var locked := receiver.matches() == 1
	var ready := not receiver.spectrum.is_empty()
	var tint := SEA if ok else (WARN if ready and not locked else ICE)
	_pane(p, "光源识别", "01   /   FFT", tint)
	for i in 3:
		_tab(p + Vector2(21 + 98 * i, 62), 92, "光源 " + "ABC"[i], "source%d" % i, i == receiver.target)
	var b := p + Vector2(24, 227)
	var w := 282.0
	for i in 4:
		line(b - Vector2(0, 29 * i), b + Vector2(w, -29 * i), Color(HAIR, 0.46))
	for hz in [6, 11]:
		var x: float = hz * w / 24.0
		draw_rect(Rect2(b + Vector2(x - 7, -95), Vector2(14, 95)), Color(tint, 0.09))
		ink(b + Vector2(x, 21), "%d Hz" % hz, 15, tint, digits, 0.5)
	var bins := receiver.spectrum
	if ready:
		for i in 49:
			var bar := clampf(bins[i] / 0.132, 0.0, 1.0) * 94.0
			var col := (SEA if ok else AMBER) if i in [12, 22] else ICE
			var at := b + Vector2(w * i / 48.0, 0)
			line(at, at - Vector2(0, maxf(bar, 1.0)), col, 3.0)
	else:
		# Raw samples are shown before the first full FFT window is available.
		var pts := receiver.waveform()
		if pts.size() >= 2:
			var wave := PackedVector2Array()
			for i in pts.size():
				wave.append(b + Vector2(i * w / 127.0, -46 - (pts[i] - 0.5) * 178.0))
			draw_polyline(wave, ICE, 1.5, true)
	var f := clampf(receiver.samples / float(Beacon.SIZE + Beacon.HOP), 0.0, 1.0)
	line(p + Vector2(22, 273), p + Vector2(W - 22, 273), HAIR, 3)
	line(p + Vector2(22, 273), p + Vector2(22 + (W - 44) * f, 273), tint, 3)
	var result := "正在采样     %d%%" % roundi(f * 100)
	if ok: result = "双峰匹配    ·    育苗船"
	elif locked: result = "发现双峰    ·    正在复核"
	elif ready: result = "未匹配    ·    请切换光源"
	ink(p + Vector2(22, 309), result, 19, tint, bold)
	ink(p + Vector2(22, 353), "切换光源", 17, DIM)
	_small_key(p + Vector2(242, 346), "←", "prev")
	_small_key(p + Vector2(287, 346), "→", "next")

func _small_key(at: Vector2, name_key: String, id: String) -> void:
	var hover := region(id, Rect2(at - Vector2(21, 20), Vector2(42, 40)))
	keycap(at, name_key, AMBER if hover else MILK, 37)

func _course(p: Vector2) -> void:
	var tint := SEA if cloud.clear() else WARN
	_pane(p, "污染监测", "航层  %02d" % (cloud.FLIGHT_LAYER + 1), tint)
	for i in 2:
		_tab(p + Vector2(21 + 147 * i, 62), 141, "直航" if i == 0 else "绕行", "path%d" % i, i == cloud.route)
	var slice_area := Rect2(p + Vector2(21, 120), Vector2(288, 129))
	draw_texture_rect(cloud.slice_texture, slice_area, false)
	for i in 9:
		var x := slice_area.position.x + i * 36
		line(Vector2(x, slice_area.position.y), Vector2(x, slice_area.end.y), Color(ICE, 0.095))
	for i in 5:
		var y := slice_area.position.y + i * 32.25
		line(Vector2(slice_area.position.x, y), Vector2(slice_area.end.x, y), Color(ICE, 0.095))
	var track := PackedVector2Array()
	for point: Vector2 in cloud.TRACKS[cloud.route]:
		track.append(slice_area.position + Vector2(point.x, 1.0 - point.y) * slice_area.size)
	draw_polyline(track, Color(INK, 0.94), 5.0, true)
	draw_polyline(track, tint, 2.2, true)
	for i in track.size():
		draw_circle(track[i], 4.5, INK, true, -1, true)
		draw_circle(track[i], 3.2, tint, true, -1, true)
	var marker := minf(fposmod(clock * 0.25, 1.0), 0.999999) * (track.size() - 1)
	var a := floori(marker)
	diamond(track[a].lerp(track[a + 1], marker - a), 5, MILK, true)
	var bar := p + Vector2(22, 273)
	line(bar, bar + Vector2(286, 0), HAIR, 3.0)
	line(bar, bar + Vector2(286 * cloud.peak, 0), tint, 3.0)
	var limit := bar + Vector2(286 * cloud.LIMIT, 0)
	line(limit - Vector2(0, 6), limit + Vector2(0, 6), MILK, 1.6)
	ink(p + Vector2(22, 309), "峰值 %.3f" % cloud.peak, 19, tint, bold)
	ink(p + Vector2(W - 22, 309), "限值 %.2f" % cloud.LIMIT, 18, DIM, body, 1)
	var away := cloud.layer != cloud.FLIGHT_LAYER
	var status := "切面 %02d / 32" % (cloud.layer + 1)
	if away: status += "   归位"
	var hover := region("reset_layer", Rect2(p + Vector2(20, 327), Vector2(190, 40)))
	ink(p + Vector2(22, 353), status, 17, AMBER if hover or away else DIM)
	_small_key(p + Vector2(242, 346), "[", "shallower")
	_small_key(p + Vector2(287, 346), "]", "deeper")

func _next(at: Vector2) -> void:
	var id := "transmit"
	var key := "F"
	var caption := "广播安全航线"
	var tint := SEA
	if not receiver.confirmed:
		id = "next"
		key = "← →"
		caption = "寻找 6 Hz 和 11 Hz 双峰"
		tint = ICE
	elif not cloud.clear():
		id = "route"
		key = "↑ ↓"
		caption = "污染超限，切换航线"
		tint = AMBER
	if demo:
		id = "take"
		key = "Enter"
		caption = "演示中，接手护航"
		tint = ICE
	var r := Rect2(at - Vector2(191, 29), Vector2(382, 58))
	plate(r, PANEL)
	if region(id, r): tint = MILK
	line(r.position, Vector2(r.end.x, r.position.y), tint, 1.5)
	keycap(r.position + Vector2(49, 30), key, tint, 57)
	ink(at + Vector2(34, 8), caption, 20, tint, bold, 0.5)
