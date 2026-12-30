extends Control


const Media=preload("res://scripts/CommunityMedia.gd")
const MID:=Vector2(.5,.5)
const MASK:=Color("#051020b8")
var focus:=MID
var zoom:=1.
var source:Vector2i
var ratio:float
var _finger:=-1
var _offset:=Vector2.ZERO

func configure(dimensions:Vector2i,aspect:float,center:Vector2,factor:float)->void:
	source=dimensions
	ratio=aspect
	focus=center
	zoom=factor
	mouse_filter=MOUSE_FILTER_STOP
	mouse_default_cursor_shape=CURSOR_MOVE
	focus_mode=FOCUS_ALL
	grab_focus()
	queue_redraw()

func selection()->Rect2i:
	return Media.crop_rect(source,ratio,focus,zoom)

func _move(to:Vector2)->void:
	var margin:=Vector2(selection().size)*.5/Vector2(source)
	focus=to.clamp(margin,Vector2.ONE-margin)
	queue_redraw()

func reset()->void:
	zoom=1.
	_move(MID)

func magnify(delta:float)->void:
	zoom=clampf(zoom+delta,1.,4.)
	_move(focus)

func _press(at:Vector2)->void:
	var rect:=selection()
	var point:=at/size
	var mid:=(Vector2(rect.position)+Vector2(rect.size)*.5)/Vector2(source)
	_offset=mid-point if rect.has_point(Vector2i(point*Vector2(source))) else Vector2.ZERO
	_move(point+_offset)

func _gui_input(event:InputEvent)->void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger<0:
			_finger=event.index
			_press(event.position)
		elif event.index==_finger and not event.pressed: _finger=-1
	elif event is InputEventScreenDrag and event.index==_finger: _move(event.position/size+_offset)
	elif event is InputEventMouseButton and event.pressed and _finger<0:
		if event.button_index==MOUSE_BUTTON_LEFT: _press(event.position)
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP: magnify(.25)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: magnify(-.25)
	elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT and _finger<0:
		_move(event.position/size+_offset)
	elif event is InputEventKey and event.pressed:
		var direction:Vector2={KEY_RIGHT:Vector2.RIGHT,KEY_LEFT:Vector2.LEFT,KEY_DOWN:Vector2.DOWN,KEY_UP:Vector2.UP}.get(event.keycode,Vector2.ZERO)
		if direction==Vector2.ZERO: return
		_move(focus+direction*(10 if event.shift_pressed else 1)/Vector2(source))
	else: return
	accept_event()

func _draw()->void:
	if source==Vector2i.ZERO: return
	var rect:=selection()
	var pixel:=size/Vector2(source)
	var r:=Rect2(Vector2(rect.position)*pixel,Vector2(rect.size)*pixel)
	draw_rect(Rect2(0,0,size.x,r.position.y),MASK)
	draw_rect(Rect2(0,r.end.y,size.x,size.y-r.end.y),MASK)
	draw_rect(Rect2(0,r.position.y,r.position.x,r.size.y),MASK)
	draw_rect(Rect2(r.end.x,r.position.y,size.x-r.end.x,r.size.y),MASK)
	for i:int in [1,2]:
		var pos:=r.position+r.size*(i/3.)
		draw_line(Vector2(pos.x,r.position.y),Vector2(pos.x,r.end.y),Color.WHITE*.53,1.)
		draw_line(Vector2(r.position.x,pos.y),Vector2(r.end.x,pos.y),Color.WHITE*.53,1.)
	draw_rect(r,Color("#031521"),false,4.)
	draw_rect(r,ArtUI.GOLD,false,2.)
	var caption:="%d × %d    /    %.2f ×"%[rect.size.x,rect.size.y,zoom]
	if size.x>=196 and size.y>=52:
		draw_rect(Rect2(0,0,196,29),Color("#05101ec9"))
		draw_string(ThemeDB.fallback_font,Vector2(9,20),caption,HORIZONTAL_ALIGNMENT_LEFT,184,15,ArtUI.LIGHT)
