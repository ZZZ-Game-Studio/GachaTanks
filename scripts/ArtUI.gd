class_name ArtUI
extends RefCounted

const GOLD := Color("#ffd383")
const LIGHT := Color("#fff7e6")
const DIM := Color("#b2c6d5")
const OCEAN := Color("#74dfeb")
const INK := Color("#081320")
const PANEL := Color("#0e1d2de8")
const LINE := Color("#304457")
const TYPE := "res://assets/type/"
const ART := "res://assets/art/"
const FACES := ["kugong","algebra","lim_aegis","lim_valkyrie","lim_marshal"]
const FACTIONS := ["star","arcane","xian","wild","iron"]


const SKILL_ATLAS:=preload("res://assets/art/instruments/skills.svg")
const MARKS:=[
	"boost", "shield", "dash", "aps", "bridge", "flare", "repair", "scan",
	"mine", "turbo", "cloak", "vortex", "jump", "overrun", "phase", "anchor",
	"deflect", "reactive", "mirror", "wall", "borer", "turret", "medic", "twin",
	"powder", "detonate", "copy", "emp", "smoke", "wind", "decoy", "ice",
	"radar", "airdrop", "airstrike", "rewind", "convert", "auto_aps", "armour", "rescue",
	"field_repair", "stabilizer", "capacitor", "fortress", "resupply", "speed", "align", "surge",
	"escort", "orbital", "prism", "fan", "tree", "blitz", "tide", "empty"
]
const DRIVER_MARKS:={
	"lab":["fortress","orbital"],"control":["align","prism"],"spark":["surge","fan"],
	"grove":["escort","tree"],"rush":["speed","blitz"],"splash":["resupply","tide"]
}
static var _marks:Dictionary={}

static func skill_icon(id:String,pilot:Dictionary={}) -> AtlasTexture:
	if id=="special" or id=="ultimate":
		id=DRIVER_MARKS.get(pilot.get("kit","lab"),DRIVER_MARKS.lab)[int(id=="ultimate")]
	if not _marks.has(id):
		var i:=MARKS.find(id)
		if i<0: return skill_icon("empty")
		var mark:=AtlasTexture.new()
		mark.atlas=SKILL_ATLAS
		mark.region=Rect2((i%8)*96,(i/8)*96,96,96)
		mark.filter_clip=true
		_marks[id]=mark
	return _marks[id]

static func skill_image(host:Node,rect:Rect2,id:String,pilot:Dictionary={}) -> TextureRect:
	var view:=image(host,rect,skill_icon(id,pilot),TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	view.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return view


static var _spot:GradientTexture2D

static func dot(c:CanvasItem, p:Vector2, r:float, tint:Color)->void:
	if not _spot:
		_spot=GradientTexture2D.new()
		_spot.width=16
		_spot.height=16
		_spot.use_hdr=false
		_spot.fill=GradientTexture2D.FILL_RADIAL
		_spot.fill_from=Vector2(.5,.5)
		_spot.fill_to=Vector2(1.,.5)
		var falloff:=Gradient.new()
		falloff.offsets=PackedFloat32Array([0.,.69,.89,1.])
		falloff.colors=PackedColorArray([Color.WHITE,Color.WHITE,Color(1,1,1,.77),Color(1,1,1,0)])
		_spot.gradient=falloff
	var side:=Vector2.ONE*(r*1.12)
	c.draw_texture_rect(_spot,Rect2(p-side,side*2.),false,tint)


static var _quad_indices:Dictionary = {}
static func quads(c:CanvasItem, points:PackedVector2Array, inks:PackedColorArray)->void:
	var count:=points.size()/4
	if not count: return
	if not _quad_indices.has(count):
		var idx:=PackedInt32Array()
		idx.resize(count*6)
		for j in count:
			var k:=j*6
			var a:=j*4
			idx[k]=a
			idx[k+1]=a+1
			idx[k+2]=a+2
			idx[k+3]=a+2
			idx[k+4]=a+3
			idx[k+5]=a
		_quad_indices[count]=idx
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_quad_indices[count],points,inks)


const FAMILIES := {"latin":"BarlowCondensed_700Bold.ttf","italic":"BarlowCondensed_700Bold_Italic.ttf","serif":"DisplaySerif.otf","bold":"DisplaySans.otf"}
static var _fonts:Dictionary={}
static var _buttons:Dictionary={}

static func font(which:String) -> Font:
	if not _fonts.has(which):
		_fonts[which]=load(TYPE+str(FAMILIES[which]))
	return _fonts[which]

static func place(host:Node, item:Control, dest:Rect2) -> void:
	host.add_child(item)
	item.position = dest.position
	item.size = dest.size
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE

static func box(host:Node, dest:Rect2, color:Color) -> ColorRect:
	var p := ColorRect.new()
	p.color = color
	place(host,p,dest)
	return p

static func layer(host:Node, dest:Rect2) -> Control:
	var p := Control.new()
	place(host,p,dest)
	p.clip_contents = true
	return p

static func label(host:Node, dest:Rect2, value:String, px:int=16, ink:Color=LIGHT, family:String="", align:HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT, multiline:bool=false) -> Label:
	var p := Label.new()
	if family!="":
		p.add_theme_font_override("font",font(family))
	p.add_theme_font_size_override("font_size",px)
	p.add_theme_color_override("font_color",ink)
	p.horizontal_alignment=align
	p.vertical_alignment=VERTICAL_ALIGNMENT_TOP if multiline else VERTICAL_ALIGNMENT_CENTER
	p.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	p.clip_text=true
	if multiline:
		p.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		p.add_theme_constant_override("line_spacing",3)
	p.text=value
	place(host,p,dest)
	return p


static var _ammunition:Dictionary={}

static func tex(group:String,id:String,backup:String="") -> Texture2D:
	var path:=ART+group+"/"+id+".webp"
	if group=="ammo" and _ammunition.has(path):
		var reused:Texture2D=_ammunition[path]
		_ammunition.erase(path)
		_ammunition[path]=reused
		return reused
	if ResourceLoader.exists(path):
		var tex2d:Texture2D=load(path)
		if group=="ammo" and tex2d:
			if _ammunition.size()>=32:
				_ammunition.erase(_ammunition.keys()[0])
			_ammunition[path]=tex2d
		return tex2d
	if not backup.is_empty() and ResourceLoader.exists(backup):
		return load(backup)
	return null

static func hero(id:String) -> Texture2D:
	return tex("key" if id in FACES else "card",id,ART+"thumb/"+id+".webp")

static func avatar(id:String) -> Texture2D:
	return tex("icons",id)


static var _land_id:=""
static var _last_land:Texture2D
static var _queued_field:=""
static var _reading_field:=false


static func prepare_field(tree:SceneTree,id:String)->void:
	if OS.has_feature("web") or not id.is_valid_identifier(): return
	_queued_field=id
	if _reading_field: return
	_reading_field=true
	while _queued_field!=_land_id:
		var wanted:=_queued_field
		var path:=ART+"field/"+wanted+".webp"
		if not ResourceLoader.exists(path): break
		if ResourceLoader.load_threaded_request(path,"Texture2D")!=OK: break
		while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		var tex2d:=ResourceLoader.load_threaded_get(path) as Texture2D
		if not tex2d: break
		if _queued_field==wanted:
			_land_id=wanted
			_last_land=tex2d
	_reading_field=false

static func landscape(id:String) -> Texture2D:
	_queued_field=id
	if _last_land and id==_land_id: return _last_land
	_land_id=id
	_last_land=tex("field",id,ART+"field/rain.webp")
	return _last_land


static func field_preview(id:String) -> Texture2D:
	if not id.is_valid_identifier(): return landscape("rain")
	var path:=ART+"field_mips/"+id+".res"
	return load(path) if ResourceLoader.exists(path) else landscape(id)

static func image(host:Node,dest:Rect2,t:Texture2D,mode:TextureRect.StretchMode=TextureRect.STRETCH_KEEP_ASPECT_COVERED) -> TextureRect:
	var v:=TextureRect.new()
	v.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	v.stretch_mode=mode
	v.texture=t
	place(host,v,dest)
	return v

static func fade(host:Node,dest:Rect2,colors:Array,points:Array,vertical:bool=false) -> TextureRect:
	var g:=Gradient.new()
	g.colors=PackedColorArray(colors)
	var stops:=PackedFloat32Array(points)


	var axis:=1 if vertical else 0
	var length:=dest.size[axis]
	if length>=64:
		var first:=maxf(0.,floorf(length*stops[0])-1.) if colors[0].a==0 else 0.
		var last:=minf(length,ceilf(length*stops[-1])+1.) if colors[-1].a==0 else length
		if last>first and last-first<length:
			dest.position[axis]+=first
			dest.size[axis]=last-first
			for i in stops.size():
				stops[i]=(length*stops[i]-first)/(last-first)
	g.offsets=stops
	var t:=GradientTexture2D.new()
	t.width=1 if vertical else 512
	t.height=512 if vertical else 1
	t.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
	t.gradient=g
	return image(host,dest,t,TextureRect.STRETCH_SCALE)

static func style(btn:Button,primary:bool=false,on:bool=false,px:int=16) -> void:
	btn.focus_mode=Control.FOCUS_NONE
	btn.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var palette:=2 if primary else int(on)
	if not _buttons.has(palette):
		var boxes:Dictionary={}
		var fill:=GOLD if primary else (Color("#285264e0") if on else Color("#0b1929dc"))
		var edge:=Color("#ffdf9b") if primary else (OCEAN if on else Color("#7095a777"))
		for state in ["normal","hover","pressed","disabled","hover_pressed"]:
			var bg:=fill
			var line:=edge
			if state.begins_with("hover"):
				bg=fill.lightened(.14)
				line=GOLD if primary else LIGHT
			if state=="pressed":
				bg=fill.darkened(.12)
			if state=="disabled":
				bg=Color("#152434eb")
				line=LINE
			boxes[state]=UIStyle.panel(bg,line,2,6,2,1)
		_buttons[palette]=boxes
	var styles:Dictionary=_buttons[palette]
	var color:=INK if primary else (OCEAN if on else LIGHT)
	btn.begin_bulk_theme_override()
	for state in styles:
		btn.add_theme_stylebox_override(state,styles[state])
	for prop in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		btn.add_theme_color_override(prop,color)
	btn.add_theme_color_override("font_disabled_color",Color("#94aabd"))
	btn.add_theme_font_size_override("font_size",px)
	btn.add_theme_font_override("font",font("bold"))
	btn.end_bulk_theme_override()

static func button(host:Node,dest:Rect2,caption:String,action:Callable,primary:bool=false,px:int=16) -> Button:
	var b:=Button.new()
	style(b,primary,false,px)
	b.text=caption
	place(host,b,dest)
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	if action.is_valid():
		b.pressed.connect(action)
	return b

static func backdrop(host:Control,field:String="rain",alpha:float=.76) -> void:
	var dest:=Rect2(0,0,1280,658)
	image(host,dest,field_preview(field) if alpha>=.65 else landscape(field))
	box(host,dest,Color(INK,alpha))
	fade(host,dest,[Color(INK,.1),Color(INK,.93)],[0,1],true)

static func clear(host:Node) -> void:
	for c in host.get_children():
		host.remove_child(c)
		c.queue_free()

static func slide(node:Control,amount:float=14.) -> Tween:
	var y:float=node.get_meta("origin_y",node.position.y)
	node.set_meta("origin_y",y)
	if node.has_meta("slide"):
		var old:Tween=node.get_meta("slide")
		if old and old.is_valid():
			old.kill()
	node.position.y=y+amount
	node.modulate.a=0
	var tween:=node.create_tween().set_parallel(true)
	node.set_meta("slide",tween)
	tween.tween_property(node,"modulate:a",1.,.24)
	tween.tween_property(node,"position:y",y,.38).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	return tween

static func short_name(p:Dictionary) -> String:
	if p.get("creator_name",false): return str(p.name)
	return str(p.get("name","")).get_slice("·",1) if "·" in str(p.name) else str(p.name)

static func grade(p:Dictionary) -> String:
	return "★".repeat(UIStyle.tier_rank(p.tier))

static func exclusive_id(p:Dictionary)->String:
	return str(p.exclusive_weapon_id) if p.get("exclusive_weapon_id")!=null else ""
