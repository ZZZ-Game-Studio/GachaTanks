class_name CampaignView
extends Control


signal story_requested
signal launch_stage_requested(stage_data: Dictionary)

var _grid: GridContainer
var _summary_lbl: Label


func _reg() -> GameDataRegistry:
	return get_node("/root/DataRegistry") as GameDataRegistry


func _store() -> GameProfileStore:
	return get_node("/root/ProfileStore") as GameProfileStore


func _ready() -> void:
	if visible: refresh()


func _build_ui() -> void:
	ArtUI.backdrop(self,"workshop",.78)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	var title := Label.new()
	title.text = "主线战役    /    今晚加开一班"
	title.add_theme_font_override("font",ArtUI.font("bold"))
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UIStyle.TEXT_GOLD)
	top.add_child(title)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var story := Button.new()
	story.text = "机师外传   →"
	story.custom_minimum_size = Vector2(162,40)
	ArtUI.style(story,false,true,16)
	story.pressed.connect(story_requested.emit)
	top.add_child(story)
	top.add_theme_constant_override("separation",22)

	_summary_lbl = Label.new()
	_summary_lbl.add_theme_font_size_override("font_size", 14)
	_summary_lbl.add_theme_color_override("font_color", Color("#7dd3fc"))
	top.add_child(_summary_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(_grid)


func refresh() -> void:
	if _grid == null: _build_ui()
	var reg := _reg()
	var st := _store()
	var cleared := st.get_campaign_cleared()
	_summary_lbl.text = "已通关：%d / %d 关" % [cleared.size(), reg.campaign_stages.size()]

	ArtUI.clear(_grid)

	for i in range(reg.campaign_stages.size()):
		var stage: Dictionary = reg.campaign_stages[i]
		var sid := str(stage["id"])
		var unlocked := st.is_campaign_stage_unlocked(i)
		var stars := int(cleared.get(sid, 0))
		var enemy := reg.get_pilot(str(stage.get("enemy_id", "algebra")))
		var map_info := reg.get_map(str(stage.get("terrain", "workshop")))


		var card:=Button.new()
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		card.custom_minimum_size=Vector2(374,184)
		card.clip_contents=true
		card.focus_mode=Control.FOCUS_NONE
		card.disabled=not unlocked
		card.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
		card.tooltip_text=stage.description+"\n"+stage.tip
		if stars: card.tooltip_text+="\n"+stage.outro
		card.pressed.connect(launch_stage_requested.emit.bind(stage.duplicate(true)))
		_grid.add_child(card)
		var scene:=ArtUI.image(card,Rect2(0,0,400,184),ArtUI.field_preview(stage.terrain))
		scene.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		if not unlocked:
			scene.modulate=Color(.65,.69,.73)
		var f:=ArtUI.fade(card,Rect2(0,0,401,184),[Color(ArtUI.INK,.12),Color(ArtUI.INK,.43),Color(ArtUI.INK,.97)],[0,.45,1],true)
		f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		ArtUI.box(card,Rect2(13,13,128,27),Color(ArtUI.INK,.89))
		ArtUI.label(card,Rect2(22,14,122,25),map_info.name+"   /   +%d" % int(stage.reward),13,ArtUI.LIGHT,"bold")
		ArtUI.label(card,Rect2(154,13,161,26),"五港赛   /   "+str(stage.zone),14,ArtUI.LIGHT,"bold",HORIZONTAL_ALIGNMENT_RIGHT)
		ArtUI.box(card,Rect2(331,12,49,49),ArtUI.GOLD if unlocked else ArtUI.LINE)
		ArtUI.image(card,Rect2(332,13,47,47),ArtUI.avatar(enemy.id))
		ArtUI.label(card,Rect2(16,69,65,67),"%02d"%[i+1],49,ArtUI.GOLD if unlocked else ArtUI.DIM,"italic")
		ArtUI.label(card,Rect2(84,90,280,37),stage.name,21,ArtUI.LIGHT,"bold")
		ArtUI.label(card,Rect2(17,123,358,25),stage.description,15,ArtUI.LIGHT)
		ArtUI.label(card,Rect2(17,151,228,23),"对手    /    "+enemy.name,13,ArtUI.LIGHT)
		var status:="★".repeat(stars)+"  出击  →" if unlocked else "通关上一关解锁"
		ArtUI.label(card,Rect2(239,148,139,27),status,14,ArtUI.GOLD if unlocked else ArtUI.DIM,"bold",HORIZONTAL_ALIGNMENT_RIGHT)
		if unlocked:
			var line:=ArtUI.box(card,Rect2(0,181,400,3),ArtUI.GOLD)
			card.mouse_entered.connect(func():line.color=Color.WHITE; scene.modulate=Color(1.17,1.17,1.17))
			card.mouse_exited.connect(func():line.color=ArtUI.GOLD; scene.modulate=Color.WHITE)
