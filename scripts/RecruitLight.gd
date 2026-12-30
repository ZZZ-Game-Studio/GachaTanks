extends RefCounted


static var _falloff: GradientTexture2D
static var _add: CanvasItemMaterial

static func additive() -> CanvasItemMaterial:
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add

static func glow(c: CanvasItem, center: Vector2, radius: float, color: Color, height := 1.0) -> void:
	if radius < 0.25 or color.a <= .002: return
	if _falloff == null:
		_falloff = GradientTexture2D.new()
		_falloff.width = 192
		_falloff.height = 192
		_falloff.fill = GradientTexture2D.FILL_RADIAL
		_falloff.fill_from = Vector2(.5,.5)
		_falloff.fill_to = Vector2(1.,.5)
		_falloff.gradient = Gradient.new()
		_falloff.gradient.offsets = PackedFloat32Array([0.,.052,.12,.25,.48,.8,1.])
		_falloff.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.91),Color(1,1,1,.64),Color(1,1,1,.32),Color(1,1,1,.12),Color(1,1,1,.016),Color(1,1,1,0)])
	var half_size := Vector2(radius,radius*height)
	c.draw_texture_rect(_falloff,Rect2(center-half_size,half_size*2.),false,color)

static func glint(c: CanvasItem, pt: Vector2, r: float, color: Color, tilt := 0.0) -> void:
	if r < .26 or color.a <= .002: return
	var a := Vector2.from_angle(tilt)*r
	var b := a.orthogonal()*.73
	c.draw_colored_polygon(PackedVector2Array([pt+a,pt+(a+b)*.125,pt+b,pt+(b-a)*.125,pt-a,pt-(a+b)*.125,pt-b,pt+(a-b)*.125]),color)

static func beam(c: CanvasItem, head: Vector2, tail: Vector2, width: float, color: Color, end_alpha := 0.) -> void:
	var side := (head-tail).normalized().orthogonal() * width
	var clear := Color(color, end_alpha)
	c.draw_polygon(PackedVector2Array([head+side,head-side,tail-side*.28,tail+side*.28]),PackedColorArray([color,color,clear,clear]))

static func five(c:CanvasItem, center:Vector2, radius:float, col:Color) -> void:
	var pts := PackedVector2Array()
	for j in 10:
		pts.append(center+Vector2.from_angle(j*TAU/10.-PI/2.)*radius*(1. if j%2==0 else .48))
	c.draw_colored_polygon(pts,col)
