extends Node2D


const TILE:=128
const GUARD:=4
class Patches extends Node2D:
	var image:Texture2D
	var rects:Array[Rect2]=[]
	func _draw()->void:
		for r in rects: draw_texture_rect_region(image,r,r,Color.WHITE,false,false)

var _patch:=Patches.new()
var _dry:Array[Rect2]=[]
var _regions:Array[Rect2i]=[]
var _saved:Array[PackedByteArray]=[]
var _profile:=PackedByteArray()
var _lost:=0
const LIMIT:=1664

const SETTLE:=18
var _still:=0
var _active:=false
var _view:=SubViewport.new()
var _plate:=Sprite2D.new()
var _blank:ImageTexture
var _left:=0
var _top:=0
var _bottom:=0
var opaque_from:=Terrain2D.GRID_H
var _middle:=Vector2i(-1,-1)
var _wet:=Vector2i(-1,-1)
var _y_range:=Vector2i(-1,-1)

func _init()->void:
	_view.disable_3d=true
	_view.transparent_bg=true
	_view.gui_disable_input=true
	_view.world_2d=World2D.new()
	_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(_view)
	_plate.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_plate.centered=false
	_plate.region_enabled=true
	_view.add_child(_plate)
	var empty:=Image.create(1,1,false,Image.FORMAT_R8)
	empty.fill(Color.BLACK)
	_blank=ImageTexture.create_from_image(empty)
	var ink:=CanvasItemMaterial.new()
	ink.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material=ink
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_patch.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_patch)
	visible=false

func invalidate(land:Terrain2D)->void:
	_still=0
	if not _active: return
	_active=false
	_saved.clear()
	_profile.clear()
	_patch.rects.clear()
	land.get_parent().queue_redraw()
	visible=false
	_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	land._sprite.visible=true
	land._sprite.region_rect=Rect2(0,land._show_from,land.cols,land._show_to-land._show_from)
	land._sprite.position=Vector2(0,land._show_from)

func _paint(land:Terrain2D,edge:int)->void:
	var width:=mini(land.cols,LIMIT)
	_left=clampi(edge-(width-Terrain2D.GRID_W)/2,0,land.cols-width)


	var extent:=Vector2i(width,Terrain2D.GRID_H)
	if _view.size!=extent: _view.size=extent
	var top:=maxi(0,land._top_row-5)
	_plate.texture=land.terrain_texture
	_plate.position=Vector2(0,top)
	_plate.region_rect=Rect2(_left,top,width,Terrain2D.GRID_H-top)
	var source:=land._material.duplicate() as ShaderMaterial
	source.set_shader_parameter("matter",_blank)
	_plate.material=source
	_regions.clear()
	_saved.clear()
	_lost=0
	_patch.image=land.terrain_texture
	_patch.material=land._material
	_profile=land._profile_bytes.duplicate()
	for x in range(_left,_left+width,TILE):
		var a:=maxi(0,x-GUARD)
		var end:=mini(land.cols,x+TILE+GUARD)
		var r:=Rect2i(a,0,end-a,Terrain2D.GRID_H)
		_regions.append(r)
		_saved.append(land.terrain_image.get_region(r).get_data())
	_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	_active=true


	opaque_from=land.grid.rfind(0)/land.cols+3
	land.get_parent().queue_redraw()
	_y_range=Vector2i(-1,-1)
	visible=true

func _mark(land:Terrain2D)->void:
	for i in _saved.size():
		if _saved[i].is_empty(): continue
		var box:=_regions[i]
		var a:=box.position.x*4
		var z:=box.end.x*4
		if _profile.slice(a,z)!=land._profile_bytes.slice(a,z) or _saved[i]!=land.terrain_image.get_region(box).get_data():
			_saved[i]=PackedByteArray()
			_lost+=1
			_y_range=Vector2i(-1,-1)
			if _lost*3>=_saved.size()*2:
				invalidate(land)
				return
	opaque_from=Terrain2D.GRID_H
	land.get_parent().queue_redraw()

func refresh(land:Terrain2D, camera:Camera2D, fluid_change:bool, solid_change:=false)->void:
	if solid_change:
		_still=0
		if not _active: return
	if land.quality>0:


		var v:=land.get_viewport()
		var p:=-v.canvas_transform.origin
		if (camera.zoom!=Vector2.ONE or p!=p.round() or camera.position!=p
				or v.get_texture().get_size()!=Vector2(Terrain2D.GRID_W,Terrain2D.GRID_H)):
			invalidate(land)
			return


	var origin:float=-land.get_viewport().canvas_transform.origin.x/camera.zoom.x
	var edge:=clampi(floori(minf(origin,camera.position.x)),0,land.cols-Terrain2D.GRID_W)
	var end:=mini(land.cols,ceili(maxf(origin,camera.position.x))+Terrain2D.GRID_W)
	if _active and (edge<_left or end>_left+_view.size.x):
		invalidate(land)
	if end-edge>LIMIT: return
	if solid_change:
		if not _active: return
		_mark(land)
		if not _active: return
	elif not _active or _lost:
		_still+=1
		if _still>=SETTLE:
			_paint(land,edge+(end-edge-Terrain2D.GRID_W)/2)
			fluid_change=true
		elif not _active:
			return
	if fluid_change:
		_wet=land._wet_rows
		var ice:=land._ice_rows
		if land.quality>0 and ice.y>=0:
			if _wet.y<0: _wet=ice
			else: _wet=Vector2i(mini(ice.x,_wet.x),maxi(ice.y,_wet.y))
		crop(land)


func crop(land:Terrain2D)->void:
	var rows:=Vector2i(land._show_from,land._show_to)
	var span:=Vector2i(clampi(_wet.x,rows.x,rows.y),clampi(_wet.y,rows.x,rows.y))
	if _y_range==rows and _middle==span: return
	_middle=span
	_y_range=rows
	_top=rows.x
	if _bottom!=rows.y: land.get_parent().queue_redraw()
	_bottom=rows.y
	var sprite:=land._sprite
	sprite.visible=_middle.y>_middle.x
	sprite.region_rect=Rect2(0,_middle.x,land.cols,maxi(1,_middle.y-_middle.x))
	sprite.position=Vector2(0,_middle.x)
	_dry.clear()
	_patch.rects.clear()
	_band(_top,_middle.x)
	_band(_middle.y,_bottom)
	_patch.queue_redraw()
	queue_redraw()

func _band(top:int,bottom:int)->void:
	if bottom<=top: return
	var a:=0
	while a<_saved.size():
		var b:=a+1
		var live:=_saved[a].is_empty()
		while b<_saved.size() and live==_saved[b].is_empty(): b+=1
		var end:=mini(_view.size.x,b*TILE)
		var rect:=Rect2(_left+a*TILE,top,end-a*TILE,bottom-top)
		if live: _patch.rects.append(rect)
		else: _dry.append(rect)
		a=b

func _draw()->void:
	for target in _dry:
		var source:=target
		source.position.x-=_left

		source.position+=Vector2(.003,.003)
		draw_texture_rect_region(_view.get_texture(),target,source,Color.WHITE,false,false)
