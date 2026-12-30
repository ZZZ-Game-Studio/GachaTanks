class_name ExpeditionCombat
extends RefCounted


const COLD:=Color("#73e8ff")
const GOLD:=Color("#ffce6c")
const INK:=Color("#091425")
const Rules:=preload("res://scripts/EndlessRules.gd")
var b:BattleController
var plan:Dictionary={}
var path:=""
var core:=""
var upgraded:=false
var enhanced:=false
var charge:=0
var ore:=0
var scrap_from_ore:=0
var cache_points:Array[Vector2]=[]
var opened:=0
var elite:TankUnit
var elite_prize:=false
var pending:Array[Dictionary]=[]
var glow:Array[Dictionary]=[]
var _heated:={}
var _mined:={}
var _arced:={}
var _soaked:={}
var activations:=0
var discharges:=0
var fatal_source:="车体损毁"
var _message:=""
var _until:=0.

func setup(battle:BattleController)->void:
	b=battle
	if not b.wave:
		return
	plan=b.mods.get("mission",{})
	path=plan.get("path","")
	core=plan.get("drive","")
	charge=int(b.mods.get("salvo_clock",0))
	ore=int(b.mods.get("ore",0))
	upgraded=plan.get("evolve",false)
	enhanced=plan.get("plus",false)
	if path=="elite":
		elite=b.tanks[1]
		elite.shield+=26
		elite.max_hp+=24
		elite.hp=elite.max_hp
	if path in ["start","cache"]:
		b.terrain.earth_removed.connect(_expose)


		for i in (2 if path=="cache" else 1):
			var x:=roundi(453.+i*(318. if b.community and b.tanks.size()==2 else 682.)+posmod(int(plan.seed)+i*17,67))
			var surface:=b.terrain.get_surface_y(x)
			cache_points.append(Vector2(x,surface+24+i*5))

func title()->String:
	if not core in Rules.DRIVES:
		return ""
	var value:=ore if core=="ore" else charge
	var need:=900 if core=="ore" else (3 if core=="cinder" else 2)
	var label:=str(Rules.DRIVES[core].name)
	return "%s   %d / %d"%[label,value,need] if value<need-1 or core=="ore" else label+"    下一炮触发"

func objective()->String:
	if b.elapsed<_until:
		return _message
	match path:
		"battle":
			return "歼灭全部敌人"
		"start","cache":
			return "地下藏箱   %d / %d   ·   轰开蓝色信标"%[opened,cache_points.size()+opened] if cache_points else "藏箱已清空    +%d 废铁"%(18*opened)
		"rescue":
			return "补给阵地    胜利后额外维修 20"
		"elite":
			return "精英击破    +30 废铁" if elite_prize else "精英截击    击毁红色标记的先锋"
		"boss":
			if b.front.boss and b.front.boss.approach_shield:
				return "远射可拆装甲舱    ·    驶近解除防护"
			if b.front.counter_window>0: return "半血护盾 %.1f 秒    ·    当心三路落弹"%b.front.counter_window
			var n:=int(b.front.pods.count(true))
			return "%s    装甲舱剩余 %d"%[plan.boss.name,n] if n else str(plan.boss.name)+"    装甲已破"
	return ""

func _announce(msg:String)->void:
	_message=msg
	_until=b.elapsed+1.65

func result()->Dictionary:
	return {"elapsed":b.elapsed,"shots":b.controls.shots,"kills":b.tanks.size()-1-b.alive_enemies(),"vaults":opened,"ore":ore,"salvo_clock":charge,"elite":elite_prize}

func journey()->String:
	var total:Dictionary=b.mods.get("record",{})
	var seconds:=floori(b.elapsed+float(total.get("time",0.)))
	var kills:=int(total.get("kills",0))+b.tanks.size()-1-b.alive_enemies()
	var shots:=int(total.get("shots",0))+b.controls.shots
	return "本轮  %02d:%02d     ·     通过 %d 波     ·     开火 %d     ·     击破 %d     ·     藏箱 %d     ·     已获招募券 %d"%[seconds/60,seconds%60,b.wave-1,shots,kills,int(total.get("vaults",0))+opened,int(total.get("tickets",0))]

func recap()->String:
	if core not in Rules.DRIVES: return ""
	var parts:PackedStringArray=["%s × %d"%[Rules.DRIVES[core].name,activations]]
	if core=="tide": parts.append("放电 × %d"%discharges)
	if core=="ore": parts.append("产盾 +%d"%(activations*6))
	if path in ["start","cache"]: parts.append("藏箱 %d / %d"%[opened,opened+cache_points.size()])
	if b.player_tank.is_alive() and b.alive_enemies()==0:
		if path=="cache" and opened>0 and not b.community: parts.append("本波免费刷新 × 1")
		if path=="rescue":
			var missing:=b.player_tank.max_hp-b.player_tank.hp
			parts.append("战后维修 +%d"%mini(int(plan.repair),missing) if missing>0 else "耐久已满")
	if path=="elite" and elite_prize: parts.append("精英赏金 +30")
	if path=="boss": parts.append("%s   装甲舱击破 %d / 2"%[plan.boss.name,2-b.front.pods.count(true)])
	if b.breaches: parts.append("破障 × %d"%b.breaches)
	return "     ·     ".join(parts)

func on_kill(t:TankUnit)->void:
	if t==elite and not elite_prize:
		elite_prize=true
		b.scrap+=30
		_announce("精英击破    +30 废铁")

func main_shot(data:Dictionary, muzzle:Vector2, v:Vector2)->void:
	if core not in ["cinder","tide"]:
		return
	charge+=1
	var period:=3 if core=="cinder" else 2
	if charge<period:
		return
	charge=0
	activations+=1
	var angles:=([-9.,-4.,4.,9.] if upgraded else [-5.,5.]) if core=="cinder" else [0.]
	for degrees:float in angles:
		var sub:=b._reg().get_shell("confetti" if core=="cinder" else "soda").duplicate(true)
		sub["physics"]=data.get("physics",{}).duplicate()
		sub["damage"]=9 if core=="cinder" else 7
		sub["radius"]=5.5 if core=="cinder" else 8.
		sub["owner_idx"]=0
		sub["mult"]=1.0
		sub["drive_shell"]=true
		var trail:Array[Color]=[Color("#ff7958") if core=="cinder" else COLD,GOLD if core=="cinder" else Color("#467af3")]
		b._spawn_projectile(muzzle,v.rotated(deg_to_rad(degrees))*(.991 if core=="tide" else 1.),sub,true,true,"",trail)
	_announce("赤焰齐射    +%d 发"%angles.size() if core=="cinder" else "潮汐装填    追加水弹")

func _expose(pos:Vector2,radius:float)->void:


	if b.state==BattleController.BattleState.GAME_OVER:
		return
	for i in range(cache_points.size()-1,-1,-1):
		var point:=cache_points[i]
		if pos.distance_squared_to(point)>radius*radius or b.terrain.is_solid(point.x,point.y):
			continue
		cache_points.remove_at(i)
		opened+=1
		b.scrap+=18
		_announce("秘库开启    +18 废铁"+("  ·  免费刷新" if path=="cache" and opened==1 and not b.community else ""))
		b._explode(point,22,COLD,{},"+18")

func excavated(pos:Vector2,count:int,sd:Dictionary)->void:
	if count<=0 or core!="ore" or not sd.has("salvo") or b.state==BattleController.BattleState.GAME_OVER:
		return
	var serial:=int(sd.salvo)
	if _mined.has(serial):
		return
	ore+=count
	if ore<900:
		return
	_mined[serial]=true
	activations+=1
	ore=mini(899,ore-900)
	b.player_tank.shield+=6
	if enhanced and scrap_from_ore<20:
		scrap_from_ore+=4
		b.scrap+=4
		_announce("分选完成    +6 护盾    +4 废铁")
	else:
		_announce("掘进工厂    +6 护盾")
	if upgraded:
		pending.append({"at":pos,"when":b.elapsed+.4})

func on_hit(t:TankUnit,sd:Dictionary)->int:
	var wet:=t.is_wet or float(_soaked.get(t,0))>b.elapsed
	if core=="tide" and sd.get("sim","") in ["water","surge","geyser","rain","wave","soda","fizz","soap","raincloud"]:
		_soaked[t]=b.elapsed+4.
		if not wet: _announce("浸湿目标    /    4 秒内追击放电")
	if core=="tide" and wet:
		discharges+=1
		if enhanced:
			t.apply_frost(2.)
		if upgraded and not _arced.has(sd.get("salvo",-1)):
			var best:=420.
			var target:TankUnit
			for u:TankUnit in b.brains:
				if u==t or u.approach_shield or not u.is_alive():
					continue
				var dist:=u.position.distance_to(t.position)
				if dist<best:
					best=dist
					target=u
			if target:
				if sd.has("salvo"):
					_arced[sd.salvo]=true
				glow.append({"a":t.get_hit_center(),"z":target.get_hit_center(),"until":b.elapsed+.28})
				var blocked:=mini(target.shield,10)
				ExplosionVFX.readout(b.vfx_layer,target.get_hit_center(),blocked,mini(target.hp,10-blocked))
				target.apply_damage(10)
				b._explode(target.get_hit_center(),18,COLD,{})
		b._explode(t.get_hit_center(),13,COLD,{},"")
		_announce("浸水放电    +14 电伤" if upgraded else "浸水放电    +8 电伤")
		return 14 if upgraded else 8
	if core=="cinder" and enhanced and t.is_burning and sd.has("salvo") and not _heated.has(sd.salvo):
		_heated[sd.salvo]=true
		b.gun.gate=maxf(0.,b.gun.gate-.6)
		_announce("余烬回收    冷却 −0.6 秒")
	return 0

func update()->void:
	while glow and b.elapsed>=glow[0].until:
		glow.pop_front()
	while pending and b.elapsed+1e-7>=pending[0].when:
		var p:Vector2=pending.pop_front().at
		b._explode(p,72,GOLD,{},"余震")
		for t:TankUnit in b.brains:
			if t.is_alive() and not t.approach_shield and t.get_hit_center().distance_to(p)<=92:
				t.apply_damage(14)
				if b.state==BattleController.BattleState.GAME_OVER:
					return

func draw(canvas:Node2D)->void:
	for t:TankUnit in _soaked:
		if t.is_alive() and _soaked[t]>b.elapsed:
			var mark:=t.get_hit_center()-Vector2(0,42)
			canvas.draw_circle(mark,9,INK)
			canvas.draw_arc(mark,8,-PI*.5,-PI*.5+TAU*(_soaked[t]-b.elapsed)/4.,32,COLD,1.8,true)
			canvas.draw_polyline(PackedVector2Array([mark+Vector2(2,-5),mark+Vector2(-3,1),mark+Vector2(3,-1),mark+Vector2(-2,5)]),COLD,2,true)
	for point in cache_points:
		var top:=Vector2(point.x,b.terrain.get_surface_y(point.x)-11)
		canvas.draw_dashed_line(top,point,COLD,1.5,4.)
		var w:=9.+sin(b.elapsed*4.)
		canvas.draw_polyline(PackedVector2Array([top+Vector2(-7,-7),top,top+Vector2(7,-7)]),INK,5.,true)
		canvas.draw_polyline(PackedVector2Array([top+Vector2(-7,-7),top,top+Vector2(7,-7)]),COLD,2.,true)
		canvas.draw_circle(point,w+7,Color(COLD,.13))
		canvas.draw_arc(point,w+5,0.,TAU,36,COLD,1.2,true)
		canvas.draw_rect(Rect2(point-Vector2(9,6),Vector2(18,13)),INK)
		canvas.draw_rect(Rect2(point-Vector2(9,6),Vector2(18,13)),COLD,false,1.5)
		canvas.draw_line(point+Vector2(-8,0),point+Vector2(8,0),COLD,1.7)
		canvas.draw_rect(Rect2(point-Vector2(2,1),Vector2(4,5)),GOLD)
	if elite and elite.is_alive():
		var p:=elite.get_hit_center()+Vector2(0,-57)
		for i in 2:
			var q:=p-Vector2(0,i*7)
			canvas.draw_polyline(PackedVector2Array([q-Vector2(9,5),q,q+Vector2(9,-5)]),Color("#ff795c"),3.,true)
	for arc in glow:
		var points:=PackedVector2Array([arc.a])
		for i in range(1,16):
			points.append(arc.a.lerp(arc.z,i/16.)+Vector2(2.*cos(i*6.1),sin(i*2.2)*11.))
		points.append(arc.z)
		canvas.draw_polyline(points,Color(COLD,.36),7.,true)
		canvas.draw_polyline(points,Color.WHITE,2.,true)
	for hit in pending:
		canvas.draw_arc(hit.at,92.,0.,TAU,48,Color(GOLD,.52),1.5,true)
		canvas.draw_arc(hit.at,92.*clampf((hit.when-b.elapsed)/.4,0,1),0.,TAU,48,GOLD,2.,true)
