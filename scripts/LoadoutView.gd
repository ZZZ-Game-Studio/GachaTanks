class_name LoadoutView
extends Control


signal confirmed(config:Dictionary)
signal cancelled

class FramePortrait extends Control:
	var faction:String
	var chassis:String
	var colors:Dictionary
	var size_factor:float

	func _draw() -> void:
		var origin := Vector2(size.x*.55,87.+size_factor*16.)
		var k := 4.25*size_factor
		draw_line(Vector2(18.,origin.y+2),Vector2(size.x-18.,origin.y+2),Color(ArtUI.LINE,.9),1,true)
		for i in 30:
			var x := 25.+i*9.
			draw_line(Vector2(x,origin.y+4.),Vector2(x,origin.y+7. if i%5 else origin.y+10.),ArtUI.LINE,1)
		ArmorPaint.paint(self,origin,k,faction,colors,9.,0.,0.,.0,0.,0.,false,ArtUI.GOLD,Color.TRANSPARENT,chassis)

const MODE_LABELS := {
	"quick":"实时对战", "campaign":"战役", "story":"外传", "endless":"无尽",
	"local":"同机双人", "workshop":"整备间",
}
const Preflight:=preload("res://scripts/Preflight.gd")
const PAGE_SIZE := 12
const GOLD := ArtUI.GOLD
const LIGHT := ArtUI.LIGHT
const DIM := ArtUI.DIM
const CYAN := ArtUI.OCEAN
const INK := ArtUI.INK
const LINE := ArtUI.LINE
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const BOUNDS := Rect2(0,0,1280,720)
const UTILITY := SortieLoadout.UTILITY_SLOTS

@onready var _reg:GameDataRegistry = get_node("/root/DataRegistry")
@onready var _store:GameProfileStore = get_node("/root/ProfileStore")
var _cfg:Dictionary
var _keys:Dictionary
var _file:ConfigFile
var _seats:Array[Dictionary] = []
var _seat := 0
var _mode := ""
var _tab := "ammo"
var _page := 0
var _filter := 0
var _active := 0
var _editing := ""
var _key_panel:Control
var _key_before:Dictionary
var _details:Control
var _bottom_hint:Label
var _main:Control
var _gear:Control
var _drafts:Dictionary = {}
var _reload_mult := 1.0
var _skill_mult := 1.0
var _carry:Label
var _bar:ColorRect
var _save:Button
var _choices:Dictionary = {}
var _frame_panel:Control
var _mods:Dictionary = {}
var _skill_page := 0
var _stars:Dictionary
var _gravity := 1.0


var _frame_at := 0
var _samples := 0
var _slow := 0
var _measured := 0.0
var _clipped := 0.


static func _slow_menu(count:int,late:int,clipped:float,web:bool)->bool:
	return count>=8 and (late*4>=count*3 or (web and late*2>count and clipped>count*.055))

func _process(_delta:float) -> void:
	if BattleDeck._auto_light:
		set_process(false)
		return
	if not is_visible_in_tree() or not get_window().has_focus():
		_frame_at=0
		return
	var now:=Time.get_ticks_usec()
	if _frame_at>0:
		var dt:=(now-_frame_at)*.000001
		if dt>0. and dt<1.:
			_samples+=1
			_slow+=int(dt>.055)
			_measured+=dt
			_clipped+=minf(dt,.080)
			if _measured>=1.5 and _samples>=8:
				if _slow_menu(_samples,_slow,_clipped,OS.has_feature("web")):
					BattleDeck._auto_light=true
				set_process(false)
	_frame_at=now

func open(config:Dictionary) -> void:
	_frame_at=0
	_samples=0
	_slow=0
	_measured=0.
	_clipped=0.
	set_process(DisplayServer.get_name()!="headless" and not Engine.is_editor_hint())
	_cfg = config.duplicate(true)
	_mode = str(_cfg.get("mode","quick"))
	_file = SortieLoadout.read_preferences()
	if _mode!="workshop" and not _cfg.has("live_soil"):
		_cfg.live_soil=SortieLoadout.dynamic_terrain(_file)
	_keys = SortieLoadout.read_keys(_file)
	_seats.clear()
	_drafts.clear()
	_seat = 0
	_tab = "skills" if _cfg.get("loadout_tab","") == "skills" and _mode != "local" else "ammo"
	_active = clampi(int(_cfg.get("loadout_slot",0)),0,5 if _tab=="skills" else 8)
	_page = 0
	_filter = 0
	var pid := str(_cfg.get("player_pilot_id", _store.get_selected_pilot_id()))
	if _reg.get_pilot(pid).is_empty() or (_mode in ["quick","campaign"] and not _store.is_pilot_owned(pid)):
		pid = _store.get_selected_pilot_id()
	_seats.append(_select_kit(pid,0))
	if _mode == "local":
		var opponent := str(_cfg.get("enemy_pilot_id","algebra"))
		_seats.append(_select_kit(opponent if not _reg.get_pilot(opponent).is_empty() else "algebra",1))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var focus := get_viewport().gui_get_focus_owner()
	if focus:
		focus.release_focus()
	_main = ArtUI.layer(self, BOUNDS)
	_build()
	if _cfg.get("loadout_tab","") == "keys":
		_show_keys()


func _select_kit(pid:String, seat:int, reset := false) -> Dictionary:
	var local_seat := seat if _mode == "local" else -1
	var prefix := SortieLoadout.kit_section(pid,local_seat)
	var frame:String = _choices.get(prefix,SortieLoadout.active_frame(_store,_reg.get_pilot(pid),_file,local_seat))
	var section := prefix+"."+frame
	if reset or not _drafts.has(section):
		_drafts[section] = SortieLoadout.kit(_store,_reg,pid,_file,local_seat,reset,frame)
	return _drafts[section]


func _kit() -> Dictionary:
	return _seats[_seat]


func _pilot() -> Dictionary:
	return _reg.get_pilot(str(_kit().pid))


func _key(action:String) -> String:
	return SortieLoadout.key_label(int(_keys[action]))


func _skill(id:String) -> Dictionary:
	var ability := SortieLoadout.driver_skill(_pilot(),id=="ultimate") if id in ["special","ultimate"] else SortieLoadout.skill(id)
	ability.cd *= _skill_mult
	return ability


func _build() -> void:
	ArtUI.clear(_main)
	var mods:Dictionary = _cfg.get("endless_mods",{})
	_mods = mods
	var stars := {} if _mode == "local" else _store.constellation_bonus(_kit().pid)
	_stars = stars
	var stage_id := str(_cfg.get("stage_id",""))
	if _mode=="campaign":
		_gravity = float(_reg.get_campaign_stage(stage_id).get("gravity",1.))
	elif _mode=="story":
		_gravity = float(_reg.stories.get(stage_id,{}).get("gravity",1.))
	_reload_mult = float(mods.get("reload_mult",1))*float(stars.get("reload_mult",1))
	_skill_mult = float(mods.get("skill_cd_mult",1))*float(stars.get("skill_cd_mult",1))
	var map_id := str(_cfg.get("map_id","workshop"))
	var map_name := str(_reg.get_map(map_id).get("name",""))
	_build_background(map_id)
	ArtUI.box(_main,Rect2(0,0,1280,78),Color("#081320eb"))
	ArtUI.box(_main,Rect2(0,77,1280,1),LINE)
	ArtUI.button(_main,Rect2(24,16,94,46),"←  返回",_back)
	ArtUI.label(_main,Rect2(144,11,208,55),"战前整备" if _mode != "workshop" else "预设配装",30,LIGHT,"bold")
	if _mode=="workshop":
		ArtUI.label(_main,Rect2(295,16,130,46),"LOADOUT",19,GOLD,"italic")
	else:
		var ground:=ArtUI.button(_main,Rect2(283,16,127,46),"",_switch_ground)
		ground.name="TerrainMode"
		_ground_style(ground)
	var caption := str(MODE_LABELS.get(_mode,"战斗"))
	if _mode == "endless":
		caption += "   /   第 %d 波" % int(_cfg.get("wave",1))
	var stage:=_reg.get_campaign_stage(stage_id) if _mode=="campaign" else {}
	if stage.has("tip"):
		ArtUI.label(_main,Rect2(432,8,398,30),"%02d   /   %s     ·     %s"%[stage.index+1,stage.name,map_name],18,CYAN,"bold")
		ArtUI.label(_main,Rect2(432,39,504,29),stage.tip,16,LIGHT).name="MissionTip"
	else:
		ArtUI.label(_main,Rect2(424,16,185,46),caption,18,CYAN,"bold")
		if _mode in ["local","quick"]:
			ArtUI.button(_main,Rect2(554,16,185,46),map_name + "   →",_next_map)
		elif _mode != "workshop":
			ArtUI.label(_main,Rect2(630,16,200,46),map_name,17,DIM)
	if _mode == "local":
		for i in 2:
			var friend := _reg.get_pilot(str(_seats[i].pid))
			var b := ArtUI.button(_main,Rect2(764+155*i,16,148,46),"",_switch_seat.bind(i))
			ArtUI.style(b,false,i == _seat)
			ArtUI.label(b,Rect2(10,0,38,46),"P%d"%(i+1),21,CYAN if i == _seat else DIM,"italic")
			ArtUI.label(b,Rect2(49,0,94,46),ArtUI.short_name(friend),15,LIGHT,"bold")
	elif _mode != "workshop":
		var foe := _reg.get_pilot(str(_cfg.get("enemy_pilot_id","algebra")))
		var mirror:=_mode=="campaign" and str(_kit().pid)==str(foe.id)
		var nameplate:=ArtUI.short_name(foe)+("的模拟车" if mirror else "")
		ArtUI.label(_main,Rect2(824,7 if stage.has("tip") else 16,246,32 if stage.has("tip") else 46),"对手    /    "+nameplate,16,DIM,"",RIGHT)
	ArtUI.button(_main,Rect2(1100,16,152,46),"自定义键位",_show_keys)
	_build_pilot()
	_gear = ArtUI.layer(_main,Rect2(408,92,846,539))
	ArtUI.box(_main,Rect2(0,640,1280,80),Color("#06101cf4"))
	ArtUI.box(_main,Rect2(0,640,1280,1),LINE)
	_carry = ArtUI.label(_main,Rect2(27,644,255,45),"",17,CYAN,"bold")
	ArtUI.box(_main,Rect2(28,689,210,6),LINE)
	_bar = ArtUI.box(_main,Rect2(28,689,0,6),CYAN)
	var controls:=_mode not in ["workshop","local"]
	_bottom_hint = ArtUI.label(_main,Rect2(257,646,549 if controls else 765,66),"",15,DIM,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	if controls:
		for i in 2:
			var touch:=i==1
			var btn:=ArtUI.button(_main,Rect2(817+i*99,653,94,54),"触屏" if touch else "键盘",_select_device.bind(touch))
			btn.name="TouchInput" if touch else "KeyboardInput"
			ArtUI.style(btn,false,touch==SortieLoadout.use_touch(_file),17)
	var cta := "确认出击    →"
	if _mode == "workshop":
		cta = "保存整备"
	elif _mode == "local":
		cta = "开始对战    →"
	_save = ArtUI.button(_main,Rect2(1033,653,218,54),cta,_confirm,true,21)
	_build_gear()


func _select_device(touch:bool)->void:
	_file.set_value("device","touch",touch)
	ArtUI.style(_main.get_node("TouchInput"),false,touch,17)
	ArtUI.style(_main.get_node("KeyboardInput"),false,not touch,17)
	_update_weight()

func _ground_style(ground:Button) -> void:
	var live:=bool(_cfg.live_soil)
	ground.text="动态地形  ⇄" if live else "经典地形  ⇄"
	ArtUI.style(ground,false,live,16)
	ground.tooltip_text="点击切换。动态模式可掩埋、滑移与塌方，经典模式保留固定土层。"


func _switch_ground() -> void:
	_cfg.live_soil=not bool(_cfg.live_soil)
	_ground_style(_main.get_node("TerrainMode"))
	_update_weight()
	if not _save.disabled:
		_bottom_hint.text="动态地形   炮击会震松土层。遇到掩埋时，按开火键炸出缺口。" if _cfg.live_soil else "经典地形   炮弹仍能改变地形，周围土层保持原位。"


func _build_pilot() -> void:
	var p := _pilot()
	var frame:String = _kit().frame
	var art_rect := Rect2(0,78,382,356)
	var art := ArtUI.layer(_main,art_rect)
	var img := ArtUI.hero(p.id)

	var img_rect := Rect2(-202,0,632,356) if p.id in ArtUI.FACES else Rect2(0,0,382,356)
	var portrait := ArtUI.image(art,img_rect,img)
	PilotSkin.apply_if_equipped(portrait,p.id)
	ArtUI.fade(_main,art_rect,[Color(INK,0.0),Color(INK,0.84),INK],[0.41,0.8,1.0],true)
	ArtMood.make(art,"dust",Rect2(0,0,382,345),GOLD)
	ArtUI.box(_main,Rect2(0,434,382,206),INK)
	ArtUI.box(_main,Rect2(382,78,1,562),LINE)
	ArtUI.label(_main,Rect2(25,299,325,30),str(p.faction_name)+"    /    "+str(p.role_title),16,GOLD,"bold")
	var nickname := ArtUI.short_name(p)
	ArtUI.label(_main,Rect2(23,328,244,59),nickname,mini(42,240 / maxi(1,nickname.length())),LIGHT,"serif")
	if _mode in ["quick","local","campaign"]:
		ArtUI.button(_main,Rect2(269,339,90,42),"换人",_switch_tab.bind("pilots"))
	ArtUI.label(_main,Rect2(27,389,220,34),str(SortieLoadout.CHASSIS_NAMES[frame])+"  /  "+str(p.vehicle),16,CYAN,"bold")
	ArtUI.button(_main,Rect2(247,389,112,40),"底盘  ↔",_show_frames,false,16)
	ArtUI.box(_main,Rect2(26,439,329,1),LINE)
	_details = ArtUI.layer(_main,Rect2(27,453,333,178))


func _show_frames() -> void:
	_frame_panel = ArtUI.layer(self,BOUNDS)
	_frame_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var host := _frame_panel
	ArtUI.box(host,BOUNDS,Color(INK,0.97))
	ArtUI.label(host,Rect2(64,48,880,64),"选择底盘   /   "+ArtUI.short_name(_pilot()),39,LIGHT,"serif")
	ArtUI.button(host,Rect2(1054,53,154,52),"返回整备",_close_frames)
	var unlocked:bool = _mode == "local" or _kit().rank >= 1
	var info := "每个底盘分别保存弹药和技能。驾驶员的特长和大招随驾驶员保留。"
	if not unlocked:
		info = "达到一命后可自由切换三种底盘。重复招募，或在图鉴中用星辉点亮命座。"
	ArtUI.label(host,Rect2(66,123,1160,48),info,19,GOLD)
	for i in 3:
		var id:String = ["light","medium","heavy"][i]
		var f := Arsenal.frame(id)
		var recommended := id == SortieLoadout.chassis(_pilot())
		var current:bool = _kit().frame==id
		var card := ArtUI.button(host,Rect2(62+391*i,201,369,405),"",_set_frame.bind(id))
		ArtUI.style(card,false,current)
		card.disabled = not unlocked and not recommended
		var tint := CYAN if current else (DIM if card.disabled else LIGHT)
		ArtUI.label(card,Rect2(24,22,315,55),SortieLoadout.CHASSIS_NAMES[id]+"底盘",31,tint,"bold")
		if recommended:
			ArtUI.label(card,Rect2(223,25,117,45),"机师推荐",17,GOLD,"bold",RIGHT)
		var k := float(f.scale)
		var sample := FramePortrait.new()
		sample.faction = _pilot().faction
		sample.chassis = id
		sample.size_factor = k
		var paint := CosmeticVFX.resolve_loadout(_reg,_store.equipped_cosmetics()) if _mode!="local" else {}
		sample.colors = CosmeticVFX.get_skin_colors(paint,Color(_pilot().color))
		sample.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ArtUI.place(card,sample,Rect2(29,72,310,125))
		var hp := Arsenal.max_hp(id,_mods)
		var cap := Arsenal.capacity(id,_kit().rank,_mods)
		ArtUI.label(card,Rect2(24,202,315,32),"耐久  %d      /      载重  %d" % [hp, cap],20,tint,"bold",CENTER)
		ArtUI.label(card,Rect2(18,239,333,40),"速度 %d%%     后坐 %d%%     助推 %d%%" % [roundi(f.speed*100),roundi(f.recoil*100),roundi(f.jet*100)],16,DIM,"",CENTER)
		ArtUI.label(card,Rect2(15,281,339,34),["快速变向，适合越障","行驶平稳，配装灵活","装甲厚实，刹车距离长"][i],17,DIM,"",CENTER)
		ArtUI.box(card,Rect2(24,330,321,1),LINE)
		ArtUI.label(card,Rect2(20,340,329,50),"一命后解锁" if card.disabled else ("当前底盘" if current else "切换底盘    →"),20,GOLD if not card.disabled else DIM,"bold",CENTER)
	if _mode == "endless":
		ArtUI.label(host,Rect2(64,617,1150,46),"波间换底盘会保留当前耐久比例，弹仓余量沿用本轮记录。",17,DIM)


func _close_frames() -> void:
	if _frame_panel:
		_frame_panel.queue_free()
		_frame_panel = null


func _set_frame(id:String) -> void:
	if _mode != "local" and _kit().rank < 1 and id != SortieLoadout.chassis(_pilot()):
		return
	var pid:String = _kit().pid
	_choices[SortieLoadout.kit_section(pid,_seat if _mode=="local" else -1)] = id
	_close_frames()
	_choose_pilot(pid)


func _update_weight() -> void:
	_save.disabled = false
	_bottom_hint.text = _hint()
	for i in _seats.size():
		var seat := _seats[i]
		var weight := Arsenal.cost(seat,_mode=="local",_mods)
		var limit := Arsenal.capacity(seat.frame,seat.rank,_mods)
		if i == _seat:
			_carry.text = "%s底盘    %d / %d 载重" % [SortieLoadout.CHASSIS_NAMES[seat.frame],weight,limit]
			_bar.size.x = 210.0*minf(1.0,float(weight)/limit)
			_bar.color = CYAN if weight <= limit else Color("#ff8569")
			_carry.add_theme_color_override("font_color",_bar.color)
		if weight > limit:
			_save.disabled = true
			_bottom_hint.text = ("P%d  "%(i+1) if _mode=="local" else "")+"超载 %d，请卸下部分装备或更换底盘。" % (weight-limit)


func _switch_seat(index:int) -> void:
	_seat = index
	_tab = "ammo"
	_active = 0
	_page = 0
	_filter = 0
	_build()


func _switch_tab(value:String) -> void:
	_tab = value
	_active = 0
	_page = 0
	_filter = 0
	_build_gear()


func _build_background(map_id:String)->void:
	var web:=OS.has_feature("web")
	if _mode!="workshop":
		if web:
			var foe_id:=str(_seats[1].pid) if _mode=="local" else str(_cfg.get("enemy_pilot_id","algebra"))
			var prep:=Preflight.new()
			prep.setup(self,_file,map_id,str(_reg.get_pilot(foe_id).get("faction","")))

			prep.painted.connect(func(): _frame_at=0)
			_main.add_child(prep)
		else:
			_prepare_after_paint(map_id)
	var background:=ArtUI.field_preview(map_id)
	if web and background:
		Preflight.backdrop(_main,background)
	else:
		ArtUI.box(_main,BOUNDS,INK)
		ArtUI.image(_main,BOUNDS,background).modulate.a = 0.19
		ArtUI.fade(_main,BOUNDS,[Color(INK,0.1),Color(INK,0.84)],[0.0,1.0],true)


func _prepare_after_paint(id:String)->void:
	if not is_inside_tree(): return
	var tree:=get_tree()
	await tree.process_frame
	await tree.process_frame
	if is_inside_tree() and _cfg.get("map_id","workshop")==id:
		ArtUI.prepare_field(tree,id)

func _next_map() -> void:
	var ids := _reg.maps_by_id.keys()
	_cfg.map_id = ids[(ids.find(_cfg.get("map_id","workshop"))+1) % ids.size()]
	_build()


func _hint() -> String:
	if _tab == "pilots":
		if _mode=="campaign": return "换人仅本场有效。选中本关对手时，由模拟车代为守擂，弹药和难度不变。"
		return "同机对战开放全部驾驶员，双方基础数值统一。可分别配置同一名驾驶员。" if _mode == "local" else "可从已获得的驾驶员中选择本场阵容。"
	if _mode == "local":
		return "轮流操作   /   %s %s 移动，%s %s 瞄准，%s %s 调整力度，点按 %s 发射。每轮变风。" % [_key("left"),_key("right"),_key("up"),_key("down"),_key("power_down"),_key("power_up"),_key("fire")]
	if _mode == "workshop":
		return "按驾驶员单独保存。重型、轻型和中型底盘都能使用全部通用弹药与辅助技能。"
	if SortieLoadout.use_touch(_file):
		return "左摇杆移动，按住右摇杆蓄力，滑动瞄准，松开发射。\n拖向 × 取消蓄力。长按换弹选择炮弹。"
	return "按住 %s 蓄力，松开发射。%s 取消蓄力，%s 调转炮口。\n%s %s 移动，%s %s 瞄准。持续抵墙时，%s 可破障。"%[_key("fire"),_key("cancel"),_key("flip"),_key("left"),_key("right"),_key("up"),_key("down"),_key("cancel")]


func _build_gear() -> void:
	ArtUI.clear(_gear)
	_bottom_hint.text = _hint()
	_update_weight()
	var tabs := {"ammo":"弹药", "skills":"辅助技能", "modules":"被动模块", "pilots":"驾驶员"}
	if _mode == "local":
		tabs.erase("skills")
		tabs.erase("modules")
	if _mode not in ["quick","local","campaign"]:
		tabs.erase("pilots")
	var x := 0
	for tab in tabs:
		var btn := ArtUI.button(_gear,Rect2(x,0,132,46),tabs[tab],_switch_tab.bind(tab))
		ArtUI.style(btn,false,tab == _tab,18)
		if tab == _tab:
			ArtUI.box(btn,Rect2(0,44,132,2),CYAN)
		x += 142
	if _tab == "modules":
		_draw_modules()
		return
	if _tab == "pilots":
		_draw_roster()
		return
	var skills := _tab == "skills"
	var slots:Array = _kit()[_tab]
	var n := int(slots.size())
	var step := 141 if skills else 94
	if not skills or _active < UTILITY:
		var clear := ArtUI.button(_gear,Rect2(609,0,100,46),"卸下",_remove_ammo)
		clear.disabled = slots[_active] == "" or (not skills and slots.count("") >= n-1)
	ArtUI.button(_gear,Rect2(719,0,125,46),"恢复推荐",_restore_tab)
	for i in n:
		var id := str(slots[i])
		var width := step-6
		var b := ArtUI.button(_gear,Rect2(step*i,62,width,100),"",_pick_slot.bind(i))
		ArtUI.style(b,false,_active == i)
		var name_text := "空位"
		var key := _key(("skill" if skills else "ammo")+str(i+1))
		var accent := GOLD if (skills and i >= UTILITY) or _signature(id) else LIGHT
		if _active == i:
			ArtUI.box(b,Rect2(0,98,width,2),CYAN)
		if id.is_empty():
			ArtUI.label(b,Rect2(0,19,width,45),"+",31,DIM,"bold",CENTER)
		elif skills:
			name_text = _skill(id).name
			_draw_glyph(b,id,Rect2((width-51)*0.5,12,51,51),GOLD if i >= UTILITY else CYAN)
		else:
			name_text = SortieLoadout.shell_info(_reg,_pilot(),id).name
			SortieLoadout.shell_image(b,Rect2((width-53)*0.5,11,53,53),_reg,_pilot(),id)
		ArtUI.label(b,Rect2(3,64,width-6,32),name_text,15,accent if not id.is_empty() else DIM,"bold",CENTER)
		ArtUI.label(b,Rect2(7,1,width-12,23),key,15,GOLD,"bold")
		if not id.is_empty():
			b.mouse_entered.connect(_inspect_hover.bind(id))
	if skills:
		_draw_skills()
	else:
		_draw_ammo()
	_describe(str(slots[_active]))


func _pick_slot(index:int) -> void:
	var repeat := index == _active
	_active = index
	_build_gear()
	if _tab in ["ammo","skills"] and (repeat or (_tab=="skills" and index>=UTILITY)):
		var id:String = _kit()[_tab][index]
		if id!="":
			_inspect(id)


func _restore_tab() -> void:
	var defaults := SortieLoadout.kit(_store,_reg,_kit().pid,_file,_seat if _mode == "local" else -1,true,_kit().frame)
	_kit()[_tab] = defaults[_tab]
	_switch_tab(_tab)


func _remove_ammo() -> void:
	var slots:Array = _kit()[_tab]
	if slots.count("") < slots.size()-1 or _tab != "ammo":
		slots[_active] = ""
		_build_gear()


func _choose_item(id:String) -> void:
	if _tab == "skills" and _active >= UTILITY:
		_bottom_hint.text = "驾驶员技和终极技随车出战。选择左侧四个辅助槽之一，即可更换辅助技能。"
		return
	SortieLoadout.put_item(_kit()[_tab],_active,id)
	_build_gear()


func _signature(id:String) -> bool:
	return id.begins_with("sig_") or id.begins_with("ex_")


func _describe(id:String) -> void:
	ArtUI.clear(_details)
	if _tab == "pilots":
		var p := _reg.get_pilot(id)
		if p.is_empty():
			return
		ArtUI.label(_details,Rect2(0,1,330,37),p.passive.name,22,GOLD,"bold")
		ArtUI.label(_details,Rect2(0,46,330,82),p.passive.description,17,LIGHT,"",HORIZONTAL_ALIGNMENT_LEFT,true)
		return
	if id.is_empty():
		ArtUI.label(_details,Rect2(0,1,333,37),"选择辅助技能" if _tab=="skills" else "选择弹药",22,GOLD,"bold")
		ArtUI.label(_details,Rect2(0,54,333,109),"点图标查看性能，点名称装入当前槽位。选中已装备的项目可交换位置。",17,DIM,"",HORIZONTAL_ALIGNMENT_LEFT,true)
		return
	var info := _info(id)
	ArtUI.label(_details,Rect2(0,0,218,40),info.name,21,GOLD,"bold")
	ArtUI.button(_details,Rect2(224,0,106,41),"性能详情",_inspect.bind(id),false,16)
	ArtUI.label(_details,Rect2(0,43,333,31),info.primary,15,CYAN,"bold")
	ArtUI.label(_details,Rect2(0,73,333,31),info.secondary,15,LIGHT,"bold")
	ArtUI.label(_details,Rect2(0,109,333,68),str(info.description).split("\n")[0],15,DIM,"",HORIZONTAL_ALIGNMENT_LEFT,true)

func _info(id:String) -> Dictionary:
	if _tab=="skills":
		return CombatInfo.skill(id,_pilot(),_kit().frame,_stars,_mods)
	return CombatInfo.ammo(_reg,id,_pilot(),_stars,_mods,_mode=="local",_gravity)

func _inspect_hover(id:String) -> void:
	if not has_node("PerformanceSheet") and not _key_panel and not _frame_panel:
		_describe(id)

func _inspect(id:String) -> void:
	if has_node("PerformanceSheet") or id.is_empty():
		return
	_describe(id)
	var can_change := _tab=="ammo" or (_active<UTILITY and id not in ["special","ultimate"])
	var src:int = _kit()[_tab].find(id)
	var action := Callable()
	var cta := ""
	if can_change and src!=_active:
		action = _choose_item.bind(id)
		cta = ("与第 %d 格交换" if src>=0 else "装入第 %d 格")%(_active+1)
	PerformanceSheet.open(self,_info(id),_pilot(),action,cta)

func _inspect_button(card:Button,id:String) -> void:
	card.mouse_entered.connect(_inspect_hover.bind(id))
	var hit := Button.new()
	ArtUI.place(card,hit,Rect2(0,0,64,card.size.y))
	hit.name = "Inspect"
	hit.flat = true
	hit.focus_mode = FOCUS_NONE
	hit.mouse_filter = MOUSE_FILTER_STOP
	hit.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	hit.mouse_entered.connect(_inspect_hover.bind(id))
	hit.pressed.connect(_inspect.bind(id))
	ArtUI.box(hit,Rect2(1,58,49,21),Color("#081320dd"))
	ArtUI.label(hit,Rect2(1,57,49,22),"详情",12,CYAN,"bold",CENTER)


func _set_filter(value:int) -> void:
	_filter = value
	_page = 0
	_build_gear()


func _set_page(value:int) -> void:
	_page = value
	_build_gear()


func _filters(names:Array,total:int,y:int) -> void:
	for i in names.size():
		var b := ArtUI.button(_gear,Rect2(106*i,y,98,44),names[i],_set_filter.bind(i))
		ArtUI.style(b,false,_filter == i,16)
	var pages := maxi(1,ceili(float(total) / PAGE_SIZE))
	_page = clampi(_page,0,pages-1)
	ArtUI.button(_gear,Rect2(623,y,61,44),"←",_set_page.bind(posmod(_page-1,pages)),false,23).disabled = pages == 1
	ArtUI.button(_gear,Rect2(781,y,61,44),"→",_set_page.bind((_page+1)%pages),false,23).disabled = pages == 1
	ArtUI.label(_gear,Rect2(684,y,97,44),"%02d   /   %02d"%[_page+1,pages],21,LIGHT,"latin",CENTER)


func _draw_ammo() -> void:
	var ids:Array[String] = []
	for id in _kit().ids:
		var cd := SortieLoadout.cooldown(id)
		if _filter == 0 or (_filter == 1 and cd < 2.5) or (_filter == 2 and cd >= 2.5 and cd < 3.4) or (_filter == 3 and cd >= 3.4) or (_filter == 4 and _signature(id)):
			ids.append(id)
	_filters(["全部", "快装", "标准", "重炮", "专属"],ids.size(),183)
	var start := _page * PAGE_SIZE
	for i in mini(PAGE_SIZE,ids.size()-start):
		var id := ids[start+i]
		var item := SortieLoadout.shell_info(_reg,_pilot(),id)
		var slot := _kit().ammo.find(id) as int
		var b := ArtUI.button(_gear,Rect2(212*(i%4),242+88*(i/4),205,80),"",_choose_item.bind(id))
		ArtUI.style(b,false,slot >= 0)
		SortieLoadout.shell_image(b,Rect2(5,5,54,54),_reg,_pilot(),id)
		var color := GOLD if _signature(id) else LIGHT
		ArtUI.label(b,Rect2(67,10,117,27),item.name,17,color,"bold")
		var stat := "无限" if id == "pop" else "威力 %d" % int(item.damage)
		if _mode != "local":
			stat = "%.1fs" % (SortieLoadout.cooldown(id)*_reload_mult)
		ArtUI.label(b,Rect2(67,42,135,25),"%s · 载重 %d"%[stat,Arsenal.shell_weight(id,_mods)],14,CYAN if slot >= 0 else DIM)
		if slot >= 0:
			ArtUI.label(b,Rect2(175,2,24,27),str(slot+1),17,CYAN,"italic",RIGHT)
		_inspect_button(b,id)
	ArtUI.label(_gear,Rect2(0,506,842,31),"点图标看详情，点名称装入或交换。再次点选中槽位可查看完整参数。",15,DIM)


func _draw_skills() -> void:
	ArtUI.label(_gear,Rect2(0,181,810,43),"通用辅助   /   任选四项",18,LIGHT,"bold")
	var ids := SortieLoadout.SKILLS.keys()
	ids.erase("special")
	ids.erase("ultimate")
	var pages := ceili(ids.size()/12.0)
	_skill_page = posmod(_skill_page,pages)
	ArtUI.button(_gear,Rect2(623,181,61,44),"←",_page_skills.bind(-1),false,23)
	ArtUI.button(_gear,Rect2(781,181,61,44),"→",_page_skills.bind(1),false,23)
	ArtUI.label(_gear,Rect2(684,181,97,44),"%02d   /   %02d"%[_skill_page+1,pages],21,LIGHT,"latin",CENTER)
	var i := 0
	for id in ids.slice(_skill_page*12,_skill_page*12+12):
		var ability := _skill(id)
		var slot := _kit().skills.find(id) as int
		var b := ArtUI.button(_gear,Rect2(212*(i%4),233+90*(i/4),205,82),"",_choose_item.bind(id))
		ArtUI.style(b,false,slot >= 0)
		_draw_glyph(b,id,Rect2(7,6,50,50),CYAN if slot >= 0 else DIM)
		ArtUI.label(b,Rect2(69,10,118,30),ability.name,17,LIGHT,"bold")
		ArtUI.label(b,Rect2(69,42,129,28),"%.1fs · 载重 %d"%[ability.cd,Arsenal.rules().skill_weight[id]],14,DIM)
		if slot >= 0:
			ArtUI.label(b,Rect2(157,3,39,22),_key("skill"+str(slot+1)),15,CYAN,"bold",RIGHT)
		_inspect_button(b,id)
		i += 1
	ArtUI.label(_gear,Rect2(0,506,842,31),"点图标看详情，点名称装入或交换。点击上方金色槽位可查看驾驶员技和终极技。",15,DIM)


func _page_skills(dir:int) -> void:
	_skill_page += dir
	_build_gear()


func _draw_modules() -> void:
	ArtUI.clear(_details)
	var ids := SortieLoadout.MODULES.keys()
	var slots:Array = _kit().modules
	ArtUI.label(_details,Rect2(0,0,330,39),"自动触发",22,GOLD,"bold")
	ArtUI.label(_details,Rect2(0,52,330,105),"选择一个槽位，再点击模块装入。每个模块占用载重，无需额外按键。",17,LIGHT,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	ArtUI.button(_gear,Rect2(719,0,125,46),"卸下",_remove_ammo).disabled = slots[_active]==""
	for i in 2:
		var id:String = slots[i]
		var b := ArtUI.button(_gear,Rect2(i*422,64,414,82),"",_pick_slot.bind(i))
		ArtUI.style(b,false,_active==i)
		ArtUI.label(b,Rect2(19,0,67,82),"0%d"%(i+1),29,CYAN,"italic")
		if id!="":
			ArtUI.skill_image(b,Rect2(76,22,38,38),id)
		ArtUI.label(b,Rect2(128,0,276,82),SortieLoadout.MODULES[id][0] if id!="" else "+   空位",19,LIGHT,"bold")
	for i in ids.size():
		var id:String = ids[i]
		var meta:Array = SortieLoadout.MODULES[id]
		var b := ArtUI.button(_gear,Rect2(422*(i%2),168+117*(i/2),414,106),"",_choose_item.bind(id))
		ArtUI.style(b,false,id in slots)
		_draw_glyph(b,id,Rect2(13,24,58,58),CYAN if id in slots else DIM)
		ArtUI.label(b,Rect2(88,12,195,32),meta[0],20,LIGHT,"bold")
		ArtUI.label(b,Rect2(267,12,129,32),"载重 %d"%Arsenal.rules().module_weight[id],16,CYAN,"bold",RIGHT)
		ArtUI.label(b,Rect2(88,49,309,53),meta[1],15,DIM,"",HORIZONTAL_ALIGNMENT_LEFT,true)


func _draw_roster() -> void:
	var pilots:Array[Dictionary] = []
	for p in _reg.pilots:
		if _mode != "local" and not _store.is_pilot_owned(p.id):
			continue
		if _filter == 0 or SortieLoadout.chassis(p) == ["","light","medium","heavy"][_filter]:
			pilots.append(p)
	_filters(["全部","轻型","中型","重型"],pilots.size(),69)
	var start := _page * PAGE_SIZE
	for i in mini(PAGE_SIZE,pilots.size()-start):
		var p := pilots[start+i]
		var b := ArtUI.button(_gear,Rect2(212*(i%4),135+121*(i/4),205,112),"",_choose_pilot.bind(str(p.id)))
		ArtUI.style(b,false,p.id == _kit().pid)
		ArtUI.image(b,Rect2(8,16,80,80),ArtUI.avatar(p.id))
		ArtUI.label(b,Rect2(98,14,102,29),ArtUI.short_name(p),16,LIGHT,"bold")
		ArtUI.label(b,Rect2(98,44,102,25),SortieLoadout.CHASSIS_NAMES[SortieLoadout.chassis(p)],15,CYAN)
		ArtUI.label(b,Rect2(98,69,102,23),p.passive.name,14,DIM)
		b.tooltip_text = str(p.name)+" · "+str(p.passive.description)
	if pilots.is_empty():
		ArtUI.label(_gear,Rect2(0,240,842,52),"尚未获得此类型的驾驶员",20,DIM,"",CENTER)
	ArtUI.label(_gear,Rect2(0,500,842,36),"选择驾驶员后可继续调整弹药，双方允许选用同一人。" if _mode == "local" else "可使用该驾驶员的专属弹，以及已拥有的神铸专武。",16,DIM)
	_describe(_kit().pid)


func _choose_pilot(pid:String) -> void:
	_seats[_seat] = _select_kit(pid,_seat)
	_switch_seat(_seat)


func _show_keys() -> void:
	_key_before = _keys.duplicate()
	_key_panel = ArtUI.layer(self,BOUNDS)
	_key_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_refresh_keys()


func _refresh_keys() -> void:
	ArtUI.clear(_key_panel)
	ArtUI.box(_key_panel,BOUNDS,Color(INK,0.98))
	ArtUI.label(_key_panel,Rect2(60,27,302,58),"自定义键位",32,LIGHT,"bold")
	ArtUI.label(_key_panel,Rect2(265,29,410,57),"CONTROLS",20,GOLD,"italic")
	ArtUI.button(_key_panel,Rect2(1052,34,165,48),"恢复默认",_reset_keys)
	var headers := ["移动与瞄准", "弹药快捷键", "辅助与大招"]
	var cols := [0,9,18]
	var actions := SortieLoadout.ACTIONS.keys()
	for col in 3:
		var x := 60+col*395
		ArtUI.label(_key_panel,Rect2(x,99,360,35),headers[col],19,CYAN,"bold")
		for row in (8 if col == 2 else 9):
			var action:String = actions[cols[col]+row]
			var b := ArtUI.button(_key_panel,Rect2(x,145+row*50,366,44),"",_capture_key.bind(action))
			ArtUI.style(b,false,_editing == action)
			ArtUI.label(b,Rect2(17,0,159,44),SortieLoadout.ACTIONS[action],16,LIGHT,"bold")
			ArtUI.label(b,Rect2(175,0,174,44),"按下新键…" if _editing == action else _key(action),18,GOLD,"bold",RIGHT)
	var instructions := "点击任一操作后按新键。\n如按键已占用，将交换两个键位。\nEsc 取消录入或返回。"
	ArtUI.label(_key_panel,Rect2(851,546,367,64),instructions,13,DIM,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	ArtUI.box(_key_panel,Rect2(60,610,1158,1),LINE)
	ArtUI.label(_key_panel,Rect2(60,628,715,58),"同机双人共用一套键位。力度控制仅在回合制中生效。",16,DIM)
	ArtUI.button(_key_panel,Rect2(862,630,142,54),"放弃修改",_hide_keys.bind(false))
	ArtUI.button(_key_panel,Rect2(1026,630,189,54),"保存键位",_hide_keys.bind(true),true,18)


func _reset_keys() -> void:
	_editing = ""
	_keys = SortieLoadout.default_keys()
	_refresh_keys()


func _capture_key(action:String) -> void:
	_editing = action
	_refresh_keys()


func _hide_keys(save:bool) -> void:
	_editing = ""
	if save:
		_file.set_value("keyboard","bindings",_keys.duplicate())
		if _file.save(SortieLoadout.PATH) != OK:
			ArtUI.label(_key_panel,Rect2(350,35,680,44),"无法保存键位，请检查存储空间。",16,GOLD)
			return
	else:
		_keys = _key_before
	_key_panel.queue_free()
	_key_panel = null
	_build_gear()


func _input(event:InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var code:int = event.keycode
	if code == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _frame_panel:
			_close_frames()
		elif _editing != "":
			_editing = ""
			_refresh_keys()
		elif _key_panel:
			_hide_keys(false)
		else:
			_back()
	elif _key_panel and not _editing.is_empty():
		get_viewport().set_input_as_handled()
		if SortieLoadout.bind_key(_keys,_editing,code):
			_editing = ""
			_refresh_keys()


func _back() -> void:
	hide()
	queue_free()
	cancelled.emit()


func _confirm() -> void:
	_update_weight()
	if _save.disabled:
		return
	var presets:Dictionary = _store.profile.sorties.duplicate(true)
	var frames:Dictionary = _store.profile.frames.duplicate(true)
	for seat in _drafts.values():
		if Arsenal.cost(seat,_mode=="local",_mods) > Arsenal.capacity(seat.frame,seat.rank,_mods):
			continue
		var preset := {"ammo":SortieLoadout.trim_ammo(seat.ammo),"skills":seat.skills,"modules":seat.modules}
		if _mode == "local":
			for key in preset:
				_file.set_value(seat.section,key,preset[key])
		else:
			presets[seat.section] = preset
	for i in _seats.size():
		var seat := _seats[i]
		if _mode == "local":
			_file.set_value(SortieLoadout.kit_section(seat.pid,i),"frame",seat.frame)
		else:
			frames[seat.pid] = seat.frame
	if _mode!="workshop":
		_file.set_value("device","live_soil",bool(_cfg.live_soil))
	if _file.save(SortieLoadout.PATH) != OK:
		_bottom_hint.text = "整备保存失败，请检查存储空间并重试。"
		return
	if _mode != "local":
		_store.profile.sorties = presets
		_store.profile.frames = frames
		if not _store.save_profile():
			_bottom_hint.text = "无法写入存档，请检查存储空间。"
			return
	var player := _seats[0]
	_cfg.chassis = player.frame
	_cfg.modules = player.modules
	_cfg.player_pilot_id = player.pid
	_cfg.loadout = SortieLoadout.trim_ammo(player.ammo)
	_cfg.skills = player.skills
	_cfg.keys = _keys
	_cfg.exclusive_active = ArtUI.exclusive_id(_reg.get_pilot(player.pid)) in _cfg.loadout
	if _mode == "local":
		_cfg.enemy_pilot_id = _seats[1].pid
		_cfg.enemy_loadout = SortieLoadout.trim_ammo(_seats[1].ammo)
		_cfg.enemy_skills = _seats[1].skills
		_cfg.enemy_chassis = _seats[1].frame
	hide()
	queue_free()
	confirmed.emit(_cfg)


func _draw_glyph(host:Node, id:String, rect:Rect2, color:Color) -> void:
	var back:=ArtUI.box(host,rect,Color(color,.065))
	ArtUI.box(back,Rect2(0,rect.size.y-2,rect.size.x,2),Color(color,.36))
	ArtUI.skill_image(back,Rect2(Vector2.ZERO,rect.size).grow(-5),id,_pilot())
