class_name RidgeDress
extends Node2D


const CHUNK := 160
var _chunks:Array[MeshInstance2D] = []
var _shape := PackedInt32Array()
var _mat := ShaderMaterial.new()
var _positions := PackedVector2Array()
var _weights := PackedVector2Array()
var _inks := PackedColorArray()
var _salt := 0
var _base:Color
var _light:Color
var _crown:Color
var _rock:Color
var _ice := false
var _wet := false

func reset(t:Terrain2D,seed_value:int) -> void:
	_salt = seed_value
	_ice = t.current_preset_id=="ice"
	_wet = t.current_preset_id in ["marsh","rain"]
	var colors:Array = Terrain2D.COLORS.get(t.current_preset_id,Terrain2D.COLORS.workshop)
	_base = Color(colors[0]).lerp(Color(colors[2]),.48).darkened(.15)
	_light = Color(colors[3]).lightened(.16)
	_crown = Color(colors[0])
	_rock = Color(colors[2]).lerp(Color(colors[1]),.44)
	_mat.shader = preload("res://assets/art/terrain/ridge.gdshader")
	_shape.resize(t.cols)
	_shape.fill(-1)
	var need := ceili(t.cols/float(CHUNK))
	while _chunks.size()>need:
		_chunks.pop_back().queue_free()
	while _chunks.size()<need:
		var chunk := MeshInstance2D.new()
		chunk.material = _mat
		add_child(chunk)
		_chunks.append(chunk)

func sway(clock:float,wind:float) -> void:
	_mat.set_shader_parameter("clock",clock)
	_mat.set_shader_parameter("wind",wind)

func update_surface(t:Terrain2D) -> void:
	for i in _chunks.size():
		var first := i*CHUNK
		var last := mini(t.cols,first+CHUNK)
		var changed := false
		for x in range(first,last,2):
			var y := t._surface_cache[x]

			var v := y if t.grid[y*t.cols+x]==Terrain2D.Mat.TURF else 0
			if v!=_shape[x]:
				_shape[x] = v
				changed = true
		if changed:
			_chunks[i].mesh = _build(first,last)

func _tri(a:Vector2,b:Vector2,c:Vector2,ca:Color,cb:Color,cc:Color,tip:float=0,shoulder:float=0) -> void:
	_positions.append(a)
	_positions.append(b)
	_positions.append(c)
	_weights.append(Vector2.ZERO)
	_weights.append(Vector2(shoulder,0))
	_weights.append(Vector2(tip,0))
	_inks.append(ca)
	_inks.append(cb)
	_inks.append(cc)

func _build(first:int,last:int) -> ArrayMesh:
	_positions.clear()
	_weights.clear()
	_inks.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = _salt*37+first
	for x in range(first,last,2):
		var y := _shape[x]
		if y==0:

			continue
		rng.seed = _salt*3209+x
		var p := Vector2(x,y+1)
		var cluster := .5+.24*sin(x*.064)+.23*cos(x*.093+4.)
		var size := rng.randf_range(.45,1.25)*(1.2+cluster*6.6)
		var r := rng.randf()
		if r<.11 or (_ice and r<.42):
			var w := rng.randf_range(1.6,5.2)
			var h := size*.82
			var peak := p+Vector2(w*rng.randf_range(-.4,.7),-h)
			var shade := _rock if not _ice else _base.lerp(_crown,.55)
			_tri(p+Vector2(-w,1),p+Vector2(.5,1),peak,shade,_base,_crown)
			_tri(p+Vector2(.5,1),p+Vector2(w,1),peak,_base,_rock,_light)
			_tri(p+Vector2(-w,0),peak+Vector2(-.4,.8),peak,_base,_light,_light)
		elif r<.87 and not _ice:
			var v := rng.randf_range(-.8,.8)
			var h := size*(1.28 if _wet else 1.)
			var tint := _crown.lerp(_light,rng.randf())
			var tip := p+Vector2(v*h,-h)
			var foot := p+Vector2(rng.randf_range(1.1,2.6),.6)
			_tri(p,foot,tip,_base,_crown,tint,h)
			if r>.48:
				var tip2 := p+Vector2(-v*h*.9,-h*.61)
				_tri(p,foot,tip2,_base,_base,tint,h*.61)
			if r>.832 and cluster>.48:

				var stem := p+Vector2(v*h*.75,-h*1.73)
				var straw := _light if not _wet else Color("#f8b675")
				_tri(p,p+Vector2(1.2,.1),stem,_base,_crown,straw,h*1.7)
				_tri(p+Vector2(1,.1),stem+Vector2(-1,-3),stem+Vector2(1.4,-2),_crown,straw,_light,h*1.9,h*1.9)

		if r<.29:
			var chip := p+Vector2(0,rng.randf_range(3,11))
			_tri(chip,chip+Vector2(1,2),chip+Vector2(rng.randf_range(2,6),-.2),_base,_rock,_crown)
	if _positions.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _positions
	arrays[Mesh.ARRAY_COLOR] = _inks
	arrays[Mesh.ARRAY_TEX_UV] = _weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
