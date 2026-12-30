class_name FieldWeather
extends Node2D


const HEIGHT := 565.
const PAPER := Color("#fff5da")
const DARK := Color("#20273b")
const RED := Color("#f36132")
const MAST := Color("#9baabc")
var b:BattleController
var drift := 0.
var stream := 0.
var clock := 0.
var _map := ""
var _shade:Color
var _light:Color
var _rng := RandomNumberGenerator.new()
var _dust:Array[Dictionary] = []
var _last_tread:Dictionary = {}
var _masts:PackedFloat32Array = []
var _windward := 1.
var _gust := 0.
var _gust_dir := 0.
var _quality := true

func setup(battle:BattleController) -> void:
	b = battle
	_map = b.current_map_id
	_rng.seed = b.current_seed*617+19
	drift = 0.
	clock = 0.
	stream = b.wind
	_gust = 0.
	_windward = signf(b.wind) if absf(b.wind)>.1 else 1.
	_dust.clear()
	_last_tread.clear()
	_masts.clear()
	var palette:Array = Terrain2D.COLORS.get(_map,Terrain2D.COLORS.workshop)
	_shade = Color(palette[1]).darkened(.14)
	_light = Color(palette[3]).lightened(.22)


	for x in range(542,b.terrain.world_width-195,884):
		var best := x
		var cost := INF
		for i in range(x-126,x+166,10):
			var score := b.terrain.get_surface_y(i)+absf(i-x)*.18+absf(b.terrain.get_slope_angle(i))*56
			if score<cost:
				cost = score
				best = i
		_masts.append(best)
	queue_redraw()

func tick(dt:float) -> void:
	_quality = b.terrain.quality>0
	clock += dt


	drift += dt*b.wind*43.
	stream = lerpf(stream,b.wind,1.-exp(-dt*11.))
	if absf(b.wind)>.28 and signf(b.wind)!=_windward:
		_windward = signf(b.wind)
		_gust = 1.
		_gust_dir = _windward
	_gust = maxf(0.,_gust-dt*.69)
	if DisplayServer.get_name()=="headless":
		return
	for unit in b.tanks:
		if not unit.is_alive() or unit.role in ["turret","drone"]:
			continue
		var x:float = unit.position.x
		var before:float = _last_tread.get(unit,x)
		if absf(x-before)>=5.5 and _quality and absf(unit.position.y-b.terrain.get_surface_y(x))<3.:
			var side := signf(before-x)
			var p := unit.position+Vector2(side*19*unit.hull_scale,-3.)
			var wet:bool = unit.is_wet
			_emit(p,Vector2(side*_rng.randf_range(20,57),_rng.randf_range(-32,-11)),Color("#afe8ff") if wet else _light,2.1,.43,0)
			_last_tread[unit] = x
		elif not _last_tread.has(unit):
			_last_tread[unit] = x
	for i in range(_dust.size()-1,-1,-1):
		var part := _dust[i]
		part.life -= dt
		if part.life<=0.:
			_dust.remove_at(i)
			continue
		var v:Vector2 = part.v
		if part.kind==1:
			v.y += dt*492.
			v.x += dt*b.wind*7.0
		else:
			v.x = lerpf(v.x,b.wind*25,1.-exp(-dt*2.6))
			v.y = lerpf(v.y,-14.,1.-exp(-dt*2.1))
		part.v = v
		part.p += v*dt
		if part.kind==1 and v.y>0. and b.terrain.is_solid(part.p.x,part.p.y):
			_dust.remove_at(i)
	queue_redraw()

func _emit(p:Vector2,v:Vector2,col:Color,s:float,life:float,kind:int) -> void:
	if _dust.size()>=150:
		return
	_dust.append({"p":p,"v":v,"col":col,"s":s,"max":life,"life":life,"kind":kind})

func muzzle(p:Vector2,velocity:Vector2) -> void:
	if not _quality or DisplayServer.get_name()=="headless":
		return
	for i in 9:
		var v := velocity.normalized().rotated(_rng.randf_range(-.51,.51))*_rng.randf_range(12.,117.)
		_emit(p+v*.035,v,Color("#eee6d5"),_rng.randf_range(2,5.5),_rng.randf_range(.4,.95),2)

func scatter(p:Vector2,r:float) -> void:
	if not _quality or DisplayServer.get_name()=="headless":
		return
	for i in clampi(roundi(r*.6),9,35):
		var v := Vector2.UP.rotated(_rng.randf_range(-1.4,1.4))*_rng.randf_range(63.,214.)
		var size := _rng.randf_range(1.1,3.7)
		_emit(p+v*.072,v,_shade.lerp(_light,_rng.randf_range(.1,.72)),size,_rng.randf_range(.38,.89),1)
	for i in 5:
		_emit(p+Vector2(_rng.randf_range(-r,r),-5),Vector2(_rng.randf_range(-36,36),-45),_light,r*.16,_rng.randf_range(.51,.95),0)

func _draw() -> void:
	if not is_instance_valid(b) or not is_instance_valid(b.terrain):
		return
	var cam := b.camera.position
	var strength := clampf(absf(stream)/4.5,0.,1.)
	_draw_streaks(cam,strength)
	_draw_air(cam)
	for x in _masts:
		if x>=cam.x-100 and x<=cam.x+1380:
			_draw_sock(Vector2(x,b.terrain.get_surface_y(x)),strength)
	var shards:=PackedVector2Array()
	var inks:=PackedColorArray()
	for item in _dust:
		var f:float = item.life/item.max
		var p:Vector2 = item.p
		var s:float = item.s
		if item.kind==1:
			var q := Vector2.RIGHT.rotated(9.*f+p.x*.15)*s
			var h := q.orthogonal()
			var col:=Color(item.col,minf(1.,f*4.))
			shards.append(p-q)
			shards.append(p+h*.8)
			shards.append(p+q*1.35)
			shards.append(p-h*.67)
			inks.append(col)
			inks.append(Color(_light,col.a))
			inks.append(col)
			inks.append(col.darkened(.2))
		else:
			var size := s*(2.7-1.6*f)
			ArtUI.dot(self,p,size,Color(item.col,f*.18))
			ArtUI.dot(self,p,size*.71,Color(item.col,f*.14))
	ArtUI.quads(self,shards,inks)

func _draw_streaks(cam:Vector2,strength:float) -> void:
	if strength<.055 and _gust<.1:
		return
	for i in (9 if _quality else 4):
		var phase := float(i)*2.399
		var speed := .83+.25*sin(phase)
		var x := fposmod(i*457.+drift*speed-cam.x*.37+136.,1552.)-136.
		var y := 129.+fposmod(i*119.+sin(clock*.87+phase)*8.,236.)
		var alpha := (.19+.56*strength)*smoothstep(-.26,.91,sin(phase*1.1+clock*1.87))
		if alpha<.018:
			continue
		var length := (47.+strength*73.)*(1.+.36*sin(phase+1.4))
		var root := cam+Vector2(x,y)
		_brush(root,length,signf(stream),alpha,phase)
		if i%3==1:
			_brush(root+Vector2(16.,7.),length*.56,signf(stream),alpha*.73,phase)
	if _gust>.0:
		for j in 3:
			var x := lerpf(-168.,1448.,1.-_gust)
			var point := Vector2(x if _gust_dir>0 else 1280.-x,169.+j*54.-sin(_gust*PI)*12.)
			_brush(cam+point,(2.4-.35*j)*95.,_gust_dir,.62*sin(PI*_gust),j*3.)

func _brush(origin:Vector2,length:float,direction:float,alpha:float,phase:float) -> void:
	var path := PackedVector2Array()
	var tone := PackedColorArray()
	for i in 15:
		var p := i/14.
		var wave := sin(phase+clock*1.79+p*4.1)*4.5 + sin(phase+p*6.7)*1.3
		var w := smoothstep(.0,.83,p)*(.32+.68*(1.-smoothstep(.87,1.,p)))
		path.append(origin+Vector2((p-1.)*length*direction,wave))
		tone.append(Color(PAPER,alpha*w))
	draw_polyline_colors(path,tone,1.5,true)

func _draw_air(cam:Vector2) -> void:
	var snow := _map=="ice"
	var rain := _map=="rain"
	var petals := _map=="neon"
	var total := 182 if rain else (101 if snow else 48)
	if not _quality:
		total = total/3
	var drops:=PackedVector2Array()
	var hues:=PackedColorArray()
	for i in total:
		var phase := i*2.39996
		var layer := .67+.3*cos(phase)
		var fall := (736. if rain else (67. if snow else (41. if petals else 18.)))*layer
		var x := fposmod(i*399.5+drift*layer-cam.x*layer+16.,1312.)-16.
		var y := fposmod(i*183.84+clock*fall,HEIGHT+24.)-12.
		if not rain:
			x += sin(phase+clock*1.57)*6.
			y += cos(phase+clock*1.74)*7.
		var p := Vector2(x,y)+cam
		if y<60. or p.y>b.terrain.get_surface_y(p.x)+2.:
			continue
		if rain:
			var beam := Vector2(b.wind*43.*layer,fall)*.027
			drops.append(p-beam)
			drops.append(p)
			hues.append(Color("#b8e4ff",layer*.42))
		elif snow:
			ArtUI.dot(self,p,2.34*layer,Color("#9adafc",layer*.27))
			ArtUI.dot(self,p,1.5*layer,Color("#eafaff",layer*.84))
		elif petals or (_map=="marsh" and i%2==0):
			var blade := Vector2(4.*layer,.0).rotated(sin(phase+clock*2.93)*1.38)
			var shade := Color("#ffb4df") if petals else Color("#e5ec8a")
			draw_line(p-blade,p+blade,Color(shade,layer*.88),1.4+layer,true)
		else:
			ArtUI.dot(self,p,1.35*layer,Color(_light,layer*(.4+.32*sin(clock*2.7+phase))))
	if not drops.is_empty():
		draw_multiline_colors(drops,hues,1.13,true)

func _draw_sock(base:Vector2,strength:float) -> void:


	var dim := 1.0
	for tank in b.tanks:
		if tank.is_alive() and tank.position.distance_to(base)<96.:
			dim = .31
	var end := base-Vector2(0,51.)
	var sign_x := _windward if absf(stream)<.03 else signf(stream)
	var metal := Color(MAST,dim)
	var edge := Color(DARK,dim)
	var glow := Color(PAPER,dim)
	draw_line(base,end,edge,4.,true)
	draw_line(base+Vector2(-.4,0),end+Vector2(-.4,0),metal,1.7,true)
	for j in 3:
		var foot := base+Vector2(0.,-1-j*3)
		draw_line(foot-Vector2(3.-j,0),foot+Vector2(3.-j,0),edge,3.,true)
	draw_line(base+Vector2(-4,-1),base+Vector2(1,-1),glow,1.12,true)
	ArtUI.dot(self,end,3.4,edge)
	ArtUI.dot(self,end,2.44,Color(RED,dim))
	ArtUI.dot(self,end-Vector2(.5,.5),1.25,glow)
	var hook := end+Vector2(0,5.)
	var fill := 1.-pow(1.-strength,2.8)
	var arm := Vector2(sign_x*fill,1.-fill+.05).normalized()
	var neck := hook+Vector2(sign_x*fill*9.,lerpf(4.,1.,fill))
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var gleam := PackedVector2Array()
	var path := PackedVector2Array([neck])
	var p := neck
	for i in 18:
		var q := (i+.5)/18.
		var wobble := sin(clock*(4.4+strength*7.)-q*7.8+base.x)*(.11+.22*strength)
		var bend := sign_x*fill*(wobble*q+q*(1.-strength)*.38)
		p += arm.rotated(bend)*2.12
		path.append(p)
	for i in path.size():
		var q := i/18.
		var normal := (path[mini(i+1,18)]-path[maxi(i-1,0)]).normalized().orthogonal()
		var width := 5.84-q*2.98
		top.append(path[i]-normal*width)
		bottom.append(path[i]+normal*width)
		gleam.append(path[i]-normal*.45*width*sign_x)
	for point in [top[0],bottom[0]]:
		draw_line(hook,point,edge,1.9,true)
		draw_line(hook,point,glow,.85,true)
	draw_polyline(top,edge,2.2,true)
	draw_polyline(bottom,edge,2.2,true)
	var cloth:=PackedVector2Array()
	var inks:=PackedColorArray()
	for i in 18:
		var hue := RED if (i/3)%2==0 else PAPER
		cloth.append(top[i])
		cloth.append(top[i+1])
		cloth.append(bottom[i+1])
		cloth.append(bottom[i])
		var dark := Color(hue.darkened(.28),dim)
		var bright := Color(hue,dim)
		inks.append(bright if sign_x>0 else dark)
		inks.append(bright if sign_x>0 else dark)
		inks.append(dark if sign_x>0 else bright)
		inks.append(dark if sign_x>0 else bright)
	ArtUI.quads(self,cloth,inks)
	draw_polyline(gleam,Color(PAPER,.45*dim),1.25,true)
	draw_line(top[0],bottom[0],edge,2.,true)
	draw_line(top[0],bottom[0],Color(RED,dim),1.,true)
	draw_line(top[-1],bottom[-1],edge,1.3,true)
