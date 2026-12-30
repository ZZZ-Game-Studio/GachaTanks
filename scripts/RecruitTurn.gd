extends Control


signal completed
const Face = preload("res://scripts/RecruitFace.gd")
const Light = preload("res://scripts/RecruitLight.gd")
const FOIL = preload("res://assets/art/recruit/card.gdshader")
const MAX_DIMENSION := 896
var progress := 0.
var duration := 1.
var _start: Rect2
var _rank := 0
var _tone := Color.WHITE
var _lit := false
var _detail := 0.
var _center: Vector2
var _height := 0.
var _face := ShaderMaterial.new()
var _plate: TextureRect
var _under: Control
var _over: Control
var _fireflies: Array[Vector4] = []
var _cut := false
var _in_slot:=false

func _stamp(item: Dictionary, banner: String, front: bool) -> ViewportTexture:
	var sheet := SubViewport.new()
	sheet.disable_3d = true
	sheet.transparent_bg = false
	sheet.gui_disable_input = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	var h := 360 if _in_slot else (600 if OS.has_feature("mobile") else MAX_DIMENSION)
	sheet.size = Vector2i(roundi(h*.8),h)
	add_child(sheet)
	var face := Face.new()
	sheet.add_child(face)
	face.size = Vector2(400,500)
	face.scale = Vector2(sheet.size)/face.size
	face.setup(item,banner,front)
	return sheet.get_texture()

func begin(item: Dictionary, banner: String, start: Rect2, in_slot:=false) -> void:
	_in_slot=in_slot
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_start = start
	_rank = UIStyle.tier_rank(item.get("tier","common"))
	_tone = Face.foil_color(item.get("tier","common"))
	_detail = [.0,.37,.46,.66,.87,1.][_rank]
	duration = [.0,.72,.80,.99,1.43,2.15][_rank]
	if _in_slot: duration=.58+.27*_detail
	_under = _layer(false)
	_plate = TextureRect.new()
	_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_plate.stretch_mode = TextureRect.STRETCH_SCALE
	_plate.mouse_filter = MOUSE_FILTER_IGNORE
	_face.shader = FOIL
	_face.set_shader_parameter("gilt",_tone)
	_plate.material = _face
	_plate.texture = _stamp(item,banner,true)
	_face.set_shader_parameter("reverse_face",_stamp(item,banner,false))
	add_child(_plate)
	_over = _layer(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7839+_rank
	for i in roundi(274*_detail):
		_fireflies.append(Vector4(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
	if audio: audio.play_sfx("card_lift",-8.)
	_update_pose()

func _layer(near:bool) -> Control:
	var layer := Control.new()
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.material = Light.additive()
	layer.draw.connect(_draw_light.bind(layer,near))
	return layer

func _gui_input(event:InputEvent) -> void:
	if (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		if progress >= .46:_cut = true
		accept_event()

func _process(delta:float) -> void:
	if not is_visible_in_tree():return
	progress = minf(1.,progress+delta/duration)
	if _cut:progress=maxf(progress,.87)
	if progress >= 1.:
		set_process(false)
		hide()
		completed.emit()
		queue_free()
		return
	if not _lit and progress>=.39:
		_lit=true
		var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
		if audio: audio.play_sfx("gold_flip" if _rank>=4 else "star_chime", -6. if _rank>=4 else -12.)
	_update_pose()

func _update_pose() -> void:
	var t := progress
	var lift := smoothstep(0.,.19,t)
	var settle := smoothstep(.85,1.,t)
	var travel := lift*(1.-settle)
	var spin := smoothstep(.18,.485,t)
	_center = _start.get_center().lerp(size*.5,travel)
	_center.y -= sin(travel*PI)*(4. if _in_slot else 52.)+sin(t*PI*2.)*5.*travel
	var beat := exp(-pow((t-.455)*19.,2.))
	_height = lerpf(_start.size.y,size.y if _in_slot else minf(493.,size.y*.719),travel)*(1.+.067*beat)
	_plate.size=Vector2.ONE*(_height*1.587)
	_plate.position=_center-_plate.size*.5
	var overshoot := sin(smoothstep(.435,.67,t)*PI)*.115
	_face.set_shader_parameter("yaw",spin*PI+overshoot-.19*sin(smoothstep(.0,.26,t)*PI)+.042*sin(t*11.)*travel)
	_face.set_shader_parameter("pitch",-.18*sin(PI*smoothstep(0.,.48,t))+.057*travel*sin(t*13.))
	_face.set_shader_parameter("roll",-.113*sin(PI*smoothstep(0.,.454,t))+.042*travel*cos(16.*t))
	_face.set_shader_parameter("sweep",lerpf(-.85,1.36,fposmod((t+.034)*2.21,1.)))
	_face.set_shader_parameter("light",exp(-pow((t-.367)*29.,2.))*_detail)
	queue_redraw()
	_under.queue_redraw()
	_over.queue_redraw()

func _draw() -> void:
	var a := smoothstep(0.,.18,progress)*(1.-smoothstep(.85,1.,progress))
	draw_rect(Rect2(Vector2.ZERO,size),Color("#030916",a*.87))
	Light.glow(self,_center,_height*.98,Color("#112650",.65*a))

func _orbit_point(phase:float, radius:float, inclination:float, tilt:float) -> Vector2:
	var z := cos(inclination)*sin(phase)*radius
	var d := 1030./(1030.-z)
	return _center+Vector2(cos(phase),sin(phase)*sin(inclination)).rotated(tilt)*radius*d

func _orbit(c:Control, near:bool, ring:int, intensity:float, turn:float, tilt:float, radius:float) -> void:
	var line_color := _tone.lerp(Color("#ff6309") if _rank>=4 else Color("#f094ff"),.69)
	var start := 0. if near else PI
	var pitch := .24+.12*cos(progress*10.+ring*.9)
	var a := _orbit_point(start,radius,pitch,tilt)
	var count := 94
	var speed := 1. if ring==0 else .72
	for i in range(1,count+1):
		var phase := start+PI*float(i)/count
		var b := _orbit_point(phase,radius,pitch,tilt)
		var tail := fposmod(turn*speed+ring*PI-phase,TAU)
		var e := exp(-tail*.93)
		var light := (.23+.73*e)*intensity
		var edge := 1.+2.3*e
		var w := edge*(1.16 if near else .85)*(1. if ring==0 else .72)
		c.draw_line(a,b,Color(line_color,light*.093),w*13.,true)
		if i%4==0:Light.glow(c,b,22.+12.*e,Color(line_color,light*.31))
		c.draw_line(a,b,Color(line_color,light*.29),w*6.6,true)
		c.draw_line(a,b,Color(line_color,light*.74),w*2.7,true)
		c.draw_line(a,b,Color(_tone.lightened(.42),light),w,true)
		if tail < .043:
			Light.glow(c,b,98.,Color(_tone,intensity*.76))
			Light.glint(c,b,26.*intensity,Color.WHITE,tilt)
		a=b

func _draw_light(c:Control, near:bool) -> void:
	var t := progress
	var v := smoothstep(0.,.18,t)*(1.-smoothstep(.81,.98,t))
	var flash := exp(-pow((t-.373)*30.,2.))
	var ring := smoothstep(.014,.23,t)*(1.-smoothstep(.44,.66,t))*_detail
	var burst := smoothstep(.32,.41,t)*(1.-smoothstep(.48,.86,t))
	var base := _height*.637
	var white := _tone.lightened(.68)
	if not near:
		Light.glow(c,_center,base*2.13,Color(_tone,v*(.50+flash)))
		Light.glow(c,_center,base*1.8,Color(_tone,v*.8),.56)
		var count := 52
		var expand := 1.-pow(1.-smoothstep(.34,.8,t),.52)
		for i in count:
			var d := Vector2.from_angle(i*TAU/count+.42*t)
			var pt := _center+d*(base*(1.54+.63*sin(i*5.77)+.7*expand))
			var strength := (burst*.28+flash*.41+.038*v)*_detail
			Light.beam(c,_center+d*71.,pt,11.+8.*sin(i*1.17),Color(_tone,strength))
		for j in 3:
			var q := smoothstep(.34+j*.038,.68+j*.076,t)
			if q<=0. or q>=1.:continue
			var r := base*(.64+q*(1.09+j*.127))
			c.draw_arc(_center,r,0.,TAU,135,Color(_tone,(1.-q)*.17),10.,true)
			c.draw_arc(_center,r,0.,TAU,135,Color(white,(1.-q)*.98),2.7,true)
	if ring>.001:
		var angle := t*8.+smoothstep(.13,.48,t)*TAU*1.86
		var tilt := -.36+.16*sin(t*12.)
		var r := base*(.88+.32*smoothstep(.04,.29,t)+.57*smoothstep(.4,.61,t))
		_orbit(c,near,0,ring,angle,tilt,r)
		if _rank>=3: _orbit(c,near,1,.67*ring,angle,tilt+.35*cos(t*8.),r*.884)
	if near:
		Light.glow(c,_center,1140.,Color(_tone,flash*.83*_detail),.114)
		Light.glow(c,_center,466.,Color(white,flash*.88*_detail))
		Light.glint(c,_center,223.*flash*_detail,Color(white,flash),-.09)
		var q := smoothstep(.485,.82,t)
		var edge := _center+Vector2((q-.5)*_height*.79,-_height*.493)
		Light.glow(c,edge,82.,Color(_tone,.6*sin(q*PI)))
		Light.glint(c,edge,23.*sin(q*PI),Color.WHITE,-.1)
	for i in _fireflies.size():
		if (i%3==0) != near:continue
		var p := _fireflies[i]
		var dir := Vector2.from_angle(TAU*p.x+.15*t)
		var u := smoothstep(.27+p.z*.14,.78+.38*p.w,t)
		var dist := base*(.35+p.z*.91)*(1.+.12*sin(t*10.+i))
		var pt := _center+dir*(dist+base*u*(.48+1.12*p.y)) + Vector2(0,base*(.32*u*u-.36*t))
		var blink := .34+.66*pow(cos(t*16.+i),2.)
		var power := v*blink*(.56+.44*burst)
		if near and absf(pt.x-_center.x)<_height*.39 and absf(pt.y-_center.y)<_height*.49:
			power*=.19
		var scale_factor := .6+3.6*pow(p.w,3.)
		if p.z>.89:
			Light.glint(c,pt,scale_factor*(3.+burst),Color(white,power),p.w+t)
			Light.glow(c,pt,scale_factor*10.,Color(_tone,power*.7))
		else:
			Light.beam(c,pt,pt-dir*scale_factor*(1.9+7.*burst),scale_factor*.66,Color(_tone,power))
