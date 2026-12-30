class_name Projectile
extends Node2D


signal tunneled(pos:Vector2, amount:int, data:Dictionary)
signal impacted(pos: Vector2, shell_data: Dictionary, owner_is_player: bool, direct_hit_tank: TankUnit)
signal spawn_sub_projectile(pos: Vector2, vel: Vector2, shell_data: Dictionary, owner_is_player: bool)

const FX:=preload("res://scripts/ShellEffects.gd")
var _style:=FX.BLAST
const GRAVITY: float = 420.0
const WIND_SCALE: float = 18.0
const MAX_TRAIL: int = 24
const SUBSTEPS := 4

var launch_origin: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var wind: float = 0.0
var shell_data: Dictionary = {}
var owner_is_player: bool = true
var owner_passive: String = ""
var terrain: Terrain2D = null
var target_tanks: Array[TankUnit] = []
var trail_colors: Array[Color] = []
var trail_style: String = ""

var is_sub_munition: bool = false
var _age: float = 0.0
var _blocked_at_launch := false
var _did_split: bool = false
var _did_anchor_drop: bool = false
var _did_boomerang: bool = false
var _turn_x:=INF
var _turn_point:=Vector2.INF
var _outbound:=0.
var _phase_passes: int = 0
var _bounces_left: int = 0
var _banks:=0
var _restitution: float = 0.7
var _burrow_left: int = 0
var _stone_drill: bool = false
var _bore_radius := 9
var _roll_left: int = 0
var _rolling: bool = false
var _homing_turn: float = 0.0
var _gravity_scale: float = 1.0
var _wind_scale: float = 1.0
var _drop_accum: float = 0.0

var _trail: Array[Vector2] = []
var _core_color: Color = Color("#ffe1a2")
var _alive: bool = true
var tracing := false
var preview_time:=0.
var _simple_trace := false
var _trace_accel_x := 0.0
var _trace_accel_y := 0.0
var _trace_open := PackedInt32Array()
var _trace_top := 0
var _trace_foes:Array[TankUnit]=[]
var _trace_centers:=PackedVector2Array()

var _ghost_holes: Array[Vector2i] = []
var _passing := false
var _phase_entry := Vector2.ZERO


func bind_preview(open_air:PackedInt32Array,fluid_top:int)->void:
	_trace_open=open_air
	_trace_top=fluid_top
	if _homing_turn>0. or str(shell_data.get("kind","pop")) in ["airburst","anchor"]:
		for t in target_tanks:
			if is_instance_valid(t) and t.is_alive() and not t.cloaked and t.is_player!=owner_is_player:
				_trace_foes.append(t)
				_trace_centers.append(t.get_hit_center())

func launch(
	start_pos: Vector2,
	initial_vel: Vector2,
	p_wind: float,
	p_shell: Dictionary,
	p_owner_is_player: bool,
	p_terrain: Terrain2D,
	p_tanks: Array[TankUnit],
	p_is_sub: bool = false,
	p_passive: String = "",
	p_trail_colors: Array[Color] = []
) -> void:
	position = start_pos
	launch_origin = start_pos
	velocity = initial_vel
	wind = p_wind
	shell_data = p_shell
	owner_is_player = p_owner_is_player
	owner_passive = p_passive
	terrain = p_terrain
	target_tanks = p_tanks
	is_sub_munition = p_is_sub
	trail_colors = p_trail_colors
	_core_color = Color.from_string(str(p_shell.get("color", "#ffe1a2")), Color("#ffe1a2"))

	var kind := str(p_shell.get("kind", "pop"))
	if not tracing: _style=FX.family(p_shell.get("sim",kind))


	_blocked_at_launch = not p_is_sub and str(p_shell.get("sim",kind)) in ShotRules.CONTACT_ROUNDS and terrain!=null and terrain.is_solid(position.x,position.y)
	var phys: Dictionary = p_shell.get("physics", {})
	var perk: Dictionary = p_shell.get("perk", {})

	_gravity_scale = float(phys.get("gravity_scale", 1.0))
	_wind_scale = ShotRules.drift_factor(shell_data,owner_passive)


	_restitution = float(perk.get("restitution",phys.get("restitution",0.72)))
	_homing_turn = float(phys.get("homing_turn", 0.0))
	_stone_drill = bool(phys.get("stone_drill", false))
	if kind=="boomerang":


		_outbound=signf(initial_vel.x)
		var closest:=INF
		for unit in p_tanks:
			if not is_instance_valid(unit) or not unit.is_alive() or unit.is_player==owner_is_player or unit.cloaked: continue
			var ahead:=(unit.position.x-position.x)*_outbound
			if ahead>0. and ahead<closest:
				closest=ahead
				_turn_x=unit.position.x+58.*_outbound
				if terrain: _turn_x=clampf(_turn_x,6.,terrain.world_width-6.)

	if not is_sub_munition:
		_bounces_left = int(phys.get("hops", 0)) + int(perk.get("bouncesDelta", 0))
		_burrow_left = mini(12, int(ceil(float(phys.get("burrow_budget", 0)) * 0.22)))
		_bore_radius=22 if terrain and terrain.soil and kind=="drill" else 9
		if _bore_radius>9:


			_burrow_left=ceili(float(_burrow_left)*9./_bore_radius)
		_roll_left = int(phys.get("roll_budget", 0))
		if kind in ["phase","rail"]:
			_phase_passes = 1
	else:
		if kind == "cluster":
			_bounces_left = 1
			_restitution = 0.55

	if tracing:
		_simple_trace = _homing_turn<=0.0 and kind not in ["helix","boomerang","anchor"] and (is_sub_munition or kind not in ["split","prism","airburst"])
		_trace_accel_x = wind * WIND_SCALE * _wind_scale
		_trace_accel_y = GRAVITY * _gravity_scale
	_trail.clear()
	_trail.append(position)


func _find_nearest_enemy() -> TankUnit:
	var best: TankUnit = null
	var best_d := 1e9
	if not _trace_open.is_empty():
		var here:=position
		for i in _trace_centers.size():
			var length:=here.distance_to(_trace_centers[i])
			if length<best_d:
				best_d=length
				best=_trace_foes[i]
		return best
	for t in target_tanks:
		if is_instance_valid(t) and t.is_alive() and not t.cloaked and t.is_player != owner_is_player:
			var d := position.distance_to(t.get_hit_center())
			if d < best_d:
				best_d = d
				best = t
	return best


func preview_path(delta:float,steps:int,pts:PackedVector2Array)->void:


	var q:=position
	var v:=velocity
	var a:=_age
	var time:=preview_time
	var last:=q
	var dt:=delta/SUBSTEPS
	var dx:=_trace_accel_x*dt
	var dy:=_trace_accel_y*dt
	var top:=_trace_top
	var air:=_trace_open
	var width:=air.size()
	var simple:=_simple_trace and not _blocked_at_launch
	for tick in steps:
		time+=delta
		var clear:=simple and not _rolling and not _passing and a+delta<9. and q.y<top
		if clear:
			var sample:=q
			var speed:=v
			for i in SUBSTEPS:
				speed.x+=dx
				speed.y+=dy
				sample+=speed*dt
				if sample.x<0. or sample.x>=width or sample.y>=top or sample.y>=air[floori(sample.x)]:
					clear=false
					break
			if clear:
				q=sample
				v=speed
				a+=delta
		if not clear:
			position=q
			velocity=v
			_age=a
			preview_time=time
			_physics_process(delta)
			q=position
			if not _alive:
				pts.append(q)
				return
			v=velocity
			a=_age
		if last.distance_squared_to(q)>121.:
			pts.append(q)
			last=q
	position=q
	velocity=v
	_age=a
	preview_time=time

func _physics_process(delta: float) -> void:
	if not _alive:
		return
	if _blocked_at_launch:
		_detonate(null)
		return
	_age += delta
	if _age >= 9.0:
		_detonate(null)
		return

	var kind := str(shell_data.get("kind", "pop"))
	var sub_steps := SUBSTEPS
	var sub_dt := delta / float(sub_steps)

	for _s in range(sub_steps):
		var prev_vy := velocity.y


		var in_water := terrain != null and (not tracing or position.y>=_trace_top) and terrain.is_water(position.x, position.y)
		if in_water:
			velocity *= (1.0 - 1.8 * sub_dt)

		if _rolling:
			_step_roller(sub_dt)
			if not _alive:
				return
			continue

		velocity.x += wind * WIND_SCALE * _wind_scale * sub_dt
		velocity.y += GRAVITY * _gravity_scale * sub_dt


		if kind == "helix":
			var perp := Vector2(-velocity.y, velocity.x).normalized()
			position += perp * sin(_age * 19.0) * 150.0 * sub_dt
		elif kind=="boomerang" and not _did_boomerang and ((_turn_x==INF and _age>.55) or (_turn_x!=INF and (position.x-_turn_x)*_outbound>=0.)):
			_did_boomerang = true
			_turn_point=position
			velocity.x=-_outbound*clampf(absf(velocity.x)*.40,100.,248.)
			velocity.y=maxf(velocity.y*.62,32.)
			if not tracing: FX.ricochet(get_parent(),position,Vector2(_outbound,0))
		elif _homing_turn > 0.0 and _age > 0.22:
			var enemy := _find_nearest_enemy()
			if enemy != null:


				var offset:=enemy.get_hit_center()-position
				var speed:=velocity.length()
				var eta:=offset.x/velocity.x if absf(velocity.x)>80. and offset.x*velocity.x>0. else offset.length()/maxf(120.,speed)
				eta=clampf(eta,0.,1.65)
				var acceleration:=Vector2(wind*WIND_SCALE*_wind_scale,GRAVITY*_gravity_scale)
				var desired:=(offset-acceleration*(.5*eta*eta)).normalized()*speed
				var response:=14.+22.*(1.-smoothstep(.0,.6,eta))
				velocity=velocity.lerp(desired,clampf(_homing_turn*response*sub_dt,0.,.25))
		elif kind == "anchor" and not _did_anchor_drop and _age > 0.25:
			var enemy := _find_nearest_enemy()
			if enemy != null and absf(position.x - enemy.position.x) < 34.0 and position.y < enemy.position.y - 20.0:
				_did_anchor_drop = true
				velocity.x *= 0.12
				velocity.y = maxf(velocity.y, 440.0)

		position += velocity * sub_dt


		if not is_sub_munition and not _did_split and _age > 0.20:
			if kind == "split" and prev_vy <= 0.0 and velocity.y > 0.0:
				_did_split = true
				_trigger_air_split()
			elif kind == "prism" and prev_vy <= 0.0 and velocity.y > 0.0:
				_did_split = true
				_trigger_prism_split()
			elif kind == "airburst":
				var enemy := _find_nearest_enemy()
				var apex:=prev_vy<=0. and velocity.y>0.
				var release:=apex
				if enemy:
					var gap:=enemy.position-position
					var overhead:=absf(gap.x)<46. and gap.y>36.
					var descending:=velocity.y>0. and gap.y<=55. and gap.y>21.
					release=overhead or descending or (apex and gap.x*velocity.x<=0.)
				if release:
					_did_split = true
					_trigger_airburst()
					_detonate(null)
					return


		if not tracing and not is_sub_munition and (kind == "raincloud" or kind == "comet"):
			_drop_accum += sub_dt
			if _drop_accum >= 0.09 and terrain != null:
				_drop_accum = 0.0
				if kind == "raincloud":
					terrain.add_water(position + Vector2(0, 8), 8.0, 1.0)
				else:
					terrain.add_fire(position + Vector2(0, 8), 7.0)


		if position.x < -80.0 or position.x > float(terrain.world_width) + 80.0 or position.y > float(Terrain2D.HEIGHT) + 60.0:
			_detonate(null)
			return


		if not _trace_open.is_empty() and not _passing and position.x>=0 and position.x<_trace_open.size() and position.y<_trace_top and position.y<_trace_open[floori(position.x)]:
			continue


		for t in target_tanks:
			if not is_instance_valid(t) or not t.is_alive():
				continue
			if _age < 0.16 and t.is_player == owner_is_player:
				continue
			if position.distance_to(t.get_hit_center()) <= (30.0 if t.is_boss else 20.0):
				_detonate(t)
				return


		if terrain != null and terrain.is_solid(position.x, position.y):

			if terrain.soil and position.y>=Terrain2D.BEDROCK_ROW and (_burrow_left>0 or not _ghost_holes.is_empty()):
				_detonate(null)
				return
			if tracing and not _ghost_holes.is_empty():
				var coord := terrain.world_to_grid(position)
				var drilled := false
				for hole in _ghost_holes:
					if hole.distance_squared_to(coord)<=_bore_radius*_bore_radius:
						drilled = true
						break
				if drilled:
					continue
			var mat := terrain.get_mat_at(position.x, position.y)
			if _phase_passes > 0:
				if not _passing:
					_phase_entry=position
				_passing = true


				var depth := position.distance_to(_phase_entry) if terrain.soil else position.y-terrain.get_surface_y(position.x)
				if depth >= (34.0 if kind=="rail" else 90.0) or position.y >= Terrain2D.BEDROCK_ROW-2:
					_detonate(null)
					return
				continue
			elif _roll_left > 0:
				if terrain.soil:
					var surface := terrain.soil.corridor(floori(position.x),floori(position.y)-6)
					if velocity.y<0 or surface.y-surface.x<6 or surface.y>position.y+2:
						_detonate(null)
						return
					position.y=surface.y-3.
				else:
					position.y=terrain.get_surface_y(position.x)-3.
				_rolling = true
				if absf(velocity.x) < 60.0:
					velocity.x = 120.0 if velocity.x >= 0.0 else -120.0
				continue
			elif _bounces_left > 0:
				_bounces_left -= 1
				_banks+=1
				var slope := terrain.get_slope_angle(position.x, 10.0)
				var normal := Vector2(sin(slope), -cos(slope)).normalized()
				if terrain.soil:
					normal = _impact_normal()
				if kind == "mirror":
					velocity = -velocity * _restitution
				else:
					velocity = velocity.bounce(normal) * _restitution
				if not tracing:
					FX.ricochet(get_parent(),position,normal)
				position += normal * 5.0
			elif _burrow_left > 0:
				if mat == Terrain2D.Mat.STONE and not _stone_drill:
					_detonate(null)
					return
				_burrow_left -= 1
				if tracing:
					_ghost_holes.append(terrain.world_to_grid(position))
				else:
					var before:=terrain.solid_removed
					if kind in ["drill","burrow","bunker"]:
						terrain.bore(position, _bore_radius, _stone_drill)
					else:
						terrain.carve_crater(position, _bore_radius, _stone_drill)
					if terrain.solid_removed>before:
						tunneled.emit(position,terrain.solid_removed-before,shell_data)
				velocity *= 0.96
			else:
				_detonate(null)
				return

		elif _passing:
			_passing = false
			_phase_passes -= 1

	if tracing:
		return
	_trail.append(position)
	if _trail.size() > MAX_TRAIL:
		_trail.pop_front()
	queue_redraw()


func _impact_normal() -> Vector2:
	var n:=Vector2.ZERO
	for y in range(-4,5):
		for x in range(-4,5):
			if x*x+y*y<=16 and not terrain.is_solid(position.x+x,position.y+y):
				n+=Vector2(x,y)
	if n.length_squared()<.01 or n.dot(velocity)>=0:
		return -velocity.normalized()
	return n.normalized()

func _step_roller(sub_dt: float) -> void:
	_roll_left -= 1
	var slope := terrain.get_slope_angle(position.x, 10.0)
	if terrain.soil:
		var x := floori(position.x)
		var y := floori(position.y)-3
		var ahead := mini(y+13,terrain.soil.interval_below(x+5,y))
		var behind := mini(y+13,terrain.soil.interval_below(x-5,y))
		slope = atan2(ahead-behind,10.)
	velocity.x += sin(slope) * 420.0 * sub_dt
	velocity.x = clampf(velocity.x * (1.0 - 0.35 * sub_dt), -260.0, 260.0)
	position.x = clampf(position.x + velocity.x * sub_dt, 10.0, float(terrain.world_width) - 10.0)
	if terrain.soil:
		var lane := terrain.soil.corridor(floori(position.x),floori(position.y)-3)
		if lane.y-lane.x<6:
			_detonate(null)
			return
		if lane.y>position.y+9.:
			_rolling=false
			velocity.y=0
			return
		position.y=lane.y-3.
	else:
		position.y=terrain.get_surface_y(position.x)-3.0

	for t in target_tanks:
		if is_instance_valid(t) and t.is_alive() and position.distance_to(t.get_hit_center()) <= 22.0:
			_detonate(t)
			return
	if _roll_left <= 0 or absf(velocity.x) < 15.0:
		_detonate(null)


func _trigger_air_split() -> void:
	var sub := shell_data.duplicate(true)
	sub["damage"] = maxi(10, int(round(float(shell_data.get("damage", 13)) * 1.05)))
	sub["radius"] = maxi(4, int(shell_data.get("radius", 5)))
	spawn_sub_projectile.emit(position, velocity + Vector2(-78.0, -35.0), sub, owner_is_player)
	spawn_sub_projectile.emit(position, velocity + Vector2(78.0, -35.0), sub, owner_is_player)


func _trigger_prism_split() -> void:
	var sub := shell_data.duplicate(true)
	sub["damage"] = maxi(11, int(shell_data.get("damage", 12)))
	sub["radius"] = maxi(4, int(shell_data.get("radius", 5)))


	var base_v:=velocity*1.035
	spawn_sub_projectile.emit(position, base_v.rotated(-.106), sub, owner_is_player)
	spawn_sub_projectile.emit(position, base_v.rotated(.106), sub, owner_is_player)


func _trigger_airburst() -> void:
	var sub := shell_data.duplicate(true)
	sub["damage"] = maxi(9, int(shell_data.get("damage", 10)))
	sub["radius"] = maxi(4, int(shell_data.get("radius", 5)))
	var carry:=clampf(velocity.x*.18,-96.,96.)
	for vx in [-110.0, -38.0, 38.0, 110.0]:
		spawn_sub_projectile.emit(position, Vector2(vx+carry, 190.0), sub, owner_is_player)


func intercept() -> void:
	_alive = false
	queue_free()


func deflect(side: float) -> void:
	_homing_turn = 0.0
	velocity = Vector2(400 * side, -240)


func _detonate(direct_tank: TankUnit) -> void:
	if not _alive:
		return
	_alive = false
	if not is_sub_munition and str(shell_data.get("kind","")) in ["cluster","meteor","geyser"]:
		var kind := str(shell_data.kind)
		var count := 5 if kind=="cluster" else 3
		var data := shell_data.duplicate(true)
		data.damage = 9 if kind=="cluster" else 12
		if kind=="geyser":
			data.sim = "ember"
		for i in count:
			var side := float(i)-(count-1)*0.5
			var pos := position - Vector2(0,10)
			var vel := Vector2(side*68,-178+absf(side)*25)
			if kind=="meteor":
				pos = Vector2(position.x + side * 36, minf(0,position.y-300))
				vel = Vector2(0,460)
			spawn_sub_projectile.emit(pos,vel,data,owner_is_player)


	var impact:=shell_data
	if _banks>0 or _did_boomerang:
		impact=shell_data.duplicate()
		impact.banks=_banks
		if _did_boomerang: impact.returned=true
	impacted.emit(position,impact,owner_is_player,direct_tank)
	if not tracing:
		queue_free()


func _draw_base_trail(c0:Color) -> void:
	var c1 := trail_colors[trail_colors.size() - 1] if trail_colors.size() > 1 else c0

	var ribbon:=PackedVector2Array()
	var ink:=PackedColorArray()
	for i in range(1, _trail.size()):
		var p0 := _trail[i - 1] - position
		var p1 := _trail[i] - position
		var frac := float(i) / float(_trail.size())
		var col := c0.lerp(c1, frac)
		col.a = frac * 0.78
		var offset:=(p1-p0).orthogonal().normalized()*lerpf(.8,3.2,frac)
		ribbon.append(p0-offset)
		ribbon.append(p1-offset)
		ribbon.append(p1+offset)
		ribbon.append(p0+offset)
		for j in 4: ink.append(col)
	ArtUI.quads(self,ribbon,ink)


func _draw() -> void:
	var c0 := trail_colors[0] if not trail_colors.is_empty() else _core_color
	if trail_style=="" or trail_colors.is_empty():
		_draw_base_trail(c0)
	else:
		CosmeticVFX.ribbon(self,_trail,position,trail_colors,trail_style)
	if not is_sub_munition and _style!=FX.BLAST:
		var dir:=velocity.normalized()
		var side:=dir.orthogonal()
		var accent:=Color(FX.TINT[_style],.88)
		match _style:
			FX.SEEK:
				var margin:=5.+3.*(1.-smoothstep(.0,.22,_age))
				for sign_value in [-1.,1.]:
					var fin:Vector2=side*margin*sign_value
					draw_polyline(PackedVector2Array([-dir*13.+fin*1.41,-dir*5.+fin,dir*2.+fin]),accent,1.7)
			FX.RETURNING:
				var a:=_age*12.
				var tint:=Color("#ffdf77") if _did_boomerang else accent
				draw_arc(Vector2.ZERO,10,a,a+3.9,18,tint,2.7,true)
				draw_arc(Vector2.ZERO,7,a+.48,a+3.25,14,Color.WHITE,1.25)
			FX.PRISM:
				for i in 3:
					var color:Color=[Color("#9efeff"),Color("#ffa4ed"),Color("#e5cfff")][i]
					draw_line(side*float(i-1)*3.-dir*5.,side*float(i-1)*7.-dir*21.,color,1.7)
			FX.AIRBURST:
				for i in 4:
					var v:=Vector2.DOWN.rotated((i-1.5)*.42)
					draw_line(v*6.,v*11.,accent,1.7)
			FX.ICE:
				for i in 3:
					var arm:=Vector2.from_angle(_age*4.+PI*i/3.)*8.8
					draw_line(-arm,arm,accent,1.8)
			FX.FLAME, FX.RAIL:
				var distance:=20.+sin(_age*57.)*4.
				for sign_value in [-1.,1.]:
					draw_line(-dir*3.+side*sign_value*3.2,-dir*distance+side*sign_value*5.,accent,1.4)
			FX.WATER:
				for i in range(2,mini(_trail.size(),14),4):
					var at:=_trail[-i]-position+side*7.*sin(_age*8.+i)
					ArtUI.dot(self,at,2.25,accent)
					ArtUI.dot(self,at-Vector2(0,1),.92,Color.WHITE)
			FX.ARC, FX.EMP:
				if _trail.size()>4:
					var streak:=PackedVector2Array([_trail[-5]-position,-dir*12.+side*5.,-dir*10.-side*4.,Vector2.ZERO])
					draw_polyline(streak,Color.WHITE,1.6)
			FX.ROCK:
				for i in 3:
					var center:=-dir*(5.+i*5.)
					draw_polyline(PackedVector2Array([center+side*5.5,center+dir*4.,center-side*5.5]),accent,1.4)
			_:
				draw_arc(Vector2.ZERO,8.3,_age*7.,_age*7.+4.67,16,accent,1.8)
	ArtUI.dot(self,Vector2.ZERO,9.8,Color(c0,.34))
	if shell_data.get("model"):
		draw_set_transform(Vector2.ZERO,velocity.angle())
		draw_texture_rect(shell_data.model,Rect2(-11,-11,22,22),false)
		draw_set_transform(Vector2.ZERO)
		return
	ArtUI.dot(self,Vector2.ZERO,5.2,_core_color)
	ArtUI.dot(self,Vector2.ZERO,2.6,Color.WHITE)
