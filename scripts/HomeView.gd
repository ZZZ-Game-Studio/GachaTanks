class_name HomeView
extends Control

signal navigate_to(tab_id:String)
signal quick_battle_requested
signal range_requested
signal creator_requested
signal inspect_requested(pid:String)


var _pid:=""
var _current:=""
var _gallery:Control
var _art:Control
var _details:Control

func _ready()->void:
	_art=ArtUI.layer(self,Rect2(0,0,1280,658))
	_details=ArtUI.layer(self,Rect2(0,0,1280,658))
	_gallery=ArtUI.layer(self,Rect2(0,0,1280,658))
	if visible: refresh()

func refresh()->void:
	if _gallery==null:
		return
	var active:String=get_node("/root/ProfileStore").get_selected_pilot_id()
	if active!=_current or _pid.is_empty():
		_pid=active
	_current=active
	show_hero(_pid)

func show_hero(id:String)->void:
	var reg:=get_node("/root/DataRegistry") as GameDataRegistry
	var p:=reg.get_pilot(id)
	if p.is_empty():
		return
	_pid=id
	var a:Dictionary=reg.art_data[id]
	var col:=Color(p.color).lerp(Color.WHITE,.46)
	var rect:=Rect2(0,0,1280,658)
	ArtUI.clear(_details)
	ArtUI.clear(_art)
	ArtUI.clear(_gallery)
	var t:=ArtUI.hero(id)
	if id in ArtUI.FACES:
		var portrait:=ArtUI.image(_art,rect,t)
		PilotSkin.apply_if_equipped(portrait,id)
	else:
		ArtUI.image(_art,rect,ArtUI.landscape("rain"))
		ArtUI.image(_art,Rect2(365,0,915,658),t)
		ArtUI.fade(_art,Rect2(0,0,660,658),[ArtUI.INK,ArtUI.INK,Color(ArtUI.INK,0)],[0,.555,1])
	ArtUI.fade(_art,rect,[Color(ArtUI.INK,.88),Color(ArtUI.INK,.64),Color(ArtUI.INK,0)],[0,.205,.502])
	ArtUI.fade(_art,rect,[Color(ArtUI.INK,0),Color(ArtUI.INK,.12),Color(ArtUI.INK,.94)],[.52,.71,1],true)
	var equipped:=PilotSkin.equipped(get_node("/root/ProfileStore"),id)
	var atmosphere:=Color(PilotSkin.COLLECTION[id].color) if equipped else col.lerp(ArtUI.GOLD,.5)
	ArtMood.make(_art,"dust",rect,atmosphere)
	var glow:=ArtUI.fade(_art,rect,[Color(atmosphere,0),Color(atmosphere,.13)],[.65,1])
	var pulse:=glow.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(glow,"modulate:a",.14,2.85)
	pulse.tween_property(glow,"modulate:a",1.,2.85)
	var title:String=PilotSkin.COLLECTION[id].title if equipped else "动态皮肤池"
	var costumes:=ArtUI.button(_details,Rect2(1052,36,177,49),"        "+title,_skin_gallery)
	ArtMood.make(costumes,"crest",Rect2(13,8,32,32),atmosphere)
	var lab := ArtUI.button(_details,Rect2(1052,96,177,49),"      地形试验场",func():range_requested.emit())
	lab.name="SoilRange"
	ArtUI.label(lab,Rect2(7,0,42,49),"LAB",18,ArtUI.OCEAN,"italic",HORIZONTAL_ALIGNMENT_CENTER)
	var creator:=ArtUI.button(_details,Rect2(1052,156,177,49),"      社区创作室",func():creator_requested.emit())
	creator.name="Creator"
	ArtUI.label(creator,Rect2(7,0,42,49),"DIY",18,ArtUI.GOLD,"italic",HORIZONTAL_ALIGNMENT_CENTER)
	ArtMood.make(_details,p.faction,Rect2(48,45,48,48),col)
	ArtUI.label(_details,Rect2(107,47,290,24),p.faction_name,18,ArtUI.LIGHT,"bold")
	var index:=ArtUI.FACTIONS.find(p.faction)+1
	ArtUI.label(_details,Rect2(108,70,310,20),"DIVISION   /   0%d      +      %s" % [index,str(p.faction).to_upper()],14,col,"latin")
	ArtUI.box(_details,Rect2(54,187,32,2),ArtUI.GOLD)
	ArtUI.label(_details,Rect2(99,173,356,30),str(p.name).get_slice("·",0),21,ArtUI.LIGHT,"bold")
	var shortname:=ArtUI.short_name(p)
	ArtUI.label(_details,Rect2(49,200,530,118),shortname,mini(76,510/maxi(1,shortname.length())),ArtUI.LIGHT,"serif")
	ArtUI.label(_details,Rect2(55,316,188,29),ArtUI.grade(p),24,ArtUI.GOLD,"bold")
	ArtUI.label(_details,Rect2(61+24*UIStyle.tier_rank(p.tier),316,320,29),"  /   "+str(p.role_title),16,ArtUI.LIGHT)
	ArtUI.label(_details,Rect2(55,371,416,86),"「"+str(a.quote)+"」",19,ArtUI.LIGHT,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	var info:=ArtUI.button(_details,Rect2(54,466,336,61),"",func():inspect_requested.emit(id))
	info.tooltip_text="查看机师档案、专武与外传"
	var wid:=ArtUI.exclusive_id(p)
	var weapon:=ArtUI.tex("gear",wid) if not wid.is_empty() else ArtUI.tex("ammo",p.signature_shell)
	if not weapon and not wid.is_empty():
		weapon=reg.load_texture(str(reg.get_weapon(wid).get("icon","")))
	if weapon:
		ArtUI.image(info,Rect2(5,4,53,53),weapon,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	else:
		ArtMood.make(info,p.faction,Rect2(11,10,40,40),col)
	ArtUI.label(info,Rect2(71,6,238,21),p.vehicle+"  /  "+("神铸专武" if a.legend!="" else "预装专武"),13,ArtUI.DIM)
	ArtUI.label(info,Rect2(71,26,238,28),a.legend if a.legend!="" else a.builtin,18,ArtUI.GOLD,"bold")
	ArtUI.label(info,Rect2(298,11,34,35),"→",23,ArtUI.LIGHT)
	ArtUI.button(_details,Rect2(54,554,201,62),"战役出击     →",func():navigate_to.emit("campaign"),true,22)
	ArtUI.button(_details,Rect2(267,554,123,62),"战车整备",func():navigate_to.emit("workshop"),false,17)
	ArtUI.slide(_details)
	_art.modulate.a=.76
	_art.create_tween().tween_property(_art,"modulate:a",1.,.22)
	var lineup:=ArtUI.FACES.duplicate()
	if _current not in lineup:
		lineup.push_front(_current)
	var margin:=1230-lineup.size()*75
	ArtUI.label(_gallery,Rect2(margin,507,318,28),"PILOT    /    %02d     —     %02d" % [lineup.find(id)+1,lineup.size()],17,ArtUI.GOLD,"latin")
	ArtUI.label(_gallery,Rect2(942,507,280,28),"已出战" if id==_current else ("仅预览    /    出战中   "+ArtUI.short_name(reg.get_pilot(_current))),14,ArtUI.LIGHT,"bold",HORIZONTAL_ALIGNMENT_RIGHT)
	for i in range(lineup.size()):
		var key:String=lineup[i]
		var here:=key==id
		var y:=546 if here else 554
		var b:=ArtUI.button(_gallery,Rect2(margin+i*75,y,65,65),"",show_hero.bind(key))
		b.tooltip_text="预览  "+str(reg.get_pilot(key).name)
		var face:=ArtUI.image(b,Rect2(2,2,61,61),ArtUI.avatar(key))
		if here:
			b.add_theme_stylebox_override("normal",UIStyle.panel(ArtUI.GOLD,ArtUI.GOLD,1,0,0))
			ArtUI.box(b,Rect2(0,68,65,3),ArtUI.GOLD)
		else:
			face.modulate=Color(.74,.78,.85)
			b.mouse_entered.connect(func():face.modulate=Color.WHITE)
			b.mouse_exited.connect(func():face.modulate=Color(.74,.78,.85))

func _skin_gallery() -> void:
	SkinGallery.open(self,_pid,refresh)
