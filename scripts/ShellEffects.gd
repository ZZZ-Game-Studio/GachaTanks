extends RefCounted


enum { BLAST, WATER, FLAME, ICE, ARC, ROCK, HEAL, SPRING, VORTEX, RAIL, EMP, SEEK, RETURNING, PRISM, AIRBURST }
const TINT:=[Color("#ffc15c"),Color("#39cdff"),Color("#ff702f"),Color("#a6f6ff"),
	Color("#95ecff"),Color("#f0ba72"),Color("#72f3b0"),Color("#ffe487"),
	Color("#ca84ff"),Color("#62eaf7"),Color("#a397ff"),Color("#ef92cc"),
	Color("#65ffe4"),Color("#bfadff"),Color("#ffcf7d")]

static func family(sim:String)->int:
	match sim:
		"water","surge","geyser","rain","wave","soda","fizz","soap","raincloud": return WATER
		"inferno","comet","ember","confetti","flare","napalm","meteor","flame": return FLAME
		"frost": return ICE
		"chain","spark": return ARC
		"drill","burrow","bunker","sandstar","anchor": return ROCK
		"mist","heal": return HEAL
		"bounce","marble","mirror","ricochet3","pad","spring","lift": return SPRING
		"vortex","phase": return VORTEX
		"sniper","rail": return RAIL
		"emp": return EMP
		"homing": return SEEK
		"boomerang": return RETURNING
		"prism": return PRISM
		"airburst": return AIRBURST
	return BLAST


static func spike(pts:PackedVector2Array,cols:PackedColorArray,base:Vector2,tip:Vector2,width:float,edge:Color,body:Color)->void:
	var stem:=tip-base
	var mid:=base+stem*.41
	var side:=stem.orthogonal().normalized()*width
	pts.append(base)
	pts.append(mid+side)
	pts.append(tip)
	pts.append(mid-side*.66)
	cols.append(Color(body,body.a*.3))
	cols.append(body)
	cols.append(edge)
	cols.append(edge.lerp(body,.32))

static func discharge(host:CanvasItem,from:Vector2,to:Vector2,t:float,tint:Color)->void:
	var line:=PackedVector2Array([from])
	var axis:=(to-from).orthogonal().normalized()
	var points:=clampi(roundi(from.distance_to(to)*.08),3,14)
	for i in range(1,points):
		var n:=float(i)/points
		var displacement:=sin(i*31.91+floorf(t*10.)*2.6+to.x)*minf(7.,from.distance_to(to)*.17)
		line.append(from.lerp(to,n)+axis*displacement)
	line.append(to)
	var a:=1.-smoothstep(.25,.68,t)
	host.draw_polyline(line,Color("#0b467d",.65*a),6.)
	host.draw_polyline(line,Color(tint,a),3.)
	host.draw_polyline(line,Color(Color.WHITE,a),1.2)

static func impact(host:CanvasItem,group:int,t:float,r:float,contacts:PackedVector2Array,low:bool)->void:
	if group==BLAST or group==RAIL: return
	var pulse:=smoothstep(0.,.25,t)
	var opacity:=1.-smoothstep(.35,.92,t)
	if opacity<.01: return
	var tint:Color=TINT[group]
	var white:=Color("#ffffef",opacity)
	var edge:=Color(tint,opacity)
	var pts:=PackedVector2Array()
	var cols:=PackedColorArray()
	match group:
		RETURNING,SEEK:
			var axis:=1. if group==RETURNING else -1.
			for i in 3:
				var a:=i*TAU/3.+axis*pulse*2.
				var w:=r*(.2+.88*pulse)
				var d:=Vector2.from_angle(a)*w
				spike(pts,cols,d,d.rotated(axis*.82)*.88,4.,white,edge)
		PRISM:
			for i in 6:
				var v:=Vector2.from_angle(i*TAU/6.+pulse*.35)
				var hue:Color=[Color("#87feff"),Color("#ffa4ed"),Color("#dfcdff")][i%3]
				spike(pts,cols,v*r*pulse*.28,v*r*pulse*1.2,r*(1.-t)*.23,white,Color(hue,opacity))
		AIRBURST:
			for i in 4:
				var v:=Vector2.DOWN.rotated((i-1.5)*.41)
				spike(pts,cols,v*r*(.08+.81*t),v*r*pulse*1.28,3.2,white,edge)
		ICE:
			for i in range(-3,4):
				var k:=float(i)
				var n:=clampf(t*4.7-.23*absf(k),0.,1.)
				var len:=r*(.97-.12*absf(k)+.13*cos(k*3.))*(1.-pow(1.-n,3.))
				var base:=Vector2(k*r*.18,2.+r*maxf(0.,t-.58)*.44)
				var tip:=base+Vector2.UP.rotated(k*.35)*len
				spike(pts,cols,base,tip,r*.122,white,Color("#228cdb",opacity))
				spike(pts,cols,base,tip-Vector2(.8,0),r*.044,white,Color("#96f5ff",opacity))
		WATER,FLAME:
			var fire:=group==FLAME
			var wide:=4 if low else 6
			for i in range(-wide,wide+1):
				var u:=float(i)/wide
				var n:=clampf(t*1.42+.05*sin(i*5.32),0.,1.)
				var speed:=1.-(u*u)*.61+.22*cos(i*4.1)
				var h:=r*speed*1.48
				var dx:=r*u*(.29+.88*n)
				var base:=Vector2(dx*.62,r*.16)
				var tip:=Vector2(dx,-h*4.*n*(1.-n))
				if fire:
					tip=Vector2(dx*.84+sin(9.*t-i*3.)*4.,-h*(pulse*(1.-n*.27)))
					base.y-=t*t*h*.87
					spike(pts,cols,base,tip,r*.143,Color("#ff5c14",opacity*.85),Color("#ffba30",opacity))
					spike(pts,cols,base,base.lerp(tip,.72),r*.087,Color("#ffe07b",opacity),white)
				elif n<.97:
					spike(pts,cols,base,tip,r*.084,white,Color("#139aea",opacity))
					var drop:=tip+Vector2(dx*.12,-5.-n*8.)
					spike(pts,cols,drop+Vector2(0,3),drop-Vector2(u,4),2.5,white,edge)
		ARC,EMP:
			if t<.68 and not contacts.is_empty():
				for contact in contacts:
					discharge(host,Vector2.ZERO,contact,t,tint)
			if group==EMP:
				for i in 6:
					var a:=i*PI/3.+t*.35
					host.draw_arc(Vector2.ZERO,r*(.3+pulse*.84),a,a+.69,10,edge,2.6)
			else:
				for i in 6:
					var dir:=Vector2.from_angle(i*TAU/6.+.3)
					var p:=dir*pulse*r
					var mid:=p*.46
					spike(pts,cols,Vector2.ZERO,mid+dir.orthogonal()*5.,4.,edge,white)
					spike(pts,cols,mid-dir.orthogonal()*3.,p,3.,white,edge)
		HEAL:
			for i in 5:
				var center:=Vector2((i-2)*r*.4,(-t*1.7+.13*sin(i*47.))*r)
				var arm:=Vector2(5,0)*(1.-.34*t)
				host.draw_line(center-arm,center+arm,edge,3.)
				host.draw_line(center-arm.orthogonal(),center+arm.orthogonal(),white,3.)
		SPRING:
			for i in 3:
				var y:=-r*(t*1.3+.22*i)
				var d:=r*.32
				host.draw_polyline(PackedVector2Array([Vector2(-d,y),Vector2(0,y-d*.44),Vector2(d,y)]),Color(tint,opacity),2.4)
		ROCK:
			for i in 11:
				var axis:=Vector2.UP.rotated(1.43*sin(i*17.))
				var a:=axis*(.42+i*.075)*r*minf(1.,t*2.4)+Vector2(0,t*t*62.)
				spike(pts,cols,a,a+axis*10.,r*.128,edge,Color("#6c4431",opacity))
		VORTEX:
			for i in 3:
				var a:=t*5.4+i*TAU/3.
				var v:=Vector2.from_angle(a)*r*(1.25-t)
				spike(pts,cols,v,v.rotated(1.)*.66,r*.26,white,Color("#751de7",opacity))
	ArtUI.quads(host,pts,cols)


class Ricochet extends Node2D:
	var age:=0.
	func _process(dt:float)->void:
		age+=dt
		if age>=.22:
			queue_free()
			return
		queue_redraw()
	func _draw()->void:
		var k:=age/.22
		draw_arc(Vector2.ZERO,3.+k*16.,-1.37,1.37,18,Color("#ffde77",1.-k),2.)
		for i in 5:
			var v:=Vector2.from_angle(.59*(i-2))
			draw_line(v*(3.+k*13.),v*(11.+(1+i%2)*k*11.),Color(Color.WHITE,1.-k),1.7)

static func ricochet(host:Node,at:Vector2,normal:Vector2)->void:
	if not host or not host.is_inside_tree(): return
	var mark:=Ricochet.new()
	mark.position=at
	mark.rotation=normal.angle()
	host.add_child(mark)
