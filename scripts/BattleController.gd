class_name BattleController
extends Node2D


signal battle_finished(result: Dictionary)

enum BattleState { PLAYER_TURN, PROJECTILE_FLIGHT, SETTLING, GAME_OVER }
const CORE_SHELL_IDS := ["pop", "star", "bunker", "gum"]
const GROVE_KINDS := ["ember","comet","inferno","geyser","foam","foamstack","sandstar","frost"]

@onready var camera: Camera2D = $Camera2D
@onready var terrain: Terrain2D = $Terrain2D
@onready var units_layer: Node2D = $Units
@onready var projectiles_layer: Node2D = $Projectiles
@onready var vfx_layer: Node2D = $VFX
@onready var hud_layer: CanvasLayer = $HUD

var state := BattleState.PLAYER_TURN
var round_number := 1
var wind := 0.0
var elapsed := 0.0
var winner_text := ""
var current_map_id := "workshop"
var current_seed := 1337
var local := false
var p1_turn := true
var paused := false
var wave := 0
var mode := "quick"
var stage: Dictionary = {}
var mods: Dictionary = {}
var stars: Dictionary = {}
var player_tank: TankUnit
var enemy_tank: TankUnit
var tanks: Array[TankUnit] = []
var active_projectiles: Array[Projectile] = []
var player_shell_slots: Array[String] = []
var enemy_shell_slots: Array[String] = []
var selected_shell_index := 0
var player_ammo: Dictionary = {}
var enemy_ammo: Dictionary = {}
var skills: Array[String] = []
var keys: Dictionary = {}
var chassis := ""
var gun := Arsenal.new()
var second_gun := Arsenal.new()
var reload_time:float:
	get: return gun.gate
	set(value): gun.gate = value
var modules:Array = []
var frame:Dictionary
var controls:AbilityRack
var front:Frontier
var guide:ShotGuide
var weather:FieldWeather
var _drive_velocity := 0.0
var scrap := 0
var reset_on_move := false
var _climb_timer := 0.0
var _jam_side:=0
var _jam_at:=Vector2.ZERO
var _jam_time:=0.
var _breach_side:=0
var breaches:=0
var _rescue_primed:=false


enum PendingTrigger { NONE, CHARGE, CLEAR }
var _pending_trigger:=PendingTrigger.NONE
var _touch_move := 0.0
var _aim_time:=0.0
var _power_time:=0.0
var _last_position := Vector2.ZERO
var _enemy_motion := Vector2.ZERO
var energy := 0.0
var cooldowns: Dictionary = {}
var effects: Dictionary = {}
var mines: Array[Vector2] = []
var brains: Dictionary = {}
var held: Dictionary = {}
const POWER_FLOOR := 0.06
const POWER_RATE := 0.73
const SWEEP_TIME := (1.0 - POWER_FLOOR) / POWER_RATE
const PEAK_WINDOW := 0.12
var last_power:=-1.0
var _is_charging := false
var _charge_clock := 0.0
var _settle_timer := 0.0
var _rng := RandomNumberGenerator.new()
var _external_config: Dictionary = {}
var community:Dictionary={}
var _wind_timer := 0.0
var _wind_target := 0.0
var _hazard_timer := 0.0
var _story_midpoint := false
var _retired := false
var _burst_armed := false
var _extra_boost := false
var _salvo := 0
var _last_boom := -1.0
var _damage_ledger: Dictionary = {}
var _last_slot := [0,0]
var _deck: BattleDeck
var expedition: ExpeditionCombat
var field_test: SoilRange
var moving := false
var _bg: Texture2D
var _behind_bg: Texture2D
var _view_delta:=0.0
var _distance := ShaderMaterial.new()
var _shades := GradientTexture2D.new()

func _set_backdrop(rich:bool) -> void:
	material = _distance if rich else null


	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not rich and _shades.width!=128:
		_shades.width=128
		_shades.height=96
		_shades.fill=GradientTexture2D.FILL_RADIAL
		_shades.fill_from=Vector2(.5,.5)
		_shades.fill_to=Vector2(1.,.5)
		var fade:=Gradient.new()
		fade.offsets=PackedFloat32Array([0.,.38,.72,1.])
		fade.colors=PackedColorArray([Color(.042,.092,.166,.63),Color(.06,.12,.205,.50),Color(.096,.16,.24,.18),Color(.06,.12,.24,0.)])
		_shades.gradient=fade
	queue_redraw()

func _reg() -> GameDataRegistry:
	return get_node("/root/DataRegistry") as GameDataRegistry

func configure_battle(cfg: Dictionary) -> void:
	_external_config = cfg.duplicate(true)
	if is_node_ready():
		_apply_external_config()

func _ready() -> void:

	units_layer.draw.connect(_draw_pickups)
	_apply_external_config()

func _draw_pickups()->void:
	if wave and front: front.draw_crates(units_layer)

func _apply_external_config() -> void:
	var c := _external_config
	start_new_battle(int(c.get("seed",-1)),str(c.get("map_id","workshop")),
		str(c.get("player_pilot_id","kugong")),str(c.get("enemy_pilot_id","algebra")),c.get("cosmetics",{}))

func start_new_battle(terrain_seed: int = -1, map_id: String = "", player_pilot_id: String = "kugong",
		enemy_pilot_id: String = "algebra", player_cosmetic_ids: Dictionary = {}) -> void:
	for layer in [units_layer, projectiles_layer, vfx_layer, hud_layer]:
		layer.process_mode = Node.PROCESS_MODE_INHERIT
		for child in layer.get_children():
			layer.remove_child(child)
			child.queue_free()
	terrain.process_mode = Node.PROCESS_MODE_INHERIT
	field_test = null
	_last_boom=-1.0
	active_projectiles.clear()
	tanks.clear()
	brains.clear()
	held.clear()
	_pending_trigger=PendingTrigger.NONE
	mines.clear()
	cooldowns.clear()
	effects.clear()
	_damage_ledger.clear()
	var cfg := _external_config
	community=cfg.get("community",{})
	_drive_velocity = 0.0
	_climb_timer = 0.0
	_jam_time=0.
	_breach_side=0
	_jam_side=0
	_view_delta=0.
	breaches=0
	_rescue_primed=false
	_touch_move = 0.0
	scrap = 0
	_salvo = 0
	last_power=-1.
	moving = false
	mode = cfg.get("mode","quick")
	local = mode == "local"
	p1_turn = true
	paused = false
	_retired = false
	_burst_armed = false
	_extra_boost = false
	_is_charging = false
	_last_slot = [0,0]
	round_number = 1
	elapsed = 0.0
	reload_time = 0.0
	energy = 0.0
	_wind_timer = 8.0
	_hazard_timer = 1.0
	state = BattleState.PLAYER_TURN
	winner_text = ""
	wave = maxi(1,int(cfg.get("wave",1))) if mode == "endless" else 0
	stage = _reg().get_campaign_stage(cfg.get("stage_id","")) if mode == "campaign" else {}
	_story_midpoint = false
	_last_boom=-10.
	_aim_time=0.
	_power_time=0.
	if mode=="story":
		stage = _reg().stories.get(cfg.get("stage_id",player_pilot_id),{})
		if not stage.is_empty():
			stage = stage.duplicate(true)
			stage.enemy_shell_ids = _reg().get_pilot(stage.foe).get("shell_ids",["pop"])

	mods = cfg.get("endless_mods",{}) if wave > 0 else {}
	keys = SortieLoadout.default_keys()
	keys.merge(cfg.get("keys",{}),true)
	skills.assign(SortieLoadout.normalize_skills(cfg.get("skills",SortieLoadout.default_skills())))
	modules = [] if local else cfg.get("modules",[])
	reset_on_move = bool(cfg.get("cancel_on_move",false))
	current_seed = terrain_seed if terrain_seed >= 0 else int(Time.get_ticks_usec() % 1000000)
	_rng.seed = current_seed * 97 + 13
	if not map_id.is_empty():
		current_map_id = map_id
	var scenery:Array=community.get("scenery",[])
	_bg=scenery.back() if scenery else ArtUI.landscape(current_map_id)
	_behind_bg=scenery.front() if scenery.size()>1 else null
	_distance.shader = preload("res://assets/art/terrain/distance.gdshader")

	var preferences:=SortieLoadout.read_preferences()
	terrain.set_detail(BattleDeck.use_rich(preferences))
	var count:int=community.enemies.size() if community else (EndlessRules.enemy_count(wave) if wave>0 else 1)
	var use_soil:=bool(cfg.get("live_soil",SortieLoadout.dynamic_terrain(preferences)))
	terrain.generate_hills(current_seed, current_map_id, 1280 + 740 * (count - 1),use_soil,community.get("surface",[]))
	var gear := CosmeticVFX.resolve_loadout(_reg(),player_cosmetic_ids) if not local else {}
	player_tank = _spawn_tank(player_pilot_id, true, 220.0, gear)
	stars = {} if community or local or mode=="range" else get_node("/root/ProfileStore").constellation_bonus(player_tank.pilot_data.id)
	chassis = _apply_frame(player_tank, cfg.get("chassis",""),int(stars.get("rank",0)))
	frame = Arsenal.frame(chassis)
	if not local:
		var old_max := maxi(1,int(mods.get("max_hp",player_tank.max_hp)))
		var ratio := clampf(float(mods.get("hp",old_max))/old_max,0.0,1.0)
		player_tank.hp = maxi(1,floori(player_tank.max_hp*ratio+0.00001))
		player_tank.shield += int(mods.get("shield",0)) + int(stars.get("shield",0))
		player_tank.dmg_bonus_pct += float(mods.get("dmg_bonus",0.0))
		if "capacitor" in modules:
			energy = 45
	for i in count:
		var eid := enemy_pilot_id
		if i > 0:
			eid = str(_reg().pilots[_rng.randi_range(0,_reg().pilots.size()-1)].id)
		var enemy := _spawn_tank(eid,false, (920.0 if wave else 1055.0) + i*740.0,{})
		if not local:
			enemy.is_boss = wave > 0 and EndlessRules.has_boss(wave) and i == count-1
			enemy.max_hp = roundi(float(mods.get("enemy_hp",stage.get("rival_hp",enemy.max_hp))) * (1.75 if enemy.is_boss else 1.0))
			enemy.hp = enemy.max_hp
			enemy.scale = Vector2.ONE * (1.45 if enemy.is_boss else 1.0)
			enemy.drive_scale = 0.55 if enemy.is_boss else 0.78
			brains[enemy] = {"wait":float(stage.get("opening_s",2.7))+i*0.36, "lock":0.0, "walk":0.0, "dir":0.0,"fire_count":0,"stuck":0.0,"target":Vector2.ZERO}
			if stage.get("slalom",false):
				enemy.drive_scale=.94
				brains[enemy].dir=-1.
				brains[enemy].walk=1.65
	enemy_tank = tanks[1]
	if local:
		_apply_frame(enemy_tank,cfg.get("enemy_chassis",""),0)
	front = Frontier.new()
	front.setup(self)
	expedition=ExpeditionCombat.new()
	expedition.setup(self)
	if use_soil:
		terrain.enable_soil(tanks,cfg.get("winch",true),cfg.get("bury",true))
	controls = AbilityRack.new()
	controls.setup(self)
	guide = ShotGuide.new()
	vfx_layer.add_child(guide)
	guide.battle = self
	_last_position = enemy_tank.position
	_enemy_motion = Vector2.ZERO
	player_shell_slots = _kit(player_tank,cfg.get("loadout",[]))
	enemy_shell_slots = _kit(enemy_tank,cfg.get("enemy_loadout",[]))
	gun.configure(player_shell_slots,player_tank.pilot_data,mods,int(stars.get("rank",0)),local)
	second_gun.configure(enemy_shell_slots,enemy_tank.pilot_data,{},0,true)
	player_ammo = gun.inventory
	enemy_ammo = second_gun.inventory
	_roll_wind()
	if not stage.is_empty():
		wind = float(stage.get("wind",0.0))*8.0
	_wind_target = wind
	if not weather:
		weather = FieldWeather.new()
		terrain.add_child(weather)
	weather.setup(self)
	camera.position = Vector2.ZERO
	_deck = BattleDeck.new()
	hud_layer.add_child(_deck)
	_deck.build(self,preferences)
	camera.position.y=deck_clearance(0.)
	if mode=="range":
		field_test = SoilRange.new()
		_deck.add_child(field_test)
		_deck.move_child(field_test,_deck.pause_panel.get_index())
		_deck._top.hide()
		field_test.build(self)
	_begin_turn()
	if mode=="campaign" and stage.has("intro"):
		_deck.notify(stage.intro,false,2.65)
	queue_redraw()

func _apply_frame(tank:TankUnit, requested:String, rank:int) -> String:
	var id := SortieLoadout.chassis(tank.pilot_data)
	if requested in SortieLoadout.CHASSIS_NAMES and (community or local or rank>=1):
		id = requested
	var spec := Arsenal.frame(id)
	tank.chassis_id = id
	tank.drive_scale = float(spec.speed)*float(mods.get("drive_mult",1.0))
	tank.max_hp = Arsenal.max_hp(id,mods)
	tank.hp = tank.max_hp
	tank.hull_scale = float(spec.scale)
	tank.max_fuel = 120.0*float(spec.speed)
	tank.fuel = tank.max_fuel
	return id

func _spawn_tank(id: String, ally: bool, x: float, gear: Dictionary) -> TankUnit:
	var data := _reg().get_pilot(id)
	if community:
		data=community.pilot if ally else community.enemies[tanks.size()-1].pilot
	if data.is_empty():
		data = _reg().pilots[0 if ally else 1]
	var tank := TankUnit.new()
	units_layer.add_child(tank)
	tank.setup(data,ally,x,terrain,gear)
	if local:
		tank.max_hp = 100
		tank.hp = 100
		tank.shield = 0
		tank.dmg_bonus_pct = 0
		tank.max_fuel = 120.0
		tank.passive_id = ""
	tank.defeated.connect(_on_tank_defeated)
	tanks.append(tank)
	return tank

func _kit(tank: TankUnit, requested: Array) -> Array[String]:
	var slots: Array[String] = []
	for sid in requested.slice(0,9):
		var id := str(sid)
		if id.begins_with("ex_") and id != ArtUI.exclusive_id(tank.pilot_data):
			id = ""
		if id.begins_with("sig_") and id != "sig_" + str(tank.pilot_data.id):
			id = ""
		slots.append(id if not _lookup_shell_or_weapon(id).is_empty() else "")
	if not slots.any(func(s): return not s.is_empty()):
		slots.clear()
		for s in tank.pilot_data.get("shell_ids",[]) + CORE_SHELL_IDS:
			if not slots.has(s) and slots.size() < 4:
				slots.append(s)
		if not tank.exclusive_weapon.is_empty() and bool(_external_config.get("exclusive_active",true)):
			slots.append(str(tank.exclusive_weapon.id))
	return slots

func _lookup_shell_or_weapon(item_id:String) -> Dictionary:
	if community and community.rounds.has(item_id): return community.rounds[item_id]
	return ShotRules.resolve(_reg(),item_id)

func magazine() -> Arsenal:
	return gun if p1_turn else second_gun

func shot_interval(id:String) -> float:
	if magazine().reserve:
		return float(Arsenal.rules().emergency_cd)
	return float(magazine().specs.get(id,{}).get("fire_cd",SortieLoadout.cooldown(id)))*float(mods.get("reload_mult",1))*float(stars.get("reload_mult",1))

func _roll_wind() -> void:
	wind = snappedf(_rng.randf_range(-4.2,4.2),0.1)
	for tank in tanks:
		tank.current_wind = wind

func active() -> TankUnit:
	return player_tank if p1_turn else enemy_tank

func slots_now() -> Array[String]:
	return player_shell_slots if p1_turn else enemy_shell_slots

func ammo_now() -> Dictionary:
	return player_ammo if p1_turn else enemy_ammo

func current_shell() -> String:
	return "pop" if magazine().reserve else slots_now()[selected_shell_index]

func _select_available() -> void:
	var slots := slots_now()
	var pool := ammo_now()
	magazine().reserve = false
	for i in slots.size():
		var idx := (selected_shell_index + i) % slots.size()
		if slots[idx] != "" and int(pool.get(slots[idx],0)) != 0:
			selected_shell_index = idx
			return

	magazine().reserve = true
	_deck.notify("弹仓暂空   /   切换应急副炮")

func _begin_turn() -> void:
	state = BattleState.PLAYER_TURN
	_drive_velocity = 0.0
	_touch_move = 0.0
	held.clear()
	_deck.pointers.clear()
	if local and (round_number>1 or not p1_turn):
		_check_hazard(active(),true)
		if active().buried and active().is_alive():
			_choke(active())
		if state==BattleState.GAME_OVER:
			return
	if local and round_number > 1:
		magazine().tick(5.0)
	for t in tanks:
		t.is_active_turn = t == active()
		t.queue_redraw()
	active().reset_turn_resources()
	selected_shell_index = _last_slot[0 if p1_turn else 1]
	_select_available()
	_deck.refresh_slots()
	if local:
		_deck.notify("轮到 P%d 调整角度和力度" % (1 if p1_turn else 2))
	_deck.sync()

func select_shell(index: int) -> void:
	if state != BattleState.PLAYER_TURN or _is_charging or index < 0 or index >= slots_now().size():
		return
	var sid := slots_now()[index]
	if sid == "" or int(ammo_now().get(sid,0)) == 0:
		return
	selected_shell_index = index
	magazine().reserve = false
	_deck.refresh_slots()

func _input(event: InputEvent) -> void:
	if _retired or not is_instance_valid(_deck):
		return
	if event is InputEventKey and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if event.pressed:
				if state == BattleState.GAME_OVER:
					_emit_return_to_shell()
				else:
					_deck.back()
			get_viewport().set_input_as_handled()
			return
		if state == BattleState.GAME_OVER:
			if event.pressed and event.keycode == KEY_ENTER:
				_emit_return_to_shell()
				get_viewport().set_input_as_handled()
			return
		if paused:
			return
		for action in keys:
			if int(keys[action]) == event.keycode:
				if field_test and action in ["left","right"] and event.pressed:
					field_test.interrupt()
				command(action,event.pressed)
				get_viewport().set_input_as_handled()
				return
	if paused or state == BattleState.GAME_OVER:
		return
	if event is InputEventScreenTouch:
		if _deck.touch(event.index,event.position,event.pressed,event.canceled):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if _deck.drag(event.index,event.position):
			get_viewport().set_input_as_handled()

func command(action: String, pressed: bool) -> void:
	if paused or state != BattleState.PLAYER_TURN:
		return
	if not pressed:
		held.erase(action)
		if action in ["left","right","cancel"]: _breach_side=0
		if action=="fire": _pending_trigger=PendingTrigger.NONE
		if action == "fire" and _is_charging:
			_is_charging = false
			fire_shell(active(),current_shell())
		return
	if held.has(action):
		return
	held[action] = true
	if action in ["left","right","fire"]: _breach_side=0
	if action in ["prev","next"]:
		var step := 1 if action=="next" else -1
		for i in range(1,slots_now().size()+1):
			var index := posmod(selected_shell_index+step*i,slots_now().size())
			if int(ammo_now().get(slots_now()[index],0)) != 0:
				select_shell(index)
				break
	elif action in ["left","right"] and reset_on_move and (_is_charging or _pending_trigger==PendingTrigger.CHARGE):
		cancel_charge()
	elif action.begins_with("ammo"):
		select_shell(int(action.substr(4))-1)
	elif action.begins_with("skill") and not local:
		use_skill(int(action.substr(5))-1)
	elif action == "flip":
		active().aim_angle_deg = 180.0-active().aim_angle_deg
	elif action in ["up","down"]:


		_aim_time=0.
		if not held.has("down" if action=="up" else "up"):
			_elevate(active(),.25 if action=="up" else -.25)
	elif local and action in ["power_up","power_down"]:
		_power_time=0.
		if not held.has("power_down" if action=="power_up" else "power_up"):
			active().power_ratio=clampf(active().power_ratio+(.005 if action=="power_up" else -.005),POWER_FLOOR,1.)
	elif action == "cancel":
		if can_breach():
			breach()
		else:
			cancel_charge()
	elif action == "fire":
		if active().buried:
			if escape_delay()>0: _pending_trigger=PendingTrigger.CLEAR
			else: _break_cover(active())
		elif local:
			fire_shell(active(),current_shell())
		elif reload_time <= 0.0:
			_begin_charge()
		else:
			_pending_trigger=PendingTrigger.CHARGE

func waiting_fire()->bool:
	return _pending_trigger!=PendingTrigger.NONE

func _begin_charge()->void:
	_is_charging = true
	player_tank.is_charging = true
	_charge_clock = 0.0
	player_tank.power_ratio = POWER_FLOOR

func _held_trigger()->void:
	if not waiting_fire(): return
	var rescue:=_pending_trigger==PendingTrigger.CLEAR
	if not held.has("fire") or rescue!=player_tank.buried or state!=BattleState.PLAYER_TURN:
		_pending_trigger=PendingTrigger.NONE
		return
	if (escape_delay() if rescue else reload_time)>0.: return
	_pending_trigger=PendingTrigger.NONE
	if rescue: _break_cover(player_tank)
	else: _begin_charge()


func needs_fire_release()->bool:
	return not local and held.has("fire") and not _is_charging and not waiting_fire() and state==BattleState.PLAYER_TURN

func strength_text()->String:
	if needs_fire_release(): return "松开后再按"
	if waiting_fire(): return "等待爆破" if _pending_trigger==PendingTrigger.CLEAR else "冷却后蓄力"
	if local: return "力度    %.1f %%"%(active().power_ratio*100)
	if _is_charging: return "%s    %d %%"%[charge_label(),roundi(player_tank.power_ratio*100)]
	return "上次发射    %d %%"%roundi(last_power*100) if last_power>=0 else "尚未蓄力"

func charge_label() -> String:
	if _charge_clock < SWEEP_TIME:
		return "蓄力 ↑"
	if _charge_clock < SWEEP_TIME + PEAK_WINDOW:
		return "满蓄"
	return "回落 ↓"

func _advance_charge(dt:float) -> void:

	_charge_clock = fmod(_charge_clock+dt, 2.0*SWEEP_TIME + PEAK_WINDOW)
	var ramp := minf(_charge_clock, 2.0*SWEEP_TIME + PEAK_WINDOW - _charge_clock)
	player_tank.power_ratio = minf(1.0, POWER_FLOOR + ramp*POWER_RATE)


func cancel_charge() -> void:
	_breach_side=0
	_pending_trigger=PendingTrigger.NONE
	if not _is_charging:
		return
	_is_charging = false
	player_tank.is_charging = false
	if not paused and mods.get("surge",false) and not has_effect("surge_lock"):
		effects.overrun = maxf(2.0,effects.get("overrun",0))
		effects.surge_lock = 6.0
	_deck.notify("已取消蓄力  ·  弹药保留")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and is_instance_valid(_deck) and not paused and state != BattleState.GAME_OVER:
		toggle_pause()

func toggle_pause() -> void:
	if state == BattleState.GAME_OVER:
		return
	paused = not paused
	cancel_charge()
	held.clear()
	_touch_move = 0
	_deck.reset_touch()
	for layer in [terrain,units_layer,projectiles_layer,vfx_layer]:
		layer.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	if paused:
		_deck.show_framerate()
	_deck.pause_panel.visible = paused

func _drive_side()->int:
	return int(signf(_touch_move)) if absf(_touch_move)>.03 else int(held.has("right"))-int(held.has("left"))

func can_breach()->bool:
	return _jam_side!=0 and _jam_time>=.6 and _drive_side()==_jam_side and not local and not _is_charging and not waiting_fire() and not player_tank.buried and not paused and state==BattleState.PLAYER_TURN

func _check_jam(t:TankUnit,throttle:float,dt:float)->void:
	var side:=signi(roundi(throttle*2.))
	if local or not terrain.soil or not side or t.buried or t.at_world_edge(side,terrain) or t.track.pulling:
		_jam_side=0
		_jam_time=0.
		return
	if _jam_side!=side or _jam_at.distance_to(t.position)>3.:
		_jam_at=t.position
		_jam_side=side
		_jam_time=0.


	var same_lip:=_jam_time>0. and t.track._powered and t.track._overhang==-side and roundi(_jam_at.x)==roundi(t.position.x)
	if not t.track.grounded or (not t.track._locked and not same_lip):
		_jam_time=0.
		return
	if not _blocking_bank(t,side):
		_jam_time=0.
		return
	if _jam_time==0.: _jam_at=t.position
	var ready:=_jam_time>=.6
	_jam_time+=dt
	if not ready and _jam_time>=.6:
		_deck.notify("保持推杆方向，点击破障" if _deck._touch else "按住方向键，再按 %s 破障"%_deck._key("cancel"),true)

func _blocking_bank(t:TankUnit,side:int)->bool:
	var nose:=roundi(t.position.x)+side*(t.track.half+1)
	var h:=floori(t.track.base_at(nose))
	var opening:=terrain.soil.corridor(nose,h-t.track.height/2)
	return opening.y<=h-2 or opening.x>=h-t.track.height-1

func waiting_breach()->bool:
	return _breach_side!=0 and _breach_side==_jam_side and held.has("cancel") and can_breach()

func release_breach()->void:
	_breach_side=0

func _held_breach()->void:
	if not _breach_side: return


	if not waiting_breach():
		_breach_side=0
	elif gun.gate<=0:
		_breach_side=0
		breach()

func breach()->void:
	if not can_breach(): return
	var t:=player_tank
	if not _blocking_bank(t,_jam_side):
		_jam_time=0.
		return
	if gun.gate>0:
		if held.has("cancel"):
			_breach_side=_jam_side
			_deck.notify("保持方向和破障    /    松手取消等待")
		return
	_breach_side=0
	var spot:=t.position+Vector2(t.track.half*_jam_side,-t.track.height)
	if terrain.breach(t,_jam_side)<=0:
		_deck.notify("前方没有可炸开的土层    /    试试反向或助推")
		return
	breaches+=1
	_rescue_primed=true
	_jam_time=0.
	gun.gate=float(Arsenal.rules().emergency_cd)
	gun.gate_max=gun.gate
	weather.scatter(spot,34)
	_explode(spot,38,ArtUI.GOLD,{},"破障")
	_play_sfx("explosion")
	_deck.react(t,"fire")

func _elevate(t:TankUnit,delta:float)->void:
	var angle:=t.aim_angle_deg
	var elev:=clampf(minf(angle,180.-angle)+delta,2.,89.8)
	t.aim_angle_deg=elev if angle<=90. else 180.-elev


static func _dial(seconds:float)->float:
	var x:=maxf(0.,seconds-.065)
	var rise:=clampf(x-.08,0.,.18)
	return 13.*x+54.*(rise*rise/.36+maxf(0.,x-.26))

static func _duel_dial(seconds:float,notch:float)->float:


	return maxf(0.,seconds*52.*minf(seconds*15.,1.)-notch)

func _tick_drive(dt: float) -> void:
	var t := active()
	var sign_x := float(int(held.has("right"))-int(held.has("left")))
	if not is_zero_approx(_touch_move):
		sign_x = _touch_move
	var aim := float(int(held.has("up"))-int(held.has("down")))
	if aim:
		var travel:=_duel_dial(_aim_time+dt,.25)-_duel_dial(_aim_time,.25) if local else _dial(_aim_time+dt)-_dial(_aim_time)
		_elevate(t,aim*travel)
		_aim_time+=dt
	else:
		_aim_time=0.
	if not local:
		t.fuel = t.max_fuel
	if _is_charging:
		_advance_charge(dt)
	elif local:
		var direction:=int(held.has("power_up"))-int(held.has("power_down"))
		if direction:
			t.power_ratio=clampf(t.power_ratio+direction*.01*(_duel_dial(_power_time+dt,.5)-_duel_dial(_power_time,.5)),POWER_FLOOR,1.)
			_power_time+=dt
		else:
			_power_time=0.
	var f := Arsenal.frame(t.chassis_id)
	var stop := t.buried or _is_charging or has_effect("anchor")
	var throttle := 0.0 if stop else sign_x
	var speed := TankUnit.BASE_MOVE_SPEED * (1.75 if has_effect("overrun") else 1.0)


	if wave and not has_effect("overrun") and enemy_tank.is_alive() and not front.target_in_view():
		var ahead:=(enemy_tank.position.x-t.position.x)*throttle
		if ahead>915. and alive_enemies()<tanks.size()-1:
			speed*=1.5
	var accel := float(f.brake) if is_zero_approx(throttle) else float(f.acceleration)
	_drive_velocity = move_toward(_drive_velocity,throttle*speed,accel*dt)
	if stop:
		_drive_velocity = 0.0
	if _drive(t,_drive_velocity/TankUnit.BASE_MOVE_SPEED,dt):
		moving = true
		_climb_timer = 0.0
	else:
		moving = false
		if not terrain.soil or is_zero_approx(throttle):
			_drive_velocity = 0
		if not terrain.soil and absf(throttle)>0.1 and not local and not t.at_world_edge(throttle,terrain):
			_climb_timer += dt
			if _climb_timer >= 1.2:

				t.apply_knockback(Vector2(signf(throttle)*56,-278))
				_climb_timer = 0.0
		else:
			_climb_timer = 0.0

	_check_jam(t,throttle,dt)

func _drive(t: TankUnit, direction: float, dt: float) -> bool:
	if t.buried or is_zero_approx(direction):
		return false
	for other in tanks:
		if other == t or not other.is_alive() or other.role=="drone":
			continue
		var gap := other.position-t.position
		if absf(gap.x)<(58.0 if other.is_boss else 44.0) and gap.x*direction>=0 and absf(gap.y)<39.0:
			if t.track: t.track._locked=false
			if t==player_tank:
				_jam_time=0.
				_breach_side=0
			front.ram(t,other,direction*TankUnit.BASE_MOVE_SPEED*t.drive_scale)
			if not local and t == player_tank and t.chassis_id=="heavy" and other.role=="tank":
				other.apply_knockback(Vector2(signf(direction)*9,-3))
			return false
	return t.move_horizontal(direction,dt,terrain)

func _physics_process(dt: float) -> void:
	if paused or state == BattleState.GAME_OVER or _retired:
		return
	elapsed += dt
	if not local:
		for t in tanks: t.advance_status(dt)
	if terrain.soil:
		for t in tanks:
			if t.track:
				t.track.begin_tick()
	if field_test:
		if absf(_touch_move)>.03:
			field_test.interrupt()
		field_test.tick(dt)
	_cleanup_dead_projectiles()
	if state == BattleState.PLAYER_TURN:
		_tick_drive(dt)
	elif state == BattleState.PROJECTILE_FLIGHT and active_projectiles.is_empty():
		_settle_timer = 0.45
		state = BattleState.SETTLING
	elif state == BattleState.SETTLING:
		_settle_timer -= dt


		if _settle_timer <= 0 and (_settle_timer <= -1.2 or not terrain.soil or not terrain.soil.overhead_sand()):
			if not p1_turn:
				round_number += 1
				_roll_wind()
			p1_turn = not p1_turn
			_begin_turn()
	if not local:
		_tick_realtime(dt)
	terrain.breeze = wind
	if terrain.soil and (not local or state!=BattleState.PLAYER_TURN):
		if field_test and field_test.which==SoilRange.STORM:
			field_test.material_step(dt)
		else:
			terrain.tick_materials(dt)
	for tank in tanks:
		if tank.is_alive() and tank.role!="drone":
			if terrain.soil:
				_tick_cover(tank,dt)
				if state==BattleState.GAME_OVER:
					return
			tank.settle_on_terrain(dt,terrain)
			_refresh_hazard(tank)
	front.update(dt)
	if wave:
		expedition.update()
		if state==BattleState.GAME_OVER:
			return
	var sample := (enemy_tank.position-_last_position)/maxf(0.0001,dt)
	_enemy_motion = _enemy_motion.lerp(sample.limit_length(155),0.22)
	_last_position = enemy_tank.position
	if not terrain.soil and (not local or state!=BattleState.PLAYER_TURN):
		if field_test and field_test.which==SoilRange.STORM:
			field_test.material_step(dt)
		else:
			terrain.tick_materials(dt)
	_hazard_timer -= dt
	if _hazard_timer <= 0:
		_hazard_timer = 1.0
		for tank in tanks:
			if not tank.is_alive():
				continue
			_check_hazard(tank,not local)
			if state==BattleState.GAME_OVER:
				return
	if not _story_midpoint and (mode=="story" or mode=="campaign") and enemy_tank.hp*2<=enemy_tank.max_hp:
		_story_midpoint = true
		if not str(stage.get("midpoint","")).is_empty():
			_deck.notify(stage.midpoint,false,2.65)
	var offset := 380.0 if player_tank.aim_angle_deg <= 90 else 900.0
	var goal_x := clampf(player_tank.position.x-offset,0,terrain.world_width-1280)
	var goal_y := deck_clearance(goal_x)
	camera.position = camera.position.lerp(Vector2(goal_x,goal_y),1.0-exp(-dt*9.0))
	weather.tick(dt)


	_view_delta+=dt
	if not is_physics_processing() or not Engine.is_in_physics_frame():

		_refresh_view()

func _process(_dt:float)->void:
	if _view_delta>0.:
		_refresh_view()

func _refresh_view()->void:
	var step:=_view_delta
	_view_delta=0.
	if paused or _retired or state==BattleState.GAME_OVER: return
	guide.refresh(step)
	if wave: units_layer.queue_redraw()
	_deck.sync()
	queue_redraw()


func deck_clearance(left:float)->float:
	var depth:=player_tank.position.y
	for unit in tanks:
		if unit.is_alive() and unit.position.x>=left-12. and unit.position.x<=left+1292.:
			depth=maxf(depth,unit.position.y)
	if wave:
		for point in expedition.cache_points:
			if point.x>=left-10. and point.x<=left+1290.:
				depth=maxf(depth,point.y+16.)
	if field_test and field_test.which==SoilRange.ARCH:
		depth=maxf(depth,field_test.island+117.)
	var bottom:=489. if _deck and _deck._touch else 514.
	return maxf(0.,minf(depth-bottom,player_tank.position.y-172.))

func _refresh_hazard(t:TankUnit) -> void:
	if t.is_wet or t.is_burning or terrain.flow.dirty or t._is_falling or t==active() and moving:
		var wet := terrain.check_tank_hazards(t.position)
		if t.is_wet!=wet.in_water or t.is_burning!=wet.in_fire:
			t.is_wet=wet.in_water
			t.is_burning=wet.in_fire
			t.queue_redraw()

func _tick_cover(t:TankUnit,dt:float) -> void:
	var covered:=terrain.soil.check_cover(t)
	if t==active() and waiting_fire() and covered!=(_pending_trigger==PendingTrigger.CLEAR):
		_pending_trigger=PendingTrigger.NONE
	if not covered: return
	if t==active():
		_is_charging = false
		t.is_charging = false
		_drive_velocity = 0
	if local:
		return
	t.air_clock+=dt
	if t.air_clock>=1.0-.000001:
		t.air_clock-=1.
		_choke(t)

func _choke(t:TankUnit) -> void:
	var loss := mini(t.hp,maxi(1,ceili(t.max_hp*.05)))
	t.air_damage+=loss
	_deck.react(t,"hit")
	if t.is_player and wave: expedition.fatal_source="进气口被埋，缺氧损毁"
	t.apply_damage(loss,true)
	if t.is_alive():
		t.air_flash=.55

func escape_delay()->float:


	if _rescue_primed or local: return 0.
	return magazine().gate

func _break_cover(t:TankUnit) -> void:


	if not t.buried or not t.is_alive() or paused or state==BattleState.GAME_OVER:
		return
	if local and (t!=active() or state!=BattleState.PLAYER_TURN):
		return
	if t==active():
		var mag := magazine()
		if escape_delay()>0:
			return
		if not local:
			_rescue_primed=false
			mag.gate = float(Arsenal.rules().emergency_cd)
			mag.gate_max = mag.gate
		_is_charging = false
		_drive_velocity=0
	var side:=0
	if t==active():
		side=_drive_side()
	if local:
		state=BattleState.PROJECTILE_FLIGHT
		held.clear()
		moving=false
	var xx := roundi(t.position.x)
	var p := Vector2(xx,t.track.roof_at(xx)-4)
	t.clear_shots+=1
	t.trigger_muzzle_flash()
	_deck.react(t,"fire")
	_play_sfx("shot")
	var radius := float(t.track.half+3)
	terrain.carve_crater(p,radius,false,true)
	terrain.carve_exit(t,side)
	terrain.soil.check_cover(t)
	weather.scatter(p,radius)
	_explode(p,radius,ArtUI.GOLD,t.cosmetics,"")
	_play_sfx("explosion")
	_deck.refresh_slots()

func _check_hazard(tank:TankUnit,apply:bool) -> void:
	var hazard := terrain.check_tank_hazards(tank.position)
	tank.is_wet = hazard.in_water
	tank.is_burning = hazard.in_fire
	tank.queue_redraw()
	if not apply or (wave and not tank.is_player and not front.can_engage(tank)):
		return
	var opponent := enemy_tank if tank.is_player else player_tank
	var damage := 0
	if hazard.in_fire:
		damage += 4 if opponent.passive_id=="grove" else 2
	if hazard.deep_water:
		damage += 3 if opponent.passive_id=="splash" else 1
	if damage==0:
		return
	if not local and tank.is_player:
		damage = controls.mitigate(damage,false)
	if damage>0:
		_deck.react(tank,"hit")
		if tank.is_player and wave: expedition.fatal_source="深水淹没" if hazard.deep_water else "地面持续燃烧"
		tank.apply_damage(damage)
		if not local and tank.is_player:
			controls.after_hit()

func _tick_realtime(dt: float) -> void:
	_wind_timer -= dt
	if _wind_timer <= 0:
		_wind_timer = _rng.randf_range(7,11)
		_wind_target = _rng.randf_range(-4.0,4.0)
	wind = move_toward(wind,_wind_target,dt*0.62)
	if has_effect("wind"):
		wind = 5.0 if player_tank.aim_angle_deg <= 90 else -5.0
	gun.tick(dt,2.5 if has_effect("rapid") else 1.0)
	if gun.gate<=0: _rescue_primed=false
	if gun.reserve and not _is_charging and gun.has_rounds():
		_select_available()
		_deck.refresh_slots()
	_held_trigger()
	_held_breach()
	var fighting := not wave or (enemy_tank.is_alive() and front.can_engage(enemy_tank) and absf(enemy_tank.position.x-player_tank.position.x)<=835.0)
	for table in [cooldowns,effects]:
		for key in table.keys():

			table[key] = 0. if table[key]<=dt+.000001 else table[key]-dt
	if fighting:
		energy = minf(100.0,energy+dt*(2.35 if int(stars.get("rank",0))>=5 else 1.35))
	controls.tick(dt)
	player_tank.cloaked = has_effect("cloak")
	player_tank.modulate.a = 0.40 if player_tank.cloaked else 1.0
	var nearest := INF
	var engaged := 0
	for enemy: TankUnit in brains:
		if not enemy.is_alive():
			continue
		var dist := absf(player_tank.position.x-enemy.position.x)
		if dist < nearest:
			enemy_tank = enemy
			nearest = dist


		if enemy.buried:
			_tick_ai(enemy,brains[enemy],dt)
		elif (not wave or dist <= 835.0) and engaged < 2 and front.can_engage(enemy):
			_tick_ai(enemy,brains[enemy],dt)
			engaged += 1
		if has_effect("vortex") and enemy == enemy_tank:
			var dx := move_toward(enemy.position.x,_vortex_x,dt*98.0) - enemy.position.x
			enemy.push_horizontal(dx,terrain)


	if wave and engaged==0 and nearest>835. and alive_enemies()<tanks.size()-1:
		var e:=enemy_tank
		if e.role not in ["turret","drone"] and not e.buried and e.emp_turns<=0:
			e.fuel=e.max_fuel
			_drive(e,signf(player_tank.position.x-e.position.x)*.85,dt)
	for mine in mines.duplicate():
		for enemy: TankUnit in brains:
			if enemy.is_alive() and enemy.position.distance_to(mine)<62.0:
				mines.erase(mine)
				_on_projectile_impacted(mine,_reg().get_shell("pop"),true,enemy)
				break
	for p in active_projectiles:
		if not p._alive or p.owner_is_player:
			continue
		var gap := p.position-player_tank.get_hit_center()
		if has_effect("aps") and gap.length() < 124.0:
			effects.aps = 0.0
			_explode(p.position,20.0,ArtUI.OCEAN,{})
			p.intercept()
		elif (has_effect("flare") or has_effect("deflect")) and gap.length() < 158.0 and not p.has_meta("diverted"):
			p.set_meta("diverted",true)
			p.deflect(-1.0 if gap.x < 0 else 1.0)

func has_effect(id: String) -> bool:
	return float(effects.get(id,0.0)) > 0.0

func skill_info(id: String) -> Dictionary:
	return SortieLoadout.driver_skill(player_tank.pilot_data,id=="ultimate") if id in ["special","ultimate"] else SortieLoadout.skill(id)

func use_skill(index: int) -> void:
	if local or paused or state == BattleState.GAME_OVER or index < 0 or index >= skills.size():
		return
	if player_tank.buried:
		return
	var id := skills[index]
	if id == "":
		return
	if id == "anchor" and has_effect("anchor"):
		effects.anchor = 0.0
		return
	var info := skill_info(id)
	if float(cooldowns.get(id,0))>0 and not (id=="boost" and _extra_boost):
		return
	if id == "ultimate" and (energy < 100 or _burst_armed):
		return
	if player_tank.emp_turns > 0:
		_deck.notify("电磁干扰中")
		return
	var t := player_tank
	if wave and (id in ["airstrike","vortex"] or (id=="ultimate" and t.passive_id in ["lab","splash"])):
		var target:=front.target_in_view()
		if not target or (id=="ultimate" and t.passive_id=="splash" and absf(target.position.x-t.position.x)>=870):
			_deck.notify("驶近敌人后再锁定目标")
			return
		enemy_tank=target
	var set_cd := true
	match id:
		"boost":
			if _extra_boost and float(cooldowns.get(id,0))>0:
				set_cd = false
				_extra_boost = false
				t._vel.y = -310.0*frame.jet
			else:
				_extra_boost = bool(mods.get("double_boost",false))
				t._vel.y = -425.0*frame.jet
			effects.jet = 0.52
		"shield":
			if t.shield >= 40:
				return
			t.shield = mini(40,t.shield+18)
		"flare","cloak":
			effects[id] = 3.0
		"scan","aps":
			effects[id] = 4.0
		"dash":
			cancel_charge()
			t.apply_knockback(Vector2(-250 if t.aim_angle_deg < 90 else 250,-110))
		"bridge":
			terrain.fill_ramp(t.position)
		"repair":
			if t.heal(12) == 0:
				_deck.notify("生命值已满")
				return
		"mine":
			mines.append(t.position)
			if mines.size() > 4:
				mines.pop_front()
		"turbo":
			if reload_time <= 0:
				_deck.notify("装填已完成")
				return
			reload_time = 0.0
		"vortex":
			effects.vortex = 2.5
			_vortex_x = enemy_tank.position.x
			_vortex_y = enemy_tank.position.y
		"special":
			controls.special()
		"ultimate":
			energy = 0
			controls.ultimate()
		_:
			if not controls.cast(id):
				return
	if set_cd:
		cooldowns[id] = float(info.cd)*float(mods.get("skill_cd_mult",1.0))*float(stars.get("skill_cd_mult",1.0))
	_deck.notify(str(info.name))
	_deck.react(t,id if id in ["boost","shield","ultimate"] else "skill")
	_play_sfx("click")

var _vortex_y:=0.
var _vortex_x := 0.0


enum Arc { LOWER_BOUND, TIME, VELOCITY, POWER, ANGLE, DISTANCE, PENALTY }

func solve_ballistic(shooter: TankUnit, target: TankUnit, w_val: float, noise: float = 0.0, shell_id: String = "pop", target_point := Vector2.INF) -> Dictionary:
	var sd := shell_for_shot(shooter,shell_id)
	var phys: Dictionary = sd.get("physics",{})
	var scale_v := float(phys.get("speed_scale",1.0))
	var accel := _acceleration(sd,shooter,w_val)
	var contact_round:=str(sd.get("sim",sd.get("kind",""))) in ShotRules.CONTACT_ROUNDS
	var barrel_length := TankUnit.BARREL_LENGTH*shooter.hull_scale
	var origin := shooter.get_turret_origin()
	var goal := target.get_hit_center() if target_point == Vector2.INF else target_point
	var best := {"angle":45.0 if goal.x > origin.x else 135.0,"power":0.86,"error":10000.0}


	var step := 1.0/(Engine.physics_ticks_per_second*4.0)
	var arcs:Array[Array] = []
	for i in range(3,74):
		var time := i*0.052
		var offset := goal-origin-0.5*accel*time*(time+step)
		var v := offset.normalized()*(offset.length()-barrel_length)/time
		if v.y > -5.0:
			continue
		var power := inverse_lerp(TankUnit.MIN_LAUNCH_SPEED,TankUnit.MAX_LAUNCH_SPEED,v.length()/scale_v)
		var err := absf(power-clampf(power,0.06,1.0))*580*scale_v*time
		var angle := rad_to_deg(atan2(-v.y,v.x))
		var penalty := absf(minf(angle,180.0-angle)-42.0)*0.08


		arcs.append([err+penalty,time,v,power,angle,err,penalty])
	arcs.sort()
	var best_cost := INF
	var best_time := INF


	var ceiling := minf(terrain.highest_solid_y()-2.,goal.y-22.)


	var width := terrain.cols
	var surface := terrain._surface_cache
	var sand := terrain.flow.sand_top
	var base:=terrain.grid
	var overlay:=terrain.flow.cells
	var stride:=terrain.flow.w
	for arc in arcs:
		if arc[Arc.LOWER_BOUND] > best_cost:
			break
		var v:Vector2 = arc[Arc.VELOCITY]
		var start := origin+v.normalized()*barrel_length
		var err:float = arc[Arc.DISTANCE]


		var k := 1
		var stop := ceili(arc[Arc.TIME]/step)
		if contact_round:
			var wall:=terrain.barrel_strike(origin,start)
			if wall!=Vector2.INF:
				err+=wall.distance_to(goal)
				stop=0
		var leave := stop
		var enter := stop
		var vertical := v.y+0.5*accel.y*step
		var disc := vertical*vertical-2.0*accel.y*(start.y-ceiling)
		if accel.y>0.001 and disc>0.0:
			var root := sqrt(disc)
			leave = maxi(1,ceili((-vertical-root)/(accel.y*step)))
			enter = floori((-vertical+root)/(accel.y*step))
		while k<stop:
			if k==leave and enter>k:
				k=enter
				continue
			var t := step*k
			var pt := start+v*t+0.5*accel*t*(t+step)
			if pt.distance_squared_to(goal)<400:
				break
			var x:=floori(pt.x)
			if x>=0 and x<width and (pt.y>=surface[x] or pt.y>=sand[x>>1]*2):


				var y:=floori(pt.y)
				var mat:=Terrain2D.Mat.STONE if y>=Terrain2D.GRID_H else base[y*width+x]&7
				if mat==Terrain2D.Mat.EMPTY: mat=overlay[(y>>1)*stride+(x>>1)]
				if mat!=Terrain2D.Mat.EMPTY and mat!=Terrain2D.Mat.WATER and mat!=Terrain2D.Mat.FIRE:
					err += pt.distance_to(goal)
					break
			k+=1
		var cost:float = err+arc[Arc.PENALTY]
		if cost < best_cost or (cost==best_cost and arc[Arc.TIME]<best_time):
			best_cost = cost
			best_time = arc[Arc.TIME]
			best = {"angle":arc[Arc.ANGLE],"power":clampf(arc[Arc.POWER],0.06,1.0),"error":err}
	if noise>0:
		best.angle = clampf(best.angle+_rng.randf_range(-noise,noise)*24,2,178)
		best.power = clampf(best.power+_rng.randf_range(-noise,noise)*0.34,0.06,1.0)
	return best

func _acceleration(sd: Dictionary, t: TankUnit, breeze: float) -> Vector2:
	var ph: Dictionary = sd.get("physics",{})
	var drift := ShotRules.drift_factor(sd,t.passive_id)
	return Vector2(breeze*Projectile.WIND_SCALE*drift,Projectile.GRAVITY*float(ph.get("gravity_scale",1.0)))

func _tick_ai(e: TankUnit, brain: Dictionary, dt: float) -> void:
	if e.buried:
		brain.lock = 0.0
		e.is_charging = false
		brain.rescue = float(brain.get("rescue",1.6))-dt
		if brain.rescue<=0:
			_break_cover(e)
			brain.rescue = 1.6
			brain.wait = maxf(1.4,brain.wait)
		return
	brain.erase("rescue")
	var level := clampf(float(stage.get("ai",0.42)) + wave*0.022,0.15,1.0)
	e.fuel = e.max_fuel
	if player_tank.cloaked or e.emp_turns > 0:
		brain.lock = 0.0
		brain.wait = maxf(0.5,brain.wait)
		e.is_charging = false
		return
	if brain.lock > 0.0:
		brain.lock -= dt
		if brain.lock <= 0.0:
			e.is_charging = false
			fire_shell(e,brain.ammo)
			brain.fire_count += 1
			brain.wait = _rng.randf_range(3.1,4.4)-level*0.85 if not e.is_boss else 2.15
			if mode=="campaign":


				if stage.has("rearm_after"):
					brain.wait=stage.rearm_after.get(brain.ammo,brain.wait)
				if stage.get("slalom",false):
					brain.dir=-brain.dir
					brain.walk=1.65
					brain.stuck=0.
			if community:
				var interval:float=community.enemies[tanks.find(e)-1].get("interval",0.)
				if interval>0.: brain.wait=interval
		return
	brain.wait -= dt
	if brain.wait <= 0:
		var choices: Array = stage.get("enemy_shell_ids",["pop","gum","pop","strobe"])
		if e.is_boss:
			choices = ["bunker","petals","emp","star"]
		var turn:=int(brain.fire_count)


		if mode=="campaign" and _story_midpoint and stage.has("phase_shell_ids"):
			choices=stage.phase_shell_ids
			if not brain.has("phase_start"): brain.phase_start=turn
			turn-=int(brain.phase_start)
		var sid := str(choices[turn % choices.size()])
		if wave and e==expedition.elite:
			choices=["rail","gum","inferno"]
			sid=choices[int(brain.fire_count)%choices.size()]
		if community: sid=community.enemies[tanks.find(e)-1].round
		var aim_point := controls.decoy if has_effect("decoy") else player_tank.get_hit_center()
		var noise := (0.15-0.09*level)*(3.0 if has_effect("smoke") else 1.0)
		var sol := solve_ballistic(e,player_tank,wind,noise,sid,aim_point)
		e.aim_angle_deg = sol.angle
		e.power_ratio = sol.power
		e.is_charging = true
		e.queue_redraw()
		brain.target = aim_point
		brain.lock = 1.20-0.48*level
		brain.lock_total=brain.lock
		brain.ammo = sid
		brain.ammo_name=str(_lookup_shell_or_weapon(sid).get("name",sid))
		return
	if e.role in ["turret","drone"]:
		return
	brain.walk -= dt
	var gap := player_tank.position.x-e.position.x
	if brain.walk <= 0:

		if stage.get("slalom",false):
			return
		brain.walk = _rng.randf_range(0.65,1.65)
		brain.dir = signf(gap) if absf(gap)>590 else (-signf(gap) if absf(gap)<280 else _rng.randi_range(-1,1))
	if absf(brain.dir) > 0.1:
		if not _drive(e,brain.dir,dt) and not e.at_world_edge(brain.dir,terrain):
			brain.stuck += dt
			if brain.stuck > 0.72 and not terrain.soil:
				e.apply_knockback(Vector2(brain.dir*70,-296))
				brain.stuck = 0.0
		else:
			brain.stuck = 0.0

func shell_for_shot(shooter: TankUnit, id: String) -> Dictionary:
	var data := _lookup_shell_or_weapon(id).duplicate(true)
	if data.is_empty():
		return {}
	if (local or shooter.is_player) and magazine().reserve and id=="pop":
		data.damage = Arsenal.rules().emergency_damage
		data.name = "应急副炮"
	return ShotRules.prepare(data,id,shooter.passive_id,float(stage.get("gravity",1.0)),shooter.is_player and has_effect("powder"))


func fire_shell(shooter: TankUnit, shell_id: String) -> Projectile:
	if not shooter.is_alive() or state == BattleState.GAME_OVER or paused:
		return null
	if local and (shooter != active() or state != BattleState.PLAYER_TURN):
		return null
	if shooter.buried:
		_break_cover(shooter)
		return null
	var data := shell_for_shot(shooter,shell_id)
	if data.is_empty():
		return null
	if local or shooter.is_player:
		var mag := magazine()
		var interval := 0.0 if local else shot_interval(shell_id)
		if mag.reserve and shell_id == "pop":
			if mag.gate > 0.0:
				return null
			mag.gate = interval
			mag.gate_max = interval
		elif not mag.commit(shell_id,interval,has_effect("copy")):
			return null
		_rescue_primed=false
		_pending_trigger=PendingTrigger.NONE
		effects.copy = 0.0
		effects.powder = 0.0
		_is_charging = false
		if not mag.reserve:
			_select_available()
		_last_slot[0 if p1_turn else 1] = selected_shell_index
		if shell_id.begins_with("ex_"):
			_deck.notify("神铸    /    "+str(data.name))
	if local:
		state = BattleState.PROJECTILE_FLIGHT
		held.clear()
		moving = false
	elif shooter.is_player:
		energy = minf(100,energy+6.0)
	shooter.is_charging = false
	shooter.trigger_muzzle_flash()
	_play_sfx("shot")
	_deck.react(shooter,"fire")
	_salvo += 1
	data["salvo"] = _salvo
	data["owner_idx"] = tanks.find(shooter)
	var enemy_mult := float(mods.get("enemy_damage_mult",.70+.22*float(stage.get("ai",.5))))
	if community and not shooter.is_player: enemy_mult=community.enemies[tanks.find(shooter)-1].power
	var multiplier := ShotRules.apply_power(data,shell_id,shooter.pilot_data,shooter.dmg_bonus_pct,local,stars,shooter.is_player,enemy_mult)
	var muzzle := shooter.firing_origin(terrain,str(data.get("sim",data.kind)))
	var velocity := shooter.get_launch_velocity(-1.0,float(data.get("physics",{}).get("speed_scale",1)))
	weather.muzzle(muzzle,velocity)
	data["fire_at"]=muzzle
	var n := maxi(1,int(data.get("scatter",1)))
	var colors := CosmeticVFX.get_trail_colors(shooter.cosmetics,Color.from_string(str(data.color),ArtUI.GOLD))
	var first: Projectile
	for i in n:
		var offset := (float(i)/float(n-1)-0.5)*14.0 if n>1 else 0.0
		var shot := _spawn_projectile(muzzle,velocity.rotated(deg_to_rad(offset)),data,shooter.is_player,false,shooter.passive_id,colors)
		shot.trail_style=shooter.cosmetics.get("trail",{}).get("id","")
		if not first:
			first = shot
	if shooter.role != "turret" and shooter.role != "drone" and not (shooter.is_player and has_effect("anchor")):
		var recoil := float(Arsenal.frame(shooter.chassis_id).recoil)
		if shooter.is_player and "stabilizer" in modules:
			recoil *= 0.3
		shooter.apply_knockback(Vector2(-velocity.normalized().x*(14+shooter.power_ratio*21)*recoil,0))
	if not local and shooter.is_player:
		last_power=shooter.power_ratio
		var count := controls.extra_count()
		if count > 0:
			var sub := _reg().get_shell("pop").duplicate(true)
			sub.damage = 15+int(mods.get("fan_power",0))
			sub["mult"] = multiplier
			sub["physics"] = data.physics
			for i in count:
				var angle := controls.extra_angle(i,count)
				if i==count-6 and mods.get("barrage",false):
					sub=sub.duplicate(true)
					sub.damage=controls.barrage_damage(shell_id)+int(mods.get("fan_power",0))
				_spawn_projectile(muzzle,velocity.rotated(angle),sub,true,true,shooter.passive_id,colors)
		if wave:
			expedition.main_shot(data,muzzle,velocity)
		controls.after_shot()
	if local or shooter.is_player:
		_deck.refresh_slots()
	return first

func _cleanup_dead_projectiles() -> void:
	for i in range(active_projectiles.size()-1,-1,-1):
		var p := active_projectiles[i]
		if not is_instance_valid(p) or p.is_queued_for_deletion():
			active_projectiles.remove_at(i)
	if active_projectiles.is_empty():
		_damage_ledger.clear()

func _play_sfx(sfx_name: String) -> void:
	var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
	if audio != null:
		audio.play_sfx(sfx_name)


func _spawn_projectile(pos: Vector2, vel: Vector2, shell_data: Dictionary, from_player: bool, is_sub: bool, passive_id: String, trail_cols: Array[Color]) -> Projectile:
	var p := Projectile.new()
	projectiles_layer.add_child(p)
	p.launch(pos, vel, wind, shell_data, from_player, terrain, tanks, is_sub, passive_id, trail_cols)
	p.impacted.connect(_on_projectile_impacted)
	if from_player and wave and expedition.core=="ore":
		p.tunneled.connect(expedition.excavated)
	p.spawn_sub_projectile.connect(_on_spawn_sub)
	active_projectiles.append(p)
	return p


func _on_spawn_sub(pos: Vector2, vel: Vector2, shell_data: Dictionary, owner_is_player: bool) -> void:
	var shooter := tanks[int(shell_data.get("owner_idx",0 if owner_is_player else 1))]
	var pid := shooter.passive_id if shooter != null else ""
	var tcols:=CosmeticVFX.get_trail_colors(shooter.cosmetics,Color.from_string(str(shell_data.get("color","#ffb558")),ArtUI.GOLD))
	_spawn_projectile(pos, vel, shell_data, owner_is_player, true, pid, tcols)


func _on_projectile_impacted(pos: Vector2, sd: Dictionary, from_player: bool, direct: TankUnit) -> void:
	if state == BattleState.GAME_OVER or _retired:
		return

	if elapsed-_last_boom>=.045:
		_play_sfx("explosion")
		_last_boom=elapsed
	var shooter := tanks[int(sd.get("owner_idx",0 if from_player else 1))]
	var sim := str(sd.get("sim",sd.kind))
	var radius := float(sd.get("radius",7))*ShotRules.CRATER_RADIUS_SCALE
	var heal := sim in ["mist","heal"]
	var perk:Dictionary = sd.get("perk",{})
	if from_player and wave>0:
		front.salvage(pos,radius)
		guide.note_impact(pos)
	var damage_text := ""
	var charged:=PackedVector2Array()


	var conductive:={}
	if sim in ["chain","spark","frost"]:
		for target in tanks:
			if target.is_alive() and terrain.check_tank_hazards(target.position).in_water:
				conductive[target]=true
	var before:=terrain.solid_removed
	if sim in ["foam","foamstack","frost","sandstar","wall","bridge","pad"]:
		var fill := int(Terrain2D.Mat.SAND if sim=="sandstar" else Terrain2D.Mat.FOAM)
		if sim == "frost": fill |= Terrain2D.FROST_FINISH
		terrain.add_foam(pos,maxf(20,radius*0.9),sim=="foamstack",fill)
	elif heal:
		terrain.add_mist_zone(pos,maxf(34,radius*1.3),true)
		if pos.distance_to(shooter.position)<92:
			damage_text = "+%d" % shooter.heal(ShotRules.MIST_HEAL)
	elif sim=="acid":
		for depth in 4:
			terrain.carve_crater(pos+Vector2(0,depth*20),19)
	elif sim=="checksum":
		terrain.clear_surface(pos,radius*1.7)
	else:
		var size := ShotRules.cut_radius(sim,radius)
		var lined:=sim in ["drill","bunker","burrow"]
		var excavated:=terrain.bore(pos,size) if lined else terrain.impact_crater(pos,size,sim,direct!=null)
		if excavated>0:
			weather.scatter(pos,size)
	if wave and from_player and terrain.solid_removed>before:
		expedition.excavated(pos,terrain.solid_removed-before,sd)


	if sim in ["water","surge","geyser","acid","rain","wave","soda","fizz","soap","raincloud"]:
		terrain.add_water(pos-Vector2(0,radius*.22),maxf(18,radius*.8),1.18 if shooter.passive_id=="splash" else 1.0)
	if sim in ["confetti","comet","inferno","geyser","acid","napalm","flame","ember","flare"]:
		var raise_by := radius*(1.25 if sim in ["geyser","acid"] else .28)
		terrain.add_fire(pos-Vector2(0,raise_by),maxf(16,radius*.7))
	if state != BattleState.GAME_OVER:
		for tk in tanks:
			if heal and tk==shooter:
				continue
			if not tk.is_alive() or (not local and not from_player and not tk.is_player and tk != shooter):
				continue
			var d := pos.distance_to(tk.get_hit_center())
			var hit_r := ShotRules.hit_radius(sim,radius)
			if tk != direct and d > hit_r:
				continue
			if front.deflect(tk): continue
			var falloff := 1.0 if tk == direct else clampf(1.0-d/hit_r*0.68,0.25,1.0)
			var mult := float(sd.get("mult",1.0))
			var hostile := tk.is_player!=shooter.is_player
			var amount := ShotRules.impact_damage(sd,falloff,hostile,conductive.has(tk))
			if wave and from_player and hostile and amount>0:
				amount+=expedition.on_hit(tk,sd)
			if tk == player_tank and not local:
				amount = controls.mitigate(amount,direct==tk)
			if tk.is_boss and front.armor_active:
				amount = maxi(1,roundi(amount*0.65))


			if sd.has("salvo") and sim!="nuke" and not (community and sd.has("template")):
				var key := Vector2i(int(sd.salvo),tanks.find(tk))
				var spent := int(_damage_ledger.get(key,0))
				amount = mini(amount,maxi(0,ShotRules.salvo_cap(mult)-spent))
				_damage_ledger[key] = amount+spent
			if amount <= 0:
				continue
			if sim in ["chain","spark","emp"]:
				charged.append(tk.get_hit_center()-pos)
			var blocked := mini(tk.shield,amount)
			var dealt := mini(tk.exposed_hp(),amount-blocked)
			_deck.react(tk,"hit")


			if hostile and perk.has("healOnHit"):
				shooter.heal(int(perk.healOnHit))
			if wave and from_player and hostile and dealt>0 and mods.get("siphon",false):
				player_tank.heal(roundi(dealt*0.06))
			if tk.is_player and wave:
				var src:=str(front.boss_spec.get("name","首领")) if shooter.is_boss else str(Frontier.ROLES.get(shooter.role,"敌车"))
				expedition.fatal_source=("己方爆炸波及" if shooter.is_player else src+"命中")+"  ·  "+str(sd.get("name","炮击"))
			tk.apply_damage(amount)
			ExplosionVFX.readout(vfx_layer,tk.get_hit_center(),blocked,dealt)
			if tk == player_tank and not local:
				controls.after_hit()
			if state == BattleState.GAME_OVER:
				break
			if tk.is_alive():
				var duration := 1 if local else ShotRules.STATUS_SECONDS
				if sim=="frost" or (hostile and perk.get("frostSlow",false)):
					var extra:=ShotRules.WET_ICE_EXTRA if sim=="frost" and not local and conductive.has(tk) else 0
					tk.apply_frost(duration+extra)
				if sim=="emp" or (hostile and perk.get("empDrain",false)):
					tk.apply_emp(duration)
				var kick := (tk.position.x-pos.x)
				var force := 16.0 if not sim in ["bunker","anchor","vortex"] else 62.0
				if sim == "vortex":
					force *= -1
				if sim=="flash":
					force *= 3
				force *= 1+0.01*float(perk.get("knockbackPct",0.0))
				if not local and tk==player_tank:
					if has_effect("anchor"):
						continue
					force *= (0.3 if "stabilizer" in modules else 1.0)*float(mods.get("knockback_mult",1.0))
				if tk.role not in ["drone","turret"]:
					tk.apply_knockback(Vector2(signf(kick)*force,-340 if sim in ["pad","spring","lift","geyser"] else -34))
			if not local and shooter == player_tank and tk != shooter and dealt > 0:
				energy = minf(100,energy+dealt*0.55)
				if mods.get("hit_boost",false) and not has_effect("boost_proc"):
					cooldowns.boost = maxf(0,float(cooldowns.get("boost",0))-2)
					effects.boost_proc = 1.0
			if tk == player_tank and shooter != tk and blocked > 0 and mods.get("reflect",false):
				shooter.apply_damage(roundi(blocked*0.35))
	var color := Color.from_string(str(sd.get("color","#fbbf24")),ArtUI.GOLD)
	var origin:=Vector2.INF
	if sim in ["rail","sniper"] and sd.has("fire_at"):
		origin=pos+(sd.fire_at-pos).limit_length(390.)
	_explode(pos,radius,color,shooter.cosmetics,damage_text,sim,charged,origin)

func _explode(pos:Vector2,radius:float,color:Color,cosmetics:Dictionary,label:String="",sim:="",hits:=PackedVector2Array(),origin:=Vector2.INF)->void:
	var spec:=CosmeticVFX.get_impact_spec(cosmetics,color)
	spec.sim=sim
	spec.hits=hits
	spec.lite=terrain.quality==0 or vfx_layer.get_child_count()>=5
	var vfx:=ExplosionVFX.new()
	vfx_layer.add_child(vfx)
	vfx.setup(pos,radius,color,label,spec,origin)

func alive_enemies() -> int:
	var count := 0
	for t in tanks:
		if not t.is_player and t.is_alive():
			count += 1
	return count

func _on_tank_defeated(tank: TankUnit) -> void:
	tank.hide()
	if wave>0 and not tank.is_player:
		expedition.on_kill(tank)
		scrap += int(Arsenal.rules().boss_scrap if tank.is_boss else Arsenal.rules().enemy_scrap)
	if state == BattleState.GAME_OVER:
		return
	if tank != player_tank and alive_enemies()>0:
		_deck.notify("目标击破   /   剩余 %d" % alive_enemies())
		return
	state = BattleState.GAME_OVER
	held.clear()
	_pending_trigger=PendingTrigger.NONE
	_is_charging = false
	player_tank.is_charging = false
	_deck.reset_touch()
	var won := player_tank.is_alive()
	winner_text = ("P1 胜利" if won else "P2 胜利") if local else ("胜利" if won else "败北")
	if won or local:
		_play_sfx("victory")
	_deck.finish(winner_text)
	for p in active_projectiles:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			p.intercept()

var restart_drive:=""

func replay_sector()->void:
	if wave and not community and not player_tank.is_alive():
		restart_drive=expedition.core
		_emit_return_to_shell()

func _emit_return_to_shell() -> void:
	if _retired:
		return
	_retired = true
	var result:={"mode":mode,"chassis":chassis,"max_hp":player_tank.max_hp,
		"scrap":scrap,"clocks":gun.clocks.duplicate(),"stock":player_ammo.duplicate(),"stars":(3 if player_tank.hp*2>=player_tank.max_hp else (2 if player_tank.hp*4>=player_tank.max_hp else 1)),"won":player_tank.is_alive() and alive_enemies()==0,
		"remaining_hp":player_tank.hp,"rounds":round_number,"stage_id":_external_config.get("stage_id","")}
	if wave:
		result.merge(expedition.result(),true)
		if restart_drive!="": result.retry=restart_drive
	if community: result["community"]=true
	battle_finished.emit(result)

func _backdrop(art:Texture2D,r:Rect2,tint:Color) -> void:


	var source:=Rect2(Vector2.ZERO,art.get_size())
	source.size.y*=r.size.y/587.
	draw_texture_rect_region(art,r,source,tint,false,false)

func _draw() -> void:
	if _bg:
		var r := Rect2(camera.position-Vector2(5,5),Vector2(1290,587))
		var near := PackedVector2Array()
		for unit in tanks:
			if unit.is_alive() and r.grow(140).has_point(unit.position) and near.size()<5:
				near.append(unit.get_hit_center()-camera.position-Vector2(0,11))
		var stamp:=terrain._stamp


		var covered:=terrain._show_to>=r.end.y
		if not covered and hud_layer.visible and _deck and not _deck._touch:
			covered=_deck._bar.is_visible_in_tree() and terrain._show_to>=camera.position.y+553.
		if covered and stamp and stamp.is_visible_in_tree() and camera.position.x>=0 and camera.position.x+1280<=terrain.cols:
			r.size.y=clampf(stamp.opaque_from-r.position.y,1.,r.size.y)
		if terrain.quality==0:
			var tint:=Color(.78,.82,.87) if current_map_id in ["marsh","neon","ruins"] else Color(.84,.87,.91)
			if _behind_bg: _backdrop(_behind_bg,r,tint)
			_backdrop(_bg,r,tint)
			for center in near:
				draw_texture_rect(_shades,Rect2(camera.position+center-Vector2(152,110),Vector2(304,220)),false)
			return
		_distance.set_shader_parameter("count",near.size())
		near.resize(5)
		_distance.set_shader_parameter("subject",near)
		_distance.set_shader_parameter("high_detail",terrain.quality>0)
		if _behind_bg: _backdrop(_behind_bg,r,Color.WHITE)
		_backdrop(_bg,r,Color.WHITE)
