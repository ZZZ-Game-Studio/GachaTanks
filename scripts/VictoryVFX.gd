class_name VictoryVFX
extends Control


const LIFE := 4.6
var style := ""
var palette:Array[Color] = []
var clock := 0.0
var small := false

static func play(host:Control, item:Dictionary, preview:=false) -> VictoryVFX:
	var fx := VictoryVFX.new()
	fx.name = "Celebration"
	ArtUI.place(host,fx,Rect2(Vector2.ZERO,host.size))
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.clip_contents = true
	fx.small = preview
	fx.style = str(item.get("style","confetti"))
	for hex in item.get("colors",["#fff3ac","#ffa350","#6ee6fc"]):
		fx.palette.append(Color.from_string(str(hex),ArtUI.GOLD))
	if fx.palette.size()<3:
		fx.palette.assign([ArtUI.GOLD,ArtUI.OCEAN,ArtUI.LIGHT])
	if preview:
		var width := host.size.x
		var band := ArtUI.layer(fx,Rect2(0,82,width,78))
		ArtUI.fade(band,Rect2(0,0,width,78),[Color(ArtUI.INK,0),Color(ArtUI.INK,.88),Color(ArtUI.INK,.88),Color(ArtUI.INK,0)],[0,.21,.79,1])
		ArtUI.box(band,Rect2(width*.5-103,24,55,1),ArtUI.GOLD)
		ArtUI.box(band,Rect2(width*.5+48,24,55,1),ArtUI.GOLD)
		ArtUI.label(band,Rect2(0,0,width,48),"胜利",32,ArtUI.GOLD,"serif",HORIZONTAL_ALIGNMENT_CENTER)
		ArtUI.label(band,Rect2(0,45,width,25),str(item.get("name","经典彩纸")).trim_prefix("胜利·"),15,ArtUI.LIGHT,"bold",HORIZONTAL_ALIGNMENT_CENTER)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return fx

func _process(delta:float) -> void:
	clock += delta
	if clock >= LIFE or not is_visible_in_tree():
		queue_free()
		return
	modulate.a = smoothstep(0,.12,clock)*(1.0-smoothstep(LIFE-.7,LIFE,clock))
	queue_redraw()

static func _glint(c:CanvasItem,p:Vector2,r:float,col:Color) -> void:
	c.draw_line(p-Vector2(r,0),p+Vector2(r,0),col,1.2,true)
	c.draw_line(p-Vector2(0,r*1.5),p+Vector2(0,r*1.5),col,1.2,true)
	c.draw_circle(p,r*.36,Color.WHITE,true,-1,true)

static func _bolt(c:CanvasItem,p:Vector2,length:float,seed_value:int,col:Color) -> void:
	var points := PackedVector2Array([p])
	for i in range(1,10):
		points.append(p+Vector2(sin(float(i*13+seed_value)*2.74)*.095+i*.008,i/9.)*length)
	c.draw_polyline(points,Color(col,.24),8.,true)
	c.draw_polyline(points,col,3.4,true)
	c.draw_polyline(points,Color.WHITE,1.35,true)
	for i in [3,6]:
		var a := points[i]
		var side := 1.0 if i==3 else -1.0
		c.draw_polyline(PackedVector2Array([a,a+Vector2(.13*side,.04)*length,a+Vector2(.22*side,.2)*length]),col,1.6,true)

static func _burst(c:CanvasItem,p:Vector2,r:float,phase:float,col:Color) -> void:
	var core := col.lerp(Color.WHITE,.81)
	var radius := r*(1.-pow(1.-phase,3))
	for j in 28:
		var v := Vector2.from_angle(TAU*j/28.)*radius*(.63 if j%2 else 1.)
		var to := p+v+Vector2.DOWN*r*.37*phase*phase
		var a := 1.-smoothstep(.54,1.,phase)
		c.draw_line(to-v*.55,to,Color(col,a*.22),7.,true)
		c.draw_line(to-v*.37,to,Color(col,a*.58),3.5,true)
		c.draw_line(to-v*.31,to,Color(col,a),1.8,true)
		c.draw_circle(to,2.35*a,Color(core,a),true,-1,true)
		if j%4 == 0: _glint(c,to,5.*a,Color(core,a))
	c.draw_circle(p,r*.07*(1.-phase),core)

static func _ribbon(c:CanvasItem,sz:Vector2,t:float,cols:Array) -> void:
	for band in 2:
		var points := PackedVector2Array()
		var n := 24 if sz.x<90 else 86
		for i in n+1:
			var f := float(i)/n
			var y := .34+.13*sin(f*TAU+t+band*2.)+.055*sin(f*TAU*2.2-t)
			var pos := Vector2(f*sz.x,y*sz.y)
			points.append(pos)
			var col:Color = cols[band].lerp(cols[2],.5+.5*cos(f*7+t))
			for j in 5:
				var h := sz.y*(.08+.06*sin(f*12+t))*j
				c.draw_line(pos-Vector2(0,h),pos-Vector2(0,h+sz.y*.09),Color(col,.28-j*.056),sz.x/n+1.)
		c.draw_polyline(points,Color(cols[band],.76),2.,true)

static func _drop(c:CanvasItem,kind:String,p:Vector2,k:float,turn:float,col:Color,cols:Array) -> void:
	var v := Vector2.from_angle(turn)
	var side := v.orthogonal()
	match kind:
		"goldrain":
			c.draw_set_transform(p,turn*.25,Vector2(maxf(.19,absf(cos(turn))),1.)*k)
			c.draw_circle(Vector2.ZERO,9.,Color("#aa5712"),true,-1,true)
			c.draw_circle(Vector2(0,-1.),8.,cols[2],true,-1,true)
			c.draw_circle(Vector2(0,-1.),6.,cols[1],true,-1,true)
			c.draw_arc(Vector2(0,-1.),7.,PI,TAU,15,cols[0],1.9,true)
			c.draw_colored_polygon(PackedVector2Array([Vector2.UP*5,Vector2.RIGHT*3,Vector2.DOWN*4,Vector2.LEFT*3]),Color("#fff7cb"))
			c.draw_set_transform(Vector2.ZERO)
		"sakura":
			c.draw_set_transform(p,turn,Vector2(k,maxf(.28,absf(cos(turn)))*k))
			c.draw_colored_polygon(PackedVector2Array([Vector2(-10,0),Vector2(-4,-5),Vector2(4,-6),Vector2(10,-3),Vector2(6,0),Vector2(10,2),Vector2(6,5),Vector2(-3,5)]),col)
			c.draw_line(Vector2(-9,0),Vector2(5,-2),Color.WHITE,1.15,true)
			c.draw_set_transform(Vector2.ZERO)
		"neon":
			var points := PackedVector2Array()
			for j in 10:
				points.append(p+Vector2(4.*sin(j*.7+turn)+j*.85,j*3.1)*k)
			c.draw_polyline(points,Color(col,.26),k*8,true)
			c.draw_polyline(points,col,k*3,true)
		"confetti":
			c.draw_line(p-v*6*k,p+v*6*k,col,4.*k,true)
		"swordrain":
			v = Vector2(-.21,.978)
			side = v.orthogonal()
			c.draw_line(p,p-v*126*k,Color(cols[0],.21),7*k,true)
			c.draw_line(p,p-v*90*k,Color(cols[0],.7),1.5*k,true)
			c.draw_colored_polygon(PackedVector2Array([p,p-v*11*k+side*3*k,p-v*43*k+side*2*k,p-v*43*k-side*2*k,p-v*11*k-side*3*k]),cols[0])
			c.draw_line(p,p-v*40*k,Color.WHITE,1.4*k,true)
			var guard := p-v*42*k
			c.draw_line(guard,guard-v*14*k,cols[1],3*k,true)
			c.draw_line(guard-side*9*k,guard+side*9*k,cols[1],3*k,true)
		"snow":
			for j in 6:
				var d := v.rotated(TAU*j/6)
				c.draw_line(p,p+d*9*k,col,1.6*k,true)
				for sign_x in [-1,1]:
					c.draw_line(p+d*5*k,p+d*5*k+d.rotated(.74*sign_x)*3.6*k,col,1.35*k,true)
			c.draw_circle(p,2.4*k,Color.WHITE)
		"holy":
			c.draw_line(p-v*4*k,p+v*4*k,col,k*2,true)
			_glint(c,p,3.*k,col)

static func icon(c:CanvasItem,sz:Vector2,kind:String,cols:Array,clock:=0.) -> void:
	var p := sz*.5
	match kind:
		"thunder": _bolt(c,p-Vector2(3,32),65.,4+int(clock*4.),cols[0])
		"fireworks": _burst(c,p,34.,.4+.24*sin(clock*4.),cols[0])
		"aurora":
			_ribbon(c,sz,1.+clock,cols)
			_glint(c,p+Vector2(15,13),5,Color.WHITE)
		"holy":
			for i in 3:
				c.draw_arc(p,15.+6*i+sin(clock*3.+i)*2.,0.,TAU,42,cols[i],1.4,true)
			_glint(c,p,13.,cols[1])
		"swordrain":
			_drop(c,kind,p+Vector2(-4,30+6*sin(clock*4.)),1.14,0,cols[0],cols)
			_glint(c,p+Vector2(-14,1),4.,cols[1])
		_:
			for i in 3:
				var q := p+Vector2.from_angle(i*TAU/3.-.76)*18.
				if kind=="neon":
					q.y-=12
				_drop(c,kind,q+Vector2(0,5*sin(clock*3.+i)),1.18,i*2.8+.45+clock*1.6,cols[i],cols)
	_glint(c,p+Vector2(23,-22),3.35,cols[2])

func _draw() -> void:
	var k := .94 if small else 1.35
	var n := 36 if small else 85
	var t := clock
	if style == "aurora":
		_ribbon(self,size,t,palette)
	elif style == "holy":
		for i in 17:
			var x := (i+.5+.35*sin(t*2.+i))*size.x/17.
			draw_line(Vector2(x,0),Vector2(x-size.x*.125,size.y),Color(palette[i%3],.075+.06*sin(i+t)),k*(5+i%4*4),true)
		var center := size*Vector2(.5,.31)
		for j in 3:
			draw_arc(center,k*(104.+j*6),0,TAU,72,Color(palette[j],.56),1.5,true)
		for i in 24:
			var v := Vector2.from_angle(i*TAU/24.+.16*t)
			draw_line(center+v*117*k,center+v*(129 if i%2 else 146)*k,palette[0],1.8,true)
	elif style == "thunder":
		for i in 3:
			var u := t*1.6+i*.34
			var a := fposmod(u,1.)
			if a<.65:
				var x := .13+fposmod(floorf(u)*.395+i*.489,.74)
				_bolt(self,Vector2(x*size.x,0),size.y*(.45+.15*i)*minf(1.,a*9),int(u)*7+i,palette[i])
	elif style == "fireworks":
		for i in (4 if small else 7):
			var u := t*.61+.23*i
			var x := .12+fposmod(i*.42+floorf(u)*.24,.76)
			var p := Vector2(x*size.x,size.y*(.12+fposmod(i*.32+floorf(u)*.11,.49)))
			_burst(self,p,k*(80.+19.*(i%3)),fposmod(u,1.),palette[(i+int(u))%palette.size()])
	for i in n:
		var f := fposmod(i*.75487767+.43,1.)
		var turn := t*(1.32+f*3.5)+i*13.13
		var x := fposmod(.11+.618034*i,.99)
		var y := fposmod(i*.521+.37,1.)
		var speed := .225+.19*f
		if style=="swordrain":
			speed *= 2.4
		if style=="snow" or style=="sakura":
			speed *= .72
		var q := fposmod(y+t*speed,1.)
		var p := Vector2(x*size.x+sin(turn*.6)*15,q*(size.y+140)-50)
		var r := k*(.46+.75*f)
		var col := palette[i%palette.size()]
		if style=="holy":
			p.y = size.y-p.y
		elif style=="aurora":
			p.x += (1.-q)*130.
			draw_line(p,p+Vector2(22,-51)*r,Color(col,.64),1.8*r,true)
			_glint(self,p,r*2.55,Color.WHITE)
			continue
		elif style=="swordrain":
			p.x += (1.-q)*.21*size.y
		if i%4==0 or style in ["thunder","fireworks"]:
			_glint(self,p,(2.+1.5*cos(turn))*k,col)
		else:
			_drop(self,style,p,r,turn,col,palette)
