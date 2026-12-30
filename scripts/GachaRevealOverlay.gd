class_name GachaRevealOverlay
extends Control


signal pull_again_requested(banner_id: String, count: int)
signal closed
const Flight = preload("res://scripts/RecruitSky.gd")
const Face = preload("res://scripts/RecruitFace.gd")
const Turn = preload("res://scripts/RecruitTurn.gd")
const Light = preload("res://scripts/RecruitLight.gd")
const CARD := Vector2(191.2,239.)
var _canvas: Flight
var _deck_panel: Control
var _title_lbl: Label
var _summary_lbl: Label
var _cards_grid: GridContainer
var _scroll: ScrollContainer
var _tip: Label
var _skip_btn: Button
var _flip_all_btn: Button
var _again1_btn: Button
var _again10_btn: Button
var _again100_btn: Button
var _close_btn: Button
var _current_pull: Dictionary = {}
var _card_buttons: Array[Dictionary] = []
var _in_meteor_phase := false
var _turn: Turn
var _banner := ""
var _glow: Control
var _clock := 0.
var _hidden_count := 0
var _remaining := 0

func _ready() -> void:
	hide()
	top_level = true
	position = Vector2.ZERO
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(_fit)
	mouse_filter = MOUSE_FILTER_STOP
	_build_ui()
	set_process(false)

func _fit() -> void:
	size = get_viewport_rect().size
	position = Vector2.ZERO

func _build_ui() -> void:
	_canvas = Flight.new()
	add_child(_canvas)
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_deck_panel = Control.new()
	add_child(_deck_panel)
	_deck_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ArtUI.fade(_deck_panel,Rect2(0,0,1280,101),[ArtUI.INK,Color(ArtUI.INK,0)],[.0,1.],true)
	_title_lbl = ArtUI.label(_deck_panel,Rect2(49,11,437,49),"",25,ArtUI.GOLD,"serif")
	_summary_lbl = ArtUI.label(_deck_panel,Rect2(424,14,810,44),"",15,ArtUI.LIGHT,"bold",HORIZONTAL_ALIGNMENT_RIGHT)
	ArtUI.box(_deck_panel,Rect2(46,64,1187,1),Color(ArtUI.GOLD,.54))
	_scroll = ScrollContainer.new()
	ArtUI.place(_deck_panel,_scroll,Rect2(44,78,1190,514))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = MOUSE_FILTER_STOP
	_scroll.follow_focus = true
	var stack := CenterContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(stack)
	_cards_grid = GridContainer.new()
	_cards_grid.columns = 5
	_cards_grid.add_theme_constant_override("h_separation",34)
	_cards_grid.add_theme_constant_override("v_separation",21)
	stack.add_child(_cards_grid)
	_glow = Control.new()
	ArtUI.place(_deck_panel,_glow,_scroll.get_rect())
	_glow.clip_contents = true
	_glow.material = Light.additive()
	_glow.draw.connect(_illuminate)
	_tip = ArtUI.label(_deck_panel,Rect2(45,590,1190,48),"",16,ArtUI.LIGHT,"bold",HORIZONTAL_ALIGNMENT_CENTER)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation",13)
	ArtUI.place(_deck_panel,actions,Rect2(29,642,1222,53))
	_flip_all_btn = _action(actions,"全部翻开",157,flip_all_cards,true)
	_again1_btn = _action(actions,"再来单抽  /  160",168,_again.bind(1))
	_again10_btn = _action(actions,"再来十连  /  1600",189,_again.bind(10))
	_again100_btn = _action(actions,"再来百连  /  16000",198,_again.bind(100))
	_close_btn = _action(actions,"收下",145,_collect,true)
	_skip_btn = ArtUI.button(self,Rect2(1101,28,143,47),"跳过演出  ›",finish_meteor_phase,false,16)
	_skip_btn.mouse_filter=Control.MOUSE_FILTER_STOP

func _action(host:Control, title:String, w:float, action:Callable, gold:=false) -> Button:
	var btn:=Button.new()
	btn.text=title
	btn.custom_minimum_size=Vector2(w,50)
	ArtUI.style(btn,gold,false,16)
	host.add_child(btn)
	btn.pressed.connect(action)
	return btn

func _active() -> bool:
	return visible and not _in_meteor_phase and not is_instance_valid(_turn)

func _again(count:int) -> void:
	if not _active() or _banner=="portrait_skin":return
	pull_again_requested.emit(_banner,count)

func _collect() -> void:
	if not _active():return
	hide()
	set_process(false)
	closed.emit()

func _process(delta:float) -> void:
	if not is_visible_in_tree():return
	if _in_meteor_phase:
		if _canvas.elapsed >= _canvas.duration:finish_meteor_phase()
		return
	_clock+=delta
	if not is_instance_valid(_turn):
		_glow.queue_redraw()

func show_pull(pull_result: Dictionary, start_in_meteor: bool = true) -> void:
	if is_instance_valid(_turn):
		_turn.queue_free()
		_turn = null
	_current_pull = pull_result
	_banner = str(pull_result.get("banner_id","standard"))
	var results: Array = pull_result.get("results", [])
	var count := int(pull_result.get("count",results.size()))
	var histogram := {"limited":0,"legendary":0,"epic":0,"rare":0,"common":0}
	var upgrades := 0
	var fragments := 0
	var highlights: Array[Dictionary] = []
	for item in results:
		var tier := str(item.get("tier","common"))
		histogram[tier] = int(histogram.get(tier,0))+1
		if item.get("rank_up",false): upgrades+=1
		fragments+=int(item.get("fragments",0))


		if count!=100 or tier in ["limited","legendary","epic"]:
			highlights.append(item)
	_hidden_count = results.size()-highlights.size()
	_remaining = highlights.size()
	var title := "单抽" if count==1 else ("十连招募" if count==10 else "百连招募   /   高光精选")
	if _banner=="portrait_skin": title="机师皮肤"
	_title_lbl.text=title
	_summary_lbl.text="限定 %d   ·   传说 %d   ·   史诗 %d   ·   稀有 %d   ·   普通 %d       /       命座 +%d    星辉 +%d" % [
		histogram.limited,histogram.legendary,histogram.epic,histogram.rare,histogram.common,upgrades,fragments]
	_populate_cards(highlights)
	_scroll.scroll_vertical=0
	for b in [_again1_btn,_again10_btn,_again100_btn]: b.visible=_banner!="portrait_skin"
	_close_btn.text="查看皮肤" if _banner=="portrait_skin" else "收下"
	_in_meteor_phase = start_in_meteor
	_deck_panel.hide()
	_skip_btn.visible=start_in_meteor
	show()
	_fit()
	set_process(true)
	if start_in_meteor:
		_canvas.start_meteor_show(histogram,count)
	else:
		finish_meteor_phase()

func finish_meteor_phase() -> void:
	if not visible or _deck_panel.visible:return
	_canvas.stop()
	_clock=0.
	_in_meteor_phase=false
	_deck_panel.show()
	_skip_btn.hide()
	_scroll.scroll_vertical=0
	_update_progress()
	for i in _card_buttons.size():
		var card: Control = _card_buttons[i].card
		card.modulate.a=0.
		var anim := card.create_tween()
		anim.tween_property(card,"modulate:a",1.,.14).set_delay(.024*mini(i,9))

func _populate_cards(items:Array[Dictionary]) -> void:
	ArtUI.clear(_cards_grid)
	_card_buttons.clear()
	_cards_grid.columns=clampi(items.size(),1,5)
	for item in items:
		var card := Button.new()
		card.flat=true
		card.focus_mode = Control.FOCUS_ALL
		card.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		card.custom_minimum_size = Vector2(380,475) if items.size()==1 else CARD
		card.accessibility_name = "翻开第 %d 张卡" % (_card_buttons.size()+1)
		_cards_grid.add_child(card)
		var back:=Face.new()
		card.add_child(back)
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		back.setup(item,_banner,false)
		var entry:={"card":card,"back":back,"item":item,"flipped":false,"front":null}
		_card_buttons.append(entry)
		card.pressed.connect(_flip_entry.bind(entry))

func _update_progress() -> void:
	var total := _card_buttons.size()
	_flip_all_btn.visible=total>1 and _remaining>0
	var note := "点击卡背翻开    ·    %d / %d" % [total-_remaining,total] if _remaining else "已翻开全部 %d 张卡" % total
	if total>10 and _remaining:note+="    ·    向下滑动查看更多"
	if _hidden_count: note+="    /    其余 %d 抽已到账" % _hidden_count
	if total==0:note="本次没有史诗及以上卡牌，全部奖励已到账"
	_tip.text=note
	_close_btn.disabled=_banner=="portrait_skin" and _remaining>0

func _flip_entry(entry:Dictionary) -> void:
	if not _active() or entry.flipped:return
	var card:Button=entry.card
	var start:=card.get_global_rect()
	start.position-=global_position
	_turn=Turn.new()
	add_child(_turn)
	_turn.begin(entry.item,_banner,start)
	card.modulate.a=0.
	_turn.completed.connect(_finish_one.bind(entry),CONNECT_ONE_SHOT)

func _finish_one(entry:Dictionary) -> void:
	_turn=null
	if not is_instance_valid(entry.card):return
	_reveal(entry)
	_update_progress()
	if _banner=="portrait_skin":_collect()

func _reveal(entry:Dictionary) -> void:
	if entry.flipped: return
	var card:Button=entry.card
	entry.flipped=true
	_remaining-=1
	entry.back.hide()
	card.disabled=true
	card.mouse_default_cursor_shape=Control.CURSOR_ARROW
	card.modulate.a=1.
	var front:=Face.new()
	card.add_child(front)
	front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	front.setup(entry.item,_banner,true)
	card.accessibility_name=entry.item.get("name","")
	entry.front=front

func flip_all_cards() -> void:
	if not _active() or _remaining==0 or _banner=="portrait_skin":return


	var index:=0
	for entry in _card_buttons:
		if entry.flipped:continue
		_reveal(entry)
		var front:Control=entry.front
		front.pivot_offset=entry.card.size*.5
		front.scale.x=.055
		front.modulate.a=.13
		var tween:=front.create_tween().set_parallel()
		var delay:=.016*(index%10)
		tween.tween_property(front,"scale:x",1.,.186).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(delay)
		tween.tween_property(front,"modulate:a",1.,.115).set_delay(delay)
		index+=1
	var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
	if audio:audio.play_sfx("gold_flip",-11.)
	_update_progress()

func _illuminate() -> void:
	for i in _card_buttons.size():
		var entry:=_card_buttons[i]
		if entry.flipped or not entry.card.visible: continue
		var box:Rect2=entry.card.get_global_rect()
		box.position-=_glow.global_position
		if box.end.y<0. or box.position.y>_glow.size.y:continue
		var edge := Face.foil_color(entry.item.tier)
		var rare: bool = entry.item.tier in ["limited","legendary"]
		var hot: bool = entry.card.is_hovered() or entry.card.has_focus()
		var t:=_clock+float(i)*.37
		var focus := .37 if hot else 0.
		var amt: float = (1. if rare else .48)*(.40+.14*sin(t*3.7)+focus)*entry.card.modulate.a
		for side in [-1,1]:
			var v := Vector2(0,box.size.y*.48)
			var pt := box.get_center()+Vector2(side*box.size.x*.50,0)
			Light.glow(_glow,pt,29.,Color(edge,.65*amt),5.2)
			_glow.draw_line(pt-v,pt+v,Color(edge,amt),4.,true)
		_glow.draw_rect(box.grow(2.),Color(edge,amt*1.2),false,2.,true)
		if not hot and not rare:continue
		var x := fposmod(t*.37,1.)
		var p := box.position+Vector2(x*box.size.x,3.)
		Light.glow(_glow,p,53.,Color(edge,amt))
		Light.glint(_glow,p,15.*sin(PI*x),Color(1.,1.,1.,amt+.29),.14)
