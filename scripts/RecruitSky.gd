extends Control


const Light = preload("res://scripts/RecruitLight.gd")
const SKY = preload("res://assets/art/recruit/observatory.png")
const TRANSIT = preload("res://assets/art/recruit/transit.gdshader")
const COLORS := [Color("#dfedf8"), Color("#60deff"), Color("#bc82ff"), Color("#ffa644"), Color("#ffbb4b")]
const BIG = preload("res://assets/type/DisplaySans.otf")
const NUMBER = preload("res://assets/type/BarlowCondensed_700Bold_Italic.ttf")
var elapsed := 0.
var duration := 0.
var mode_count := 0
var active_anim := false
var limited := 0
var legendary := 0
var _stars: Array[Vector4] = []
var _flight: Array[Vector4] = []
var _pass: Control
var _readout: Control
var _sky := ShaderMaterial.new()
var _head := Vector2.ZERO
var _bank := .28
var _main := 0
var _u := 0.
var _sung := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var plate := TextureRect.new()
	plate.texture = SKY
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_SCALE
	_sky.shader = TRANSIT
	plate.material = _sky
	for item in [plate,Control.new(),Control.new()]:
		item.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(item)
		item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pass = get_child(1)
	_pass.material = Light.additive()
	_pass.draw.connect(_draw_flight)
	_readout = get_child(2)
	_readout.draw.connect(_draw_counts)
	var rng := RandomNumberGenerator.new()
	rng.seed = 89131
	for i in 268:
		_stars.append(Vector4(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	stop()

func start_meteor_show(histogram: Dictionary, count: int) -> void:
	limited = histogram.limited
	legendary = histogram.legendary
	mode_count = count
	duration = 2.15 if count == 1 else (2.95 if count == 10 else 3.8)
	active_anim = true
	_sung = false
	elapsed = 0.
	_pass.show()
	_readout.show()
	var ranks: Array[int] = []
	for key in ["limited","legendary","epic","rare","common"]:
		for i in int(histogram[key]):
			ranks.append(UIStyle.tier_rank(key)-1)
	_main = ranks.pop_front() if not ranks.is_empty() else 0
	_sky.set_shader_parameter("at_rest", false)
	_sky.set_shader_parameter("ion",COLORS[_main])
	_sky.set_shader_parameter("shine",1.22 if limited else (.75 if legendary else .21))
	_flight.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 142+count*29


	for i in ranks.size():
		var plane := pow(rng.randf(),2.1)
		var y := rng.randf_range(-390.,430.)
		var gate := rng.randf_range(.003,.77)
		if ranks[i] >= 3:
			plane = rng.randf_range(.53,.98)
			y = (1. if i%2 == 0 else -1.)*(62.+float(i/2)*59.)
			gate = .245+float(i%10)*.052
		_flight.append(Vector4(plane,y,gate,float(ranks[i])))
	set_process(true)
	_update_position()

func stop() -> void:
	active_anim = false
	set_process(false)
	_pass.hide()
	_readout.hide()
	_sky.set_shader_parameter("at_rest", true)

func _process(delta: float) -> void:
	elapsed = minf(duration,elapsed + delta)
	_update_position()

func _update_position() -> void:
	_u = clampf(elapsed/duration,0.,1.)
	var track := 1.-pow(1.-smoothstep(.0,.46,_u),2.)
	var end := smoothstep(.825,1.,_u)
	_bank = .48-.245*track+.10*end
	_head = Vector2(-230.+923.*track+145.*_u+780.*end,-86.+284.*track+164.*_u+102.*end)
	_sky.set_shader_parameter("flight",_u)
	_sky.set_shader_parameter("head",_head)
	_sky.set_shader_parameter("bank",_bank)
	if _u >= .525 and not _sung:
		_sung = true
		if limited+legendary > 0:
			var audio := get_node_or_null("/root/AudioManager") as GameAudioManager
			if audio: audio.play_sfx("star_chime",-10.)
	_pass.queue_redraw()
	_readout.queue_redraw()

func _draw_flight() -> void:
	var c := _pass
	var dir := Vector2.from_angle(_bank)
	var normal := dir.orthogonal()
	var accent := Color("#60ddff").lerp(COLORS[_main],smoothstep(.35,.53,_u))
	var t := _u
	var burst := smoothstep(.42,.52,t)*(1.-smoothstep(.59,.85,t))
	for i in _stars.size():
		var b := _stars[i]
		var g := b.z*b.z
		var travel := t*(.08+g*1.59)
		var loc := Vector2(1440.*fposmod(b.x-travel,1.)-80.,850.*fposmod(b.y-travel*.48,1.)-90.)
		var twinkle := .45+.35*sin(i+17.*t)
		if i%9 == 0:
			Light.glint(c,loc,(1.+twinkle)*(1.+g*3.),Color("#c9e4ff",twinkle))
		else:
			Light.beam(c,loc,loc+dir*(1.2+g*g*90.*(.29+burst)),.3+g*.73,Color("#a6d9ff",(.16+.49*twinkle)*g))
	for j in _flight.size():
		var data := _flight[j]
		var speed := 3300.+data.x*2460.
		var age := (t-data.z)
		var x := -168.+speed*age
		if x < -128. or x > 2080.:continue
		var a := _bank+(data.x-.31)*.115+sin(j*1.3)*.075
		var d := Vector2.from_angle(a)
		var pos := Vector2(x,212.+data.y+(x-618.)*tan(a)+t*130.)
		var r := (.65+3.8*data.x*data.x)*(1.3 if data.w>2. else 1.)
		var col: Color = COLORS[int(data.w)]
		var bright := clampf(.31+data.x*.7,0.,1.)
		var end := pos-d*(72.+65.*r)
		Light.beam(c,pos,end,r*4.6,Color(col,.15*bright))
		Light.beam(c,pos,end,r*2.42,Color(col,.28*bright))
		Light.beam(c,pos,end,r*1.27,Color(col,.84*bright))
		Light.beam(c,pos,pos.lerp(end,.72),r*.52,Color(col.lightened(.61),bright))
		Light.glow(c,pos,r*12.,Color(col,bright*.67))
		Light.glint(c,pos,r*2.4,Color(Color.WHITE,bright),a)
		if r>2.:
			for n in 7:
				var w := fposmod(t*4.+n*.381,1.)
				var p := pos.lerp(end,w*.63)+normal*16.*w*sin(j*6.+n*12.)
				Light.beam(c,p,p-d*16.,r*.44,Color(col,.8-w*.73))

	var factor := smoothstep(.085,.30,t)*(1.-smoothstep(.89,1.,t))
	for i in 142:
		var b := _stars[i]
		var age := fposmod(b.x+t*(1.3+2.8*b.y),1.)
		var travel := (72.+b.w*824.)*age
		var offset := (b.z-.5)*(46.+318.*age)*(.4+.6*b.w)
		var pos := _head-dir*travel+normal*offset
		var r := .52+b.y*b.y*2.95
		var color := accent.lerp(Color.WHITE,b.w*b.w)
		color.a = (1.-age)*factor
		Light.beam(c,pos,pos-dir*(r*6.+age*40.)+normal*.083*offset,r*.64,color)
		if i%5 == 0: Light.glint(c,pos,1.32*r,color,_bank)
	if burst>.01:
		for i in 66:
			var b := _stars[i]
			var v := Vector2.from_angle(b.y*TAU)
			var e := smoothstep(.45+b.w*.06,.74+b.y*.28,t)
			var p := _head+v*(42.+e*(113.+473.*b.x))
			var q := p-v*(6.+41.*b.z)
			Light.beam(c,p,q,1.+1.4*b.x,Color(accent.lightened(b.w),burst*(1.-e)))

func _draw_counts() -> void:

	var f := smoothstep(.475,.58,_u)*(1.-smoothstep(.887,.985,_u))
	if f<=0.:return
	var c := _readout
	var lift := 15.*(1.-f)
	var center := Vector2(640.,566.+lift)

	var groups := []
	if limited>0: groups.append(["限定",limited,Color("#ffe299")])
	if legendary>0: groups.append(["传说",legendary,Color("#ffd294")])
	if groups.is_empty():return
	var band := 145.*groups.size()
	Light.beam(c,center-Vector2(band-62,0),center-Vector2(band+222,0),47.,Color("#061936",f*.68))
	Light.beam(c,center+Vector2(band-62,0),center+Vector2(band+222,0),47.,Color("#061936",f*.68))
	c.draw_rect(Rect2(center-Vector2(band-62,47.),Vector2((band-62)*2.,94.)),Color("#061936",f*.68))
	for i in groups.size():
		var col:Color = groups[i][2]
		var x := center.x + (float(i)-.5*(groups.size()-1))*292.
		var y := center.y
		var num := str(groups[i][1])
		var run := 31.*num.length()
		var off := x-86.-run*.5
		var base := Vector2(off,y+15.)
		c.draw_string_outline(BIG,base,groups[i][0],HORIZONTAL_ALIGNMENT_LEFT,-1,46,7,Color("#05132a",f))
		c.draw_string(BIG,base,groups[i][0],HORIZONTAL_ALIGNMENT_LEFT,-1,46,Color(ArtUI.LIGHT,f))
		c.draw_string(BIG,Vector2(off+113.,y+11.),"×",HORIZONTAL_ALIGNMENT_LEFT,-1,32,Color(col,f))
		c.draw_string_outline(NUMBER,Vector2(off+149.,y+20.),num,HORIZONTAL_ALIGNMENT_LEFT,-1,86,7,Color("#091732",f))
		c.draw_string(NUMBER,Vector2(off+149.,y+20.),num,HORIZONTAL_ALIGNMENT_LEFT,-1,86,Color(col,f))
	if groups.size()>1: Light.glint(c,center+Vector2(0,-6),9.,Color("#fff0bb",f))
	for side in [-1,1]:
		var start := center+Vector2(side*groups.size()*144.,-6.)
		Light.glint(c,start,6.,Color("#fff1af",f))
		Light.beam(c,start,start+Vector2(123.*side,0),1.22,Color("#ffdc87",f))
