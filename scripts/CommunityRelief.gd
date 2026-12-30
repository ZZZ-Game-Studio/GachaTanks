class_name CommunityRelief
extends Control


signal edits_changed
const HISTORY:=48
var _undo:Array=[]
var _redo:Array=[]
var profile:Array=[]
var drawing:=false
var previous:=-1
var author:=true

func configure(values:Array,editable:=true)->void:
	author=editable
	profile=values.duplicate()
	_undo.clear()
	_redo.clear()
	if not profile:
		profile.resize(CommunityCatalog.HEIGHTS)
		profile.fill(435)
	mouse_filter=MOUSE_FILTER_STOP if author else MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape=CURSOR_CROSS if author else CURSOR_ARROW
	queue_redraw()

func _remember()->void:
	if _undo.size()>=HISTORY: _undo.pop_front()
	_undo.append(profile.duplicate())
	_redo.clear()
	edits_changed.emit()

func _restore(stack:Array,other:Array)->void:
	if not stack or drawing: return
	other.append(profile.duplicate())
	profile=stack.pop_back()
	previous=-1
	edits_changed.emit()
	queue_redraw()

func undo()->void:
	_restore(_undo,_redo)

func redo()->void:
	_restore(_redo,_undo)

func can_undo()->bool: return not _undo.is_empty()
func can_redo()->bool: return not _redo.is_empty()

func reset()->void:
	_remember()
	profile.fill(435)
	queue_redraw()

func soften()->void:
	_remember()
	var last:Array=_undo.back()
	for i in range(1,profile.size()-1):
		profile[i]=roundi((last[i-1]+2.*last[i]+last[i+1])*.25)
	queue_redraw()

func _draw()->void:
	if not profile: return
	if author:
		draw_rect(Rect2(Vector2.ZERO,size),Color(ArtUI.INK,.44))
		for x in 17:
			draw_line(Vector2(size.x*x/16.,0),Vector2(size.x*x/16.,size.y),Color(ArtUI.OCEAN,.16))
		for y in 9:
			draw_line(Vector2(0,size.y*y/8.),Vector2(size.x,size.y*y/8.),Color(Color.WHITE,.12))
	var pts:=PackedVector2Array()
	for i in profile.size():
		pts.append(Vector2(i*size.x/(profile.size()-1),(.05+.9*inverse_lerp(264.,536.,profile[i]))*size.y))
	var poly:=pts.duplicate()
	poly.append(size)
	poly.append(Vector2(0,size.y))
	draw_colored_polygon(poly,Color("#06192bec"))
	draw_polyline(pts,ArtUI.OCEAN,3,true)
	if author:
		for i in range(0,pts.size(),4):
			draw_circle(pts[i],4.,ArtUI.GOLD)

func paint(where:Vector2)->void:
	var cell:=clampi(roundi(where.x*(profile.size()-1)/size.x),0,profile.size()-1)
	var value:=clampi(roundi(lerpf(264.,536.,(where.y/size.y-.05)/.9)),264,536)
	if previous>=0 and cell!=previous:
		var old:=int(profile[previous])
		for i in range(previous,cell,signi(cell-previous)):
			profile[i]=roundi(lerpf(old,value,float(i-previous)/(cell-previous)))
	profile[cell]=value
	previous=cell
	queue_redraw()

func _gui_input(e:InputEvent)->void:
	if not author: return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT or e is InputEventScreenTouch:
		drawing=e.pressed
		previous=-1
		if drawing:
			_remember()
			paint(e.position)
		else: edits_changed.emit()
		accept_event()
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and drawing:
		paint(e.position)
		accept_event()
