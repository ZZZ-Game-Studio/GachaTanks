class_name CosmeticCardPreview
extends Control


var cosmetic_data:Dictionary={}
var faction:="star"
var chassis:="medium"
var _selected:=false
var _hovered:=false
var _t:=0.
var _next:=0.
var _colors:Array[Color]=[]
var _impact:ExplosionVFX
var _path:Array[Vector2]=[]

func setup(data:Dictionary)->void:
	cosmetic_data=data
	clip_contents=true
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _impact:
		remove_child(_impact)
		_impact.queue_free()
		_impact=null
	var tint:=Color.from_string(data.get("color","#74dfeb"),ArtUI.OCEAN)
	_colors.clear()
	for color in data.get("colors",[]):
		_colors.append(Color.from_string(color,tint))
	if _colors.is_empty(): _colors.append(tint)
	var cat:String=data.get("category","skin")
	if cat=="impact":
		_impact=ExplosionVFX.new()


		_impact.process_mode=Node.PROCESS_MODE_DISABLED
		add_child(_impact)
		_impact.setup(Vector2.ZERO,49.,tint,"",{"style":data.get("style","standard"),"colors":_colors,"lite":true})
		_impact.set_process(false)
		_impact.self_modulate=Color(1.14,1.14,1.14,1.)
	_animate()

func _ready()->void:
	if _impact: _impact.set_process(false)
	_animate()

func select(on:bool)->void:
	_selected=on
	_animate()

func hover(on:bool)->void:
	_hovered=on
	_animate()

func _animate()->void:
	set_process(_selected or _hovered)
	_t=0.
	_next=0.
	queue_redraw()

func _process(delta:float)->void:
	if not is_visible_in_tree(): return
	_t+=delta
	if _t<_next: return
	_next=_t+.05
	queue_redraw()

func _draw()->void:
	if _colors.is_empty() or size.x<=0. or size.y<=0.: return
	var center:=size*.5
	var k:=minf(size.x,size.y)/84.
	var tone:=_colors[0]
	var style:String=cosmetic_data.get("style","")
	var cat:String=cosmetic_data.get("category","skin")
	var clock:=_t if is_processing() else 0.
	draw_rect(Rect2(Vector2.ZERO,size),ArtUI.INK)
	draw_circle(center,37.*k,Color(tone,.08),true,-1,true)
	for i in 4:
		draw_arc(center,38.*k,i*PI*.5+.1,i*PI*.5+1.47,18,Color(tone,.26),1.,true)
	match cat:
		"skin":
			var skin:=CosmeticVFX.get_skin_colors({"skin":cosmetic_data},tone)
			var z:=k*1.28
			ArmorPaint.paint(self,center+Vector2(-2,13)*k,z,faction,skin,16.+sin(clock*2.)*4.,0.,0.,clock,0.,0.,false,skin.accent,Color.TRANSPARENT,chassis)
			for i in 3:
				draw_rect(Rect2(center+Vector2(-19+13*i,25)*k,Vector2(12,4)*k),skin[["shadow","main","accent"][i]])
		"aura":
			draw_set_transform(center+Vector2(0,11)*k,0.,Vector2.ONE*k)
			CosmeticVFX.draw_tank_aura(self,{"aura":cosmetic_data},clock+.43)
		"muzzle":
			draw_set_transform(center-Vector2(19,-7)*k,-.33,Vector2.ONE*k*1.44)
			ArmorPaint.tube(self,faction,0.,tone,tone.lightened(.46),Color.TRANSPARENT,-29.)
			CosmeticVFX.muzzle(self,0.,.78+.22*cos(clock*6.),tone,style)
		"trail":
			_path.clear()
			var end:=.91+.085*sin(clock*3.)
			for i in 25:
				var u:=end*i/24.
				_path.append(center+Vector2(-34.+u*69.,23.-u*26.-sin(u*PI)*23.)*k)
			CosmeticVFX.ribbon(self,_path,Vector2.ZERO,_colors,str(cosmetic_data.id),k)
			ArtUI.dot(self,_path.back(),4.2*k,Color.WHITE)
		"impact":
			if not _impact: return
			_impact.position=center+Vector2(0,11 if style in ["holy","sword","thunder","lava"] else 0)*k
			_impact.scale=Vector2.ONE*k*(.34 if style in ["holy","thunder"] else .48)
			_impact._elapsed=_impact._duration*(.22-.09*sin(clock*5.))
			_impact.queue_redraw()
		"victory":
			VictoryVFX.icon(self,size,style,_colors,clock)
