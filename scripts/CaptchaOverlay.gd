class_name CaptchaOverlay
extends Control


signal topup_succeeded(amount: int)
signal closed

const REWARD_TICKETS := GameProfileStore.TOPUP_TICKETS
const REDRAW_SECONDS := 10.0
const GAMES := [
	{"id": "slider", "name": "弹球认证条", "desc": "按住「蓄力」压缩弹簧，松手发射钢珠，让钢珠停留在移动绿条内累计满 0.70 秒！"},
	{"id": "dino", "name": "反直觉小恐龙", "desc": "按 ↑ 或点「跳跃」躲过 2 辆红车。遇到蓝车保持着地，直接穿过。"},
	{"id": "grid", "name": "5×5 记忆方格", "desc": "记住五颗星星的位置。3 秒后星星隐藏，选出全部目标格并提交。"},
	{"id": "stopwatch", "name": "盲数秒表", "desc": "点「开始计时」，1.50 秒后数字隐藏，心算到达目标秒数（±0.20s）时点「立刻停止」！"},
	{"id": "runaway", "name": "逃跑勾选框", "desc": "14 秒内抓住并点击逃跑的「我不是机器人」勾选框 3 次！"},
	{"id": "bomb", "name": "手册拆弹", "desc": "根据右侧《拆弹手册》规则，在 8 秒内剪断唯一正确的导线！"},
	{"id":"fishing", "name":"钓鱼条", "desc":"按住按钮使绿条上升，松手下降。持续套住小鱼，把左侧进度蓄满。"},
	{"id":"pinyin", "name":"生僻字", "desc":"给这枚生僻字挑一个正确的读音。"},
	{"id":"house", "name":"屋里有几人", "desc":"开局屋里没有人。数清进出的人，最后还有几人留在屋里？"},
	{"id":"birdlegs", "name":"看腿猜鸟", "desc":"只看腿部轮廓和特征提示，选出正确的鸟类。"},
]

var _finished := false
var _preview := true
var _brand: Label
var _trial: Control
var _trial_caption: Label
var _trial_progress: Label
var _retry: Button
var _timer := 0.0
var _fish_canvas: Control
var _fish_y := 0.0
var _hook_y := 0.0
var _fish_hold := false
var _catch_progress := 0.0
var _house_canvas: Control
var _people: Array[int] = []
var _question: Label
var _answer_choices: HBoxContainer
var _correct := ""
var _bird_canvas: Control
var _bird_type := 0
var _rng := RandomNumberGenerator.new()


var active_game_id := ""
var _picker := RandomNumberGenerator.new()
var _question_state: int = 0
var _passed := false
var _redraw: Button
var _redraw_left := 0.0
var _title_lbl: Label
var _desc_lbl: Label
var _status_lbl: Label
var _arena_host: Control


var _slider_canvas: Control
var _ball_y: float = 250.0
var _ball_vy: float = 0.0
var _bar_y: float = 110.0
var _bar_dir: float = 1.0
var _charging: bool = false
var _charge_p: float = 0.0
var _dwell_s: float = 0.0

const DINO_SPEED := 238.0
const DINO_GRAVITY := 760.0
const DINO_LAUNCH := 280.0
var _dino_jump_button: Button
var _dino_canvas: Control
var _dino_y: float = 0.0
var _dino_vy: float = 0.0
var _dino_cars: Array[Dictionary] = []
var _dino_dodged: int = 0
var _dino_spawn_t: float = 0.0

var _grid_targets: Array[int] = [2, 7, 12, 17, 22]
var _grid_selected: Dictionary = {}
var _grid_btns: Array[Button] = []

var _sw_target: float = 4.0
var _sw_running: bool = false
var _sw_elapsed: float = 0.0
var _sw_lbl: Label

var _runaway_hits: int = 0
var _runaway_btn: Button

var _bomb_answer_idx: int = 2
var _bomb_wires: Array[String] = ["红", "蓝", "黄", "绿"]


func _store() -> GameProfileStore:
	return get_node("/root/ProfileStore") as GameProfileStore


func _ready() -> void:
	_rng.randomize()
	_picker.randomize()
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.09, 0.88)
	add_child(dim)

	var modal := PanelContainer.new()
	modal.position = Vector2(60, 20)
	modal.size = Vector2(1160, 618)
	modal.add_theme_stylebox_override("panel", UIStyle.panel(Color(0.06, 0.09, 0.17, 0.98), UIStyle.BORDER_GOLD, 16, 20, 16, 2))
	add_child(modal)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	modal.add_child(v)


	var head := HBoxContainer.new()
	v.add_child(head)
	_brand = Label.new()
	var brand := _brand
	brand.text = "免费充值中心    /    ¥0"
	brand.add_theme_font_size_override("font_size", 19)
	brand.add_theme_color_override("font_color", UIStyle.TEXT_GOLD)
	head.add_child(brand)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	_retry = Button.new()
	_retry.custom_minimum_size = Vector2(106,42)
	_retry.text = "重来"
	ArtUI.style(_retry,false,false,15)
	_retry.pressed.connect(_retry_or_continue)
	head.add_child(_retry)
	_redraw = Button.new()
	_redraw.custom_minimum_size = Vector2(148,42)
	ArtUI.style(_redraw,false,true,15)
	_redraw.pressed.connect(_request_change)
	head.add_child(_redraw)
	var close_btn := Button.new()
	close_btn.text = "关闭"
	close_btn.custom_minimum_size = Vector2(92,42)
	UIStyle.style_button(close_btn, Color("#1e293b"), UIStyle.BORDER_SUBTLE)
	close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	head.add_child(close_btn)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_color_override("font_color", Color("#7dd3fc"))
	v.add_child(_title_lbl)

	_desc_lbl = Label.new()
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.add_theme_font_size_override("font_size", 16)
	_desc_lbl.add_theme_color_override("font_color", Color("#cbd5e1"))
	v.add_child(_desc_lbl)


	var arena := PanelContainer.new()
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.add_theme_stylebox_override("panel", UIStyle.panel(Color("#080f1f"), UIStyle.BORDER_SUBTLE, 10, 14, 12))
	v.add_child(arena)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	arena.add_child(stack)
	_trial = Control.new()
	_trial.name = "TrialStamp"
	_trial.custom_minimum_size.y = 68
	_trial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_trial)
	_trial_caption = ArtUI.label(_trial, Rect2(), "试玩模式", 34, Color("#ff7175be"), "bold", HORIZONTAL_ALIGNMENT_CENTER)
	_trial_caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_trial_caption.offset_bottom = 43
	_trial_progress = ArtUI.label(_trial, Rect2(), "", 16, ArtUI.LIGHT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	_trial_progress.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_trial_progress.offset_top = -25
	_trial.draw.connect(_draw_trial)
	_arena_host = PanelContainer.new()
	_arena_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arena_host.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	stack.add_child(_arena_host)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 17)
	_status_lbl.add_theme_color_override("font_color", UIStyle.TEXT_GOLD)
	v.add_child(_status_lbl)


func _draw_trial() -> void:
	var center := _trial.size.x * .5
	for side in [-1, 1]:
		var a := Vector2(center + side * 89, 22)
		_trial.draw_line(a, a + Vector2(side * 88, 0), Color("#ff727451"), 1.0)
		_trial.draw_line(a, a + Vector2(side * 16, 0), Color("#ff8887a0"), 2.0)


func _refresh_eligibility(status: Dictionary) -> void:
	_preview = not status.unlocked
	_trial.visible = _preview
	_trial_progress.text = "解锁充值    /    " + status.progress if _preview else ""
	_brand.text = "免费充值中心    /    ¥0     ·     " + ("试玩不发券" if _preview else "通过验证领取 6480 招募券")


func open_captcha() -> void:
	visible = true
	if active_game_id.is_empty() or _passed:
		_next_question()
	elif _preview == bool(_store().topup_status().unlocked):

		_mount_question()
	else:
		_refresh_eligibility(_store().topup_status())
		_update_change_button()


func _next_question() -> void:
	var choices: Array[String] = []
	for game in GAMES:
		if game.id != active_game_id:
			choices.append(game.id)
	active_game_id = choices[_picker.randi_range(0,choices.size()-1)]
	_question_state = _rng.state
	_redraw_left = REDRAW_SECONDS
	_mount_question()


func _retry_or_continue() -> void:
	if not is_visible_in_tree(): return
	if _passed:
		_next_question()
	else:
		_mount_question()


func _request_change() -> void:
	if not is_visible_in_tree() or _passed or _redraw_left > 0.0: return
	_next_question()


func _update_change_button() -> void:
	_redraw.visible = not _passed
	_redraw.disabled = _redraw_left > 0.0
	var text := "换一题  %d 秒" % ceili(_redraw_left) if _redraw.disabled else "换一题"
	if _redraw.text != text:
		_redraw.text = text


func _mount_question() -> void:
	var game_id := active_game_id
	_rng.state = _question_state
	_passed = false
	_update_change_button()
	ArtUI.clear(_arena_host)
	_arena_host.modulate.a = 1.0
	_finished = false
	_timer = 0.0
	_refresh_eligibility(_store().topup_status())
	_retry.text = "重来"
	for g in GAMES:
		if str(g["id"]) == game_id:
			_title_lbl.text = "当前验证：%s" % str(g["name"])
			_desc_lbl.text = str(g["desc"])
			break

	_status_lbl.text = "通关全部战役并打完无尽第 %d 波后，每次验证通过可领 6480 招募券。" % GameProfileStore.TOPUP_WAVE if _preview else "每次通过领取 6480 招募券    ·    全程离线    ·    无需付款"

	match game_id:
		"slider": _mount_slider()
		"dino": _mount_dino()
		"grid": _mount_grid()
		"stopwatch": _mount_stopwatch()
		"runaway": _mount_runaway()
		"bomb": _mount_bomb()
		"fishing": _mount_fishing()
		"pinyin", "house", "birdlegs": _mount_quiz(game_id)


func _mount_slider() -> void:
	_ball_y = 270.0
	_ball_vy = 0.0
	_bar_y = 115.0
	_bar_dir = 1.0
	_charging = false
	_charge_p = 0.0
	_dwell_s = 0.0

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	_arena_host.add_child(h)

	_slider_canvas = Control.new()
	_slider_canvas.custom_minimum_size = Vector2(520, 310)
	_slider_canvas.draw.connect(_draw_slider)
	h.add_child(_slider_canvas)

	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 12)
	h.add_child(rv)

	var hold_btn := Button.new()
	hold_btn.text = "按住蓄力 / 松开发射"
	hold_btn.custom_minimum_size = Vector2(0, 64)
	UIStyle.style_button(hold_btn, Color("#d97706"), Color("#fde047"))
	hold_btn.button_down.connect(func() -> void: _charging = true; _charge_p = 0.0)
	hold_btn.button_up.connect(func() -> void:
		_charging = false
		_ball_vy = -lerpf(260.0, 680.0, _charge_p)
	)
	rv.add_child(hold_btn)


func _draw_slider() -> void:
	if _slider_canvas == null:
		return
	var sz := _slider_canvas.size
	_slider_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color("#0b1326"), true)

	_slider_canvas.draw_rect(Rect2(80, _bar_y, 260, 64), Color(0.13, 0.77, 0.37, 0.32), true)
	_slider_canvas.draw_rect(Rect2(80, _bar_y, 260, 64), Color("#4ade80"), false, 2.0)

	_slider_canvas.draw_circle(Vector2(210, _ball_y), 14.0, Color("#e2e8f0"))
	_slider_canvas.draw_circle(Vector2(206, _ball_y - 4), 4.5, Color.WHITE)

	var frac := clampf(_dwell_s / 0.70, 0.0, 1.0)
	_slider_canvas.draw_rect(Rect2(390, 40, 26, 220), Color("#1e293b"), true)
	_slider_canvas.draw_rect(Rect2(390, 260 - 220 * frac, 26, 220 * frac), Color("#4ade80"), true)

	_slider_canvas.draw_rect(Rect2(440, 40, 20, 220), Color("#1e293b"), true)
	_slider_canvas.draw_rect(Rect2(440, 260 - 220 * _charge_p, 20, 220 * _charge_p), Color("#f59e0b"), true)


func _reset_dino() -> void:
	_dino_y = 0.0
	_dino_vy = 0.0
	_dino_dodged = 0
	_dino_spawn_t = 2.6
	_dino_cars = [{"x": 460.0, "target": true, "passed": false}, {"x": 680.0, "target": false, "passed": false}]


func _mount_dino() -> void:
	_reset_dino()

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_arena_host.add_child(v)

	_dino_canvas = Control.new()
	_dino_canvas.clip_contents = true
	_dino_canvas.custom_minimum_size = Vector2(0, 250)
	_dino_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dino_canvas.draw.connect(_draw_dino)
	v.add_child(_dino_canvas)

	_dino_jump_button = Button.new()
	_dino_jump_button.text = "↑  跳跃     /     已躲过红车  0 / 2"
	_dino_jump_button.custom_minimum_size = Vector2(0, 44)
	UIStyle.style_button(_dino_jump_button, Color("#0284c7"), Color("#38bdf8"))
	_dino_jump_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_dino_jump_button.pressed.connect(_jump_dino)
	v.add_child(_dino_jump_button)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or active_game_id != "dino" or not is_visible_in_tree() or _passed:
		return
	if event.keycode != KEY_UP and event.physical_keycode != KEY_UP:
		return
	if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:
		return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.echo:
		_jump_dino()


func _jump_dino() -> void:
	if active_game_id != "dino" or not is_visible_in_tree() or _passed:
		return
	if _finished:

		_reset_dino()
		_arena_host.modulate.a = 1.0
		_finished = false
		_timer = 0.0
		_dino_jump_button.text = "↑  跳跃     /     已躲过红车  0 / 2"
		_status_lbl.text = "新一轮开始，红车跳过，蓝车直接穿过。"
		_dino_canvas.queue_redraw()
		return
	if _dino_y == 0.0 and _dino_vy == 0.0:
		_dino_vy = DINO_LAUNCH


func _dino_height(at: float) -> float:
	return maxf(0.0, _dino_y + (_dino_vy - .5 * DINO_GRAVITY * at) * at)


func _advance_dino(delta: float) -> void:


	var dt := minf(delta, .1)
	_dino_spawn_t -= dt
	if _dino_spawn_t <= 0.0 and _dino_cars.size() == 2:
		_dino_cars.append({"x":910.0, "target":true, "passed":false})
	var hit := ""
	for car in _dino_cars:
		if car.passed:
			car.x = maxf(-43.0, float(car.x) - dt * DINO_SPEED)
			continue
		var x := float(car.x)
		car.x = x - dt * DINO_SPEED


		var enter := maxf(0.0, (x - 118.0) / DINO_SPEED)
		var leave := minf(dt, (x - 48.0) / DINO_SPEED)
		if enter < leave:
			if car.target and minf(_dino_height(enter),_dino_height(leave)) < 26.0:
				hit = "撞上了红车"
			elif not car.target and _dino_height(clampf(_dino_vy / DINO_GRAVITY, enter, leave)) > 1.0:
				hit = "蓝车需要直接穿过"
			if not hit.is_empty():
				break
		if car.x <= 48.0:
			car.passed = true
			if car.target:
				_dino_dodged += 1
				_dino_jump_button.text = "↑  跳跃     /     已躲过红车  %d / 2" % _dino_dodged
	_dino_y = _dino_height(dt)
	_dino_vy = _dino_vy - DINO_GRAVITY * dt if _dino_y > 0.0 else 0.0
	_dino_canvas.queue_redraw()
	if not hit.is_empty():
		_fail(hit)
		_status_lbl.text = hit + "    ·    按 ↑ 或点「重来」再试"
		_dino_jump_button.text = "↑  重来"
	elif _dino_dodged >= 2:
		_dino_jump_button.disabled = true
		validate_dino_dodges(_dino_dodged)


func _draw_dino() -> void:
	if _dino_canvas == null:
		return
	var sz := _dino_canvas.size
	var ground := sz.y - 36.0
	_dino_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color("#0b1326"), true)
	_dino_canvas.draw_line(Vector2(0, ground), Vector2(sz.x, ground), Color("#64748b"), 2.0)

	_dino_canvas.draw_rect(Rect2(90, ground - 38 - _dino_y, 28, 38), Color("#34d399"), true)
	for car in _dino_cars:
		if car.x <= -42.0: continue
		var col := Color("#ef4444") if bool(car["target"]) else Color("#38bdf8")
		_dino_canvas.draw_rect(Rect2(float(car["x"]), ground - 26, 42, 26), col, true)


func _mount_grid() -> void:
	_grid_targets.clear()
	while _grid_targets.size() < 5:
		var idx := _rng.randi_range(0,24)
		if not _grid_targets.has(idx):
			_grid_targets.append(idx)
	_grid_selected.clear()
	_grid_btns.clear()

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	_arena_host.add_child(h)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	h.add_child(grid)

	for i in range(25):
		var b := Button.new()
		b.custom_minimum_size = Vector2(54, 54)
		b.disabled = true
		var is_t := _grid_targets.has(i)
		b.text = "★" if is_t else "·"
		UIStyle.style_button(b, Color("#422006") if is_t else Color("#0f172a"), UIStyle.BORDER_GOLD if is_t else UIStyle.BORDER_SUBTLE)
		if is_t:
			b.add_theme_stylebox_override("disabled", UIStyle.panel(Color("#583e10"),ArtUI.GOLD,3,3,3))
			b.add_theme_color_override("font_disabled_color",ArtUI.GOLD)
		var idx := i
		b.pressed.connect(func() -> void:
			if _grid_selected.has(idx):
				_grid_selected.erase(idx)
			else:
				_grid_selected[idx] = true
			UIStyle.style_button(b, Color("#1d4ed8") if _grid_selected.has(idx) else Color("#0f172a"), Color("#fde047") if _grid_selected.has(idx) else UIStyle.BORDER_SUBTLE)
		)
		grid.add_child(b)
		_grid_btns.append(b)

	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 12)
	h.add_child(rv)

	var verify_btn := Button.new()
	verify_btn.text = "提交 5×5 验证"
	verify_btn.custom_minimum_size = Vector2(180, 48)
	UIStyle.style_button(verify_btn, Color("#15803d"), Color("#4ade80"))
	verify_btn.pressed.connect(func() -> void:
		var picked: Array[int] = []
		for k in _grid_selected.keys():
			picked.append(int(k))
		validate_grid_submission(picked)
	)
	rv.add_child(verify_btn)


func _mount_stopwatch() -> void:
	_sw_target = float(_rng.randi_range(3,5))
	_sw_running = false
	_sw_elapsed = 0.0

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 16)
	_arena_host.add_child(v)

	_sw_lbl = Label.new()
	_sw_lbl.text = "目标：%.2f 秒   |   当前：0.00 秒" % _sw_target
	_sw_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sw_lbl.add_theme_font_size_override("font_size", 24)
	v.add_child(_sw_lbl)

	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)

	var start_b := Button.new()
	start_b.text = "开始计时"
	start_b.custom_minimum_size = Vector2(160, 48)
	UIStyle.style_button(start_b, Color("#0284c7"), Color("#38bdf8"))
	start_b.pressed.connect(func() -> void: _sw_running = true; _sw_elapsed = 0.0)
	h.add_child(start_b)

	var stop_b := Button.new()
	stop_b.text = "立刻停止"
	stop_b.custom_minimum_size = Vector2(160, 48)
	UIStyle.style_button(stop_b, Color("#d97706"), Color("#fde047"))
	stop_b.pressed.connect(func() -> void:
		_sw_running = false
		validate_stopwatch(_sw_elapsed)
	)
	h.add_child(stop_b)


func _mount_runaway() -> void:
	_runaway_hits = 0
	var field := Control.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arena_host.add_child(field)

	_runaway_btn = Button.new()
	_runaway_btn.text = "□ 我不是机器人 (0/3)"
	_runaway_btn.position = Vector2(390,120)
	_runaway_btn.custom_minimum_size = Vector2(210, 44)
	UIStyle.style_button(_runaway_btn, Color("#1e293b"), Color("#38bdf8"))
	_runaway_btn.pressed.connect(func() -> void:
		if _finished:
			return
		_runaway_hits += 1
		_runaway_btn.text = "■ 已抓中 (%d/3)" % _runaway_hits
		_runaway_btn.position = Vector2(_rng.randf_range(20,830), _rng.randf_range(20,244))
		validate_runaway(_runaway_hits)
	)
	field.add_child(_runaway_btn)


func _mount_bomb() -> void:
	_bomb_answer_idx = _rng.randi_range(0, 3)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	_arena_host.add_child(h)

	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	lv.add_theme_constant_override("separation", 10)
	h.add_child(lv)

	var cols := [Color("#ef4444"), Color("#3b82f6"), Color("#eab308"), Color("#22c55e")]
	for i in range(4):
		var b := Button.new()
		b.text = "✂ 剪断 %s 色导线" % _bomb_wires[i]
		b.custom_minimum_size = Vector2(0, 48)
		UIStyle.style_button(b, cols[i].darkened(0.55), cols[i])
		var idx := i
		b.pressed.connect(func() -> void: validate_bomb_cut(idx))
		lv.add_child(b)

	var manual := Label.new()
	manual.custom_minimum_size = Vector2(360, 0)
	manual.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var symbol := ["双环", "齿轮", "星轨", "雪花"]
	manual.text = "弹体编号    /    " + str(symbol[_bomb_answer_idx]) + "\n\n《拆弹手册》\n双环剪红线，齿轮剪蓝线。\n星轨剪黄线，雪花剪绿线。\n\n8 秒内完成，剪错后重新挑战。"
	manual.add_theme_font_size_override("font_size", 20)
	h.add_child(manual)


func _mount_fishing() -> void:
	_fish_y = 150.0
	_hook_y = 222.0
	_fish_hold = false
	_catch_progress = 0.0
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_arena_host.add_child(row)
	_fish_canvas = Control.new()
	_fish_canvas.custom_minimum_size = Vector2(350,310)
	_fish_canvas.draw.connect(_draw_fishing)
	row.add_child(_fish_canvas)
	var pad := CenterContainer.new()
	row.add_child(pad)
	var hold := Button.new()
	hold.custom_minimum_size = Vector2(256,88)
	hold.text = "按住上升    /    松手下降"
	ArtUI.style(hold,true)
	hold.button_down.connect(func(): _fish_hold = true)
	hold.button_up.connect(func(): _fish_hold = false)
	pad.add_child(hold)


func _draw_fishing() -> void:
	var c := _fish_canvas
	c.draw_rect(Rect2(40,6,20,290),ArtUI.LINE)
	c.draw_rect(Rect2(40,296-290*_catch_progress,20,290*_catch_progress),ArtUI.GOLD)
	c.draw_rect(Rect2(86,6,130,290),Color("#0d2a3d"))
	for i in 14:
		var point := Vector2(92+fmod(i*47.0,114.0),287-fposmod(i*19+_timer*33,267.0))
		c.draw_circle(point,3.0,Color(ArtUI.OCEAN,.36),false,1.0,true)
	c.draw_rect(Rect2(86,_hook_y-42,130,84),Color("#3ab88d77"))
	c.draw_rect(Rect2(86,_hook_y-42,130,84),Color("#7ce3a1"),false,2.0)
	c.draw_set_transform(Vector2(152,_fish_y),0,Vector2(1.6,1))
	c.draw_circle(Vector2.ZERO,14,ArtUI.GOLD,true,-1,true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-8,0),Vector2(-24,-14),Vector2(-24,14)]),ArtUI.GOLD)
	c.draw_circle(Vector2(6,-3),2.5,ArtUI.INK)


func _mount_quiz(id: String) -> void:
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation",16)
	_arena_host.add_child(stack)
	_question = Label.new()
	_question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_question.add_theme_font_size_override("font_size",23)
	stack.add_child(_question)
	var options := []
	match id:
		"pinyin":
			var words := [["龘","dá","tā","yán","xī"],["麤","cū","lù","lí","qí"],["淼","miǎo","màn","shuǐ","zhì"],["焱","yàn","huǒ","dá","róng"],["犇","bēn","niú","móu","mù"],["赟","yūn","bèi","wén","jǐng"],["垚","yáo","tǔ","guī","kū"]]
			var selected: Array = words[_rng.randi_range(0,words.size()-1)]
			_question.add_theme_font_size_override("font_size",84)
			_question.text = selected[0]
			_correct = selected[1]
			options = selected.slice(1)
		"house":
			_people.clear()
			var count := 0
			for step in 7:
				var change := _rng.randi_range(1, 3)
				if count >= change and (_rng.randf() < .52 or count >= 5):
					change *= -1
				count += change
				_people.append(change)
			_correct = str(count)
			for n in range(maxi(0,count-_rng.randi_range(0,3)),maxi(0,count)+5):
				if options.size() < 4:
					options.append(str(n))
			_house_canvas = Control.new()
			_house_canvas.custom_minimum_size.y = 172
			_house_canvas.draw.connect(_draw_house)
			stack.add_child(_house_canvas)
		"birdlegs":
			var names := ["火烈鸟","绿头鸭","金雕","企鹅"]
			_bird_type = _rng.randi_range(0,3)
			_correct = names[_bird_type]
			_question.text = ["粉色长腿，常单脚站立。","橘黄色的蹼脚，擅长在水面划行。","强健的脚趾，锋利的弯钩。","两腿短而直，走路左右摇摆。"][_bird_type]
			options = names
			_bird_canvas = Control.new()
			_bird_canvas.custom_minimum_size.y = 160
			_bird_canvas.draw.connect(_draw_bird)
			stack.add_child(_bird_canvas)
	_answer_choices = HBoxContainer.new()
	_answer_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	_answer_choices.add_theme_constant_override("separation",15)
	stack.add_child(_answer_choices)
	_answer_choices.visible = id != "house"

	for i in range(options.size()-1,0,-1):
		var j := _rng.randi_range(0,i)
		var swap: Variant = options[i]
		options[i] = options[j]
		options[j] = swap
	for answer in options:
		var btn := Button.new()
		btn.text = str(answer)
		btn.custom_minimum_size = Vector2(183,54)
		ArtUI.style(btn,false,true,19)
		btn.pressed.connect(_answer.bind(str(answer)))
		_answer_choices.add_child(btn)


func _draw_house() -> void:
	var c := _house_canvas
	var x := c.size.x * .5
	c.draw_rect(Rect2(x-64,58,128,103), Color("#375675"))
	c.draw_rect(Rect2(x-21,99,42,62), ArtUI.INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x-88,58),Vector2(x,5),Vector2(x+88,58)]),ArtUI.GOLD)
	var step := int(_timer / 1.1)
	if step >= _people.size():
		return
	var change := _people[step]
	var f := fmod(_timer / 1.1,1.0)
	for i in absi(change):
		var px := x + (-1 if change > 0 else 1) * (121+i*44+160*(1.0-f if change>0 else f))
		var tint := ArtUI.OCEAN if change>0 else ArtUI.GOLD
		c.draw_circle(Vector2(px,102),12,tint)
		c.draw_rect(Rect2(px-11,118,22,28),tint)
		for side in [-1,1]:
			c.draw_line(Vector2(px+side*7,145),Vector2(px+side*8,160),tint,7.0,true)


func _draw_bird() -> void:
	var c := _bird_canvas
	var col := Color(["#fc9ba9","#ffc35b","#cfa867","#f5b46d"][_bird_type])
	var y := [4.0,49.0,45.0,83.0][_bird_type] as float
	for side in [-1,1]:
		var x:float = c.size.x*.5 + side*36
		var end := Vector2(x,132)
		var joint := Vector2(x-12,lerpf(y,132,.52))
		if _bird_type == 0 and side == 1:
			end = Vector2(x+60,41)
		c.draw_polyline(PackedVector2Array([Vector2(x,y),joint,end]),col,5 if _bird_type==0 else 14,true)
		if _bird_type == 1 or _bird_type == 3:
			c.draw_colored_polygon(PackedVector2Array([end+Vector2(-5,-7),end+Vector2(-26,22),end+Vector2(4,15),end+Vector2(29,22),end+Vector2(6,-7)]),col)
		else:
			for i in [-1,0,1]:
				var tip := end + Vector2(i*23,12)
				c.draw_line(end,tip,col,4,true)
				if _bird_type == 2:
					c.draw_arc(tip+Vector2(6,4),7,PI,TAU,12,ArtUI.LIGHT,3,true)


func _answer(answer:String) -> void:
	if not _answer_choices.visible or _finished:
		return
	if answer == _correct:
		_award_pass("回答正确")
	else:
		_fail("正确答案是 %s" % _correct)


func _process(delta: float) -> void:


	if _redraw_left > 0.0:
		_redraw_left = maxf(0.0, _redraw_left - delta)
		if _redraw_left < 0.00001: _redraw_left = 0.0
		_update_change_button()
	if not is_visible_in_tree() or _finished:
		return
	_timer += delta
	if active_game_id == "slider" and _slider_canvas != null:
		_bar_y += _bar_dir * 82.0 * delta
		if _bar_y < 28.0:
			_bar_y = 28.0
			_bar_dir = 1.0
		elif _bar_y > 195.0:
			_bar_y = 195.0
			_bar_dir = -1.0
		if _charging:
			_charge_p = clampf(_charge_p + delta * 0.9, 0.0, 1.0)
		_ball_vy += 420.0 * delta
		_ball_y += _ball_vy * delta
		if _ball_y > 270.0:
			_ball_y = 270.0
			_ball_vy = -_ball_vy * 0.35
		elif _ball_y < 16.0:
			_ball_y = 16.0
			_ball_vy = absf(_ball_vy) * 0.4
			_dwell_s = maxf(0.0, _dwell_s - 0.30)
		if _ball_y >= _bar_y and _ball_y <= _bar_y + 64.0:
			_dwell_s += delta
			if _dwell_s >= 0.70:
				validate_slider_dwell(_dwell_s)
		_slider_canvas.queue_redraw()
	elif active_game_id == "dino":
		_advance_dino(delta)
	elif active_game_id == "stopwatch" and _sw_running:
		_sw_elapsed += delta
		_sw_lbl.text = "目标  %.2f 秒      /      当前  %s" % [_sw_target, "???" if _sw_elapsed > 1.5 else ("%.2f 秒" % _sw_elapsed)]
	elif active_game_id == "grid" and _grid_btns[0].disabled and _timer >= 3.0:
		for b in _grid_btns:
			b.disabled = false
			b.text = ""
			UIStyle.style_button(b, Color("#0f172a"), UIStyle.BORDER_SUBTLE)
	elif active_game_id == "bomb" or active_game_id == "runaway":
		var left := (8.0 if active_game_id == "bomb" else 14.0) - _timer
		_title_lbl.text = "%s     /     剩余 %.1f 秒" % ["手册拆弹" if active_game_id == "bomb" else "逃跑勾选框",maxf(0,left)]
		if left <= 0:
			_fail("时间到了")
		elif active_game_id == "runaway":
			_runaway_btn.position += Vector2(sin(_timer*3.6)*240,cos(_timer*2.9)*190) * delta
			_runaway_btn.position = _runaway_btn.position.clamp(Vector2.ZERO,_runaway_btn.get_parent_control().size - _runaway_btn.size)
	elif active_game_id == "fishing":
		_fish_y = 150 + sin(_timer*1.8)*78.0 + cos(_timer*1.1)*29.0
		_hook_y = clampf(_hook_y + (-155 if _fish_hold else 126)*delta,48,254)
		_catch_progress = clampf(_catch_progress + (0.46 if absf(_fish_y-_hook_y) < 42 else -0.09)*delta,0,1)
		_fish_canvas.queue_redraw()
		if _catch_progress >= 1.0:
			_award_pass("钓鱼成功")
	elif active_game_id == "house" and not _answer_choices.visible:
		var step := int(_timer / 1.1)
		if step >= _people.size():
			_answer_choices.show()
			_question.text = "屋里还剩几个人？"
		else:
			_question.text = "第 %d / %d 组     ·     %s" % [step+1,_people.size(),"进屋 →" if _people[step] > 0 else "出屋 →"]
		_house_canvas.queue_redraw()


func _fail(msg: String) -> void:
	if _finished:
		return
	_finished = true
	_status_lbl.text = msg + "    ·    点击重来重新挑战"
	_retry.text = "重来"
	_arena_host.modulate.a = .5


func _award_pass(msg: String) -> bool:
	if _finished or not is_visible_in_tree():
		return false
	_finished = true
	_passed = true
	_retry.text = "下一题"
	_update_change_button()
	_arena_host.modulate.a = .65
	var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
	if audio != null:
		audio.play_sfx("victory")
	if _preview or not _store().topup_status().unlocked:
		_status_lbl.text = "试玩通过    /    " + msg + "    ·    未发券"
		return true
	var amount := _store().record_topup()
	if amount > 0:
		_status_lbl.text = "%s    /    已到账 +%d 招募券" % [msg,amount]
		topup_succeeded.emit(amount)
	else:
		_status_lbl.text = "验证通过，招募券已达上限。"
	return true


func validate_slider_dwell(dwell_sec: float) -> bool:
	if active_game_id != "slider" or _finished: return false
	if dwell_sec >= 0.70:
		return _award_pass("弹球认证通过")
	_status_lbl.text = "停留时间不足 0.70 秒，请继续蓄力。"
	return false


func validate_dino_dodges(dodged: int) -> bool:
	if active_game_id != "dino" or _finished: return false
	if dodged >= 2:
		return _award_pass("反直觉小恐龙通过")
	_status_lbl.text = "需躲避至少两辆红色目标车。"
	return false


func validate_grid_submission(picked: Array) -> bool:
	if active_game_id != "grid" or _finished or _timer < 3.0: return false
	if picked.size() != _grid_targets.size():
		_status_lbl.text = "选出五个方格再验证。"
		return false
	for idx in _grid_targets:
		if not picked.has(idx):
			_status_lbl.text = "方格位置有误，请重选。"
			return false
	return _award_pass("记忆方格通过")


func validate_stopwatch(elapsed: float) -> bool:
	if active_game_id != "stopwatch" or _finished: return false
	if absf(elapsed - _sw_target) <= 0.20:
		return _award_pass("盲数秒表误差合格（%.2f 秒）" % elapsed)
	_status_lbl.text = "实测 %.2f 秒，目标 %.2f 秒，请重新开始计时。" % [elapsed, _sw_target]
	return false


func validate_runaway(catches: int) -> bool:
	if active_game_id != "runaway" or _finished: return false
	if catches >= 3:
		return _award_pass("成功抓捕逃跑勾选框")
	_status_lbl.text = "还差 %d 次点击！" % (3 - catches)
	return false


func validate_bomb_cut(wire_idx: int) -> bool:
	if active_game_id != "bomb" or _finished: return false
	if wire_idx == _bomb_answer_idx:
		return _award_pass("成功剪断%s色引信" % _bomb_wires[_bomb_answer_idx])
	_fail("剪错引信")
	return false
