class_name PilotSkin
extends Control


const PAINT := preload("res://assets/art/pilot_costume.gdshader")
const CANVAS := Vector2(1672,941)
const COLLECTION := {
	"kugong": {
		"title":"落日星轨", "motif":"ORBITAL SUNSET", "color":"#ffcd79", "dye":"#8d2344",
		"line":"星仪已校准。下一颗流星，由我发射。",
		"face":Vector4(1047,244,135,141),
		"eyes":[Vector2(985,278),Vector2(1078,236)],
		"lights":[Vector2(979,217),Vector2(1169,301),Vector2(1075,442),Vector2(1174,516)]},
	"algebra": {
		"title":"冰海星图", "motif":"GLACIAL ORRERY", "color":"#91fff1", "dye":"#28427a",
		"line":"等纸鹤飞过星盘，下一页就是春天。",
		"face":Vector4(1140,232,128,132),
		"eyes":[Vector2(1073,251),Vector2(1171,215)],
		"lights":[Vector2(942,173),Vector2(1253,347),Vector2(1417,543),Vector2(1176,602)]},
	"lim_aegis": {
		"title":"霜枫剑歌", "motif":"AUTUMN FROST", "color":"#b2ecff", "dye":"#204a96",
		"line":"山间落叶有声。一叶，一剑。",
		"face":Vector4(1028,285,139,154),
		"eyes":[Vector2(975,305),Vector2(1061,277)],
		"lights":[Vector2(992,67),Vector2(1159,351),Vector2(1160,573),Vector2(1411,624)]},
	"lim_valkyrie": {
		"title":"夜驰霓虹", "motif":"MIDNIGHT RACER", "color":"#69f2ff", "dye":"#e3307f",
		"line":"最后一个弯道，敢跟我并排吗？",
		"face":Vector4(1051,277,127,130),
		"eyes":[Vector2(1002,293),Vector2(1095,248)],
		"lights":[Vector2(937,171),Vector2(1048,126),Vector2(1172,441),Vector2(1376,770)]},
	"lim_marshal": {
		"title":"苍焰铸港", "motif":"THE BLUE FOUNDRY", "color":"#93efd9", "dye":"#123e64",
		"line":"船坞的炉火还亮着。装填，出港！",
		"face":Vector4(1086,167,131,155),
		"eyes":[Vector2(1019,170),Vector2(1098,146)],
		"lights":[Vector2(1053,390),Vector2(1197,582),Vector2(777,826),Vector2(1332,454)]}
}


const LIDS := {
	"kugong":[
		[Vector2(957,278),Vector2(970,267),Vector2(989,261),Vector2(1003,279),Vector2(973,298),Vector2(990,292)],
		[Vector2(1049,248),Vector2(1055,225),Vector2(1088,220),Vector2(1106,218),Vector2(1069,258),Vector2(1100,244)],
		Color("#eca7a0"),Color("#a1585e"),Color("#321526")],
	"algebra":[
		[Vector2(1046,260),Vector2(1052,244),Vector2(1078,235),Vector2(1101,244),Vector2(1060,267),Vector2(1082,263)],
		[Vector2(1145,226),Vector2(1154,202),Vector2(1187,198),Vector2(1207,199),Vector2(1166,232),Vector2(1193,221)],
		Color("#daa6a0"),Color("#865358"),Color("#331c30")],
	"lim_aegis":[
		[Vector2(943,302),Vector2(957,290),Vector2(980,290),Vector2(992,306),Vector2(952,324),Vector2(980,320)],
		[Vector2(1034,291),Vector2(1041,268),Vector2(1069,265),Vector2(1088,260),Vector2(1056,293),Vector2(1078,287)],
		Color("#e7b5a5"),Color("#a56a5c"),Color("#321616")],
	"lim_valkyrie":[
		[Vector2(976,293),Vector2(984,279),Vector2(1001,276),Vector2(1019,293),Vector2(985,315),Vector2(1002,303)],
		[Vector2(1062,264),Vector2(1063,243),Vector2(1090,224),Vector2(1125,228),Vector2(1082,267),Vector2(1109,256)],
		Color("#dc774f"),Color("#8e3827"),Color("#220f13")],
	"lim_marshal":[
		[Vector2(1001,180),Vector2(1011,162),Vector2(1029,163),Vector2(1037,164),Vector2(1015,179),Vector2(1029,174)],
		[Vector2(1075,154),Vector2(1083,142),Vector2(1102,137),Vector2(1118,142),Vector2(1091,157),Vector2(1104,151)],
		Color("#98583c"),Color("#552617"),Color("#24100a")],
}

var pilot_id: String
var _spec: Dictionary
var _hue: Color
var _clock := 0.0
var _arrival := 1.0
var _paint: ShaderMaterial

static func is_featured(pid:String) -> bool:
	return COLLECTION.has(pid)

static func _inventory(store:GameProfileStore, key:String) -> Array:
	var ids:Variant = store.profile.get(key, [])
	return ids if ids is Array else []

static func owns(store:GameProfileStore, pid:String) -> bool:
	return is_featured(pid) and pid in _inventory(store,"owned_pilot_skins")

static func equipped(store:GameProfileStore, pid:String) -> bool:
	return owns(store,pid) and pid in _inventory(store,"equipped_pilot_skins")

static func painting(pid:String) -> Texture2D:
	return load("res://assets/art/editions/"+pid+".png")

static func apply_if_equipped(host:TextureRect, pid:String) -> void:
	if equipped(host.get_node("/root/ProfileStore"),pid):
		preview(host,pid)

static func preview(host:TextureRect, pid:String, debut:=false) -> void:
	if not is_featured(pid):
		return
	host.texture = painting(pid)
	var fx:=PilotSkin.new()
	fx.pilot_id = pid
	fx._spec = COLLECTION[pid]
	fx._hue = Color(fx._spec.color)
	fx._arrival = 0.0 if debut else 1.0
	fx._paint = ShaderMaterial.new()
	fx._paint.shader = PAINT
	fx._paint.set_shader_parameter("face",fx._spec.face)
	fx._paint.set_shader_parameter("edition",COLLECTION.keys().find(pid))
	fx._paint.set_shader_parameter("light",fx._hue)
	fx._paint.set_shader_parameter("arrival",fx._arrival)
	host.material = fx._paint
	host.clip_contents = true
	ArtUI.place(host,fx,Rect2(Vector2.ZERO,host.size))
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta:float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	_arrival = minf(1.0,_arrival+delta*.81)
	_paint.set_shader_parameter("clock",_clock)
	_paint.set_shader_parameter("arrival",_arrival)
	queue_redraw()

func _draw() -> void:

	var factor := maxf(size.x/CANVAS.x,size.y/CANVAS.y)
	draw_set_transform((size-CANVAS*factor)*.5,0,Vector2.ONE*factor)
	match pilot_id:
		"kugong": _rail()
		"algebra": _observatory()
		"lim_aegis": _swords()
		"lim_valkyrie": _circuit()
		"lim_marshal": _foundry()
	for i in _spec.lights.size():
		var glint:=pow(maxf(0,sin(_clock*2.2+i*3.86)),5)
		_star(_spec.lights[i], 6+17*glint,glint)
	for pos in _spec.eyes:
		var eye:Vector2 = pos + (Vector2(-1.,-.7) if pilot_id=="lim_marshal" else Vector2(-3.3,-2.1))
		var phase:=.5+.5*sin(_clock*2)
		_glow(eye,5.5,phase*.43)
		draw_circle(eye,.75+phase*.74,Color(1,1,1,.8),true,-1,true)
	_blink()
	if _arrival < 1.:
		var origin:=Vector2(_spec.face.x,_spec.face.y)
		for i in 66:
			var v:=Vector2.from_angle(i*TAU/66.)
			var p:=origin+v*(128+_arrival*820+97*sin(i*1.43))
			draw_line(p,p+v*(40.+36.*sin(i*2.06)),Color(_hue,(1.-_arrival)*.9),1.6,true)
			if i%4==0:
				_star(p,23*(1.-_arrival),1.-_arrival)

func _blink() -> void:
	var beat:=fmod(_clock,10.7)
	var closure:=maxf(_blink_at(beat-3.),_blink_at(beat-7.88))
	if closure<.01:
		return
	var rig:Array=LIDS[pilot_id]
	var skin:Color=rig[2]
	var shade:Color=rig[3]
	var ink:Color=rig[4]
	for side in 2:
		var anchors:Array=rig[side]
		var corner:Vector2=anchors[0]
		var upper:=PackedVector2Array()
		var lower:=PackedVector2Array()
		var tones:=PackedColorArray()
		var lash:=PackedVector2Array()
		var crease:=PackedVector2Array()
		for step in 25:
			var t:=step/24.
			var line:=corner.bezier_interpolate(anchors[1],anchors[2],anchors[3],t)
			var closed:=corner.bezier_interpolate(anchors[4],anchors[5],anchors[3],t)
			var rim:=line.lerp(closed,closure)
			var mid:=sin(t*PI)
			upper.append(line+Vector2.UP*2.1*mid)
			crease.append(line+Vector2.UP*2.6*mid)
			tones.append(shade.lerp(skin,mid*.46))
			if step>0 and step<24:
				lower.append(rim)
			lash.append(rim)
		lower.reverse()
		for j in lower.size():
			tones.append(skin)
		upper.append_array(lower)
		draw_polygon(upper,tones)
		var thick:=1.9 if pilot_id=="lim_marshal" else 2.9
		draw_polyline(crease,Color(shade,.55),1.8,true)
		draw_polyline(lash,ink,.8,true)
		draw_polyline(lash.slice(2,23),ink,thick*.71,true)
		draw_polyline(lash.slice(6,19),ink,thick,true)
		if pilot_id=="lim_marshal" and side==1:
			var scar:=lash[15]
			draw_line(Vector2(1095,134),scar,Color("#622a1b",.87),3.,true)
		if pilot_id!="lim_marshal":
			for i in 4:
				var p:=lash[(4-i) if side==0 else (20+i)]
				draw_line(p,p+Vector2(-4.5 if side==0 else 4.5,1.7-i),ink,1.28,true)

func _blink_at(offset:float) -> float:
	return 1.-smoothstep(.016,.103 if offset<0. else .158,absf(offset))

func _glow(p:Vector2,r:float,alpha:float) -> void:
	for n in 5:
		draw_circle(p,r*(1.-n*.175),Color(_hue,alpha*(.045+.05*n)),true,-1,true)

func _star(p:Vector2,r:float,alpha:float) -> void:
	if alpha<.025:
		return
	_glow(p,1.28*r,alpha*.65)
	var points:=PackedVector2Array()
	for j in 8:
		var scale_factor:=1. if j%2==0 else .155
		points.append(p+Vector2.from_angle(j*PI*.25+_clock*.3)*r*scale_factor)
	draw_colored_polygon(points,Color(_hue.lerp(Color.WHITE,.71),alpha))

func _streak(p:Vector2, direction:Vector2, alpha:float) -> void:
	var n:=direction.normalized().orthogonal()*1.7
	draw_colored_polygon(PackedVector2Array([p-n,p+direction,p+n]),Color(_hue,alpha))
	_glow(p,10.,alpha*.8)

func _rail() -> void:
	var center := Vector2(668,248)
	_glow(center,81,.51+.28*sin(_clock*2.11))
	_star(center,28+11*sin(_clock*2.1),.81)
	for layer in 3:
		var spin := Basis.from_euler(Vector3(1.12,0.,.18+.93*layer+.15*sin(.73*_clock)))
		var orbit := PackedVector2Array()
		var colors := PackedColorArray()
		for j in 52:
			var theta := j*TAU/51.+_clock*(.37+.16*layer)
			var point := spin*Vector3(117*cos(theta),117*sin(theta),0.)
			var at := center+Vector2(point.x,point.y)*441./(441.-point.z)
			orbit.append(at)
			colors.append(Color(_hue,.08+smoothstep(.69,1.,j/51.)*.63))
		draw_polyline_colors(orbit,colors,1.32,true)
		_crystal(orbit[-1],6.5,_clock*2.+layer*1.4)
	for i in 5:
		var progress:=fposmod(_clock*.19+i*.723,1.)
		var sky:=Vector2(856.-i*86,-142+i*9)+Vector2(-640.,365.)*progress
		_streak(sky,Vector2(115,-67),.82*sin(progress*PI))
	for i in 14:
		var t:=fposmod(_clock*.22+i*.753,1.)
		var p:=Vector2(75.+i*31.+sin(_clock+i)*11.,515.+i%3*21.-t*6.)
		draw_line(p,p+Vector2(2.+sin(t*PI)*11.,0),Color(_hue,sin(t*PI)*.55),1.06,true)

func _observatory() -> void:
	var focus:=Vector2(638,288)
	_glow(focus,126,.4+.3*sin(_clock*2.12))

	for path in 2:
		var turn:=1.-2.*path
		var angle:=-.24 if path==0 else .90
		var phase:=turn*_clock*.68
		for j in 3:
			var f:=phase+TAU/3.*j
			var p:=focus+Vector2(139*cos(f),55*sin(f)).rotated(angle)
			_crystal(p,7+4*sin(f),_clock*turn+j*1.7)
	for i in 12:
		var u:=fposmod(_clock*.19+i*.713,1.)
		var p:=Vector2(732-i*22-103*u,358-u*316.+sin(19.*i)*41.)
		_star(p,12,sin(PI*u)*.83)

func _crystal(p:Vector2, r:float, phase:float) -> void:
	_glow(p,r*2,.72)
	var up:=Vector2(0,-r*1.38)
	var corners:=PackedVector2Array()
	for j in 5:
		var a:=phase+j*PI*.5
		corners.append(p+Vector2(r*cos(a),r*.39*sin(a)))
	for j in 4:
		if corners[j].x <= corners[j+1].x:
			continue
		var bright:=.5+.5*sin(phase+j*PI*.5)
		draw_colored_polygon(PackedVector2Array([p+up,corners[j],corners[j+1]]),_hue.lerp(Color.WHITE,bright))
		draw_colored_polygon(PackedVector2Array([p-up,corners[j],corners[j+1]]),_hue.darkened(.67-.51*bright))
		draw_line(p+up,corners[j],Color.WHITE,1.,true)

func _swords() -> void:
	var starts:=[Vector2(1347,169),Vector2(1435,226),Vector2(1488,307),Vector2(1518,383)]
	var ends:=[Vector2(1437,5),Vector2(1566,47),Vector2(1660,142),Vector2(1671,276)]
	for i in ends.size():
		var t:=fposmod(_clock*.34-i*.13,1.)
		var v:=Vector2(starts[i]).lerp(ends[i],t)
		_star(v,29,sin(PI*t))
	var phase := fposmod(_clock*.21,1.)
	var q := Vector2(1121,607).lerp(Vector2(43,926),phase)
	_streak(q,Vector2(177,-53),.87*sin(phase*PI))
	_star(q,28,sin(phase*PI))

	for j in 13:
		var cycle:=fposmod(_clock*(.079+.007*(j%4))+j*.871,1.)
		var p:=Vector2(fposmod(582.*j-810.*cycle+102*sin(j+_clock),1820.)-80,1053.*cycle-64)
		if p.distance_to(Vector2(1028,285))<162:
			continue
		var turn:=_clock*.78+j*4.4
		var k:=.62+j%5*.22
		var w:=.12+.88*absf(sin(turn*1.77))
		var leaf:=PackedVector2Array()
		var tone:=_hue.lerp(Color("ffc986"),1. if j%3==0 else .15)
		for tip in [Vector2(-12,4),Vector2(-6,1),Vector2(-14,-7),Vector2(-4,-6),Vector2(0,-17),Vector2(4,-7),Vector2(12,-9),Vector2(6,1),Vector2(11,5),Vector2(0,4)]:
			leaf.append(p+(tip*Vector2(w,1)).rotated(turn)*k)
		draw_colored_polygon(leaf,Color(tone,.73))
		draw_line(p+Vector2.DOWN.rotated(turn)*9*k,p-Vector2.DOWN.rotated(turn)*11*k,Color(tone.darkened(.35),.84),1.2,true)

func _circuit() -> void:

	for j in 2:
		var phase:=fposmod(_clock*.68-j*.067,1.)
		for n in 17:
			var u:=maxf(0.,phase-n*.012)
			var point:=Vector2(579.,535.+j*10).bezier_interpolate(Vector2(-15.,582.),Vector2(-131.,642.),Vector2(271.,749.+j*13),u)
			_glow(point,4+8*u,(1.-n/17.)*.8)
	for j in 124:
		var t:=_clock*(.71+.13*(j%4))
		var p:=Vector2(fposmod(441.7*j-t*312,1740),fposmod(207.6*j+t*1016,1016)-34)
		draw_line(p,p+Vector2(-8,26),Color(_hue,.13+.055*(j%4)),1.3,true)
	for i in 3:
		_star(Vector2(31+i*39,585-i*7),20,pow(maxf(0.,sin(_clock*5-i)),3))

func _foundry() -> void:
	for i in 53:
		var t:=fposmod(i*.863+_clock*(.104+.022*(i%4)),1.)
		var p:=Vector2(fposmod(i*519.7+300*t+51*sin(i+_clock*1.78),1720),973-t*1010)
		var fade:=smoothstep(148.,190.,p.distance_to(Vector2(1086,167)))
		_streak(p,Vector2(-7.-6*sin(i+_clock),14.+9.*cos(i)),.87*sin(PI*t)*fade)
	for j in 2:
		var point := Vector2(497,461) if j==0 else Vector2(625,414)
		var flicker := clampf(.45+.33*cos(_clock*13.+j*6.)+.23*sin(_clock*29.+3.*j),.1,1.)
		_glow(point,93,flicker*.6)
		_star(point,40*flicker,.93)
		for k in 11:
			var offset:=k*2.399+j*6.4
			var age:=fposmod(_clock*(.48+.89*absf(sin(offset)))+k*.93,1.)
			var vel:=Vector2(46.+37*cos(offset),-69.+61*sin(offset))
			var q:=point+vel*age+Vector2(0,104.*age*age)
			draw_line(q,q+(vel+Vector2(0,208*age))*.035,Color(_hue,sin(age*PI)*.87),1.6,true)
