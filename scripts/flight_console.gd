extends "res://scripts/instrument.gd"

const Orbit := preload("res://scripts/title_orbit.gd")
const Veil := preload("res://shaders/veil.gdshader")
enum Screen { FLIGHT, TITLE, PAUSE, MANUAL, LOG }
const LABELS := {
	"fly": "开始护航", "lab": "航线实验", "demo": "观看演示", "guide": "飞行手册", "quit": "退出游戏",
	"resume": "继续航行", "home": "返回标题", "retry": "重新出发", "close": "返回",
	"free": "自由巡航", "take": "接手护航"
}
const GUIDE := [
	["飞行操纵", [
		["W / S", "增加或减小推力"], ["A / D", "左右偏航"], ["↑ / ↓", "抬头或俯冲"],
		["Q / Z", "滚转"], ["Shift", "加速"], ["G", "自动导航或交还操纵"],
		["E", "在入口范围内穿越虫洞"], ["Space", "发射曳光弹"]
	]],
	["观测与航线", [
		["← / →", "切换光源，持续监听双峰"], ["↑ / ↓", "切换直航和绕行航线"],
		["[ / ]", "查看相邻污染切面"], ["F", "广播已确认的安全航线"],
		["右键拖动", "环绕舰体或在舱内转头"], ["滚轮", "调整舰外镜头距离"],
		["C", "切换战术视角"], ["退格", "结束预览或跳过灾变镜头"]
	]],
	["显示与演示", [
		["1 / 2 / 3", "预览光粒、二向箔、黑洞"], ["F2 / F3", "小行星绘制、星云采样"],
		["F4 / F5", "虫洞波面、电影光影"], ["F6 / F7", "开关配乐、切换曲目"],
		["F8 / Tab", "切换 V1–V5、查看性能"], ["H / N", "飞行界面、中文字幕"],
		["R / Esc", "重开本次航程、暂停"], ["F11", "全屏或窗口"]
	]]
]

var game: Node
var screen := Screen.FLIGHT
var previous := Screen.TITLE
var orbit: Orbit
var veil := ColorRect.new()
var actions: Array = []
var selected := 0
var time := 0.0
var entered := 0.0
var debriefed := false
var allow_log := true
var _return_to := 0
var _was_fullscreen := false

func bind(flight: Node, title: bool, clean: bool) -> void:
	game = flight
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# The background is a sibling, so its shader stays under the lettering.
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	get_parent().add_child(veil)
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	veil.material = ShaderMaterial.new()
	veil.material.shader = Veil
	veil.move_to_front()
	move_to_front()
	allow_log = not clean
	if title:
		orbit = Orbit.new()
		game.add_child(orbit)
		game._sky.set_shader_parameter("title_sky", true)
		game._hud.hide()
		game._captions.hide()
		open(Screen.TITLE)
	else:
		open(Screen.FLIGHT)

func open(page: Screen) -> void:
	screen = page
	zones.clear()
	selected = 0
	entered = time
	get_tree().paused = page in [Screen.PAUSE, Screen.MANUAL, Screen.LOG]
	game._hud.visible = page == Screen.FLIGHT
	game._captions.visible = page == Screen.FLIGHT and game._show_story and allow_log
	game._dissolve.visible = page == Screen.FLIGHT
	visible = page != Screen.FLIGHT
	veil.visible = visible
	veil.material.set_shader_parameter("cover", 0.87 if page == Screen.MANUAL else (0.35 if page == Screen.PAUSE else 0.0))
	match page:
		Screen.TITLE: actions = ["fly", "demo", "lab", "guide", "quit"]
		Screen.PAUSE:
			actions = ["resume", "retry", "guide", "home", "quit"]
			if game._demo and game.chapter != game.Chapter.RETURNED:
				actions.insert(1, "take")
		Screen.LOG: actions = ["free", "retry", "home"]
		Screen.MANUAL: actions = ["close"]
		_: actions = []
	queue_redraw()

func _process(delta: float) -> void:
	time += delta
	if get_tree().paused: game._update_music(delta)
	if screen == Screen.FLIGHT:
		if allow_log and not debriefed and game.chapter == game.Chapter.RETURNED and game._chapter_clock > 8.15 and game.phenomena.mode == game.Phenomena.View.FLIGHT:
			debriefed = true
			if game._trace: print("FLIGHT debrief convoy=", game.nursery.ship.visible)
			open(Screen.LOG)
		return
	if orbit != null and screen == Screen.TITLE:
		orbit.advance(delta)
	queue_redraw()

func _activate(id: String) -> void:
	match id:
		"fly", "demo", "wing", "lab":
			game._sky.set_shader_parameter("title_sky", false)
			game._camera.make_current()
			if orbit:
				orbit.queue_free()
				orbit = null
			open(Screen.FLIGHT)
			game.depart(id == "demo", id == "wing")
			if id == "lab": game.begin_lab()
		"guide":
			previous = screen
			_return_to = selected
			open(Screen.MANUAL)
		"close":
			open(previous)
			selected = _return_to
		"home", "retry":
			get_tree().paused = false
			game.new_run(id == "home")
		"take":
			game.take_control()
			open(Screen.FLIGHT)
		"resume", "free":
			if id == "free":
				game._demo = false
				game._showcase = false
			open(Screen.FLIGHT)
		"sound":
			game._music.toggle()
		"full":
			_was_fullscreen = get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
			get_window().mode = Window.MODE_WINDOWED if _was_fullscreen else Window.MODE_FULLSCREEN
		"quit": get_tree().quit()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if k == KEY_F11:
			_activate("full")
		elif k == KEY_F1:
			_activate("close" if screen == Screen.MANUAL else "guide")
		elif screen == Screen.FLIGHT:
			if k in [KEY_ESCAPE, KEY_P]:
				open(Screen.PAUSE)
			else:
				return
		elif k == KEY_F6:
			_activate("sound")
		elif k == KEY_ESCAPE or k == KEY_P and screen == Screen.PAUSE:
			match screen:
				Screen.MANUAL: _activate("close")
				Screen.PAUSE: _activate("resume")
				Screen.LOG: _activate("free")
				Screen.TITLE: selected = actions.size() - 1
		elif screen == Screen.TITLE and k == KEY_G:
			_activate("wing")
		elif screen == Screen.TITLE and k == KEY_V:
			_activate("lab")
		elif screen == Screen.TITLE and k == KEY_D:
			_activate("demo")
		elif screen in [Screen.LOG, Screen.PAUSE] and k == KEY_R:
			_activate("retry")
		elif k in [KEY_DOWN, KEY_S, KEY_TAB, KEY_UP, KEY_W]:
			var direction := -1 if k in [KEY_UP, KEY_W] or (event.shift_pressed and k == KEY_TAB) else 1
			selected = posmod(selected + direction, actions.size())
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_activate(actions[selected])
	elif screen != Screen.FLIGHT:
		if event is InputEventMouse:
			var id := hit(event.position)
			if event is InputEventMouseMotion and actions.has(id):
				selected = actions.find(id)
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not id.is_empty():
				_activate(id)
	else:
		return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	zones.clear()
	if screen == Screen.FLIGHT: return
	if screen == Screen.MANUAL:
		_draw_guide()
		return
	var x := roundf(size.x * 0.070)
	var y := roundf(size.y * 0.347)
	var reveal := 1.0 - smoothstep(0.0, 0.46, time - entered)
	x -= 12.0 * reveal
	emblem(Vector2(x + 22, 74), 0.90)
	letterspace(Vector2(x + 64, 80), "STARFLEET DRIFT", 19, 3.1, MILK)
	match screen:
		Screen.TITLE:
			letterspace(Vector2(x + 1, y - 90), "THE CALDERA ACCORD", 17, 5.0, AMBER)
			letterspace(Vector2(x - 4, y), "卡尔德拉协定", 78, 3.0, MILK, bold)
			ink(Vector2(x + 2, y + 55), "穿过虫洞，接最后一艘船回家。", 23, Color("#d3e1eb"))
		Screen.PAUSE:
			letterspace(Vector2(x, y - 84), "ON STANDBY", 18, 4.5, AMBER)
			ink(Vector2(x - 3, y), "航行暂停", 66, MILK, bold)
			ink(Vector2(x, y + 48), "演示模式" if game._demo else ("航线实验" if game._from_lab and game.chapter == game.Chapter.FIND_ROUTE else "手动护航"), 21, DIM)
		Screen.LOG:
			letterspace(Vector2(x, y - 84), "CONVOY SAFE", 18, 4.5, SEA)
			ink(Vector2(x - 3, y), "全员归航", 68, MILK, bold)
			ink(Vector2(x, y + 53), "育苗船已抵达。两次短闪，确认平安。", 22, MILK)
			ink(Vector2(x, y + 96), "识别频率    6 Hz  /  11 Hz", 19, ICE)
			ink(Vector2(x, y + 130), "航线峰值    %.3f    /    限值 %.2f" % [game.quarantine.peak, game.quarantine.LIMIT], 19, ICE)
	var start := y + (182.0 if screen == Screen.LOG else 132.0)
	var row := 61.0 if actions.size() == 6 else (66.0 if actions.size() > 4 else 71.0)
	for i in actions.size():
		var id: String = actions[i]
		var point := Vector2(x, start + i * row)
		var r := Rect2(point, Vector2(333, 57))
		var hover := region(id, r)
		var chosen := selected == i
		if chosen:
			plate(r, Color("#ffc287") if hover else AMBER, 14.0)
			draw_rect(Rect2(point + Vector2(-9, 0), Vector2(3, 57)), AMBER)
			var a := point + Vector2(291.0 + 2.0 * sin(time * 3.6), 28.5)
			line(a - Vector2(17, 0), a + Vector2(4, 0), INK, 2.0)
			chevron(a, 1, INK, 7)
		else:
			line(point + Vector2(2, 56), point + Vector2(324, 56), HAIR)
		ink(point + Vector2(24, 36), LABELS[id], 22, INK if chosen else MILK, bold if chosen else body)
		if not chosen:
			var hint: String = {"demo": "D", "lab": "V", "guide": "F1", "resume": "ESC", "retry": "R"}.get(id, "")
			ink(point + Vector2(299, 35), hint, 16, DIM, digits, 1)
	var by := size.y - 49
	ink(Vector2(x, by), "↑ ↓   选择          Enter   确认", 17, DIM)
	_shortcut(Vector2(size.x - x - 254, by), "sound", "F6", "配乐开" if game._music.enabled else "配乐关")
	var full := get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	_shortcut(Vector2(size.x - x - 104, by), "full", "F11", "窗口" if full else "全屏")

func _shortcut(at: Vector2, id: String, key: String, caption: String) -> void:
	var over := region(id, Rect2(at - Vector2(7, 26), Vector2(122, 42)))
	keycap(at + Vector2(20, -6), key, AMBER if over else DIM, 41)
	ink(at + Vector2(52, 0), caption, 17, AMBER if over else MILK)

func _draw_guide() -> void:
	var x := size.x * 0.065
	var width := (size.x - x * 2.0) / 3.0
	var base := size.y * 0.5 - 336
	emblem(Vector2(x + 21, base + 19), 0.86)
	ink(Vector2(x + 69, base + 33), "飞行手册", 39, MILK, bold)
	ink(Vector2(x, base + 95), "按 G 接近虫洞，按 E 穿越。找到同时含 6 Hz 和 11 Hz 的光源，选择峰值低于限值的航线，再按 F 广播。", 21, ICE)
	for col in GUIDE.size():
		var origin := Vector2(x + col * width, base + 183)
		ink(origin, GUIDE[col][0], 25, AMBER, bold)
		line(origin + Vector2(0, 22), origin + Vector2(width - 26, 22))
		var entries: Array = GUIDE[col][1]
		for i in entries.size():
			var r := origin + Vector2(0, 68 + i * 52)
			ink(r, entries[i][0], 18, ICE, bold)
			ink(r + Vector2(111, 0), entries[i][1], 19)
	var close := Rect2(x, base + 641, 172, 51)
	plate(close, Color("#ffd2a6") if region("close", close) else AMBER)
	ink(close.position + Vector2(19, 33), "Esc    返回", 19, INK, bold)
	ink(Vector2(size.x - x, close.position.y + 33), "按 V 打开三维污染云，拖动旋转。航线始终按第 16 层判定。", 17, DIM, body, 1)
