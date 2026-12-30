class_name ExplosionVFX
extends Node2D


var _base_color: Color = Color("#fbbf24")
var _accent_color: Color = Color("#ffffff")
var _impact_style: String = "standard"
var _max_radius: float = 48.0
var _elapsed: float = 0.0
var _duration: float = 0.72
const FX:=preload("res://scripts/ShellEffects.gd")
static var _light:CanvasItemMaterial
var _kind:=FX.BLAST
var _hits:=PackedVector2Array()
var _lite:=false
var _sparks:=PackedVector3Array()
var _inks:=PackedColorArray()
var _smokes:=PackedVector3Array()
var _dmg_label: Label = null
var _beam_from: Vector2 = Vector2.ZERO
var _has_beam: bool = false


static func readout(host:Node2D,point:Vector2,armor:int,loss:int)->void:
	var rows:=Node2D.new()
	rows.position=point-Vector2(0,58)
	rows.z_index=6
	host.add_child(rows)
	for part in [[armor,Color("#7ee9ff"),"盾"],[loss,Color("#ffe596"),""]]:
		if part[0]<=0: continue
		var label:=ArtUI.label(rows,Rect2(-68,0,136,31),"%s−%d"%[part[2],part[0]],22,part[1],"bold",HORIZONTAL_ALIGNMENT_CENTER)
		label.add_theme_color_override("font_outline_color",Color("#0a162b"))
		label.add_theme_constant_override("outline_size",6)
		if armor>0 and loss>0 and part[2]=="盾": label.position.y-=25
	var tween:=rows.create_tween().set_parallel()
	tween.tween_property(rows,"position:y",point.y-98.,.87).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(rows,"modulate:a",0.,.38).set_delay(.49)
	tween.chain().tween_callback(rows.queue_free)

func setup(
	p_pos: Vector2,
	p_radius: float,
	p_color: Color,
	damage_text: String = "",
	impact_spec: Dictionary = {},
	beam_origin: Vector2 = Vector2.INF
) -> void:
	position = p_pos
	_max_radius = maxf(26.0, p_radius)
	_base_color = p_color
	_impact_style = str(impact_spec.get("style", "standard"))
	var cols: Variant = impact_spec.get("colors", [])
	if typeof(cols) == TYPE_ARRAY and not cols.is_empty():
		_base_color = cols[0]
		_accent_color = cols[cols.size() - 1]
	else:
		_accent_color = p_color.lightened(0.45)

	if beam_origin != Vector2.INF:
		_beam_from = beam_origin - p_pos
		_has_beam = true

	_kind=FX.family(impact_spec.get("sim",""))
	_hits=impact_spec.get("hits",PackedVector2Array())
	_lite=impact_spec.get("lite",false)
	if _kind==FX.BLAST or _impact_style!="standard":
		if not _light:
			_light=CanvasItemMaterial.new()
			_light.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
		material=_light
	else:

		_accent_color=FX.TINT[_kind].lightened(.42)
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(abs(p_pos.x*31.+p_pos.y*17.))+7
	var count:=clampi(int(_max_radius*.46),13,36)
	if _kind!=FX.BLAST: count=ceili(count*.6)
	if _lite: count=mini(count,7)
	for i in count:
		var a:=rng.randf_range(0.,TAU)
		var v:=Vector2.from_angle(a)*rng.randf_range(105.,284.)*minf(_max_radius/42.,1.7)
		_sparks.append(Vector3(v.x,v.y-45.,rng.randf_range(.95,2.65)))
		_inks.append(_base_color.lerp(_accent_color,rng.randf_range(.16,.95)))
	for i in (2 if _lite else 5):
		var p:=Vector2.from_angle(rng.randf_range(0.,TAU))*rng.randf_range(4.,_max_radius*.47)
		_smokes.append(Vector3(p.x,p.y,rng.randf_range(6.,13.)))

	if not damage_text.is_empty():
		_dmg_label = Label.new()
		_dmg_label.text = damage_text
		_dmg_label.position = Vector2(-42.0, -36.0)
		_dmg_label.add_theme_font_size_override("font_size", 23)
		_dmg_label.add_theme_color_override("font_color", Color("#fef08a"))
		_dmg_label.add_theme_color_override("font_outline_color", Color("#0f172a"))
		_dmg_label.add_theme_constant_override("outline_size", 5)
		var normal_mat := CanvasItemMaterial.new()
		normal_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
		_dmg_label.material = normal_mat
		add_child(_dmg_label)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return

	if _dmg_label != null:
		_dmg_label.position.y -= 42.0 * delta
		var fade := 1.0 - clampf((_elapsed - 0.35) / 0.37, 0.0, 1.0)
		_dmg_label.modulate.a = fade

	queue_redraw()


func _draw() -> void:
	var t := clampf(_elapsed / _duration, 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 3.0)


	if _has_beam and t < 0.45:
		var ba := 1.0 - (t / 0.45)
		draw_line(_beam_from, Vector2.ZERO, Color(_base_color.r, _base_color.g, _base_color.b, ba * 0.85), 8.0 * ba)
		draw_line(_beam_from, Vector2.ZERO, Color(1, 1, 1, ba), 3.0 * ba)


	for sm in _smokes:
		var p:=Vector2(sm.x*(1.+t*.57),sm.y-t*(sm.z+14.))
		ArtUI.dot(self,p,sm.z+11.*t,Color(_base_color,(1.-t)*.19))


	if t < 0.38:
		var ft := 1.0 - (t / 0.38)
		draw_circle(Vector2.ZERO, _max_radius * 0.72 * ease_out, Color(1.0, 0.97, 0.85, ft * 0.85))
		draw_circle(Vector2.ZERO, _max_radius * 0.42 * ft, Color(1.0, 1.0, 1.0, ft))


	var ring1_r := _max_radius * (0.25 + ease_out * 1.15)
	var ring2_r := _max_radius * (0.12 + ease_out * 0.82)
	var end:=TAU
	if _kind in [FX.WATER,FX.FLAME,FX.ICE,FX.ROCK,FX.HEAL]:
		draw_set_transform(Vector2.ZERO,0.,Vector2(1.,.31))
		end=PI
	draw_arc(Vector2.ZERO,ring1_r,0.,end,22 if _lite else 36,Color(_base_color,(1.-t)*.79),lerpf(4.7,1.2,t))
	if not _lite:
		draw_arc(Vector2.ZERO,ring2_r,0.,end,32,Color(_accent_color,(1.-t)*.72),lerpf(3.1,.8,t))
	if end!=TAU: draw_set_transform(Vector2.ZERO,0.)
	FX.impact(self,_kind,t,_max_radius,_hits,_lite)
	if _has_beam and _kind==FX.RAIL and t<.51:
		draw_line(_beam_from,Vector2.ZERO,Color(_accent_color,1.-t*1.9),2.)


	if _impact_style == "thunder":
		draw_line(Vector2(0, -180.0 * (1.0 - t * 0.3)), Vector2(-8, -90), Color(_accent_color.r, _accent_color.g, _accent_color.b, 1.0 - t), 4.5)
		draw_line(Vector2(-8, -90), Vector2(6, -35), Color(1, 1, 1, 1.0 - t), 3.5)
		draw_line(Vector2(6, -35), Vector2.ZERO, Color(_base_color.r, _base_color.g, _base_color.b, 1.0 - t), 4.0)
	elif _impact_style == "frost":
		for i in range(6):
			var a := float(i) * (TAU / 6.0)
			draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * ring1_r * 0.9, Color(_accent_color.r, _accent_color.g, _accent_color.b, (1.0 - t) * 0.85), 2.5)
	elif _impact_style == "cyber":
		for i in range(8):
			var a := float(i) * (TAU / 8.0) + t
			var p := Vector2(cos(a), sin(a)) * ring2_r
			draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color(_accent_color.r, _accent_color.g, _accent_color.b, 1.0 - t), true)
	elif _impact_style == "lava":
		draw_rect(Rect2(-12.0 * (1.0 - t * 0.5), -ring1_r * 1.3, 24.0 * (1.0 - t * 0.5), ring1_r * 1.3), Color(_base_color.r, _base_color.g, _base_color.b, (1.0 - t) * 0.7), true)
	elif _impact_style == "supernova":

		for i in 4:
			var direction := Vector2.from_angle(i*PI/2.)
			var side := direction.orthogonal() * _max_radius * .13
			var tip := direction * ring1_r * (1.56 if i%2==0 else 1.04)
			draw_colored_polygon(PackedVector2Array([side,tip,-side]),Color(_base_color,(1.-t)*.82))
			draw_line(Vector2.ZERO,tip,Color(Color.WHITE,1.-t),2.5,true)
	elif _impact_style == "sword":
		for i in range(-2,3):
			var blade := Vector2.UP.rotated(i*.42)
			var guard := blade.orthogonal()*_max_radius*.135
			var point := blade*ring2_r*(.25+.07*absf(i))
			var hilt := point+blade*_max_radius*(.9-.11*absf(i))
			draw_line(point,hilt,Color(_base_color,1.-t),6.,true)
			draw_line(point,hilt,Color(Color.WHITE,1.-t),1.6,true)
			draw_line(hilt-guard,hilt+guard,Color(_accent_color,1.-t),3.,true)
			draw_line(hilt,hilt+blade*14,Color(_accent_color,1.-t),3.,true)
	elif _impact_style == "holy":
		for i in range(-2,3):
			var foot := Vector2(i*ring2_r*.36,0.)
			var peak := foot+Vector2.UP*minf(_max_radius*2.4,185.)*(1.-absf(i)*.17)
			draw_line(foot,peak,Color(_base_color,(1.-t)*.32),13.,true)
			draw_line(foot,peak,Color(_accent_color,1.-t),4. if i==0 else 1.8,true)
		draw_set_transform(Vector2.ZERO,0,Vector2(1,.29))
		draw_arc(Vector2.ZERO,ring1_r,0.,TAU,48,Color(Color.WHITE,1.-t),3.,true)
		draw_set_transform(Vector2.ZERO,0.)
	elif _impact_style == "void":

		for i in 3:
			draw_set_transform(Vector2.ZERO,-.31+i*1.03,Vector2(1,.38))
			var a := (1. if i%2==0 else -1.)*t*TAU
			var r := _max_radius*(1.47-t*.93-i*.08)
			draw_arc(Vector2.ZERO,r,a,a+PI*1.58,32,Color(_base_color,1.-t),4.,true)
			draw_arc(Vector2.ZERO,r,a,a+1.2,18,Color(_accent_color,1.-t),3.,true)
		draw_set_transform(Vector2.ZERO,0.)
	elif _impact_style == "sakura":
		for i in 10:
			var petal := Vector2.from_angle(i*TAU/10.+t)*ring1_r
			draw_set_transform(petal,i*.78+t*4.,Vector2(1.,1.55))
			for sign_value in [-1.,1.]:
				draw_circle(Vector2(sign_value*2.,-1.),3.5,Color(_base_color,1.-t),true,-1.,true)
			draw_line(Vector2(0.,-1.),Vector2(0.,5.),Color(_accent_color,1.-t),2.,true)
		draw_set_transform(Vector2.ZERO,0.)
	elif _impact_style == "gold":
		for i in range(4):
			var a := float(i) * (TAU / 4.0)
			draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * ring1_r * 1.15, Color(1.0, 0.95, 0.75, (1.0 - t) * 0.9), 2.5)


	var alpha:=1.-smoothstep(.23,.97,t)
	if alpha<.01: return
	var pts:=PackedVector2Array()
	var colors:=PackedColorArray()
	var drag:=2.45
	var travel:=(1.-exp(-drag*_elapsed))/drag
	var limit:=Vector2(0,380./drag)
	for i in _sparks.size():
		var s:=_sparks[i]
		var u:=Vector2(s.x,s.y)-limit
		var center:=u*travel+limit*_elapsed
		var tail:=(u*(1.-drag*travel)+limit)*.052
		var c:=Color(_inks[i],alpha)
		FX.spike(pts,colors,center-tail,center+tail*.4,s.z*(1.-t*.55),c.lightened(.55),c)
	ArtUI.quads(self,pts,colors)
