extends Node2D


signal painted

enum Pass { HULL, LINE, TRIM, LITE, RICH, SKY, EDGE }
const SILHOUETTE:=preload("res://assets/art/terrain/silhouette.gdshader")
const MATERIALS:=[
	SILHOUETTE, SILHOUETTE, SILHOUETTE,
	preload("res://assets/art/terrain/field_lite.gdshader"),
	preload("res://assets/art/cutaway.gdshader"),
	preload("res://assets/art/terrain/distance.gdshader"),
	preload("res://assets/art/terrain/ridge.gdshader")
]
static var _done:Dictionary={}
var _screen:Control
var _settings:ConfigFile
var _field:String
var _opponent:String
var _next:=0
var _pending:=-1

static func backdrop(host:Control,background:Texture2D)->void:
	var backing:=ShaderMaterial.new()
	backing.shader=preload("res://assets/art/terrain/preparation.gdshader")
	backing.set_shader_parameter("ink",ArtUI.INK)
	ArtUI.image(host,Rect2(0,0,1280,720),background).material=backing

func setup(screen:Control,settings:ConfigFile,id:String,opponent:String)->void:
	_screen=screen
	_settings=settings
	_field=id if id.is_valid_identifier() else ""
	_opponent=opponent if opponent in ArtUI.FACTIONS else ""
	position=Vector2(80,112)
	_next=Time.get_ticks_msec()+250

func _input(event:InputEvent)->void:
	if (event is InputEventScreenTouch or event is InputEventScreenDrag
			or event is InputEventMouse or event is InputEventKey):
		_next=Time.get_ticks_msec()+250

func _process(_dt:float)->void:
	if _pending>=0:
		_pending=-1
		material=null
		queue_redraw()
		return
	if not is_visible_in_tree() or not get_window().has_focus(): return
	var now:=Time.get_ticks_msec()
	if now<_next: return
	_next=now+90


	var measuring:=_screen.is_processing()
	if not measuring and _field!="":
		ArtUI.landscape(_field)
		_field=""
		return
	if not measuring and _opponent!="":
		ArmorPaint.hull(_opponent)
		_opponent=""
		return
	var rich:=BattleDeck.use_rich(_settings)
	for stage in MATERIALS.size():
		if measuring and stage>=Pass.LITE: return
		if _done.has(stage): continue
		if (stage==Pass.LITE and rich) or (stage>=Pass.RICH and not rich): continue
		_pending=stage
		var ink:=ShaderMaterial.new()
		ink.shader=MATERIALS[stage]
		material=ink
		queue_redraw()
		return
	queue_free()

func _draw()->void:
	if _pending<0: return
	match _pending:
		Pass.LINE: draw_line(Vector2.ZERO,Vector2(6,6),Color.WHITE,2,true)
		Pass.TRIM,Pass.EDGE:
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(6,0),Vector2(5,5)]),Color.WHITE)
		_: draw_texture_rect(ArmorPaint.TUBES,Rect2(0,0,6,6),false)
	_done[_pending]=true
	painted.emit()
