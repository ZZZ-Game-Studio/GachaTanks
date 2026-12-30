class_name WeaponPath
extends Control


const AREA := Rect2(0,0,1280,658)
var pair: Array
var target: String
var edit_slot := 2
var epic := false
var store: GameProfileStore
var reg: GameDataRegistry
var _page:Control
var _error:Label


static func open(host:Control) -> WeaponPath:
	var old := host.get_node_or_null("WeaponPath") as WeaponPath
	if old: return old
	var view := WeaponPath.new()
	view.name = "WeaponPath"
	host.add_child(view)
	return view


func _ready() -> void:
	store = get_node("/root/ProfileStore")
	reg = get_node("/root/DataRegistry")
	var g := store.get_gacha_state()
	pair = g.weapon_up_ids.duplicate()
	target = g.weapon_target
	epic = reg.get_weapon(target).get("tier","")=="epic"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	ArtUI.box(self, AREA, ArtUI.INK)
	ArtUI.backdrop(self,"workshop",.83)
	_page = ArtUI.layer(self,AREA)
	_redraw()
	ArtUI.slide(_page)


func _unhandled_key_input(event:InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()


func _switch(index:int) -> void:
	edit_slot = index
	epic = index==2 and reg.get_weapon(target).get("tier","")=="epic"
	_redraw()


func _select(wid:String) -> void:
	if edit_slot==2:
		target = wid
		if reg.get_weapon(wid).get("tier","")=="legendary" and wid not in pair:
			pair[1] = wid
	else:
		if reg.get_weapon(wid).get("tier","")!="legendary": return
		SortieLoadout.put_item(pair,edit_slot,wid)
		if target not in pair and reg.get_weapon(target).get("tier","")=="legendary":
			target = wid
	_redraw()


func _commit() -> void:
	if GachaEngine.set_weapon_path(store,reg,pair,target):
		queue_free()
	else:
		_error.text = "保存失败，原定轨保持不变。"


func _redraw() -> void:
	ArtUI.clear(_page)
	var g := store.get_gacha_state()
	var active:String = target if edit_slot==2 else pair[edit_slot]
	var warn:bool = g.weapon_fate_points>0 and g.weapon_target!=target
	ArtUI.button(_page,Rect2(34,21,110,43),"←   返回",queue_free)
	ArtUI.label(_page,Rect2(166,13,218,54),"神铸定轨",30,ArtUI.LIGHT,"serif")
	ArtUI.label(_page,Rect2(340,18,415,48),"WEAPON   /   FOCUS",18,ArtUI.GOLD,"latin")
	ArtUI.label(_page,Rect2(760,15,475,50),"五星保底   %d / 80      ·      四星保底   %d / 10      ·      命定值   %d / 1" % [g.weapon_pity5,g.weapon_pity4,g.weapon_fate_points],16,ArtUI.DIM,"bold",HORIZONTAL_ALIGNMENT_RIGHT)
	var keys := ["UP   1","UP   2","定轨"]
	for i in 3:
		var wid:String = pair[i] if i<2 else target
		var w := reg.get_weapon(wid)
		var slot := ArtUI.button(_page,Rect2(34+274*i,88,264,65),"",_switch.bind(i))
		ArtUI.style(slot,false,i==edit_slot)
		if not w.is_empty():
			ArtUI.image(slot,Rect2(9,5,55,55),reg.load_texture(w.icon),TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		ArtUI.label(slot,Rect2(72,5,178,20),keys[i],14,ArtUI.OCEAN if i==edit_slot else ArtUI.DIM,"bold")
		ArtUI.label(slot,Rect2(72,25,183,34),w.get("name","未选择"),16,ArtUI.LIGHT,"bold")
	ArtUI.label(_page,Rect2(34,166,429,40),"选择定轨武器" if edit_slot==2 else "选择第 %d 把五星 UP 武器"%(edit_slot+1),19,ArtUI.LIGHT,"bold")
	if edit_slot==2:
		for i in 2:
			var btn := ArtUI.button(_page,Rect2(532+163*i,166,151,38),["五星专武","四星专武"][i],func():
				epic = i==1
				_redraw()
			,false,15)
			ArtUI.style(btn,false,int(epic)==i,15)
	var index := 0
	for w in reg.weapons:
		if w.tier != ("epic" if epic else "legendary"): continue
		var selected:bool = active==w.id
		var pos := Vector2(34+164*(index%5),218+91*floori(index/5.0))
		var tile := ArtUI.button(_page,Rect2(pos,Vector2(154,82)),"",_select.bind(w.id))
		ArtUI.style(tile,false,selected)
		ArtUI.image(tile,Rect2(3,3,75,75),reg.load_texture(w.icon),TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		var tag := "UP %d"%(1+pair.find(w.id)) if w.id in pair else ("已拥有" if w.id in store.owned_exclusive_weapons() else "")
		if w.id==target: tag = "定轨" + ("  "+tag if w.id in pair else "")
		var title:String = w.pilot_name.split("·")[-1]
		ArtUI.label(tile,Rect2(68,14,81,28),title,15,ArtUI.LIGHT,"bold",HORIZONTAL_ALIGNMENT_CENTER)
		ArtUI.label(tile,Rect2(62,42,90,23),tag,13,ArtUI.GOLD if w.id==target else ArtUI.OCEAN,"bold",HORIZONTAL_ALIGNMENT_CENTER)
		tile.tooltip_text = w.name
		index+=1
	var card := ArtUI.layer(_page,Rect2(871,88,374,480))
	ArtUI.box(card,Rect2(0,0,374,480),ArtUI.PANEL)
	ArtUI.box(card,Rect2(0,0,374,2),ArtUI.GOLD)
	var focus := reg.get_weapon(active if not active.is_empty() else pair[0])
	ArtUI.label(card,Rect2(18,18,336,40),focus.name,24,ArtUI.LIGHT,"serif",HORIZONTAL_ALIGNMENT_CENTER)
	ArtUI.label(card,Rect2(18,62,336,24),focus.pilot_name,16,ArtUI.DIM,"bold",HORIZONTAL_ALIGNMENT_CENTER)
	ArtUI.image(card,Rect2(35,82,304,163),reg.load_texture(focus.icon),TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	ArtUI.label(card,Rect2(26,244,322,52),CombatInfo.weapon_effects(focus),15,ArtUI.GOLD,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	ArtUI.box(card,Rect2(26,303,322,1),ArtUI.LINE)
	var rules := "抽中五星时有 75% 概率获得两把 UP 中的一把。"
	if not active.is_empty() and focus.tier=="epic" and edit_slot==2:
		rules += "抽中四星时有 35% 概率直接获得定轨专武，四星不累计命定值。"
	else:
		rules += "五星定轨落空后，下次五星必为定轨专武。定轨池外五星将自动替换第二个 UP。"
	ArtUI.label(card,Rect2(26,315,322,109),rules,15,ArtUI.DIM,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	var remove := ArtUI.button(card,Rect2(26,417,322,43),"取消定轨",func():
		edit_slot=2
		_select("")
	,false,16)
	remove.disabled = target.is_empty()
	_error = ArtUI.label(_page,Rect2(34,587,913,51),"修改定轨后，已有的 1 点命定值会清零。保底抽数保留。" if warn else "先选上方的槽位，再选武器。返回可放弃本次更改。",16,ArtUI.GOLD if warn else ArtUI.DIM,"bold")
	ArtUI.button(_page,Rect2(974,585,271,52),"清空命定值并保存" if warn else "保存定轨",_commit,true,18)
