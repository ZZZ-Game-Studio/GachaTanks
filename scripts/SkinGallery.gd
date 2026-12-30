class_name SkinGallery
extends Control


const PRICE := 800
const RECT := Rect2(0,0,1280,658)
var _pilot: String
var _closed: Callable
var _store:GameProfileStore
var _reg:GameDataRegistry
var _stage:Control
var _message:Label
var _revealing:=false
var _skin_draw: GachaRevealOverlay

static func open(host:Control, pid:String="", on_close:Callable=Callable()) -> void:
	if host.has_node("SkinGallery"):
		return
	var gallery:=SkinGallery.new()
	gallery.name = "SkinGallery"
	gallery._pilot = pid if PilotSkin.is_featured(pid) else "kugong"
	gallery._closed = on_close
	host.add_child(gallery)

static func available(store:GameProfileStore) -> Array:
	var remaining:=PilotSkin.COLLECTION.keys()
	for pid in PilotSkin.COLLECTION:
		if PilotSkin.owns(store,pid):
			remaining.erase(pid)
	return remaining

static func draw_skin(store:GameProfileStore) -> String:
	var pool:=available(store)
	if pool.is_empty() or store.get_credits()<PRICE:
		return ""
	var pid:String = pool.pick_random()
	var state:=store.profile
	var old:=state.duplicate(true)
	var owned:=PilotSkin._inventory(store,"owned_pilot_skins")
	owned.append(pid)
	state["owned_pilot_skins"] = owned
	state["credits"] = store.get_credits()-PRICE
	var g:=store.get_gacha_state()
	g["total_spent"] = int(g.get("total_spent",0))+PRICE
	g["total_pulls"] = int(g.get("total_pulls",0))+1
	var history:Array = g.get("history",[])
	history.push_front({"banner":"portrait_skin","id":pid,"name":PilotSkin.COLLECTION[pid].title,"tier":"limited","kind":"portrait_skin"})
	if history.size()>200:
		history.resize(200)
	g["history"]=history
	if not store.save_profile():
		store.profile = old
		return ""
	store.profile_changed.emit()
	return pid

static func set_equipped(store:GameProfileStore,pid:String,enabled:bool) -> bool:
	if not PilotSkin.owns(store,pid):
		return false
	var current:=PilotSkin._inventory(store,"equipped_pilot_skins")
	var ids:=current.duplicate()
	if enabled and pid not in ids:
		ids.append(pid)
	if not enabled:
		ids.erase(pid)
	store.profile["equipped_pilot_skins"] = ids
	if not store.save_profile():
		store.profile["equipped_pilot_skins"] = current
		return false
	store.profile_changed.emit()
	return true

func _ready() -> void:
	_store=get_node("/root/ProfileStore")
	_reg=get_node("/root/DataRegistry")
	size = RECT.size
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents=true
	_stage=ArtUI.layer(self,RECT)
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			queue_free()
	)
	_show_skin(_pilot)

func _exit_gallery() -> void:
	queue_free()
	if _closed.is_valid():
		_closed.call()

func _unhandled_key_input(event:InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		if is_instance_valid(_skin_draw):
			if _skin_draw._in_meteor_phase: _skin_draw.finish_meteor_phase()
			return
		if _revealing:
			_show_skin(_pilot)
		else:
			_exit_gallery()

func _equip() -> void:
	var on:=not PilotSkin.equipped(_store,_pilot)
	if set_equipped(_store,_pilot,on):
		_show_skin(_pilot)
	else:
		_message.text="未能保存皮肤设置"

func _pull() -> void:
	if is_instance_valid(_skin_draw):return
	var result:=draw_skin(_store)
	if result.is_empty():
		_message.text="抽取失败，未扣券"
		return
	_skin_draw = GachaRevealOverlay.new()
	add_child(_skin_draw)
	var reward := {"id":result,"name":PilotSkin.COLLECTION[result].title,"kind":"portrait_skin",
		"tier":"limited","subtitle":ArtUI.short_name(_reg.get_pilot(result)),"is_new":true}
	_skin_draw.closed.connect(func():
		_skin_draw.queue_free()
		_skin_draw=null
		_reveal(result,true)
	,CONNECT_ONE_SHOT)
	_skin_draw.show_pull({"banner_id":"portrait_skin","count":1,"results":[reward]})

func _cover(pid:String,debut:bool) -> TextureRect:
	_pilot=pid
	ArtUI.clear(_stage)
	var portrait:=ArtUI.image(_stage,RECT,ArtUI.hero(_pilot))
	PilotSkin.preview(portrait,pid,debut)
	ArtMood.make(_stage,"dust",RECT,Color(PilotSkin.COLLECTION[pid].color))
	return portrait

func _show_skin(pid:String) -> void:
	_revealing=false
	var art:=_cover(pid,false)
	var spec:Dictionary=PilotSkin.COLLECTION[pid]
	var hue:=Color(spec.color)
	var pool:=available(_store)
	var owned:=PilotSkin.owns(_store,pid)
	var applied:=PilotSkin.equipped(_store,pid)
	ArtUI.fade(_stage,RECT,[Color(ArtUI.INK,.98),Color(ArtUI.INK,.77),Color(ArtUI.INK,0)],[0,.25,.53])
	ArtUI.fade(_stage,RECT,[Color(ArtUI.INK,0),Color(ArtUI.INK,.86),ArtUI.INK],[.56,.84,1],true)
	ArtUI.button(_stage,Rect2(42,32,112,44),"←   返回",_exit_gallery)
	ArtUI.label(_stage,Rect2(176,31,260,24),"动态皮肤池",18,ArtUI.LIGHT,"bold")
	ArtUI.label(_stage,Rect2(176,55,285,20),"PILOT SERIES    /    01",14,hue,"latin")
	var compare:=ArtUI.button(_stage,Rect2(1096,32,143,44),"按住看原画",Callable())
	compare.button_down.connect(func():
		art.texture=ArtUI.hero(pid)
		art.use_parent_material=true
		art.get_child(0).hide()
	)
	compare.button_up.connect(func():
		art.texture=PilotSkin.painting(pid)
		art.use_parent_material=false
		art.get_child(0).show()
	)
	var text:=ArtUI.layer(_stage,Rect2(41,123,433,421))
	ArtUI.box(text,Rect2(3,13,34,2),hue)
	ArtUI.label(text,Rect2(49,0,364,27),spec.motif,20,hue,"italic")
	ArtUI.label(text,Rect2(0,33,413,91),spec.title,61,ArtUI.LIGHT,"serif")
	ArtUI.label(text,Rect2(5,128,411,31),_reg.get_pilot(pid).name,20,ArtUI.GOLD,"bold")
	ArtUI.label(text,Rect2(5,174,421,50),"「"+spec.line+"」",17,ArtUI.LIGHT,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	var state:="已使用" if applied else ("已收藏" if owned else "未获得")
	ArtUI.label(text,Rect2(5,253,387,28),state+"    /    立绘和驾驶舱外观，无属性加成",16,hue)
	var toggle:=ArtUI.button(text,Rect2(4,299,165,53),"恢复原画" if applied else "使用皮肤",_equip,owned)
	toggle.disabled=not owned
	ArtUI.button(text,Rect2(179,299,161,53),"回放登场",_reveal.bind(pid,false))
	ArtUI.slide(text,9)
	var ids:=PilotSkin.COLLECTION.keys()
	for i in ids.size():
		var key:String=ids[i]
		var selected:=key==pid
		var b:=ArtUI.button(_stage,Rect2(44+i*105,510,94,111),"",_show_skin.bind(key))
		ArtUI.style(b,false,selected)
		var face:=ArtUI.image(b,Rect2(3,3,88,78),ArtUI.avatar(key))
		if not selected:
			face.modulate=Color(.79,.82,.84)
		if PilotSkin.owns(_store,key):
			ArtUI.box(b,Rect2(3,4,34,22),ArtUI.INK)
			ArtUI.label(b,Rect2(3,4,34,22),"已用" if PilotSkin.equipped(_store,key) else "已得",13,ArtUI.GOLD,"bold",HORIZONTAL_ALIGNMENT_CENTER)
		ArtUI.label(b,Rect2(0,81,94,29),PilotSkin.COLLECTION[key].title,15,hue if selected else ArtUI.LIGHT,"bold",HORIZONTAL_ALIGNMENT_CENTER)
		if selected:
			ArtUI.box(b,Rect2(0,114,94,3),hue)
	ArtUI.label(_stage,Rect2(612,529,364,36),"已收藏    %02d  /  %02d" % [ids.size()-pool.size(),ids.size()],21,ArtUI.LIGHT,"bold")
	var availability:="本期皮肤已全部收集" if pool.is_empty() else "剩余 %d 款等概率抽取，每次必得新皮肤"%pool.size()
	_message=ArtUI.label(_stage,Rect2(612,569,372,30),availability,16,ArtUI.DIM)
	ArtUI.label(_stage,Rect2(612,598,358,23),"只解锁皮肤，机师需另行招募",14,ArtUI.DIM)
	var credits:=_store.get_credits()
	ArtUI.label(_stage,Rect2(967,513,266,32),"持有招募券    %d"%credits,17,ArtUI.GOLD,"bold",HORIZONTAL_ALIGNMENT_RIGHT)
	var can_draw:=credits>=PRICE and not pool.is_empty()
	var caption:="随机抽取   /   %d 券"%PRICE
	if pool.is_empty():
		caption="已集齐"
	elif credits<PRICE:
		caption="还差 %d 券"%(PRICE-credits)
	var pull:=ArtUI.button(_stage,Rect2(977,554,259,65),caption,_pull,can_draw,20)
	pull.disabled=not can_draw

func _reveal(pid:String,new_unlock:bool) -> void:
	_revealing=true
	var art:=_cover(pid,true)
	var spec:Dictionary=PilotSkin.COLLECTION[pid]
	var hue:=Color(spec.color)
	var center:=Vector2(spec.face.x,spec.face.y)*RECT.size.x/PilotSkin.CANVAS.x
	art.pivot_offset=center
	art.scale=Vector2.ONE*1.25
	art.create_tween().tween_property(art,"scale",Vector2.ONE,1.52).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	ArtUI.fade(_stage,RECT,[Color(ArtUI.INK,0),Color(ArtUI.INK,.83),ArtUI.INK],[.5,.89,1],true)
	var text:=ArtUI.layer(_stage,Rect2(43,423,851,214))
	ArtUI.box(text,Rect2(5,21,36,2),hue)
	ArtUI.label(text,Rect2(55,5,440,31),"获得动态皮肤" if new_unlock else "动态皮肤预览",19,hue,"bold")
	ArtUI.label(text,Rect2(0,44,683,98),spec.title,74,ArtUI.LIGHT,"serif")
	ArtUI.label(text,Rect2(5,153,652,35),_reg.get_pilot(pid).name+"     /     "+spec.line,19,ArtUI.LIGHT,"bold")
	var buttons:=ArtUI.layer(_stage,Rect2(824,550,421,71))
	ArtUI.button(buttons,Rect2(184,4,225,60),"返回皮肤池    →",_show_skin.bind(pid),true,19)
	if new_unlock:
		ArtUI.button(buttons,Rect2(13,4,157,60),"立即使用",_equip)
	var mask:=ArtUI.box(_stage,RECT,ArtUI.INK)
	mask.mouse_filter=MOUSE_FILTER_STOP
	text.hide()
	buttons.hide()
	var audio:=get_node_or_null("/root/AudioManager") as GameAudioManager
	if audio:
		audio.play_sfx("meteor")
	var tw:=mask.create_tween()
	tw.tween_property(mask,"modulate:a",0.,.45)
	tw.tween_callback(func():
		if audio:
			audio.play_sfx("gold_flip")
		text.show()
		ArtUI.slide(text,36.)
	)
	tw.tween_interval(.34)
	tw.tween_callback(func():
		buttons.show()
		ArtUI.slide(buttons)
		mask.queue_free()
	)
