class_name WorkshopView
extends Control


signal loadout_requested(tab:String,slot:int)

class TankPreviewCanvas extends Control:
	var cosmetics: Dictionary = {}
	var team_color: Color = Color("#38bdf8")
	var _t: float = 0.0
	var faction: String = "star"
	var frame_id := "medium"
	var field:Texture2D
	var unit_name:String
	var pilot_face:Texture2D
	var role:String
	var _shot_t: float = -1.0

	var effect := ""
	var effect_time := -1.0
	var transient:CanvasItem

	func stop_preview() -> void:
		if is_instance_valid(transient):
			transient.hide()
			transient.queue_free()
		transient = null
		_shot_t = -1.0
		effect_time = -1.0
		effect = ""

	func trigger_test_shot() -> void:
		stop_preview()
		_shot_t = 0.0

	func showcase(category:String) -> void:
		stop_preview()
		effect = category
		effect_time = 0.
		match category:
			"victory":
				transient = VictoryVFX.play(self,cosmetics.victory,true)
			"impact":
				explode(size*Vector2(.54,.58))
			"trail":
				_shot_t = 0.

	func explode(at:Vector2) -> void:
		var burst := ExplosionVFX.new()
		add_child(burst)
		burst.setup(at,86.,ArtUI.GOLD,"",CosmeticVFX.get_impact_spec(cosmetics,ArtUI.GOLD))
		transient = burst

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta
		if effect_time>=0:
			effect_time += delta
			if effect_time>2.0:
				effect_time = -1.0
		if _shot_t >= 0.0:
			var before := _shot_t
			_shot_t += delta * (.72 if effect=="trail" else 1.)
			if effect!="trail" and before < .72 and _shot_t >= .72:
				explode(Vector2(size.x*.89,size.y*.78-3.))
			if _shot_t > 1.45:
				_shot_t = -1.0
		queue_redraw()

	func _draw() -> void:
		var sz := size

		var area:=Rect2(Vector2.ZERO,sz)
		draw_rect(area,ArtUI.INK)
		if field:
			var region:=Rect2(0,0,field.get_width(),field.get_height())
			region.size.x=minf(region.size.x,region.size.y*sz.x/sz.y)
			region.position.x=(field.get_width()-region.size.x)*.26
			draw_texture_rect_region(field,area,region)
		draw_rect(area,Color(ArtUI.INK,.2))
		var floor_y:=sz.y*.78
		for i in range(32):
			draw_rect(Rect2(0.,i*4.,sz.x,4.),Color(ArtUI.INK,.86-.026*i))
		if pilot_face:
			draw_rect(Rect2(15,16,60,60),ArtUI.GOLD)
			draw_texture_rect(pilot_face,Rect2(16,17,58,58),false)
		draw_string(ArtUI.font("bold"),Vector2(89,40),unit_name,HORIZONTAL_ALIGNMENT_LEFT,277,22,ArtUI.LIGHT)
		draw_string(ArtUI.font("bold"),Vector2(90,66),role,HORIZONTAL_ALIGNMENT_LEFT,280,14,ArtUI.GOLD)
		draw_rect(Rect2(0,floor_y,sz.x,sz.y-floor_y),Color("#101d2b"))
		draw_rect(Rect2(0,floor_y,sz.x,13),Color("#3b4750"))
		draw_rect(Rect2(0,floor_y,sz.x,3),ArtUI.GOLD)
		for i in range(0,int(sz.x)-15,20):
			draw_line(Vector2(i+9,floor_y+3),Vector2(i+2,floor_y+12),ArtUI.INK,7,true)
		for i in 6:
			draw_line(Vector2(20,floor_y+29.+i*5),Vector2(98,floor_y+29.+i*5),ArtUI.LINE,2)
		draw_string(ArtUI.font("italic"),Vector2(sz.x-163,floor_y+54),"GT    /    "+faction.to_upper()+"     01",HORIZONTAL_ALIGNMENT_LEFT,155,22,ArtUI.DIM)
		var origin:=Vector2(sz.x*.45,floor_y-1.)
		var firing:=_shot_t>=0.
		var k:=minf(sz.x/78.,sz.y/64.)
		if firing:
			var focus:=smoothstep(0.,.28,_shot_t)*(1.-smoothstep(1.13,1.45,_shot_t))
			k*=1.-focus*.5
			origin.x-=focus*sz.x*.207
		if effect=="muzzle" and effect_time>=0.:
			origin.x -= sz.x*.085
		draw_set_transform(origin,0,Vector2.ONE*k)
		var pulse := sin(PI*effect_time/2.) if effect_time>=0 else 0.0
		if effect not in ["impact","skin","muzzle","trail"] or effect_time<0:
			CosmeticVFX.draw_tank_aura(self,cosmetics,_t+(pulse*1.3 if effect=="aura" else 0.0))
		var skin:=CosmeticVFX.get_skin_colors(cosmetics,team_color)
		var flash:=maxf(0.,1.-_shot_t*5.) if firing else 0.
		var ang:=35.0 if firing else 26.+sin(_t*1.4)*3.0
		if effect=="muzzle" and effect_time>=0.:
			ang = 48.0
			flash = maxf(0.,1.-fmod(effect_time,.7)*3.6)
		var muzzle_color:=Color.from_string(str(cosmetics.get("muzzle",{}).get("color","#ffdc82")),ArtUI.GOLD)
		var muzzle:=ArmorPaint.paint(self,origin,k,faction,skin,ang,0.,pulse*3.0 if effect=="skin" else 0.,_t,flash,0.,false,muzzle_color,Color.TRANSPARENT,frame_id,null,cosmetics.get("muzzle",{}).get("style",""))


		if effect=="impact" and effect_time>=0. and effect_time<.9:
			draw_rect(area,Color(ArtUI.INK,.6*(1.-smoothstep(.4,.9,effect_time))))

		var trail_cols := CosmeticVFX.get_trail_colors(cosmetics, Color("#38bdf8"))
		if effect=="skin" and effect_time>=0.:
			for i in 3:
				var c:Color = skin[["main","shadow","accent"][i]]
				draw_rect(Rect2(124.+i*32,floor_y+34.,30.,12.),Color(c,minf(1.,pulse*5.)))
		var p_start := Vector2(sz.x*.243,floor_y-1.)+Vector2(23.76,-32.64)*minf(sz.x/78.,sz.y/64.)*.5
		var p_end := Vector2(sz.x * 0.89, floor_y - 3.0)
		if _shot_t >= 0.0 and _shot_t < 0.72:
			var ft := _shot_t / 0.72
			p_start=p_start.lerp(muzzle,1.-smoothstep(.0,.28,_shot_t))
			var path:Array[Vector2]=[]
			for i in 25:
				var sf:=maxf(0.,ft-(24-i)*.022)
				path.append(p_start.lerp(p_end,sf)+Vector2(0,-sin(sf*PI)*58.))
			CosmeticVFX.ribbon(self,path,Vector2.ZERO,trail_cols,cosmetics.get("trail",{}).get("id",""),1.25)
			draw_circle(path.back(),6.5,Color.WHITE)


const COS_CATS := [
	["skin", "涂装"],
	["aura", "光环"],
	["muzzle", "枪口"],
	["trail", "拖尾"],
	["impact", "命中"],
	["victory", "胜利"],
]

var _active_cat: String = "skin"
var _preview: TankPreviewCanvas
var _equipped_summary: Label
var _test_btn:Button
var _equip_btn:Button
var _candidate := ""
var _scroll:ScrollContainer
const ACTIONS := {"skin":"预览涂装","aura":"预览光环","muzzle":"预览枪口焰","trail":"预览拖尾","impact":"预览命中","victory":"预览胜利"}
var _kit_preview: Control
var _cat_btns: Dictionary = {}
var _cos_grid: GridContainer


func _reg() -> GameDataRegistry:
	return get_node("/root/DataRegistry") as GameDataRegistry


func _store() -> GameProfileStore:
	return get_node("/root/ProfileStore") as GameProfileStore


func _ready() -> void:
	if visible: refresh()


func _build_ui() -> void:
	ArtUI.backdrop(self,"workshop",.79)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	margin.add_child(hbox)


	var left_v := VBoxContainer.new()
	left_v.custom_minimum_size = Vector2(420, 0)
	left_v.add_theme_constant_override("separation", 10)
	hbox.add_child(left_v)

	var prev_panel := PanelContainer.new()
	prev_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prev_panel.add_theme_stylebox_override("panel", UIStyle.panel(UIStyle.BG_CARD, UIStyle.BORDER_GOLD, 12, 8, 8, 2))
	left_v.add_child(prev_panel)

	_preview = TankPreviewCanvas.new()
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prev_panel.add_child(_preview)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",8)
	left_v.add_child(actions)
	_test_btn = Button.new()
	_test_btn.custom_minimum_size = Vector2(196,44)
	_test_btn.pressed.connect(_play_selection)
	actions.add_child(_test_btn)
	ArtUI.style(_test_btn,true,false,17)
	_equip_btn = Button.new()
	_equip_btn.size_flags_horizontal = SIZE_EXPAND_FILL
	_equip_btn.pressed.connect(_apply_selection)
	actions.add_child(_equip_btn)
	ArtUI.style(_equip_btn,false,false,16)
	_preview.clip_contents=true

	var sum_panel := PanelContainer.new()
	sum_panel.add_theme_stylebox_override("panel", UIStyle.panel(UIStyle.BG_PANEL, UIStyle.BORDER_SUBTLE, 10, 12, 10))
	left_v.add_child(sum_panel)

	_equipped_summary = Label.new()
	_equipped_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_equipped_summary.custom_minimum_size.y = 79.
	_equipped_summary.add_theme_font_size_override("font_size", 14)
	_equipped_summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_equipped_summary.add_theme_color_override("font_color", Color("#cbd5e1"))
	sum_panel.add_child(_equipped_summary)


	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 10)
	hbox.add_child(right_v)

	_kit_preview = Control.new()
	_kit_preview.custom_minimum_size = Vector2(772,196)
	right_v.add_child(_kit_preview)


	var cat_h := HBoxContainer.new()
	cat_h.add_theme_constant_override("separation", 6)
	right_v.add_child(cat_h)

	for pair in COS_CATS:
		var cid: String = pair[0]
		var cname: String = pair[1]
		var btn := Button.new()
		btn.text = cname
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			_active_cat = cid
			_scroll.scroll_vertical = 0
			refresh()
			_play_selection()
		)
		cat_h.add_child(btn)
		_cat_btns[cid] = btn

	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_v.add_child(scroll)

	_cos_grid = GridContainer.new()
	_cos_grid.columns = 3
	_cos_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cos_grid.add_theme_constant_override("h_separation", 8)
	_cos_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_cos_grid)


func trigger_test_shot() -> void:
	if _active_cat=="skin":
		_preview.trigger_test_shot()
	else:
		_play_selection()


func refresh() -> void:
	if _preview == null: _build_ui()
	var reg := _reg()
	var st := _store()
	var pid := st.get_selected_pilot_id()
	var p := reg.get_pilot(pid)


	var eq_ids := st.equipped_cosmetics()
	_preview.faction=p.faction
	_preview.unit_name=p.vehicle
	_preview.role=p.name+"    /    "+p.faction_name
	_preview.pilot_face=ArtUI.avatar(pid)
	_preview.field=ArtUI.field_preview({"star":"workshop","arcane":"ruins","wild":"neon","xian":"mesa","iron":"quarry"}.get(p.faction,"workshop"))
	_preview.cosmetics = CosmeticVFX.resolve_loadout(reg, eq_ids)
	_preview.team_color = Color.from_string(str(p.get("color", "#38bdf8")), Color("#38bdf8"))

	_preview.stop_preview()
	_candidate = str(eq_ids.get(_active_cat,""))
	var items := reg.get_cosmetics_by_category(_active_cat)
	if _candidate.is_empty() and not items.is_empty():
		_candidate = items[0].id
	_update_selection(false)
	_refresh_loadout(p)


	for pair in COS_CATS:
		var cid: String = pair[0]
		var btn: Button = _cat_btns[cid]
		var is_cur := (cid == _active_cat)
		ArtUI.style(btn,false,is_cur,15)
		btn.custom_minimum_size.y=36

	ArtUI.clear(_cos_grid)
	var cur_eq := str(eq_ids.get(_active_cat, ""))
	for item in items:
		var item_id := str(item["id"])
		var tier := str(item.get("tier", "rare"))
		var tcol := UIStyle.tier_color(tier)
		var is_eq := (item_id == cur_eq)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 97)
		btn.text=""
		btn.clip_contents=true
		btn.set_meta("cosmetic_id",item_id)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.focus_mode = Control.FOCUS_NONE
		var view:=CosmeticCardPreview.new()
		ArtUI.place(btn,view,Rect2(5,6,84,84))
		view.name="Swatch"
		view.faction=p.faction
		view.chassis=_preview.frame_id
		view.setup(item)
		view.select(item_id==_candidate)
		btn.mouse_entered.connect(view.hover.bind(true))
		btn.mouse_exited.connect(view.hover.bind(false))
		ArtUI.label(btn,Rect2(97,10,147,27),item.name,15,ArtUI.LIGHT,"bold")
		ArtUI.label(btn,Rect2(97,38,146,24),UIStyle.tier_label(tier),13,tcol)
		var state := "已拥有" if item_id in st.owned_cosmetics() else "可预览"
		ArtUI.label(btn,Rect2(97,64,146,22),"已装备" if is_eq else state,13,ArtUI.GOLD if is_eq else ArtUI.DIM)
		var mark := ArtUI.box(btn,Rect2(0,7,3,83),ArtUI.OCEAN)
		mark.name = "Selected"
		mark.visible = item_id == _candidate
		btn.add_theme_font_size_override("font_size", 12)
		UIStyle.style_button(btn, Color("#172a45") if is_eq else Color("#0c1426"), UIStyle.TEXT_GOLD if is_eq else tcol, Color.WHITE, 8)
		btn.pressed.connect(func() -> void:
			_candidate = item_id
			_update_selection(true)
		)
		_cos_grid.add_child(btn)


func _update_selection(animate:bool) -> void:
	var st := _store()
	var item := _reg().get_cosmetic(_candidate)
	var current_id := str(st.equipped_cosmetics().get(_active_cat,""))
	var owns := _candidate in st.owned_cosmetics()
	var selected := _candidate == current_id
	_preview.cosmetics[_active_cat] = item
	_test_btn.text = ACTIONS[_active_cat]
	_equip_btn.text = ("卸下" if selected else "装备") if owns else "未拥有  ·  仅预览"
	_equip_btn.disabled = not owns
	var caption := str(item.get("name",""))
	var equipped := str(_reg().get_cosmetic(current_id).get("name","默认"))
	_equipped_summary.text = "预览    "+caption+"\n"+str(item.get("desc",""))+"\n当前    "+equipped
	for card in _cos_grid.get_children():
		var active:bool=card.get_meta("cosmetic_id")==_candidate
		card.get_node("Selected").visible=active
		card.get_node("Swatch").select(active)
	if animate:
		_preview.showcase(_active_cat)

func _play_selection() -> void:
	_update_selection(false)
	_preview.showcase(_active_cat)

func _apply_selection() -> void:
	if _candidate not in _store().owned_cosmetics():
		return
	var current_id := str(_store().equipped_cosmetics().get(_active_cat,""))
	var id := "" if current_id == _candidate else _candidate
	var selected := _candidate
	_store().equip_cosmetic(_active_cat,id)
	refresh()
	if id.is_empty():
		_candidate = selected
		_update_selection(false)
		_preview.cosmetics[_active_cat] = {}
		_equipped_summary.text = "已卸下  ·  使用默认效果\n选择右侧外观可预览，点击装备后生效。"
	else:
		_play_selection()

func _refresh_loadout(p:Dictionary) -> void:
	ArtUI.clear(_kit_preview)
	var file := SortieLoadout.read_preferences()
	var config := SortieLoadout.kit(_store(),_reg(),str(p.id),file)
	var keys := SortieLoadout.read_keys(file)
	var chassis:String = config.frame
	_preview.frame_id = chassis
	var title := "当前配装     /     " + str(SortieLoadout.CHASSIS_NAMES[chassis]) + "底盘"
	ArtUI.label(_kit_preview,Rect2(0,0,284,46),title,21,ArtUI.LIGHT,"bold")
	var eid := ArtUI.exclusive_id(p)
	if not eid.is_empty():
		var state := "已装入" if eid in config.ammo else ("可选" if eid in config.ids else "未获得")
		var note := "神铸    " + str(_reg().get_weapon(eid).name) + "  ·  " + state
		ArtUI.label(_kit_preview,Rect2(234,0,339,46),note,15,ArtUI.GOLD)
	var edit := func() -> void: loadout_requested.emit("ammo",0)
	ArtUI.button(_kit_preview,Rect2(585,0,210,46),"弹药、技能与键位    →",edit,true,16)
	for i in SortieLoadout.AMMO_SLOTS:
		var id:String = config.ammo[i]
		var b := ArtUI.button(_kit_preview,Rect2(88*i,57,82,94),"",_open_spec.bind(config,p,"ammo",i))
		if id.is_empty():
			ArtUI.label(b,Rect2(0,16,82,65),"+",25,ArtUI.DIM,"bold",HORIZONTAL_ALIGNMENT_CENTER)
		else:
			var info := SortieLoadout.shell_info(_reg(),p,id)
			var accent := ArtUI.GOLD if id.begins_with("sig_") or id.begins_with("ex_") else ArtUI.LIGHT
			SortieLoadout.shell_image(b,Rect2(15,8,52,52),_reg(),p,id)
			ArtUI.label(b,Rect2(3,60,76,29),info.name,14,accent,"bold",HORIZONTAL_ALIGNMENT_CENTER)
		ArtUI.label(b,Rect2(6,1,70,23),SortieLoadout.key_label(keys["ammo"+str(i+1)]),14,ArtUI.GOLD,"bold")
	for i in config.skills.size():
		var id:String = config.skills[i]
		var skill := SortieLoadout.driver_skill(p,id=="ultimate") if id in ["special","ultimate"] else SortieLoadout.skill(id)
		var x:int = i*133
		var color := ArtUI.GOLD if i >= SortieLoadout.UTILITY_SLOTS else ArtUI.OCEAN
		var b := ArtUI.button(_kit_preview,Rect2(x,155,126,40),"",_open_spec.bind(config,p,"skills",i))
		var key:=SortieLoadout.key_label(keys["skill"+str(i+1)])
		var compact:=key.length()>1 or str(skill.name).length()>5
		if not compact and id!="":
			ArtUI.skill_image(b,Rect2(21,7,24,24),id,p)
		ArtUI.label(b,Rect2(5,0,37 if compact else 16,38),key,14,color,"bold")
		ArtUI.label(b,Rect2(45,0,78,38),skill.short if compact else (skill.name if id!="" else "空位"),14,ArtUI.LIGHT,"bold",HORIZONTAL_ALIGNMENT_CENTER)
		b.tooltip_text=key+"   "+str(skill.name)
		ArtUI.box(b,Rect2(0,38,126,2),Color(color,0.52))

func _open_spec(config:Dictionary,p:Dictionary,tab:String,slot:int) -> void:
	var id:String = config[tab][slot]
	if id.is_empty():
		loadout_requested.emit(tab,slot)
		return
	var stars := _store().constellation_bonus(p.id)
	var data := CombatInfo.skill(id,p,config.frame,stars,{}) if tab=="skills" else CombatInfo.ammo(_reg(),id,p,stars,{})
	PerformanceSheet.open(self,data,p,func():loadout_requested.emit(tab,slot),"编辑配装    →")
