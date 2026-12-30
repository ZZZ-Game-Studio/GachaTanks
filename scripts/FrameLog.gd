extends RefCounted


var frames:=0
var over_50:=0
var peak_us:=0
var peak_game_s:=0.0
var peak_air:=0
var peak_shots:=0
var peak_rich:=false
var peak_540p:=false
var peak_aim:=false

func record(b:BattleController,dt:float)->void:
	frames+=1
	over_50+=int(dt>.05)
	var us:=roundi(dt*1e6)
	if us<=peak_us: return
	peak_us=us
	peak_game_s=snappedf(b.elapsed,.01)
	peak_air=b.terrain.soil.in_flight if b.terrain.soil else 0
	peak_shots=b.active_projectiles.size()
	peak_rich=b.terrain.quality>0
	peak_540p=is_instance_valid(b._deck) and b._deck._compact
	peak_aim=b._is_charging

func snapshot(d:BattleDeck)->Dictionary:
	var b:=d.b
	var values:=PackedInt32Array()
	for dt in d._times: values.append(roundi(1e6*dt))
	var sorted:=values.duplicate()
	sorted.sort()
	var p95:=sorted[ceili(values.size()*.95)-1] if not values.is_empty() else 0

	var map_id:=b.current_map_id if Terrain2D.COLORS.has(b.current_map_id) else "custom"
	return {"version":ProjectSettings.get_setting("application/config/version","dev"),
		"platform":"web" if OS.has_feature("web") else "native",
		"mode":"community" if b.community else b.mode,"wave":b.wave,
		"map":map_id,"seed":b.current_seed,
		"touch":d._touch,"dynamic":b.terrain.soil!=null,"auto":d._auto_detail,
		"rich":b.terrain.quality>0,"base_720p":d._base_resolution,"cap_540p":d._compact,
		"viewport":[d.get_window().size.x,d.get_window().size.y],
		"game_s":snappedf(b.elapsed,.01),"frames":frames,"over_50ms":over_50,
		"peak":{"us":peak_us,"game_s":peak_game_s,"air":peak_air,"shots":peak_shots,
			"rich":peak_rich,"cap_540p":peak_540p,"aim":peak_aim},
		"recent":{"fps":snappedf(values.size()/maxf(d._window,.0001),.1),
			"p95_us":p95,"window_s":snappedf(d._window,.01),"interval_us":Array(values)}}

class Chart extends Control:
	var data:Array
	func _draw()->void:
		var w:=size.x
		var h:=size.y
		var steps:=data.size()
		draw_rect(Rect2(0,0,w,h),Color("#06121f"))
		if steps==0: return
		var limit:=maxf(66667.,float(data.max())*1.08)
		var bar:=w/steps
		for i in steps:
			var value:=float(data[i])
			var top:=h*value/limit
			var color:=Color("#fb8d79") if value>50000. else (ArtUI.GOLD if value>33334. else ArtUI.OCEAN)
			draw_rect(Rect2(i*bar,h-top,maxf(.8,bar-minf(1.,bar*.13)),top),color)
		for level:float in [16667.,33333.,50000.]:
			var y:=h-level*h/limit
			draw_line(Vector2(0,y),Vector2(w,y),Color(ArtUI.LIGHT,.2),1.)

func open(d:BattleDeck)->Control:
	var data:=snapshot(d)
	var recent:Dictionary=data.recent
	var panel:=ArtUI.layer(d.pause_panel,Rect2(0,0,1280,720))
	panel.name="FrameLog"
	panel.mouse_filter=Control.MOUSE_FILTER_STOP
	ArtUI.box(panel,Rect2(0,0,1280,720),Color("#050e1bf7"))
	ArtUI.box(panel,Rect2(119,54,4,76),ArtUI.GOLD)
	ArtUI.label(panel,Rect2(143,48,485,58),"战斗帧率记录",38,ArtUI.LIGHT,"serif")
	var map_name:=str(d.b._reg().get_map(d.b.current_map_id).name)
	var context:=("第 %d 波    /    "%d.b.wave if d.b.wave else "")+map_name
	context+="    /    "+("触屏" if d._touch else "键盘")+"    /    "+d._detail_title()
	ArtUI.label(panel,Rect2(144,104,835,32),context,17,ArtUI.DIM)
	ArtUI.button(panel,Rect2(974,63,175,55),"返回暂停页",d.back,false,18)
	var cards:=[
		["近期平均帧率","%.1f FPS"%recent.fps],
		["近期帧耗时 P95","%.1f ms"%(recent.p95_us*.001)],
		["本场最慢一帧","%.1f ms"%(peak_us*.001)],
		["本场超过 50 ms","%d / %d 帧"%[over_50,frames]]]
	for i in cards.size():
		var x:=120+i*260
		ArtUI.box(panel,Rect2(x,164,249,96),Color("#122236"))
		ArtUI.label(panel,Rect2(x+20,173,214,32),cards[i][0],17,ArtUI.DIM)
		ArtUI.label(panel,Rect2(x+20,205,220,43),cards[i][1] if frames and (i>1 or recent.p95_us) else "—",25,ArtUI.GOLD if i==2 else ArtUI.LIGHT,"bold")
	ArtUI.label(panel,Rect2(120,279,575,36),"暂停前 %.1f 秒    /    每帧耗时"%recent.window_s,19,ArtUI.LIGHT,"bold")
	ArtUI.label(panel,Rect2(633,279,516,36),"每帧一柱，越低越流畅。红色超过 50 毫秒。",16,ArtUI.DIM,"",HORIZONTAL_ALIGNMENT_RIGHT)
	var chart:=Chart.new()
	chart.data=recent.interval_us
	ArtUI.place(panel,chart,Rect2(120,326,1029,123))
	if recent.interval_us.is_empty():
		ArtUI.label(panel,Rect2(120,351,1029,60),"继续战斗后开始记录",19,ArtUI.DIM,"",HORIZONTAL_ALIGNMENT_CENTER)
	var peak:="最慢一帧    /    战斗 %.2f 秒    /    落沙 %d 粒    /    在途炮弹 %d 枚"%[peak_game_s,peak_air,peak_shots]
	peak+="    /    "+("精细" if peak_rich else "轻量")+(" 540p" if peak_540p else "")+("    /    蓄力中" if peak_aim else "")
	ArtUI.label(panel,Rect2(120,468,1030,40),peak if frames else "本场还没有帧率样本",19,ArtUI.GOLD,"bold")
	ArtUI.label(panel,Rect2(120,510,1030,34),"P95 表示 95% 的帧耗时不超过这个值。暂停不计时，切换特效会重新统计近期帧率。",17,ArtUI.DIM)
	ArtUI.box(panel,Rect2(120,568,1029,1),ArtUI.LINE)
	var status:=ArtUI.label(panel,Rect2(120,591,745,60),"仅记录本场性能和地图参数，不读取存档，不自动上传。",17,ArtUI.DIM)
	var web:=OS.has_feature("web")
	ArtUI.button(panel,Rect2(898,590,251,60),"保存帧率记录" if web else "复制帧率记录",_export.bind(data,status),true,18)
	return panel

func _export(data:Dictionary,status:Label)->void:
	var text:=JSON.stringify(data,"\t")
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(),"GT-frames.json","application/json")
		status.text="已请求保存 GT-frames.json，请查看浏览器下载列表。"
	elif DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(text)
		status.text="已复制帧率记录。"
	else:
		status.text="当前设备不支持复制，可以截屏保留本页。"
