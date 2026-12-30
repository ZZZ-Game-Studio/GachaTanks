class_name TrackContact
extends RefCounted


const LINKS := 7
const TRAVEL := 4.0
const MAX_PITCH := .55
const BEND := PI/15.0
const STEP := 3.0
const PULL_RATE := 66.0
const FALL := 680.0
const DRAG_LIMIT := 22.0

var unit: TankUnit
var field: SoilField
var half: int
var height: int
var foot := PackedFloat32Array()
var knots := PackedInt32Array()
var _floors := PackedInt32Array()
var _ceilings := PackedInt32Array()
var _trial := PackedFloat32Array()
var _flex := PackedFloat32Array()
var _a := 0.0
var _support := 0.0
var _min_y := 0.0
var _stamp := -1
var _last := Vector2.INF


var _open_support:=PackedInt32Array()
var sliding := 0.0
var _tip_speed := 0.0
var _overhang := 0
var grounded := false
var pulling := 0
var _pulled := false
var hitch:=Vector2i(-1,-1)
var _grip := 0.0
var _side := 0
var _locked := false
var _drag := 0.
var _powered := false
var _step_limit := -INF
var max_gap := 0.0
var rigid_gap := 0.0
var bend := 0.0
var travel := 0.0
var slope := 0.0
var linked := false
var contact_count := 0
var carried := 0.0
var climbed := 0.0

func mount(t: TankUnit, geo: SoilField) -> void:
	unit = t
	field = geo
	var k := t.hull_scale*t.scale.x
	half = roundi(TankUnit.HULL_HALF_W*k)
	height = ceili(TankUnit.HULL_HEIGHT*k)
	var span := half*2
	foot.resize(span+1)
	_trial.resize(span+1)
	_floors.resize(span+1)
	_ceilings.resize(span+1)
	for j in LINKS+1:
		knots.append(roundi(span*j/float(LINKS)))
	_flex.resize(LINKS+1)
	place_on_top()

func begin_tick() -> void:


	_step_limit=unit.position.y-STEP

func lift_budget() -> float:


	if not grounded or pulling:
		return 0.
	return clampf(unit.position.y-_step_limit,0.,1.)

func place_on_top() -> void:
	_step_limit = -INF
	_tip_speed = 0.0
	sliding = 0
	_pulled = false
	var x := roundi(unit.position.x)
	for i in foot.size():
		_floors[i] = field.land._surface_cache[x+i-half]
		_ceilings[i] = -4096
	_solve()
	_accept(_support)
	grounded = true
	_stamp = -1
	_grip = 0.0
	_side = 0
	pulling = 0

func place_in_gap(at:Vector2, snap:bool) -> bool:


	var old := unit.position
	unit.position = at
	if not _read(roundi(at.x)):
		unit.position = old
		return false
	_solve()
	if _min_y>_support+.001 or (not snap and at.y<_min_y-STEP):
		unit.position=old
		return false
	var y:=_support if snap else clampf(at.y,_min_y,_support)
	_accept(y)
	_step_limit=-INF
	grounded = y>=_support-.001
	_stamp = -1
	pulling=0
	_pulled=false
	_tip_speed=0.
	_grip=0.
	sliding=0.
	unit.queue_redraw()
	return true

func base_at(x: int) -> float:
	return unit.position.y+foot[clampi(x-roundi(unit.position.x)+half,0,2*half)]

func roof_at(x: int) -> int:

	var d := absi(x-roundi(unit.position.x))
	var cab := clampi(half-d-2,2,8)
	return floori(base_at(x))-height-cab

func _read(x: int) -> bool:

	var heights:=field.land._surface_cache
	var base:=unit.position.y
	for i in foot.size():
		var col:=x+i-half
		var y:=floori(base+foot[i])-height/2
		if col>=0 and col<heights.size() and y<heights[col]:
			_ceilings[i]=-4096
			_floors[i]=heights[col]
			continue
		var p:=field.corridor(col,y)
		if p.y-p.x<height:
			return false
		_ceilings[i] = p.x
		_floors[i] = p.y
	return true

func _solve() -> void:


	var high := _floors[0]
	for y in _floors:
		high = mini(high,y)
	var cap := high+half+5
	var dot := 0
	for i in foot.size():
		dot += (i-half)*mini(_floors[i],cap)
	_a = clampf(dot*3.0/(half*(half+1)*(half*2+1)),-tan(MAX_PITCH),tan(MAX_PITCH))
	var lowest := -INF
	var highest := INF
	for i in foot.size():
		var r := _floors[i]-(i-half)*_a
		lowest = maxf(lowest,r)
		highest = minf(highest,r)
	rigid_gap = lowest-highest


	var center := (highest+lowest)*.5
	var factor := minf(1.0,2*TRAVEL/maxf(rigid_gap,.00001))
	var prev := 0.0
	for j in LINKS+1:
		var i := knots[j]
		_flex[j] = _floors[i]-(i-half)*_a-center
		if j:
			var d := (_flex[j]-_flex[j-1])/(i-knots[j-1])
			if j>1:
				factor = minf(factor,BEND/maxf(.000001,absf(d-prev)))
			prev = d
	_fit(factor)

	if max_gap > rigid_gap+.0001 or _min_y>_support+.001:
		_fit(0.0)
	if _min_y>_support+.001:

		_retain()

func _fit(factor: float) -> void:
	_support = INF
	_min_y = -INF
	var worst := -INF
	travel = 0
	bend = 0
	var prev := 0.0
	for j in LINKS:
		var l := knots[j]
		var r := knots[j+1]
		var dl := _flex[j]*factor
		var dr := _flex[j+1]*factor
		var angle := atan(_a+(dr-dl)/(r-l))
		if j:
			bend = maxf(bend,absf(angle-prev))
		prev = angle
		travel = maxf(travel,maxf(absf(dl),absf(dr)))
		for i in range(l,r+int(j==LINKS-1)):
			_trial[i] = _a*(i-half)+lerpf(dl,dr,float(i-l)/(r-l))
			var offset := _floors[i]-_trial[i]
			_support = minf(_support,offset)
			_min_y = maxf(_min_y,_ceilings[i]+height-_trial[i])
			worst = maxf(worst,offset)
	max_gap = worst-_support

func _retain() -> void:
	_support = INF
	_min_y = -INF
	_a = slope
	var worst := -INF
	for i in foot.size():
		_trial[i] = foot[i]
		var offset := _floors[i]-foot[i]
		_support = minf(_support,offset)
		_min_y = maxf(_min_y,_ceilings[i]+height-foot[i])
		worst = maxf(worst,offset)
	max_gap = worst-_support

func _accept(y: float) -> void:
	unit.position.y = y
	slope = _a
	unit._body_tilt = atan(slope)
	linked = true
	contact_count = 0
	for i in foot.size():
		foot[i] = _trial[i]
		if _floors[i]-foot[i]-y<1.1:
			contact_count+=1


	_overhang = 0
	if _floors[half]-foot[half]-y>mini(height,half):
		var left := 2*half
		var right := 0
		for i in foot.size():
			if _floors[i]-foot[i]-y<STEP:
				left = mini(left,i)
				right = maxi(right,i)
		if left>half+2:
			_overhang = -1
		elif right<half-2:
			_overhang = 1

func _translate(x: float, passive: bool) -> bool:
	if roundi(x)==roundi(unit.position.x):
		unit.position.x = x
		return true
	if not _read(roundi(x)):
		return false
	if pulling:


		var nose := 0 if pulling<0 else 2*half
		if _ceilings[nose]>0:
			var start := roundi(x)+pulling*half
			var probe := floori(unit.position.y+foot[nose])-height/2
			for offset in range(1,5):
				var lane := field.corridor(start+offset*pulling,probe)
				if lane.y-lane.x<height+4:
					return false
	_retain()
	var y := unit.position.y

	var step := STEP if not passive else 1.5
	var limit:=maxf(y-step,_step_limit)
	if _min_y>_support+.001 or _min_y>y+step or _support<limit:
		return false
	if (grounded or pulling) and unit._vel.y>=0:
		_solve()
		if _support<limit or _support>y+step or _min_y>y+step:
			_retain()
		if _support-y<=step:
			_accept(_support)
			grounded = true
		else:
			grounded = false
	else:
		if _support<y-.001 or y<_min_y-.001:
			return false
	unit.position.x = x
	return true

func _shift(dx: float, passive: bool) -> float:
	var initial := unit.position.x
	var goal := clampf(initial+dx,TankUnit.WORLD_MARGIN,field.land.world_width-TankUnit.WORLD_MARGIN)
	var cx := roundi(initial)
	var target := roundi(goal)
	var side := signi(target-cx)
	_locked = false
	while cx!=target:
		cx += side
		if not _translate(goal if cx==target else float(cx),passive):
			_locked = true
			break
	if not _locked:
		unit.position.x = goal
	var step := unit.position.x-initial
	unit._wheel_phase += step*.25
	if step:
		unit.queue_redraw()
	return step

func push(dx: float) -> bool:
	return absf(_shift(dx,true)-dx)<.0005

func drive(dir: float, speed: float, dt: float) -> bool:
	_powered = true
	var side := int(signf(dir))
	var incline := maxf(0.0,-slope*side)
	var dx := dir*speed*dt/(1.0+incline*(.4 if unit.extra_grip else 1.25))
	field.shed(unit,side)
	var step := _shift(dx,false)
	if _locked and grounded and unit._vel.y>=0 and side and not pulling:
		field.plough(unit,side)
	unit.fuel = maxf(0.0,unit.fuel-absf(step)*.65)
	if side!=_side:
		_grip = 0
		_side = side
	var nose := roundi(unit.position.x)+side*(half+1)
	var wall := _locked or field.anchor(nose,floori(base_at(nose)-STEP),height)


	if _locked and _overhang==-side and grounded and not pulling:
		_powered=false
		_grip=0.
		return absf(step)>.0001
	if wall and field.allow_winch and (grounded or pulling==side) and unit._vel.y>=0 and unit.fuel>.5:
		_grip += dt
		if _grip>.14 or pulling==side:
			if _haul(side,dt):
				return true
	elif absf(step)>.0001 and pulling==0:
		_grip = 0
	return absf(step)>.0001

func _haul(side: int, dt: float) -> bool:

	var x := roundi(unit.position.x)
	var nose := x+side*(half+1)
	var h := floori(base_at(nose))
	if not pulling:


		var lower:=field.corridor(nose,h+int(STEP))
		if lower.x>0 and lower.x<=h+int(STEP) and lower.y-lower.x>=height and h<lower.x+height:
			return false
	var contact:=field.hook(nose,h,height,side,5 if pulling==side else 1)
	if contact.x<0 and (_grip>.25 or pulling==side):
		contact=field.backed_hook(nose,h,height,side,pulling==side)
	if contact.x<0:
		return false
	if not _read(x):
		return false
	_retain()


	if _min_y>0:
		var at := ceili(_min_y+foot[0 if side<0 else -1])
		var entry := field.corridor(nose,at-height/2)
		if entry.y<at or entry.x>at-height:
			return false
	var dy := minf(PULL_RATE*dt*(1.25 if unit.extra_grip else 1.0),unit.position.y-maxf(_min_y,_step_limit))
	if dy<.001:
		return false
	unit.position.y -= dy
	unit.fuel = maxf(0.0,unit.fuel-dy*.24)
	unit._wheel_phase += side*dy*.25
	unit._vel.y = 0.0
	_pulled = true
	grounded = false
	pulling = side
	hitch = contact
	climbed += dy
	unit.queue_redraw()
	return true

func add_flux(n: float) -> void:
	_drag+=n

func _airborne(dt: float) -> void:
	unit._vel.y+=FALL*dt
	unit.position.y=minf(_support,unit.position.y+unit._vel.y*dt)
	unit._is_falling=true
	unit.queue_redraw()

func settle(dt: float) -> bool:
	var u := unit
	if u.buried:


		var supported := true
		if _read(roundi(u.position.x)):
			_retain()
			supported = _support<=u.position.y+STEP
		if not supported:
			grounded = false
			_stamp = -1
			u._vel.y = maxf(0.,u._vel.y)
			_airborne(dt)
			return true
		u._vel = Vector2.ZERO
		u._is_falling = false
		_pulled = false
		pulling = 0
		_powered = false
		sliding = 0
		_tip_speed = 0.0
		_grip = 0
		_drag = 0
		_stamp = -1
		return false
	if absf(u._vel.x)>4.0:
		var clear := push(u._vel.x*dt)
		u._vel.x *= pow(.18,dt) if clear else 0.0
		if absf(u._vel.x)<=4.0:
			u._vel.x = 0


	if grounded and _overhang and not _powered and u._vel.y>=0:
		_tip_speed = move_toward(_tip_speed,_overhang*72.,FALL*dt)
		_shift(_tip_speed*dt,true)
		if _locked:
			_tip_speed = 0.
	else:
		_tip_speed = 0.


	if grounded and u._vel.y>=0.:


		var resistance:=foot.size()*(.075 if absf(sliding)>.5 else .12)/sqrt(1.+slope*slope)
		var net:=signf(_drag)*maxf(0.,absf(_drag)-resistance)
		sliding=clampf(sliding+net*.17,-DRAG_LIMIT,DRAG_LIMIT)
	_drag = 0

	if absf(sliding)>.5 and grounded:
		var distance := _shift(sliding*dt*(.32 if _powered else 1.),true)
		carried += distance
		sliding = sliding*exp(-dt*6.) if not _locked else 0.0
	else:
		sliding = 0.0
	if not _powered:
		_grip = 0.0
	_powered = false
	if _pulled and u._vel.y>=0:
		_pulled = false
		u._is_falling = false
		_stamp = -1
		return false
	_pulled = false
	if pulling:
		pulling = 0
		_grip = 0
		u.queue_redraw()
	if grounded and u._vel.y==0 and _stamp>=0 and _last==u.position:
		var same:=_stamp==field.version
		if not same and not _open_support.is_empty():


			var left:=roundi(u.position.x)-half
			same=_open_support==field.land._surface_cache.slice(left,left+foot.size())
		if same:
			_stamp=field.version
			u._is_falling=absf(u._vel.x)>4.0
			return u._is_falling
	if not _read(roundi(u.position.x)):

		u._vel = Vector2.ZERO
		grounded = false
		u._is_falling = false
		return false
	_retain()
	var y := u.position.y
	if u._vel.y<0 or _support>y+STEP:
		u._vel.y += FALL*dt
		var new_y := y+u._vel.y*dt
		if new_y<_min_y:
			new_y = _min_y
			u._vel.y = 0.0
		if new_y<_support-.001:
			u.position.y = new_y
			grounded = false
			u._is_falling = true
			u.queue_redraw()
			return true
		y = _support
	var from := _support
	_solve()
	var limit:=minf(STEP,maxf(0.,from-_step_limit)) if _support<from else STEP
	var easing:=absf(_support-from)>limit
	if easing:


		var mix := limit/absf(_support-from)
		_a = lerpf(slope,_a,mix)
		_support = INF
		_min_y = -INF
		var low := -INF
		for i in foot.size():
			_trial[i] = lerpf(foot[i],_trial[i],mix)
			_support = minf(_support,_floors[i]-_trial[i])
			_min_y = maxf(_min_y,_ceilings[i]+height-_trial[i])
			low = maxf(low,_floors[i]-_trial[i])
		max_gap = low-_support
	if _min_y<=_support+.001:
		_accept(_support)
	grounded = true
	u._vel.y = 0.0
	u._is_falling = absf(u._vel.x)>4
	_stamp = -1 if easing else field.version
	_open_support.clear()
	if not easing and _ceilings.count(-4096)==foot.size():
		_open_support=_floors.duplicate()
	_last = u.position
	u.queue_redraw()
	return u._is_falling

func draw_track() -> void:
	if not grounded:
		return
	var path := PackedVector2Array()
	for i in knots:
		path.append(Vector2(i-half,foot[i]-.8)/unit.scale.x)
	unit.draw_polyline(path,Color(.022,.043,.068,.87),2.4,true)
	var teeth:=PackedVector2Array()
	var pitch:=Vector2(1.6,slope*1.6)
	for i in range(1,2*half,4):
		var p := Vector2(i-half,foot[i]-.7)/unit.scale.x
		teeth.append(p)
		teeth.append(p+pitch)
	unit.draw_multiline(teeth,Color("#96abaf"),.8,true)

func draw_winch() -> void:
	if not pulling:
		return
	var side := pulling


	if hitch.x<0 or not SoilField.holds_hook(field.land.grid[hitch.y*field.land.cols+hitch.x]):
		return
	var end := Vector2(hitch)-unit.position
	var k:=unit.scale.x
	var a := Vector2(side*half*.7,foot[0 if side<0 else 2*half]-height*.38)/k
	var b := end/k
	var trim := Color("#162132")
	var amber := Color("#ffbc56")
	unit.draw_line(a,b,trim,4.2,true)
	unit.draw_line(a,b,amber,1.6,true)
	unit.draw_circle(a,3.4,trim)
	unit.draw_circle(a,2,amber)
	unit.draw_line(b+Vector2(-side*3,2),b+Vector2(side*5,-2),trim,5,true)
	unit.draw_line(b+Vector2(-side*3,2),b+Vector2(side*5,-2),amber,2.5,true)
	var t := fposmod(unit._wheel_phase*side*.19,1.)
	for j in 3:
		var q := a.lerp(b,(j+t)/3.)
		unit.draw_circle(q,1.3,Color("#fff9d6"))

func draw_cover() -> void:


	var k := unit.scale.x
	var origin := roundi(unit.position.x)
	var lower := Color("#75422b")
	var grain := Color("#e9b864")
	var glint := Color("#ffdc89")
	var below := PackedVector2Array()
	for i in foot.size():
		var x := i-half
		var row := roof_at(origin+x)
		var roof := float(row)-unit.position.y
		var edge := absf(float(x)/half)
		var base := foot[i]
		var col := origin+x
		var depth := 0
		while row>depth and depth<22 and (field.land.grid[(row-depth-1)*field.land.cols+col]&7)==Terrain2D.Mat.SAND:
			depth+=1
		var seed_value := (i*211+17*i*i)%47
		var noise := seed_value/47.
		var dot := 1.3*sin(i*.56)+1.6*noise
		var panel := clampf(depth/16.,0.,1.)
		var c := grain.lerp(lower,.25+.28*noise)
		if depth>0:
			var fringe := minf(base,roof+panel*(5.+edge*6.)+dot)
			unit.draw_rect(Rect2(Vector2(x,roof-1.)/k,Vector2(1.04,fringe-roof+1.)/k),c)
			if i%3==1:
				unit.draw_line(Vector2(x,fringe-2)/k,Vector2(x,fringe)/k,glint,1./k)
		var pile := mini(unit.cover_depth,19)*(.24+.36*edge)
		var surface := maxf(roof+2,base-pile+dot*.84-2.*cos(i*.24))
		below.append(Vector2(x,surface)/k)
		unit.draw_rect(Rect2(Vector2(x,surface)/k,Vector2(1.04,base-surface+1.)/k),c.darkened(.14))
		if noise>.6:
			unit.draw_line(Vector2(x,surface)/k,Vector2(x,surface+1.4)/k,grain,1./k)
	unit.draw_polyline(below,Color(glint,.72),1.,true)
