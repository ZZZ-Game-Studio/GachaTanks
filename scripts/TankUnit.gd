class_name TankUnit
extends Node2D


signal hp_changed(current_hp: int, max_hp: int)
signal defeated(tank: TankUnit)

const HULL_HALF_W: float = 22.0
const HULL_HEIGHT: float = 16.0
const BARREL_LENGTH: float = 29.0
const BASE_MOVE_SPEED: float = 105.0
const BASE_MAX_CLIMB_PX: float = 14.0
const PASSIVE_STEP_PX: float = 4.0
const WORLD_MARGIN: float = 36.0
const SETTLE_GRAVITY: float = 680.0
const MAX_LAUNCH_SPEED: float = 760.0
const MIN_LAUNCH_SPEED: float = 180.0
const FROST_SPEED:=0.65
const FROST_FUEL:=0.55
const EMP_FUEL:=0.25

var pilot_data: Dictionary = {}
var passive_id: String = ""
var exclusive_weapon: Dictionary = {}
var cosmetics: Dictionary = {}

var is_player: bool = true
var team_color: Color = Color("#38bdf8")
var avatar_texture: Texture2D = null

var max_hp: int = 100
var hp: int = 100
var shield: int = 0
var approach_shield:=false


var reserve_hp:=0

func exposed_hp()->int:
	return maxi(0,hp-reserve_hp)
var max_fuel: float = 120.0
var fuel: float = 120.0
var dmg_bonus_pct: float = 0.0


var role := "tank"
var chassis_id := "medium"
var hull_scale := 1.0
var extra_grip := false
var is_boss := false
var cloaked := false
var drive_scale := 1.0
var is_wet: bool = false
var is_burning: bool = false


var _frost_left:=0.
var _emp_left:=0.
var frost_turns:int:
	get: return ceili(maxf(_frost_left-.000001,0.))
	set(value): _frost_left=maxi(value,0)
var emp_turns:int:
	get: return ceili(maxf(_emp_left-.000001,0.))
	set(value): _emp_left=maxi(value,0)


var aim_angle_deg: float = 42.0
var power_ratio: float = 0.62
var is_active_turn: bool = false
var is_charging: bool = false
var show_aim_arc: bool = false
var current_wind: float = 0.0

var track: TrackContact
var buried := false
var covered_ports := 0
var air_clock := 0.0
var air_flash := 0.0
var air_damage := 0
var clear_shots := 0
var cover_depth := 0
var _vel: Vector2 = Vector2.ZERO
var _is_falling: bool = false
var _body_tilt: float = 0.0
var _wheel_phase: float = 0.0
var _pulse_time: float = 0.0
var _hit_flash: float = 0.0
var _muzzle_flash: float = 0.0
var _rim:Color
var _ink := ShaderMaterial.new()
var _armor_meshes:Dictionary={}
var _hull_ratio:=-1.
var _custom_step:=Vector2.ZERO


func setup(p_pilot: Dictionary, p_is_player: bool, spawn_x: float, terrain: Terrain2D, p_cosmetics: Dictionary = {}) -> void:
	pilot_data = p_pilot
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_ink.shader = preload("res://assets/art/terrain/silhouette.gdshader")
	_rim = Color("#affaff") if p_is_player else Color("#ffd3aa")
	_ink.set_shader_parameter("rim",_rim)
	material = _ink
	is_player = p_is_player
	passive_id = str(p_pilot.get("kit", ""))
	cosmetics = p_cosmetics

	var stats: Dictionary = p_pilot.get("stats", {})
	max_hp = int(stats.get("hp", 100))
	hp = max_hp
	shield = int(stats.get("armor", 0))
	dmg_bonus_pct = ShotRules.damage_bonus(p_pilot)
	max_fuel = 95.0 + float(stats.get("fuel", 3)) * 12.0
	if passive_id == "rush":
		max_fuel *= 1.25
	fuel = max_fuel

	is_wet = false
	is_burning = false
	frost_turns = 0
	emp_turns = 0

	var col_str := str(p_pilot.get("color", "#38bdf8" if p_is_player else "#f43f5e"))
	team_color = Color.from_string(col_str, Color("#38bdf8" if p_is_player else "#f43f5e"))
	aim_angle_deg = 42.0 if p_is_player else 138.0
	power_ratio = 0.60

	var reg := get_node_or_null("/root/DataRegistry") as GameDataRegistry
	var assets: Dictionary = p_pilot.get("assets", {})
	var avatar_path := str(assets.get("avatar", ""))
	if reg != null and not avatar_path.is_empty():
		avatar_texture = reg.load_texture(avatar_path)

	var ex_id := str(p_pilot.get("exclusive_weapon_id", ""))
	if reg != null and not ex_id.is_empty():
		exclusive_weapon = reg.get_weapon(ex_id)
	else:
		exclusive_weapon = {}

	var sy := terrain.get_surface_y(spawn_x)
	position = Vector2(spawn_x, sy)
	_body_tilt = clampf(terrain.get_slope_angle(spawn_x, 12.0), -0.55, 0.55)
	_vel = Vector2.ZERO
	_is_falling = false
	queue_redraw()


func set_cosmetics(p_cosmetics: Dictionary) -> void:
	cosmetics = p_cosmetics
	queue_redraw()


func apply_frost(duration:float)->void:
	_frost_left=maxf(_frost_left,duration)

func apply_emp(duration:float)->void:
	_emp_left=maxf(_emp_left,duration)

func advance_status(dt:float)->void:
	if _frost_left>0.: _frost_left=maxf(0.,_frost_left-dt)
	if _emp_left>0.: _emp_left=maxf(0.,_emp_left-dt)

func reset_turn_resources() -> void:
	var fuel_mult := 1.0
	if emp_turns > 0:
		fuel_mult *= EMP_FUEL
		emp_turns -= 1
	if frost_turns > 0:
		fuel_mult *= FROST_FUEL
		frost_turns -= 1
	fuel = max_fuel * fuel_mult
	queue_redraw()


func trigger_muzzle_flash() -> void:
	_muzzle_flash = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	_pulse_time += delta
	if air_flash>0:
		air_flash=maxf(0.,air_flash-delta)
		queue_redraw()
	if buried:
		queue_redraw()
	var flash:=_hit_flash>0. or _muzzle_flash>0.
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 3.5)
	if _muzzle_flash > 0.0:
		_muzzle_flash = maxf(0.0, _muzzle_flash - delta * 6.5)
	if is_active_turn or is_charging or role != "tank" or flash or not cosmetics.get("aura", {}).is_empty():
		queue_redraw()


func _reachable_x(dx: float, terrain: Terrain2D, max_step: float) -> float:
	var goal := clampf(position.x + dx, WORLD_MARGIN, terrain.world_width - WORLD_MARGIN)

	goal = Vector2(goal, 0.0).x
	var start := floori(position.x)
	var end := floori(goal)
	var direction := signi(end - start)
	if direction != 0:
		for col in range(start + direction, end + direction, direction):
			if position.y - terrain.get_surface_y(col) > max_step:


				var edge := Vector2(col - 0.001, 0.0).x if direction > 0 else float(col + 1)
				return maxf(position.x, edge) if direction > 0 else minf(position.x, edge)
	return goal


func at_world_edge(direction: float, terrain: Terrain2D) -> bool:
	return (direction < 0 and position.x <= WORLD_MARGIN) or (direction > 0 and position.x >= terrain.world_width - WORLD_MARGIN)


func push_horizontal(dx: float, terrain: Terrain2D) -> bool:
	if buried:
		return false
	if track:
		return track.push(dx)
	var start := position.x
	position.x = _reachable_x(dx, terrain, PASSIVE_STEP_PX)
	return absf(position.x - start - dx) < 0.0005


func move_horizontal(dir: float, delta: float, terrain: Terrain2D) -> bool:
	if buried or fuel <= 0.5 or absf(dir) < 0.01:
		return false
	var speed := BASE_MOVE_SPEED * drive_scale * (1.18 if passive_id == "rush" else 1.0)
	if frost_turns > 0:
		speed *= FROST_SPEED
	if track:
		return track.drive(dir,speed,delta)
	var max_climb := BASE_MAX_CLIMB_PX + (4.0 if passive_id == "rush" else 0.0)

	if extra_grip:
		max_climb += 20
	var target_x := _reachable_x(dir * speed * delta, terrain, max_climb)
	var step := target_x - position.x
	if is_zero_approx(step):
		return false
	var cur_y := position.y
	var new_y := terrain.get_surface_y(target_x)
	var moved_dist := absf(step)
	position.x = target_x
	if new_y > cur_y + PASSIVE_STEP_PX or _vel.y < 0.0:
		_is_falling = true
	else:
		position.y = new_y
		_body_tilt = lerpf(_body_tilt, clampf(terrain.get_slope_angle(target_x, 12.0), -0.55, 0.55), 0.35)

	fuel = maxf(0.0, fuel - moved_dist * 0.65)
	_wheel_phase += step * 0.25
	queue_redraw()
	return true


func adjust_aim(delta_deg: float) -> void:
	aim_angle_deg = clampf(aim_angle_deg + delta_deg, 2.0, 178.0)
	queue_redraw()


func aim_at_world_point(world_pos: Vector2) -> void:
	var origin := get_turret_origin()
	var d := world_pos - origin
	if d.length_squared() < 16.0:
		return
	var deg := rad_to_deg(atan2(-d.y, d.x))
	aim_angle_deg = clampf(deg, 2.0, 178.0)
	power_ratio = clampf(d.length() / 240.0, 0.18, 1.0)
	queue_redraw()


func get_turret_origin() -> Vector2:
	return position + Vector2(0.0, -16.0*hull_scale)


func get_muzzle_position() -> Vector2:
	var rad := deg_to_rad(aim_angle_deg)
	var dir := Vector2(cos(rad), -sin(rad))
	return get_turret_origin() + dir * BARREL_LENGTH * hull_scale


func firing_origin(land:Terrain2D, sim:String) -> Vector2:
	var tip:=get_muzzle_position()
	if land and sim in ShotRules.CONTACT_ROUNDS:
		var wall:=land.barrel_strike(get_turret_origin(),tip)
		if wall!=Vector2.INF: return wall
	return tip


func get_launch_velocity(p_power: float = -1.0, speed_scale: float = 1.0) -> Vector2:
	var pw := power_ratio if p_power < 0.0 else clampf(p_power, 0.1, 1.0)
	var speed := lerpf(MIN_LAUNCH_SPEED, MAX_LAUNCH_SPEED, pw) * speed_scale
	var rad := deg_to_rad(aim_angle_deg)
	return Vector2(cos(rad) * speed, -sin(rad) * speed)


func apply_knockback(impulse: Vector2) -> void:
	if buried:
		return
	_vel += impulse
	_is_falling = true
	queue_redraw()


func settle_on_terrain(delta: float, terrain: Terrain2D) -> bool:
	if track:
		return track.settle(delta)

	if absf(_vel.x) > 4.0:
		var clear := push_horizontal(_vel.x * delta, terrain)
		_vel.x *= pow(0.18, delta) if clear else 0.0
		if absf(_vel.x) <= 4.0:
			_vel.x = 0.0

	var surf_y := terrain.get_surface_y(position.x)
	if position.y < surf_y - 1.0 or _vel.y < -1.0:
		_is_falling = true
		_vel.y += SETTLE_GRAVITY * delta
		position.y = minf(position.y + _vel.y * delta, surf_y)
		if position.y >= surf_y - 0.5 and _vel.y >= 0.0:
			position.y = surf_y
			_vel.y = 0.0
			if absf(_vel.x) <= 4.0:
				_is_falling = false
			_body_tilt = clampf(terrain.get_slope_angle(position.x, 12.0), -0.55, 0.55)
		queue_redraw()
		return _is_falling
	else:
		position.y = surf_y
		_vel.y = 0.0
		_is_falling = absf(_vel.x) > 4.0
		_body_tilt = lerpf(_body_tilt, clampf(terrain.get_slope_angle(position.x, 12.0), -0.55, 0.55), 0.3)
		return _is_falling


func apply_damage(raw_dmg: int, direct_hp:=false) -> int:
	if raw_dmg <= 0 or hp <= 0 or approach_shield:
		return 0
	var dmg := raw_dmg
	if shield > 0 and not direct_hp:
		var absorbed := mini(shield, dmg)
		shield -= absorbed
		dmg -= absorbed
	var actual := mini(exposed_hp(), dmg)
	hp = maxi(0, hp - actual)
	_hit_flash = 1.0
	hp_changed.emit(hp, max_hp)
	queue_redraw()
	if hp <= 0:
		defeated.emit(self)
	return raw_dmg


func heal(amount: int) -> int:
	if amount <= 0 or hp <= 0:
		return 0
	var before := hp
	hp = mini(max_hp, hp + amount)
	var gained := hp - before
	if gained > 0:
		hp_changed.emit(hp, max_hp)
		queue_redraw()
	return gained


func is_alive() -> bool:
	return hp > 0


func get_hit_center() -> Vector2:
	return position + Vector2(0.0, -14.0)


func _draw() -> void:

	if is_alive():
		CosmeticVFX.draw_tank_aura(self, cosmetics, _pulse_time)


	if show_aim_arc and is_alive():
		_draw_aim_arc()


	if role!="drone" and not _is_falling and not buried:

		draw_set_transform(Vector2.ZERO,_body_tilt,Vector2(hull_scale,1.0))
		draw_ellipse_approx(Vector2(0,1.3),23.5,3.3,Color(.013,.028,.054,.55))
		draw_set_transform(Vector2.ZERO)
	if track:
		track.draw_track()
	if role=="turret":
		for side in [-1,1]:
			draw_line(Vector2(0,-11),Vector2(31*side,1),ArtUI.INK,8)
			draw_rect(Rect2(27*side-7,-4,14,5),ArtUI.GOLD)
	elif role=="drone":
		for side in [-1,1]:
			var hub := Vector2(29*side,-20)
			draw_line(Vector2(0,-10),hub,ArtUI.LINE,6)
			var blade := Vector2(15*cos(_pulse_time*37),0)
			draw_line(hub-blade,hub+blade,ArtUI.OCEAN,3.2,true)
			draw_line(hub,hub+Vector2(0,14+sin(_pulse_time*21)*4),Color(ArtUI.OCEAN,.72),3.6,true)
	elif role=="repair":
		draw_line(Vector2(-17,-28),Vector2(-5,-28),Color("#82ffb4"),4)
		draw_line(Vector2(-11,-34),Vector2(-11,-22),Color("#82ffb4"),4)
	elif role=="guard":
		draw_arc(Vector2(0,-14),36,0,TAU,42,Color("#d0a6ff"),3,true)


	var skin:=CosmeticVFX.get_skin_colors(cosmetics,team_color)
	var pivot := ArmorPaint.alignment(pilot_data.get("faction","star"))
	var ratio:=hull_scale*16.0/(pivot.z-pivot.y)
	if ratio!=_hull_ratio:
		_hull_ratio=ratio
		_ink.set_shader_parameter("scale_px",ratio)
	var step:=Vector2(1./52. if is_player else -1./52.,1./29.) if pilot_data.get("body") else Vector2.ZERO
	if step!=_custom_step:
		_custom_step=step
		_ink.set_shader_parameter("custom_outline",step)
	var muzzle_color:=Color.from_string(str(cosmetics.get("muzzle",{}).get("color","#ffcc73")),ArtUI.GOLD)
	if pilot_data.get("body"):
		var rect:=Rect2(-26,-29,52,29)
		var pivot2:=Vector2(0,-16)*hull_scale
		var tip:=get_muzzle_position()-position
		draw_line(pivot2,tip,ArtUI.INK,8.*hull_scale,true)
		draw_line(pivot2,tip,team_color,3.*hull_scale,true)
		draw_set_transform(Vector2.ZERO,_body_tilt,Vector2.ONE*hull_scale)
		if not is_player: rect.size.x*=-1
		draw_texture_rect(pilot_data.body,rect,false)
		draw_set_transform(Vector2.ZERO)
		if _muzzle_flash>0: draw_circle(tip,7,ArtUI.GOLD)
	else:
		ArmorPaint.paint(self,Vector2.ZERO,hull_scale,pilot_data.get("faction","star"),skin,aim_angle_deg,_body_tilt,_wheel_phase,_pulse_time,_muzzle_flash,_hit_flash,not is_player,muzzle_color,_rim,chassis_id,_armor_meshes,cosmetics.get("muzzle",{}).get("style",""))

	if track and track.pulling:
		track.draw_winch()
	if is_charging:
		var p := get_muzzle_position()-position
		var r := 6+3*sin(_pulse_time*14)
		var glow := ArtUI.GOLD if is_player else Color("#ff7059")
		draw_circle(p,r+4,Color(glow,.3))
		draw_circle(p,r*.62,glow)
		draw_arc(p,r+2,_pulse_time*4,_pulse_time*4+4.8,24,glow,1.4,true)


	if buried:
		track.draw_cover()

		var p := Vector2(0,-24)
		draw_circle(p,5.0+2*sin(_pulse_time*9),Color(1.,.38,.1,.42))
		draw_circle(p,2.2,Color("#ffdd99"))
	elif is_burning:
		draw_circle(Vector2(0, -14), 19.0, Color(1.0, 0.45, 0.1, 0.25))
	elif is_wet:
		draw_arc(Vector2(0, -10), 21.0, 0.0, TAU, 20, Color("#38bdf8", 0.65), 1.8)
	if frost_turns > 0:
		draw_arc(Vector2(0, -10), 23.0, 0.0, TAU, 6, Color("#bae6fd", 0.8), 2.0)


	if not is_alive():
		return
	var team := Color("#64e5fd") if is_player else Color("#ff886c")
	var bar_w := 68.0 if is_boss else 52.0
	var bar_y := minf(-56.0,-47.0*hull_scale-9)
	var hp_frac := clampf(float(hp)/maxi(max_hp,1),0.,1.)
	var hp_col := team if hp_frac>.25 else Color("#ff4d4c")
	var left := -bar_w*.5
	draw_rect(Rect2(left-2,bar_y-2,bar_w+4,9),Color("#071524f0"))
	draw_rect(Rect2(left,bar_y,bar_w,5),Color("#3c4457"))
	draw_rect(Rect2(left,bar_y,hp_frac*bar_w,5),hp_col)
	draw_rect(Rect2(left,bar_y,hp_frac*bar_w,1),Color(1,1,1,.62))
	for i in range(1,4):
		draw_rect(Rect2(left+bar_w*i/4,bar_y,1,5),Color(ArtUI.INK,.54))
	if buried:
		var v := Vector2(-24,bar_y-11)
		draw_rect(Rect2(v,Vector2(48,6)),Color("#2c171bf5"))
		draw_rect(Rect2(v+Vector2(1,1),Vector2(46*(1.0-air_clock),4)),Color("#ff835f"))
	if shield>0:
		var charge := maxf(.14,minf(1.,float(shield)/20.))
		draw_rect(Rect2(left-2,bar_y-6,bar_w+4,5),Color("#071524ed"))
		draw_rect(Rect2(left,bar_y-4,bar_w*charge,2),Color("#b5e7ff"))
		var shield_center := Vector2(0,-15*hull_scale)
		for side in [0.,PI]:
			for segment in [-1,0,1]:
				var start:float = side+segment*.40-.16
				draw_arc(shield_center,32*hull_scale,start,start+.32,12,Color("#9decff",.32+.6*_hit_flash),1.3+1.45*_hit_flash,true)


	if is_active_turn and is_alive() and not buried:
		var bob := sin(_pulse_time * 5.5) * 4.0
		var tip := Vector2(0.0, bar_y - 12.0 + bob)
		var tri := PackedVector2Array([
			tip,
			tip + Vector2(-7.0, -9.0),
			tip + Vector2(7.0, -9.0),
		])
		draw_colored_polygon(tri, Color("#ffd383"))
		tri.append(tri[0])
		draw_polyline(tri,ArtUI.INK,1.1,true)


func _draw_aim_arc() -> void:
	var muzzle_local := get_muzzle_position() - position
	var vel := get_launch_velocity()
	var gravity := 420.0
	var wind_mult := 0.85 if passive_id == "control" else 1.0
	var wind_acc := current_wind * 18.0 * wind_mult
	var sim_pos := muzzle_local
	var sim_vel := vel
	var dt := 0.045
	var dots := 11
	for i in range(dots):
		sim_vel.x += wind_acc * dt
		sim_vel.y += gravity * dt
		sim_pos += sim_vel * dt
		var alpha := (1.0 - float(i) / float(dots)) * 0.85
		var rad := lerpf(3.4, 1.5, float(i) / float(dots))
		var col := Color("#fde047", alpha) if is_charging else Color("#e2e8f0", alpha * 0.85)
		draw_circle(sim_pos,rad+1.,Color(ArtUI.INK,alpha*.84),true,-1,true)
		draw_circle(sim_pos, rad, col,true,-1,true)


func draw_ellipse_approx(center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var segs := 16
	for i in range(segs):
		var a := float(i) / float(segs) * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
