class_name TouchPad
extends Control


const STOCK := {
	"move":Vector2(137,615),"aim":Vector2(1132,614),
	"cancel":Vector2(1220,451),"ammo":Vector2(794,621),
	"skill0":Vector2(992,665),"skill1":Vector2(992,574),
	"skill2":Vector2(901,574),"skill3":Vector2(901,665),
	"skill4":Vector2(290,574),"skill5":Vector2(290,665)
}
const CYAN := ArtUI.OCEAN
const GOLD := ArtUI.GOLD
const LINE := ArtUI.DIM
const INK := ArtUI.INK
const WHITE := ArtUI.LIGHT
const ALERT := Color("#ff947d")
var b:BattleController
var deck:BattleDeck
var editing := false
var centers:Dictionary = {}
var _fingers:Dictionary = {}
var _press := 0.0
var _wheel := false
var _highlight := -1
var _previous := -1
var _ammo_start := Vector2.ZERO
var _wheel_center := Vector2.ZERO
var _thumb := Vector2.ZERO
var _edit_button := ""
var _edit_offset := Vector2.ZERO
var _original := {}

var _wheel_icons:Dictionary={}


var _origins:=PackedVector2Array()
var _icons:Array[Texture2D]=[]
var _shades:=PackedColorArray()
var _captions:=PackedStringArray()
var _tones:=PackedColorArray()
var _move_id := -1
var _edit_ui:Control
var _font:Font = preload("res://assets/type/DisplaySans.otf")
var _title:Label

func setup(battle:BattleController, hud:BattleDeck) -> void:
	b = battle
	deck = hud
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var f := SortieLoadout.read_preferences()
	centers = STOCK.duplicate()
	for id in STOCK:
		var v:Variant = f.get_value("touch",id,STOCK[id])
		if v is Vector2 and Rect2(0,100,1280,620).has_point(v):
			centers[id] = _bounded(id,v)
	set_process_input(false)
	queue_redraw()

func _radius(id:String) -> float:
	match id:
		"aim":return 93.0
		"move":return 90.0
		"cancel":return 31.0
		"ammo":return 46.0
	return 39.0

func covers_label(bounds:Rect2)->bool:
	for id in centers:
		if bounds.grow(_radius(id)+(23 if id=="cancel" else 6)).has_point(centers[id]):
			return true
	return false


func flight_label(at:Vector2,avoid:=Rect2())->Vector2:
	var origin:=at.clamp(Vector2(40,164),Vector2(1240,508))
	for delta in [0.,-92.,92.,-185.,185.]:
		for i in 9:
			var point:=(origin+Vector2(delta,-32.*i)).clamp(Vector2(40,164),Vector2(1240,508))
			var bounds:=Rect2(point-Vector2(37,27),Vector2(74,37))
			if avoid.has_area() and avoid.intersects(bounds): continue
			if not covers_label(bounds): return point
	return origin

func _bounded(id:String,pos:Vector2) -> Vector2:
	var r := _radius(id)+6
	return pos.clamp(Vector2(r,128+r),Vector2(1280-r,720-r))

func _pick(pos:Vector2) -> String:
	var chosen := ""
	var best := INF
	for id in centers:
		if id=="cancel" and not editing and not b._is_charging and not b.waiting_fire() and not b.can_breach():
			continue
		var distance := pos.distance_to(centers[id])
		if distance<=_radius(id)+9 and distance<best:
			chosen = id
			best = distance
	return chosen

func reset_input() -> void:
	_fingers.clear()
	_wheel_icons.clear()
	b._touch_move = 0
	_wheel = false
	_highlight = -1
	_thumb = Vector2.ZERO
	queue_redraw()

func touch(index:int,pos:Vector2,pressed:bool,canceled:=false) -> bool:
	if editing or b.paused:
		return false
	if pressed:
		var id := _pick(pos)
		if id.is_empty():
			return false
		if _fingers.values().has(id):
			return true
		_fingers[index] = id
		match id:
			"move":drag(index,pos)
			"aim":
				b.command("fire",true)
				if pos.distance_to(centers.aim)>40:
					drag(index,pos)
			"cancel":
				b.command("cancel",true)
			"ammo":
				_press = b.elapsed
				_ammo_start = pos
				_wheel_center = Vector2(centers.ammo).clamp(Vector2(188,295),Vector2(1092,535))
				_highlight = -1
			_:
				if id.begins_with("skill"):
					b.use_skill(int(id.substr(5)))
		queue_redraw()
		return true
	if not _fingers.has(index):
		return false
	var id:String = _fingers[index]
	if id == "aim":
		if canceled or pos.distance_to(centers.cancel)<=_radius("cancel")+14:
			b.cancel_charge()
		b.command("fire",false)
		_thumb = Vector2.ZERO
	elif id=="cancel":
		b.command("cancel",false)
	elif id=="move":
		b.release_breach()
		b._touch_move = 0
	elif id=="ammo":
		if not canceled and not b._is_charging:
			var last := b.selected_shell_index
			if _wheel or b.elapsed-_press>=.24:
				_highlight = _sector(pos)
				if _highlight>=0:
					b.select_shell(_highlight)
			elif _previous>=0 and _previous<b.slots_now().size() and _previous!=last and b.ammo_now().get(b.slots_now()[_previous],0)!=0:
				b.select_shell(_previous)
			else:
				b.command("next",true)
				b.command("next",false)
			if b.selected_shell_index!=last:
				_previous = last
		_wheel = false
		_highlight = -1
	_fingers.erase(index)
	queue_redraw()
	return true

func drag(index:int,pos:Vector2) -> bool:
	if not _fingers.has(index):
		return false
	var id:String = _fingers[index]
	if id=="move":
		var dx:float = pos.x-centers.move.x
		b._touch_move = clampf((absf(dx)-10)/53,0,1)*signf(dx)
		if not b.waiting_breach(): b.release_breach()
	elif id=="cancel":
		if pos.distance_to(centers.cancel)>_radius("cancel")+14: b.release_breach()
	elif id=="aim":
		_thumb = (pos-Vector2(centers.aim)).limit_length(72)
		if (b._is_charging or b.waiting_fire()) and pos.distance_to(centers.cancel)<=_radius("cancel")+10:
			b.cancel_charge()
		elif _thumb.length()>=17:
			var angle := rad_to_deg(atan2(maxf(0,-_thumb.y),_thumb.x))
			b.player_tank.aim_angle_deg = clampf(angle,2,178)
	elif id=="ammo" and b.elapsed-_press>=.24:
		_wheel = true
		_highlight = _sector(pos)
	queue_redraw()
	return true

func _sector(pos:Vector2) -> int:
	if pos.distance_to(_ammo_start)<28:
		return -1
	var delta_pos := pos-_wheel_center
	if delta_pos.length()<58 or delta_pos.length()>205:
		return -1
	return posmod(roundi((delta_pos.angle()+PI*.5)*9.0/TAU),9)

func _process(_dt:float) -> void:
	if not _wheel and _fingers.values().has("ammo") and b.elapsed-_press>=.24 and not b._is_charging:
		_wheel = true
		queue_redraw()

func _text(center:Vector2,text:String,px:int,ink:Color,width:=160.0) -> void:
	var origin := center+Vector2(-width*.5,_font.get_ascent(px)-_font.get_height(px)*.5)
	draw_string(_font,origin,text,HORIZONTAL_ALIGNMENT_CENTER,width,px,ink)


static var _rings:Dictionary={}

func _disc(c:Vector2,r:float,tone:Color,portion:=1.0) -> void:
	var complete:=portion>=1.
	var rim:=tone if complete else Color(LINE,.28)
	var key:=(int(r)<<32)|rim.to_rgba32()
	var extent:=r+2.
	if not _rings.has(key):
		var plate:=GradientTexture2D.new()
		plate.width=roundi(extent*2.)
		plate.height=plate.width
		plate.fill=GradientTexture2D.FILL_RADIAL
		plate.fill_from=Vector2(.5,.5)
		plate.fill_to=Vector2(1.,.5)
		var colors:=Gradient.new()
		var body:=Color(INK,.83)
		var band:=body.blend(rim)
		var inset:=2.6 if complete else 2.
		colors.offsets=PackedFloat32Array([0.,(r-inset-.5)/extent,(r-inset+.5)/extent,(r-.2)/extent,(r+1.)/extent,1.])
		colors.colors=PackedColorArray([body,body,band,band,Color(band,0.),Color(band,0.)])
		plate.gradient=colors
		_rings[key]=plate
	draw_texture(_rings[key],c-Vector2.ONE*extent)
	if portion>0. and not complete:
		draw_arc(c,r-1,-PI*.5,TAU*portion-PI*.5,maxi(3,ceili(portion*64)+1),tone,3.0,true)

func _draw() -> void:
	if not b or b.tanks.is_empty() or b.state==BattleController.BattleState.GAME_OVER:
		return
	var mag := b.gun
	var trapped := b.active().buried and not editing
	if editing:
		draw_rect(Rect2(0,0,1280,720),Color(INK,.67))
	draw_rect(Rect2(0,550,1280,170),Color(INK,.68))
	var move:Vector2 = centers.move
	_disc(move,90,CYAN,.0)
	draw_line(move+Vector2(-66,0),move+Vector2(66,0),Color(CYAN,.4),3,true)
	_text(move+Vector2(-63,0),"‹",35,CYAN)
	_text(move+Vector2(63,0),"›",35,CYAN)
	draw_circle(move+Vector2(b._touch_move*55,0),31,Color(CYAN,.38))
	_text(move+Vector2(0,-56),"受困" if trapped else "移动",17,ALERT if trapped else WHITE)
	var aim:Vector2 = centers.aim
	var elev := deg_to_rad(b.player_tank.aim_angle_deg)
	var delay:=b.escape_delay() if trapped else mag.gate
	var loaded := 1.0-delay/maxf(mag.gate_max,.01)
	var power := b.player_tank.power_ratio
	_disc(aim,93,GOLD if b._is_charging or trapped else CYAN,power if b._is_charging else loaded)
	if trapped:
		draw_circle(aim,74,Color(GOLD,.095))
		_text(aim-Vector2(0,15),"爆破脱困",23,GOLD)
		var rescue:="%.1f 秒"%(ceilf(delay*10.-1e-8)*.1) if delay>0 else "点击开炮"
		if b.needs_fire_release(): rescue="松手后再点"
		elif b.waiting_fire(): rescue="保持按住"
		_text(aim+Vector2(0,18),rescue,17,WHITE)
	else:
		draw_arc(aim,66,-PI,0,46,Color(WHITE,.3),1.5,true)
		draw_line(aim,aim+Vector2(cos(elev),-sin(elev))*65,GOLD,3.5,true)
		draw_circle(aim+_thumb,31,Color(GOLD,.33))
		var action:="%.1fs"%(ceilf(mag.gate*10.-1e-8)*.1) if mag.gate>0 else ("松开射击" if b._is_charging else "按住蓄力")
		_text(aim+Vector2(0,43),"松手后再按" if b.needs_fire_release() else action,18,WHITE)
		_text(aim+Vector2(0,66),("%s  %d%%"%[b.charge_label(),roundi(power*100)]) if b._is_charging else ("冷却后蓄力" if b.waiting_fire() else "滑动瞄准"),15,GOLD if b._is_charging or b.waiting_fire() else LINE)
	if b._is_charging or b.waiting_fire() or editing:
		_disc(centers.cancel,31,ALERT)
		_text(centers.cancel,"×",32,ALERT)
		_text(centers.cancel+Vector2(0,45),"取消",15,WHITE)
	elif b.can_breach():
		_disc(centers.cancel,36,GOLD,loaded)
		_text(centers.cancel,"等待" if b.waiting_breach() else "破障",19,GOLD)
		if mag.gate>0:
			_text(centers.cancel+Vector2(0,47),"松手取消" if b.waiting_breach() else "可按住等待",14,WHITE)
	if _origins.size()!=b.skills.size():
		_origins.resize(b.skills.size())
		_icons.resize(b.skills.size())
		_shades.resize(b.skills.size())
		_captions.resize(b.skills.size())
		_tones.resize(b.skills.size())
	var count:=0
	for i in b.skills.size():
		var id := b.skills[i]
		if id=="" and not editing:
			continue
		var info := b.skill_info(id)
		var origin:Vector2 = centers["skill"+str(i)]
		var rem:=float(b.cooldowns.get(id,0))
		if id=="boost" and b._extra_boost: rem=0.
		var c:=GOLD if i>3 else CYAN
		var progress:=clampf(b.energy*.01 if id=="ultimate" else 1.-rem/maxf(.01,info.cd),0.,1.)
		var caption:=str(info.short) if id!="" else "空"
		var tone:=WHITE
		if trapped:
			caption="封锁"
			tone=ALERT
		elif id=="ultimate" and b._burst_armed:
			caption="已激活"
			tone=GOLD
		elif id=="ultimate" and progress<1.:
			caption="%d%%"%int(b.energy)
			tone=GOLD
		elif rem>0:
			caption="%.1fs"%(ceilf(rem*10.)*.1)
			tone=c
		elif b.has_effect(id):
			caption="生效"
			tone=c
		_disc(origin,39,LINE if trapped else c,0. if trapped or id=="" else progress)
		_origins[count]=origin
		_icons[count]=ArtUI.skill_icon(id,b.player_tank.pilot_data)
		_shades[count]=Color(1,1,1,.35 if trapped else (.60 if rem>0 else 1.))
		_captions[count]=caption
		_tones[count]=tone
		count+=1
	for i in count:
		draw_texture_rect(_icons[i],Rect2(_origins[i]-Vector2(17,27),Vector2(34,34)),false,_shades[i])
	for i in count:
		_text(_origins[i]+Vector2(0,18),_captions[i],16,_tones[i],62)
	var ammo:Vector2 = centers.ammo
	_disc(ammo,46,GOLD)
	_text(ammo+Vector2(0,-9),"换弹",19,WHITE)
	_text(ammo+Vector2(0,14),"长按选择",13,GOLD)
	if trapped:
		_text(Vector2(622,591),"应急副炮",21,GOLD)
		_text(Vector2(622,625),"推住摇杆，再点爆破",17,WHITE,246)
		draw_rect(Rect2(512,647,220,5),Color(LINE,.3))
		draw_rect(Rect2(512,647,220*loaded,5),GOLD)
		_text(Vector2(622,676),"不消耗弹药",16,CYAN)
		if _wheel:
			_draw_wheel()
		return
	var sid := b.current_shell()
	var stock := int(mag.inventory.get(sid,-1))
	var name_text:String = "应急副炮" if mag.reserve else str(b._lookup_shell_or_weapon(sid).name)
	_text(Vector2(622,591),name_text+"   ×"+("∞" if stock<0 else str(stock)),20,GOLD,294)
	_text(Vector2(622,625),"%s   %.2f°    /    %s"%["→" if elev<=PI*.5 else "←",minf(b.player_tank.aim_angle_deg,180-b.player_tank.aim_angle_deg),b.strength_text()],18,WHITE,268)
	draw_rect(Rect2(512,647,220,5),Color(LINE,.3))
	if b._is_charging: draw_rect(Rect2(512,647,220*power,5),GOLD)
	var reload_text := "开火冷却 %.1f s"%(ceilf(mag.gate*10.-1e-8)*.1) if mag.gate>0 else "可开火"
	if stock>=0 and not mag.reserve:
		var spec:Dictionary = mag.specs[sid]
		if spec.refill_cd>0 and stock<spec.auto_limit:
			reload_text += "    ·    补弹 %.1f s"%(spec.refill_cd-mag.clocks[sid])
		elif spec.refill_cd<=0:
			reload_text += "    ·    仅补给"
	_text(Vector2(622,676),reload_text,16,CYAN,288)
	if _wheel:
		_draw_wheel()
	if editing:
		draw_rect(Rect2(493,556,248,156),Color(WHITE,.27),false,1)
		for id in centers:
			if id==_edit_button:
				draw_arc(centers[id],_radius(id)+4,0,TAU,56,GOLD,3,true)

func _draw_wheel() -> void:
	var c := _wheel_center
	draw_circle(c,176,Color(INK,.97))
	draw_arc(c,175,0,TAU,96,GOLD,2,true)
	var chosen := "松开取消"
	for i in 9:
		var sid:String = b.slots_now()[i] if i<b.slots_now().size() else ""
		var p := c+Vector2.from_angle(TAU*i/9.0-PI*.5)*122
		var amount := int(b.ammo_now().get(sid,0))
		var tone := GOLD if _highlight==i else (CYAN if b.selected_shell_index==i else LINE)
		if _highlight==i:
			draw_circle(p,38,Color(GOLD,.25))
		if sid.is_empty():
			_text(p,"—",18,Color(LINE,.35))
			continue
		var title := str(b._lookup_shell_or_weapon(sid).name)
		if _highlight==i:
			chosen = title if amount!=0 else "暂时缺弹"
		if not _wheel_icons.has(sid):
			var record:=b._lookup_shell_or_weapon(sid)
			var sprite:Texture2D=record.get("model")
			if not sprite:
				sprite=SortieLoadout.shell_icon(b._reg(),b.player_tank.pilot_data,record.get("template",sid))
			_wheel_icons[sid]=sprite
		if _wheel_icons[sid]:
			draw_texture_rect(_wheel_icons[sid],Rect2(p-Vector2(24,29),Vector2(41,41)),false,Color.WHITE if amount!=0 else Color(LINE,.55))
		draw_circle(p+Vector2(19,-16),12.,Color(INK,.94))
		_text(p+Vector2(19,-16),"∞" if amount<0 else str(amount),15,tone if amount!=0 else ALERT,27)
		_text(p+Vector2(0,20),title.left(4),14,tone,66)
	_text(c,chosen,16,WHITE,152)

func edit() -> void:
	reset_input()
	editing = true
	_original = centers.duplicate()
	set_process_input(true)
	_edit_ui = ArtUI.layer(self,Rect2(0,0,1280,126))
	ArtUI.box(_edit_ui,Rect2(0,0,1280,126),INK)
	ArtUI.label(_edit_ui,Rect2(34,11,586,57),"自定义触控布局",32,WHITE,"serif")
	_title = ArtUI.label(_edit_ui,Rect2(35,66,623,40),"拖动圆形按键。请为弹药信息预留空间。",17,LINE)
	ArtUI.button(_edit_ui,Rect2(677,36,166,56),"放弃修改",stop_edit.bind(false))
	ArtUI.button(_edit_ui,Rect2(857,36,166,56),"恢复默认",_reset_layout)
	ArtUI.button(_edit_ui,Rect2(1037,36,202,56),"保存布局",stop_edit.bind(true),true)
	for p in deck._pilots:
		p.hide()
	queue_redraw()

func _reset_layout() -> void:
	centers = STOCK.duplicate()
	_title.text = "已还原默认布局，保存后生效。"
	queue_redraw()

func stop_edit(save:bool) -> void:
	if save:
		for id in centers:
			var r := _radius(id)
			if Rect2(493,556,248,156).grow(r-4).has_point(centers[id]) or (not deck._folded and Rect2(338,556,151,156).grow(r-4).has_point(centers[id])):
				_title.text = "请将按键移出驾驶员和弹药信息区域。"
				return
			for other in centers:
				if id!=other and centers[id].distance_to(centers[other])<_radius(id)+_radius(other)-3:
					_title.text = "两个按键有重叠，请分开后再保存。"
					return
		var f := SortieLoadout.read_preferences()
		for id in centers:
			f.set_value("touch",id,centers[id])
		f.save(SortieLoadout.PATH)
	else:
		centers = _original.duplicate()
	editing = false
	_edit_button = ""
	_move_id = -1
	set_process_input(false)
	_edit_ui.queue_free()
	deck.pause_panel.show()
	for p in deck._pilots:
		p.visible = not deck._folded
	queue_redraw()

func _input(event:InputEvent) -> void:
	if not editing:
		return
	var idx := -2
	var start := false
	var end := false
	var pos := Vector2.ZERO
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		idx = event.index
		start = event is InputEventScreenTouch and event.pressed
		end = event is InputEventScreenTouch and not event.pressed
		pos = event.position
	elif event is InputEventMouseButton or event is InputEventMouseMotion:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		start = event is InputEventMouseButton and event.pressed
		end = event is InputEventMouseButton and not event.pressed
		pos = event.position
	else:
		return
	pos=deck.hud_point(pos)
	if start and pos.y>128 and _edit_button=="":
		_edit_button = _pick(pos)
		if _edit_button!="":
			_move_id = idx
			_edit_offset = centers[_edit_button]-pos
	if _edit_button!="" and _move_id==idx:
		centers[_edit_button] = _bounded(_edit_button,pos+_edit_offset)
		if end:
			_edit_button = ""
			_move_id = -1
		queue_redraw()
		get_viewport().set_input_as_handled()
