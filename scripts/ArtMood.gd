class_name ArtMood
extends Control

var mode:String
var clock:=0.0
var hue:Color
var drift:=0.0
var radius:=18.0

static func make(host:Node,kind:String,rect:Rect2,col:Color=ArtUI.GOLD) -> ArtMood:
	var item:=ArtMood.new()
	item.mode=kind
	item.hue=col
	item.radius=minf(rect.size.x,rect.size.y)*.45
	ArtUI.place(host,item,rect)
	item.set_process(kind not in ArtUI.FACTIONS and kind!="crest")
	return item

func _process(delta:float) -> void:
	if is_visible_in_tree():
		clock+=delta
		queue_redraw()

func _stroke(points:Array,w:float=1.25) -> void:
	draw_polyline(PackedVector2Array(points),hue,w,true)

func _spark(c:Vector2,r:float,col:Color) -> void:
	var poly:=PackedVector2Array()
	for i in 8:
		poly.append(c+Vector2.RIGHT.rotated(i*PI/4)*r*(1. if i%2==0 else .28))
	draw_colored_polygon(poly,col)

func _draw() -> void:
	if mode in ArtUI.FACTIONS or mode=="crest":
		var k:=radius/18.
		draw_set_transform(size*.5,0,Vector2(k,k))
		match mode:
			"star","crest":
				for i in 2:
					draw_arc(Vector2.ZERO,13.,i*PI-.49,i*PI+1.92,26,hue,1.7,true)
				_spark(Vector2.ZERO,11,hue)
				_stroke([Vector2(-18,8),Vector2(-4,5),Vector2(17,-10),Vector2(11,-9)],2)
				_spark(Vector2(-10,-10),4,hue)
			"arcane":
				for i in 2:
					var d:=1-i*2
					_stroke([Vector2(0,-16*d),Vector2(14,8*d),Vector2(-14,8*d),Vector2(0,-16*d)])
				_spark(Vector2.ZERO,8,hue)
			"xian":
				_stroke([Vector2(0,17),Vector2(-3,-8),Vector2(0,-16),Vector2(3,-8),Vector2(0,17)])
				for d in [-1,1]:
					_stroke([Vector2(0,9),Vector2(d*12,-10),Vector2(d*13,-4),Vector2(0,9)],1.6)
			"wild":
				_stroke([Vector2(0,-6),Vector2(-14,-14),Vector2(-11,5),Vector2(0,15),Vector2(11,5),Vector2(14,-14),Vector2(0,-6)],2.)
				_stroke([Vector2(-9,-2),Vector2(0,5),Vector2(9,-2)],2.)
			"iron":
				for i in 8:
					var v:=Vector2.RIGHT.rotated(i*PI*.25)
					draw_line(v*10,v*15,hue,5.)
				draw_arc(Vector2.ZERO,10.,0.,TAU,28,hue,3,true)
				_spark(Vector2.ZERO,7,hue)
		return
	if mode=="dial":
		var center:=size*.5
		for i in 96:
			var u:=Vector2.RIGHT.rotated(float(i)/96.*TAU+clock*.04)
			draw_line(center+u*(radius-(11 if i%8==0 else 4)),center+u*radius,Color(hue,.36 if i%8==0 else .17),1.,true)
		draw_arc(center,radius-17.,0,TAU,128,Color(hue,.15),1,true)
		for j in range(3):
			var angle:=j*TAU/3.-clock*.11
			draw_arc(center,radius+4.,angle,angle+.51,24,Color(hue,.55),1.25,true)
			_spark(center+Vector2.RIGHT.rotated(angle)*(radius+4.),4,hue)
		return
	var rain:=mode=="rain"
	var snow:=mode=="ice"
	var n:=94 if rain or snow else 36
	for i in range(n):
		var v:=fmod(21.17*i+.45,1.)
		var speed:=lerpf(9.,35.,v)
		var dy:=(410.+v*310. if rain else (speed*1.5 if snow else -speed))
		var dx:=(-106. if rain else (13.+drift*7.))
		var t:=clock
		var p:=Vector2(fposmod(317.17*i+sin(i)*241.+dx*t,size.x+4)-2.,fposmod(i*243.69+t*dy,size.y+14)-7.)
		var a:=clampf(.46+.44*sin(i*2.3+t*1.8),.02,.92)
		if rain:
			draw_line(p,p+Vector2(-2,10+v*9),Color(hue,.24*a),1.,true)
		elif snow:
			ArtUI.dot(self,p+Vector2(6*sin(t+i),0),1.2+v*1.9,Color(hue,.74*a))
		else:
			var r:=.65+v*1.36
			ArtUI.dot(self,p,r*3.2,Color(hue,a*.085))
			ArtUI.dot(self,p,r,Color(hue,a))
			if i%5==1 and a>.36:
				_spark(p,5.*a,hue)
