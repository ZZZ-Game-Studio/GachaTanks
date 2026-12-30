class_name AbilityRack
extends RefCounted


var b: BattleController
var t: TankUnit
var history: Array[Vector2] = []
var decoy := Vector2.ZERO
var sentry := Vector2.ZERO
var strike_point := Vector2.ZERO
var rounds_left := 0
var last_sample := -1.0
var saved := false
var repaired := false
var shots := 0
var next_heal := 0.0
var next_strike := 0.0
var next_sentry := 0.0
var target_lead := Vector2.ZERO
var fire_solution:Dictionary = {}
var last_scan := -1.0

func setup(battle:BattleController) -> void:
	b = battle
	t = b.player_tank

func face() -> float:
	return 1.0 if t.aim_angle_deg <= 90.0 else -1.0

func _tip(message:String) -> bool:
	b._deck.notify(message)
	return false

func cast(id:String) -> bool:
	var fx := b.effects
	match id:
		"jump":
			t._vel.y = -320*b.frame.jet
			fx.jet = 0.3
		"overrun":
			fx.overrun = 4.0
		"phase":
			b.cancel_charge()
			if not _teleport(t.position + Vector2(face()*195,0),true):
				return _tip("目标位置没有足够空间")
		"anchor":
			fx.anchor = 5.0
			t._vel = Vector2.ZERO
		"deflect":
			fx.deflect = 3.0
		"reactive","twin","powder","copy":
			if b.has_effect(id):
				return _tip("效果已就绪")
			fx[id] = 86400.0
		"mirror":
			fx.mirror = 2.0
		"wall":
			var at := t.position.x + face()*78
			var lane:=_site(at)
			if lane.y-lane.x<22:
				return _tip("前方空间不足")
			b.terrain.add_foam(Vector2(at,lane.y-20),42,true,Terrain2D.Mat.FOAM,lane.x>=0)
		"borer":
			for i in 6:
				b.terrain.bore(t.position + Vector2(face()*(30+23*i),-35),34)
		"turret":
			var at:=t.position.x-face()*42.
			var lane:=_site(at)
			if lane.y-lane.x<28:
				return _tip("炮台上方空间不足")
			sentry = Vector2(at,lane.y-25)
			fx.turret = 12.0
			next_sentry = b.elapsed+0.4
		"medic":
			_medic()
		"detonate":
			var found := false
			for p in b.active_projectiles.duplicate():
				if is_instance_valid(p) and p.owner_is_player and p._alive:
					p._detonate(null)
					found = true
			if not found:
				return _tip("没有飞行中的己方炮弹")
		"emp","ice":
			var count := 0
			for e:TankUnit in b.brains:
				if not e.is_alive() or t.position.distance_to(e.position)>590:
					continue
				count += 1
				if id=="emp":
					e.apply_emp(3.)
				else:
					e.apply_frost(5.)
					b.brains[e].dir = 0
					b.brains[e].walk = 1.3
				e.queue_redraw()
			if count == 0:
				return _tip("范围内没有敌人")
			fx.pulse = 0.6
		"smoke","wind":
			fx[id] = 6.0
		"decoy":
			fx.decoy = 5.0
			decoy = t.get_hit_center()
		"radar":
			fx.radar = 8.0
		"airdrop":
			var options:Array[String] = []
			for key in b.gun.specs:
				if b.gun.inventory[key] >= 0 and b.gun.inventory[key] < b.gun.specs[key].capacity:
					options.append(key)
			if options.is_empty():
				return _tip("没有可补给的弹仓")
			var key := options[b._rng.randi_range(0,options.size()-1)]
			b.gun.supply(key,2)
			fx.airdrop = 1.0
		"airstrike":
			_strike()
		"rewind":
			if history.size()<29:
				return _tip("需要 3 秒行驶记录")
			b.cancel_charge()
			if not _teleport(history[0],false):
				return _tip("回溯位置已被填满")
		"convert":
			if t.shield<8:
				return _tip("需要 8 点护盾")
			if not b.gun.can_refill():
				return _tip("没有正在装填的弹种")
			t.shield -= 8
			b.gun.tick(8.0,0.0)
		_:
			return false
	return true

func _underground() -> bool:
	return t.track!=null and b.terrain.soil.corridor(roundi(t.position.x),floori(t.position.y)-t.track.height/2).x>=0

func _site(x:float) -> Vector2i:
	if not _underground():
		return Vector2i(-4096,int(b.terrain.get_surface_y(x)))

	var start:=roundi(t.position.x)
	var finish:=roundi(x)
	var dir:=signi(finish-start)
	var probe:=floori(t.position.y)-t.track.height/2
	var lane:=Vector2i.ZERO
	for col in range(start,finish+dir,dir):
		lane=b.terrain.soil.corridor(col,probe)
		if lane.y-lane.x<6:
			return Vector2i.ZERO
		probe=clampi(probe,lane.x+2,lane.y-3)
	return lane

func _teleport(at:Vector2, ground:bool) -> bool:
	var x := clampf(at.x,36,b.terrain.world_width-36)
	var surface := b.terrain.get_surface_y(x)
	var in_gap := t.track!=null and (_underground() if ground else at.y>surface+t.track.height)
	if in_gap:
		if not t.track.place_in_gap(Vector2(x,at.y),ground):
			return false
	else:
		t.position = Vector2(x,surface if ground else minf(surface,at.y))
		if t.track:
			var old_y := t.position.y
			t.track.place_on_top()
			if not ground:
				t.position.y = minf(old_y,t.position.y)
				t.track.grounded=is_equal_approx(t.position.y,t.track._support)
	t._vel = Vector2.ZERO
	b._drive_velocity = 0
	return true

func _medic() -> void:
	b.effects.medic = 12.05
	next_heal = b.elapsed+1.9

func _strike() -> void:
	var target:=b.front.target_in_view()
	if not target:
		return
	strike_point = target.get_hit_center()
	rounds_left = 3
	next_strike = b.elapsed+0.3

func special() -> void:
	match t.passive_id:
		"control":
			b.effects.scan = 6.0
			b.effects.aps = 6.0
		"spark":
			b.effects.twin = 86400.0
			b.effects.powder = 86400.0
		"grove":
			_medic()
			t.shield += 14
		"splash":
			t.shield += 12
			t.heal(8)
		"rush":
			b.effects.rapid = 3.0
		_:
			b.effects.armor = 5.0

func ultimate() -> void:
	var rank := int(b.stars.get("rank",0))
	if rank>=4:
		t.shield += 15
	if rank>=6:
		for id in b.gun.inventory:
			b.gun.supply(id,1)
		b.effects.salute = 12.0
		b.reload_time = 0
	match t.passive_id:
		"lab":
			_strike()
		"control":
			for i in 3:
				_assist(t.get_turret_origin()+Vector2(0,-18),Vector2(face()*220,-350).rotated((i-1)*0.36),23,"homing")
		"spark":
			b._burst_armed = true
		"grove":
			t.heal(25)
			t.shield += 30
			b.effects.mirror = 3.0
		"rush":
			b.effects.rapid = 6.0
			b.effects.overrun = 6.0
			b.reload_time = 0.0
		"splash":
			for e:TankUnit in b.brains:
				if e.is_alive() and b.front.can_engage(e) and absf(e.position.x-t.position.x)<870:
					_assist(e.position+Vector2(0,-235),Vector2(0,380),37,"soda")
					e.apply_frost(5.)

func _assist(origin:Vector2,velocity:Vector2,damage:int,kind:String) -> void:
	var data := b._reg().get_shell(kind).duplicate(true)
	data.damage = damage
	data["mult"] = (1.0+t.dmg_bonus_pct)*float(b.stars.get("damage_mult",1.0))
	var colors:Array[Color] = [ArtUI.GOLD,ArtUI.OCEAN]
	b._spawn_projectile(origin,velocity,data,true,true,t.passive_id,colors)

func extra_count() -> int:
	var n := int(b.mods.get("custom_fan",0))
	if b._burst_armed:
		n += 6
	if b.has_effect("twin") or b.mods.get("dual",false):
		n += 1
	if b.has_effect("salute"):
		n += 2
	if b.mods.get("barrage",false):
		n += 6
	return n


func barrage_damage(id:String)->int:
	return clampi(roundi(float(b.magazine().specs.get(id,{}).get("fire_cd",SortieLoadout.cooldown(id)))*15./1.8),3,15)

func extra_angle(i:int, n:int) -> float:
	if n==1:
		return 0.027
	return (i-(n-1)*0.5)*0.045

func after_shot() -> void:
	shots += 1
	b._burst_armed = false
	b.effects.twin = 0.0
	if int(b.stars.get("rank",0))>=6 and shots%3==0:
		if t.pilot_data.id=="kugong":
			_strike()
		else:
			b.effects.twin = 86400

func mitigate(amount:int, direct:bool) -> int:
	if b.has_effect("reactive") and amount>=12:
		b.effects.reactive = 0.0
		_tip("反应装甲   /   已抵消")
		return 0
	if b.has_effect("armor"):
		amount = roundi(amount*0.4)
	if b.has_effect("anchor"):
		amount = roundi(amount*0.65)
	if not direct and "armour" in b.modules:
		amount = roundi(amount*0.75)
	if "rescue" in b.modules and not saved and amount>=t.hp+t.shield:
		saved = true
		b.cancel_charge()
		t._vel.y = -400
		b.effects.jet = 0.55
		_tip("紧急弹射")
		return t.hp+t.shield-1
	return amount

func after_hit() -> void:
	if t.is_alive() and not repaired and "field_repair" in b.modules and t.hp < 0.35*t.max_hp:
		repaired = true
		t.heal(18)
		_tip("应急维修   +18")

func tick(dt:float) -> void:
	if b.elapsed-last_sample>=0.099:
		history.append(t.position)
		last_sample = b.elapsed
		if history.size()>31:
			history.pop_front()
	if b.has_effect("scan") and b.elapsed-last_scan > 0.20:
		fire_solution = b.solve_ballistic(t,b.enemy_tank,b.wind,0,b.current_shell())
		target_lead = b.enemy_tank.get_hit_center()+b._enemy_motion*1.1
		last_scan = b.elapsed
	if b.has_effect("medic") and b.elapsed>=next_heal:
		t.heal(3)
		next_heal += 2.0
	if rounds_left>0 and b.elapsed>=next_strike:
		rounds_left -= 1
		var offset := (1-rounds_left)*40.0
		var origin := Vector2(strike_point.x+offset,minf(0.0,strike_point.y-330))
		_assist(origin,Vector2(0,600),23,"he")
		next_strike = b.elapsed+0.28
	if b.has_effect("turret") and b.elapsed>=next_sentry and b.front.target_in_view():
		var d := b.front.target_in_view().get_hit_center()-sentry
		var time := clampf(d.length()/450.0,0.45,2.0)
		var v := d/time-0.5*Vector2(b.wind*18,420)*time
		_assist(sentry,v,11,"pop")
		next_sentry = b.elapsed+2.75
	if b.has_effect("anchor"):
		t._vel = Vector2.ZERO
	t.extra_grip = b.has_effect("overrun")
	for p in b.active_projectiles:
		if not p._alive or p.owner_is_player:
			continue
		if t.get_hit_center().distance_to(p.position)>115:
			continue
		if b.has_effect("mirror"):
			var enemy := b.tanks[int(p.shell_data.get("owner_idx",1))]
			var time := clampf(enemy.position.distance_to(p.position)/520.0,0.48,1.7)
			var v := (enemy.get_hit_center()-p.position)/time-Vector2(9*b.wind,210)*time
			_assist(p.position,v,roundi(p.shell_data.damage),"pop")
			p.intercept()
		elif "auto_aps" in b.modules and not b.has_effect("auto_aps") and not b.has_effect("aps"):
			b.effects.auto_aps = 22.0
			b._explode(p.position,20,ArtUI.OCEAN,{})
			p.intercept()
