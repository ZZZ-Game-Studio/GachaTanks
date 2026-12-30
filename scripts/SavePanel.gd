class_name SavePanel
extends ColorRect


signal imported

var _title_lbl: Label
var _desc_lbl: Label
var _json_edit: TextEdit
var _status_lbl: Label
var _import_btn: Button
var _export_btn: Button
var _backup_btn: Button
var _close_btn: Button
var _lang_lbl: Label
var _audio_lbl: Label
var _bgm_lbl: Label
var _sfx_btn: Button
var _lang_btns: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.02, 0.04, 0.09, 0.86)
	visible = false
	_build_ui()
	var i18n := get_node_or_null("/root/I18n") as GameI18n
	if i18n != null:
		i18n.lang_changed.connect(_on_lang_changed)
	refresh_texts()


func _tr(key: String) -> String:
	var i18n := get_node_or_null("/root/I18n") as GameI18n
	return i18n.t(key) if i18n != null else key


func _mk_lbl(txt: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l


func _mk_btn(txt: String, bg: Color, border: Color, sz: Vector2) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = sz
	UIStyle.style_button(b, bg, border)
	return b


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820, 560)
	card.add_theme_stylebox_override("panel", UIStyle.panel(UIStyle.BG_PANEL, Color("#38bdf8"), 14, 18, 16, 2))
	center.add_child(card)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	card.add_child(root_vb)

	var hb := HBoxContainer.new()
	root_vb.add_child(hb)
	_title_lbl = _mk_lbl("", 20, UIStyle.TEXT_GOLD)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_title_lbl)
	_close_btn = _mk_btn("×", Color("#1e293b"), UIStyle.BORDER_SUBTLE, Vector2(90, 34))
	_close_btn.pressed.connect(func(): visible = false)
	hb.add_child(_close_btn)

	_desc_lbl = _mk_lbl("", 13, UIStyle.TEXT_MUTED)
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_vb.add_child(_desc_lbl)

	var pref_bar := HBoxContainer.new()
	pref_bar.add_theme_constant_override("separation", 8)
	root_vb.add_child(pref_bar)

	_lang_lbl = _mk_lbl("", 13, UIStyle.TEXT_PRIMARY)
	pref_bar.add_child(_lang_lbl)
	for code in ["zh", "en", "ja"]:
		var lbl := str(GameI18n.LANG_LABELS[code])
		var lb := _mk_btn(lbl, Color("#0f172a"), UIStyle.BORDER_SUBTLE, Vector2(78, 32))
		var c_copy := str(code)
		lb.pressed.connect(func(): _select_lang(c_copy))
		pref_bar.add_child(lb)
		_lang_btns[c_copy] = lb

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(18, 1)
	pref_bar.add_child(sp)

	_audio_lbl = _mk_lbl("", 13, UIStyle.TEXT_PRIMARY)
	pref_bar.add_child(_audio_lbl)
	_sfx_btn = _mk_btn("", Color("#14532d"), Color("#4ade80"), Vector2(96, 32))
	_sfx_btn.pressed.connect(_toggle_sfx)
	pref_bar.add_child(_sfx_btn)

	_bgm_lbl = _mk_lbl("", 12, Color("#38bdf8"))
	_bgm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bgm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pref_bar.add_child(_bgm_lbl)

	_json_edit = TextEdit.new()
	_json_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_json_edit.custom_minimum_size = Vector2(0, 260)
	_json_edit.placeholder_text = _tr("save_desc")
	root_vb.add_child(_json_edit)

	var act := HBoxContainer.new()
	act.add_theme_constant_override("separation", 10)
	root_vb.add_child(act)

	_import_btn = _mk_btn("", Color("#15803d"), Color("#4ade80"), Vector2(203, 38))
	_import_btn.pressed.connect(_on_import)
	act.add_child(_import_btn)

	_export_btn = _mk_btn("", Color("#1d4ed8"), Color("#60a5fa"), Vector2(172, 38))
	_export_btn.pressed.connect(_on_export)
	act.add_child(_export_btn)

	_backup_btn = _mk_btn("", Color("#173a4c"), Color("#5eead4"), Vector2(173, 38))
	_backup_btn.pressed.connect(_read_backup)
	act.add_child(_backup_btn)
	for button in [_backup_btn,_import_btn,_export_btn]:
		button.add_theme_font_size_override("font_size", 14)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_status_lbl = _mk_lbl("", 13, UIStyle.TEXT_GOLD)
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_vb.add_child(_status_lbl)


func open_modal(prefill_export: bool = true) -> void:
	visible = true
	refresh_texts()
	if prefill_export:
		_on_export()


func _select_lang(code: String) -> void:
	var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
	if audio != null: audio.play_sfx("click")
	var i18n := get_node_or_null("/root/I18n") as GameI18n
	if i18n != null: i18n.set_lang(code, true)


func _toggle_sfx() -> void:
	var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
	if audio != null:
		audio.set_sfx_muted(not audio.sfx_muted, true)
		if not audio.sfx_muted:
			audio.play_sfx("click")
	refresh_texts()


func _on_lang_changed(_lang: String) -> void:
	refresh_texts()


func refresh_texts() -> void:
	_title_lbl.text = _tr("save_title")
	_desc_lbl.text = _tr("save_desc")
	_close_btn.text = _tr("captcha_close")
	_import_btn.text = _tr("save_import_btn")
	_export_btn.text = _tr("save_export_btn")
	_backup_btn.text = _tr("save_backup")
	var store := get_node_or_null("/root/ProfileStore") as GameProfileStore
	_backup_btn.disabled = not store or not FileAccess.file_exists(store.import_backup_path())
	_lang_lbl.text = _tr("save_lang_label")
	_audio_lbl.text = _tr("save_audio_label")

	var i18n := get_node_or_null("/root/I18n") as GameI18n
	var cur := i18n.current_lang if i18n != null else "zh"
	for code in _lang_btns.keys():
		var b: Button = _lang_btns[code]
		var active := str(code) == cur
		UIStyle.style_button(b, Color("#1e3a5f") if active else Color("#0f172a"), UIStyle.TEXT_GOLD if active else UIStyle.BORDER_SUBTLE)

	var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
	var muted := audio.sfx_muted if audio != null else false
	_sfx_btn.text = _tr("audio_off") if muted else _tr("audio_on")
	var no_bgm := audio.is_music_disabled() if audio != null else true
	_bgm_lbl.text = _tr("save_bgm_nomusic") if no_bgm else _tr("save_bgm_personal")


func _on_export() -> void:
	var store := get_node_or_null("/root/ProfileStore") as GameProfileStore
	if store == null: return
	_json_edit.text = store.export_save_json()
	_status_lbl.text = "✓ 已导出当前存档 JSON（%d 字节）" % _json_edit.text.to_utf8_buffer().size()


func _read_backup() -> void:
	var store := get_node_or_null("/root/ProfileStore") as GameProfileStore
	if not store: return
	var json := store.get_import_backup()
	if json.is_empty():
		refresh_texts()
		return
	_json_edit.text = json
	_status_lbl.text = _tr("save_backup_read")


func _on_import() -> void:
	var store := get_node_or_null("/root/ProfileStore") as GameProfileStore
	if store == null: return
	var res := store.import_save_json(_json_edit.text)
	var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
	if bool(res.get("ok", false)):
		if audio != null:
			audio.set_sfx_muted(store.is_sfx_muted(),false)
			audio.set_bgm_muted(store.is_bgm_muted(),false)
			audio.play_sfx("victory")
		var i18n := get_node_or_null("/root/I18n") as GameI18n
		if i18n != null: i18n.set_lang(str(res.get("lang", "zh")), false)
		refresh_texts()
		imported.emit()
		_status_lbl.text = "✓ 导入成功    机师 %d · 神铸专武 %d · 外观 %d · 招募券 %d" % [
			int(res["pilots"]), int(res["weapons"]), int(res["cosmetics"]), int(res["credits"])
		]
	else:
		_status_lbl.text = "× " + str(res.get("error", "导入失败"))

func _input(event:InputEvent) -> void:
	if visible and event is InputEventKey and event.keycode==KEY_ESCAPE and event.pressed:
		get_viewport().set_input_as_handled()
		hide()
