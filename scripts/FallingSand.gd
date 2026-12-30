extends MultiMeshInstance2D


const WIDTH := 256
const BATCH := 128


static var _template:ArrayMesh

static func _batch_mesh()->ArrayMesh:
	if _template: return _template
	var pos:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var triangles:=PackedInt32Array()
	for n in BATCH:
		var i:=4*n
		for corner:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			pos.append(Vector2(n,0))
			uv.append(corner)
		triangles.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))
	var channels:=[]
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX]=pos
	channels[Mesh.ARRAY_TEX_UV]=uv
	channels[Mesh.ARRAY_INDEX]=triangles
	_template=ArrayMesh.new()
	_template.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,channels)
	return _template


var _identity:=PackedFloat32Array()
const STRIDE := 8
const AIR := preload("res://assets/art/terrain/airborne.gdshader")
var _data := PackedFloat32Array()
var _manual := PackedInt32Array()
var _crowded := PackedByteArray()
var _hulls := PackedInt32Array()
var _ink := ShaderMaterial.new()
var _surface:ImageTexture
var _state:ImageTexture
var _count := 0
var _preset := ""

func _init() -> void:
	texture = preload("res://assets/art/terrain/falling_sand.tres")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.mesh = _batch_mesh()
	_ink.shader = AIR
	_ink.set_shader_parameter("batch_size",BATCH)
	_ink.set_shader_parameter("sand", Color("#eeb969"))
	_ink.set_shader_parameter("dv", SoilField.GRAVITY*SoilField.TICK)
	_ink.set_shader_parameter("tick_s", SoilField.TICK)
	material = _ink

func _reserve(count:int, cols:int) -> void:

	if multimesh.custom_aabb.size.x != cols+16:
		multimesh.custom_aabb = AABB(Vector3(-8,-2048,-1),Vector3(cols+16,3072,2))
	var old_capacity := multimesh.instance_count*BATCH
	if count <= old_capacity and (old_capacity <= 1024 or count*8 >= old_capacity):
		return
	var capacity := maxi(WIDTH,nearest_po2(count))/BATCH
	multimesh.instance_count = capacity


	if capacity*8>_identity.size():
		var previous:=_identity.size()
		_identity.resize(capacity*8)
		for i in range(previous,_identity.size(),8):
			_identity[i]=1.
			_identity[i+5]=1.
	multimesh.buffer=_identity if capacity*8==_identity.size() else _identity.slice(0,capacity*8)
	_state = null


func _bearings(soil:SoilField) -> PackedByteArray:
	var terrain:=soil.land
	_hulls.resize(terrain.cols)
	_hulls.fill(0)
	var shared:=PackedByteArray()
	shared.resize((terrain.cols+31)>>5)
	if soil.bury:
		for t in soil.units:
			if not is_instance_valid(t) or not t.is_alive() or not t.track: continue
			var k:=t.track
			if not k.grounded or k.pulling: continue
			var cx:=roundi(t.position.x)
			for x in range(maxi(0,cx-k.half),mini(terrain.cols,cx+k.half+1)):
				var roof:=k.roof_at(x)
				if roof<1 or roof>=terrain._surface_cache[x]: continue
				if _hulls[x]:
					shared[x>>5]=1
				_hulls[x]=roof|(floori(k.base_at(x))<<16)
	return shared

func _upload(terrain:Terrain2D, tick:int) -> void:
	var img := Image.create_from_data(WIDTH*2,multimesh.instance_count*BATCH/WIDTH,false,Image.FORMAT_RGBAF,_data.to_byte_array())
	if not _state:
		_state = ImageTexture.create_from_image(img)
		_ink.set_shader_parameter("records",_state)
	else:
		_state.update(img)


	var pixels:=terrain._surface_cache.to_byte_array()
	pixels.append_array(_hulls.to_byte_array())
	var row := Image.create_from_data(terrain.cols,2,false,Image.FORMAT_RGBA8,pixels)
	if not _surface or _surface.get_width()!=terrain.cols:
		_surface = ImageTexture.create_from_image(row)
		_ink.set_shader_parameter("floors",_surface)
	else:
		_surface.update(row)
	_ink.set_shader_parameter("now",float(tick))

func sync(soil:SoilField) -> void:
	if not soil or soil._queue.is_empty():
		if visible:
			visible = false
			multimesh.visible_instance_count = 0
		_count = 0
		_manual.clear()
		return
	var terrain := soil.land
	if _preset != terrain.current_preset_id:
		_preset = terrain.current_preset_id
		_ink.set_shader_parameter("earth",Color(Terrain2D.COLORS.get(_preset,Terrain2D.COLORS.workshop)[1]))
	var count := soil.packet_count()
	var head:=soil._head
	var queue:=soil._queue
	_reserve(count,terrain.cols)
	var indexed := soil._bands_ready
	if not indexed:
		soil._index_units()
	var shared:=_bearings(soil)
	var keep := mini(_count,soil.paint_prefix)
	if _crowded!=shared:
		keep=0
		_crowded=shared
	var skip := _count-keep
	if skip>0:
		_data = _data.slice(skip*STRIDE,_count*STRIDE)
	_data.resize(multimesh.instance_count*BATCH*STRIDE)
	var buf := _data
	var check := PackedInt32Array()
	if keep:
		for old in _manual:
			if old>=skip:
				var j := old-skip
				buf[j*STRIDE+1] = floori(soil._front(queue[head+j]))
				check.append(j)
		if soil.paint_check:


			var surface:=terrain._surface_cache
			for off in range(0,keep*STRIDE,STRIDE):
				if buf[off+4]<0.: continue
				var x:=int(buf[off])
				var y:=clampi(floori(buf[off+1]),0,Terrain2D.BEDROCK_ROW)
				if y<=surface[x]: continue


				if not soil._spans.has(x) and not soil._edited.has(x) and terrain.grid[y*terrain.cols+x]:
					continue
				var j:=off/STRIDE
				buf[off+1]=floori(soil._front(queue[head+j]))
				buf[off+4]=-1
				check.append(j)
	soil.paint_check=false
	var i := keep*STRIDE
	for j in range(keep,count):
		var p := queue[head+j]
		var x := p.x
		var simple:=p.ceiling<0 and p.shed_by<0 and not _crowded[x>>5]
		if simple and p.y>terrain._surface_cache[x]:


			simple=not soil._spans.has(x) and not soil._edited.has(x) and terrain.grid[clampi(floori(p.y),0,Terrain2D.BEDROCK_ROW)*terrain.cols+x]!=0
		if not simple:
			check.append(j)
		buf[i] = x
		buf[i+1] = p.y if simple else floori(soil._front(p))
		buf[i+2] = p.height()
		buf[i+3] = p.size if p.kind==Terrain2D.Mat.SAND else -p.size
		buf[i+4] = p.last_tick if simple else -1
		buf[i+5] = p.speed
		buf[i+6] = p.horizontal
		buf[i+7] = (x*37 + p.size*73)%17
		i += STRIDE
	soil._bands_ready = indexed
	soil.paint_prefix = count
	_count = count
	_manual = check
	_upload(terrain,soil._frame)
	_ink.set_shader_parameter("limit",count)
	multimesh.visible_instance_count = (count+BATCH-1)/BATCH
	visible = true
