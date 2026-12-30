class_name HangarView
extends Control


signal pilot_selected(pilot_id: String)
signal story_requested(id: String)

var _filter_faction: String = "ALL"
var _filter_tier: String = "ALL"
var _filter_owned_only: bool = false
var _filter_skin_only: bool = false
var _search_text: String = ""
var _sort_mode: String = "rarity"

var _count_lbl: Label
var _search_edit: LineEdit
var _sort_opt: OptionButton
var _faction_box: HBoxContainer
var _tier_box: HBoxContainer
var _owned_btn: Button
var _skin_btn: Button
const CARD_ROW := 251
const COLS := 5
var _grid: GridContainer
var _scroll:ScrollContainer
var _drawn:Dictionary={}
var _active_id:=""
var _first_row:=-1
var _card_fade:Texture2D
var _card_faces:Dictionary={}
var _warm_queue:Array[Dictionary]=[]
var _ahead:=0
var _until:=0
var _detail_overlay: PanelContainer
var _detail_select_btn: Button
var _detail_pilot_id: String = ""
var _garage_note:Control

var filtered_pilots: Array[Dictionary] = []


func _reg() -> GameDataRegistry:
	return get_node("/root/DataRegistry") as GameDataRegistry


func _store() -> GameProfileStore:
	return get_node("/root/ProfileStore") as GameProfileStore


func _ready() -> void:
	set_process(false)
	if visible: refresh()


func _build_ui() -> void:
	ArtUI.backdrop(self,"ruins",.81)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)


	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	vbox.add_child(row1)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "搜索机师名称 / 战车 / 阵营..."
	_search_edit.custom_minimum_size = Vector2(260, 34)
	_search_edit.text_changed.connect(func(t: String) -> void:
		_search_text = t.strip_edges()
		refresh()
	)
	row1.add_child(_search_edit)

	_owned_btn = Button.new()
	_owned_btn.text = "仅看已拥有"
	_owned_btn.toggle_mode = true
	UIStyle.style_button(_owned_btn, Color("#0f172a"), UIStyle.BORDER_SUBTLE)
	_owned_btn.toggled.connect(func(on: bool) -> void:
		_filter_owned_only = on
		UIStyle.style_button(_owned_btn, Color("#1e3a5f") if on else Color("#0f172a"), UIStyle.TEXT_GOLD if on else UIStyle.BORDER_SUBTLE)
		refresh()
	)
	row1.add_child(_owned_btn)

	_skin_btn = Button.new()
	_skin_btn.text = "动态皮肤"
	_skin_btn.toggle_mode = true
	UIStyle.style_button(_skin_btn, Color("#0f172a"), UIStyle.BORDER_SUBTLE)
	_skin_btn.toggled.connect(func(on: bool) -> void:
		_filter_skin_only = on
		UIStyle.style_button(_skin_btn, Color("#831843") if on else Color("#0f172a"), Color("#f472b6") if on else UIStyle.BORDER_SUBTLE)
		refresh()
	)
	row1.add_child(_skin_btn)

	_sort_opt = OptionButton.new()
	_sort_opt.add_item("按稀有度排序", 0)
	_sort_opt.add_item("按已拥有优先", 1)
	_sort_opt.add_item("按阵营排序", 2)
	_sort_opt.item_selected.connect(func(idx: int) -> void:
		_sort_mode = ["rarity", "owned", "faction"][idx]
		refresh()
	)
	row1.add_child(_sort_opt)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(spacer)

	_count_lbl = Label.new()
	_count_lbl.add_theme_font_size_override("font_size", 14)
	_count_lbl.add_theme_color_override("font_color", UIStyle.TEXT_GOLD)
	row1.add_child(_count_lbl)


	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 20)
	vbox.add_child(row2)

	_tier_box = HBoxContainer.new()
	_tier_box.add_theme_constant_override("separation", 6)
	row2.add_child(_tier_box)
	for t_pair in [["ALL", "全稀有度"], ["limited", "5★限定"], ["legendary", "4★传说"], ["epic", "3★史诗"], ["rare", "2★稀有"], ["common", "1★普通"]]:
		var tid: String = t_pair[0]
		var btn := Button.new()
		btn.text = t_pair[1]
		btn.set_meta("tier_id", tid)
		btn.custom_minimum_size.x=75
		btn.clip_text=true
		btn.custom_minimum_size.y=31
		btn.set_meta("zh_label", t_pair[1])
		btn.add_theme_font_size_override("font_size", 12)
		UIStyle.style_button(btn, Color("#0f172a"), UIStyle.tier_color(tid) if tid != "ALL" else UIStyle.BORDER_SUBTLE, Color.WHITE, 6)
		btn.pressed.connect(func() -> void: set_tier_filter(tid))
		_tier_box.add_child(btn)

	_faction_box = HBoxContainer.new()
	_faction_box.add_theme_constant_override("separation", 6)
	row2.add_child(_faction_box)
	_build_faction_pills()


	var scroll := ScrollContainer.new()
	_scroll=scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = COLS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_grid)
	scroll.get_v_scroll_bar().value_changed.connect(_window_changed)
	scroll.resized.connect(_window_changed.bind(0.0))


	_build_detail_modal()


func _build_faction_pills() -> void:
	var seen: Dictionary = {}
	var factions: Array[Array] = [["ALL", "全阵营"]]
	for p in _reg().pilots:
		var fid := str(p.get("faction", ""))
		var fname := str(p.get("faction_name", ""))
		if not fid.is_empty() and not seen.has(fid):
			seen[fid] = true
			factions.append([fid, fname])
	for pair in factions:
		var fid: String = pair[0]
		var btn := Button.new()
		btn.text = pair[1]
		btn.set_meta("faction_id", fid)
		btn.custom_minimum_size.x=106
		btn.custom_minimum_size.y=31
		btn.set_meta("zh_label", pair[1])
		btn.add_theme_font_size_override("font_size", 12)
		UIStyle.style_button(btn, Color("#0f172a"), UIStyle.BORDER_SUBTLE, Color("#cbd5e1"), 6)
		btn.pressed.connect(func() -> void: set_faction_filter(fid))
		_faction_box.add_child(btn)


func set_faction_filter(fid: String) -> void:
	_filter_faction = fid
	refresh()


func set_tier_filter(tid: String) -> void:
	_filter_tier = tid
	refresh()


func set_skin_filter(on: bool) -> void:
	_filter_skin_only = on
	refresh()


func set_search(q: String) -> void:
	_search_text = q.strip_edges()
	refresh()


func apply_filters() -> Array[Dictionary]:
	var reg := _reg()
	var st := _store()
	var res: Array[Dictionary] = []
	var q := _search_text.to_lower()
	var name_rank := {}
	for p in reg.pilots:
		if _filter_faction != "ALL" and str(p.get("faction", "")) != _filter_faction:
			continue
		if _filter_tier != "ALL" and str(p.get("tier", "")) != _filter_tier:
			continue
		if _filter_owned_only and not st.is_pilot_owned(str(p["id"])):
			continue
		if _filter_skin_only and not PilotSkin.is_featured(str(p.id)):
			continue
		if not q.is_empty():
			var current := str(p.get("name", "")).to_lower()
			var former := str(p.get("former_name", "")).to_lower()
			var alias := str(p.get("alias", "")).to_lower()
			var hay := " ".join([current, former, alias, p.get("vehicle", ""), p.get("faction_name", ""), p.id,
				p.get("role_title", ""), reg.art_data.get(p.id, {}).get("title", "")])
			if not hay.to_lower().contains(q):
				continue

			if q == current or q == current.get_slice("·", 1):
				name_rank[p.id] = 2
			elif q == alias or q == former or q == former.get_slice("·", 1):
				name_rank[p.id] = 1
		res.append(p)

	res.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not name_rank.is_empty():
			var diff := int(name_rank.get(a.id, 0)) - int(name_rank.get(b.id, 0))
			if diff != 0: return diff > 0
		if _sort_mode == "owned":
			var oa := 1 if st.is_pilot_owned(str(a["id"])) else 0
			var ob := 1 if st.is_pilot_owned(str(b["id"])) else 0
			if oa != ob:
				return oa > ob
		elif _sort_mode == "faction":
			var fa := str(a.get("faction_name", ""))
			var fb := str(b.get("faction_name", ""))
			if fa != fb:
				return fa < fb
		var ra := UIStyle.tier_rank(str(a.get("tier", "common")))
		var rb := UIStyle.tier_rank(str(b.get("tier", "common")))
		if ra != rb:
			return ra > rb
		return str(a["id"]) < str(b["id"])
	)
	return res


func _refresh_chrome() -> void:
	var i18n_l := get_node_or_null("/root/I18n") as GameI18n
	var is_zh := i18n_l == null or i18n_l.current_lang == "zh"
	if _sort_opt != null:
		_sort_opt.set_item_text(0, _tr("hangar_sort_rarity", "按稀有度排序"))
		_sort_opt.set_item_text(1, _tr("hangar_sort_owned", "按已拥有优先"))
		_sort_opt.set_item_text(2, _tr("hangar_sort_faction", "按阵营排序"))
	if _tier_box != null:
		for c in _tier_box.get_children():
			var b := c as Button
			if b == null or not b.has_meta("tier_id"):
				continue
			var tid := str(b.get_meta("tier_id"))
			b.text = str(b.get_meta("zh_label")) if is_zh else (_tr("tier_all", "全稀有度") if tid == "ALL" else _tr("tier_" + tid, str(b.get_meta("zh_label"))))
	if _faction_box != null:
		for c in _faction_box.get_children():
			var b := c as Button
			if b == null or not b.has_meta("faction_id"):
				continue
			var fid := str(b.get_meta("faction_id"))
			if fid == "ALL":
				b.text = _tr("faction_all", "全阵营")
			elif fid == "xian":
				b.text = _tr("faction_xian_full", str(b.get_meta("zh_label")))
			else:
				var i18n := get_node_or_null("/root/I18n") as GameI18n
				b.text = i18n.tr_faction(fid, str(b.get_meta("zh_label"))) if i18n != null else str(b.get_meta("zh_label"))
			b.clip_text=true
			b.tooltip_text=b.text


func _tr(key: String, fb: String = "") -> String:
	var i18n := get_node_or_null("/root/I18n") as GameI18n
	return i18n.t(key, fb) if i18n != null else fb


func refresh() -> void:
	if _grid == null:
		_warm_queue.clear()
		_build_ui()
	if _search_edit != null:
		_search_edit.placeholder_text = _tr("hangar_search", "搜索机师...")
	if _owned_btn != null:
		_owned_btn.text = _tr("hangar_owned_only", "仅看已拥有")
	if _skin_btn != null:
		_skin_btn.text = "动态皮肤"
	var reg := _reg()
	var st := _store()
	var previous:=filtered_pilots
	filtered_pilots = apply_filters()
	_refresh_chrome()
	_count_lbl.text = _tr("hangar_count", "显示 %d / %d 名机师（已拥有 %d）") % [filtered_pilots.size(), reg.pilots.size(), st.owned_pilots().size()]


	for j in _drawn: _retire_card(j)
	_drawn.clear()
	while _grid.get_child_count()<filtered_pilots.size():
		var slot:=Control.new()
		slot.custom_minimum_size=Vector2(229,CARD_ROW-10)
		slot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		slot.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_grid.add_child(slot)
	for j in _grid.get_child_count():
		_grid.get_child(j).visible=j<filtered_pilots.size()
	_active_id=st.get_selected_pilot_id()
	_first_row=-1
	if previous!=filtered_pilots:
		_scroll.scroll_vertical=0
	for c in _tier_box.get_children():
		ArtUI.style(c,false,c.get_meta("tier_id")==_filter_tier,12)
	for c in _faction_box.get_children():
		ArtUI.style(c,false,c.get_meta("faction_id")==_filter_faction,12)
	ArtUI.style(_owned_btn,false,_filter_owned_only,14)
	ArtUI.style(_skin_btn,false,_filter_skin_only,14)

	_window_changed(0.0)

func _retire_card(index:int)->void:
	var card:Control=_drawn[index]
	card.get_parent().remove_child(card)
	card.queue_free()

func _populate(index:int)->void:
	if _drawn.has(index): return
	var card:=_create_pilot_card(filtered_pilots[index],_active_id)
	_grid.get_child(index).add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drawn[index]=card

func _window_changed(_value:float)->void:
	if not _scroll or not is_visible_in_tree(): return
	var y:=_scroll.scroll_vertical
	var height:=ceili(_scroll.size.y) if _scroll.size.y>0 else 502
	var first:=y/CARD_ROW
	var last:=(y+height-1)/CARD_ROW
	var count:=filtered_pilots.size()
	var bottom:=mini((last+1)*COLS,count)
	if first==_first_row and bottom==_until: return
	var upwards:=first<_first_row
	_first_row=first
	_until=bottom


	for j:int in _drawn.keys():
		if j<(first-1)*COLS or j>=bottom+COLS:
			_retire_card(j)
			_drawn.erase(j)
	for i in range(first*COLS,bottom): _populate(i)
	_ahead=maxi(0,(first-1)*COLS) if upwards else bottom
	set_process(true)

func _process(_dt:float)->void:

	if not is_visible_in_tree() or not _grid or _first_row<0 or _detail_overlay.visible: return
	var last:=mini(filtered_pilots.size(),_until+COLS)
	while _ahead<last:
		var i:=_ahead
		_ahead+=1
		if not _drawn.has(i):
			_populate(i)
			return
	set_process(false)


func prime_first_rows()->bool:
	if _grid: return true
	if _warm_queue.is_empty(): _warm_queue=apply_filters().slice(0,COLS*3)
	if _warm_queue.is_empty(): return true
	_portrait(_warm_queue.pop_front().assets.portrait)
	return _warm_queue.is_empty()

func _portrait(path:String)->Texture2D:


	var tex:Texture2D=_card_faces.get(path)
	if tex:
		_card_faces.erase(path)
	else:
		tex=load(path) if ResourceLoader.exists(path) else _reg().load_texture(path)
	if _card_faces.size()>=32:
		_card_faces.erase(_card_faces.keys()[0])
	_card_faces[path]=tex
	return tex

var _artwork:TextureRect
var _skin_switch:Button
var _details:Control
var _lightbox:Control

func _build_detail_modal()->void:
	_detail_overlay=PanelContainer.new()
	_detail_overlay.add_theme_stylebox_override("panel",_ui_fill())
	_detail_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_detail_overlay)
	_detail_overlay.hide()

func _ui_fill()->StyleBoxFlat:
	return UIStyle.panel(ArtUI.INK,ArtUI.INK,0,0,0,0)

func _create_pilot_card(p:Dictionary,active_id:String)->Control:
	var id:String=p.id
	var tier:String=p.tier
	var grade:=UIStyle.tier_color(tier)
	var owned:=_store().is_pilot_owned(id)
	var b:=Button.new()
	b.custom_minimum_size=Vector2(229,241)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.clip_contents=true
	b.tooltip_text=p.name+"   /   "+p.vehicle+"\n大招    "+SortieLoadout.driver_skill(p,true).name
	var selected:=active_id==id
	for key in ["normal","hover","pressed"]:
		b.add_theme_stylebox_override(key,UIStyle.panel(ArtUI.INK,ArtUI.GOLD if selected or key!="normal" else ArtUI.LINE,2,0,0,1))
	var art:=ArtUI.image(b,Rect2(0,0,235,200),_portrait(p.assets.portrait))
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.offset_bottom=-38
	art.offset_top=1
	art.offset_left=1
	art.offset_right=-1
	var fade:TextureRect
	if _card_fade:
		fade=ArtUI.image(b,Rect2(0,0,235,220),_card_fade,TextureRect.STRETCH_SCALE)
	else:
		fade=ArtUI.fade(b,Rect2(0,0,235,220),[Color(ArtUI.INK,.29),Color(ArtUI.INK,0),Color(ArtUI.INK,0),ArtUI.INK,ArtUI.INK],[0,.14,.43,.85,1],true)
		_card_fade=fade.texture
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.offset_left=1
	fade.offset_right=-1
	fade.offset_bottom=-1
	fade.offset_top=1
	ArtUI.box(b,Rect2(12,12,60,23),Color(ArtUI.INK,.89))
	ArtUI.label(b,Rect2(12,11,60,24),UIStyle.tier_label(tier),12,grade,"bold",HORIZONTAL_ALIGNMENT_CENTER)
	if selected or owned:
		ArtUI.box(b,Rect2(170,12,53,23),ArtUI.GOLD if selected else ArtUI.PANEL)
		ArtUI.label(b,Rect2(170,11,53,24),"出战中" if selected else "已招募",12,ArtUI.INK if selected else ArtUI.OCEAN,"bold",HORIZONTAL_ALIGNMENT_CENTER)
	if owned:
		var rank := _store().constellation_rank(id)
		var gilded := _store().is_pilot_golden(id)
		ArtUI.box(b,Rect2(12,40,93 if gilded else 58,23),Color(ArtUI.INK,.92))
		ArtUI.label(b,Rect2(17,39,93,24),"命座 %d" % rank + ("  ·  金卡" if gilded else ""),12,ArtUI.GOLD if gilded else ArtUI.OCEAN,"bold")
	ArtUI.label(b,Rect2(14,158,178,25),p.role_title,13,grade,"bold")
	ArtUI.box(b,Rect2(193,150,30,30),Color(ArtUI.INK,.85))
	ArtUI.skill_image(b,Rect2(195,152,26,26),"ultimate",p)
	ArtUI.label(b,Rect2(13,179,207,33),p.name,18 if str(p.name).length()<=11 else 15,ArtUI.LIGHT,"bold")
	ArtMood.make(b,p.faction,Rect2(13,211,22,22),ArtUI.DIM)
	ArtUI.label(b,Rect2(39,211,184,23),p.faction_name+"   /   "+p.vehicle,12,ArtUI.DIM)
	ArtUI.box(b,Rect2(13,238,63,3),grade)
	b.pressed.connect(_open_detail.bind(p))
	b.mouse_entered.connect(func():
		art.pivot_offset=art.size*.5
		art.create_tween().tween_property(art,"scale",Vector2.ONE*1.048,.19).set_trans(Tween.TRANS_SINE)
	)
	b.mouse_exited.connect(func():art.create_tween().tween_property(art,"scale",Vector2.ONE,.16))
	return b

func _browse(step:int)->void:
	var list:=filtered_pilots
	var i:=list.find(_reg().get_pilot(_detail_pilot_id))
	if i==-1:
		list=_reg().pilots
		i=list.find(_reg().get_pilot(_detail_pilot_id))
	_open_detail(list[posmod(i+step,list.size())],is_instance_valid(_garage_note) and _garage_note.visible)

func _garage_entry(p:Dictionary,frame:String)->Control:


	var pad:=ArtUI.layer(_details,Rect2(33,398,706,176))
	var paint:=Color.from_string(str(p.color),ArtUI.OCEAN)
	ArtUI.box(pad,Rect2(0,0,706,176),Color(ArtUI.INK,.96))
	ArtUI.fade(pad,Rect2(0,0,235,176),[Color(paint,.16),Color(paint,0.)],[0.,1.])
	ArtUI.box(pad,Rect2(0,0,706,2),Color(paint.lerp(ArtUI.LIGHT,.35),.8))
	ArtUI.box(pad,Rect2(22,127,188,1),Color(ArtUI.DIM,.6))
	var model:=ArtUI.layer(pad,Rect2(4,4,216,127))
	model.draw.connect(func():
		ArmorPaint.paint(model,Vector2(97,122),3.64,p.faction,CosmeticVFX.get_skin_colors({},paint),22.,0.,0.,.6,0.,0.,false,ArtUI.GOLD,Color.TRANSPARENT,frame)
	)
	ArtUI.label(pad,Rect2(9,132,211,31),"原厂涂装   /   "+SortieLoadout.CHASSIS_NAMES[frame],14,ArtUI.DIM,"bold",HORIZONTAL_ALIGNMENT_CENTER)
	ArtUI.label(pad,Rect2(235,20,441,44),p.vehicle,27,ArtUI.GOLD,"serif")
	ArtUI.label(pad,Rect2(236,72,441,94),p.garage_note,19,ArtUI.LIGHT,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	return pad

func _open_detail(p:Dictionary,show_note:=false)->void:
	if p.is_empty():
		return
	_detail_overlay.show()
	ArtUI.clear(_detail_overlay)
	var id:String=p.id
	_detail_pilot_id=id
	var a:Dictionary=_reg().art_data[id]
	_details=Control.new()
	_detail_overlay.add_child(_details)
	var dest:=Rect2(0,0,775,658)
	ArtUI.image(_details,dest,ArtUI.landscape("ice"))
	ArtUI.box(_details,dest,Color(ArtUI.INK,.52))
	_artwork=ArtUI.image(_details,Rect2(0,0,775,578),ArtUI.hero(id))
	PilotSkin.apply_if_equipped(_artwork,id)
	ArtUI.fade(_details,dest,[Color(ArtUI.INK,.38),Color(ArtUI.INK,0),Color(ArtUI.INK,0),ArtUI.INK,ArtUI.INK],[0,.15,.53,.89,1],true)
	ArtMood.make(_details,"dust",dest,ArtUI.GOLD)
	ArtUI.fade(_details,Rect2(684,0,92,658),[Color(ArtUI.INK,0),ArtUI.INK],[0,1])
	ArtUI.button(_details,Rect2(25,22,97,40),"←   图鉴",_detail_overlay.hide)
	ArtUI.button(_details,Rect2(132,22,93,40),"看原画",_enlarge)
	_skin_switch=ArtUI.button(_details,Rect2(235,22,126,40),"动态皮肤",func():
		SkinGallery.open(self,id,func(): _open_detail(p))
	)
	_skin_switch.visible=PilotSkin.is_featured(id)
	var rank := _store().constellation_rank(id)
	var rank_btn := ArtUI.button(_details,Rect2(557,22,182,43),"命座  ·  %d / 6" % rank,_open_constellation)
	ArtUI.style(rank_btn, false, rank > 0, 17)
	if _store().is_pilot_golden(id):
		ArtUI.label(_details,Rect2(535,595,204,42),"镀金收藏    /    FOIL",16,ArtUI.GOLD,"bold",HORIZONTAL_ALIGNMENT_RIGHT)
	var byline:=ArtUI.layer(_details,Rect2(33,398,706,176))
	ArtUI.label(byline,Rect2(5,12,570,34),ArtUI.grade(p)+"    /    "+p.faction_name+"    /    "+p.role_title,17,ArtUI.GOLD,"bold")
	ArtUI.label(byline,Rect2(3,49,700,86),ArtUI.short_name(p),58,ArtUI.LIGHT,"serif")
	ArtUI.label(byline,Rect2(7,135,679,41),"「"+a.quote+"」",18,ArtUI.LIGHT)
	ArtUI.button(_details,Rect2(39,598,56,38),"←",_browse.bind(-1))
	ArtUI.button(_details,Rect2(102,598,56,38),"→",_browse.bind(1))
	ArtUI.label(_details,Rect2(174,599,350,36),p.name,15,ArtUI.DIM)
	ArtUI.box(_details,Rect2(776,27,1,605),ArtUI.LINE)
	ArtMood.make(_details,p.faction,Rect2(804,24,44,44),ArtUI.GOLD)
	ArtUI.label(_details,Rect2(862,24,319,44),p.vehicle,24,ArtUI.LIGHT,"bold")
	var finished:bool=_store().profile.stories.has(id)
	if finished:
		ArtUI.button(_details,Rect2(1095,22,142,45),"重读外传",_read_story.bind(id),true,17)
	else:
		ArtUI.label(_details,Rect2(1100,30,137,32),"PILOT   /   %03d" % (_reg().pilots.find(p)+1),18,ArtUI.GOLD,"latin",HORIZONTAL_ALIGNMENT_RIGHT)
	var scroll:=ScrollContainer.new()
	ArtUI.place(_details,scroll,Rect2(808,83,453,481))
	scroll.mouse_filter=Control.MOUSE_FILTER_STOP
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var stack:=VBoxContainer.new()
	stack.custom_minimum_size.x=426
	stack.add_theme_constant_override("separation",9)
	scroll.add_child(stack)
	var frame := SortieLoadout.active_frame(_store(),p,SortieLoadout.read_preferences())
	_garage_note=null
	if not str(p.get("garage_note","")).is_empty():
		var tab:=ArtUI.button(_details,Rect2(371 if _skin_switch.visible else 235,22,126,40),"座驾小记",Callable())
		var display:=func(opened:bool):
			if opened and not _garage_note: _garage_note=_garage_entry(p,frame)
			if _garage_note: _garage_note.visible=opened
			byline.visible=not opened
			tab.text="收起小记" if opened else "座驾小记"
			ArtUI.style(tab,false,opened,16)
		tab.pressed.connect(func(): display.call(byline.visible))
		if show_note: display.call(true)
	var stars := _store().constellation_bonus(id)
	var shield := int(p.stats.armor)+int(stars.shield)
	_add_text(stack,"%s   ·   耐久 %d   ·   护盾 %d   /   %s"%[SortieLoadout.CHASSIS_NAMES[frame],Arsenal.max_hp(frame),shield,p.passive.name],ArtUI.OCEAN,15,true)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",8)
	stack.add_child(actions)
	for ability in ["special","ultimate"]:
		var spec := CombatInfo.skill(ability,p,frame,stars,{})
		var info := Button.new()
		info.text = ("大招  " if ability=="ultimate" else "专属  ")+str(spec.name)+"  →"
		ArtUI.style(info,false,ability=="special",15)
		info.custom_minimum_size.y = 42
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		info.pressed.connect(_inspect_info.bind(spec,p))
		actions.add_child(info)
	_add_text(stack,p.passive.description,ArtUI.DIM,14)
	_add_text(stack,a.profile,ArtUI.LIGHT,16)
	_add_heading(stack,"外传    /    "+a.title)
	var episode:Dictionary=_reg().stories[id]
	var rival:=ArtUI.short_name(_reg().get_pilot(episode.foe))
	_add_text(stack,"复盘对手    "+rival+"    /    "+str(_reg().get_map(episode.map).name),ArtUI.OCEAN,15,true)
	_add_text(stack,a.story if finished else episode.intro,ArtUI.LIGHT,15)
	var story := Button.new()
	story.text = ("重温外传   /   +30 券" if finished else "挑战外传   /   +120 券") if _store().is_pilot_owned(id) else "招募机师后解锁外传"
	story.custom_minimum_size.y = 42
	story.disabled = not _store().is_pilot_owned(id)
	story.pressed.connect(func(): story_requested.emit(id))
	ArtUI.style(story, false, true, 16)
	stack.add_child(story)
	var exid:=ArtUI.exclusive_id(p)
	var sig:=_reg().get_shell(p.signature_shell)
	_weapon(stack,ArtUI.tex("ammo",p.signature_shell),"预装    /    "+a.builtin+"   ·   "+sig.get("name",""),a.shape,CombatInfo.ammo(_reg(),"sig_"+id,p,stars,{}),p)
	if not exid.is_empty():
		var w:=_reg().get_weapon(exid)
		if not w.is_empty():
			_weapon(stack,_reg().load_texture(w.icon),"神铸    /    "+w.name+("   ·   已获得" if _store().owns_exclusive_weapon(id) else "   ·   未获得"),a.origin,CombatInfo.ammo(_reg(),exid,p,stars,{}),p)
			_add_text(stack,CombatInfo.weapon_effects(w),ArtUI.DIM,14)
	var selected:=_store().get_selected_pilot_id()==id
	var owned:=_store().is_pilot_owned(id)
	_detail_select_btn=ArtUI.button(_details,Rect2(808,582,429,51),_tr("hangar_deployed","当前出战中") if selected else (_tr("hangar_deploy","设为出战机师") if owned else _tr("hangar_locked","未招募")),_deploy,true,17)
	_detail_select_btn.disabled=selected or not owned
	if not owned and GachaEngine.PILOT_COSTS.has(p.tier):
		var cost := int(GachaEngine.PILOT_COSTS[p.tier])
		_detail_select_btn.text = "招募    /    %d 星辉    ·    持有 %d" % [cost, _store().get_fragments()]
		_detail_select_btn.disabled = _store().get_fragments() < cost
		_detail_select_btn.pressed.disconnect(_deploy)
		_detail_select_btn.pressed.connect(func():
			if GachaEngine.exchange_pilot(_store(), _reg(), id, false):
				refresh()
				_open_detail(p)
		)
	elif not owned:
		_detail_select_btn.text = "前往招募页抽取或领取里程碑"
	_artwork.modulate.a=0
	_artwork.create_tween().tween_property(_artwork,"modulate:a",1.,.25)

func _deploy()->void:
	_store().set_selected_pilot(_detail_pilot_id)
	pilot_selected.emit(_detail_pilot_id)
	_detail_overlay.hide()
	refresh()

func _add_text(host:Container,value:String,tint:Color,px:int,heavy:bool=false)->void:
	var txt:=Label.new()
	txt.text=value
	txt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	txt.add_theme_color_override("font_color",tint)
	txt.add_theme_font_size_override("font_size",px)
	txt.add_theme_constant_override("line_spacing",3)
	if heavy:
		txt.add_theme_font_override("font",ArtUI.font("bold"))
	txt.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	host.add_child(txt)

func _add_heading(host:Container,value:String)->void:
	var line:=ColorRect.new()
	line.color=ArtUI.LINE
	line.custom_minimum_size.y=1
	host.add_child(line)
	_add_text(host,value,ArtUI.GOLD,17,true)

func _inspect_info(spec:Dictionary,pilot:Dictionary) -> void:
	PerformanceSheet.open(self,spec,pilot)

func _weapon(host:Container,icon:Texture2D,title:String,desc:String,spec:Dictionary,pilot:Dictionary)->void:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	host.add_child(row)
	var inspect := Button.new()
	ArtUI.style(inspect)
	inspect.custom_minimum_size=Vector2(80,94)
	inspect.size_flags_vertical=SIZE_SHRINK_CENTER
	inspect.pressed.connect(_inspect_info.bind(spec,pilot))
	row.add_child(inspect)
	if icon:
		ArtUI.image(inspect,Rect2(6,2,68,66),icon,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	ArtUI.label(inspect,Rect2(0,66,80,24),"性能详情",14,ArtUI.OCEAN,"bold",HORIZONTAL_ALIGNMENT_CENTER)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(stack)
	_add_heading(stack,title)
	_add_text(stack,desc,ArtUI.DIM,14)


func _read_story(id:String)->void:
	if not _store().profile.stories.has(id) or not _reg().stories.has(id): return
	var s:Dictionary=_reg().stories[id]
	var p:=_reg().get_pilot(id)
	var rival:=_reg().get_pilot(s.foe)
	var other:Dictionary=_reg().stories.get(s.foe,{})
	var full:=Rect2(0,0,1280,658)
	if is_instance_valid(_lightbox):
		ArtUI.clear(_lightbox)
	else:
		_lightbox=ArtUI.layer(_details,full)
		_lightbox.mouse_filter=Control.MOUSE_FILTER_STOP
	var page:=_lightbox
	page.name="StoryReader"
	ArtUI.box(page,full,ArtUI.INK)
	ArtUI.image(page,Rect2(345,0,935,658),ArtUI.landscape(s.map)).modulate.a=.12
	var face:=Rect2(0,0,621,658)
	var art:=ArtUI.image(page,face,ArtUI.hero(id))
	PilotSkin.apply_if_equipped(art,id)
	ArtUI.fade(page,face,[Color(ArtUI.INK,0),Color(ArtUI.INK,.03),ArtUI.INK],[0,.70,1.])
	ArtUI.fade(page,face,[Color(ArtUI.INK,.55),Color(ArtUI.INK,0),Color(ArtUI.INK,0),ArtUI.INK],[0,.18,.56,1.],true)
	ArtUI.button(page,Rect2(30,24,122,46),"←  返回",page.queue_free)
	ArtUI.label(page,Rect2(48,516,511,32),p.faction_name+"    /    "+p.role_title,17,ArtUI.GOLD,"bold")
	ArtUI.label(page,Rect2(45,549,500,78),ArtUI.short_name(p),51,ArtUI.LIGHT,"serif")
	ArtUI.label(page,Rect2(619,52,612,35),"机师外传    /    "+str(_reg().get_map(s.map).name),18,ArtUI.OCEAN,"bold")
	ArtUI.label(page,Rect2(615,92,621,76),s.title,44,ArtUI.GOLD,"serif")
	ArtUI.label(page,Rect2(619,194,591,126),s.intro,21,ArtUI.LIGHT,"",HORIZONTAL_ALIGNMENT_LEFT,true).name="Opening"
	ArtUI.box(page,Rect2(619,332,3,43),ArtUI.GOLD)
	ArtUI.label(page,Rect2(638,325,596,57),"「"+s.midpoint+"」",22,ArtUI.GOLD,"bold").name="Exchange"
	ArtUI.label(page,Rect2(619,410,591,103),s.outro,21,ArtUI.LIGHT,"",HORIZONTAL_ALIGNMENT_LEFT,true).name="Closing"
	ArtUI.box(page,Rect2(619,531,592,1),ArtUI.LINE)
	ArtUI.image(page,Rect2(619,558,60,60),ArtUI.avatar(s.foe))
	ArtUI.label(page,Rect2(693,561,215,52),"对手   "+ArtUI.short_name(rival),17,ArtUI.DIM,"bold")
	if other.get("foe","")==id:
		if _store().profile.stories.has(s.foe):
			ArtUI.button(page,Rect2(905,562,306,52),"读《"+other.title+"》  →",_read_story.bind(s.foe),false,17).name="Paired"
		else:
			ArtUI.label(page,Rect2(891,561,321,52),"通关对手的外传后可连读",16,ArtUI.DIM,"",HORIZONTAL_ALIGNMENT_RIGHT)

func _enlarge()->void:
	_lightbox=ArtUI.layer(_details,Rect2(0,0,1280,658))
	_lightbox.mouse_filter=Control.MOUSE_FILTER_STOP
	ArtUI.box(_lightbox,Rect2(0,0,1280,658),Color("#02080e"))
	var image := ArtUI.image(_lightbox,Rect2(0,0,1280,658),_artwork.texture,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	if PilotSkin.equipped(_store(),_detail_pilot_id):
		image.size = Vector2(658*PilotSkin.CANVAS.x/PilotSkin.CANVAS.y,658)
		image.position.x = (1280-image.size.x)*.5
		PilotSkin.preview(image,_detail_pilot_id)
	ArtUI.button(_lightbox,Rect2(22,22,93,39),"←  返回",_lightbox.queue_free)

func _unhandled_key_input(event:InputEvent)->void:
	if not is_visible_in_tree() or not _detail_overlay.visible or not event.is_pressed():
		return
	if is_instance_valid(_lightbox):
		if event.is_action_pressed("ui_cancel"):
			_lightbox.queue_free()
		return
	if event.is_action_pressed("ui_cancel"):
		_detail_overlay.hide()
	elif event.is_action_pressed("ui_left"):
		_browse(-1)
	elif event.is_action_pressed("ui_right"):
		_browse(1)


func _open_constellation() -> void:
	var id := _detail_pilot_id
	var p := _reg().get_pilot(id)
	var st := _store()
	var rank := st.constellation_rank(id)
	var owned := st.is_pilot_owned(id)
	var cost := st.constellation_cost(id)
	var gild := int(GachaEngine.GILD_COSTS[p.tier])
	var is_gold := st.is_pilot_golden(id)
	_lightbox = ArtUI.layer(_details, Rect2(0,0,1280,658))
	_lightbox.mouse_filter = Control.MOUSE_FILTER_STOP
	var host := _lightbox
	ArtUI.box(host, Rect2(0,0,1280,658), Color(ArtUI.INK,0.98))
	ArtUI.image(host, Rect2(0,0,730,658), _artwork.texture)
	ArtUI.fade(host, Rect2(0,0,730,658), [Color(ArtUI.INK,.1), Color(ArtUI.INK,.12),ArtUI.INK], [0.0,.52,1.0])
	ArtUI.fade(host, Rect2(0,340,730,318), [Color(ArtUI.INK,0.0),ArtUI.INK], [0.0,1.0], true)
	ArtMood.make(host,"dust",Rect2(0,0,765,658),ArtUI.GOLD)
	ArtUI.label(host,Rect2(52,412,430,32),"CONSTELLATION     /     %02d     —     06" % rank,20,ArtUI.GOLD,"latin")
	ArtUI.label(host,Rect2(47,438,511,85),ArtUI.short_name(p),52,ArtUI.LIGHT,"serif")
	ArtUI.label(host,Rect2(52,530,528,31),"重复招募自动点亮一阶，满命后额外获得 50% 星辉。",17,ArtUI.LIGHT)
	ArtUI.label(host,Rect2(52,562,508,35),"命座只在单人战斗生效。镀金只改变卡面外观。",15,ArtUI.DIM)
	ArtUI.button(host,Rect2(30,26,143,44),"←   返回详情",host.queue_free)
	ArtUI.label(host,Rect2(671,38,300,62),"机师命座",36,ArtUI.LIGHT,"serif")
	ArtUI.label(host,Rect2(909,44,287,45),"持有星辉     %d" % st.get_fragments(),17,ArtUI.GOLD,"bold",HORIZONTAL_ALIGNMENT_RIGHT)
	for i in GameProfileStore.MAX_CONSTELLATION:
		var y := 117.0 + i * 62
		var lit := i < rank
		var next := i == rank and owned
		var tone := ArtUI.GOLD if lit else (ArtUI.OCEAN if next else ArtUI.DIM)
		if i > 0:
			ArtUI.box(host,Rect2(693,y-15,2,30),ArtUI.GOLD if lit else ArtUI.LINE)
		var badge := ArtMood.make(host,p.faction,Rect2(677,y+10,34,34),tone)
		ArtUI.box(host,Rect2(723,y,470,54),Color(tone,.10 if lit or next else .04))
		if lit:

			var sweep := ArtUI.box(host,Rect2(723,y,0,54),Color(tone,.32))
			badge.pivot_offset = badge.size * .5
			var shine := badge.create_tween()
			shine.tween_interval(.08 + i * .12)
			shine.tween_property(badge,"scale",Vector2(1.38,1.38),.16).set_trans(Tween.TRANS_SINE)
			shine.parallel().tween_property(sweep,"size:x",470.,.40).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
			shine.parallel().tween_property(sweep,"modulate:a",0.,.54).set_delay(.11)
			shine.parallel().tween_property(badge,"scale",Vector2.ONE,.30).set_delay(.16).set_trans(Tween.TRANS_SINE)
			shine.tween_callback(sweep.queue_free)
		ArtUI.label(host,Rect2(734,y,114,54),"%02d    %s" % [i+1,GameProfileStore.CONSTELLATION_NAMES[i]],19,tone,"bold")
		ArtUI.label(host,Rect2(842,y,255,54),GameProfileStore.CONSTELLATION_EFFECTS[i],15,ArtUI.LIGHT)
		ArtUI.label(host,Rect2(1096,y,82,54),"已点亮" if lit else ("下一阶" if next else "未点亮"),14,tone,"bold",HORIZONTAL_ALIGNMENT_RIGHT)
	var title := "点亮第 %d 阶    /    %d 星辉" % [rank+1,cost]
	if not owned:
		title = "招募后解锁"
	elif rank == GameProfileStore.MAX_CONSTELLATION:
		title = "命座已全部点亮"
	var unlock := ArtUI.button(host,Rect2(670,527,300,58),title,func():
		if st.unlock_constellation(id):
			_refresh_constellation(p)
	,true,17)
	unlock.disabled = not owned or rank >= GameProfileStore.MAX_CONSTELLATION or cost > st.get_fragments()
	var gild_btn := ArtUI.button(host,Rect2(987,527,206,58),"已镀金" if is_gold else ("镀金    /    %d 星辉" % gild),func():
		if GachaEngine.exchange_pilot(st,_reg(),id,true):
			_refresh_constellation(p)
	,false,16)
	gild_btn.disabled = is_gold or not owned or gild > st.get_fragments()
	if owned and rank < GameProfileStore.MAX_CONSTELLATION and cost > st.get_fragments():
		ArtUI.label(host, Rect2(670,592,500,33),"还差 %d 星辉点亮下一阶" % (cost - st.get_fragments()),15,ArtUI.DIM)


func _refresh_constellation(p:Dictionary) -> void:
	refresh()
	_open_detail(p)
	_open_constellation()
	ArtUI.slide(_lightbox,8)
