class_name BattleDeck
extends Control

const R := Rect2(0,0,1280,720)
const L := ArtUI.LIGHT
const G := ArtUI.GOLD
const C := ArtUI.OCEAN
const D := ArtUI.DIM
const K := ArtUI.INK
const RED := Color("#ff927a")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT

var b: BattleController
var pause_panel: Control
var pointers:Dictionary = {}
var _stats:Array[Dictionary] = []
var _pilots:Array[DriverDoll] = []
var _top:Control
var _warning:Control
var _air_label:Label
var _air_status:Label
var _air_meter:ColorRect
var _bar:Control
var _gun_name:Label
var _gun_meta:Label
var _gate:ColorRect
var _angle:Label
var _power:ColorRect
var _level:Label
var _strength:Label
var _hint:Label
var _stage:Label
var _wind:Label
var _breach_tip:=false
var _msg:Label
var _notice:Control
var _fade:Tween
var _pause_button:Button
var _portrait_target:TankUnit
var _simulated_rival:=false
var _rack:Control
var _ammo:Array[Dictionary] = []
var _rack_seat:=0
var _skill:Array[Dictionary] = []
var _shortcuts:Dictionary={}
var _last_gun:=""
var _normal_hint:=""
var _stick:TouchPad
var _touch := false
var _folded := false
var _last_clock := -1
var _result:Control
var _abort:Control
var _time_label:Label
var _core_meter:Label
var _goal_meter:Label
var _score:Label
var _secondary:Label
var _last_visual := -1.0
var _shown_state := -1
var _shown_p1 := true
var _shown_buried := false
var _showing_story := false
var _meter:Button
var _frame_log:=preload("res://scripts/FrameLog.gd").new()
var _frame_panel:Control
var _times:Array[float] = []
var _window := 0.
var _last_tick := 0
var _auto_detail := true
var _base_resolution:=false
var _prefer_540p:=false
var _compact:=false
var _resolution_button:Button
var _resolution_at:=Vector2i.ZERO
var _slow_frames := 0
var _detail_button:Button


static var _auto_light := false


static func can_limit_fill(size_px:Vector2i)->bool:
	return size_px.x>=1600 and size_px.y>=900

const DESIGN_SIZE:=Vector2i(1280,720)
const ECONOMY_SIZE:=Vector2i(960,540)
const ECONOMY_SCALE:=Vector2(.75,.75)

func _sync_resolution()->void:
	var window:=get_window()
	if not window or window!=get_tree().root or not b: return
	_resolution_at=window.size
	var supported:=window.content_scale_size==(ECONOMY_SIZE if _compact else DESIGN_SIZE) and is_equal_approx(window.content_scale_factor,1.) and window.content_scale_mode==(Window.CONTENT_SCALE_MODE_VIEWPORT if _base_resolution or _compact else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS)
	var smaller:=_prefer_540p and _resolution_at.x>ECONOMY_SIZE.x and _resolution_at.y>ECONOMY_SIZE.y
	var limit:=not smaller and b.terrain.quality==0 and can_limit_fill(_resolution_at)
	if is_instance_valid(_resolution_button):
		_resolution_button.disabled=not supported
	if not supported or (limit==_base_resolution and smaller==_compact): return
	_base_resolution=limit
	_compact=smaller


	window.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT if limit or smaller else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_size=ECONOMY_SIZE if smaller else DESIGN_SIZE
	b.camera.zoom=ECONOMY_SCALE if smaller else Vector2.ONE
	b.hud_layer.scale=b.camera.zoom
	_reset_meter()
	if is_instance_valid(_detail_button): _detail_button.text=_detail_title()
	if is_instance_valid(_resolution_button): _resolution_button.text=_resolution_title()

func _resolution_title()->String:
	if _prefer_540p and not _compact: return "画面已小于 540p  ·  取消限制"
	return "画面上限  ·  540p" if _compact else "限制至 540p  ·  关"

func _toggle_resolution()->void:
	_prefer_540p=not _prefer_540p
	_sync_resolution()
	_save_settings()
	_build_pause()

func restore_resolution()->void:
	if not (_base_resolution or _compact): return
	var window:=get_window()
	if _compact:
		if is_instance_valid(b.camera): b.camera.zoom=Vector2.ONE
		if is_instance_valid(b.hud_layer): b.hud_layer.scale=Vector2.ONE
		if window and window.content_scale_size==ECONOMY_SIZE: window.content_scale_size=DESIGN_SIZE
	if window and window.content_scale_mode==Window.CONTENT_SCALE_MODE_VIEWPORT:
		window.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	_base_resolution=false
	_compact=false

func _exit_tree()->void:
	restore_resolution()

func _sync_crop()->void:
	if not _bar: return
	if _touch or not _bar.is_visible_in_tree() or not b.hud_layer.visible:
		b.terrain.viewport_floor(Terrain2D.GRID_H)
		return


	var origin_y:float=-b.get_viewport().canvas_transform.origin.y/b.camera.zoom.y
	b.terrain.viewport_floor(ceili(maxf(origin_y,b.camera.position.y))+553)

func _process(_dt:float) -> void:
	if get_window().size!=_resolution_at: _sync_resolution()
	_sync_crop()
	if not b or b.paused or b.state==BattleController.BattleState.GAME_OVER:
		_last_tick = 0
		return
	var now := Time.get_ticks_usec()
	if _last_tick>0:
		var frame := (now-_last_tick)*.000001

		if frame>0.:
			_sample_frame(frame)
	_last_tick = now

func _sample_frame(frame:float) -> void:
	_frame_log.record(b,frame)
	_times.append(frame)
	_window+=frame
	_slow_frames+=int(frame>1./28.)
	while _times.size()>1 and _window-_times.front()>=3.:
		var dropped:float=_times.pop_front()
		_slow_frames-=int(dropped>1./28.)
		_window-=dropped


	if _auto_detail and b.terrain.quality>0 and _window>=1.25 and _times.size()>=5 and _slow_frames*3>=_times.size()*2:
		_auto_light=true
		b.terrain.set_detail(false)
		_sync_resolution()
		if is_instance_valid(_detail_button): _detail_button.text=_detail_title()
		_reset_meter()

func _detail_title()->String:
	if _base_resolution: return "环境特效  ·  轻量 720p"
	return "环境特效  ·  "+("精细" if b.terrain.quality>0 else "轻量")+(" 540p" if _compact else "")

func _reset_meter()->void:
	_times.clear()
	_window=0.
	_slow_frames=0
	_last_tick=0

func show_framerate() -> void:
	if not is_instance_valid(_meter):
		return
	if _window<.35:
		_meter.text = "查看帧率记录"
	else:
		var samples:=_times.duplicate()
		samples.sort()
		var p95:float=samples[ceili(samples.size()*.95)-1]
		_meter.text = "%.0f FPS    /    P95 %.1f ms    ·    详情"%[samples.size()/_window,p95*1000.]
	_last_tick = 0

static func use_adaptive(config:ConfigFile) -> bool:
	return bool(config.get_value("device","auto_detail",not config.has_section_key("device","detail")))

static func use_rich(config:ConfigFile) -> bool:
	return not _auto_light if use_adaptive(config) else bool(config.get_value("device","detail",true))

func build(battle:BattleController,config:ConfigFile) -> void:
	b = battle
	size = R.size
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	theme = Theme.new()
	theme.default_font = load("res://assets/type/Body.otf")
	_touch = not b.local and SortieLoadout.use_touch(config)
	b.reset_on_move = bool(config.get_value("device","cancel_on_move",false))
	_folded = bool(config.get_value("device","folded",false))
	_auto_detail=use_adaptive(config)
	_prefer_540p=bool(config.get_value("device","cap_540p",false))
	_sync_resolution()
	_top = ArtUI.layer(self,R)
	_build_top()
	_bar = ArtUI.layer(self,R)
	_build_bar()
	_build_notice()
	if b.terrain.soil:
		_build_air_warning()
	pause_panel = ArtUI.layer(self,R)
	pause_panel.mouse_filter = MOUSE_FILTER_STOP
	pause_panel.hide()
	_build_pause()
	if b.mode=="story" and b._external_config.has("intro"):
		_showing_story = true
		b.paused = true
		for layer in [b.terrain,b.units_layer,b.projectiles_layer,b.vfx_layer]:
			layer.process_mode = Node.PROCESS_MODE_DISABLED
		pause_panel.show()
		_story_card()

func _key(action:String) -> String:
	var binding:=int(b.keys.get(action,0))
	if not _shortcuts.has(binding):
		_shortcuts[binding]=SortieLoadout.key_label(binding)
	return _shortcuts[binding]

func _show_identity(ui:Dictionary,obj:TankUnit,simulated:bool) -> void:
	var face:Texture2D=obj.pilot_data.get("portrait")
	ui.face.texture=face if face else ArtUI.avatar(obj.pilot_data.id)
	var nameplate:Label=ui.name
	var title:=("模拟·" if simulated else "")+ArtUI.short_name(obj.pilot_data)
	if obj.is_boss and b.front.boss_spec: title=b.front.boss_spec.name
	var family:=nameplate.get_theme_font("font")
	var px:=16 if simulated else 18


	while px>14 and family.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>nameplate.size.x-1.:
		px-=1
	nameplate.add_theme_font_size_override("font_size",px)
	nameplate.text=title

func _build_top() -> void:
	_simulated_rival=b.mode=="campaign" and b.tanks[0].pilot_data.id==b.tanks[1].pilot_data.id
	ArtUI.fade(_top,Rect2(0,0,1280,145),[Color(K,.99),Color(K,.78),Color(K,0)],[0,.50,1],true)
	for i in 2:
		var x := 24 if i==0 else 860
		var color := C if i==0 else RED
		var picture := ArtUI.image(_top,Rect2(x,17,64,64),null)
		var seat := ("P%d"%[i+1]) if b.local else ("YOU" if i==0 else "CPU")
		ArtUI.box(_top,Rect2(x,79,64,3),color)
		ArtUI.label(_top,Rect2(x+78,13,42,32),seat,19,color,"italic")
		var simulated:=i==1 and _simulated_rival
		if simulated: picture.modulate=Color(.55,.83,1.)
		var pilot := ArtUI.label(_top,Rect2(x+119,12,115,34),"",18,L,"bold")
		var hp := ArtUI.label(_top,Rect2(x+237,12,97,34),"",19,L,"italic",RIGHT)
		ArtUI.box(_top,Rect2(x+78,49,256,10),Color("#203545"))
		var bar := ArtUI.box(_top,Rect2(x+78,49,256,10),color)
		var shield := ArtUI.box(_top,Rect2(x+78,62,256,3),G)
		var sub := ArtUI.label(_top,Rect2(x+78,65,195,27),"",14,D)
		var shield_hp:=ArtUI.label(_top,Rect2(x+270,65,64,27),"",15,C,"bold",RIGHT)
		_stats.append({"bar":bar,"shield":shield,"shield_hp":shield_hp,"hp":hp,"name":pilot,"face":picture,"sub":sub})
		_show_identity(_stats[i],b.player_tank if i==0 else b.enemy_tank,simulated)
	_portrait_target=b.enemy_tank
	_pause_button = ArtUI.button(_top,Rect2(1211,21,52,51),"Ⅱ",b.toggle_pause,false,21)
	_stage = ArtUI.label(_top,Rect2(405,11,472,31),"",18,G,"bold",CENTER)
	_wind = ArtUI.label(_top,Rect2(440,40,400,34),"",18,L,"bold",CENTER)
	_time_label = ArtUI.label(_top,Rect2(401,71,480,24),"",15,C,"bold",CENTER)
	if b.wave>0:
		_score = ArtUI.label(_top,Rect2(25,90,162,28),"",15,G,"bold")
		_core_meter=ArtUI.label(_top,Rect2(188,90,215,28),"",15,C,"bold")
		_goal_meter=ArtUI.label(_top,Rect2(872,90,386,28),"",15,G,"bold",RIGHT)

func _driver(host:Control,seat:int,rect:Rect2) -> void:
	var pilot := DriverDoll.new()
	ArtUI.place(host,pilot,rect)
	pilot.setup(b.tanks[seat].pilot_data)
	_pilots.append(pilot)

func _build_bar() -> void:
	ArtUI.clear(_bar)
	_pilots.clear()
	_ammo.clear()
	_skill.clear()
	_last_gun=""
	_normal_hint=""
	_stick = null
	if _touch:
		_stick = TouchPad.new()
		ArtUI.place(_bar,_stick,R)
		_stick.setup(b,self)
		_driver(_bar,0,Rect2(338,557,151,151))
		_pilots[0].visible = not _folded
		return
	ArtUI.box(_bar,Rect2(0,550,1280,170),Color("#07121f"))
	ArtUI.fade(_bar,Rect2(0,530,1280,22),[Color(K,0),Color(K,.77)],[0,1],true)
	ArtUI.box(_bar,Rect2(0,550,1280,1),Color("#597386"))
	for x in [161,388,1002 if not b.local else 1106]:
		ArtUI.box(_bar,Rect2(x,565,1,138),ArtUI.LINE)
	ArtUI.fade(_bar,Rect2(0,551,160,169),[Color("#25617488"),Color(K,0)],[0,1],true)
	_driver(_bar,0,Rect2(1,552,158,158))
	if b.local:
		ArtUI.fade(_bar,Rect2(1107,551,173,169),[Color("#73383b88"),Color(K,0)],[0,1],true)
		_driver(_bar,1,Rect2(1113,552,158,158))
	var x := 180
	_angle = ArtUI.label(_bar,Rect2(x,555,188,51),"",31,L,"bold")
	_strength = ArtUI.label(_bar,Rect2(x,604,188,28),"",16,G,"bold")
	ArtUI.box(_bar,Rect2(x,638,185,8),ArtUI.LINE)
	_power = ArtUI.box(_bar,Rect2(x,638,185,8),G)
	_hint = ArtUI.label(_bar,Rect2(x,653,208,49),"",14,D,"bold")
	_rack = ArtUI.layer(_bar,Rect2(403,561,699 if b.local else 590,80))
	if b.local:
		_gun_name = ArtUI.label(_bar,Rect2(410,646,226,49),"",20,G,"bold")
		_gun_meta = ArtUI.label(_bar,Rect2(626,646,467,49),"",17,L,"bold",RIGHT)
	else:


		var strip:=Rect2(403,649,582,55)
		var plates:=ArtUI.layer(_bar,strip)
		var glyphs:=ArtUI.layer(_bar,strip)
		var names:=ArtUI.layer(_bar,strip)
		var bindings:=ArtUI.layer(_bar,strip)
		var timers:=ArtUI.layer(_bar,strip)
		for i in b.skills.size():
			var id := b.skills[i]
			var left := i*98
			ArtUI.box(plates,Rect2(left,0,92,55),Color("#192f4266"))
			var tone := G if i>=4 else C
			var mark:=ArtUI.skill_image(glyphs,Rect2(left+5,20,29,29),id,b.player_tank.pilot_data)
			mark.visible=id!=""
			var name_label:=ArtUI.label(names,Rect2(left+36,0,53,26),b.skill_info(id).short if id!="" else "—",15,L,"bold",CENTER)
			var binding:=_key("skill"+str(i+1))
			ArtUI.label(bindings,Rect2(left+1,0,37,20),binding,14 if binding.length()<=2 else 11,tone,"bold",CENTER)
			var status:=ArtUI.label(timers,Rect2(left+36,24,53,26),"",13,D,"bold",CENTER)
			var line := ArtUI.box(plates,Rect2(left,52,92,3),tone)
			_skill.append({"status":status,"line":line,"id":id,"icon":mark,"label":name_label,
				"length":maxf(.1,float(b.skill_info(id).cd)) if id!="" else 1.})
		_gun_name = ArtUI.label(_bar,Rect2(1021,562,244,36),"",22,L,"bold")
		_gun_meta = ArtUI.label(_bar,Rect2(1022,596,244,29),"",15,C,"bold")
		ArtUI.box(_bar,Rect2(1022,632,232,6),ArtUI.LINE)
		_gate = ArtUI.box(_bar,Rect2(1022,632,232,6),C)
		_level = ArtUI.label(_bar,Rect2(1022,648,236,34),"",18,G,"bold")
		_secondary = ArtUI.label(_bar,Rect2(1022,678,246,26),"",14,D)
	refresh_slots()

func refresh_slots() -> void:

	_last_visual=-1.
	if _touch or not _rack:
		return


	var owner:=b.active().get_instance_id()
	if owner==_rack_seat and _ammo.size()==9:
		var loadout:=b.slots_now()
		var same:=true
		for i in 9:
			if _ammo[i].id!=(loadout[i] if i<loadout.size() else ""):
				same=false
				break
		if same:
			for i in 9:
				var slot:=_ammo[i]
				var lit:=i==b.selected_shell_index and not b.magazine().reserve
				if slot.line.visible==lit: continue
				slot.line.visible=lit
				slot.bg.color=Color("#334f58") if lit else Color("#16283b")
				slot.key.add_theme_color_override("font_color",G if lit else D)
				slot.qty.add_theme_color_override("font_color",G if lit else D)
			return
	_rack_seat=owner
	ArtUI.clear(_rack)
	_ammo.clear()
	var width := 77 if b.local else 65


	var plates:=ArtUI.layer(_rack,Rect2(Vector2.ZERO,_rack.size))
	var icons:=ArtUI.layer(_rack,Rect2(Vector2.ZERO,_rack.size))
	var digits:=ArtUI.layer(_rack,Rect2(Vector2.ZERO,_rack.size))
	for i in 9:
		var selected := i==b.selected_shell_index and not b.magazine().reserve
		var id:String = b.slots_now()[i] if i<b.slots_now().size() else ""
		var x:=i*width
		var bg:=ArtUI.box(plates,Rect2(x,0,width-5,80),Color("#334f58") if selected else Color("#16283b" if not id.is_empty() else "#0d1b29"))
		var icon:TextureRect
		if not id.is_empty():
			var record:=b._lookup_shell_or_weapon(id)
			var r:=Rect2(x+(width-53)*.5,8,49,49)
			if record.get("model"):
				icon=ArtUI.image(icons,r,record.model,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
			else:
				icon=SortieLoadout.shell_image(icons,r,b._reg(),b.active().pilot_data,record.get("template",id))
		var tone := G if selected else D
		var key:=ArtUI.label(digits,Rect2(x+4,-1,width-10,21),_key("ammo"+str(i+1)),14,tone if id!="" else Color("#516477"),"bold")
		var qty := ArtUI.label(digits,Rect2(x+2,50,width-10,24),"",15,tone,"bold",CENTER)
		var line:=ArtUI.box(plates,Rect2(x,0,width-5,2),G)
		line.visible=selected
		var fill := ArtUI.box(plates,Rect2(x,77,0,3),C)
		_ammo.append({"id":id,"key":key,"line":line,"bg":bg,"icon":icon,"qty":qty,"fill":fill,"width":width-5})

func _build_air_warning() -> void:
	_warning=ArtUI.layer(self,Rect2(395,120 if not b.wave else 146,490,53))
	ArtUI.box(_warning,Rect2(0,0,490,53),Color("#160f1af7"))
	ArtUI.box(_warning,Rect2(0,0,4,53),RED)
	_air_label=ArtUI.label(_warning,Rect2(20,1,245,48),"",18,RED,"bold")
	_air_status=ArtUI.label(_warning,Rect2(259,1,211,48),"",17,G,"bold",RIGHT)
	_air_meter=ArtUI.box(_warning,Rect2(0,50,490,3),RED)
	_warning.hide()

func _air_warning(t:TankUnit) -> void:
	var visible_now := t.buried and b.state==BattleController.BattleState.PLAYER_TURN
	_warning.visible=visible_now
	if not visible_now:
		return
	_notice.hide()
	var cost := maxi(1,ceili(t.max_hp*.05))
	_air_label.text="缺氧    每回合 −%d  生命"%cost if b.local else "缺氧    每秒 −%d  生命"%cost
	var key := "点击开火" if _touch else _key("fire")
	var gate := b.escape_delay()
	_air_status.text="装填中    %.1f 秒"%(ceilf(gate*10.0-1e-8)/10.0) if gate>0.0 and not b.local else key+"    爆破脱困"
	if b.needs_fire_release(): _air_status.text="松手后再点爆破" if _touch else "松开后再按一次爆破"
	elif b.waiting_fire(): _air_status.text="保持按住    %.1f 秒"%(ceilf(gate*10.-1e-8)*.1)
	_air_meter.size.x=490.0 if b.local else 490.0*(1.0-t.air_clock)

func _build_notice() -> void:
	_notice = ArtUI.layer(self,Rect2(417,142 if b.wave else 112,446,43))
	ArtUI.fade(_notice,Rect2(0,0,446,43),[Color(K,0),Color(K,.93),Color(K,.93),Color(K,0)],[0,.14,.86,1])
	_msg = ArtUI.label(_notice,Rect2(20,0,406,43),"",18,G,"bold",CENTER)
	_notice.hide()

func notify(message:String,breach_hint:=false,hold:=1.55) -> void:
	if not is_instance_valid(_notice):
		return
	if _fade:
		_fade.kill()
	_breach_tip=breach_hint
	_msg.text = message
	_notice.show()
	_notice.modulate.a = 1.0
	_fade = create_tween()
	_fade.tween_interval(hold)
	_fade.tween_property(_notice,"modulate:a",0.0,0.28)

func react(t:TankUnit,action:String) -> void:
	var i := 0 if t.is_player else 1
	if i < _pilots.size():
		_pilots[i].react(action)

func _sync_stats() -> void:

	if _portrait_target!=b.enemy_tank:
		_portrait_target=b.enemy_tank
		_show_identity(_stats[1],_portrait_target,_simulated_rival)
	for i in 2:
		var obj:TankUnit = b.player_tank if i==0 else b.enemy_tank
		var ui:Dictionary = _stats[i]
		ui.hp.text = "%d / %d"%[obj.hp,obj.max_hp]
		ui.shield_hp.text = "盾 %d"%obj.shield if obj.shield>0 else ""
		ui.bar.size.x = 256.0*obj.hp/maxi(obj.max_hp,1)
		ui.shield.size.x = 256.0*minf(1.0,obj.shield/60.0)
		var role:String = SortieLoadout.CHASSIS_NAMES[obj.chassis_id] if i==0 or b.local else Frontier.ROLES[obj.role]
		if i==1 and _simulated_rival: role="模拟车"
		if b.wave and obj==b.expedition.elite: role="精英"+role
		var line:=role+"   /   "+str(obj.pilot_data.vehicle)
		var tint:=D
		if i==1 and not b.local and obj.is_alive() and obj.is_charging:
			var brain:Dictionary=b.brains.get(obj,{})
			if brain.get("lock",0.)>0:
				line="备射   /   "+str(brain.get("ammo_name","")).left(9)
				tint=G
		elif obj.emp_turns>0 or obj.frost_turns>0 or obj.is_wet:
			var effects:=PackedStringArray()
			if obj.emp_turns>0: effects.append("电磁干扰")
			if obj.frost_turns>0: effects.append("冻结减速")
			if obj.is_wet: effects.append("浸水")
			line=" · ".join(effects)
			tint=C
		ui.sub.text=line
		if ui.get("sub_tint",D)!=tint:
			ui.sub.add_theme_color_override("font_color",tint)
			ui.sub_tint=tint
	var map_name:String = b._reg().get_map(b.current_map_id).name
	var title:String = {"quick":"实时对战","campaign":b.stage.get("name","战役"),"story":b._external_config.get("story_title","外传"),"local":"同机双人","endless":"永夜远征   %02d"%b.wave}.get(b.mode,"实时对战")
	_stage.text = "社区    /    %02d    /    %s"%[b.wave,str(b.community.title).left(12)] if b.community else "%s   /   %s"%[title,map_name]
	_wind.text = "静风    0.0 m/s" if absf(b.wind)<.05 else "风向   %s   %.1f m/s"%["→" if b.wind>0 else "←",absf(b.wind)]
	_wind.add_theme_color_override("font_color",G if absf(b.wind)>3.7 else L)
	for pilot in _pilots:
		pilot.wind=b.wind
	if b.local:
		_time_label.text = "第 %d 轮    ·    P%d %s"%[b.round_number,1 if b.p1_turn else 2,"操作中" if b.state==0 else "射击中"]
	else:
		_time_label.text = "%02d:%02d     ·     敌方剩余 %d"%[int(b.elapsed)/60,int(b.elapsed)%60,b.alive_enemies()]
		if b._wind_timer<2:
			_time_label.text += "    ·    风向将变"
		if b.wave:
			_score.text = "废铁  %d   +%d"%[int(b.mods.get("scrap",0)),b.scrap]
			_core_meter.text=b.expedition.title()
			_goal_meter.text=b.expedition.objective()

func sync() -> void:
	if b.state==BattleController.BattleState.GAME_OVER:
		return
	var t := b.active()

	if _breach_tip and b._is_charging:
		_notice.hide()
		_breach_tip=false
	if _warning:
		_air_warning(t)
	react(t, "charge" if b._is_charging else ("move" if b.moving else "idle"))
	if b.local:
		react(b.enemy_tank if b.p1_turn else b.player_tank,"idle")


	var changed := b.state!=_shown_state or _shown_p1!=b.p1_turn or _shown_buried!=t.buried


	if _touch:
		_stick.queue_redraw()
	else:
		_angle.text = "%s   %.2f°"%["→" if t.aim_angle_deg<=90 else "←",minf(t.aim_angle_deg,180-t.aim_angle_deg)]
		_strength.text = b.strength_text()
		_power.size.x = 185*t.power_ratio if b.local or b._is_charging else 0.
	if not changed and b.elapsed-_last_visual<0.032:
		return
	_shown_state=b.state
	_shown_p1=b.p1_turn
	_shown_buried=t.buried
	_last_visual = b.elapsed
	_sync_stats()
	if _touch: return
	var id := b.current_shell()
	var gun := b.magazine()
	if _normal_hint.is_empty():
		_normal_hint="%s%s 移动    %s%s 调角\n%s 转向    "%[_key("left"),_key("right"),_key("up"),_key("down"),_key("flip")]
		_normal_hint+=("%s%s 力度"%[_key("power_down"),_key("power_up")] if b.local else "%s 取消"%_key("cancel"))
	if t.buried:
		_hint.text = "进气口封闭\n开火消耗本回合" if b.local else "进气口封闭\n按住方向，开火炸出斜坡"
	elif b.can_breach():
		_hint.text = "前方受阻    保持方向\n%s 破障    不消耗弹药"%_key("cancel")
	else:
		_hint.text=_normal_hint
	var equipped:="reserve" if gun.reserve or t.buried else id
	if equipped!=_last_gun:
		_gun_name.text="应急副炮" if gun.reserve or t.buried else b._lookup_shell_or_weapon(id).name
		_last_gun=equipped
	for slot in _ammo:
		var sid:String = slot.id
		if sid.is_empty():
			continue
		var n:int = gun.inventory[sid]
		var cap:Dictionary = gun.specs[sid]
		slot.icon.modulate.a = .32 if n==0 else 1.0
		slot.qty.text = "∞" if n<0 else "×%d"%n
		slot.fill.size.x = slot.width*clampf(gun.clocks[sid]/maxf(0.1,cap.refill_cd),0,1)
	if b.local:
		if t.buried:
			_gun_name.text = "应急副炮"
			_gun_meta.text = "%s  爆破脱困    /    消耗本回合"%_key("fire")
			return
		_gun_meta.text = "行动力 %d%%    /    %s   ·   开炮"%[roundi(t.fuel/t.max_fuel*100),_key("fire")] if b.state==0 else "等待弹道结算…"
		return
	for i in _skill.size():
		var skill:String = b.skills[i]
		var ui := _skill[i]
		var remain:float = b.cooldowns.get(skill,0)
		if skill == "boost" and b._extra_boost:
			remain = 0
		if ui.id!=skill:
			ui.id=skill
			ui.icon.texture=ArtUI.skill_icon(skill,b.player_tank.pilot_data)
			ui.icon.visible=skill!=""
			ui.label.text=b.skill_info(skill).short if skill!="" else "—"
			ui.length=maxf(.1,float(b.skill_info(skill).cd)) if skill!="" else 1.
		var fraction:=clampf(1.-remain/ui.length,0.,1.)
		var status:=""
		if t.buried and skill!="":
			status="封锁"
		elif skill=="ultimate":
			status="已激活" if b._burst_armed else ("" if b.energy>=100 else "%d%%"%int(b.energy))
			fraction=clampf(b.energy*.01,0.,1.)
		elif b.has_effect(skill):
			status="生效中"
		elif skill!="" and remain>0:
			status="%.1fs"%(ceilf(remain*10.)*.1)
		ui.icon.modulate.a=.33 if t.buried else (.57 if remain>0 else 1.)

		ui.status.text="就绪" if status.is_empty() and skill!="" else status
		ui.line.size.x=92.*fraction
	_gate.size.x = 232*clampf(1-gun.gate/maxf(.01,gun.gate_max),0,1)
	_gun_meta.text = "开火冷却  %.1f s"%(ceilf(gun.gate*10.-1e-8)*.1) if gun.gate>0 else "可开火   ·   间隔 %.1f s"%b.shot_interval(id)
	if b.active().buried:
		_gun_name.text = "应急副炮"
		if b.escape_delay()<=0:
			_gate.size.x=232
			_gun_meta.text = "装填就绪    ·    不消耗弹药"
		_level.text = "松手取消等待" if b.waiting_fire() else "%s    爆破脱困"%_key("fire")
		if b.needs_fire_release(): _level.text="先松开    "+_key("fire")
		_secondary.text = "在炮塔上方引爆，清除积沙"
		return
	if b.can_breach():
		_level.text = "松手取消等待" if b.waiting_breach() else "%s    定向破障"%_key("cancel")
		_secondary.text = "保持方向，按住破障等待装填" if gun.gate>0 else "保留正常开火，共用冷却"
		return
	_level.text = "松手开炮" if b._is_charging else "%s    按住蓄力"%_key("fire")
	if b.waiting_fire(): _level.text="松手取消等待"
	elif b.needs_fire_release(): _level.text="松开后再按住蓄力"
	_secondary.text = "数字键切弹    %s / %s 轮换"%[_key("prev"),_key("next")]
	if not gun.reserve:
		var spec:Dictionary = gun.specs[id]
		if spec.refill_cd>0 and gun.inventory[id]<spec.auto_limit:
			_secondary.text = "补弹 %.1fs    /    恢复上限 %d"%[spec.refill_cd-gun.clocks[id],spec.auto_limit]
		elif spec.initial>0 and spec.refill_cd<=0:
			_secondary.text = "仅补给    /    容量 %d"%spec.capacity

func _build_pause() -> void:
	ArtUI.clear(pause_panel)
	var h := pause_panel
	ArtUI.box(h,R,Color(K,.94))
	ArtUI.label(h,Rect2(74,66,751,87),"战斗暂停",50,L,"serif")
	ArtUI.label(h,Rect2(76,158,759,52),"操作与战术   /   "+str(b._reg().get_map(b.current_map_id).name),20,G,"bold")
	var txt := "双方依次操作。每人行动一次后统一变风，双方共用本轮风况。\n移动消耗行动力。下一次轮到你时，自动恢复行动力。\n每回合补弹时钟前进 5 秒，等待不会额外恢复弹药。"
	if not b.local:
		txt = "弹种共用开火冷却，各弹仓独立装填。提前按住，冷却结束才蓄力。\n蓄力时停车，力度到顶后往复变化。松手开炮，取消不耗弹。"
		if _touch:
			txt += "\n左摇杆移动，按右摇杆蓄力，滑动瞄准，拖至 × 取消。\n短按弹药切回上一种，长按后滑到弹种上松手切换。"
		else:
			txt += "\n%s%s 移动    %s%s 调角    %s 转向    %s 蓄力    %s 取消\n轻点微调，按住加速。数字键切弹，%s / %s 轮换弹药。"%[_key("left"),_key("right"),_key("up"),_key("down"),_key("flip"),_key("fire"),_key("cancel"),_key("prev"),_key("next")]
	else:
		txt+="\n%s%s 移动    %s%s 调角    %s 转向    %s / %s 调力度    %s 开火"%[_key("left"),_key("right"),_key("up"),_key("down"),_key("flip"),_key("power_down"),_key("power_up"),_key("fire")]
	ArtUI.label(h,Rect2(78,222,759,149),txt,18,D,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	if not b.local:
		for i in b.skills.size():
			var id := b.skills[i]
			if id.is_empty():
				continue
			var info := b.skill_info(id)
			var row := ArtUI.button(h,Rect2(77,376+40*i,744,38),"",_inspect_skill.bind(id))
			ArtUI.skill_image(row,Rect2(7,5,27,27),id,b.player_tank.pilot_data)
			ArtUI.label(row,Rect2(42,0,126,37),_key("skill"+str(i+1))+"  "+info.name,15,G if i>=4 else C,"bold")
			ArtUI.label(row,Rect2(171,0,512,37),info.desc,15,L)
			ArtUI.label(row,Rect2(686,0,53,37),"详情",15,C,"bold",CENTER)
	ArtUI.label(h,Rect2(77,623,742,62),"风向袋指向下风处。弹道按出膛瞬间的风力计算。\n持续卡顿时，可选轻量特效或限制到 540p。画面会变柔，操作和弹道不变。",15,D,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	ArtUI.button(h,Rect2(852,112,327,59),"继续战斗   ·   Esc",b.toggle_pause,true,20)
	if not b.local:
		ArtUI.button(h,Rect2(852,188,327,54),"切换到键盘" if _touch else "切换到触屏",_toggle_controls)
		ArtUI.button(h,Rect2(852,256,327,54),"自定义触控布局" if _touch else ("移动取消蓄力    ·    开" if b.reset_on_move else "移动取消蓄力    ·    关"),_configure)
		if _touch:
			ArtUI.button(h,Rect2(852,324,327,54),"显示驾驶舱" if _folded else "收起驾驶舱",_toggle_driver)
	_detail_button=ArtUI.button(h,Rect2(852,392,215,54),_detail_title(),_toggle_detail,false,18)
	ArtUI.button(h,Rect2(1076,392,103,54),"自动" if _auto_detail else "手动",_toggle_auto,_auto_detail,17)
	_meter = ArtUI.button(h,Rect2(852,454,327,47),"查看帧率记录",_show_frame_log,false,16)
	_meter.name="FrameMeter"
	show_framerate()
	_resolution_button=ArtUI.button(h,Rect2(852,510,327,48),_resolution_title(),_toggle_resolution,_prefer_540p,17)
	_sync_resolution()
	ArtUI.button(h,Rect2(852,583,327,57),"退出社区试战" if b.community else ("撤退并结束远征" if b.wave>0 else "退出本场"),_confirm_exit)
	ArtUI.label(h,Rect2(795,644,441,46),"社区试战与官方进度独立。" if b.community else ("撤退会丢失本轮强化和废铁。" if b.wave>0 else "退出不会发放本场奖励。"),15,D,"",CENTER)

func _show_frame_log()->void:
	if not b.paused or is_instance_valid(_frame_panel): return
	_frame_panel=_frame_log.open(self)

func _inspect_skill(id:String) -> void:
	var pilot := b.player_tank.pilot_data
	PerformanceSheet.open(self,CombatInfo.skill(id,pilot,b.chassis,b.stars,b.mods),pilot)

func _configure() -> void:
	if _touch:
		pause_panel.hide()
		_notice.hide()
		_stick.edit()
	else:
		b.reset_on_move = not b.reset_on_move
		_save_settings()
		_build_pause()

func _toggle_auto()->void:
	_auto_detail=not _auto_detail
	if _auto_detail: b.terrain.set_detail(not _auto_light)
	_sync_resolution()
	_reset_meter()
	_save_settings()
	_build_pause()

func _toggle_detail() -> void:
	_auto_detail = false
	_reset_meter()
	b.terrain.set_detail(b.terrain.quality==0)
	_sync_resolution()
	_save_settings()
	_build_pause()

func _toggle_driver() -> void:
	_folded = not _folded
	_save_settings()
	_build_bar()
	_sync_crop()
	_build_pause()

func _save_settings() -> void:
	var f := SortieLoadout.read_preferences()
	f.set_value("device","touch",_touch)
	f.set_value("device","folded",_folded)
	f.set_value("device","detail",b.terrain.quality>0)
	f.set_value("device","auto_detail",_auto_detail)
	f.set_value("device","cap_540p",_prefer_540p)
	f.set_value("device","cancel_on_move",b.reset_on_move)
	f.save(SortieLoadout.PATH)

func _toggle_controls() -> void:
	_touch = not _touch
	_save_settings()
	_build_bar()
	_build_pause()

func _confirm_exit() -> void:
	_abort = ArtUI.layer(pause_panel,R)
	_abort.mouse_filter = MOUSE_FILTER_STOP
	ArtUI.box(_abort,R,Color(K,.96))
	ArtUI.label(_abort,Rect2(140,203,1000,112),"退出社区试战？" if b.community else ("结束这轮远征？" if b.wave else "退出这场战斗？"),44,L,"serif",CENTER)
	ArtUI.button(_abort,Rect2(383,389,240,60),"退出",b._emit_return_to_shell)
	ArtUI.button(_abort,Rect2(651,389,240,60),"继续战斗",back,true)

func _story_card() -> void:
	ArtUI.clear(pause_panel)
	var cfg := b._external_config
	ArtUI.box(pause_panel,R,Color(K,.97))
	var art := ArtUI.image(pause_panel,Rect2(555,0,725,720),ArtUI.hero(cfg.player_pilot_id))
	PilotSkin.apply_if_equipped(art,cfg.player_pilot_id)
	ArtUI.fade(pause_panel,Rect2(554,0,725,720),[K,Color(K,0)],[0,0.4])
	ArtUI.label(pause_panel,Rect2(70,139,541,59),b.player_tank.pilot_data.name+"   /   机师外传",18,G,"bold")
	ArtUI.label(pause_panel,Rect2(66,200,576,83),cfg.story_title,45,L,"serif")
	ArtUI.label(pause_panel,Rect2(72,304,518,149),cfg.intro,21,L,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	ArtUI.label(pause_panel,Rect2(72,465,516,39),"复盘挑战    /    战胜"+ArtUI.short_name(b.enemy_tank.pilot_data),19,C,"bold")
	ArtUI.button(pause_panel,Rect2(72,525,241,62),"开始战斗    →",back,true,20)

func back() -> void:
	if is_instance_valid(_frame_panel):
		_frame_panel.queue_free()
		_frame_panel=null
		return
	if _showing_story:
		_showing_story = false
		_build_pause()
	elif is_instance_valid(_stick) and _stick.editing:
		_stick.stop_edit(false)
		return
	elif is_instance_valid(_abort):
		_abort.queue_free()
		_abort = null
	b.toggle_pause()

func _final_stats() -> void:


	_sync_stats()
	_pause_button.hide()
	_bar.hide()
	b.guide.hide()
	_time_label.text = "第 %d 轮  ·  对战结束"%b.round_number if b.local else "%02d:%02d     ·     敌方剩余 %d"%[int(b.elapsed)/60,int(b.elapsed)%60,b.alive_enemies()]
	ArtUI.box(_result,Rect2(0,550,1280,170),Color("#081522"))
	ArtUI.box(_result,Rect2(0,550,1280,1),ArtUI.LINE)
	for i in _pilots.size():
		var doll := _pilots[i]
		doll.reparent(_result,false)
		doll.position = Vector2(65 if i==0 else 1062,555)
		doll.react("idle")
	var entries := [["用时","%02d:%02d"%[int(b.elapsed)/60,int(b.elapsed)%60]]]
	if b.local:
		entries.append_array([["轮数",str(b.round_number)],["胜者","P1" if b.player_tank.is_alive() else "P2"]])
	else:
		entries.append_array([["主炮开火",str(b.controls.shots)],["击破","%d / %d"%[b.tanks.size()-1-b.alive_enemies(),b.tanks.size()-1]]])
	for i in entries.size():
		var x := 234+i*276
		if i>0:
			ArtUI.box(_result,Rect2(x,593,1,81),ArtUI.LINE)
		ArtUI.label(_result,Rect2(x,581,276,36),entries[i][0],17,D,"bold",CENTER)
		ArtUI.label(_result,Rect2(x,613,276,68),entries[i][1],40,G if i==2 else L,"italic",CENTER)

func finish(title:String) -> void:
	var won := b.player_tank.is_alive()
	var color := G if won or b.local else RED
	react(b.player_tank,"win" if won else "lose")
	react(b.enemy_tank,"lose" if won else "win")
	_notice.hide()
	_result = ArtUI.layer(self,R)
	var h := _result
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	_final_stats()
	ArtUI.box(h,Rect2(0,118,1280,342),Color(K,.91))
	if won and not b.local:
		var celebration:Dictionary = b.player_tank.cosmetics.get("victory",{})
		if not celebration.is_empty():
			VictoryVFX.play(h,celebration)
			ArtUI.fade(h,Rect2(196,125,888,319),[Color(K,0),Color(K,.83),Color(K,.83),Color(K,0)],[0.,.24,.76,1.])
	ArtUI.box(h,Rect2(489,157,302,2),color)
	ArtUI.label(h,Rect2(224,170,832,92),title,58,color,"serif",CENTER)
	var caption:String = b._reg().get_map(b.current_map_id).name
	if b.local:
		caption += "    /    第 %d 轮    /    %s"%[b.round_number,ArtUI.short_name(b.player_tank.pilot_data if won else b.enemy_tank.pilot_data)]
	elif b.wave:
		caption += "    /    第 %d 波"%b.wave
		if b.community:
			caption="社区试战    /    %s    /    第 %d 波"%[b.community.title,b.wave]
		elif won:
			caption += "    /    废铁 +%d    /    招募券 +%d"%[b.scrap,EndlessRules.reward(b.wave)]
		else:
			caption+="    /    "+b.expedition.fatal_source
	elif b.mode=="story" and won:
		caption = str(b._external_config.get("outro",""))
	elif b.mode=="campaign" and won:
		caption += "    /    " + "★".repeat(3 if b.player_tank.hp*2>=b.player_tank.max_hp else (2 if b.player_tank.hp*4>=b.player_tank.max_hp else 1))
	if b.mode=="campaign" and won and b.stage.has("outro"):
		ArtUI.label(h,Rect2(134,256,1012,29),caption,17,C,"bold",CENTER)
		ArtUI.label(h,Rect2(108,283,1064,47),b.stage.outro,21,L,"bold",CENTER,true).name="Debrief"
	else:
		ArtUI.label(h,Rect2(160,262,960,70),caption,20,L,"bold",CENTER,true)
	var exit_title := "选择强化" if b.wave and won else ("返回战役" if b.mode=="campaign" else ("返回图鉴" if b.mode=="story" else "返回"))
	if b.community: exit_title="返回创作室" if not won or b.community.last else "波间整备"
	if b.wave and not b.community and not won:
		ArtUI.button(h,Rect2(344,343,260,60),"更换核心",b._emit_return_to_shell,false,20)
		ArtUI.button(h,Rect2(624,343,312,60),"同核心再来一局     →",b.replay_sector,true,20).name="Replay"
		ArtUI.label(h,Rect2(52,409,1176,35),b.expedition.journey(),18,C,"bold",CENTER)
	else:
		ArtUI.button(h,Rect2(484,343,312,60),exit_title+"     →",b._emit_return_to_shell,true,20)
	if b.wave and won:
		ArtUI.label(h,Rect2(112,409,1056,35),b.expedition.recap(),17,C,"bold",CENTER)
	ArtUI.slide(h,9)

func touch(index:int,pos:Vector2,pressed:bool,canceled:=false) -> bool:
	if not _touch or not _stick:
		return false
	return _stick.touch(index,hud_point(pos),pressed,canceled)

func drag(index:int,pos:Vector2) -> bool:
	return _touch and _stick and _stick.drag(index,hud_point(pos))

func hud_point(pos:Vector2)->Vector2:
	return pos/ECONOMY_SCALE if _compact else pos

func reset_touch() -> void:
	pointers.clear()
	if is_instance_valid(_stick):
		_stick.reset_input()
