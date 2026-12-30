class_name EndlessView
extends Control


signal creator_requested
signal launch_wave_requested(wave_config: Dictionary)

const Rules := preload("res://scripts/EndlessRules.gd")
const AREA := Rect2(0, 0, 1280, 658)
const MINT := Color("#8eeecc")
const CORAL := Color("#ff9e85")
const LILAC := Color("#d3b3ff")
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const CENTER := HORIZONTAL_ALIGNMENT_CENTER

var _icon_mat := ShaderMaterial.new()
var _page: Control
var _overlay: Control
var _fight_btn: Button
var _drive_id:="cinder"


func _reg() -> GameDataRegistry:
	return get_node("/root/DataRegistry") as GameDataRegistry


func _store() -> GameProfileStore:
	return get_node("/root/ProfileStore") as GameProfileStore


func _ready() -> void:
	_icon_mat.shader = preload("res://assets/art/upgrade_icon.gdshader")
	_page = ArtUI.layer(self, AREA)
	if visible: refresh()


func refresh() -> void:
	if _page == null:
		return
	ArtUI.clear(_page)
	_overlay = null
	_fight_btn = null
	var run := _store().get_endless_run()
	var active := bool(run.get("active", false))
	var wave := int(run.get("wave", 1)) if active else 1
	var pending := active and bool(run.get("pending_draft", false))
	var field := Rules.landscape(run,wave) if active else "neon"

	ArtUI.image(_page, AREA, ArtUI.field_preview(field))
	ArtUI.fade(_page, AREA, [Color(ArtUI.INK, .98), Color(ArtUI.INK, .81), Color(ArtUI.INK, .15)], [0, .42, 1])
	ArtUI.fade(_page, AREA, [Color(ArtUI.INK, .1), Color(ArtUI.INK, .9)], [.61, 1], true)
	ArtMood.make(_page, field if field in ["rain", "ice"] else "dust", AREA, ArtUI.OCEAN)
	if pending:
		_draw_draft(run)
	else:
		_draw_briefing(run, active, wave)
	ArtUI.slide(_page, 8)


func _draw_briefing(run: Dictionary, active: bool, wave: int) -> void:
	var pid := str(run.get("pilot_id", "")) if active else _store().get_selected_pilot_id()
	var pilot := _reg().get_pilot(pid)
	var best := int(run.get("best_wave", 0))
	var boss := Rules.has_boss(wave)
	var accent := CORAL if boss else ArtUI.OCEAN
	var field := _reg().get_map(Rules.landscape(run,wave))
	var heading := "第 %02d 波"%wave if active else "永夜远征"
	ArtUI.label(_page, Rect2(56, 42, 354, 34), "ENDLESS    /    NIGHT RUN", 23, ArtUI.GOLD, "italic")
	ArtUI.label(_page, Rect2(368, 45, 230, 32), "历史最佳   /   第 %d 波" % best if best > 0 else "暂无通关纪录", 16, ArtUI.DIM, "bold", RIGHT)
	ArtUI.label(_page, Rect2(49, 78, 548, 104), heading, 68, ArtUI.LIGHT, "serif")
	var pilot_rect := Rect2(56, 207, 82, 82)
	ArtUI.box(_page, pilot_rect.grow(1), ArtUI.GOLD)
	ArtUI.image(_page, pilot_rect, ArtUI.avatar(pid))
	ArtUI.label(_page, Rect2(156, 199, 435, 48), str(pilot.get("name", "")), 23, ArtUI.LIGHT, "bold")
	if active:
		var drive:Dictionary=Rules.DRIVES[Rules.drive(run)]
		ArtUI.label(_page,Rect2(365,103,232,43),drive.name,23,Color(drive.tint),"bold",RIGHT)
		ArtUI.label(_page,Rect2(326,146,268,25),"已发现藏箱  × %d"%int(run.get("vaults",0)),15,ArtUI.DIM,"bold",RIGHT)
	if not active:
		ArtUI.label(_page, Rect2(156, 245, 449, 35), str(pilot.get("vehicle", "")) + "    /    出发前可在图鉴换人", 16, ArtUI.DIM)
		ArtUI.box(_page, Rect2(56, 325, 540, 1), ArtUI.LINE)
		ArtUI.label(_page, Rect2(56, 348, 558, 44), "选一套改造出发，每五波迎战首领。", 23, ArtUI.LIGHT, "bold")
		var info := "去补给阵地修车，或在地下秘库里炸出宝箱。\n想早点拿到传奇改造，可以挑战精英。\n耐久和弹仓跨波保留，废铁可在整备时消费。"
		ArtUI.label(_page, Rect2(56, 403, 551, 95), info, 18, ArtUI.DIM, "", HORIZONTAL_ALIGNMENT_LEFT, true)
		ArtUI.button(_page, Rect2(56, 523, 280, 64), "开始远征    →", _start_run, true, 22).name="StartRun"
		ArtUI.label(_page,Rect2(354,529,255,52),"已选  ·  "+str(Rules.DRIVES[_drive_id].name),17,Color(Rules.DRIVES[_drive_id].tint),"bold",CENTER)
		ArtUI.button(_page,Rect2(56,600,280,44),"社区创作室   /   自制路线",func():creator_requested.emit(),false,17)
		_draw_drives()
		return
	else:
		_draw_hp(_page, Rect2(156, 244, 440, 42), run)
		_draw_equipment(run)
		_fight_btn = ArtUI.button(_page, Rect2(56, 523, 320, 64), "整备弹药与技能    →", _on_fight_wave, true, 21)
		ArtUI.button(_page, Rect2(395, 523, 201, 64), "结束本轮", _confirm_exit, false, 18)
		ArtUI.label(_page, Rect2(56, 598, 550, 31), "本波补给    /    "+str(Rules.UPGRADES.get(run.get("supply",""),{}).get("name","无"))+"       ·       耐久与弹仓库存跨波保留", 15, ArtUI.DIM)

	_draw_dispatch(run,wave,boss,field,accent)


func _select_drive(id:String)->void:
	_drive_id=id
	refresh()


func _draw_drives()->void:
	ArtUI.box(_page,Rect2(655,35,572,574),Color("#07121fea"))
	ArtUI.label(_page,Rect2(684,55,335,40),"选择初始改造",25,ArtUI.LIGHT,"bold")
	ArtUI.label(_page,Rect2(991,58,203,36),"本轮远征生效",16,ArtUI.DIM,"bold",RIGHT)
	var i:=0
	for id in Rules.DRIVES:
		var spec:Dictionary=Rules.DRIVES[id]
		var tone:=Color(spec.tint)
		var on:bool=id==_drive_id
		var c:=ArtUI.button(_page,Rect2(676,116+i*157,530,143),"",_select_drive.bind(id))
		c.name="Drive_"+id
		c.clip_contents=true
		ArtUI.fade(c,Rect2(2,2,526,139),[Color(tone,.25 if on else .07),Color(tone,.0)],[0,1])
		ArtUI.box(c,Rect2(1,1,5,141),tone if on else ArtUI.LINE)
		ArtUI.image(c,Rect2(22,23,91,91),ArtUI.tex("ammo",spec.icon),TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		ArtUI.label(c,Rect2(135,14,265,38),spec.name,23,tone,"bold")
		ArtUI.label(c,Rect2(398,15,108,36),"已选中" if on else "选择",16,ArtUI.LIGHT if on else ArtUI.DIM,"bold",RIGHT)
		ArtUI.label(c,Rect2(135,60,374,69),spec.detail,17,ArtUI.LIGHT,"",HORIZONTAL_ALIGNMENT_LEFT,true)
		i+=1


func _set_path(id:String)->void:
	if _store().select_endless_path(id):
		refresh()


func _draw_dispatch(run:Dictionary,wave:int,boss:bool,field:Dictionary,accent:Color)->void:
	var paths:=Rules.paths(wave)
	var path:=Rules.route(run)
	var first:=wave-((wave-1)%5)
	ArtUI.box(_page,Rect2(655,34,575,583),Color("#07121fed"))
	ArtUI.label(_page,Rect2(683,48,305,40),"选择路线" if paths.size()>1 else ("首领情报" if boss else "前哨情报"),24,ArtUI.LIGHT,"bold")
	ArtUI.label(_page,Rect2(985,49,215,38),"第 %d 区    /    %02d — %02d"%[1+(wave-1)/5,first,first+4],16,accent,"bold",RIGHT)
	_draw_route(wave)
	if paths.size()==1:
		var image:=ArtUI.image(_page,Rect2(676,167,533,267),ArtUI.field_preview(field.id))
		ArtUI.fade(_page,Rect2(676,166,533,269),[Color(ArtUI.INK,.1),Color(ArtUI.INK,.97)],[0,1],true)
		var title:=str(Rules.boss_spec(wave).name) if boss else str(Rules.PATHS[path].name)
		ArtUI.label(_page,Rect2(699,271,469,42),str(field.name),18,accent,"bold")
		ArtUI.label(_page,Rect2(697,307,484,66),title,42,ArtUI.LIGHT,"serif")
		ArtUI.label(_page,Rect2(699,384,482,32),str(Rules.PATHS[path].tip),17,ArtUI.LIGHT,"bold")
		ArtUI.label(_page,Rect2(683,444,522,45),str(Rules.boss_spec(wave).hint) if boss else "摧毁最后一名敌人前，记得回收藏箱。",17,accent,"bold")
	else:
		for i in paths.size():
			var id:String=paths[i]
			var spec:Dictionary=Rules.PATHS[id]
			var map:=_reg().get_map(Rules.landscape(run,wave,id))
			var on:=path==id
			var tone:=Color(spec.color)
			var c:=ArtUI.button(_page,Rect2(676,164+166*i,533,154),"",_set_path.bind(id))
			c.name="Path_"+id
			c.clip_contents=true
			var img:=ArtUI.image(c,Rect2(2,2,529,150),ArtUI.field_preview(map.id))
			img.modulate.a=1.0 if on else .46
			ArtUI.fade(c,Rect2(2,2,529,150),[Color(ArtUI.INK,.99),Color(ArtUI.INK,.85),Color(ArtUI.INK,.32)],[0,.56,1])
			ArtUI.box(c,Rect2(1,1,5,152),tone if on else ArtUI.LINE)
			if on:
				ArtUI.box(c,Rect2(1,151,531,2),tone)
			ArtUI.label(c,Rect2(25,12,160,38),spec.name,24,tone,"bold")
			ArtUI.label(c,Rect2(180,17,219,34),map.name,17,ArtUI.DIM,"bold")
			ArtUI.box(c,Rect2(420,13,93,34),tone if on else Color(ArtUI.INK,.93))
			ArtUI.label(c,Rect2(420,12,93,35),"已选中" if on else "选择",16,ArtUI.INK if on else ArtUI.LIGHT,"bold",CENTER)
			ArtUI.label(c,Rect2(25,69,395,69),spec.tip,17,ArtUI.LIGHT,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	ArtUI.box(_page,Rect2(679,503,527,1),ArtUI.LINE)
	ArtUI.label(_page,Rect2(682,515,523,35),Frontier.forecast(wave),17,ArtUI.DIM,"bold")
	ArtUI.label(_page,Rect2(682,553,530,41),"%s    /    招募券 +%d"%[field.name,Rules.reward(wave)],19,ArtUI.GOLD,"bold")


func _draw_equipment(run: Dictionary) -> void:
	var mods := Rules.modifiers(run)
	var reload_cut := roundi((1.0 - mods.reload_mult) * 100.0)
	var skill_cut := roundi((1.0 - mods.skill_cd_mult) * 100.0)
	var stats := [
		["附加护盾", "+%d" % mods.shield],
		["炮弹伤害", "+%d%%" % roundi(mods.dmg_bonus * 100.0)],
		["开火冷却", "%d%%" % -reload_cut],
		["技能冷却", "%d%%" % -skill_cut],
	]
	ArtUI.box(_page, Rect2(55, 320, 542, 99), Color(ArtUI.LINE, .5))
	for i in stats.size():
		var x := 56 + 135 * i
		ArtUI.label(_page, Rect2(x, 330, 135, 32), stats[i][0], 16, ArtUI.DIM, "bold", CENTER)
		ArtUI.label(_page, Rect2(x, 358, 135, 46), stats[i][1], 28, ArtUI.LIGHT, "italic", CENTER)
		if i > 0:
			ArtUI.box(_page, Rect2(x, 337, 1, 65), Color(ArtUI.DIM, .28))
	var supply: Dictionary = Rules.UPGRADES.get(str(run.get("supply", "")), {})
	ArtUI.button(_page,Rect2(56,439,320,48),"废铁商店    /    余额  %d"%mods.scrap,_show_shop,false,18)
	var n := (run.get("relics", []) as Array).size() + int(not supply.is_empty())
	ArtUI.button(_page, Rect2(395, 439, 201, 48), "查看强化   ×   %d" % n, _show_upgrades, false, 17)


func _draw_route(wave: int) -> void:
	var first := wave - ((wave - 1) % 5)
	for i in 5:
		var index := first + i
		var x := 677 + 108 * i
		var color := CORAL if i == 4 else ArtUI.OCEAN
		var fill := color if index == wave else Color(color, .25 if index < wave else .10)
		ArtUI.box(_page, Rect2(x, 100, 99, 42), fill)
		var label_ink := ArtUI.INK if index == wave else color
		ArtUI.label(_page, Rect2(x, 100, 99, 41), "BOSS" if i == 4 else "%02d" % index, 20, label_ink, "italic", CENTER)
		ArtUI.box(_page, Rect2(x, 141, 99, 2), color if index <= wave else ArtUI.LINE)


func _draw_hp(host: Control, area: Rect2, run: Dictionary) -> void:
	var ratio := clampf(float(run.hp) / maxi(1, int(run.max_hp)), 0, 1)
	var ink := MINT if ratio > .35 else CORAL
	ArtUI.label(host, Rect2(area.position, Vector2(area.size.x, 31)), "车体耐久     %d  /  %d" % [run.hp, run.max_hp], 17, ink, "bold")
	var bar := Rect2(area.position.x, area.end.y - 6, area.size.x, 6)
	ArtUI.box(host, bar, ArtUI.LINE)
	bar.size.x *= ratio
	ArtUI.box(host, bar, ink)


func _draw_draft(run: Dictionary) -> void:
	var wave := int(run.wave)
	ArtUI.box(_page, AREA, Color(ArtUI.INK, .44))
	ArtUI.label(_page, Rect2(48, 27, 504, 37), "WAVE   %02d    /    CLEAR" % wave, 23, ArtUI.GOLD, "italic")
	ArtUI.label(_page, Rect2(42, 65, 525, 74), "战后强化", 49, ArtUI.LIGHT, "serif")
	ArtUI.label(_page, Rect2(290, 82, 570, 48), "三选一    /    刷新至少换两项，可换掉抢修", 18, ArtUI.GOLD, "bold")
	ArtUI.label(_page, Rect2(693, 41, 538, 43), "废铁 +%d    /    招募券 +%d    /    维修 +%d" % [int(run.get("last_scrap",0)), Rules.reward(wave), int(run.get("repaired", 0))], 18, MINT, "bold", RIGHT)
	_draw_hp(_page, Rect2(864, 89, 367, 41), run)
	var options: Array = run.get("draft_options", [])
	for i in options.size():
		_draw_card(i, options[i], run)
	var next := wave + 1
	var name := str(_reg().get_map(Rules.landscape(run,next)).get("name", ""))
	var preview := "下一波     /     %s     ·     敌军 %d 辆" % [name, Rules.enemy_count(next)]
	if Rules.has_boss(next):
		preview += "     ·     "+str(Rules.boss_spec(next).name)
	elif Rules.paths(next).size()>1:
		var choices:=Rules.paths(next)
		preview="下一波     /     %s   或   %s     ·     敌军 %d 辆"%[Rules.PATHS[choices[0]].name,Rules.PATHS[choices[1]].name, Rules.enemy_count(next)]
	ArtUI.label(_page, Rect2(48, 583, 772, 54), preview, 19, CORAL if Rules.has_boss(next) else ArtUI.LIGHT, "bold")
	var price := 0 if int(run.get("free_rerolls",0))>0 else int(Arsenal.rules().shop.reroll)
	ArtUI.label(_page,Rect2(680,583,274,54),"剩余废铁   %d"%int(run.scrap),18,ArtUI.GOLD,"bold",RIGHT)
	ArtUI.button(_page,Rect2(979,585,253,52),"本波免费刷新   × 1" if not price else "刷新   /   %d 废铁"%price,_reroll,false,18).disabled = int(run.scrap)<price


func _reroll() -> void:
	if _store().refresh_endless_draft():
		refresh()
	else:
		ArtUI.label(_page,Rect2(278,121,540,31),"没有两项新强化，已保留刷新次数和废铁。",17,ArtUI.DIM,"bold",CENTER)


func _draw_card(index: int, item: Dictionary, run: Dictionary) -> void:
	var id := str(item.id)
	var tint := CORAL if id in Rules.LEGENDS else LILAC if id in Rules.CORES else (ArtUI.OCEAN if item.cap > 0 else ArtUI.GOLD)
	var card := ArtUI.button(_page, Rect2(48 + index * 401, 167, 382, 402), "", _pick.bind(index))
	card.clip_contents = true
	ArtUI.fade(card, Rect2(1, 1, 380, 401), [Color(tint, .16), Color(tint, 0)], [0, .6], true)
	ArtUI.box(card, Rect2(0, 0, 382, 3), tint)
	ArtUI.label(card, Rect2(22, 17, 194, 40), str(item.badge), 18, tint, "bold")
	var level := int(run.get("ranks", {}).get(id, 0)) + 1
	var rank := "LV  %d   /   %d" % [level, item.cap] if item.cap > 0 else "×  1"
	ArtUI.label(card, Rect2(240, 17, 116, 40), rank, 18, ArtUI.DIM, "italic", RIGHT)
	ArtMood.make(card, "dial", Rect2(112, 42, 158, 158), tint)
	var icon := ArtUI.image(card, Rect2(136, 65, 110, 110), ArtUI.tex("ammo", item.icon), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	icon.material = _icon_mat
	ArtUI.label(card, Rect2(11, 194, 360, 47), str(item.name), 27, ArtUI.LIGHT, "bold", CENTER)
	ArtUI.label(card, Rect2(25, 254, 332, 82), str(item.text), 18, ArtUI.DIM, "", CENTER, true)
	var line := ArtUI.box(card, Rect2(19, 336, 344, 1), Color(tint, .45))
	ArtUI.label(card, Rect2(19, 343, 344, 52), "装入核心    →" if id in Rules.CORES else "选取    →", 19, tint, "bold", CENTER)
	card.mouse_entered.connect(func() -> void:
		icon.modulate = Color(1.35, 1.35, 1.35)
		line.color = tint
	)
	card.mouse_exited.connect(func() -> void:
		icon.modulate = Color.WHITE
		line.color = Color(tint, .45)
	)


func _modal() -> Control:
	_close_modal()
	_overlay = ArtUI.layer(_page, AREA)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ArtUI.box(_overlay, AREA, Color(ArtUI.INK, .975))
	return _overlay


func _show_upgrades(page:=0) -> void:
	var box := _modal()
	var run := _store().get_endless_run()
	var ranks: Dictionary = run.get("ranks", {})
	var ids := ranks.keys()
	if not str(run.get("supply", "")).is_empty():
		ids.push_front(run.supply)
	ArtUI.label(box, Rect2(63, 30, 600, 70), "本轮强化", 39, ArtUI.LIGHT, "serif")
	ArtUI.button(box, Rect2(1048, 39, 154, 52), "返回整备", _close_modal, false, 18)
	if ids.is_empty():
		ArtUI.label(box, Rect2(70, 230, 1140, 109), "通过第一波后，可以选择本轮强化。", 25, ArtUI.DIM, "bold", CENTER)
	var i := 0
	if ids.size()>12:
		ArtUI.button(box,Rect2(810,39,211,52),"下一页    %d / %d"%[page+1,ceili(ids.size()/12.0)],_show_upgrades.bind((page+1)%ceili(ids.size()/12.0)))
	for id in ids.slice(page*12,page*12+12):
		var item: Dictionary = Rules.UPGRADES.get(id, {})
		if item.is_empty():
			continue
		var x := 61 + 585 * (i % 2)
		var y := 121 + 86 * floori(i / 2.0)
		ArtUI.box(box, Rect2(x, y, 563, 81), ArtUI.PANEL)
		ArtUI.image(box, Rect2(x + 10, y + 8, 64, 64), ArtUI.tex("ammo", item.icon)).material = _icon_mat
		var rank := "    LV %d" % int(ranks.get(id, 0)) if item.cap > 0 else "    /    仅限本波"
		var tint := CORAL if id in Rules.LEGENDS else LILAC if id in Rules.CORES else (ArtUI.OCEAN if item.cap > 0 else ArtUI.GOLD)
		ArtUI.label(box, Rect2(x + 88, y + 3, 453, 30), str(item.name) + rank, 17, tint, "bold")
		var text := str(item.text).replace("下一波", "本波")
		if int(item.cap) > 1:
			text = "每级  " + text
		ArtUI.label(box, Rect2(x + 88, y + 34, 462, 47), text, 15, ArtUI.LIGHT, "", HORIZONTAL_ALIGNMENT_LEFT, true)
		i += 1


func _close_modal() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null


func _confirm_exit() -> void:
	var box := _modal()
	ArtUI.label(box, Rect2(152, 177, 976, 89), "确定结束本轮远征？", 43, ArtUI.LIGHT, "serif", CENTER)
	ArtUI.label(box, Rect2(155, 279, 970, 61), "本轮强化、弹仓与废铁将清空，招募券和历史纪录会保留。", 20, ArtUI.DIM, "bold", CENTER)
	ArtUI.button(box, Rect2(386, 399, 240, 64), "结束本轮", _abandon, false, 20)
	ArtUI.button(box, Rect2(652, 399, 240, 64), "继续远征", _close_modal, true, 20)


func _start_run() -> void:
	_store().start_endless_run(_drive_id)
	refresh()


func _pick(index: int) -> void:
	_store().apply_endless_draft_choice(index)
	refresh()


func _abandon() -> void:
	_store().record_endless_defeat()
	refresh()


func _on_fight_wave() -> void:
	var run := _store().get_endless_run()
	if not run.get("active", false) or run.get("pending_draft", false):
		return
	var wave := int(run.wave)
	var pilots := _reg().pilots
	var pid := str(run.get("pilot_id", _store().get_selected_pilot_id()))
	launch_wave_requested.emit({
		"mode":"endless", "wave":wave, "map_id":Rules.landscape(run,wave),"seed":Rules.plan(run).seed,
		"player_pilot_id":pid,
		"enemy_pilot_id":str(pilots[(wave * 11) % pilots.size()]["id"]),
		"loadout":_store().get_pilot_loadout(pid),
		"exclusive_active":_store().is_exclusive_weapon_active(pid),
		"endless_mods":Rules.modifiers(run),
	})

func _shop_header(host:Control,run:Dictionary,title:String,back:Callable,msg:String) -> void:
	ArtUI.label(host,Rect2(54,21,460,69),title,40,ArtUI.LIGHT,"serif")
	ArtUI.label(host,Rect2(527,27,489,52),"剩余废铁    %d"%run.scrap,23,ArtUI.GOLD,"bold",RIGHT)
	ArtUI.button(host,Rect2(1048,27,176,55),"返回",back,false,18)
	ArtUI.label(host,Rect2(57,87,822,38),msg if msg!="" else "改造持续至本轮远征结束，余下废铁会在撤退或战败时清零。",17,MINT if msg!="" else ArtUI.DIM,"bold")
	_draw_hp(host,Rect2(884,87,339,42),run)


func _show_shop(msg:="") -> void:
	var run := _store().get_endless_run()
	if not run.active or run.pending_draft:
		return
	var box := _modal()
	_shop_header(box,run,"废铁商店",_close_modal,msg)
	var prices:Dictionary = Arsenal.rules().shop
	var items := ["repair","ammo","skill","weight","relic","legend"]
	for i in items.size():
		var which:String = items[i]
		var id := Rules.offer(run,which)
		var spec:Dictionary = Rules.UPGRADES.get(id,{})
		var disabled := id==""
		var caption := str(spec.get("name","改造已满"))
		var desc := str(spec.get("text","本轮已购买全部可用等级。"))
		var icon := str(spec.get("icon","checksum"))
		var tone := [MINT,MINT,ArtUI.OCEAN,ArtUI.OCEAN,LILAC,ArtUI.GOLD][i] as Color
		if which=="repair":
			caption = "车体抢修"
			desc = "立即修复 30 点耐久，最多恢复至当前底盘的耐久上限。"
			disabled = run.hp>=run.max_hp
			icon = "garden"
		elif which=="ammo":
			caption = "弹药补给"
			desc = "常规补给 2 发，战术核弹单发单价。卸下后库存保留。"
			disabled = false
			icon = "cluster"
		var card := ArtUI.layer(box,Rect2(56+(i%3)*394,153+(i/3)*237,379,220))
		ArtUI.box(card,Rect2(0,0,379,220),Color("#112538"))
		ArtUI.box(card,Rect2(0,0,379,3),tone)
		ArtUI.image(card,Rect2(15,17,66,66),ArtUI.tex("ammo",icon)).material = _icon_mat
		ArtUI.label(card,Rect2(92,19,244,30),["修复","补给","技能强化","底盘强化","战术核心","传奇改造"][i],15,tone,"bold")
		ArtUI.label(card,Rect2(92,45,268,39),caption,22,ArtUI.LIGHT,"bold")
		ArtUI.label(card,Rect2(20,91,340,63),desc,16,ArtUI.DIM,"",HORIZONTAL_ALIGNMENT_LEFT,true)
		var label := "选择弹种    /    %d 废铁起"%int(prices.ammo) if which=="ammo" else "购买    /    %d 废铁"%int(prices[which])
		if disabled:
			label = "耐久已满" if which=="repair" else "已满级"
		var action := _shop_stock if which=="ammo" else _purchase.bind(which,id)
		ArtUI.button(card,Rect2(18,157,343,48),label,action,false,17).disabled = disabled or int(run.scrap)<int(prices[which])


func _purchase(which:String,id:String) -> void:
	var msg := "废铁不足或已达到上限"
	if _store().buy_endless(which):
		msg = "车体已修复" if which=="repair" else "获得改造    /    "+str(Rules.UPGRADES[id].name)
	refresh()
	_show_shop(msg)


func _shop_stock(page:=0, msg:="") -> void:
	var run := _store().get_endless_run()
	var box := _modal()
	var pilot := _reg().get_pilot(run.pilot_id)
	var rank := _store().constellation_rank(run.pilot_id)
	var mods := Rules.modifiers(run)
	var price := int(Arsenal.rules().shop.ammo)
	var ids := SortieLoadout.armory(_store(),_reg(),run.pilot_id,false)
	ids.erase("pop")
	var equipped := SortieLoadout.saved_ammo(_store(),_reg(),run.pilot_id)


	_shop_header(box,run,"弹药补给",_show_shop,msg if msg!="" else "常规每 2 发 %d 废铁    ·    核弹每发 %d 废铁，每次整备限购 1 发"%[price,Arsenal.supply_price("nuke")])
	var pages := ceili(ids.size()/12.0)
	for i in mini(12,ids.size()-page*12):
		var id := ids[i+page*12]
		var spec := Arsenal.spec(id,pilot,mods,rank)
		var amount := Arsenal.entry_stock(id,spec,mods)
		var full := amount>=int(spec.capacity)
		var sold:=id=="nuke" and int(run.get("nuke_wave",0))==int(run.wave)
		var c := ArtUI.button(box,Rect2(56+(i%4)*295,157+(i/4)*124,281,111),"",_purchase_rounds.bind(id,page))
		c.disabled = sold or full or int(run.scrap)<Arsenal.supply_price(id)
		SortieLoadout.shell_image(c,Rect2(9,18,71,71),_reg(),pilot,id)
		ArtUI.label(c,Rect2(92,10,177,37),str(SortieLoadout.shell_info(_reg(),pilot,id).name),18,ArtUI.LIGHT,"bold")
		ArtUI.label(c,Rect2(92,46,180,26),"%d / %d    %s"%[amount,spec.capacity,"本波已购" if sold else "满仓" if full else "＋%d"%mini(Arsenal.supply_count(id),int(spec.capacity)-amount)],17,MINT if not full else ArtUI.DIM,"bold")
		ArtUI.label(c,Rect2(92,74,175,25),"%s  ·  %d 废铁"%["已装备" if id in equipped else ("自动装填" if spec.refill_cd>0 else "仅补给"),Arsenal.supply_price(id)],14,ArtUI.GOLD if id in equipped else ArtUI.DIM)
	ArtUI.button(box,Rect2(344,553,194,55),"上一页",_shop_stock.bind(page-1)).disabled = page<=0
	ArtUI.label(box,Rect2(545,553,190,55),"%d   /   %d"%[page+1,pages],24,ArtUI.LIGHT,"italic",CENTER)
	ArtUI.button(box,Rect2(743,553,194,55),"下一页",_shop_stock.bind(page+1)).disabled = page+1>=pages


func _purchase_rounds(id:String,page:int) -> void:
	var run := _store().get_endless_run()
	var title := str(SortieLoadout.shell_info(_reg(),_reg().get_pilot(run.pilot_id),id).name)
	var msg := "已补给    /    %s    ·    废铁 −%d"%[title,Arsenal.supply_price(id)] if _store().buy_endless("ammo",id) else "已满仓或废铁不足"
	refresh()
	_shop_stock(page,msg)
