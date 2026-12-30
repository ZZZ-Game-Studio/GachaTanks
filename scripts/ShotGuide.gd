class_name ShotGuide
extends Node2D


var battle: BattleController
var paths:Array[Dictionary] = []
var _signature:Array = []
var _pending:Array[Dictionary] = []
var _open_air:=PackedInt32Array()
var _full := false
var _radius := 0.0
var _cut:=0.
var _cut_sim:=""
var _barrel_blocked:=false
var last_landings:Array[Dictionary]=[]

func note_impact(point:Vector2)->void:
	if not battle.wave: return
	if last_landings.size()>=12: last_landings.pop_front()
	last_landings.append({"point":point,"until":battle.elapsed+1.35})

func _targets(bounds:Rect2)->Rect2:
	for t in battle.tanks:
		if t.is_alive():
			bounds=bounds.expand(t.get_hit_center())
	return bounds.grow(8)


func refresh(_dt:float) -> void:
	queue_redraw()
	var u:=battle.active()
	if (u.track and u.track.pulling and not battle._is_charging) or u.buried or battle.state != BattleController.BattleState.PLAYER_TURN:
		paths.clear()
		_signature.clear()
		return


	_full=battle.local or battle._is_charging or battle.has_effect("scan")
	var id:=battle.current_shell()
	var signature:=[id,u.is_player,u.position,u.aim_angle_deg,u.power_ratio,
		battle.wind,battle.terrain.revision,_full,battle.has_effect("powder"),battle.controls.extra_count()]

	for unit in battle.tanks:
		if unit!=u and is_instance_valid(unit) and unit.is_alive():
			signature.append(unit.position)
			signature.append(unit.cloaked)
			signature.append(unit.is_boss)
	if signature==_signature:
		return
	_signature=signature
	recalculate(u,id)

func recalculate(t:TankUnit, id:String) -> void:
	paths.clear()
	_pending.clear()
	var data := battle.shell_for_shot(t,id)
	if data.is_empty():
		return
	var sim:=str(data.get("sim",data.kind))
	var size:=float(data.radius)*ShotRules.CRATER_RADIUS_SCALE
	_radius=ShotRules.hit_radius(sim,size)
	_cut=ShotRules.cut_radius(sim,size)
	_cut_sim=sim
	var origin := t.firing_origin(battle.terrain,sim)
	_barrel_blocked=origin!=t.get_muzzle_position()
	var velocity := t.get_launch_velocity(-1,float(data.get("physics",{}).get("speed_scale",1)))
	var n := maxi(1,int(data.get("scatter",1)))
	_pending.append({"origin":origin,"velocity":velocity,"data":data,"sub":false,"time":0.0})
	if _full and n>1:
		for side in [-1,1]:
			_pending.append({"origin":origin,"velocity":velocity.rotated(side*deg_to_rad(7)),"data":data,"sub":false,"time":0.0})
	if _full and t.is_player:
		var count := battle.controls.extra_count()
		if count>0:
			var sub := battle._reg().get_shell("pop").duplicate(true)
			sub.physics = data.physics
			for index in ([0] if count==1 else [0,count-1]):
				_pending.append({"origin":origin,"velocity":velocity.rotated(battle.controls.extra_angle(index,count)),"data":sub,"sub":true,"time":0.0})


	_open_air=battle.terrain._surface_cache.duplicate()
	for target in battle.tanks:
		if not is_instance_valid(target) or not target.is_alive(): continue
		var at:=target.get_hit_center()
		var r:=31 if target.is_boss else 21
		var ceiling:=floori(at.y)-r
		for x in range(maxi(0,floori(at.x)-r),mini(_open_air.size(),ceili(at.x)+r+1)):
			_open_air[x]=mini(_open_air[x],ceiling)
	while not _pending.is_empty() and paths.size()<10:
		_trace(t,_pending.pop_front())

func _branch(pos:Vector2,vel:Vector2,sd:Dictionary,_owner:bool,source:Projectile) -> void:
	_pending.append({"origin":pos,"velocity":vel,"data":sd,"sub":true,"time":source.preview_time})

func _trace(t:TankUnit, segment:Dictionary) -> void:
	var p := Projectile.new()
	p.tracing = true
	p.launch(segment.origin,segment.velocity,battle.wind,segment.data,t.is_player,battle.terrain,battle.tanks,segment.sub,t.passive_id)
	p.spawn_sub_projectile.connect(_branch.bind(p))
	var pts := PackedVector2Array([p.position])
	var dt := 1.0/Engine.physics_ticks_per_second
	p.bind_preview(_open_air,battle.terrain.flow.display_top)
	p.preview_time=segment.time
	p.preview_path(dt,int(9./dt)+1 if _full else 23,pts)
	var path:={"points":pts,"impact":p.position,"time":p.preview_time,"ended":not p._alive}
	if p._did_boomerang:
		path["turn"]=p._turn_point
		path["turn_axis"]=0. if p._outbound>0 else PI
	paths.append(path)
	p.free()

func _draw() -> void:
	if not is_instance_valid(battle) or battle.state==BattleController.BattleState.GAME_OVER:
		return
	battle.front.draw_field(self)
	for vehicle in battle.tanks:
		if vehicle.buried and vehicle.is_alive():
			var inlet:=Vector2(vehicle.position.x,vehicle.track.roof_at(roundi(vehicle.position.x))) if vehicle.track else vehicle.position-Vector2(0,28)
			var tag:=inlet-Vector2(0,63)
			var warn:=Color("#ff9967")
			draw_line(tag+Vector2(0,8),inlet,ArtUI.INK,4,true)
			draw_line(tag+Vector2(0,8),inlet,warn,1.8,true)
			draw_circle(inlet,5,ArtUI.INK)
			draw_circle(inlet,3,warn)
			draw_rect(Rect2(tag-Vector2(50,12),Vector2(100,24)),Color("#30191cf5"))
			draw_string(ArtUI.font("bold"),tag+Vector2(-48,5),"进气口被埋",HORIZONTAL_ALIGNMENT_CENTER,96,15,warn)
		if vehicle.air_flash>0 and vehicle.is_alive():
			var at := vehicle.position+Vector2(27,-63-(1.0-vehicle.air_flash/.55)*22)
			var value := "−%d"%ceili(vehicle.max_hp*.05)
			draw_string_outline(ArtUI.font("bold"),at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,17,4,ArtUI.INK)
			draw_string(ArtUI.font("bold"),at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("#ffaf81"))
	if not battle.local:
		_draw_devices()
	var accent := ArtUI.GOLD if battle._is_charging else (ArtUI.OCEAN if battle.p1_turn else Color("#ffaf9a"))
	for index in paths.size():
		var path := paths[index]
		var pts:PackedVector2Array = path.points
		var main := index == 0
		var hue := accent if main else Color(accent,.78)
		if main and _barrel_blocked: hue=Color("#ffae69")
		if pts.size()>1 and _full:
			draw_polyline(pts,Color(ArtUI.INK,.43 if main else .2),3.0 if main else 1.0,true)
			draw_polyline(pts,Color(hue,.57 if main else .32),1.2,true)
		for i in range(1,pts.size(),1 if main else 2):
			var dot := 2.7 if main else 1.95
			ArtUI.dot(self,pts[i],dot+0.9,Color(ArtUI.INK,.6))
			ArtUI.dot(self,pts[i],dot,hue)
		if path.has("turn"):
			var mark:Vector2=path.turn
			var a:float=path.turn_axis
			draw_arc(mark,11.,a-PI*.75,a+PI*.75,20,ArtUI.INK,4.)
			draw_arc(mark,11.,a-PI*.75,a+PI*.75,20,ArtUI.GOLD,2.)
			ArtUI.dot(self,mark,4.,ArtUI.GOLD)
		if not path.ended:
			continue
		var pt:Vector2 = path.impact
		var r := _radius if main else 11.0
		draw_circle(pt,r,Color(hue,.075))
		if main:
			draw_arc(pt,r,0,TAU,65,Color(hue,.56),1.6,true)
			draw_line(pt-Vector2(17,0),pt+Vector2(17,0),hue,1.6,true)
			draw_line(pt-Vector2(0,17),pt+Vector2(0,17),hue,1.6,true)
			if _full:
				var label:=_landing_label(pt)
				if battle.wave and battle.expedition.cache_points: _dig_hint(pt,label)
				draw_rect(Rect2(label-Vector2(32,21),Vector2(64,25)),Color(ArtUI.INK,.86))
				if _barrel_blocked:
					draw_string(ArtUI.font("bold"),label-Vector2(30,3),"小心自伤",HORIZONTAL_ALIGNMENT_CENTER,60,15,hue)
				else:
					draw_string(ArtUI.font("italic"),label-Vector2(30,2),"%.2f s"%path.time,HORIZONTAL_ALIGNMENT_CENTER,60,17,hue)
		draw_arc(pt,10.0,0,TAU,24,hue,2.0,true)

	_overview(accent)


func _clear_badge(rect:Rect2,avoid:Rect2)->bool:
	if avoid.has_area() and avoid.intersects(rect): return false
	var cam:=battle.camera.position
	if battle._deck._touch and battle._deck._stick.covers_label(rect): return false
	for t in battle.tanks:
		if not t.is_alive(): continue
		var half:=44. if t.is_boss else 36.
		var top:=maxf(79.,47.*t.hull_scale+(46 if t.is_boss else 19))
		if rect.intersects(Rect2(t.position-cam-Vector2(half,top),Vector2(half*2,top+9))): return false
	return true

func _landing_label(point:Vector2) -> Vector2:
	var cam:=battle.camera.position
	var label:=(point-cam-Vector2(0,26)).clamp(Vector2(40,125),Vector2(1240,540))
	var touch:=battle._deck._touch
	var low:=Vector2(40,164 if touch else (153 if battle.wave else 130))
	var high:=Vector2(1240,508 if touch else 540)
	var avoid:=Rect2(point-cam-Vector2(18,18),Vector2(36,36))
	if _barrel_blocked:


		var vehicle:=battle.active()
		var pos:=vehicle.position-cam
		avoid=Rect2(pos-Vector2(36,80),Vector2(72,86))
		var side:=1. if vehicle.aim_angle_deg<=90. else -1.
		if pos.x+side*83.<40 or pos.x+side*83.>1240: side=-side
		label.x=clampf(pos.x+side*83.,40,1240)
	for delta in [0.,-92.,92.,-185.,185.]:
		for rise in [0.,-32.,-64.,-96.,-128.,64.,96.]:
			var at:=(label+Vector2(delta,rise)).clamp(low,high)
			if _clear_badge(Rect2(at-Vector2(35,24),Vector2(70,31)),avoid):
				return at+cam
	if touch:
		label=battle._deck._stick.flight_label(label,avoid)
	return label+cam


func _cache_label(box:Vector2,at:Vector2,flight:Vector2)->Vector2:
	var cam:=battle.camera.position
	var avoid:=Rect2(flight-cam-Vector2(35,24),Vector2(70,31))
	var contact:=Rect2(at-cam-Vector2(18,18),Vector2(36,36))
	var direction:=-1. if at.x>=box.x else 1.
	for y in [-20.,32.,-60.,-96.,-132.]:
		for x in [direction*92.,-direction*92.,0.]:
			var point:=(box-cam+Vector2(x,y)).clamp(Vector2(58,154),Vector2(1222,494))
			var rect:=Rect2(point-Vector2(51,15),Vector2(102,30))
			if rect.has_point(box-cam) or rect.intersects(contact): continue
			if _clear_badge(rect,avoid): return point+cam

	return Vector2.INF

func _dig_hint(pos:Vector2,flight:Vector2)->void:
	var at:=battle.terrain.crater_center(pos,_cut,_cut_sim).floor()
	for box in battle.expedition.cache_points:
		if absf(at.x-box.x)>maxf(_radius+44,130.): continue
		var hits:=false
		for step in (4 if _cut_sim=="acid" else 1):
			var p:=at+Vector2(0,step*20)
			if _cut>0.:
				hits=hits or p.distance_squared_to(box)<=_cut*_cut
				draw_arc(p,_cut,0,TAU,48,Color(ArtUI.INK,.72),4.,true)
				draw_arc(p,_cut,0,TAU,48,Color("#66edff"),2.,true)
		var color:=Color("#94ffc3") if hits else ArtUI.OCEAN
		var txt:="可挖开" if hits else ("蓝圈挖土" if _cut>0 else "此弹不挖土")
		var pin:=_cache_label(box,at,flight)
		if pin==Vector2.INF: continue
		draw_line(box,pin,color,1.6)
		draw_rect(Rect2(pin-Vector2(49,13),Vector2(98,26)),Color(ArtUI.INK,.92))
		draw_string(ArtUI.font("bold"),pin+Vector2(-46,6),txt,HORIZONTAL_ALIGNMENT_CENTER,92,16,color)

func _overview(accent:Color) -> void:
	var b := battle
	var o := b.camera.position
	var screen := Rect2(o+Vector2(0,90),Vector2(1280,453))
	var clip := false
	var bounds := Rect2(o,Vector2(1280,555))
	var airborne:Array[Vector2]=[]
	if b.wave:
		while last_landings and last_landings[0].until<=b.elapsed: last_landings.pop_front()
		for p in b.active_projectiles:
			if is_instance_valid(p) and p._alive and p.owner_is_player:
				airborne.append(p.position)
				clip=clip or not screen.has_point(p.position)
				bounds=bounds.expand(p.position)
		for mark in last_landings:
			clip=clip or not screen.has_point(mark.point)
			bounds=bounds.expand(mark.point)
		if _full or airborne:
			clip=clip or not screen.has_point(b.enemy_tank.get_hit_center())
	if _full:
		for path in paths:
			var line:PackedVector2Array = path.points
			for pt in line:
				if not screen.has_point(pt):
					clip = true
				bounds = bounds.expand(pt)
	if clip:
		if b.wave: bounds=_targets(bounds)


		var box := Rect2(o+Vector2(24,125),Vector2(326,118))
		draw_rect(box,Color(ArtUI.INK,.84))
		draw_rect(box,Color(ArtUI.OCEAN,.45),false,1)
		var factor := (box.size-Vector2(18,22))/bounds.size
		var start := box.position+Vector2(9,10)-bounds.position*factor
		var ground := PackedVector2Array()
		for n in 101:
			var x := lerpf(bounds.position.x,bounds.end.x,n/100.0)
			ground.append(start+Vector2(x,b.terrain.get_surface_y(x))*factor)
		draw_polyline(ground,Color(ArtUI.DIM,.58),1.5,true)
		for i in (paths.size() if _full else 0):
			var path := paths[i]
			var scaled := PackedVector2Array()
			for pt in path.points:
				scaled.append(start+Vector2(pt)*factor)
			if scaled.size()>1:
				draw_polyline(scaled,Color(accent,.97 if i==0 else .50),2 if i==0 else 1,true)
			if path.ended:
				draw_circle(scaled[-1],4 if i==0 else 2,accent)
		for t in b.tanks:
			if t.is_alive() and bounds.has_point(t.get_hit_center()):
				var dot:=start+t.get_hit_center()*factor
				draw_circle(dot,5.5,ArtUI.INK)
				draw_circle(dot,4,ArtUI.OCEAN if t.is_player else Color("#ff816c"))
		for pt in airborne:
			draw_circle(start+pt*factor,3,ArtUI.GOLD)
		for mark in last_landings:
			var where:Vector2=start+Vector2(mark.point)*factor
			draw_arc(where,8,0,TAU,20,ArtUI.GOLD,2,true)
			draw_circle(where,2,Color.WHITE)
	if not b.wave:
		return
	var pos := o+Vector2(431,104)
	var sx := 418.0/b.terrain.world_width
	draw_rect(Rect2(pos-Vector2(12,6),Vector2(442,29)),Color(ArtUI.INK,.83))
	draw_rect(Rect2(pos+Vector2(0,7),Vector2(418,2)),ArtUI.LINE)
	draw_rect(Rect2(pos+Vector2(o.x*sx,1),Vector2(1280*sx,14)),Color(ArtUI.DIM,.2))
	for beacon in b.expedition.cache_points:
		draw_circle(pos+Vector2(beacon.x*sx,8),3.5,Color("#75eefc"))
	for crate in b.front.crates:
		draw_rect(Rect2(pos+Vector2(crate.x*sx-2,5),Vector2(5,6)),ArtUI.GOLD)
	for t in b.tanks:
		if not t.is_alive():
			continue
		var loc := pos+Vector2(t.position.x*sx,8)
		var tone := ArtUI.OCEAN if t.is_player else Color("#ff9178")
		draw_circle(loc,6.0 if t.is_boss else 4.5,tone)
		if t.is_boss:
			draw_arc(loc,9,0,TAU,26,ArtUI.GOLD,1.5,true)
	var enemy := b.enemy_tank
	var x := enemy.position.x-o.x
	if x<20 or x>1260:
		var direction := -1 if x<20 else 1
		var edge := o+Vector2(60 if direction<0 else 1220,298)
		var distance := roundi(absf(enemy.position.x-b.player_tank.position.x)/10)
		draw_rect(Rect2(edge-Vector2(51,17),Vector2(102,34)),Color(ArtUI.INK,.86))
		draw_string(ArtUI.font("bold"),edge+Vector2(-49,6),"%s  %d m"%["←" if direction<0 else "→",distance],HORIZONTAL_ALIGNMENT_CENTER,98,17,Color("#ff9a7f"))
		if not b.front.target_in_view():
			draw_rect(Rect2(edge+Vector2(-51,17),Vector2(102,25)),Color(ArtUI.INK,.86))
			draw_string(ArtUI.font("bold"),edge+Vector2(-49,35),"向前接敌" if direction>0 else "向左接敌",HORIZONTAL_ALIGNMENT_CENTER,98,15,ArtUI.GOLD)


func _draw_devices() -> void:
	var b := battle
	var t := b.player_tank
	var c := t.get_hit_center()
	var a := b.controls
	var now := b.elapsed
	var hue := ArtUI.OCEAN
	for mine in b.mines:
		draw_rect(Rect2(mine-Vector2(12,7),Vector2(24,8)),ArtUI.INK)
		draw_line(mine-Vector2(11,5),mine+Vector2(11,-5),ArtUI.GOLD,3.0)
		draw_circle(mine-Vector2(0,9),3.0+sin(now*12),Color("#ff8055"))
	for effect in ["armor","mirror","aps","deflect","reactive","flare","pulse"]:
		if not b.has_effect(effect):
			continue
		var radius := 42.0
		if effect in ["aps","deflect","flare"]:
			radius = 122.0
		if effect=="pulse":
			radius = (0.61-float(b.effects.pulse))*970
		var color := ArtUI.GOLD if effect in ["armor","mirror","reactive"] else hue
		draw_circle(c,radius,Color(color,.085))
		for i in 6:
			var angle := now*1.7+i*TAU/6
			draw_arc(c,radius,angle,angle+.82,28,Color(color,.65),2.6,true)
	if b.has_effect("smoke"):
		for i in 10:
			draw_circle(c+Vector2(sin(i*4.2+now)*58,-24+cos(i+now)*33),32,Color("#9db1d3",.15))
	if b.has_effect("jet"):
		for i in [-1,1]:
			draw_line(c+Vector2(i*14,9),c+Vector2(i*18,45+sin(now*60)*8),ArtUI.GOLD,7,true)
			draw_line(c+Vector2(i*14,9),c+Vector2(i*18,32),Color.WHITE,3,true)
	if b.has_effect("anchor"):
		for i in [-1,1]:
			draw_line(c,c+Vector2(i*33,20),ArtUI.GOLD,5,true)
	if b.has_effect("turret"):
		draw_line(a.sentry,a.sentry+Vector2(0,27),ArtUI.INK,10)
		draw_circle(a.sentry,9,ArtUI.GOLD)
		draw_line(a.sentry,a.sentry+Vector2(a.face()*17,-13),hue,6,true)
	if b.has_effect("decoy"):
		draw_circle(a.decoy,29,Color(hue,.26))
		for i in 6:
			draw_line(a.decoy+Vector2(-24,-12+i*5),a.decoy+Vector2(24,-12+i*5),hue,1.5)
	if b.has_effect("medic") or b.has_effect("airdrop"):
		var p := c + Vector2(-48,-76+sin(now*5)*5)
		draw_circle(p,15,Color(ArtUI.INK,.88))
		draw_line(p-Vector2(8,0),p+Vector2(8,0),Color("#88ecba"),4)
		draw_line(p-Vector2(0,8),p+Vector2(0,8),Color("#88ecba"),4)
		draw_dashed_line(p,c,Color("#91ffd2",.63),2,6)
	if b.has_effect("vortex"):
		var at := Vector2(b._vortex_x,b.terrain.get_surface_y(b._vortex_x)-15)
		if b.terrain.soil:
			at.y=b._vortex_y-15
		for i in 5:
			var angle := i*1.25+now*5
			draw_arc(at,71,angle,angle+0.78,14,Color("#c79bff"),4,true)
	if b.has_effect("scan"):
		draw_arc(a.target_lead,25,0,TAU,30,hue,2,true)
		draw_dashed_line(b.enemy_tank.get_hit_center(),a.target_lead,hue,1.6,8)
		if not a.fire_solution.is_empty():
			var sol := a.fire_solution
			var hint := "%s  %.1f°    /    %d%%"%["→" if sol.angle<=90 else "←",minf(sol.angle,180-sol.angle),roundi(sol.power*100)]
			var origin := b.camera.position+Vector2(935,115)
			draw_rect(Rect2(origin,Vector2(235,36)),Color(ArtUI.INK,.87))
			draw_string(ArtUI.font("bold"),origin+Vector2(4,24),"火控   "+hint,HORIZONTAL_ALIGNMENT_CENTER,227,16,hue)
	if b.has_effect("radar"):
		var row := 0
		for target in b.tanks:
			if not target.is_alive() or target.is_player:
				continue
			var gap := target.position.x-t.position.x
			var sidebar := b.camera.position+Vector2(1013,163+row*36)
			draw_rect(Rect2(sidebar,Vector2(239,33)),Color(ArtUI.INK,.91))
			var txt:String = "%s  %s  %dm     %d / %d"%[Frontier.ROLES[target.role],"→" if gap>0 else "←",roundi(absf(gap)/10),target.hp,target.max_hp]
			draw_string(ArtUI.font("bold"),sidebar+Vector2(7,22),txt,HORIZONTAL_ALIGNMENT_CENTER,225,16,hue)
			row+=1
	if a.rounds_left>0:
		draw_line(a.strike_point,Vector2(a.strike_point.x,0),Color(ArtUI.GOLD,.8),3,true)
	for e:TankUnit in b.brains:
		var brain:Dictionary = b.brains[e]
		if e.is_alive() and brain.lock > 0:
			var pt:Vector2 = brain.target
			var danger := Color("#ff785d")
			draw_arc(pt,39+brain.lock*24,0,TAU,34,Color(danger,.7),1.8,true)
			var progress:=clampf(1.-brain.lock/float(brain.get("lock_total",1.2)),0.,1.)
			if progress>0.: draw_arc(e.get_muzzle_position(),13,0,TAU*progress,33,danger,3,true)
