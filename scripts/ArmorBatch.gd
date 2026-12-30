extends RefCounted


var points:=PackedVector2Array()
var colors:=PackedColorArray()
var indices:=PackedInt32Array()

func _quad(a:Vector2,b:Vector2,c:Vector2,d:Vector2,inner:Color,outer:Color)->void:
	var i:=points.size()
	points.append(a)
	points.append(b)
	points.append(c)
	points.append(d)
	colors.append(inner)
	colors.append(inner)
	colors.append(outer)
	colors.append(outer)
	indices.append_array(PackedInt32Array([i,i+1,i+2,i+2,i+3,i]))

func draw_rect(rect:Rect2,col:Color)->void:
	var a:=rect.position
	var b:=rect.end
	_quad(a,Vector2(b.x,a.y),b,Vector2(a.x,b.y),col,col)

func draw_colored_polygon(path:PackedVector2Array,col:Color)->void:
	var base:=points.size()

	for i in Geometry2D.triangulate_polygon(path): indices.append(base+i)
	points.append_array(path)
	for i in path.size(): colors.append(col)

func draw_line(a:Vector2,b:Vector2,col:Color,width:float,aa:bool)->void:
	var normal:=(b-a).normalized().orthogonal()
	var v:=normal*(width*.5)
	_quad(a+v,b+v,b-v,a-v,col,col)
	if aa:
		var w:=v+normal*.62
		var edge:=Color(col,0.)
		_quad(a+v,b+v,b+w,a+w,col,edge)
		_quad(a-v,b-v,b-w,a-w,col,edge)

func draw_polyline(path:PackedVector2Array,col:Color,width:float,aa:bool)->void:
	for i in range(1,path.size()): draw_line(path[i-1],path[i],col,width,aa)

func rivet(center:Vector2,r:float,col:Color)->void:
	var base:=points.size()
	points.append(center)
	colors.append(col)
	for i in 8:
		points.append(center+Vector2.from_angle(i*TAU/8.)*r)
		colors.append(col)
		indices.append_array(PackedInt32Array([base,base+i+1,base+1+(i+1)%8]))

func finish()->ArrayMesh:
	var mesh:=ArrayMesh.new()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
