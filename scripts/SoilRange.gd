class_name SoilRange
extends Control


const NAMES := ["落沙困车","隧道救援","深坑爬升","爆破塌方","水火交互","随沙滑移","自由试射","十万落沙"]
const ARCH := 3
const DUNE := 5
const FREE := 6
const STORM := 7
const WINDOW := 120
const HELP := [
	"投下松沙，观察车顶和血量。被埋后用开火键爆破。",
	"钻机开路，驶入隧道，受击后在洞内落沙。",
	"同一口深坑，落地后自动向右行驶 5 秒。",
	"先掏空底部，再炸断两侧。观察中央土块。",
	"先点火，2 秒后从坡上放水。浅水灭火，深水扣血。",
	"炸开挡板后松开方向键，观察沙流能把坦克带多远。",
	"左右移动，上下调角，按住开火键蓄力，松开发射。",
	"全图同时投下约十万粒沙。计时只含地形，不含绘制。"
]
const ACTIONS := ["投下松沙","钻进隧道","开始爬坑","引爆地层","点燃坡面","打开挡板","启用对手","整片落沙"]
const KIT := ["he","sandstar","soda","inferno","frost","drill","gum","acid","foamstack"]
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const INK := ArtUI.INK
const GOLD := ArtUI.GOLD
const COOL := ArtUI.OCEAN
const WHITE := ArtUI.LIGHT
const AMBER := Color("#ffb568")
var battle:BattleController
var which := 0
var live := true
var lift := false
var pull := true
var cave_in := false
var alternate := false
var _storm_mass:=0
var _release_offsets:=PackedInt32Array()
var _profile:=PackedInt64Array()
var _peak:=0
var _cursor:=0
var _edit_time:=0
var base := Vector2.ZERO
var island := 0.
var clock := -1
var started := false
var auto_drive := false
var takeover := false
var enemy_ai := false
var _help:Label
var _state:Label
var _act:Button
var _extra:Button
var _locked := false
var _label_clock := 0.
var release_y:=-1.0
var player:TankUnit
var geo:Terrain2D

static func config(which_id:=0, dynamic:=true, winch:=true, lifting:=false, replay:=false, roof:=false, variant:=false) -> Dictionary:
	return {"mode":"range","seed":818,"map_id":"workshop","live_soil":dynamic,
		"winch":winch,"bury":not lifting or which_id==1,"protected_tunnel":which_id==1 and lifting,"range_id":which_id,"variant":variant,"preview":replay,"collapse_roof":roof and which_id==1 and dynamic,
		"loadout":KIT.duplicate(),"skills":["boost","bridge","borer","phase"],
		"player_pilot_id":"kugong","enemy_pilot_id":"algebra"}

func build(b:BattleController) -> void:
	battle=b
	player=b.player_tank
	geo=b.terrain
	var cfg := b._external_config
	which=clampi(cfg.get("range_id",0),0,NAMES.size()-1)
	live = geo.soil!=null
	lift = not cfg.get("bury",true) or cfg.get("protected_tunnel",false)
	pull = cfg.get("winch",true)
	cave_in = cfg.get("collapse_roof",false)
	alternate=cfg.get("variant",false) and which in [3,STORM]
	base = Vector2(220,geo._surface_cache[220])
	island = float(geo._surface_cache[640])
	if which==DUNE:
		_build_flume()
	b.brains[b.enemy_tank].wait=1e6
	b.brains[b.enemy_tank].walk=1e6
	b.brains[b.enemy_tank].dir=0
	b.enemy_tank.passive_id=""
	player.passive_id=""
	player.shield=0
	size = Vector2(1280,112)
	mouse_filter=MOUSE_FILTER_IGNORE
	ArtUI.box(self,Rect2(0,0,1280,109),Color("#071320f5"))
	ArtUI.box(self,Rect2(0,107,1280,2),ArtUI.LINE)
	ArtUI.box(self,Rect2(20,14,3,33),GOLD)
	ArtUI.label(self,Rect2(34,5,145,45),"地形试验场",23,WHITE,"bold")
	for i in NAMES.size():
		var x := 166+i*92
		var button := ArtUI.button(self,Rect2(x,6,88,48),NAMES[i],switch.bind(i,live),false,17)
		button.name="Preset"+str(i)
		if i==which:
			ArtUI.style(button,false,true,17)
			ArtUI.box(button,Rect2(0,45,88,3),COOL)
	for i in 2:
		var button := ArtUI.button(self,Rect2(914+81*i,9,80,41),["经典","动态"][i],switch.bind(which,i==1),live==(i==1),17)
		button.name=["Classic","Live"][i]
		button.tooltip_text="用相同配置重演当前项目"
	ArtUI.button(self,Rect2(1094,9,71,41),"暂停",b.toggle_pause,false,16).name="Pause"
	ArtUI.button(self,Rect2(1173,9,87,41),"返回",b._emit_return_to_shell,false,16).name="Exit"
	ArtUI.box(self,Rect2(20,58,1240,1),ArtUI.LINE)
	_help = ArtUI.label(self,Rect2(22,61,534,42),HELP[which],16,WHITE,"bold")
	_state = ArtUI.label(self,Rect2(532,62,307,40),"",16,COOL,"bold",CENTER)
	if live and which==1:
		_help.size.x=376
		_state.position.x=401
		_state.size.x=238
		for j in 2:
			var chosen:=lift==(j==1)
			var mode:=ArtUI.button(self,Rect2(650+j*98,64,94,37),["掩埋","防埋"][j],change_policy.bind(j==1),false,17)
			mode.name=["BuryMode","ProtectMode"][j]
			ArtUI.style(mode,false,chosen,17)
			mode.tooltip_text=["积沙封住进气口后缺氧，开火爆破脱困","先填履带下的缝隙，有净空才垫高车身"][j]
	if which==STORM:


		var profile:=FastNoiseLite.new()
		profile.seed=818
		profile.frequency=.011
		profile.fractal_gain=.79
		_release_offsets.resize(geo.cols)
		for x in geo.cols:
			_release_offsets[x]=clampi(roundi(profile.get_noise_1d(x)*97.),-48,43)
		_state.position.x=487
		_state.size.x=356
		_help.size.x=458
		_state.tooltip_text="过去 120 步中有 95% 的地形步耗时不超过 P95。峰值从点击开始累计。"
	if live and which in [3,STORM]:
		var label:=("改用爆破" if alternate else "改用钻机") if which==3 else ("改用干地" if alternate else "改用积水")
		_extra=ArtUI.button(self,Rect2(856,64,125,37),label,option,false,16)
		_extra.name="Variant"
		_extra.tooltip_text="换一种方式挖穿同一段岩土" if which==3 else "用相同的投沙量对比干地与积水"
	if live and which in [0,1,2]:
		var text_options := ["改用掩埋" if lift else "改用托举","改投松沙" if cave_in else "炸塌洞顶","慢爬  开" if pull else "慢爬  关"]
		var tips := ["切换车顶堆积和车底托举","切换完整洞顶塌方和少量落沙，立即重演","切换动力攀爬，单独检验流沙"]
		_extra = ArtUI.button(self,Rect2(856,64,125,37),text_options[which],option,false,16)
		_extra.name="Variant"
		_extra.tooltip_text=tips[which]
	_act = ArtUI.button(self,Rect2(996,64,155,37),ACTIONS[which],action,true,17)
	_act.name="Trigger"
	ArtUI.button(self,Rect2(1161,64,99,37),"重置",restart,false,16).name="Reset"
	if cfg.get("preview",false) and which!=FREE:
		action()
	_status()

func _replace(id:int, dynamic:bool, winch:bool, lifting:bool, replay:bool, roof:=false, variant:=false) -> void:
	if _locked:
		return
	_locked=true
	battle.call_deferred("configure_battle",config(id,dynamic,winch,lifting,replay,roof,variant))

func switch(id:int, dynamic:bool) -> void:
	if which==id and dynamic==live:
		return
	_replace(id,dynamic,pull if id==2 and which==id else true,lift if id in [0,1] and which==id else false,which==id and started,which==id and cave_in,which==id and alternate and dynamic)

func change_policy(protect:bool) -> void:
	if which!=1 or not live or protect==lift or battle.paused:
		return

	_replace(1,true,true,protect,started,cave_in)

func _release_policy() -> void:
	if live:
		release_y=player.position.y
		geo.soil.bury=not lift

func option() -> void:
	if which in [3,STORM]:
		_replace(which,live,true,false,true,false,not alternate)
		return
	if which==1:
		_replace(which,live,true,lift,true,not cave_in)
		return
	_replace(which,live,not pull if which==2 else true,not lift if which==0 else false,started)

func restart() -> void:
	_replace(which,live,pull,lift,false,cave_in,alternate)

func action() -> void:
	if _locked or battle.paused:
		return
	if which==FREE:
		enemy_ai=not enemy_ai
		var ai:Dictionary=battle.brains[battle.enemy_tank]
		ai.wait=1.5 if enemy_ai else 1e6
		ai.walk=.5 if enemy_ai else 1e6
		ai.lock=0
		ai.dir=0.
		battle.enemy_tank.is_charging=false
		_act.text="停止对手" if enemy_ai else ACTIONS[which]
		return
	if clock>=0:
		if which==2 or which==1:
			interrupt()
		return
	if started:
		_replace(which,live,pull,lift,true,cave_in,alternate)
		return
	started=true
	clock=0
	_act.text="接管驾驶" if which in [1,2] else "进行中"
	_act.disabled = which not in [1,2]

func interrupt() -> void:
	if clock<0 or which not in [1,2] or takeover:
		return
	takeover=true
	_release()
	_act.disabled=true
	_act.text="手动驾驶"

func _drive() -> void:
	if not takeover:
		battle.command("right",true)
		auto_drive=true

func _release() -> void:
	if auto_drive:
		auto_drive=false
		battle.command("right",false)

func _done() -> void:
	_release()
	clock=-1
	_act.text="再试一次"
	_act.disabled=false

func _blast(at:Vector2,r:float) -> void:
	battle.weather.scatter(at,r)
	battle._explode(at,r,GOLD,{})
	battle._play_sfx("explosion")

func _build_flume() -> void:


	const M := Terrain2D.Mat
	for x in range(65,385):
		var top := 384 if x<258 else (377 if x<=268 else 462)
		for y in range(mini(geo._surface_cache[x],top),maxi(geo._surface_cache[x],462)+1):
			var mat := M.EMPTY
			if y>=462:
				mat=M.STONE
			elif y>=top:
				mat=M.STONE if x<142 else (M.SAND if x<258 else M.FOAM)
			geo.grid[y*geo.cols+x]=mat
		geo._surface_cache[x]=top
	geo._changed()
	base=Vector2(220,384)
	player.position=base
	if live:
		player.track.place_on_top()

func _open_flume() -> void:
	for y in range(379,459,8):
		geo.carve_crater(Vector2(263,y),8.)
	_blast(Vector2(263,411),23.)

func _shaft() -> void:
	for y in range(250,735,21):
		geo.bore(Vector2(220,y),32.)
	_blast(base,33.)

func _sand(at:Vector2,r:float) -> void:
	geo.add_foam(at,r,false,Terrain2D.Mat.SAND)

func _storm() -> void:
	var start:=Time.get_ticks_usec()
	var at:=Vector2(640,224)
	var radii:=Vector2(620.8,52.)
	if live:
		_storm_mass=geo.soil.pour(at,radii,_release_offsets)
	else:
		_storm_mass=4*geo.flow.add(at,radii,Terrain2D.Mat.SAND,geo.grid,_release_offsets)
	_edit_time=Time.get_ticks_usec()-start

func material_step(dt:float) -> void:


	var start:=Time.get_ticks_usec()
	geo.tick_materials(dt)
	if _storm_mass==0:
		return
	var sample:=Time.get_ticks_usec()-start+_edit_time
	_edit_time=0
	_peak=maxi(_peak,sample)
	if _profile.size()<WINDOW:
		_profile.append(sample)
	else:
		_profile[_cursor]=sample
		_cursor=(_cursor+1)%WINDOW

func _detach_roof(thickness:=58) -> void:


	var cx := roundi(player.position.x)
	var ceiling := geo.soil.corridor(cx,roundi(player.position.y)-12).x
	if ceiling<=0:
		return
	var cut:=maxi(22,ceiling-thickness-9)
	for dx in range(-42,43,5):
		geo.carve_crater(Vector2(cx+dx,cut),10,true)
	for side:int in [-42,42]:
		for y in range(cut,ceiling+22,5):
			geo.carve_crater(Vector2(cx+side,y),10,true)
	_blast(Vector2(cx,ceiling),25)

func tick(dt:float) -> void:
	if _locked:
		return
	_label_clock+=dt
	if _label_clock>.065:
		_status()
		_label_clock=0.
	if clock<0:
		return
	clock+=1
	match which:
		0:
			if clock==12:
				_sand(base-Vector2(0,98),16.)
			if clock==68:
				_done()
		1:
			if clock==12:
				_shaft()
			if clock==102:
				battle.use_skill(2)
			if clock==112:
				_drive()
			if clock==187:
				_release()
			if clock==204 and cave_in:
				_release_policy()
				_detach_roof()
			if clock==212 and not cave_in:
				player.apply_knockback(Vector2(-35,0))
				_blast(player.position+Vector2(21,-8),14)
			if clock==265 and not cave_in:
				_release_policy()
				_sand(Vector2(300,657),14.)
			if clock==315:
				_done()
		2:
			if clock==12:
				_shaft()
			if clock==102:
				_drive()
			if clock==402:
				_done()
		3:
			if clock>=12 and clock<28:
				var at:=Vector2(580+(clock-12)*8,island+55)
				if alternate:
					geo.bore(at,19)
				else:
					geo.carve_crater(at,19)
				if clock==20:
					_blast(at,28)
			for side in 2:
				var k:=clock-58-side*46
				if k>=0 and k<15:
					var x:=591 if side==0 else 689
					geo.carve_crater(Vector2(x,int(island-46)+7*k),12)
					if k==7:
						_blast(Vector2(x,island+6),23)
			if clock==164:
				_done()
		STORM:
			if alternate and clock>=2 and clock<=14:
				var x:=(clock-1)*90
				geo.add_water(Vector2(x,geo.get_surface_y(x)-18),24.)
			if clock==20:
				_storm()
			if clock==200:
				_done()
		4:
			if clock==12:
				geo.add_fire(base-Vector2(0,8),18)
				_blast(base-Vector2(0,5),18)
			if clock==132:
				geo.add_water(base+Vector2(20,-103),29)
			if clock==303:
				_done()
		DUNE:
			if clock==12:
				_open_flume()
			if clock==456:
				_done()

func _status() -> void:
	var p := player.position
	var txt:String = HELP[which]
	var meter := ""
	match which:
		0,1:
			if not live:
				txt="经典对照。观察车底高度，切回「动态」可重放。"
			elif which==1 and lift:
				if release_y<0:
					txt="落沙先填履带下的空隙，顶上有空间才能托举。"
				elif p.x<244.:
					txt="已退回竖井。切到「掩埋」对照同一段落沙。"
				else:
					txt="相对落沙前升高 %+.1f px，向左退回竖井。"%(release_y-p.y)
			elif player.buried:
				txt="积沙约 %d px，按住向左，再开火。"%player.cover_depth if which==1 else "炮塔上方积沙约 %d px。开火炸出缺口，驶离落沙区。"%player.cover_depth
			elif player.clear_shots>0:
				txt="已退回竖井。切到「防埋」对照同一段落沙。" if which==1 and p.x<244. else "进气口已通。留意落沙，及时驶离。"
			elif which==0 and lift and live:
				txt="托举对照。沙子从履带下方垫高车身。"
			elif cave_in:
				txt="炸断洞顶后会有回填，留意爆破时机。"
			elif which==1 and clock>=0:
				txt="钻机正在开路。按方向键可接管驾驶。" if clock<212 else "受击后落沙，观察车身是否留在洞内。"
			meter="生命 %d / %d    车底 %.0f px"%[player.hp,player.max_hp,p.y]
			if live and which==1:
				if lift:
					meter="生命 %d    侧槽 %d / %d"%[player.hp,geo.soil.caught,2*player.track.foot.size()]
				else:
					meter="生命 %d    已封 %d / 7"%[player.hp,player.covered_ports]
		2:
			meter="横坐标 %.0f    车底 %.0f px"%[p.x,p.y]
			if player.track and player.track.pulling:
				txt="履带贴住岩壁。保持方向键，继续慢爬。"
			elif takeover:
				txt="已接管驾驶。按住左或右方向键测试爬坡。"
		3:
			if live:
				var method:="钻机夯实" if alternate else "爆破松土"
				txt=method+"   ·   先挖空下方，再依次切断两端支撑。"
				meter="下移 %d px    坍落 %d 粒"%[roundi(geo.get_surface_y(640)-island),geo.soil.collapsed]
			else:
				meter="中央地面下移   %.0f px"%(geo.get_surface_y(640)-island)
		STORM:
			if _storm_mass:
				var kind:="积水" if alternate else "干地"
				txt="%s   投下 %d 粒，空中还有 %d 粒。"%[kind,_storm_mass,geo.soil.in_flight] if live else "经典对照   使用原来的两像素沙格。"
				if player.buried:
					txt="进气口被封。按住方向，再开火炸出斜坡。"
			if not _profile.is_empty():
				var sorted:=_profile.duplicate()
				sorted.sort()
				meter="地形 P95  %.1f ms     峰值  %.1f ms"%[sorted[ceili(.95*sorted.size())-1]*.001,_peak*.001]
			else:
				meter="最近 120 步   /   本次峰值"
		4:
			var status := "着火" if player.is_burning else ("入水" if player.is_wet else "干燥")
			meter="生命 %d / %d    %s"%[player.hp,player.max_hp,status]
		DUNE:
			var carried := player.track.carried if live else 0.
			meter="沙流带动 %+.1f px    下沉 %.0f px"%[carried,p.y-base.y]
		FREE:
			txt="左侧移动，右侧按住蓄力，滑动瞄准，松开发射。" if battle._deck._touch else HELP[FREE]
			meter="我方 %d     敌方 %d     风 %+.1f"%[player.hp,battle.enemy_tank.hp,battle.wind]
	_help.text=txt
	_state.text=meter
	_state.add_theme_color_override("font_color",AMBER if player.buried or player.is_burning else COOL)
