class_name DriverDoll
extends Control


const ART:=preload("res://scripts/DriverArt.gd")
const INK:=Color("#191529")
const PALE:=Color("#fff7f2")
const GOLD:=Color("#ffd684")
const C:=Vector2(80,80)
const HEAD:=Vector2(80,76)
const FLIP:=Transform2D(Vector2.LEFT,Vector2.DOWN,Vector2(160,0))
const DURATION:={"fire":.47,"hit":.58,"shield":.85,"boost":.64,"skill":.75,"ultimate":1.1}


class Pose:
	var wave:=0.
	var fire:=0.
	var hit:=0.
	var boost:=0.
	var skill:=0.
	var win:=0.
	var loss:=0.
	var idle:=0.
	var steer:=0.
	var jolt:=0.
	var aim:=0.
	var doze:=0.

var _pose:=Pose.new()
var wind:=0.

var _pilot_id:=""
var _costumed:=false
var _art:Dictionary
var _motion:="idle"
var _action:=""
var _elapsed:=0.
var _clock:=0.
var _lean:=0.
var _run:=0.
var _accent:Color
var _coat:Color
var _base:Transform2D
var _doll:Transform2D
var _brake:=Vector2.ZERO
var _sway:=Vector2.ZERO
var _manner:=""
var _kind:=""
var _phase:=0.

func _init() -> void:
	size=Vector2(155,155)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func setup(pilot:Dictionary) -> void:
	wind=0.
	_pilot_id=str(pilot.get("id",""))
	_costumed=is_inside_tree() and PilotSkin.equipped(get_node("/root/ProfileStore"),_pilot_id)
	_art=ART.make(pilot,PilotSkin.COLLECTION[_pilot_id] if _costumed else {})
	if _art.is_empty():
		queue_redraw()
		return
	_accent=_art.accent
	_coat=_art.coat
	_manner=_art.manner
	_kind=_art.profile
	_motion="idle"
	_action=""
	_elapsed=0.
	_phase=float(absi(_pilot_id.hash())%300)/100.
	_clock=.24+_phase
	_lean=0.
	_run=0.
	_brake=Vector2.ZERO
	_sway=Vector2.ZERO
	queue_redraw()

func react(event:String) -> void:
	if event in ["idle","move","charge"]:

		if _motion=="move" and event!="move":
			_brake.y=22.*_run
			_sway.y-=13.*_run
		_motion=event
	elif event in ["win","lose"] or (DURATION.has(event) and _action not in ["win","lose"]):
		_action=event
		_elapsed=0.
		match event:
			"fire": _sway.y=23.
			"hit": _sway.y=-29.
			"boost": _sway.y=17.
			"win","lose":
				_motion="idle"
				_brake=Vector2.ZERO
		queue_redraw()


static func _spring(v:Vector2,dt:float,drag:float,freq:float) -> Vector2:
	var a:=cos(freq*dt)
	var b:=sin(freq*dt)/freq
	return exp(-drag*dt)*Vector2(v.x*(a+drag*b)+v.y*b,v.y*(a-drag*b)-v.x*b*(drag*drag+freq*freq))

func _process(delta:float) -> void:
	if not is_visible_in_tree() or _art.is_empty(): return
	_clock+=delta
	_elapsed+=delta
	if DURATION.has(_action) and _elapsed>=DURATION[_action]:
		_action=""
	var clear:=_action not in ["win","lose"]
	_lean=move_toward(_lean,1. if _motion=="charge" and clear else 0.,delta*3.5)
	_run=move_toward(_run,1. if _motion=="move" and clear else 0.,delta*5.)
	if not _brake.is_zero_approx(): _brake=_spring(_brake,delta,10.,16.)
	if not _sway.is_zero_approx(): _sway=_spring(_sway,delta,6.5,13.)
	queue_redraw()

static func _at(pivot:Vector2, shift:Vector2, angle:float=0.) -> Transform2D:
	return Transform2D(angle,pivot+shift)*Transform2D(0.,-pivot)

func _part(key:String, pose:Transform2D) -> void:
	draw_set_transform_matrix(_doll*pose)
	draw_texture_rect(_art[key],ART.PARTS[key],false)

func _sample(m:Pose) -> void:
	var u:=clampf(_elapsed/float(DURATION.get(_action,1.)),0.,1.)
	m.wave=sin(PI*pow(u,.77))
	m.fire=sin(PI*pow(u,.44))*(1.-u) if _action=="fire" else 0.
	m.hit=m.wave if _action=="hit" else 0.
	m.boost=m.wave if _action=="boost" else 0.
	m.skill=smoothstep(0.,.28,u)*(1.-smoothstep(.63,1.,u)) if _action in ["skill","ultimate","shield"] else 0.
	m.win=smoothstep(0.,.3,_elapsed) if _action=="win" else 0.
	m.loss=smoothstep(0.,.43,_elapsed) if _action=="lose" else 0.
	m.steer=sin(_clock*6.)*_run
	m.jolt=sin(_elapsed*40.)*m.hit
	m.aim=smoothstep(.44,1.,_lean)*(1.-maxf(m.hit,maxf(m.skill,m.win)))
	var rest:=fposmod(_clock+_phase,5.7)
	m.idle=sin(PI*rest/.82)*(1.-_run)*(1.-_lean) if _action=="" and rest<.82 else 0.
	m.doze=0.
	if _art.has("leaf") and _motion=="idle" and _action=="":
		var noon:=fposmod(_clock,5.7)
		m.doze=smoothstep(.12,1.1,noon)*(1.-smoothstep(2.6,3.1,noon))*(1.-_run)*(1.-_lean)

func _draw() -> void:
	if _art.is_empty(): return
	var zoom:=minf(size.x,size.y)/160.
	_base=Transform2D(0.,Vector2.ONE*zoom,0.,size*.5-C*zoom)
	var m:=_pose
	_sample(m)
	var bounce:=sin(_clock*21.)*_run
	var breath:=sin(_clock*2.65)
	var lift:=absf(sin(_clock*6.))*m.win*(.95 if _kind in ["scout","cadet"] else .37)
	var heavy:=_kind=="veteran"
	var pitch:=-m.fire*(.083 if heavy else .14)+.029*m.steer+.061*m.jolt+.083*_brake.x
	_doll=_base*_at(Vector2(80,125),Vector2(m.jolt*1.2,bounce+m.fire+2.*m.boost),pitch*.16)
	_part("seat",Transform2D.IDENTITY)
	if _art.has("pennant"): _pennant()
	var torso:=Vector2(m.steer*1.7+m.jolt*3.-m.fire*3.+_brake.x*2.,breath+_lean*2.+m.hit*3.+m.loss*4.-lift*3.)
	var shift:=torso+Vector2(m.steer+m.hit*3.,bounce+breath*.52+_lean*1.6+_brake.x*3.+m.boost*2.-m.fire*4.+m.loss*2.-lift*2.)
	var tilt:=-.075 if _manner in ["barrage","radio"] else -.032
	var glance:=m.idle*(.046 if _manner=="radio" else .024)
	var turn:=tilt+glance+.023*sin(_clock*1.82)+pitch+.091*m.hit+.074*lift+.147*m.loss-.058*m.skill
	var head:=_at(HEAD,shift+Vector2(-2.,3.2)*m.doze,turn-.126*m.doze)
	_hair(head,m)
	_part("suit",_at(Vector2(80,117),torso*.65,turn*.35))
	for s in [-1.,1.]:
		var kick:float=(sin(_clock*11.)*_run-sin(_clock*8.)*m.win)*s
		var leg:=_at(Vector2(66,117),Vector2(0,-kick*1.3),-.075*kick+.18*m.boost-.13*m.fire)
		_part("leg",leg if s<0 else FLIP*leg)
	_part("face",head)
	_expression(head,m)
	_part("front",head)
	if _art.has("lock"):
		_part("lock",head*_at(Vector2(83,20),Vector2.ZERO,.017*sin(_clock*3.)-_sway.x*.074))
	if _art.has("lens"):
		for s in [-1.,1.]:
			var swing:=_at(Vector2(40,76),Vector2.ZERO,.08*sin(4.*_clock)+_sway.x*.32)
			_part("drop",head*(swing if s<0 else FLIP*swing))
		_part("lens",head*Transform2D(-.08*(1.-m.aim),Vector2(62,39+23*m.aim)))
	_instruments(m)
	for s in [-1.,1.]:
		_arm(s,head,torso,m)
	_effects(m,head)

func _flag_pose(pin:Vector2) -> Transform2D:

	var gust:=clampf(wind*.2,-1.,1.)
	var wave:=sin(_clock*5.6+sin(_clock*3.4)*(absf(gust)+_run))
	var drift:=gust*(.211+.044*wave)+.023*wave
	return Transform2D(Vector2.RIGHT,Vector2(drift,1.-.092*absf(drift)),pin)

func _pennant() -> void:
	var pin:=Vector2(126.+_sway.x,18.)
	var foot:=Vector2(123,92)
	draw_set_transform_matrix(_doll)
	draw_line(foot,pin-Vector2(0,5),INK,4.6,true)
	draw_line(foot,pin-Vector2(0,5),GOLD,2.3,true)
	ArtUI.dot(self,pin-Vector2(0,5),3.8,INK)
	ArtUI.dot(self,pin-Vector2(0,5),2.6,GOLD)
	_part("pennant",_flag_pose(pin+Vector2(2,0)))
	draw_set_transform_matrix(_doll)
	draw_line(pin,pin+Vector2(24,0),INK,4.3,true)
	draw_line(pin,pin+Vector2(24,0),GOLD,2.,true)

func _hair(head:Transform2D,m:Pose) -> void:
	if not _art.has("tail"): return
	for s in [-1.,1.]:
		if s>0 and _art.cut in ["pony","topknot"]: break
		var pivot:=Vector2(49,25) if _art.cut in ["twin","buns","pony"] else Vector2(50,46)
		var angle:float=sin(_clock*3.1+.6*s)*.035+_run*.042*sin(_clock*12.+s)+m.boost*.056+s*_sway.x*.105
		if _art.cut in ["buns","topknot"]: angle*=.17
		_part("tail",head*(FLIP if s>0 else Transform2D.IDENTITY)*_at(pivot,Vector2.ZERO,angle))

func _expression(head:Transform2D,m:Pose) -> void:
	var gruff:=_kind=="veteran"
	var lively:=_kind in ["cadet","scout"]
	var focus:=maxf(_lean,maxf(m.skill*.7,m.fire))
	var blink:=fmod(_clock,3.62+_phase*.24)
	var lid:=smoothstep(.02,.086,absf(blink-.09))*(1.-m.doze)
	var wink:=_manner=="radio" and (m.skill>.39 or m.win>.35 or m.idle>.91)
	var is_happy:=m.win>.4 and lively and not wink
	for s in [-1.,1.]:
		var p:=Vector2(80.+s*18.,61. if gruff else 62.)
		var closed:bool=m.hit>.29 or is_happy or m.loss>.46 or (wink and s<0)
		var width:=1.0+m.boost*.09
		var height:=lid*(1.+m.boost*.13-focus*.13)
		if not closed and height>.18:
			var pitch:float=s*(-.095*(focus+m.win*.18))
			_part("eye",head*Transform2D(pitch,Vector2(-s*width,height),0.,p+Vector2(0,1.-height)))
		draw_set_transform_matrix(_doll*head)
		var inner:=Vector2(-s*9.,0)
		if closed or height<=.18:
			if m.hit>.29:
				draw_polyline(PackedVector2Array([p-inner+Vector2(0,-5),p+inner,p-inner+Vector2(0,5)]),INK,2.7,true)
			elif is_happy or wink:
				draw_arc(p+Vector2(0,6),9.,PI+.34,TAU-.34,14,INK,2.85,true)
			else:
				draw_arc(p+Vector2(0,-6),9.,.36,PI-.36,14,INK,2.15,true)
		var tilt:=focus*.13-m.loss*.28-m.boost*.08
		var z:=p+Vector2(0,(-9.6 if gruff else -12.)-m.boost*1.4+m.loss*1.1)
		if s>0: z.y-=m.idle*(2. if gruff else 1.)
		if gruff and s>0.: z.y-=1.3
		var arch:=tilt+(.19 if gruff else -.035)
		_part("brow",head*Transform2D(-s*arch,Vector2(-s,1),0.,z))
		if m.loss>.45 and not gruff:
			draw_set_transform_matrix(_doll*head)
			var tear:=p-inner*.84+Vector2(0,6+3.*sin(_clock*4.+s))
			ArtUI.dot(self,tear,2.65,Color("#77d9ff"))
			ArtUI.dot(self,tear+Vector2(.75,-.8),.94,PALE)
	var mouth:=head*Transform2D(-.035,Vector2(80,75 if gruff else 77))
	if m.hit>.25 or (m.fire>.2 and not lively):
		_part("grit",mouth)
	elif m.loss>.32:
		draw_set_transform_matrix(_doll*mouth)
		draw_arc(Vector2(0,6),6.,PI+.76,TAU-.76,12,Color("#703046"),1.6,true)
	elif m.doze>.2 or (_pilot_id=="com_startailor" and focus<.15):
		_part("smirk",mouth)
	elif gruff:
		if m.skill>.33 or m.win>.3 or m.fire>.15: _part("grin",mouth)
		else:
			draw_set_transform_matrix(_doll*mouth)
			draw_polyline(PackedVector2Array([Vector2(-12,2),Vector2(-9,1),Vector2(5,1),Vector2(12,-1),Vector2(15,-4)]),Color("#562528"),1.85,true)
			draw_line(Vector2(10,-1),Vector2(13,-3),PALE,1.3,true)
	elif _pilot_id=="com_shellcollector" and m.win<.4 and focus<.15:
		_part("resolve",mouth)
	elif m.boost>.26 or m.fire>.2 or (m.skill>.4 and _action!="shield") or is_happy or (lively and _lean<.4):
		_part("shout",mouth)
	elif _lean>.42 or (_kind=="captain" and m.win<.35):
		_part("resolve",mouth)
	else:
		_part("smirk",mouth)
	if _art.has("leaf"):
		_part("leaf",mouth*Transform2D(.24+.09*sin(_clock*3.1)+m.doze*.41,Vector2(3,0)))

func _instruments(m:Pose) -> void:
	draw_set_transform_matrix(_doll)
	for side in [-1.,1.]:
		var p:=Vector2(80+side*53.,122.)
		if _art.faction=="star":
			for j in 4:
				var a:float=2.+(2.+1.6*sin(_clock*(12. if _manner=="radio" else 5.)+j+side))*(1.+m.aim*.8)
				var src:=p+Vector2(j*2.8-3.6,4)
				draw_line(src,src+Vector2(side*a*.38,-a),_accent.lightened(j*.09),1.55,true)
		elif _art.faction=="wild":
			draw_arc(p,8.,_clock*3.,_clock*3.+2.2,12,_accent,1.7,true)
		if m.aim>.05:
			ArtUI.dot(self,Vector2(80+side*35.,144.),4.8+sin(_clock*11.)*1.5,Color(_accent,.38*m.aim))


func _arm(side:float,head:Transform2D,torso:Vector2,m:Pose) -> void:
	var left:=side<0.
	var ultimate:=_action=="ultimate"
	var hand:="hand"
	var rest:=Vector2(80+side*32.,110.)
	var grip:=rest+Vector2(-m.steer*3.+m.jolt*3.,side*m.steer*5.-m.fire*4.+m.boost*3.+m.loss*5.-_lean*1.6)
	var raised:=maxf(m.win,m.skill)
	var reach:=Vector2(80+side*53.,79.)
	var roll:=-side*.35
	if _action=="shield":
		reach=Vector2(80+side*9.,99.)
		roll=side*1.2
	elif _manner=="sight":
		if left:
			raised=maxf(smoothstep(0.,.44,_lean)*(1.-maxf(m.hit,m.skill)),m.win)
			reach=head*(Vector2(32,54) if m.win>.05 else Vector2(35,39+m.aim*23.))
			hand="salute"
			roll=.31 if m.win<.05 else -.12
		else:
			raised=m.skill
			reach=Vector2(136.,73. if ultimate else 88.)
			roll=.07
			hand="point"
	elif _manner=="barrage":
		if left:
			raised=m.skill if ultimate else 0.
			reach=Vector2(29.,82.)
		else:
			reach=Vector2(129.,65.+6.*sin(_elapsed*9.)*m.skill+9.*m.win)
		roll=side*.34
	elif _manner=="radio":
		if left or m.win>.01:
			reach=head*Vector2(26 if left else 138,66 if left else 58)
			if not left: hand="peace"
			roll=side*.26
		else:
			raised=m.skill if ultimate else 0.
			reach=Vector2(136,71.+6.*sin(_elapsed*17.))
			hand="point"
	elif _manner in ["concert","tea"]:

		raised=0. if left and _manner=="tea" else raised
		if left:
			hand="peace"
			reach=Vector2(24.,74.-6.*sin(_elapsed*13.))
		else:
			reach=head*Vector2(95.,94.) if _manner=="concert" else head*Vector2(84,90)
			roll=.51 if _manner=="concert" else .03
	elif _manner=="scan":
		raised=raised if not left else (m.skill if ultimate else 0.)
		hand="salute"
		roll=0.
		reach=head*Vector2(32. if left else 126.,54.)
	elif _manner=="frost":
		reach=Vector2(80.+side*51.,78.+8.*sin(_elapsed*4.+side))
		roll=-side*.18
		hand="salute"
	elif _manner=="seal":
		reach=Vector2(68. if left else 93.,94. if left else 106.)
		roll=-1.27 if left else .1
		hand="salute"
	elif _manner=="drift":
		raised=raised if left else 0.
		hand="point"
		reach=Vector2(28.,80.)
		roll=-.7
	elif _manner=="box":
		var punch:=sin(_elapsed*18.+side*PI*.5)
		reach=Vector2(80.+side*48.,77.+punch*9.)
		roll=side*.21
	elif _manner=="medal":
		raised=0. if left else raised
		reach=Vector2(79.,96.)
		roll=1.3
	elif _manner in ["orrery","arcane","sun"]:
		reach=Vector2(80+side*(53.+sin(PI*m.skill)*6.),74.+8.*sin(_clock*4.+side))
		roll=side*.7
		if _manner=="sun":
			reach.y+=side*14.
			hand="salute"
	elif _manner in ["blade","xian","gust"]:
		if _manner=="gust":
			reach=Vector2(38.,92.) if left else Vector2(138.,69.)
			hand="point"
			roll=.21
		elif left:
			raised=m.win if m.win>0. else (m.skill if ultimate else 0.)
			reach=Vector2(66.,99.)
		else:
			reach=Vector2(121.,76.)
			roll=.2
			hand="salute"
	elif _manner in ["race","wild"]:
		reach=Vector2(80+side*55.,66.+side*7.*sin(_clock*9.))
		if not left: hand="peace"
	elif _manner=="iron":
		if left: raised=0.
		reach=Vector2(128.,69.)
	else:
		if left: raised=m.win
		hand="salute" if left else "point"
		reach=Vector2(31.,61.) if left else Vector2(132.,76.)
		roll=.1
	if m.win>.01:
		match _manner:
			"race","drift":
				raised=m.win if not left else 0.
				reach=head*Vector2(129.,59.)
				hand="peace"
				roll=.38
			"orrery","frost","seal":
				raised=m.win if left==(_manner!="seal") else 0.
				reach=Vector2(80.+side*55.,73.+2.*sin(_clock*4.))
				roll=1.05*side
				hand="salute"
			"blade","gust","sun":
				raised=m.win if left else 0.
				reach=Vector2(39.,64.)
				hand="salute"
				roll=-.4
			"medal","scan":
				raised=m.win if not left else 0.
				reach=head*Vector2(129.,54.)
				hand="salute"
				roll=-.09
			"box": reach=Vector2(80+side*41.,94.+3.*sin(_elapsed*6.))
			"concert":
				if left: raised=0.
	var wrist:=grip.lerp(reach,raised)
	var shoulder:=Vector2(80+side*22.,97.)+torso*.6
	var elbow:=shoulder.lerp(wrist,.55)+Vector2(side*(18.-raised*7.),9.)


	var upper:=elbow-shoulder
	var forearm:=wrist-elbow
	_part("upper",Transform2D(upper.angle()-PI*.5,Vector2(-side,upper.length()/22.),0.,shoulder))
	_part("cuff",Transform2D(forearm.angle()-PI*.5,Vector2(-side,forearm.length()/20.),0.,elbow))
	var hinge:=Vector2(80+side*33.,128.)
	var axis:=grip.lerp(rest,raised)-Vector2(0,7)-hinge
	_part("lever",Transform2D(axis.angle()+PI*.5,Vector2(1.,axis.length()/24.),0.,hinge))
	var rotation:=lerpf(-side*.1,roll,raised)
	if raised>.08 and not left:
		if _manner=="concert":
			_part("mic",Transform2D(-.62,Vector2.ONE*raised,0.,wrist))
		elif _manner=="tea":
			_part("cup",Transform2D(0.,Vector2.ONE*raised,0.,wrist+Vector2(-2,0)))
	_part(hand if raised>.39 else "hand",Transform2D(rotation,Vector2(-side,1),0.,wrist))
	if not left and _art.has("phial"):
		var cork:=(torso+Vector2(80,96)).lerp(wrist-Vector2(4,0),raised)
		var swing:=.13*sin(_clock*3.2)+_sway.x*.24+.28*raised
		_part("phial",Transform2D(swing,cork+Vector2(0,14).rotated(swing)))

func _star(p:Vector2, r:float, color:Color) -> void:

	if r < .55:
		return
	var a := PackedVector2Array()
	for j in 8:
		a.append(p+Vector2.UP.rotated(j*PI*.25)*r*(1. if j%2==0 else .28))
	draw_colored_polygon(a,color)

func _effects(m:Pose,head:Transform2D) -> void:
	draw_set_transform_matrix(_base)
	if _lean>.02:
		for side in [-1.,1.]:
			var p:=Vector2(80+side*33.,128.)
			ArtUI.dot(self,p,8.,Color(_accent,.26*_lean))
			draw_arc(p,8.,_clock*6.,_clock*6.+4.6,19,Color(PALE,_lean),1.2,true)
		if _manner=="sight":
			var shimmer:=.52+.48*cos(_clock*14.)
			_star(head*Vector2(73,33.+23.*m.aim),m.aim*(2.1+2.*shimmer),PALE)
	if _action=="shield" and m.skill>.01:
		ArtUI.dot(self,C,73.,Color(_accent,.12*m.skill))
		for i in 6:
			var a:=_clock*.84+i*PI/3.
			draw_arc(C,73.,a,a+.89,13,Color(_accent.lightened(.42),m.skill),2.6,true)
		return
	if m.boost>.01:
		for i in 6:
			var point:=Vector2(7+i%3*6+(134 if i>=3 else 0),73+sin(_clock*21.+i*4.)*36.)
			draw_line(point,point+Vector2(0,24.),Color(_accent,m.boost),2.2,true)
	if m.hit>.01:
		for i in 3:
			var p:=Vector2(26+54*i,15+cos(i+_clock*15.)*6.)
			_star(p,7.*m.hit,GOLD)
	var flash:=maxf(m.win,m.skill)
	if _action=="fire": flash=m.wave
	if flash<.02: return
	var tint:=_accent.lightened(.36)
	if _manner=="barrage": tint=_accent.lightened(.5) if _costumed else GOLD
	var bright:=Color(tint,flash)
	var bright_white:=Color(PALE,flash)
	var surge:=m.skill>.02 and _action=="ultimate"
	var reward:=m.win>.02
	if _manner=="barrage" and not reward:

		for i in (6 if surge else 2):
			var t:=(_elapsed-.068*i)/(.63 if surge else .42)
			if t<0. or t>1.: continue
			var s:=1. if i%2 else -1.
			var tip:=Vector2(80.+s*(44.+29.*t),93.-181.*t+209.*t*t)
			var axis:=Vector2.from_angle(t*12.+i)*5.
			draw_line(tip-axis,tip+axis,INK,6.4,true)
			draw_line(tip-axis,tip+axis,bright,4.1,true)
			draw_line(tip-axis*.75,tip+axis*.75,bright_white,1.05,true)
			draw_line(tip-axis-axis.orthogonal()*.5,tip-axis+axis.orthogonal()*.5,bright,1.8,true)
	elif _manner in ["radio","concert"] and _action!="fire":
		for i in (4 if surge else 2):
			var s:=1. if i%2 else -1.
			var t:=fposmod(_elapsed*1.33+i*.53,1.)
			var p:=Vector2(80.+s*(61.+5.*sin(t*TAU)),66.-40.*t)
			var color:=Color(tint if i%2 else Color("#ff82e9"),flash*sin(t*PI))
			ArtUI.dot(self,p,3.8,color)
			draw_polyline(PackedVector2Array([p+Vector2(2,0),p+Vector2(2,-12),p+Vector2(7,-9)]),color,2.4,true)
	elif surge and _manner in ["sight","scan"]:
		var p:=Vector2(136.,44.) if _manner=="sight" else Vector2(24.,50.)
		ArtUI.dot(self,p,16.,Color(_accent,m.skill*.2))
		for i in 4:
			var a:=_elapsed*3.+i*PI*.5
			draw_arc(p,14.,a,a+1.12,12,bright,2.,true)
			var n:=Vector2.from_angle(a)
			draw_line(p+n*9.,p+n*18.,bright_white,1.45,true)
		_star(p,6.*m.skill,PALE)
	elif (surge or reward) and _manner in ["orrery","sun","frost","seal"]:
		var p:=Vector2(24.,49.+4.*sin(_clock*3.))
		if _manner=="seal": p=Vector2(138.,71.)
		if _manner=="frost":
			for i in 6:
				var r:=Vector2.from_angle(_clock+i*PI/3.)
				draw_line(p,p+r*16.,bright,2.,true)
				draw_line(p+r*10.,p+r.rotated(.38)*14.,bright_white,1.5,true)
				draw_line(p+r*10.,p+r.rotated(-.38)*14.,bright_white,1.5,true)
		else:
			draw_arc(p,14.,_clock,_clock+5.9,30,bright,1.7,true)
			ArtUI.dot(self,p+Vector2.from_angle(_clock*4.)*14.,2.8,bright_white)
			_star(p,9.*flash,GOLD)
	elif surge and _manner in ["blade","gust","race","drift"]:
		for i in 3:
			var t:=clampf(_elapsed*1.9-i*.17,0.,1.)
			var p:=Vector2(113.+i*10.,95.-68.*t)
			draw_line(p,p+Vector2(10,-19),bright,3.,true)
			draw_line(p+Vector2(4,-1),p+Vector2(14,-20),bright_white,1.15,true)
	for i in (5 if surge or reward else 3):
		var p:=Vector2(17.+cos(i*4.+_clock)*8.+(124 if i%2 else 0),29.+i*21.+sin(_clock*4.+i)*6.)
		_star(p,flash*(4.+sin(i+_clock*8.)*2.6),PALE if i%2 else tint)
