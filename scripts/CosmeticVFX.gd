class_name CosmeticVFX
extends RefCounted


static func resolve_loadout(reg: GameDataRegistry, loadout_ids: Dictionary) -> Dictionary:
	var out: Dictionary = {
		"skin": {},
		"aura": {},
		"muzzle": {},
		"trail": {},
		"impact": {},
		"victory": {},
	}
	if reg == null:
		return out
	for cat in out.keys():
		var cid := str(loadout_ids.get(cat, ""))
		if not cid.is_empty():
			var item := reg.get_cosmetic(cid)
			if not item.is_empty():
				out[cat] = item
	return out


static func get_skin_colors(cosmetics: Dictionary, fallback_main: Color) -> Dictionary:
	var skin: Dictionary = cosmetics.get("skin", {})
	if skin.is_empty():
		return {
			"main": fallback_main,
			"shadow": fallback_main.darkened(0.35),
			"accent": fallback_main.lightened(0.42),
			"finish": "standard",
		}
	var look: Dictionary = skin.get("look", {})
	var main_c := Color.from_string(str(look.get("main", skin.get("color", "#38bdf8"))), fallback_main)
	var shad_c := Color.from_string(str(look.get("shadow", "")), main_c.darkened(0.38))
	var acc_c := Color.from_string(str(look.get("accent", "")), main_c.lightened(0.45))
	return {
		"main": main_c,
		"shadow": shad_c,
		"accent": acc_c,
		"finish": str(skin.get("finish", "standard")),
	}


static func get_trail_colors(cosmetics: Dictionary, fallback_col: Color) -> Array[Color]:
	var trail: Dictionary = cosmetics.get("trail", {})
	var cols: Array[Color] = []
	if not trail.is_empty():
		var raw: Variant = trail.get("colors", [])
		if typeof(raw) == TYPE_ARRAY:
			for c in raw:
				cols.append(Color.from_string(str(c), fallback_col))
		if cols.is_empty():
			cols.append(Color.from_string(str(trail.get("color", "")), fallback_col))
	if cols.is_empty():
		cols.append(fallback_col)
	return cols


static func get_impact_spec(cosmetics: Dictionary, fallback_col: Color) -> Dictionary:
	var imp: Dictionary = cosmetics.get("impact", {})
	var style := str(imp.get("style", "standard"))
	var cols: Array[Color] = []
	if not imp.is_empty():
		var raw: Variant = imp.get("colors", [])
		if typeof(raw) == TYPE_ARRAY:
			for c in raw:
				cols.append(Color.from_string(str(c), fallback_col))
		if cols.is_empty():
			cols.append(Color.from_string(str(imp.get("color", "")), fallback_col))
	if cols.is_empty():
		cols.append(fallback_col)
	return {"style": style, "colors": cols}


static func draw_tank_aura(canvas: CanvasItem, cosmetics: Dictionary, time_s: float) -> void:
	var aura: Dictionary = cosmetics.get("aura", {})
	if aura.is_empty():
		return
	var col := Color.from_string(str(aura.get("color", "#38bdf8")), Color("#38bdf8"))
	var style := str(aura.get("style", "halo"))
	var center := Vector2(0.0, -11.0)
	var bright:=col.lightened(.64)
	var radius:=27.6+1.4*sin(time_s*2.4)
	var phase:=time_s*.76
	canvas.draw_circle(center,radius,Color(col,.085))

	for i in 3:
		var start:=phase+i*TAU/3
		canvas.draw_arc(center,radius,start,start+1.68,14,Color(col,.63),1.45,true)
	if style=="wings":
		for side in [-1,1]:
			for i in 3:
				var base:=center+Vector2(side*(13.+i*2.),-7.+i*5.)
				var tip:=center+Vector2(side*(37.-i*2.),-25.+i*11.+3.*sin(phase*3.+i*.6))
				var fold:=base.lerp(tip,.61)+Vector2(0,1.5+i*.8)
				canvas.draw_colored_polygon(PackedVector2Array([base,tip,fold,base+Vector2(0,6)]),Color(col,.72-i*.10))
				canvas.draw_line(base,tip,bright,1.25,true)
		return
	if style=="crown":
		for i in 5:
			var p:=center+Vector2((i-2)*11.,-19.+absf(i-2)*3.)
			var tip:=p+Vector2((i-2)*4.2,-13.+3.*sin(phase*3.+i*.6))
			canvas.draw_colored_polygon(PackedVector2Array([p-Vector2(6,0),tip,p+Vector2(5,0)]),Color(col,.67))
			canvas.draw_line(p,tip,bright,1.,true)
		return
	if style in ["orbit","void"]:
		var ring:=PackedVector2Array()
		for i in 33:
			var v:=Vector2.from_angle(TAU*i/32.)*Vector2(34,13)
			ring.append(center+v.rotated(-.42+sin(phase)*.23))
		canvas.draw_polyline(ring,Color(bright,.52),1.15,true)
		if style=="void":
			canvas.draw_circle(center,18.,Color("#110723b2"))
			canvas.draw_arc(center,21.,-phase,4.-phase,22,bright,1.2,true)
	var n:=8 if style=="bagua" else 5
	for i in n:
		var a:=phase+i*TAU/n
		var v:=Vector2.from_angle(a)
		var p:=center+v*radius
		var side:=v.orthogonal()
		match style:
			"cyber":
				canvas.draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),bright)
				canvas.draw_line(p-v*3.,p-v*7.,col,1.5)
			"bagua":
				canvas.draw_line(p-side*4.,p+side*4.,bright,2.,true)
				canvas.draw_line(p-v*3.-side*4.,p-v*3.+side*(4. if i%2 else -.4),col,1.5,true)
			"frost","flame","sakura":
				var axis:=v if style=="frost" else Vector2.UP.rotated(.46*sin(i+phase*5.))
				var h:=5. if style!="flame" else 8.+3.*sin(i+phase*7.)
				canvas.draw_colored_polygon(PackedVector2Array([p-axis*3.,p+axis.orthogonal()*2.5,p+axis*h,p-axis.orthogonal()*2.5]),col)
				canvas.draw_line(p-axis*2.,p+axis*h*.75,bright,1.3,true)
			"thunder":
				canvas.draw_polyline(PackedVector2Array([p+side*8.,p-v*3.,p+v*4.,p-side*8.]),bright,1.6,true)
			_:
				ArtUI.dot(canvas,p,3.4,col)
				ArtUI.dot(canvas,p,1.5,Color.WHITE)


static func muzzle(c:CanvasItem,tip:float,f:float,col:Color,style:String)->void:
	var at:=Vector2(tip,0)
	var light:=Color(col.lightened(.64),f)
	var fire:=Color(col,f)
	ArtUI.dot(c,at,12.*f,Color(col,f*.47))
	match style:
		"rune","void","frost":
			for j in 2:
				var r:=(11.+j*4.)*f
				var p:=at+Vector2(5.+j*7.,0)
				c.draw_arc(p,r,j*.6,j*.6+5.5,26,fire,1.65,true)
				if style=="frost":
					for i in 6:
						var v:=Vector2.from_angle(TAU*i/6.)
						c.draw_line(p+v*r*.5,p+v*r*1.33,light,1.,true)
				if style=="rune":
					c.draw_arc(p,r,0.,TAU,4,light,1.1,true)
			if style=="void": c.draw_circle(at+Vector2(8,0),6.*f,Color(.06,.03,.14,f))
		"rail","thunder","sword","plasma":
			for j in [-1,1]:
				var a:=at+Vector2(0,j*4.*f)
				var pts:=PackedVector2Array([a])
				for i in range(1,7):
					var d:float=j*(5.+(i%2)*4.-i) if style=="thunder" else j*(5.-i*.82)
					if style=="plasma": d=j*7.*sin(i*.52)
					if style=="sword": d=j*(8. if i==1 else 0.)
					pts.append(at+Vector2(i*5.8*f,d*f))
				c.draw_polyline(pts,Color(col,f*.5),4.,true)
				c.draw_polyline(pts,light,1.24,true)
		"prism","gold","sakura","ember":
			for i in 8:
				var v:=Vector2.from_angle((i-3.5)*.41)
				var p:=at+v*(15.+7.*(i%2))*f
				var spark:=Color.from_hsv(i/8.,.67,1.,f) if style=="prism" else fire
				c.draw_line(at+v*5.,p,spark,1.4,true)
				if style=="sakura":
					var wing:=v.orthogonal()*3.1
					c.draw_colored_polygon(PackedVector2Array([p-v*4.,p-wing,p+v*5.,p+wing]),light)
				else:
					ArtUI.dot(c,p,2.3 if style=="gold" else 1.65,light)
		_:
			for i in 7:
				var v:=Vector2.RIGHT.rotated(i*.38-1.14)
				var length:=(8.+f*(10.+5.*cos(i*7.)))
				if style=="emerald": length+=i*1.6
				if style=="dragon": length+=9.*f
				var p:=at+v*length
				c.draw_line(p-v*(6.+(7. if style=="dragon" else 0.)),p,fire,3.7 if style=="dragon" else 1.2,true)
			if style=="shadow":
				c.draw_circle(at+Vector2(10,0),11.*f,Color(.07,.03,.19,.83*f))
	var edge:=Vector2(7.*f,5.5*f)
	var reach:=Vector2((31. if style in ["rail","sword","dragon"] else 23.)*f,0)
	c.draw_colored_polygon(PackedVector2Array([at-Vector2(2,0),at+edge,at+reach,at+Vector2(edge.x,-edge.y)]),light)


static func ribbon(c:CanvasItem,path:Array[Vector2],origin:Vector2,cols:Array[Color],style:String,scale:float=1.)->void:
	if path.size()<2 or cols.is_empty(): return
	var points:=PackedVector2Array()
	var inks:=PackedColorArray()
	var steps:=path.size()-1
	var pair:=style=="trail_helix"
	var dash:=style in ["trail_amber","trail_cyber"]
	var arcing:=style=="trail_lightning"
	var color:=cols[0]
	var prev:=Vector2.ZERO
	var last_split:=Vector2.ZERO
	for i in range(1,steps+1):
		var u:=float(i)/steps
		var a:=path[i-1]-origin
		var b:=path[i]-origin
		var n:=(b-a).normalized().orthogonal()*scale
		if n==Vector2.ZERO: continue
		if dash and i%4==0: continue
		if arcing:
			var zig:=n*(4. if i%2 else -3.) if i!=steps else Vector2.ZERO
			a+=prev
			b+=zig
			prev=zig
		var stroke:=n*(.42+u*(1.43 if pair else 2.78))
		if style=="trail_sword" and i%6==1: stroke*=1.7
		if style=="trail_rainbow": color=Color.from_hsv((1.-u)*.77,.67,1.)
		elif cols.size()>1: color=cols.front().lerp(cols.back(),u)
		color.a=u*.91

		var split:=n*sin(u*PI*4.)*4.3 if pair else Vector2.ZERO
		for j in (2 if pair else 1):
			var p0:=a+last_split if j==0 else a-last_split
			var p1:=b+split if j==0 else b-split
			points.append(p0-stroke)
			points.append(p1-stroke)
			points.append(p1+stroke)
			points.append(p0+stroke)
			var ink:=color if j==0 else Color(color.lightened(.73),color.a)
			for k in 4: inks.append(ink)
		last_split=split
		if i%6==4:
			var p:=b+n*((i%4)-1.5)*3.4
			match style:
				"trail_frost","trail_gold","trail_constellation":
					ArtUI.dot(c,b if style=="trail_constellation" else p,2.8*scale,Color(color.lightened(.62),u))
				"trail_sakura","trail_feather":
					c.draw_line(p,p+(n.orthogonal()+n*.6)*4.,Color(color.lightened(.62),u),3.*scale,true)
				"trail_void":
					c.draw_arc(b,5.*scale,PI*u,PI*u+4.,11,color,1.3*scale,true)
				"trail_comet":
					ArtUI.dot(c,p,3.8*u*scale,Color(1.,.86,.35,u))
	ArtUI.quads(c,points,inks)
