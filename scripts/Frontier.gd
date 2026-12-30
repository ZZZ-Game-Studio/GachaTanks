class_name Frontier
extends RefCounted

const ROLES := {"tank":"战车","scout":"突击车","turret":"炮台","drone":"无人机","guard":"盾卫","repair":"工程车","boss":"首领"}
var b:BattleController
var crates:Array[Vector2] = []
var boss:TankUnit
var armor_active := false
var pods:Array = []
var repair_time := 0.0
var boss_time := 0.0
var warned := false
var strike_at := Vector2.ZERO
var last_ram := -10.0
var boss_spec:Dictionary={}
var enraged:=false
var counter_window:=0.
var next_deflect_notice:=0.

static func lineup(wave:int) -> Array[String]:
	var units:Array[String] = []
	var rotation := ["tank","scout","turret","drone","guard","repair"]
	for i in EndlessRules.enemy_count(wave):
		var role:String = rotation[(wave+i-1)%mini(rotation.size(),maxi(1,wave))]
		if i==0 and wave<=2:
			role="tank"
		if i==EndlessRules.enemy_count(wave)-1 and EndlessRules.has_boss(wave):
			role="boss"
		units.append(role)
	return units

static func forecast(wave:int) -> String:
	var names:PackedStringArray = []
	for role in lineup(wave):
		names.append(ROLES[role])
	return "   ·   ".join(names)

func setup(battle:BattleController) -> void:
	b = battle
	if b.wave==0:
		return
	boss_spec=EndlessRules.boss_spec(b.wave) if EndlessRules.has_boss(b.wave) else {}
	var order := lineup(b.wave)
	if b.community:
		order.clear()
		boss_spec=b.mods.mission.boss
		for foe in b.community.enemies: order.append(foe.role)
	for i in order.size():
		var e := b.tanks[i+1]
		e.role = order[i]
		if b.community:
			e.is_boss=e.role=="boss"
			e.scale=Vector2.ONE
			e.drive_scale=.55 if e.is_boss else .78
		if i>0 and i%2==1:
			e.position.x -= 270
			e.position.y = b.terrain.get_surface_y(e.position.x)
		var rate := 1.0
		match e.role:
			"drone":
				e.position.y -= 115
				rate = 0.65
				e.hull_scale = 0.78
			"turret":
				e.drive_scale = 0
				e.shield += 8
			"scout":
				e.drive_scale = 1.38
				rate = 0.78
			"guard":
				e.shield += 24
				e.drive_scale = 0.5
				e.hull_scale = 1.13
			"repair":
				rate = 0.84
			"boss":
				boss = e
				e.approach_shield=true
				e.scale = Vector2.ONE
				e.hull_scale = 1.62
				armor_active = true
				pods = [true,true]
				boss_time = 3.95
		e.max_hp = maxi(10,roundi(e.max_hp*rate))
		if b.community:
			var custom:Dictionary=b.community.enemies[i]
			e.max_hp=int(custom.hp)
			e.shield=int(custom.pilot.stats.armor)
			e.drive_scale*=float(custom.pace)
		e.hp = e.max_hp
		if e==boss and not b.community: e.reserve_hp=e.max_hp/2
		e.queue_redraw()
		var x := e.position.x - 320.0
		crates.append(Vector2(x,b.terrain.get_surface_y(x)-14))

func can_engage(e:TankUnit) -> bool:
	if not b.wave:
		return true
	var screen := e.position.x-b.camera.position.x
	return screen>12 and screen<1268


func target_in_view()->TankUnit:
	if not b.wave:
		return b.enemy_tank
	var visible:TankUnit
	var best:=INF
	for e:TankUnit in b.brains:
		if e.is_alive() and can_engage(e):
			var gap:=absf(e.position.x-b.player_tank.position.x)
			if gap<best:
				visible=e
				best=gap
	return visible

func deflect(t:TankUnit)->bool:
	if t.reserve_hp>0 and t.hp<=t.reserve_hp: return true
	if not t.approach_shield: return false
	if b.elapsed>=next_deflect_notice:
		b._deck.notify("首领远距防护    /    驶近解除，远射可拆装甲舱")
		next_deflect_notice=b.elapsed+2.8
	return true

func update(dt:float) -> void:
	if b.local or not b.player_tank.is_alive():
		return
	var t := b.player_tank
	for e:TankUnit in b.brains:
		if not e.is_alive():
			continue
		if e.role=="drone":
			var x := e.position.x
			if e.frost_turns<=0 and e.emp_turns<=0 and b.brains[e].lock<=0:
				x = clampf(x+sin(b.elapsed*1.58)*64*dt,45,b.terrain.world_width-45)
			e.position = Vector2(x,b.terrain.get_surface_y(x)-118+cos(b.elapsed*2.7)*17)
		if b.wave and (not can_engage(e) or absf(e.position.x-t.position.x)>835):
			b.brains[e].lock = 0.0
			b.brains[e].wait = maxf(0.9,float(b.brains[e].wait))
			e.is_charging = false
	if not b.wave:
		return
	for i in range(crates.size()-1,-1,-1):
		var p := crates[i]
		p.y = b.terrain.get_surface_y(p.x)-14
		crates[i] = p
		if t.get_hit_center().distance_to(p)<44:
			_collect(i)
	repair_time -= dt
	if repair_time<=0:
		repair_time = 6.0
		for e:TankUnit in b.brains:
			if e.role=="repair" and e.is_alive() and can_engage(e) and e.emp_turns<=0:
				for ally:TankUnit in b.brains:
					if ally != e and e.position.distance_to(ally.position)<560 and ally.heal(6)>0:
						b._explode(ally.position,12,Color("#82fcbd"),{},"+6")
	if is_instance_valid(boss) and boss.is_alive() and boss.approach_shield:
		var screen:=boss.position.x-b.camera.position.x
		if screen>76. and screen<1204. and absf(t.position.x-boss.position.x)<=900.:
			boss.approach_shield=false
			b._deck.notify("%s    /    远距防护解除"%boss_spec.name)
	if is_instance_valid(boss) and boss.is_alive() and not boss.approach_shield:
		if counter_window>0:
			counter_window=maxf(0.,counter_window-dt)
			if counter_window<=.00001:
				counter_window=0.
				boss.reserve_hp=0
		if boss.hp*2<=boss.max_hp and not enraged and boss_spec.shell!="":
			enraged=true


			warned=false
			boss_time=2.8
			if boss.reserve_hp:
				counter_window=2.8
				b._deck.notify("%s    /    半血护盾 2.8 秒，准备躲避三路反击"%boss_spec.name)
			else:
				b._deck.notify("%s   /   狂暴阶段"%boss_spec.name)
	if is_instance_valid(boss) and boss.is_alive() and not boss.approach_shield and can_engage(boss) and boss.emp_turns<=0 and boss_spec.shell!="":
		boss_time -= dt
		if boss_time<1.65 and not warned:
			warned = true
			strike_at = t.position
			var strike:String={"inferno":"燃烧空袭","frost":"冰冻空袭","sandstar":"落沙空袭"}.get(boss_spec.shell,boss_spec.name)
			b._deck.notify("%s   /   驶离预警区"%strike)
		if boss_time<=0:
			boss_time = 7.5 if boss.hp>boss.max_hp/2 else 5.6
			warned = false
			var shell := b._reg().get_shell(boss_spec.shell).duplicate(true)

			shell.physics.wind_scale=0.
			shell["owner_idx"] = b.tanks.find(boss)
			shell["mult"] = float(b.community.enemies[b.tanks.find(boss)-1].power) if b.community else float(b.mods.get("enemy_damage_mult",1))
			var colors:Array[Color] = [Color(boss_spec.tint),ArtUI.GOLD]
			var lanes:=[-86.,0.,86.] if enraged else [0.]
			for x:float in lanes:
				var sx:=clampf(strike_at.x+x,5.,b.terrain.world_width-5.)
				b._spawn_projectile(Vector2(sx,8),Vector2(0,710),shell,false,true,"",colors)
	elif warned:
		warned = false
		boss_time = 3.0

func _collect(index:int) -> void:
	crates.remove_at(index)
	var gain := int(Arsenal.rules().crate_scrap)
	b.scrap += gain
	b._deck.notify("回收补给箱     /     废铁 +%d"%gain)

func pod_position(i:int) -> Vector2:
	return boss.position + Vector2(-41.0+i*82.0,-30)

func salvage(pos:Vector2, radius:float) -> void:
	for i in range(crates.size()-1,-1,-1):
		if pos.distance_to(crates[i])<radius+19:
			_collect(i)
	if armor_active and boss.is_alive():
		for i in 2:
			if pods[i] and pod_position(i).distance_to(pos)<=radius+12:
				pods[i]=false
				b._deck.notify("首领装甲破坏")
		armor_active = pods.has(true)

func ram(t:TankUnit,other:TankUnit,speed:float) -> void:
	if b.local or t != b.player_tank or absf(speed)<120 or b.elapsed-last_ram<2.0:
		return
	last_ram = b.elapsed
	other.apply_knockback(Vector2(speed*0.95,-92))
	var hit := 10
	if b.mods.get("kinetic",false):
		hit = 20
		t.shield += 12
	other.apply_damage(hit)
	b._explode(other.position,18,ArtUI.GOLD,{},"−%d"%hit)

func draw_crates(canvas:Node2D) -> void:
	for p in crates:
		canvas.draw_rect(Rect2(p-Vector2(16,13),Vector2(32,26)),ArtUI.INK)
		canvas.draw_rect(Rect2(p-Vector2(14,11),Vector2(28,22)),ArtUI.GOLD,false,2.0)
		canvas.draw_line(p+Vector2(-14,-3),p+Vector2(14,-3),ArtUI.GOLD,2)
		canvas.draw_line(p+Vector2(-5,3),p+Vector2(5,3),ArtUI.GOLD,3)
		canvas.draw_line(p+Vector2(0,-1),p+Vector2(0,8),ArtUI.GOLD,3)
		var y := -24+sin(b.elapsed*4)*3
		canvas.draw_polyline(PackedVector2Array([p+Vector2(-6,y),p+Vector2(0,y+5),p+Vector2(6,y)]),ArtUI.GOLD,2.6,true)

func draw_field(canvas:Node2D) -> void:
	if b.wave:
		b.expedition.draw(canvas)


	if boss and boss.is_alive():
		var pos:=boss.position+Vector2(0,-47.*boss.hull_scale-29.-(9 if boss.buried else 0))
		canvas.draw_rect(Rect2(pos-Vector2(32,12),Vector2(64,23)),ArtUI.INK)
		canvas.draw_string(ArtUI.font("italic"),pos+Vector2(-31,6),"BOSS",HORIZONTAL_ALIGNMENT_CENTER,62,19,ArtUI.GOLD)
		if counter_window>0:
			canvas.draw_arc(boss.get_hit_center(),68,-PI/2,TAU*(counter_window/2.8)-PI/2,54,ArtUI.OCEAN,4,true)
		elif boss.approach_shield:
			canvas.draw_arc(boss.get_hit_center(),66,0,TAU,40,ArtUI.GOLD,3,true)
	if armor_active and boss.is_alive():
		for i in 2:
			if pods[i]:
				var p := pod_position(i)
				canvas.draw_circle(p,13,ArtUI.INK)
				canvas.draw_circle(p,10,Color("#ff9374"),false,3,true)
				canvas.draw_circle(p,5+sin(b.elapsed*7)*2,Color("#ff6d4d"))
	if warned:
		var tone:=Color(boss_spec.tint)
		var lanes:=[-86.,0.,86.] if enraged else [0.]
		for x:float in lanes:
			var p:=strike_at+Vector2(x,0.)
			p.x=clampf(p.x,5.,b.terrain.world_width-5.)
			canvas.draw_rect(Rect2(p.x-44,0,88,p.y),Color(tone,.14))
			canvas.draw_arc(p,47,PI,TAU,40,tone,3,true)
			canvas.draw_dashed_line(Vector2(p.x,0),p,tone,2,7)
