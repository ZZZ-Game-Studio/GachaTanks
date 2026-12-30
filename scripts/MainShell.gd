class_name MainShell
extends Control


const TABS := [
	["home", "首页"],
	["workshop", "整备"],
	["campaign", "战役"],
	["endless", "无尽"],
	["hangar", "图鉴"],
	["gacha", "招募"],
]

var _album_ready:=false
var _idle_frames:=0
var _preview_tasks:Array[Array]=[]
var _small_images:Array[Texture2D]=[]
var active_tab: String = "home"
var _tab_buttons: Dictionary = {}
var _brand_lbl: Label
var _quick_btn: Button
var _lang_btn: Button
var _sfx_btn: Button
var _save_btn: Button
var _credits_lbl: Label
var _frag_lbl: Label
var _content_host: Control
var _battle_host: Node2D
var _shell_ui: VBoxContainer

var creator:CreatorView
var home_view: HomeView
var hangar_view: HangarView
var workshop_view: WorkshopView
var campaign_view: CampaignView
var endless_view: EndlessView
var gacha_view: GachaView
var save_modal: SavePanel
var active_battle: BattleController = null
var _mode_select:Control
var live_soil := false
var loadout_view:LoadoutView

func _reg() -> GameDataRegistry:
	return get_node("/root/DataRegistry") as GameDataRegistry


func _store() -> GameProfileStore:
	return get_node("/root/ProfileStore") as GameProfileStore


func _ready() -> void:
	live_soil=SortieLoadout.dynamic_terrain(SortieLoadout.read_preferences())
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var fonts:=FontVariation.new()
	fonts.base_font=load("res://assets/type/Body.otf")
	fonts.fallbacks=[get_theme_default_font()]
	theme=Theme.new()
	theme.default_font=fonts
	theme.default_font_size=15
	_build_shell()
	_plan_previews()
	_store().profile_changed.connect(_sync_currency)
	var i18n := get_node_or_null("/root/I18n") as GameI18n
	if i18n != null:
		i18n.set_lang(_store().get_lang(), false)
		i18n.lang_changed.connect(_apply_i18n)
	var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
	if audio != null:
		audio.set_sfx_muted(_store().is_sfx_muted(), false)
		audio.set_bgm_muted(_store().is_bgm_muted(), false)
	_apply_i18n()
	_sync_currency()
	switch_tab("home")
	if OS.has_feature("soil_range") or "--soil-storm" in OS.get_cmdline_user_args():
		_launch_range(SoilRange.STORM)
	elif "--soil-range" in OS.get_cmdline_user_args():
		_launch_range()


func _plan_previews()->void:
	for spec:Dictionary in EndlessRules.DRIVES.values():
		_preview_tasks.append(["ammo",spec.icon])
	for id in _reg().maps_by_id: _preview_tasks.append(["map",id])
	for wid in GachaView.EXCHANGE_WEAPONS: _preview_tasks.append(["weapon",wid])
	_preview_tasks.append(["plate",_reg().get_pilot(_store().get_selected_pilot_id()).faction])
	_preview_tasks.append(["plate","gold"])
	_preview_tasks.append(["reveal"])
	for m:Dictionary in GachaEngine.MILESTONES: _preview_tasks.append(["face",m.pilot_id])
	_preview_tasks.append(["captcha"])
	for stage:Dictionary in _reg().campaign_stages:
		_preview_tasks.append(["face",stage.enemy_id])

func _warm_menu()->void:
	if not _shell_ui.is_visible_in_tree() or loadout_view or creator or is_instance_valid(_mode_select) or save_modal.visible:
		return
	if active_tab=="home" and not _album_ready:
		_album_ready=hangar_view.prime_first_rows()
		return
	if _preview_tasks.is_empty(): return
	if _idle_frames<5:
		_idle_frames+=1
		return
	if active_tab=="hangar" and hangar_view.is_processing(): return
	if active_tab=="gacha" and (gacha_view.reveal_overlay.visible or gacha_view.captcha_overlay.visible): return
	var task:=_preview_tasks.pop_front() as Array
	match task[0]:
		"map": _small_images.append(ArtUI.field_preview(task[1]))
		"face": _small_images.append(ArtUI.avatar(task[1]))
		"ammo": ArtUI.tex("ammo",task[1])
		"plate": ArmorPaint.hull(task[1])
		"reveal": gacha_view.prime_reveal()
		"captcha": gacha_view.prime_captcha()
		"weapon": _reg().load_texture(_reg().get_weapon(task[1]).get("icon",""))

func _process(_delta: float) -> void:
	_warm_menu()


func _currency_icon(key:String)->TextureRect:
	var t:=TextureRect.new()
	t.texture=ArtUI.tex("gear",key)
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size=Vector2(24,24)
	return t

func _build_shell() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


	_shell_ui = VBoxContainer.new()
	_shell_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shell_ui.add_theme_constant_override("separation", 0)
	add_child(_shell_ui)


	var nav_panel := PanelContainer.new()
	nav_panel.custom_minimum_size = Vector2(0, 62)
	nav_panel.add_theme_stylebox_override("panel", UIStyle.panel(Color("#071321"), Color("#192c3b"), 0, 24, 0))
	_shell_ui.add_child(nav_panel)

	var nav_h := HBoxContainer.new()
	nav_h.add_theme_constant_override("separation", 4)
	nav_panel.add_child(nav_h)


	var logo:=Control.new()
	logo.custom_minimum_size=Vector2(147,60)
	nav_h.add_child(logo)
	ArtMood.make(logo,"crest",Rect2(0,9,42,42))
	_brand_lbl=ArtUI.label(logo,Rect2(50,4,114,33),"氪金坦克",22,ArtUI.LIGHT,"bold")
	ArtUI.label(logo,Rect2(51,31,110,21),"Gacha Tanks",16,ArtUI.GOLD,"italic")
	for pair in TABS:
		var tid: String = pair[0]
		var tname: String = pair[1]
		var btn := Button.new()
		btn.text = tname
		btn.custom_minimum_size = Vector2(66, 42)
		btn.pressed.connect(func() -> void: switch_tab(tid))
		nav_h.add_child(btn)
		_tab_buttons[tid] = btn

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_h.add_child(sp)

	_credits_lbl = Label.new()
	_credits_lbl.add_theme_font_size_override("font_size", 14)
	_credits_lbl.add_theme_color_override("font_color", Color("#fde047"))
	nav_h.add_child(_currency_icon("credit"))
	nav_h.add_child(_credits_lbl)
	_credits_lbl.add_theme_color_override("font_color", ArtUI.GOLD)

	_frag_lbl = Label.new()
	_frag_lbl.add_theme_font_size_override("font_size", 14)
	_frag_lbl.add_theme_color_override("font_color", ArtUI.OCEAN)
	nav_h.add_child(_currency_icon("star_gem"))
	nav_h.add_child(_frag_lbl)
	_frag_lbl.custom_minimum_size.x=70

	_lang_btn = Button.new()
	_lang_btn.text = "中文"
	_lang_btn.custom_minimum_size = Vector2(55, 34)
	UIStyle.style_button(_lang_btn, Color("#1e293b"), Color("#38bdf8"), Color.WHITE, 8)
	_lang_btn.pressed.connect(func() -> void:
		var a := get_node_or_null("/root/AudioManager") as GameAudioManager
		if a != null: a.play_sfx("click")
		var i18n := get_node_or_null("/root/I18n") as GameI18n
		if i18n != null: i18n.cycle_lang()
	)
	nav_h.add_child(_lang_btn)

	_sfx_btn = Button.new()
	_sfx_btn.text = "音效:开"
	_sfx_btn.custom_minimum_size = Vector2(63, 34)
	UIStyle.style_button(_sfx_btn, Color("#1e293b"), Color("#34d399"), Color.WHITE, 8)
	_sfx_btn.pressed.connect(func() -> void:
		var a := get_node_or_null("/root/AudioManager") as GameAudioManager
		if a != null:
			a.set_sfx_muted(not a.sfx_muted, true)
			if not a.sfx_muted: a.play_sfx("click")
		_apply_i18n()
	)
	nav_h.add_child(_sfx_btn)

	_save_btn = Button.new()
	_save_btn.text = "存档"
	_save_btn.custom_minimum_size = Vector2(55, 34)
	UIStyle.style_button(_save_btn, Color("#312e81"), Color("#a78bfa"), Color.WHITE, 8)
	_save_btn.pressed.connect(func() -> void:
		var a := get_node_or_null("/root/AudioManager") as GameAudioManager
		if a != null: a.play_sfx("click")
		save_modal.open_modal(true)
	)
	nav_h.add_child(_save_btn)

	_quick_btn = Button.new()
	var quick_btn := _quick_btn
	quick_btn.text = "快速开战"
	quick_btn.custom_minimum_size = Vector2(88, 36)
	UIStyle.style_button(quick_btn, Color("#d97706"), Color("#fde047"), Color.WHITE, 8)
	quick_btn.pressed.connect(_launch_quick_battle)
	nav_h.add_child(quick_btn)
	for option in [_save_btn,_sfx_btn,_lang_btn,quick_btn]:
		option.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		ArtUI.style(option,option==quick_btn,false,14 if option==quick_btn else 13)


	_content_host = Control.new()
	_content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shell_ui.add_child(_content_host)


	home_view = HomeView.new()
	home_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	home_view.navigate_to.connect(switch_tab)
	home_view.quick_battle_requested.connect(_launch_quick_battle)
	home_view.range_requested.connect(_launch_range)
	home_view.creator_requested.connect(_open_creator)
	home_view.hide()
	_content_host.add_child(home_view)

	hangar_view = HangarView.new()
	hangar_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	hangar_view.hide()
	_content_host.add_child(hangar_view)
	hangar_view.story_requested.connect(_launch_story)
	home_view.inspect_requested.connect(func(pid:String):
		switch_tab("hangar")
		hangar_view._open_detail(_reg().get_pilot(pid))
	)

	workshop_view = WorkshopView.new()
	workshop_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	workshop_view.hide()
	_content_host.add_child(workshop_view)
	workshop_view.loadout_requested.connect(func(tab:String,slot:int):
		var cfg := _build_base_battle_config("workshop")
		cfg.loadout_tab = tab
		cfg.loadout_slot = slot
		_open_loadout(cfg)
	)

	campaign_view = CampaignView.new()
	campaign_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	campaign_view.launch_stage_requested.connect(_launch_campaign_stage)
	campaign_view.hide()
	_content_host.add_child(campaign_view)
	campaign_view.story_requested.connect(func():
		switch_tab("hangar")
		hangar_view._open_detail(_reg().get_pilot(_store().get_selected_pilot_id()))
	)

	endless_view = EndlessView.new()
	endless_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	endless_view.launch_wave_requested.connect(_launch_endless_wave)
	endless_view.creator_requested.connect(_open_creator)
	endless_view.hide()
	_content_host.add_child(endless_view)

	gacha_view = GachaView.new()
	gacha_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	gacha_view.hide()
	_content_host.add_child(gacha_view)

	save_modal = SavePanel.new()
	add_child(save_modal)
	save_modal.imported.connect(func():
		_apply_i18n()
		switch_tab(active_tab)
	)

	_battle_host = Node2D.new()
	add_child(_battle_host)


func switch_tab(tab_id: String) -> void:
	_idle_frames=0
	active_tab = tab_id
	if tab_id!="hangar" and hangar_view._detail_overlay!=null:
		hangar_view._detail_overlay.hide()
	home_view.visible = (tab_id == "home")
	hangar_view.visible = (tab_id == "hangar")
	workshop_view.visible = (tab_id == "workshop")
	campaign_view.visible = (tab_id == "campaign")
	endless_view.visible = (tab_id == "endless")
	gacha_view.visible = (tab_id == "gacha")

	for tid in _tab_buttons.keys():
		var btn: Button = _tab_buttons[tid]
		var on: bool = (tid == tab_id)

		btn.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		btn.focus_mode=Control.FOCUS_NONE
		btn.add_theme_font_override("font",ArtUI.font("bold"))
		btn.add_theme_font_size_override("font_size",16 if btn.text.length()<5 else 14)
		for key in ["normal","hover","pressed"]:
			var bg:=Color("#162a38") if on or key!="normal" else Color.TRANSPARENT
			var sb:=UIStyle.panel(bg,ArtUI.GOLD,0,7,0,0)
			sb.border_width_bottom=3 if on else 0
			btn.add_theme_stylebox_override(key,sb)
		btn.add_theme_color_override("font_color",ArtUI.GOLD if on else ArtUI.DIM)


	match tab_id:
		"home": home_view.refresh()
		"hangar": hangar_view.refresh()
		"workshop": workshop_view.refresh()
		"campaign": campaign_view.refresh()
		"endless": endless_view.refresh()
		"gacha": gacha_view.refresh()


func _tr(key: String, fb: String = "") -> String:
	var i18n := get_node_or_null("/root/I18n") as GameI18n
	return i18n.t(key, fb) if i18n != null else fb


func _apply_i18n(_lang: String = "") -> void:
	if _brand_lbl != null:
		_brand_lbl.text = "氪金坦克"
	for tdef in TABS:
		var tid := str(tdef[0])
		if _tab_buttons.has(tid):
			(_tab_buttons[tid] as Button).text = _tr("nav_" + tid, str(tdef[1]))
	if _quick_btn != null:
		_quick_btn.text = _tr("btn_quick_battle", "快速开战")
	if _save_btn != null:
		_save_btn.text = _tr("btn_save_modal", "存档")
	var i18n := get_node_or_null("/root/I18n") as GameI18n
	if _lang_btn != null and i18n != null:
		_lang_btn.text = str(GameI18n.LANG_LABELS.get(i18n.current_lang, "中文"))
	var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
	if _sfx_btn != null and audio != null:
		_sfx_btn.text = _tr("audio_off", "音效:关") if audio.sfx_muted else _tr("audio_on", "音效:开")
	_sync_currency()
	if home_view != null and home_view.visible: home_view.refresh()
	if hangar_view != null and hangar_view.visible: hangar_view.refresh()
	if gacha_view != null and gacha_view.visible: gacha_view.refresh()


func _sync_currency() -> void:
	if _credits_lbl != null:
		_credits_lbl.text = "%s  %d    " % [_tr("wallet_tickets", "招募券"), _store().get_credits()]
	if _frag_lbl != null:
		_frag_lbl.text = "%s %d" % [_tr("wallet_starlight", "星辉"), _store().get_fragments()]
		_frag_lbl.tooltip_text = _frag_lbl.text
		_credits_lbl.tooltip_text = _credits_lbl.text


func _build_base_battle_config(mode: String) -> Dictionary:
	var st := _store()
	var pid := st.get_selected_pilot_id()
	return {
		"mode": mode,
		"live_soil":live_soil,
		"player_pilot_id": pid,
		"loadout": st.get_pilot_loadout(pid),
		"exclusive_active": st.is_exclusive_weapon_active(pid),
		"cosmetics": st.equipped_cosmetics().duplicate(true),
	}


func _launch_range(which:=0) -> void:
	if active_battle:
		return
	_close_modes()
	launch_battle(SoilRange.config(which))

func _toggle_terrain() -> void:
	live_soil = not live_soil
	var file:=SortieLoadout.read_preferences()
	file.set_value("device","live_soil",live_soil)
	if file.save(SortieLoadout.PATH)!=OK:
		push_warning("本次地形选择仅对当前会话生效")
	var button:Button = _mode_select.get_node("TerrainOption")
	ArtUI.style(button,false,live_soil,16)
	button.text="动态地形    "+("开" if live_soil else "关")

func _launch_quick_battle() -> void:
	if is_instance_valid(_mode_select) or is_instance_valid(loadout_view) or active_battle:
		return
	var r := Rect2(0,0,1280,720)
	_mode_select = ArtUI.layer(self,r)
	var host := _mode_select
	host.mouse_filter = Control.MOUSE_FILTER_STOP
	ArtUI.box(host,r,ArtUI.INK)
	ArtUI.image(host,r,ArtUI.field_preview("neon")).modulate.a = 0.12
	ArtUI.label(host,Rect2(62,45,460,72),"选择战场",48,ArtUI.LIGHT,"serif")
	ArtUI.label(host,Rect2(283,61,414,50),"SORTIE    /    01 — 02",21,ArtUI.GOLD,"italic")
	var option := ArtUI.button(host,Rect2(704,52,159,51),"动态地形    "+("开" if live_soil else "关"),_toggle_terrain)
	option.name="TerrainOption"
	ArtUI.style(option,false,live_soil,16)
	option.tooltip_text="动态地形支持松土、塌方与掩埋。也可在战前整备中切换。"
	ArtUI.button(host,Rect2(876,52,170,51),"地形试验场",_launch_range)
	ArtUI.button(host,Rect2(1061,52,153,51),"←   返回",_close_modes)
	for i in 2:
		var accent := ArtUI.OCEAN if i==0 else ArtUI.GOLD
		var b := ArtUI.button(host,Rect2(65+i*587,151,562,449),"",_choose_mode.bind("quick" if i==0 else "local"))
		b.clip_contents = true
		var rect := Rect2(1,1,560,446)
		var image := ArtUI.image(b,rect,ArtUI.field_preview("ice" if i==0 else "mesa"))
		ArtUI.fade(b,rect,[Color(ArtUI.INK,0.03),Color(ArtUI.INK,0.44),ArtUI.INK],[0,0.42,0.86],true)
		ArtUI.box(b,Rect2(1,1,560,3),accent)
		ArtUI.box(b,Rect2(29,25,138,37),Color(ArtUI.INK,0.84))
		ArtUI.label(b,Rect2(29,25,138,37),"01    /    SOLO" if i==0 else "02    /    LOCAL",20,accent,"italic",HORIZONTAL_ALIGNMENT_CENTER)
		var pilots := [_store().get_selected_pilot_id()] if i == 0 else ["lim_aegis","algebra"]
		for j in pilots.size():
			var driver := DriverDoll.new()
			ArtUI.place(b,driver,Rect2(317,23,218,218) if i==0 else Rect2(157+j*198,16,194,194))
			driver.setup(_reg().get_pilot(pilots[j]))
		ArtUI.label(b,Rect2(31,201,488,75),"单人实时战" if i==0 else "同机双人战",40,ArtUI.LIGHT,"serif")
		var desc := "自由移动，蓄力放炮。\n选择机师，带上技能与专武迎战电脑。" if i==0 else "一台设备，轮流操作。\n全员全弹种开放，双方打完一轮后变风。"
		ArtUI.label(b,Rect2(34,289,490,68),desc,19,ArtUI.LIGHT,"",HORIZONTAL_ALIGNMENT_LEFT,true)
		ArtUI.box(b,Rect2(34,369,495,1),Color(accent,.54))
		ArtUI.label(b,Rect2(34,379,490,55),"整备出击    →" if i==0 else "配置双方阵容    →",21,accent,"bold")
		b.mouse_entered.connect(func(): image.modulate = Color(1.21,1.17,1.14))
		b.mouse_exited.connect(func(): image.modulate = Color.WHITE)
	ArtUI.button(host,Rect2(65,626,562,54),"前往战役    /    主线与外传",_mode_tab.bind("campaign"))
	ArtUI.button(host,Rect2(652,626,562,54),"前往无尽    /    永夜远征",_mode_tab.bind("endless"))


	ArtUI.slide(host).finished.connect(func():
		if _mode_select == host:
			_shell_ui.hide()
	)

func _unhandled_key_input(event:InputEvent) -> void:
	if is_instance_valid(_mode_select) and event.pressed and event.keycode==KEY_ESCAPE:
		_close_modes()
		get_viewport().set_input_as_handled()

func _close_modes() -> void:
	if is_instance_valid(_mode_select):
		_mode_select.queue_free()
		_mode_select = null
		_shell_ui.show()

func _mode_tab(tab:String) -> void:
	_close_modes()
	switch_tab(tab)

func _choose_mode(mode:String) -> void:
	_close_modes()
	var cfg := _build_base_battle_config(mode)
	cfg.map_id = "workshop"
	cfg.enemy_pilot_id = "algebra" if cfg.player_pilot_id != "algebra" else "kugong"
	_open_loadout(cfg)

func _launch_story(id:String) -> void:
	if not _store().is_pilot_owned(id):
		return
	var cfg := _build_base_battle_config("story")
	var story:Dictionary = _reg().stories[id]
	cfg.stage_id = id
	cfg.player_pilot_id = id
	cfg.map_id = story.map
	cfg.enemy_pilot_id = story.foe
	cfg.story_title = story.title
	cfg.intro = story.intro
	cfg.outro = story.outro
	_open_loadout(cfg)

func _open_loadout(cfg:Dictionary) -> void:
	if is_instance_valid(loadout_view) or is_instance_valid(active_battle):
		return
	_shell_ui.hide()
	loadout_view = LoadoutView.new()
	add_child(loadout_view)
	loadout_view.confirmed.connect(func(done:Dictionary):
		loadout_view = null
		if done.mode == "workshop":
			_shell_ui.show()
			workshop_view.refresh()
		else:
			live_soil=bool(done.get("live_soil",live_soil))
			launch_battle(done)
	)
	loadout_view.cancelled.connect(func():
		loadout_view = null
		_shell_ui.show()
		if cfg.mode in ["quick","local"]:
			_launch_quick_battle()
	)
	loadout_view.open(cfg)


func _launch_campaign_stage(stage: Dictionary) -> void:
	var cfg := _build_base_battle_config("campaign")
	cfg["stage_id"] = str(stage["id"])
	cfg["map_id"] = str(stage.get("terrain", "workshop"))
	cfg["enemy_pilot_id"] = str(stage.get("enemy_id", "algebra"))
	_open_loadout(cfg)


func _launch_endless_wave(wave_cfg: Dictionary) -> void:
	var cfg := _build_base_battle_config("endless")
	for k in wave_cfg.keys():
		cfg[k] = wave_cfg[k]
	_open_loadout(cfg)


func _open_creator()->void:
	if is_instance_valid(creator) or is_instance_valid(active_battle): return
	_shell_ui.hide()
	creator=CreatorView.new()
	add_child(creator)
	creator.closed.connect(_close_creator)
	creator.sortie.connect(launch_battle)

func _close_creator()->void:
	if is_instance_valid(creator):
		creator.queue_free()
		creator=null
	_shell_ui.show()

func launch_battle(cfg: Dictionary) -> BattleController:
	if active_battle != null and is_instance_valid(active_battle):
		if is_instance_valid(active_battle._deck): active_battle._deck.restore_resolution()
		active_battle.queue_free()
	var scene := load("res://scenes/Battle.tscn") as PackedScene
	active_battle = scene.instantiate() as BattleController
	var options := cfg.duplicate(true)
	if not options.has("live_soil"):
		options.live_soil=live_soil
	active_battle.configure_battle(options)
	active_battle.battle_finished.connect(_on_battle_finished)
	_shell_ui.visible = false
	_battle_host.add_child(active_battle)
	return active_battle


func _on_battle_finished(result: Dictionary) -> void:
	if active_battle != null and is_instance_valid(active_battle):
		if is_instance_valid(active_battle._deck): active_battle._deck.restore_resolution()
		active_battle.queue_free()
		active_battle = null
	if result.get("community",false):
		if is_instance_valid(creator): creator.return_from_battle(result)
		else: _shell_ui.show()
		return
	_shell_ui.visible = true

	var mode := str(result.get("mode", "quick"))
	var won := bool(result.get("won", false))
	if mode == "story":
		if won:
			_store().record_story_victory(str(result.stage_id))
		switch_tab("hangar")
		hangar_view._open_detail(_reg().get_pilot(str(result.stage_id)))
	elif mode == "campaign":
		if won:
			_store().record_campaign_victory(str(result.get("stage_id", "")), int(result.get("stars",3)))
		switch_tab("campaign")
	elif mode == "endless":
		if won:
			_store().record_endless_wave_victory(int(result.get("remaining_hp", 80)),result)
		else:
			_store().record_endless_defeat()
			if result.get("retry","") in EndlessRules.DRIVES:
				_store().start_endless_run(result.retry)
		switch_tab("endless")
	else:
		switch_tab("home")
