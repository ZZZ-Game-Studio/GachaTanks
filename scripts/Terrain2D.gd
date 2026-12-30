class_name Terrain2D
extends Node2D


const WIDTH: int = 1280
const HEIGHT: int = 720
const CELL_SIZE: int = 1
const GRID_W: int = 1280
var cols := GRID_W
var world_width := WIDTH
const GRID_H: int = 720
const BASE_FLOOR_Y: int = 708
const BEDROCK_ROW: int = 704
const SCORCH := 8

const PACKED := 64
const LOOSE := 32
const FRACTURE_DEPTH := 9


const LIGHT_SPALL_DEPTH := 2


const BANK_PROBE := 1.45
const BANK_LIFT := .70
enum Spall { FULL, LIGHT, HIGH_EXPLOSIVE }
const LINING_DEPTH := 5
var _tick_credit := 0.0


const FROST_FINISH := 16

enum Mat {
	EMPTY = 0,
	SOIL = 1,
	STONE = 2,
	SAND = 3,
	WATER = 4,
	FIRE = 5,
	TURF = 6,
	FOAM = 7,
}

var current_preset_id: String = "workshop"
var current_preset: Dictionary = {}

var grid: PackedByteArray = PackedByteArray()
var flow := GroundFlow.new()
var soil: SoilField
var _base_y := PackedInt32Array()
var _material:ShaderMaterial
var _skyline:ImageTexture
var _profile_bytes:=PackedByteArray()
const Stamp=preload("res://scripts/FieldStamp.gd")
var _stamp:Stamp


var _ice_rows:=Vector2i(-1,-1)
var _top_row := 0


var _wet_rows:=Vector2i(-1,-1)
var _show_from := -1
var _show_to := -1
var _deck_edge := GRID_H
var _visual_clock := 0.0
var breeze := 0.0
var quality := 2
var _ridge:RidgeDress
var _seed := 0
var _surface_cache: PackedInt32Array = PackedInt32Array()

var terrain_image: Image
var terrain_texture: ImageTexture
const GrainBatch = preload("res://scripts/FallingSand.gd")
var _grains:GrainBatch
var _sprite: Sprite2D
var _dirty: bool = false


signal earth_removed(center:Vector2, radius:float)
var solid_removed := 0
var revision := 0
var _sim_rng: RandomNumberGenerator = RandomNumberGenerator.new()


var mist_zones: Array[Dictionary] = []

const COLORS := {
	"workshop":["#d2a059","#916149","#454259","#efbf75"],
	"quarry":["#efbaa8","#a06159","#59435b","#ffd3ac"],
	"mesa":["#f1a369","#a45044","#57375c","#ffe7a4"],
	"ruins":["#c9b674","#8a6657","#554857","#ffdc9d"],
	"rain":["#76a4a0","#51647b","#2a3d59","#96e4ee"],
	"marsh":["#91bd73","#665d42","#374852","#e4eb92"],
	"ice":["#edfbff","#739dce","#385a89","#c4faff"],
	"neon":["#d482bb","#674878","#303554","#ff8bf0"]
}

func _ready() -> void:
	_grains = GrainBatch.new()
	add_child(_grains)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.region_enabled = true
	_sprite.position = Vector2.ZERO
	_sprite.scale = Vector2(CELL_SIZE, CELL_SIZE)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_material = ShaderMaterial.new()
	_material.shader = preload("res://assets/art/cutaway.gdshader")
	_sprite.material = _material
	add_child(_sprite)
	if DisplayServer.get_name()!="headless":
		_ridge = RidgeDress.new()
		add_child(_ridge)
		if not grid.is_empty():
			_ridge.reset(self,_seed)
			_ridge.update_surface(self)
	if grid.is_empty() and not get_parent() is BattleController:
		generate_hills(1337, "workshop")
	elif not grid.is_empty():
		_bind_material()
		_sprite.texture = terrain_texture
		_crop_sky()


func _process(delta: float) -> void:
	_visual_clock+=delta
	if _ridge and _ridge.visible:
		_ridge.sway(_visual_clock,breeze)
	_material.set_shader_parameter("clock",_visual_clock)
	_material.set_shader_parameter("wind",breeze)
	flush_changes()
	if not mist_zones.is_empty():
		var kept: Array[Dictionary] = []
		for mz in mist_zones:
			mz["ttl"] = float(mz["ttl"]) - delta
			if float(mz["ttl"]) > 0.0:
				kept.append(mz)
		mist_zones = kept
		queue_redraw()


func _draw() -> void:


	draw_rect(Rect2(0,GRID_H-1,cols,256),Color("#0a0f1b"))
	_grains.sync(soil)
	for mz in mist_zones:
		var p: Vector2 = mz["pos"]
		var r: float = float(mz["radius"])
		var col: Color = mz["color"]
		var alpha := clampf(float(mz["ttl"]) / 3.0, 0.15, 0.55)
		draw_circle(p, r, Color(col.r, col.g, col.b, alpha * 0.45))
		draw_arc(p, r * 0.92, 0.0, TAU, 28, Color(col.r, col.g, col.b, alpha * 0.85), 2.0)


func generate_hills(seed_val: int = 1337, preset_id: String = "workshop", width_px: int = WIDTH, layered := true, profile:Array=[]) -> void:
	if _stamp: _stamp.invalidate(self)
	soil = null
	_ice_rows=Vector2i(-1,-1)
	_tick_credit = 0.
	flow.live = false
	cols = maxi(GRID_W, ceili(width_px/2.0)*2)
	world_width = cols * CELL_SIZE
	if terrain_image != null and terrain_image.get_width() != cols:
		terrain_image = null
		terrain_texture = null
	current_preset_id = preset_id
	_seed = seed_val
	_sim_rng.seed = seed_val
	mist_zones.clear()

	var reg := get_node_or_null("/root/DataRegistry") as GameDataRegistry
	if reg != null:
		current_preset = reg.get_map(preset_id)
	else:
		current_preset = {}

	var roughness := float(current_preset.get("roughness", 0.12))
	var has_water := bool(current_preset.get("has_water_basin", preset_id in ["rain", "marsh", "ruins", "ice"]))
	var has_rocks := bool(current_preset.get("has_rock_outcrops", preset_id in ["quarry", "ruins", "mesa", "neon"]))

	terrain_image = Image.create(cols,GRID_H,false,Image.FORMAT_R8)
	terrain_image.fill(Color.BLACK)
	_surface_cache.resize(cols)
	_show_from = -1
	_show_to = -1
	_deck_edge = GRID_H
	_skyline = null
	_base_y.resize(cols)
	var turf := Color(Mat.TURF/255.0,0,0)
	var stone := Color(Mat.STONE/255.0,0,0)
	var soil := Color(Mat.SOIL/255.0,0,0)
	var sand := Color(Mat.SAND/255.0,0,0)


	var stone_depth := (56 if has_rocks else 112)
	var packed := Color((Mat.SOIL|PACKED)/255.0,0,0)

	var p1 := _sim_rng.randf_range(0.0, TAU)
	var p2 := _sim_rng.randf_range(0.0, TAU)
	var p3 := _sim_rng.randf_range(0.0, TAU)

	for gx in range(cols):
		var nx := float(gx % GRID_W) / float(GRID_W)

		var section := smoothstep(1024.0,1420.0,float(gx))
		var morph := section*sin(gx*.0032)*.68
		var base_y := 130.0
		var ridge := sin(nx * PI) * 21.0
		var w1 := sin(nx * TAU * 2.0 + p1 + morph) * (8.5 + roughness * 38.0)
		var w2 := sin(nx * TAU * 3.0 + p2 - morph) * (4.5 + roughness * 18.0)
		var w3 := sin(nx * TAU * 6.0 + p3 + morph) * 1.8
		var raw_y := base_y - ridge + w1 + w2 + w3


		if preset_id == "rain" or preset_id == "marsh":

			raw_y += 22.0 * exp(-pow((nx - 0.5) / 0.19, 2.0))
		elif preset_id == "mesa":

			if nx > 0.34 and nx < 0.66:
				raw_y = minf(raw_y, 88.0 + sin(nx * 24.0) * 1.5)
		elif preset_id == "ruins":

			raw_y = floor(raw_y / 6.0) * 6.0
			if nx > 0.42 and nx < 0.58:
				raw_y += 16.0
		elif preset_id == "ice":

			raw_y -= absf(sin(nx * PI * 3.0)) * 12.0
		elif preset_id == "neon":

			if (nx > 0.30 and nx < 0.37) or (nx > 0.63 and nx < 0.70):
				raw_y -= 16.0


		var d_left := absf(gx*0.25 - 55.0)
		if d_left < 22.0:
			var t := 1.0 - smoothstep(0.0, 22.0, d_left)
			raw_y = lerpf(raw_y, 122.0, t * 0.62)
		var d_right := absf(gx*0.25 - 264.0)
		if d_right < 22.0:
			var t := 1.0 - smoothstep(0.0, 22.0, d_right)
			raw_y = lerpf(raw_y, 120.0, t * 0.62)


		var detail := .85*sin(gx*.043+p1)+.42*sin(gx*.14+p2)
		var y := clampi(roundi(raw_y*4+detail),264,536)
		if profile.size()>=2:
			var point:=float(gx)*(profile.size()-1)/maxi(1,cols-1)
			var left:=mini(floori(point),profile.size()-2)
			y=clampi(roundi(lerpf(profile[left],profile[left+1],point-left)),264,536)
		if gx>0:
			y = clampi(y,_surface_cache[gx-1]-2,_surface_cache[gx-1]+2)
		_surface_cache[gx] = y
		_base_y[gx] = y

		var crust := 9+roundi(2.1*sin(gx*.052)+1.45*cos(gx*.14+p1))
		if layered:
			var turf_depth:=mini(crust,3)
			terrain_image.fill_rect(Rect2i(gx,y,1,turf_depth),turf)
			terrain_image.fill_rect(Rect2i(gx,y+turf_depth,1,crust-turf_depth),packed)
			terrain_image.fill_rect(Rect2i(gx,y+crust,1,BEDROCK_ROW-y-crust),soil)
			terrain_image.fill_rect(Rect2i(gx,BEDROCK_ROW,1,GRID_H-BEDROCK_ROW),stone)
		else:
			terrain_image.fill_rect(Rect2i(gx,y,1,crust),turf)
			terrain_image.fill_rect(Rect2i(gx,y+crust,1,stone_depth-crust),soil)
			terrain_image.fill_rect(Rect2i(gx,y+stone_depth,1,GRID_H-y-stone_depth),stone)
			if preset_id=="marsh":
				terrain_image.fill_rect(Rect2i(gx,y+20,1,20),sand)
	grid = terrain_image.get_data()
	flow.build(cols,GRID_H,BEDROCK_ROW,seed_val,_surface_cache,(520 if preset_id=="ruins" else 504) if has_water else -1)
	_wet_rows=flow.draw_rows()
	if _ridge:
		_ridge.reset(self,seed_val)
	_bind_material()
	_dirty = true
	revision += 1
	flush_changes()
	queue_redraw()


func enable_soil(tanks:Array[TankUnit], winch:=true, bury:=true) -> void:
	if _stamp: _stamp.invalidate(self)
	soil = SoilField.new()
	soil.build(self,tanks,_seed)
	soil.allow_winch = winch
	soil.bury = bury
	flow.live = true
	if _material:
		_material.set_shader_parameter("dynamic_terrain",true)
	for t in tanks:
		if t.role!="drone":
			t.track = TrackContact.new()
			t.track.mount(t,soil)

func set_detail(high:bool) -> void:
	if _stamp: _stamp.invalidate(self)
	quality = 2 if high else 0
	if get_parent() is BattleController:
		get_parent()._set_backdrop(high)
	if _material:
		_material.shader = preload("res://assets/art/cutaway.gdshader") if high else preload("res://assets/art/terrain/field_lite.gdshader")
		if not grid.is_empty(): _bind_material()
	if _ridge:
		_ridge.visible = high
		if high and not grid.is_empty():
			_ridge.update_surface(self)

func _bind_material() -> void:
	if not _material:
		return
	var palette:Array = COLORS.get(current_preset_id,COLORS.workshop)
	for i in 4:
		_material.set_shader_parameter(["turf","soil","stone","glint"][i],Color(palette[i]))
	_material.set_shader_parameter("rock",preload("res://assets/art/terrain/strata.png"))
	_material.set_shader_parameter("matter",flow.texture)
	if _skyline:
		_material.set_shader_parameter("skyline",_skyline)
	_material.set_shader_parameter("biome",COLORS.keys().find(current_preset_id))
	if quality>0:
		_material.set_shader_parameter("quality",quality)
	_material.set_shader_parameter("dynamic_terrain",soil!=null)


func viewport_floor(edge:int)->void:
	edge=clampi(edge,1,GRID_H)
	if _deck_edge==edge: return
	_deck_edge=edge
	_crop_sky()

func _crop_sky() -> void:
	if not _sprite: return


	var first:=_top_row if _wet_rows.y<0 else mini(_top_row,_wet_rows.x)
	var y:=maxi(0,first-5)
	var bottom:=maxi(_deck_edge,y+1)
	if y==_show_from and bottom==_show_to: return
	_show_from=y
	_show_to=bottom
	if _stamp and _stamp._active:
		_stamp.crop(self)
		return
	_sprite.region_rect=Rect2(0,y,cols,bottom-y)
	_sprite.position=Vector2(0,y)

func flush_changes() -> void:

	var fluid_change:=flow.dirty or flow.trim_pending
	flow.upload()


	if fluid_change: _wet_rows=flow.draw_rows()
	if not _dirty:
		_crop_sky()
		if _sprite and is_visible_in_tree() and get_parent() is BattleController and DisplayServer.get_name()!="headless":
			if not _stamp:
				_stamp=Stamp.new()
				add_child(_stamp)

				move_child(_stamp,_sprite.get_index()+1)
			_stamp.refresh(self,get_parent().camera,fluid_change)
		elif _stamp:
			_stamp.invalidate(self)
		return
	if _ridge and _ridge.visible:
		_ridge.update_surface(self)
	var top:=GRID_H
	for y in _surface_cache:
		top=mini(top,y)
	_top_row=top
	_crop_sky()
	var profile:=_surface_cache
	if soil and not soil._braced.is_empty():
		profile=_surface_cache.duplicate()
		soil.shade_horizon(profile)
	_profile_bytes=profile.to_byte_array()
	var strip := Image.create_from_data(cols,1,false,Image.FORMAT_RGBA8,_profile_bytes)
	if not _skyline:
		_skyline = ImageTexture.create_from_image(strip)
		if _material:
			_material.set_shader_parameter("skyline",_skyline)
	else:
		_skyline.update(strip)
	terrain_image.set_data(cols,GRID_H,false,Image.FORMAT_R8,grid)
	if terrain_texture==null:
		terrain_texture = ImageTexture.create_from_image(terrain_image)
	else:
		terrain_texture.update(terrain_image)
	if _sprite:
		_sprite.texture = terrain_texture
	_dirty = false
	if _stamp:
		if is_visible_in_tree() and get_parent() is BattleController:
			_stamp.refresh(self,get_parent().camera,true,true)
		else:
			_stamp.invalidate(self)


func _changed() -> void:
	_dirty = true
	revision += 1
	queue_redraw()

func world_to_grid(p:Vector2) -> Vector2i:
	return Vector2i(clampi(floori(p.x),0,cols-1),clampi(floori(p.y),0,GRID_H-1))

func get_mat_at(x:float,y:float) -> int:
	var gx := floori(x)
	var gy := floori(y)
	if gx<0 or gx>=cols or gy<0:
		return Mat.EMPTY
	if gy>=GRID_H:
		return Mat.STONE
	var m := grid[gy*cols+gx]&7
	return m if m else flow.cells[(gy>>1)*flow.w+(gx>>1)]


func barrel_strike(pivot:Vector2, tip:Vector2) -> Vector2:
	var delta := tip-pivot
	var step := Vector2i(int(signf(delta.x)),int(signf(delta.y)))
	var cell := Vector2i(pivot.floor())
	var end := Vector2i(tip.floor())
	var tx := INF if not step.x else ((cell.x+int(step.x>0))-pivot.x)/delta.x
	var ty := INF if not step.y else ((cell.y+int(step.y>0))-pivot.y)/delta.y
	var dx := INF if not step.x else 1./absf(delta.x)
	var dy := INF if not step.y else 1./absf(delta.y)
	for i in (absi(end.x-cell.x)+absi(end.y-cell.y)+1):
		if cell.x>=0 and cell.x<cols and (cell.y>=_surface_cache[cell.x] or cell.y>=flow.sand_top[cell.x>>1]*2):
			if is_solid(cell.x,cell.y):
				return Vector2(cell)+Vector2(.5,.5)
		if cell==end: break
		if cell.y==end.y or (cell.x!=end.x and tx<ty):
			cell.x+=step.x
			tx+=dx
		elif cell.x==end.x or ty<tx:
			cell.y+=step.y
			ty+=dy
		else:
			cell+=step
			tx+=dx
			ty+=dy
	return Vector2.INF

func is_solid(x:float,y:float) -> bool:
	var mat := get_mat_at(x,y)
	return mat!=Mat.EMPTY and mat!=Mat.WATER and mat!=Mat.FIRE

func is_water(x:float,y:float) -> bool:
	return get_mat_at(x,y)==Mat.WATER

func is_fire(x:float,y:float) -> bool:
	return get_mat_at(x,y)==Mat.FIRE

func highest_solid_y() -> float:

	var top := BEDROCK_ROW
	for y in _surface_cache:
		top = mini(top,y)
	for y in flow.sand_top:
		top = mini(top,y*GroundFlow.SCALE)
	return float(top)

func get_surface_y(x:float) -> float:
	var gx := clampi(floori(x),0,cols-1)
	return float(mini(_surface_cache[gx],flow.sand_top[gx>>1]*2))

func _recompute_column_surface(x:int) -> int:
	var y := _surface_cache[x]
	while y<BEDROCK_ROW and grid[y*cols+x]==0:
		y+=1
	_surface_cache[x] = y
	return y

func get_slope_angle(x:float,span:float=12) -> float:
	return atan2(get_surface_y(x+span)-get_surface_y(x-span),span*2.0)

func count_material(mat_id:int) -> int:
	if mat_id==Mat.WATER or mat_id==Mat.FIRE:
		return flow.cells.count(mat_id)
	var grains := flow.cells.count(mat_id) if mat_id==Mat.SAND else 0
	if soil and mat_id==Mat.SOIL:
		grains+=grid.count(mat_id|LOOSE)+grid.count(mat_id|LOOSE|SCORCH)
		grains+=grid.count(mat_id|PACKED)+grid.count(mat_id|PACKED|SCORCH)
	return grid.count(mat_id)+grid.count(mat_id+SCORCH)+grains

func bore(center:Vector2,radius:float,break_stone:=true) -> int:


	return carve_crater(center,radius,break_stone,false,true)


func crater_center(center:Vector2,radius:float,sim:String)->Vector2:
	if not soil or sim not in ["pop","rapid"] or _hit_underside(center):
		return center
	var dx:=radius*BANK_PROBE
	var left:=clampi(floori(center.x-dx),0,cols-1)
	var right:=clampi(floori(center.x+dx),0,cols-1)
	if maxi(_surface_cache[left],_surface_cache[right])<center.y-radius*.5:
		return center
	return center-Vector2(0,radius*BANK_LIFT)


func impact_crater(center:Vector2, radius:float, sim:String, body_hit:bool) -> int:
	var spall:=Spall.FULL
	if soil and sim in ShotRules.CONTACT_ROUNDS:
		if body_hit or not _hit_underside(center):
			spall=Spall.HIGH_EXPLOSIVE if sim=="he" else Spall.LIGHT
	return carve_crater(crater_center(center,radius,sim),radius,true,false,false,spall)

func _hit_underside(center:Vector2) -> bool:
	for offset in [-4,0,4]:
		var x:=center.x+float(offset)
		if not is_solid(x,center.y-3.) or is_solid(x,center.y+4.):
			return false
	return true


func _erase_rows(cx:int,cy:int,r2:float)->int:
	var removed:=0
	var r:=floori(sqrt(r2))
	var bytes:=grid
	var width:=cols
	for y in range(maxi(0,cy-r),mini(BEDROCK_ROW,cy+r+1)):
		var dx:=floori(sqrt(maxf(0.,r2-(y-cy)*(y-cy))))
		var first:=y*width+maxi(0,cx-dx)
		var end:=y*width+mini(width,cx+dx+1)
		if first>=end: continue
		var n:=end-first-bytes.slice(first,end).count(0)
		if not n: continue
		removed+=n
		for i in range(first,end-7,8):
			bytes.encode_u64(i,0)
		for i in range(end-((end-first)&7),end):
			bytes[i]=0
	return removed

func carve_crater(center:Vector2,radius:float,break_stone:=true,only_soft:=false,compact:=false,spall:=Spall.FULL) -> int:
	if grid.is_empty() or radius<=1.0:
		return 0
	var cx := floori(center.x)
	var cy := floori(center.y)
	var r2 := radius*radius
	var ring:=LINING_DEPTH if compact else FRACTURE_DEPTH
	var rim := ceili(radius)+(ring if soil and not only_soft else 5)
	var light_r2:=(radius+LIGHT_SPALL_DEPTH)*(radius+LIGHT_SPALL_DEPTH)
	var rim_changed:=false

	var count := soil.excavate(center,radius) if soil else 0
	var bulk:=radius>=22. and break_stone and not only_soft
	var cleared_solid:=_erase_rows(cx,cy,r2) if bulk else 0
	var changes:=cleared_solid>0
	count+=cleared_solid
	var scorch2:=(radius+4.)*(radius+4.)
	for x in range(maxi(0,cx-rim),mini(cols,cx+rim+1)):
		var dx2 := (x-cx)*(x-cx)
		var outer := floori(sqrt(rim*rim-dx2))
		if _surface_cache[x]>cy+outer:
			continue
		var inner := floori(sqrt(r2-dx2)) if r2>=dx2 else -1
		var y0 := maxi(_surface_cache[x],cy-outer)
		var y1 := mini(BEDROCK_ROW,cy+outer+1)
		var left:=clampi(cy-inner,y0,maxi(y0,y1)) if bulk and inner>=0 else y1
		var gap:=maxi(0,mini(y1,cy+inner+1)-left) if bulk else 0
		for row in range(y0,y1-gap):
			var y:=row+gap if row>=left else row
			var i := y*cols+x
			var m := grid[i]&7
			if m==0:
				continue
			if absi(y-cy)>inner:
				var val:=grid[i]
				if not soil:
					val=m|SCORCH
				elif compact and (m==Mat.SOIL or m==Mat.SAND):
					val=Mat.SOIL|PACKED
				elif not compact:
					var dist2:=(y-cy)*(y-cy)+dx2


					if not only_soft and m==Mat.SOIL and not (val&PACKED):
						var thin:=dist2<=light_r2 and (spall!=Spall.LIGHT or y>=cy)
						if spall==Spall.FULL or thin or (spall==Spall.HIGH_EXPLOSIVE and y>=cy):
							val|=LOOSE
					if dist2<=scorch2:
						val|=SCORCH
				if val==grid[i]:
					continue
				grid[i]=val
				rim_changed=true
			else:
				if only_soft and soil and m!=Mat.SAND and not (grid[i]&LOOSE):
					continue
				if m==Mat.STONE and (only_soft or (not break_stone and dx2+(y-cy)*(y-cy)>r2*.45)):
					continue
				grid[i] = 0
				count += 1
			changes = true
		if inner>=0 and cy-inner<=_surface_cache[x] and cy+inner>=_surface_cache[x]:
			if break_stone and not only_soft:
				_surface_cache[x]=mini(BEDROCK_ROW,cy+inner+1)
			_recompute_column_surface(x)
	if changes:
		_changed()
	if soil:
		soil.blown_out += count
		if count or rim_changed:
			soil.edit(cx-rim,cx+rim,true,maxi(0,cy-rim))


	var cleared := flow.clear_disc(center,radius,Mat.SAND if only_soft and soil else 0)
	if cleared and not changes:
		revision+=1
	if count>0:
		solid_removed+=count
		earth_removed.emit(Vector2(cx,cy),radius)
	return count+cleared*4

func carve_exit(t:TankUnit, direction:int) -> int:


	if not soil or not t.track:
		return 0
	var center:=roundi(t.position.x)
	var mask:=grid
	var width:=cols
	var removed:=0
	for side:int in [-1,1]:
		var front:=side==direction
		var extent:=t.track.half*5 if front else t.track.half
		var depth:=t.track.height*7 if front else t.track.height*2
		var first:=center+side*t.track.half
		var origin:=floori(t.track.base_at(first))
		var high:=origin
		var start:=first-side*(t.track.half*2 if front else 0)
		var last:=start
		var prev:=origin
		for d in range(-t.track.half*2 if front else 1,extent+1):
			var x:=first+side*d
			if x<0 or x>=cols:
				break
			var bottom:=mini(BEDROCK_ROW,origin-floori(d*.55)) if d>0 else floori(t.track.base_at(x))
			if d>0:
				bottom=mini(bottom,prev+1)
			var probe:=bottom-t.track.height/2
			if probe<1:
				break
			var raw:=grid[probe*cols+x]
			if raw and (raw&7)!=Mat.SAND and not (raw&LOOSE):
				break
			prev=bottom


			var low:=maxi(1,bottom-depth)
			var top:=probe
			var stop:=bottom
			var count:=0
			var at:=(probe-1)*cols+x
			while top>low:
				var v:=mask[at]
				if v:
					if (v&7)!=Mat.SAND and not (v&LOOSE): break
					mask[at]=0
					count+=1
				top-=1
				at-=width
			for y in range(probe,bottom):
				var i:=y*width+x
				var v:=mask[i]
				if not v: continue
				if (v&7)!=Mat.SAND and not (v&LOOSE):
					prev=y
					stop=y
					break
				mask[i]=0
				count+=1
			if count:
				removed+=count
				last=x
				high=mini(high,top)


				if _surface_cache[x]>=top and _surface_cache[x]<stop:
					_surface_cache[x]=stop
				_recompute_column_surface(x)
				flow.wake_world(x,top,bottom)
		if high!=origin:
			soil.edit(mini(start,last),maxi(start,last),true,high)
	if removed:
		soil.blown_out+=removed
		_changed()
	return removed

func breach(t:TankUnit, side:int)->int:


	if not soil or not t.track or not side:
		return 0
	var k:=t.track
	var nose:=roundi(t.position.x)+k.half*side
	var level:=floori(k.base_at(nose))


	var length:=k.half*6


	var surface:=true
	for dx in range(-6,7):
		var col:=roundi(t.position.x)+dx
		if col<0 or col>=cols or _surface_cache[col]<k.roof_at(col):
			surface=false
			break
	if not surface:
		length=k.half*12
	var tall:=k.height*(10 if surface else 3)
	var count:=0
	var high:=BEDROCK_ROW
	var clear_run:=0
	for d in range(-k.half,length+1):
		var x:=nose+d*side
		if x<0 or x>=cols:
			continue
		var bottom:=mini(BEDROCK_ROW,level-floori(d*.54))


		clear_run=clear_run+1 if d>0 and _surface_cache[x]>=bottom else 0
		if clear_run>k.half:
			length=d
			break
		if d<=0:
			bottom=mini(bottom,floori(k.base_at(x))-k.height)
		var top:=maxi(1,level-floori(d*.54)-tall)
		if top>=bottom: continue
		var cut:=false
		for y in range(maxi(_surface_cache[x],top),bottom):
			var at:=y*cols+x
			if grid[at]:
				grid[at]=0
				cut=true
				count+=1
		if not cut: continue
		high=mini(high,top)

		if top>_surface_cache[x]:
			for y in range(maxi(0,top-LINING_DEPTH),top):
				var at:=y*cols+x
				if (grid[at]&7)==Mat.SOIL: grid[at]=Mat.SOIL|PACKED
		else:
			_surface_cache[x]=bottom
			_recompute_column_surface(x)
		for y in range(bottom,mini(BEDROCK_ROW,bottom+LINING_DEPTH)):
			var at:=y*cols+x
			if (grid[at]&7)==Mat.SOIL: grid[at]=Mat.SOIL|PACKED
		flow.wake_world(x,top,bottom)
	if count:
		var end:=nose+side*length
		var start:=nose-side*k.half
		soil.blown_out+=count
		solid_removed+=count
		soil.edit(mini(start,end),maxi(start,end),true,maxi(0,high-LINING_DEPTH))
		_changed()
		earth_removed.emit(Vector2(nose,level-tall/2),float(length+tall))
	return count

func add_foam(center:Vector2,radius:float,tall_wall:=false,mat:=Mat.FOAM,local_layer:=false) -> int:
	var rx := maxf(3,radius*(.55 if tall_wall else 1.15))
	var ry := maxf(3,radius*(1.85 if tall_wall else .95))
	if mat==Mat.SAND:
		revision+=1
		if soil:
			return soil.pour(center,Vector2(rx,ry))
		return flow.add(center,Vector2(rx,ry),mat,grid)
	var count := 0
	var left:=maxi(0,ceili(center.x-rx))
	var right:=mini(cols,floori(center.x+rx)+1)
	var falling:=soil.falling_bounds(left,right) if soil else {}
	for x in range(left,right):
		var skip:Vector2i=falling.get(x,Vector2i.ZERO)
		var nx := (x-center.x)/rx
		var half := sqrt(maxf(0,1.0-nx*nx))*ry
		var first := maxi(32,ceili(center.y-half))
		var last := mini(BEDROCK_ROW,floori(center.y+minf(half,ry*.60))+1)
		if local_layer and soil:
			var lane:=soil.corridor(x,floori(center.y))
			first=maxi(first,lane.x)
			last=mini(last,lane.y)
		for y in range(last-1,first-1,-1):
			if y>=skip.x and y<skip.y:
				continue
			var i := y*cols+x
			if not grid[i] and (not soil or not soil.inside_hull(x,y,3)):
				if soil and (x&1) and (y&1):
					soil.displace_water(x,y)
				grid[i]=mat
				_surface_cache[x]=mini(_surface_cache[x],y)
				count+=1
	if count>0:
		if mat&FROST_FINISH:
			var edge:=floori(center.y-ry)-2
			_ice_rows.x=edge if _ice_rows.y<0 else mini(_ice_rows.x,edge)
			_ice_rows.y=maxi(_ice_rows.y,ceili(center.y+ry)+3)
		if soil:
			soil.injected+=count
			soil.edit(floori(center.x-rx),ceili(center.x+rx),false,maxi(0,floori(center.y-ry)))
		flow.cover(grid,Rect2i(floori(center.x-rx),floori(center.y-ry),ceili(2*rx)+2,ceili(2*ry)+2))
		_changed()
	return count

func add_water(center:Vector2,radius:float,amount_mult:=1.0) -> int:
	revision+=1
	return flow.add(center,Vector2.ONE*radius*sqrt(maxf(.5,amount_mult)),Mat.WATER,grid)

func add_fire(center:Vector2,radius:float) -> int:
	revision+=1
	return flow.add(center,Vector2.ONE*radius,Mat.FIRE,grid)

func add_mist_zone(center:Vector2,radius:float,heals:=true) -> void:
	mist_zones.append({"pos":center,"radius":radius,"ttl":4.0,
		"color":Color("#a7f3d0") if heals else Color("#cbd5e1"),"heals":heals})
	if flow.clear_disc(center,radius,Mat.FIRE):
		revision+=1
	queue_redraw()

func fill_ramp(at:Vector2) -> void:
	var cx := clampi(int(at.x),0,cols-1)
	if soil:


		var start := maxi(0,cx-110)
		var end := mini(cols,cx+111)
		var added := 0
		var falling:=soil.falling_bounds(start,end)
		for x in range(start,end):
			var skip:Vector2i=falling.get(x,Vector2i.ZERO)
			var passable := soil.corridor(x,floori(at.y)-10)
			if passable.y<=passable.x:
				continue
			var edge := maxi(0,absi(x-cx)-22)
			var ramp := maxi(passable.x+1,roundi(at.y)-mini(38,edge/2))
			for y in range(passable.y-1,maxi(1,ramp)-1,-1):
				if y>=skip.x and y<skip.y:
					continue
				if not soil.inside_hull(x,y,1):
					if (x&1) and (y&1):
						soil.displace_water(x,y)
					grid[y*cols+x]=Mat.FOAM
					added+=1
					_surface_cache[x]=mini(_surface_cache[x],y)
		soil.injected+=added
		soil.edit(start,end-1,false)
		flow.cover(grid,Rect2i(start,0,end-start,GRID_H))
		_changed()
		return
	var top := maxi(180,mini(mini(_surface_cache[maxi(0,cx-72)],_surface_cache[mini(cols-1,cx+72)]),_surface_cache[cx])-16)
	for x in range(maxi(0,cx-128),mini(cols,cx+129)):
		var y := top+maxi(0,absi(x-cx)-28)
		for gy in range(y,_surface_cache[x]):
			grid[gy*cols+x] = Mat.FOAM
		_surface_cache[x] = mini(_surface_cache[x],y)
	flow.cover(grid,Rect2i(cx-128,top,257,GRID_H-top))
	_changed()

func clear_surface(center:Vector2,radius:float) -> void:
	var removed:=soil.excavate(center,radius) if soil else 0
	var c := world_to_grid(center)
	var r := ceili(radius)
	for x in range(maxi(c.x-r,0),mini(cols,c.x+r+1)):
		for y in range(maxi(c.y-r,0),mini(BEDROCK_ROW,c.y+r+1)):
			if grid[y*cols+x]&7 in [Mat.SAND,Mat.TURF,Mat.FOAM] and Vector2i(x,y).distance_squared_to(c)<r*r:
				grid[y*cols+x] = Mat.EMPTY
				removed+=1
		_recompute_column_surface(x)
	if removed>0:
		solid_removed+=removed
		earth_removed.emit(Vector2(c),radius)
	if soil:
		soil.blown_out+=removed
		soil.edit(c.x-r,c.x+r,true,maxi(0,c.y-r))
	flow.clear_disc(center,radius,Mat.SAND)
	_changed()

func tick_materials(dt:float) -> void:
	if soil:


		_tick_credit+=dt
		var steps:=0
		var old := flow.changes
		while _tick_credit+1e-7>=SoilField.TICK and steps<4:
			_tick_credit-=SoilField.TICK
			soil.tick(SoilField.TICK)
			flow.tick(SoilField.TICK,grid)
			steps+=1
		if flow.changes!=old:
			revision+=1
		return
	var prev_revision:=flow.changes
	flow.tick(dt,grid)
	if flow.changes!=prev_revision:
		revision+=1

func step_materials(ticks:=1,report_counts:=true) -> Dictionary:
	var moved := 0
	var quenched := 0
	for i in ticks:
		if soil:
			var before := soil.deposited+soil.migrated+soil.collapsed
			soil.tick(SoilField.TICK)
			moved+=soil.deposited+soil.migrated+soil.collapsed-before
		flow.step(grid)
		moved+=flow.moved
		quenched+=flow.quenched
	if moved or quenched:
		revision+=1
	if not report_counts:
		return {}
	return {"moved":moved,"quenched":quenched,"water_count":count_material(Mat.WATER),"fire_count":count_material(Mat.FIRE)}

func settle_materials(max_ticks:=40) -> Dictionary:
	var total := {"moved":0,"quenched":0,"ticks":0}
	for i in max_ticks:
		var r := step_materials(1)
		total.ticks+=1
		total.moved+=r.moved
		total.quenched+=r.quenched
		if r.moved==0 and r.quenched==0 and (not soil or soil.at_rest()):
			break
	total.water_count = count_material(Mat.WATER)
	total.fire_count = count_material(Mat.FIRE)
	return total

func check_tank_hazards(tank_pos:Vector2) -> Dictionary:
	var water_hits := 0
	var fire_hits := 0


	var left:=floori(tank_pos.x)-16
	var top:=floori(tank_pos.y)-20
	var cells:=flow.cells
	if top+24>=flow.display_top:
		for y in range(top,top+25,4):
			if y<0 or y>=GRID_H: continue
			var row:=(y>>1)*flow.w
			var solid_row:=y*cols
			for x in range(left,left+33,4):
				if x<0 or x>=cols or (grid[solid_row+x]&7)!=0: continue
				var m:=cells[row+(x>>1)]
				if m==Mat.WATER: water_hits+=1
				elif m==Mat.FIRE: fire_hits+=1
	return {"in_water":water_hits>=3,"deep_water":water_hits>=10,"in_fire":fire_hits>=2 and water_hits<3,
		"water_cells":water_hits,"fire_cells":fire_hits}
