class_name ArmorPaint
extends RefCounted


const Batch=preload("res://scripts/ArmorBatch.gd")


const TUBES:=preload("res://assets/art/plates/barrels.svg")
const TUBE_ROW:={"star":0,"arcane":1,"xian":2,"wild":3,"iron":4,"gold":5}
const DEEP:=Color("#081325")
const EDGE:=Color("#314052")
const BOLT:=Color("#ffdfa7")
const TITANIUM:=Color("#becfdb")
const PLATE:=Color("#63738a")

static func _poly(c:Variant,pts:Array,col:Color,line:float=0.)->void:
	var path:=PackedVector2Array()
	for n in range(0,pts.size(),2):
		path.append(Vector2(pts[n],pts[n+1]))
	c.draw_colored_polygon(path,col)
	if line>0.:
		path.append(path[0])
		c.draw_polyline(path,DEEP,line,true)

static func _bar(c:Variant,x:float,y:float,w:float,h:float,color:Color)->void:
	c.draw_rect(Rect2(x,y,w,h),color)

static func _disc(c:Variant,x:float,y:float,r:float,col:Color)->void:
	if c is Batch: c.rivet(Vector2(x,y),r,col)
	else: ArtUI.dot(c,Vector2(x,y),r,col)

static func _bolt(c:Variant,x:float,y:float)->void:
	_disc(c,x,y,.59,DEEP)
	_disc(c,x-.06,y-.09,.35,TITANIUM)

static var _plates:Dictionary = {}
static func hull(faction:String)->Texture2D:
	if not _plates.has(faction):
		_plates[faction]=ArtUI.tex("plates",faction)
	return _plates[faction]

static func alignment(id:String) -> Vector3:
	var spec:Vector3={"star":Vector3(401,132,342),"arcane":Vector3(397,132,344),"xian":Vector3(400,135,348),"wild":Vector3(396,135,346),"iron":Vector3(400,136,368),"gold":Vector3(398,135,365)}.get(id,Vector3(400,132,342))
	return spec

static func paint(c:CanvasItem,origin:Vector2,k:float,id:String,skin:Dictionary,angle:float,tilt:float,phase:float,t:float,flash:float,hit:float,flipped:bool,muzzle_color:Color,edge_color:Color=Color.TRANSPARENT,frame_id:String="",cache:Variant=null,muzzle_style:String="")->Vector2:
	var main:Color=skin.main.lerp(Color.WHITE,hit*.8)
	var shaded:Color=skin.shadow
	var hot:Color=skin.accent.lerp(Color.WHITE,.23)
	var metal:=main.lerp(TITANIUM,.39)
	var dark:=shaded.lerp(DEEP,.39)
	var recoil:=flash*2.3


	var rigid:=cache is Dictionary and hit<=0. and k<2.
	if rigid:
		var key:=[id,frame_id,main,hot,dark,edge_color]
		if cache.get("key",[])!=key:
			cache.clear()
			cache.key=key
	var facing:float=-1. if flipped else 1.
	var scale:=Vector2(k*facing,k)
	var art:=hull(id)
	var joint:=origin+Vector2(0,-16)*k
	if art:

		c.draw_set_transform(joint,tilt,scale)
		var spec := alignment(id)
		var unit:=16./(spec.z-spec.y)
		var rect:=Rect2(-Vector2(spec.x,spec.y)*unit,art.get_size()*unit)
		var tint:=Color.WHITE.lerp(main,.24).lightened(hit*.7)
		c.draw_texture_rect(art,rect,false,tint)
		if absf(phase)>.001:
			for i in 5:
				var x:=(-212.+i*98.)*unit
				c.draw_arc(Vector2(x,11.65),2.56,phase+i,phase+i+.97,10,Color(TITANIUM,.52),.48,true)
		if not frame_id.is_empty():
			if rigid:
				if not cache.has("skirt"):
					var plates:=Batch.new()
					_chassis(plates,frame_id,main,hot,metal,dark,k)
					cache.skirt=plates.finish()
				c.draw_mesh(cache.skirt,null)
			else:
				_chassis(c,frame_id,main,hot,metal,dark,k)
		if hit>.01:
			_disc(c,0.,0.,10.,Color(Color.WHITE,hit*.37))
		if id=="arcane":
			c.draw_arc(Vector2(-15,-2),7.25,t,t+3.9,32,Color(BOLT,.74),.36,true)
			_disc(c,-15.+7.25*cos(t),-2.+7.25*sin(t),.84,hot)
	else:
		var rear:=Vector2(0,-6)
		c.draw_set_transform(origin+rear*k,tilt,scale)
		_poly(c,[-24,-4,-21,-6,20,-6,24,-3,24,1,18,6,-18,6,-24,1],DEEP,1.)
		_poly(c,[-22,-3,-19,-4,19,-4,22,-3,22,.5,17,5,-17,5,-22,.5],EDGE)
		_poly(c,[-21,-2,-17,-3,18,-3,21,-1,17,4,-16,4,-21,0],DEEP)
		for i in 14:
			_bar(c,-17.+2.55*i+fposmod(phase,2.5),5.05,1.76,.72,PLATE)
		for side in [-1,1]:
			for j in 4:
				c.draw_line(Vector2(side*(18+j*1.34),5-j*1.36),Vector2(side*(17.2+j*1.34),4.3-j*1.36),PLATE,.65,true)
		for i in 6:
			var x:=float(i)*7.13-17.83
			var r:=3.06 if i in [0,5] else 3.48
			var y:=.1 if r<3.4 else .76
			_disc(c,x,y,r,PLATE)
			_disc(c,x,y,r-.54,DEEP)
			_disc(c,x,y,r-1.28,dark)
			c.draw_arc(Vector2(x,y),r-1.37,phase,phase+PI*.76,12,metal,.45,true)
			_disc(c,x,y,.77,BOLT if i in [0,5] else TITANIUM)

		match id:
			"star":
				_poly(c,[-17,-8,-25,-20,-15,-15,-8,-6],metal,1.)
				_poly(c,[-19,-11,-23,-18,-16,-14,-12,-9],dark)
				_poly(c,[-18,-12,-21,-16,-15,-13],hot)
				_bar(c,-19,-21,1,11,DEEP)
				_disc(c,-18.5,-21,1.,hot)
			"arcane":
				for j in 3:
					var x:float=-20.+4*j
					var h:float=-18.-3*sin(j*1.8+t*2.)
					_poly(c,[x-2,-8,x-2,h+4,x,h,x+2,h+4,x+2,-8],main,.85)
					_poly(c,[x-1.4,h+4,x,h+1,x,-9],hot)
					_bar(c,x-2,-10,4,1.1,BOLT)
			"xian":
				for j in 3:
					var x:float=-14.+3*j
					var s:float=-24.+5*j
					_poly(c,[x,-7,s,-18-j*3,s+3,-17-j*3,x+3,-6],metal,.85)
					c.draw_line(Vector2(s+1,-17-j*3),Vector2(x+1,-8),hot,.68,true)
					_bar(c,x-3,-11,5,1.3,BOLT)
			"wild":
				_poly(c,[-16,-6,-21,-9,-27,-18,-20,-17,-15,-13,-12,-7],main,1.)
				_poly(c,[-22,-12,-26,-17,-21,-16,-18,-12],BOLT)
				_poly(c,[-20,-8,-28,-10,-30,-14,-20,-11,-14,-7],shaded,.75)
			_:
				for i in 2:
					var x:float=-20.+i*5
					_bar(c,x,-17.-i*3,4,12+i*3,DEEP)
					_bar(c,x+.7,-16.-i*3,1.65,9+i*3,PLATE)
					_bar(c,x-.5,-16.-i*3,5,.8,BOLT)
					_bar(c,x-.5,-14.-i*3,5,.7,main)
		var nose:=25. if id in ["star","wild"] else 22.
		_poly(c,[-23,-2,-21,-10,13,-10,nose,-4,nose-1,-1,18,-2,12,-1,-15,-1,-19,-2],shaded,1.16)
		_poly(c,[-23,-4,-20,-11,13,-11,nose,-5,10,-5,-12,-3],main,1.)
		_poly(c,[-20,-10.2,13,-10.2,17,-8.3,-21,-8.3],metal)
		_poly(c,[-15,-7,10,-7,6,-2,-11,-2],dark,.65)
		_bar(c,-9,-6.25,14,1.,hot)
		for i in 4:
			_bar(c,-20.+i*1.66,-8,1.,3.1,DEEP)
		for i in 3:
			var x:float=-11.+i*6.0
			_poly(c,[x,-4.9,x+5.7,-4.9,x+4,-1.6,x-.6,-1.6],main,.56)
			_bolt(c,x+1.,-3.6)
		_poly(c,[12,-9,18,-7,20,-4,8,-5],DEEP)
		_poly(c,[14,-8,17,-7,18,-5.5,13,-6.],BOLT)
		_poly(c,[14,-8,16,-7,15,-6,13,-6.],Color.WHITE)
		_bar(c,-22.3,-5.,2.8,1.06,Color("#ff7452"))
		for x in [-13.,8.,20.]:
			_bolt(c,x,-7.)
	var pivot:=origin+Vector2(0.,-16.)*k
	c.draw_set_transform(pivot,-deg_to_rad(angle),Vector2(k,k))
	var tip:=29.-recoil


	tube(c,id,recoil,main,hot,edge_color)
	if flash>.06:
		CosmeticVFX.muzzle(c,tip,flash,muzzle_color,muzzle_style)
	if art:
		c.draw_set_transform(joint,tilt,scale)
		_disc(c,0,0,3.72,DEEP)
		_disc(c,0,0,3.35,BOLT)
		_disc(c,0,0,3.01,dark)
		c.draw_arc(Vector2.ZERO,2.46,t,t+4.4,22,hot,.32,true)
		_disc(c,0,0,1.92+.15*sin(3*t),main)
		_disc(c,0,0,1.15,hot)
		_disc(c,0,0,.53,Color.WHITE)
	else:
		c.draw_set_transform(pivot,0,scale)
		_poly(c,[-12,1,-9,-8,2,-10,8,-6,10,2,6,5,-10,5],dark,1.)
		_poly(c,[-11,0,-8,-7,2,-9,7,-5,9,0,3,2,-7,2],main,.75)
		_poly(c,[-8,-6.8,2,-8.4,5,-5,-9,-4],metal)
		_bar(c,-5,-11,7,1.85,DEEP)
		_bar(c,-4.7,-11,5.6,.71,TITANIUM)
		if id=="wild":
			_poly(c,[-8,-7,-11,-14,-3,-9],main,.8)
			_poly(c,[2,-8,5,-14,6,-6],metal,.8)
		if id=="arcane":
			c.draw_arc(Vector2(-1,-4),10.,0.,TAU,24,BOLT,.58,true)
			_disc(c,-1.+10*cos(t),-4.+10*sin(t),1.16,hot)
		_disc(c,-2.,-1.,5.4,DEEP)
		_disc(c,-2.,-1.,4.43,PLATE)
		_disc(c,-2.,-1.,3.84,dark)
		_poly(c,[-2,-4.7,-1,-2,1.9,-1,-1,0,-2,2.7,-3,0,-5.7,-1,-3,-2],hot)
		_disc(c,-2,-1,1.,Color.WHITE)
		_bar(c,4,-4,3.62,2.65,DEEP)
		_bar(c,4.6,-3.6,2.6,1.36,hot)
		_bolt(c,-8.2,-2.34)
	c.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	return pivot + Vector2.RIGHT.rotated(-deg_to_rad(angle))*k*tip

static func tube(c:CanvasItem,id:String,recoil:float,main:Color,hot:Color,edge_color:Color,x:=0.)->void:
	var source:=Rect2(0,180*int(TUBE_ROW.get(id,0)),480,180)
	var finish:=Color.WHITE.lerp(main,.115)
	if edge_color.a>0.:
		c.draw_line(Vector2(2,-2.8),Vector2(28.-recoil,-2.8),DEEP,2.8,true)
		c.draw_line(Vector2(3,-3.45),Vector2(28.-recoil,-3.45),edge_color,1.35,true)
	x-=recoil
	c.draw_texture_rect_region(TUBES,Rect2(x-2.,-6,32,12),source,finish)

	_bar(c,x+7.8,-1.1,4.1,2.2,main)
	_bar(c,x+7.8,-.95,4.1,.65,hot)


static func _chassis(c:Variant,kind:String,main:Color,hot:Color,metal:Color,dark:Color,k:float) -> void:
	match kind:
		"heavy":
			for i in 4:
				var x := -17.4+i*7.45
				var y := 6.8+.12*absf(float(i)-1.5)
				_poly(c,[x,y,x+7.,y,x+6.45,y+3.45,x+1.05,y+3.45],dark,.55)
				_poly(c,[x+.4,y+.2,x+6.46,y+.2,x+5.55,y+2.54,x+1.,y+2.54],main.lerp(PLATE,.42))
				_bar(c,x+.46,y+.12,5.9,.75,metal)
				_bar(c,x+1.48,y+2.68,4.6,.46,hot)
				if k>=2.:
					_bolt(c,x+1.45,y+1.12)
					_bolt(c,x+5.34,y+1.12)
		"light":
			_poly(c,[-21.5,6.8,-5.4,6.45,-9.,8.7,-20.,8.7],dark,.55)
			_poly(c,[-20.,7.05,-8.1,6.86,-12.4,7.94,-19.4,8.],hot)
			for i in 2:
				var x := -2.+3.7*i
				_poly(c,[x,6.4,x+2,6.4,x-.15,8.45,x-2.15,8.45],metal,.35)
		"medium":
			_poly(c,[-11.,6.,6.,6.2,4.3,8.8,-8.9,8.5],dark,.5)
			_bar(c,-8.,6.55,8.,.7,hot)
			_poly(c,[1.,6.4,4.5,6.4,3.1,8.1,.3,8.1],metal)
			if k>=2.:
				for i in 4:
					_bar(c,-7.8+1.8*i,7.65,1.1,.4,hot.darkened(.27))
