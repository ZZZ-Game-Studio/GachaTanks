class_name GachaView
extends Control


const EXCHANGE_WEAPONS:=["ex_algebra", "ex_chaos", "ex_change"]
var active_banner_id: String = "up_kugong"
var _banner_btns: Dictionary = {}
var _hero_portrait: TextureRect
var _path_button:Button
var _hero_cos_preview: CosmeticCardPreview
var _hero_title: Label
var _spotlight: Label
var _hero_sub: Label
var _pity_lbl: Label
var _toast_lbl: Label
var _b1_btn: Button
var _b10_btn: Button
var _b100_btn: Button
var _topup_btn: Button
var _topup_progress: Label
var _shop_title_lbl: Label
var _checkin_btn: Button
var _milestones_box: HBoxContainer
var _exchange_box: HBoxContainer

var reveal_overlay: GachaRevealOverlay
var captcha_overlay: CaptchaOverlay


func _reg() -> GameDataRegistry:
	return get_node("/root/DataRegistry") as GameDataRegistry


func _store() -> GameProfileStore:
	return get_node("/root/ProfileStore") as GameProfileStore


func _ready() -> void:
	_store().profile_changed.connect(_refresh_visible)
	if visible: refresh()


func _refresh_visible() -> void:
	if is_visible_in_tree(): refresh()


func _build_ui() -> void:
	ArtUI.backdrop(self,"ice",.68)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)


	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 6)
	vbox.add_child(b_row)
	for b in GachaEngine.BANNERS:
		var bid := str(b["id"])
		var btn := Button.new()
		btn.text = str(b["badge"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 36)
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(func() -> void:
			active_banner_id = bid
			refresh()
		)
		b_row.add_child(btn)
		_banner_btns[bid] = btn
	var skins := Button.new()
	skins.text = "动态皮肤池"
	skins.custom_minimum_size = Vector2(128, 36)
	ArtUI.style(skins, true, false, 15)
	skins.pressed.connect(func(): SkinGallery.open(self))
	b_row.add_child(skins)


	var hero := PanelContainer.new()
	hero.custom_minimum_size = Vector2(0, 260)
	hero.add_theme_stylebox_override("panel", UIStyle.panel(ArtUI.PANEL, ArtUI.LINE, 2, 0, 0, 1))
	vbox.add_child(hero)

	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 18)
	hero.add_child(hh)

	_hero_portrait = TextureRect.new()
	_hero_portrait.custom_minimum_size = Vector2(457, 246)
	_hero_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hh.add_child(_hero_portrait)
	_path_button=ArtUI.button(_hero_portrait,Rect2(127,199,203,47),"自选双 UP 与定轨",func(): WeaponPath.open(self),true,16)
	_path_button.visible=false

	_hero_cos_preview = CosmeticCardPreview.new()
	_hero_cos_preview.select(true)
	_hero_cos_preview.custom_minimum_size = Vector2(457, 246)
	_hero_cos_preview.visible = false
	hh.add_child(_hero_cos_preview)

	var info_pad:=MarginContainer.new()
	info_pad.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	info_pad.add_theme_constant_override("margin_right",19)
	info_pad.add_theme_constant_override("margin_top",11)
	hh.add_child(info_pad)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 7)
	info_pad.add_child(hv)
	_spotlight=Label.new()
	_spotlight.add_theme_font_override("font",ArtUI.font("latin"))
	_spotlight.add_theme_font_size_override("font_size",17)
	_spotlight.add_theme_color_override("font_color",ArtUI.OCEAN)
	hv.add_child(_spotlight)

	_hero_title = Label.new()
	_hero_title.add_theme_font_size_override("font_size", 28)
	_hero_title.add_theme_font_override("font",ArtUI.font("serif"))
	_hero_title.add_theme_color_override("font_color", UIStyle.TEXT_GOLD)
	hv.add_child(_hero_title)

	_hero_sub = Label.new()
	_hero_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_sub.add_theme_font_size_override("font_size", 13)
	_hero_sub.add_theme_color_override("font_color", Color("#cbd5e1"))
	hv.add_child(_hero_sub)

	_pity_lbl = Label.new()
	_pity_lbl.add_theme_font_size_override("font_size", 13)
	_pity_lbl.add_theme_color_override("font_color", Color("#7dd3fc"))
	hv.add_child(_pity_lbl)

	var pull_row := HBoxContainer.new()
	pull_row.add_theme_constant_override("separation", 10)
	hv.add_child(pull_row)

	_b1_btn = Button.new()
	var b1 := _b1_btn
	b1.text = "单抽 (160)"
	b1.custom_minimum_size = Vector2(110, 47)
	UIStyle.style_button(b1, Color("#1e3a5f"), Color("#38bdf8"))
	b1.pressed.connect(func() -> void: do_pull(active_banner_id, 1))
	pull_row.add_child(b1)

	_b10_btn = Button.new()
	var b10 := _b10_btn
	b10.text = "十抽 (1600)"
	b10.custom_minimum_size = Vector2(124, 47)
	UIStyle.style_button(b10, Color("#b45309"), Color("#fde047"))
	b10.pressed.connect(func() -> void: do_pull(active_banner_id, 10))
	pull_row.add_child(b10)

	_b100_btn = Button.new()
	var b100 := _b100_btn
	b100.text = "◆ 百连流光雨 (16000)"
	b100.custom_minimum_size = Vector2(175, 47)
	UIStyle.style_button(b100, Color("#9d174d"), Color("#f472b6"))
	b100.pressed.connect(func() -> void: do_pull(active_banner_id, 100))
	pull_row.add_child(b100)

	_topup_btn = Button.new()
	var topup_btn := _topup_btn
	topup_btn.text = "免费充值 6480    /    ¥0"
	topup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topup_btn.custom_minimum_size = Vector2(210, 46)
	UIStyle.style_button(topup_btn, Color("#15803d"), Color("#4ade80"))
	topup_btn.pressed.connect(func() -> void: captcha_overlay.open_captcha())
	pull_row.add_child(topup_btn)
	for btn in [b1,b10,b100,topup_btn]:
		ArtUI.style(btn,btn==b10,false,14 if btn!=topup_btn else 13)
		btn.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.tooltip_text=btn.text
	_pity_lbl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_pity_lbl.custom_minimum_size.y=29
	_pity_lbl.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	_topup_progress = Label.new()
	_topup_progress.add_theme_font_size_override("font_size", 14)
	_topup_progress.add_theme_color_override("font_color",ArtUI.OCEAN)
	_topup_progress.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hv.add_child(_topup_progress)

	_toast_lbl = Label.new()
	_toast_lbl.add_theme_font_size_override("font_size", 12)
	_toast_lbl.add_theme_color_override("font_color", Color("#fbbf24"))
	hv.add_child(_toast_lbl)


	var ms_panel := PanelContainer.new()
	ms_panel.add_theme_stylebox_override("panel", UIStyle.panel(UIStyle.BG_PANEL, UIStyle.BORDER_SUBTLE, 10, 12, 8))
	vbox.add_child(ms_panel)

	var ms_h := HBoxContainer.new()
	ms_h.add_theme_constant_override("separation", 10)
	ms_panel.add_child(ms_h)

	_checkin_btn = Button.new()
	_checkin_btn.text = "每日签到"
	_checkin_btn.custom_minimum_size = Vector2(130, 46)
	UIStyle.style_button(_checkin_btn, Color("#0f766e"), Color("#2dd4bf"))
	_checkin_btn.pressed.connect(func() -> void:
		var r := GachaEngine.daily_checkin(_store())
		_toast_lbl.text = "签到成功！+%d 券 +%d 星辉" % [int(r.get("credits", 0)), int(r.get("fragments", 0))] if bool(r["ok"]) else str(r.get("error", ""))
		refresh()
	)
	ms_h.add_child(_checkin_btn)

	_milestones_box = HBoxContainer.new()
	_milestones_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_milestones_box.add_theme_constant_override("separation", 8)
	ms_h.add_child(_milestones_box)


	var ex_panel := PanelContainer.new()
	ex_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ex_panel.add_theme_stylebox_override("panel", UIStyle.panel(UIStyle.BG_PANEL, UIStyle.BORDER_SUBTLE, 10, 12, 8))
	vbox.add_child(ex_panel)

	var ex_v := VBoxContainer.new()
	ex_v.add_theme_constant_override("separation", 6)
	ex_panel.add_child(ex_v)

	_shop_title_lbl = Label.new()
	var ex_lbl := _shop_title_lbl
	ex_lbl.text = "◆ 星辉直兑商店（神铸专武 & 霓虹外观）"
	ex_lbl.add_theme_font_size_override("font_size", 14)
	ex_lbl.add_theme_color_override("font_color", ArtUI.GOLD)
	ex_v.add_child(ex_lbl)

	_exchange_box = HBoxContainer.new()
	_exchange_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_exchange_box.add_theme_constant_override("separation", 10)
	ex_v.add_child(_exchange_box)

	prime_reveal()
	prime_captcha()
	move_child(reveal_overlay,-1)
	move_child(captcha_overlay,-1)

func prime_reveal()->void:
	if reveal_overlay: return
	reveal_overlay = GachaRevealOverlay.new()
	reveal_overlay.pull_again_requested.connect(func(bid: String, cnt: int) -> void: do_pull(bid, cnt))
	add_child(reveal_overlay)

func prime_captcha()->void:
	if captcha_overlay: return
	captcha_overlay = CaptchaOverlay.new()
	captcha_overlay.topup_succeeded.connect(func(amt: int) -> void:
		_toast_lbl.text = "免费充值成功！+%d 招募券已到账！" % amt
		refresh()
	)
	add_child(captcha_overlay)


func do_pull(banner_id: String, count: int) -> Dictionary:
	var res := GachaEngine.pull_banner(_store(), _reg(), banner_id, count)
	if not bool(res["ok"]):
		_toast_lbl.text = str(res.get("error", "招募失败"))
		reveal_overlay.hide()
		return res
	_toast_lbl.text = ""
	var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
	if audio != null: audio.play_sfx("meteor")
	reveal_overlay.show_pull(res, true)
	refresh()
	return res


func _tr(key: String, fb: String = "") -> String:
	var i18n := get_node_or_null("/root/I18n") as GameI18n
	return i18n.t(key, fb) if i18n != null else fb


func refresh() -> void:
	if _hero_title == null: _build_ui()
	for b_item in GachaEngine.BANNERS:
		var bid_k := str(b_item["id"])
		if _banner_btns.has(bid_k):
			(_banner_btns[bid_k] as Button).text = _tr("banner_" + bid_k, str(b_item["badge"])).strip_edges()
	if _b1_btn != null: _b1_btn.text = _tr("gacha_pull_1", "单抽 (160)")
	if _b10_btn != null: _b10_btn.text = _tr("gacha_pull_10", "十抽 (1600)")
	if _b100_btn != null: _b100_btn.text = _tr("gacha_pull_100", "◆ 百连流光雨 (16000)")
	if _shop_title_lbl != null: _shop_title_lbl.text = _tr("gacha_starlight_shop", "◆ 星辉直兑商店")
	var reg := _reg()
	var st := _store()
	var g := st.get_gacha_state()
	var status := st.topup_status()
	_topup_btn.text = "免费充值 6480    /    ¥0" if status.unlocked else "免费充值 6480    /    试玩"
	_topup_btn.tooltip_text = "通过验证领取 6480 张招募券" if status.unlocked else "战役全部通关且无尽通过第 15 波后发券，当前可试玩。"
	ArtUI.style(_topup_btn,false,true,15)
	_topup_progress.text = "免费充值已解锁    ·    累计 %d 次    /    %d 券" % [g.topup_count, g.topup_total] if status.unlocked else ("充值解锁    /    " + status.progress + "    ·    试玩不发券")
	var b := GachaEngine.get_banner(active_banner_id)
	var bkind := str(b["kind"])
	_path_button.visible = bkind=="weapon"
	_spotlight.text={"limited":"LIMITED     /     RATE UP","weapon":"ARMORY     /     SIGNATURE","cosmetic":"CUSTOM     /     GARAGE","standard":"STANDARD     /     PILOTS"}.get(bkind,"PILOTS")
	_hero_portrait.modulate.a=.58
	_hero_portrait.create_tween().tween_property(_hero_portrait,"modulate:a",1.,.2)

	for bid in _banner_btns.keys():
		var btn: Button = _banner_btns[bid]
		var on: bool = (bid == active_banner_id)
		var acc := Color.from_string(str(GachaEngine.get_banner(bid).get("accent", "#38bdf8")), Color("#38bdf8"))
		ArtUI.style(btn,false,on,14)
		if on:
			btn.add_theme_color_override("font_color",acc.lightened(.65))

	var i18n := get_node_or_null("/root/I18n") as GameI18n
	var lang := i18n.current_lang if i18n != null else "zh"
	if lang == "en":
		_hero_title.text = "%s · Featured Banner" % _tr("banner_" + active_banner_id, str(b["badge"]))
		_hero_sub.text = "5★ Soft Pity 74 / Hard Pity 90 · 50/50 Featured Guarantee · HD Portraits"
	elif lang == "ja":
		_hero_title.text = "%s · ピックアップ" % _tr("banner_" + active_banner_id, str(b["badge"]))
		_hero_sub.text = "5★ 74連軟天井 / 90連確定 · すり抜け次回PU確定 · HD立ち絵"
	else:
		_hero_title.text = str(b["name"])
		_hero_sub.text = str(b["subtitle"])

	if bkind == "cosmetic":
		_hero_portrait.visible = false
		_hero_cos_preview.visible = true
		_hero_cos_preview.setup(reg.get_cosmetic("skin_cyber"))
		_pity_lbl.text = "外观保底：%d / 10（10 抽必出史诗及以上）   |   累计总抽数：%d" % [int(g.get("cosmetic_pity", 0)), int(g.get("total_pulls", 0))]
	elif bkind == "weapon":
		_hero_portrait.visible = true
		_hero_cos_preview.visible = false
		var focused := str(g.get("weapon_target",""))
		var target_w := reg.get_weapon(focused if not focused.is_empty() else g.weapon_up_ids[0])
		_hero_sub.text="五星 UP    %s   /   %s     ·     合计占五星的 75%%" % [reg.get_weapon(g.weapon_up_ids[0]).pilot_name,reg.get_weapon(g.weapon_up_ids[1]).pilot_name]
		_hero_portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_hero_portrait.texture = reg.load_texture(str(target_w.get("icon", "")))
		_pity_lbl.text = "5★  %d / 80     ·     4★  %d / 10     ·     命定  %d / 1     ·     %s" % [
			int(g.get("weapon_pity5", 0)), int(g.get("weapon_pity4", 0)), int(g.get("weapon_fate_points", 0)), "未定轨" if focused.is_empty() else "定轨  "+str(target_w.name)
		]
	else:
		_hero_portrait.visible = true
		_hero_cos_preview.visible = false
		var lid := str(b.get("limited_id", "std_star"))
		var p := reg.get_pilot(lid)
		_hero_portrait.texture = ArtUI.hero(p.id)
		_hero_portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		if bkind == "limited":
			_spotlight.text += "       /       命座 %d / 6" % st.constellation_rank(lid) if st.is_pilot_owned(lid) else "       /       未招募"
		var gu := bool(g.get("guarantee_up", false))
		if lang == "en":
			_pity_lbl.text = "5★ Pity: %d / 90 (Soft 74) · 4★ Pity: %d / 10 · Guarantee: %s" % [int(g.get("pity5", 0)), int(g.get("pity4", 0)), "Active (Next 5★ UP)" if gu else "50/50"]
		elif lang == "ja":
			_pity_lbl.text = "5★ 天井: %d / 90 (74軟天井) · 4★ 天井: %d / 10 · 確定: %s" % [int(g.get("pity5", 0)), int(g.get("pity4", 0)), "次回PU確定" if gu else "50/50"]
		else:
			_pity_lbl.text = "5★ 保底：%d / 90（74 软保底） · 4★ 保底：%d / 10 · 大保底状态：%s" % [int(g.get("pity5", 0)), int(g.get("pity4", 0)), "已触发（下次 5★ 必出当期 UP）" if gu else "50/50 概率"]
		if bkind == "standard":
			_pity_lbl.text = "常驻保底    /    5★  %d / 90    ·    高阶  %d / 10    ·    与限定池分开累计" % [int(g.get("standard_pity5", 0)),int(g.get("standard_pity4", 0))]

	if _checkin_btn != null:
		_checkin_btn.disabled = str(g.get("last_checkin","")) == Time.get_date_string_from_system()
		_checkin_btn.text = "今日已签到" if _checkin_btn.disabled else _tr("gacha_checkin", "每日签到")

	ArtUI.clear(_milestones_box)
	for m in GachaEngine.get_milestone_progress(st):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 11)
		var state_txt := ("Claimed" if lang == "en" else ("受取済" if lang == "ja" else "已领")) if bool(m["claimed"]) else (("Claim!" if lang == "en" else ("受取可!" if lang == "ja" else "可领取!")) if bool(m["can_claim"]) else "%d/%d" % [int(m["current"]), int(m["target"])])
		var m_label := str(m["id"]).capitalize() if lang == "en" else ArtUI.short_name(reg.get_pilot(m.pilot_id))
		btn.icon=ArtUI.avatar(m.pilot_id)
		btn.add_theme_constant_override("icon_max_width",39)
		btn.custom_minimum_size.y=52
		btn.tooltip_text=m.name+"   /   "+m.desc
		btn.add_theme_color_override("icon_disabled_color",Color(.85,.85,.85))
		btn.text = "%s\n[%s]" % [m_label, state_txt]
		btn.disabled = not bool(m["can_claim"])
		UIStyle.style_button(btn, Color("#15803d") if bool(m["can_claim"]) else Color("#0f172a"), UIStyle.TEXT_GOLD if bool(m["can_claim"]) else UIStyle.BORDER_SUBTLE)
		var mid := str(m["id"])
		btn.pressed.connect(func() -> void:
			var r := GachaEngine.claim_milestone(_store(), mid)
			_toast_lbl.text = "已领取里程碑限定机师！" if bool(r["ok"]) else str(r.get("error", ""))
			refresh()
		)
		_milestones_box.add_child(btn)


	ArtUI.clear(_exchange_box)
	for wid in EXCHANGE_WEAPONS:
		var w := reg.get_weapon(wid)
		if w.is_empty():
			continue
		var owned := st.owned_exclusive_weapons().has(wid)
		var cost := int(GachaEngine.WEAPON_FRAGMENT_COSTS.get(str(w.get("tier", "legendary")), 400))
		var w_title := str(w["id"]) if lang == "en" else str(w["name"])
		var w_sub := ("Divine Weapon · %d SL" % cost) if lang == "en" else (("神鋳武器 · %d" % cost) if lang == "ja" else ("神铸专武 · %d 星辉" % cost))
		var card := _make_exchange_card(w_title, w_sub, owned, reg.load_texture(str(w.get("icon", ""))), null, func() -> void:
			var r := GachaEngine.redeem_weapon(_store(), _reg(), wid)
			_toast_lbl.text = "直兑成功，可在整备中装配。" if bool(r["ok"]) else str(r.get("error", ""))
			refresh()
		)
		_exchange_box.add_child(card)
	for cid in ["skin_sakura", "imp_lava", "imp_frost"]:
		var cos_item := reg.get_cosmetic(cid)
		if cos_item.is_empty():
			continue
		var owned := st.owned_cosmetics().has(cid)
		var cost := int(GachaEngine.COSMETIC_FRAGMENT_COSTS.get(str(cos_item.get("tier", "epic")), 160))
		var prev := CosmeticCardPreview.new()
		prev.custom_minimum_size = Vector2(86, 86)
		prev.setup(cos_item)
		var c_title := str(cos_item["id"]) if lang == "en" else str(cos_item["name"])
		var c_sub := ("Cosmetic · %d SL" % cost) if lang == "en" else (("外観 · %d" % cost) if lang == "ja" else ("外观 · %d 星辉" % cost))
		var card := _make_exchange_card(c_title, c_sub, owned, null, prev, func() -> void:
			var r := GachaEngine.redeem_cosmetic(_store(), _reg(), cid)
			_toast_lbl.text = "外观直兑成功！" if bool(r["ok"]) else str(r.get("error", ""))
			refresh()
		)
		_exchange_box.add_child(card)


func _make_exchange_card(title: String, sub: String, owned: bool, icon_tex: Texture2D, custom_prev: Control, cb: Callable) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UIStyle.panel(Color("#0c1426"), Color("#22c55e") if owned else UIStyle.BORDER_SUBTLE, 8, 8, 6))

	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",2)
	stack.alignment=BoxContainer.ALIGNMENT_CENTER
	p.add_child(stack)
	var pad:=CenterContainer.new()
	pad.size_flags_vertical=Control.SIZE_EXPAND_FILL
	stack.add_child(pad)
	if custom_prev!=null:
		pad.add_child(custom_prev)
	else:
		var tex:=TextureRect.new()
		tex.custom_minimum_size=Vector2(91,91)
		tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.texture=icon_tex
		pad.add_child(tex)
	for value in [title,sub]:
		var lbl:=Label.new()
		lbl.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		lbl.text=value
		lbl.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.add_theme_font_size_override("font_size",14 if value==title else 12)
		lbl.add_theme_color_override("font_color",ArtUI.LIGHT if value==title else ArtUI.OCEAN)
		stack.add_child(lbl)
	var btn:=Button.new()
	btn.text=_tr("gacha_owned","已拥有") if owned else _tr("gacha_redeem","直兑")
	btn.disabled=owned
	btn.custom_minimum_size.y=28
	ArtUI.style(btn,false,true,13)
	btn.pressed.connect(cb)
	stack.add_child(btn)
	return p
