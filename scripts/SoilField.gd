class_name SoilField
extends RefCounted


const M := Terrain2D.Mat
const ROCK := Terrain2D.BEDROCK_ROW
const TICK := 1.0/60.0
const REST_RISE := 19
const REST_RUN := 32
const REST := float(REST_RISE)/REST_RUN
const RADIUS := 5


const LOOSE := Terrain2D.LOOSE
const GRAVITY := 760.0
const HOLD := 13

const EDGE_BUDGET := 480
const FALL_BUDGET := 432
const MASS_BUDGET := 12288
const INDEX_BUDGET := 72
const INDEX_RUN_BUDGET := 180
const PEEL_BUDGET := 144
const LINK_BUDGET := 288
const BREAK_BUDGET := 136
const START_PERIOD := 3
const SLAB := 8
const WATER_BUDGET := 56

class Packet:
	var x: int
	var y: float
	var size: int
	var kind: int
	var speed: float
	var lateral := 0.0
	var carry := 0.0
	var horizontal: int
	var ceiling: int
	var shed_by := -1
	var last_tick := 0


	var gaps:=PackedInt32Array()

	func height() -> int:
		return size if gaps.is_empty() else size+gaps[-1]-gaps[0]

	func at_row(y_min:int,front:int) -> int:

		if gaps.is_empty():
			return clampi(y_min-front+size-1,0,size)
		var offset:=front-size+1-gaps[-1]
		var a:=0
		var b:=size
		while a<b:
			var k:=(a+b)/2
			if offset+gaps[k]+k<y_min:
				a=k+1
			else:
				b=k
		return a

	func part(a:int,b:int) -> Packet:


		var tail:=size-b
		if not gaps.is_empty():
			tail+=gaps[-1]-gaps[b-1]
		var q:=Packet.new(x,y-tail,b-a,kind,horizontal,ceiling)
		if not gaps.is_empty() and gaps[a]!=gaps[b-1]:
			q.gaps=gaps.slice(a,b)
		q.last_tick=last_tick
		q.speed=speed
		q.lateral=lateral
		q.carry=carry
		q.shed_by=shed_by
		return q

	func _init(col:int, at:float, n:int, mat:int, side:int, roof:int) -> void:
		reset(col,at,n,mat,side,roof)
	func reset(col:int, at:float, n:int, mat:int, side:int, roof:int) -> void:
		gaps.clear()
		shed_by=-1
		lateral=0.
		carry=0.
		x = col
		y = at
		size = n
		kind = mat
		horizontal = side
		ceiling = roof
		speed = 0.0

var land: Terrain2D
var units: Array[TankUnit]


const HULL_MARGIN:=8
var _unit_bands:=PackedByteArray()
var _bands_ready:=false
var version := 0
var allow_winch := true
var bury := true
var _braced := {}


var _cap_first:=PackedInt32Array()
var _cap_end:=PackedInt32Array()
const PORTS := [-9,-6,-3,0,3,6,9]
const SEAL_DEPTH := 4
const SEAL_PORTS := 5
var _dt := 0.0
var _rng := RandomNumberGenerator.new()
var _edited := {}
var _spans := {}
var _awake := {}
const NO_WAKE:=-2*RADIUS-1
var _last_wake:=NO_WAKE
var _sleeping := {}
var _blocked := {}
var _retry := PackedInt32Array()
var _mass_left := 0


var _columns: Array = []
var _seen := {}
var _chain: Array[Vector3i] = []
var _column_cursor := 0
var _run_cursor := 0
var _visit := 0
var _break_at := -1
var _anchored := false
var _topology_dirty := false
var last_links := 0
var last_index := 0
var last_broken := 0
var last_peeled := 0
var last_detached_mass := 0
var _indexed_runs := 0
var _peel_limit := 0
var last_packets := 0
var last_mass := 0
var _hot := PackedInt32Array()
var _inbound := PackedInt32Array()
var _under_roof := {}


var _queue:Array[Packet]=[]
var _head:=0
var _flight:Array[Packet]:
	get:
		return _queue.slice(_head) if _head else _queue


var paint_prefix := 0


var paint_check := false
var _stock: Array[Packet] = []
var _aprons := {}
var _changed := false
var _frame := 0
var _structure := false
var _shifted := {}
var _pending_water: Array[Vector3i] = []
var _water_version := -1
var _water_flow := -1
var _water_at := 0
var _water_attempts := 0
var _alternate := false

var in_flight := 0
var caught := 0
var peak_caught := 0
var injected := 0
var blown_out := 0
var migrated := 0
var collapsed := 0
var packed_shelves := 0
var deposited := 0
var released := 0
var slide_events := 0
var total_drag := 0
var slumps := 0
var work := 0
var last_work := 0
var water_displaced := 0
var swept := 0

func build(t: Terrain2D, tanks: Array[TankUnit], seed_value: int) -> void:
	land = t
	units = tanks
	_rng.seed = seed_value^0x1a793b
	_hot.resize(t.cols)
	_cap_first.resize(t.cols)
	_cap_end.resize(t.cols)
	_retry.resize(t.cols)
	_inbound.resize(t.cols)


	for i in mini(t.cols,4096):
		_stock.append(Packet.new(0,0.,0,0,0,-1))

func interval_below(x:int, start:int) -> int:

	if x<0 or x>=land.cols:
		return start
	if start<=land._surface_cache[x]:
		return land._surface_cache[x]


	if _spans.has(x) and not _edited.has(x):
		var runs:PackedInt32Array=_spans[x]
		var j:=runs.bsearch(start,false)
		if j>=2 and not (j&1) and j<runs.size():
			return runs[j]
	var y := start
	var cells := land.grid
	var width := land.cols
	while y<ROCK and not cells[y*width+x]:
		y+=1
	return y

func corridor(x:int, probe:int) -> Vector2i:

	if x<0 or x>=land.cols:
		return Vector2i.ZERO
	var top := land._surface_cache[x]
	if probe<top:
		return Vector2i(-4096,top)
	if probe>=ROCK or land.grid[probe*land.cols+x]:
		return Vector2i(probe,probe)
	if _spans.has(x) and not _edited.has(x):
		var run:PackedInt32Array = _spans[x]
		var j:=run.bsearch(probe,false)
		if j>=2 and not (j&1) and j<run.size():
			return Vector2i(run[j-1],run[j])
	var a := probe
	var b := probe
	var cells := land.grid
	var width := land.cols
	while a>top and not cells[(a-1)*width+x]:
		a-=1
	while b<ROCK and not cells[b*width+x]:
		b+=1
	return Vector2i(a,b)

static func holds_hook(raw:int) -> bool:
	var m:=raw&7
	return not (raw&LOOSE) and (m==M.SOIL or m==M.STONE or m==M.TURF)

func hook(nose:int, y:int, height:int, side:int, reach:=1) -> Vector2i:


	if y<=0 or not side:
		return Vector2i(-1,-1)
	var w:=land.cols
	for d in reach:
		var x:=nose+side*d
		if x<0 or x>=w:
			break
		var streak:=0
		var row_hit:=-1
		for row in range(mini(y-1,ROCK-1),maxi(y-height,0)-1,-1):
			var raw:=land.grid[row*w+x]
			var visible:=raw!=0 and holds_hook(raw)
			if visible:
				for k in d:
					if land.grid[row*w+nose+side*k]:
						visible=false
						break
			if not visible:
				if row_hit>=0:
					break
				streak=0
				continue
			streak+=1
			if streak>=3 or reach>1:
				row_hit=row
		if row_hit>=0:
			return Vector2i(x,row_hit)
	return Vector2i(-1,-1)

func backed_hook(nose:int, y:int, height:int, side:int, engaged:bool) -> Vector2i:


	var width:=land.cols
	var cells:=land.grid
	var span:=mini(Terrain2D.FRACTURE_DEPTH, nose if side<0 else width-1-nose)
	if span<1 or nose<0 or nose>=width: return Vector2i(-1,-1)
	var streak:=0
	for row in range(mini(y-1,ROCK-1),maxi(y-height,0)-1,-1):
		var x:=nose
		var at:=row*width+x
		var raw:=cells[at]
		for reach in span:
			if (raw&7)!=M.SOIL or not (raw&LOOSE): break
			x+=side
			at+=side
			raw=cells[at]
		if not holds_hook(raw):
			streak=0
			continue

		if x==nose and span>=2 and holds_hook(cells[at+side]) and holds_hook(cells[at+side*2]):
			return Vector2i(x,row)
		streak+=1
		if streak>=3 or engaged:
			return Vector2i(x,row)
	return Vector2i(-1,-1)

func anchor(x:int, y:int, height:int) -> bool:
	return hook(x,y,height,1).x>=0

func _index_units()->void:
	var width:=(land.cols+31)>>5
	if _unit_bands.size()!=width: _unit_bands.resize(width)
	_unit_bands.fill(0)
	for t in units:
		if not is_instance_valid(t) or not t.track: continue
		var r:=t.track.half+maxi(RADIUS+1,HULL_MARGIN)
		var x:=roundi(t.position.x)
		for band in range(maxi(0,(x-r)>>5),mini(width,1+((x+r)>>5))):
			_unit_bands[band]=1
	_bands_ready=true

func inside_hull(x:int,y:int,margin:=0) -> bool:
	if _bands_ready and margin<=HULL_MARGIN and x>=0 and x<land.cols and not _unit_bands[x>>5]: return false
	for t in units:
		if not is_instance_valid(t) or not t.track or not t.is_alive():
			continue
		if absi(x-roundi(t.position.x))>t.track.half+margin:
			continue
		var base := t.track.base_at(x)
		if y>=floori(base)-t.track.height-margin and y<ceili(base)+margin:
			return true
	return false

func _wake(x:int) -> void:


	var first:=maxi(x-RADIUS,0)
	var end:=mini(x+RADIUS+1,land.cols)
	if x>=_last_wake:
		first=maxi(first,_last_wake+RADIUS+1)
	else:
		end=mini(end,_last_wake-RADIUS)
	_last_wake=x
	for k in range(first,end):
		_awake[k] = true

func edit(left:int,right:int,_cut:=true,highest_row:=0) -> void:
	paint_check=true
	for x in range(maxi(0,left),mini(land.cols,right+1)):
		_cap_end[x]=0
		_edited[x]=mini(highest_row,_edited.get(x,ROCK))
	for x in range(maxi(0,left-RADIUS),mini(land.cols,right+RADIUS+1)):
		_awake[x] = true
	version+=1
	_structure = true

func _index(x:int) -> void:


	var y := land._surface_cache[x]
	if y>=ROCK:
		_spans.erase(x)
		return


	var mask:=Image.create_from_data(land.cols,Terrain2D.GRID_H,false,Image.FORMAT_R8,land.grid)
	var n:=ROCK-y
	var strip:=mask.get_region(Rect2i(x,y,1,n)).get_data()
	var hole:=strip.find(0)
	if hole<0:
		_spans.erase(x)
		return
	var runs:=PackedInt32Array()
	var i:=0
	while i<n:
		runs.append(i+y)
		if hole<0:
			runs.append(ROCK)
			break
		runs.append(hole+y)
		i=hole+1
		while i+8<=n and strip.decode_u64(i)==0: i+=8
		while i<n and not strip[i]: i+=1
		if i<n: hole=strip.find(0,i)
	if runs[-1]<ROCK:
		runs.append(ROCK)
		runs.append(ROCK)
	if runs.size()<=2:
		_spans.erase(x)
	else:
		_spans[x] = runs

func _last_roof(x:int) -> int:
	if not _spans.has(x):
		return 0
	var roof:PackedInt32Array=_spans[x]
	return roof[-3]

func _group_shelves(x:int,runs:PackedInt32Array) -> bool:


	if not bury or runs.size()<18 or _braced.has(x) or _inbound[x]:
		return false
	var data:=land.grid
	var width:=land.cols
	var shape:=PackedInt32Array()
	for j in range(0,runs.size()-2,2):
		if j and runs[j]-runs[j-1]>4:
			return false
		for y in range(runs[j],runs[j+1]):
			var v:=data[y*width+x]
			if (v&7)!=M.SAND and not (v&LOOSE):
				return false
			shape.append(y-shape.size())
	if last_detached_mass+shape.size()>MASS_BUDGET:
		return false
	for t in units:
		if is_instance_valid(t) and t.track and absi(x-roundi(t.position.x))<=t.track.half+RADIUS:
			return false
	last_peeled+=1
	packed_shelves+=runs.size()/2-1
	_release(x,runs[0],runs[-3],M.SAND,shape)
	_spans.erase(x)
	return true

func _index_dirty(x:int) -> void:
	_index(x)
	if not _spans.has(x):
		return
	var runs:PackedInt32Array=_spans[x]
	if _group_shelves(x,runs):
		_indexed_runs+=1+runs.size()/24
		return
	var again := false
	_indexed_runs+=runs.size()/2-1


	for j in range(runs.size()-4,-1,-2):
		var y := runs[j+1]
		if _rests_on_vehicle(x,y):
			continue
		while y>runs[j]:
			var grain:=land.grid[(y-1)*land.cols+x]
			if (grain&7)!=M.SAND and not (grain&LOOSE):
				break
			y-=1
		if y!=runs[j+1]:
			if last_peeled>=_peel_limit or last_detached_mass+runs[j+1]-y>MASS_BUDGET:
				_edited[x]=0
				break
			last_peeled+=1
			_release(x,y,runs[j+1],M.SAND)
			again = true
	if again:
		_index(x)

func _start_graph() -> void:


	_columns=_spans.keys()
	_seen.clear()
	_column_cursor=0
	_run_cursor=0
	_chain.clear()
	_visit=0
	_break_at=-1
	_topology_dirty=false

func _next_run() -> bool:
	while _column_cursor<_columns.size() and last_links<LINK_BUDGET:
		var x:int=_columns[_column_cursor]
		var spans:PackedInt32Array=_spans.get(x,PackedInt32Array())
		while _run_cursor<spans.size()-2 and last_links<LINK_BUDGET:
			var j:=_run_cursor
			_run_cursor+=2
			var key:=Vector2i(x,spans[j+1])
			if not _seen.has(key):
				_seen[key]=true
				_chain.append(Vector3i(x,spans[j],spans[j+1]))
				_visit=0
				_anchored=false
				return true
			last_links+=1
		if _run_cursor>=spans.size()-2:
			_column_cursor+=1
			_run_cursor=0
	return false

func _visit_run(node:Vector3i) -> void:


	var bot:=node.z
	var current:PackedInt32Array=_spans[node.x]
	var top:=current[current.bsearch(bot)-1]
	_anchored=_anchored or _rests_on_vehicle(node.x,bot)
	if not _anchored:
		for y in range(top,bot):
			if (land.grid[y*land.cols+node.x]&7)==M.FOAM:
				_anchored=true
				break
	for dx:int in [-1,1]:
		var x:=node.x+dx
		if x<0 or x>=land.cols:
			continue
		if not _spans.has(x):
			_anchored=_anchored or land._surface_cache[x]<bot
			continue
		var other:PackedInt32Array=_spans[x]
		_anchored=_anchored or other[-2]<bot


		var start:=other.bsearch(top,false)&~1
		for k in range(start,other.size()-2,2):
			if other[k]>=bot:
				break
			var key:=Vector2i(x,other[k+1])
			if other[k]<bot and other[k+1]>top and not _seen.has(key):
				_seen[key]=true
				_chain.append(Vector3i(x,other[k],other[k+1]))

func _detach(node:Vector3i) -> bool:


	var runs:PackedInt32Array=_spans[node.x]
	var j:=runs.bsearch(node.z)-1
	assert(j>=0 and not (j&1) and runs[j+1]==node.z)
	if last_detached_mass+node.z-runs[j]>MASS_BUDGET:
		return false
	_release(node.x,runs[j],node.z,M.SAND)
	runs.remove_at(j)
	runs.remove_at(j)
	if _column_cursor<_columns.size() and _columns[_column_cursor]==node.x and j<_run_cursor:
		_run_cursor-=2
	if runs.size()==2:
		_spans.erase(node.x)
	else:
		_spans[node.x]=runs
	return true

func _structure_pass() -> void:
	if not _edited.is_empty():


		_peel_limit=clampi(3*FALL_BUDGET-packet_count(),8,PEEL_BUDGET)

		var batch:=PackedInt32Array()
		for x:int in _edited:
			batch.append(x)
			if batch.size()>=INDEX_BUDGET:
				break
		for x in batch:


			var top:int=_edited[x]
			_edited.erase(x)
			var lowest:=_last_roof(x)
			_index_dirty(x)
			last_index+=1
			if not _topology_dirty:
				lowest=maxi(lowest,_last_roof(x))
				lowest=maxi(lowest,maxi(_last_roof(x-1),_last_roof(x+1)))
				_topology_dirty=top<lowest
			if _indexed_runs>=INDEX_RUN_BUDGET or last_peeled>=_peel_limit or last_detached_mass>MASS_BUDGET-ROCK:
				break
		if not _edited.is_empty():
			return
	if _topology_dirty:
		_start_graph()
	while last_links<LINK_BUDGET:
		if _chain.is_empty() and not _next_run():
			if _column_cursor>=_columns.size():
				_structure=false
				_seen.clear()
				_columns.clear()
			return
		if _break_at<0:
			while _visit<_chain.size() and last_links<LINK_BUDGET:
				_visit_run(_chain[_visit])
				_visit+=1
				last_links+=1
			if _visit<_chain.size():
				return
			if _anchored:
				_chain.clear()
				continue
			_break_at=0
		while _break_at<_chain.size() and last_broken<BREAK_BUDGET:
			if not _detach(_chain[_break_at]):
				return
			last_broken+=1
			_break_at+=1
		if _break_at<_chain.size():
			return


		_chain.clear()
		_break_at=-1
		if last_broken>=BREAK_BUDGET:
			return
	_structure=true

func _release(x:int,top:int,bot:int,mat:int,gaps:=PackedInt32Array()) -> void:
	var mass:=bot-top if gaps.is_empty() else gaps.size()
	last_detached_mass+=mass
	var cells:=land.grid
	var width:=land.cols

	var roof:=-1
	if top>land._surface_cache[x]:
		roof=top if cells[(top-1)*width+x] else corridor(x,top-1).x
	_cap_end[x]=0
	for y in range(top,bot):
		cells[y*width+x]=M.EMPTY
	if top==land._surface_cache[x] and _spans.has(x):
		var spans:PackedInt32Array=_spans[x]

		if spans[0]==top and spans[1]==bot and cells[spans[2]*width+x]:
			land._surface_cache[x]=spans[2]
		else:
			land._recompute_column_surface(x)
	else:
		land._recompute_column_surface(x)
	_send(x,bot-1,mass,mat,0,roof)
	_queue[-1].gaps=gaps
	collapsed+=mass
	_changed = true
	_wake(x)
	land.flow.wake_world(x,top,bot)

func _send(x:int, y:float, n:int, m:int, side:int, roof:int) -> void:
	var p:Packet
	if _stock.is_empty():
		p=Packet.new(x,y,n,m,side,roof)
	else:
		p=_stock.pop_back()
		p.reset(x,y,n,m,side,roof)
	p.last_tick=_frame
	_queue.append(p)
	in_flight+=n
	_reserve(x,roof,n)

func _reserve(x:int, roof:int, n:int) -> void:
	if roof<0:
		_inbound[x]+=n
	else:
		var key := Vector2i(x,roof)
		var pending := int(_under_roof.get(key,0))+n
		if pending>0:
			_under_roof[key]=pending
		else:
			_under_roof.erase(key)

func _offer(x:int,first:int,end:int,roof:int,floor_y:int) -> int:


	var due:=_inbound[x] if roof<0 else int(_under_roof.get(Vector2i(x,roof),0))
	if bury and not units.is_empty() and (not _bands_ready or _unit_bands[x>>5]):
		for t in units:
			if not is_instance_valid(t) or not t.track or not t.is_alive() or not t.track.grounded:
				continue
			if absi(x-roundi(t.position.x))<=t.track.half and first<floori(t.track.base_at(x)):
				floor_y=mini(floor_y,t.track.roof_at(x))
	var slot:=floor_y-due
	var n:=mini(end-first,slot-maxi(1,roof))
	if n<=0:
		return 0
	_send(x,mini(end,slot)-1,n,M.SAND,0,roof)
	return n


func _offer_scan(mask:Image,x:int,top:int,a:int,b:int)->int:
	var length:=ROCK-top
	var strip:=mask.get_region(Rect2i(x,top,1,length)).get_data()
	var added:=0
	var pos:=strip.find(0,a-top)
	while pos>=0 and pos<b-top:
		var roof:=pos
		if pos==a-top:
			while roof>0 and not strip[roof-1]: roof-=1
		var end:=pos+1
		while end+8<=length and strip.decode_u64(end)==0: end+=8
		while end<length and not strip[end]: end+=1
		added+=_offer(x,top+pos,mini(b,top+end),top+roof,top+end)
		if end+1>=b-top: break
		pos=strip.find(0,end+1)
	return added

func pour(center:Vector2,radii:Vector2,offsets:=PackedInt32Array()) -> int:
	if radii.x<=0. or radii.y<=0.:
		return 0
	var added := 0
	var indexed:=_bands_ready
	var width:=land.cols
	var cells:=land.grid
	var heights:=land._surface_cache
	var mask:Image
	var wide:=_edited.size()>=32 and radii.x>=32.
	if not indexed and bury and not units.is_empty():
		_index_units()
	for x in range(maxi(0,ceili(center.x-radii.x)),mini(width,floori(center.x+radii.x)+1)):
		var nx := (x-center.x)/radii.x
		var ry := radii.y*sqrt(maxf(0.,1.-nx*nx))
		var cy:=center.y+(offsets[x] if x<offsets.size() else 0)
		var a := maxi(1,ceili(cy-ry))
		var b := mini(ROCK,floori(cy+ry)+1)
		var surface:=heights[x]
		if a<surface and a<b:
			var end:=mini(surface,b)
			added+=_offer(x,a,end,-1,surface)
			a=end
		if a>=b: continue


		if not _edited.has(x):
			if _spans.has(x):
				var runs:PackedInt32Array=_spans[x]
				for j in range(1,runs.size()-1,2):
					var roof:=runs[j]
					if roof>=b: break
					var floor_y:=runs[j+1]
					if floor_y<=a: continue
					added+=_offer(x,maxi(a,roof),mini(b,floor_y),roof,floor_y)
			continue


		if wide and b-a>=128:
			if not mask:
				mask=Image.create_from_data(width,Terrain2D.GRID_H,false,Image.FORMAT_R8,cells)
			added+=_offer_scan(mask,x,surface,a,b)
			continue
		while a<b:
			if cells[a*width+x]:
				a+=1
				continue
			var lane:=corridor(x,a)
			added+=_offer(x,a,mini(b,lane.y),lane.x,lane.y)
			a=lane.y
	_bands_ready=indexed
	injected += added
	if added:
		land.queue_redraw()
	return added

func excavate(c:Vector2,r:float) -> int:

	if in_flight==0:
		return 0
	var keep: Array[Packet] = []
	var removed := 0
	var first:=ceili(c.x-r)
	var last:=floori(c.x+r)
	var squared:=r*r
	var indexed:=_bands_ready
	if not indexed:
		_index_units()


	var start:=_head
	for i in range(start,_queue.size()):
		var p:=_queue[i]
		if p.x<first or p.x>last:
			continue
		var dx:=p.x-c.x
		var dy := sqrt(maxf(0.,squared-dx*dx))
		var front:=_front(p)
		var a:=p.at_row(ceili(c.y-dy),floori(front))
		var b:=p.at_row(floori(c.y+dy)+1,floori(front))
		if a>=b:
			continue
		if i>start: keep.append_array(_queue.slice(start,i))
		start=i+1
		if p.last_tick<_frame:
			if p.shed_by<0:
				_time_of_flight(p)
			p.last_tick=_frame
			p.y=front
		removed+=b-a
		_reserve(p.x,p.ceiling,a-b)
		_wake(p.x)
		if a:
			keep.append(p.part(0,a))
		if b<p.size:
			keep.append(p.part(b,p.size))
		if _stock.size()<land.cols:
			_stock.append(p)
	_bands_ready=indexed
	if removed:
		if start<_queue.size(): keep.append_array(_queue.slice(start))
		_queue=keep
		_head=0
		paint_prefix=0
	in_flight-=removed
	if removed:
		land.queue_redraw()
	return removed

func falling_bounds(left:int,right:int) -> Dictionary:


	var result:={}
	for i in range(_head,_queue.size()):
		var p:=_queue[i]
		if p.x<left or p.x>=right:
			continue
		var end:=floori(_front(p))+1
		var start:=end-p.height()
		if result.has(p.x):
			var other:Vector2i=result[p.x]
			start=mini(start,other.x)
			end=maxi(end,other.y)
		result[p.x]=Vector2i(start,end)
	return result

func displace_water(x:int,y:int) -> void:


	var flow := land.flow
	var i := (y>>1)*flow.w+(x>>1)
	if flow.cells[i]!=M.WATER:
		return
	var cap := -1 if y<land._surface_cache[x] else corridor(x,y).x
	_pending_water.append(Vector3i(x>>1,y>>1,cap))
	_water_version=-1
	water_displaced+=1
	flow.cells[i]=0
	flow.dirty=true

func _drop(x:int, y:int, m:int) -> void:
	if (x&1) and (y&1):
		displace_water(x,y)
	land.grid[y*land.cols+x] = m
	land._surface_cache[x] = mini(land._surface_cache[x],y)
	_transition(x,y)
	_changed = true
	deposited+=1

func _transition(x:int,y:int) -> void:
	var idx:=y*land.cols+x
	var lower:=idx+land.cols
	if not land.grid[lower]:

		_edited[x]=0
	else:


		if (x>0 and land.grid[idx-1] and not land.grid[lower-1]) or (x+1<land.cols and land.grid[idx+1] and not land.grid[lower+1]):
			_edited[x]=0
	if _spans.has(x):


		var runs:PackedInt32Array = _spans[x]
		var updated := false
		for index in range(0,runs.size(),2):
			if y==runs[index]-1 and (index==0 or y>runs[index-1]) and land.grid[y*land.cols+x]:
				runs[index] = y
				updated=true
				break
			if y==runs[index] and y<runs[index+1]-1 and not land.grid[y*land.cols+x]:
				runs[index] = y+1
				updated=true
				break
		if updated:
			_spans[x]=runs
		else:
			_edited[x]=0
	if (x&1) and (y&1) and land.grid[idx]:
		var f := land.flow
		var i := (y>>1)*f.w+(x>>1)
		if f.cells[i]:
			f.cells[i] = 0
			f.dirty = true
	if not _shifted.has(x):
		_shifted[x] = Vector2i(y,y)
	else:
		var q:Vector2i = _shifted[x]
		_shifted[x] = Vector2i(mini(y,q.x),maxi(y,q.y))

func _drift(x:int, y:int, signed_mass:int, material:=M.SAND) -> void:
	if _bands_ready and not _unit_bands[x>>5]: return
	for t in units:
		if not is_instance_valid(t) or not t.track or not t.is_alive():
			continue
		if absi(x-roundi(t.position.x))>t.track.half:
			continue


		var dist:=absf(t.track.base_at(x)-y)
		if dist<3.:
			var coupling:=1.-.5*maxf(0.,dist-1.)
			t.track.add_flux(signed_mass*coupling*(1. if (material&7)==M.SAND else .5))
			total_drag+=absi(signed_mass)

func _rests_on_vehicle(x:int, bottom:int) -> bool:
	if not _braced.has(x):
		return false
	return _braced[x].y==bottom

func plough(t:TankUnit, side:int) -> void:


	var k:=t.track
	var x:=roundi(t.position.x)+side*(k.half+1)
	if x<0 or x>=land.cols:
		return
	var bottom:=mini(ROCK,floori(k.base_at(x))-1)
	if bottom<=1:
		return
	var y:=bottom
	var first:=land.grid[(y-1)*land.cols+x]
	if (first&7)!=M.SAND and not (first&LOOSE):
		return


	while y>bottom-k.height and y>1:
		var raw:=land.grid[(y-1)*land.cols+x]
		if (raw&7)!=M.SAND and not (raw&LOOSE): break
		y-=1

	var cx:=roundi(t.position.x)
	var top:=mini(k.roof_at(cx),mini(k.roof_at(cx-k.half+8),k.roof_at(cx+k.half-8)))-2
	if top<1 or top>=y:
		return
	for row in range(top,y):
		if land.grid[row*land.cols+x]:
			return
	var owner:=units.find(t)
	if owner<0:
		return
	first=land.grid[y*land.cols+x]&~Terrain2D.SCORCH
	var n:=1
	while n<mini(bottom-y,3) and (land.grid[(y+n)*land.cols+x]&~Terrain2D.SCORCH)==first:
		n+=1
	if top<n or corridor(x,y-1).x>top-n+1 or inside_hull(x,top):
		return
	_cap_end[x]=0
	for row in range(y,y+n):
		land.grid[row*land.cols+x]=M.EMPTY
	land._recompute_column_surface(x)
	land.flow.wake_world(x,y,y+n)
	_wake(x)
	migrated+=n
	_changed=true
	var cap:=-1 if top<land._surface_cache[x] else corridor(x,top).x
	_send(x,top,n,first,-side,cap)
	_queue[-1].shed_by=owner
	_edited[x]=0
	_structure=true
	_finish()

func shed(t:TankUnit, side:int) -> void:
	if _braced.is_empty() or t.buried or not t.track:
		return
	for x:int in _braced.keys():
		var brace:Vector2i = _braced[x]
		if units[brace.x]!=t:
			continue
		var y := brace.y


		while y>0 and brace.y-y<SEAL_DEPTH and (land.grid[(y-1)*land.cols+x]&7)==M.SAND:
			y-=1
		if brace.y-y>=SEAL_DEPTH:
			continue
		_braced.erase(x)
		if y==brace.y:
			continue
		_release(x,y,brace.y,M.SAND)
		collapsed-=brace.y-y
		var p := _queue[-1]
		p.shed_by = brace.x
		p.horizontal = -side
		_edited[x]=0
		_structure=true
	_finish()

func _roll_off(p:Packet) -> bool:
	if p.shed_by<0:
		return false
	var t := units[p.shed_by]
	if not is_instance_valid(t) or not t.is_alive() or not t.track or absi(p.x-roundi(t.position.x))>t.track.half+1:
		p.shed_by=-1
		return false


	for i in 2:
		var dest := p.x+p.horizontal
		var row := clampi(floori(p.y),0,ROCK-1)
		if dest<0 or dest>=land.cols or land.grid[row*land.cols+dest]:
			p.shed_by=-1
			return false
		_reserve(p.x,p.ceiling,-p.size)
		_wake(p.x)
		p.x=dest
		p.ceiling=-1 if row<land._surface_cache[dest] else corridor(dest,row).x
		_reserve(p.x,p.ceiling,p.size)
	return true

func _unblock() -> void:


	for x:int in _blocked.keys():
		var hit:Vector2i=_blocked[x]
		if not inside_hull(hit.x,hit.y):
			_blocked.erase(x)
			_awake[x]=true

func _check_bearings() -> void:
	for x:int in _braced.keys():
		var brace:Vector2i = _braced[x]
		var t := units[brace.x]
		if not is_instance_valid(t) or not t.is_alive() or not t.track or not t.track.grounded or absi(x-roundi(t.position.x))>t.track.half or t.track.roof_at(x)!=brace.y or not land.grid[(brace.y-1)*land.cols+x]:
			_braced.erase(x)
			_edited[x]=0
			_structure=true
			_wake(x)


func _cap_top(x:int, y:int) -> int:
	var data:=land.grid
	var w:=land.cols
	var start:=y
	if y<=_cap_end[x] and y>_cap_first[x]:
		y=_cap_first[x]
	var offset:=(y-1)*w+x
	while offset>=0 and (data[offset]&7)==M.SAND:
		offset-=w
		y-=1
	if start-y>SEAL_DEPTH*3:
		_cap_first[x]=y
		_cap_end[x]=start
	return y

func _obstacle(p:Packet, bottom:int, travel:float, commit:=true) -> int:


	if not bury or (_bands_ready and not _unit_bands[p.x>>5]):
		return bottom
	for i in units.size():
		var t := units[i]
		if not is_instance_valid(t) or not t.track or not t.is_alive():
			continue
		if absi(p.x-roundi(t.position.x))>t.track.half or not t.track.grounded or t.track.pulling:
			continue
		var y := t.track.roof_at(p.x)

		var low := floori(t.track.base_at(p.x))
		if y<1 or bottom<=y or floori(p.y)-p.height()+1>=low-1:
			continue
		if floori(p.y)>y and p.horizontal:


			continue
		if floori(p.y)>=y and land.grid[(y-1)*land.cols+p.x]:

			var a:=_cap_top(p.x,y)
			if a<y:
				return a
		if commit and p.y+travel>=y-1 and not land.grid[(y-1)*land.cols+p.x]:
			_braced[p.x] = Vector2i(i,y)
			_edited[p.x]=0
			_structure=true
		bottom = y
	return bottom

func overhead_sand() -> bool:


	for t in units:
		if not t.track or not t.is_alive() or t.buried:
			continue
		var grains := 0


		var needed := maxi(1,SEAL_PORTS-t.covered_ports)*SEAL_DEPTH
		var center := roundi(t.position.x)
		for i in range(_head,_queue.size()):
			var p:=_queue[i]
			if absi(center-p.x)>10:
				continue
			var row := floori(_front(p))
			var hatch := t.track.roof_at(p.x)
			if row<hatch and interval_below(p.x,maxi(0,row))>=hatch-SEAL_DEPTH:
				grains+=p.size
				if grains>=needed:
					return true
	return false

func check_cover(t:TankUnit) -> bool:
	if not bury or not t.track or not t.is_alive():
		return false
	var ports := 0
	var depth := 0
	var center := roundi(t.position.x)
	var sealed := false
	for d:int in PORTS:
		var x := center+d
		var y := t.track.roof_at(x)
		var top:=_cap_top(x,y)
		if y-top>=SEAL_DEPTH:
			ports+=1
		if d==0:
			sealed = y-top>=SEAL_DEPTH
		depth+=y-top
	t.covered_ports = ports
	t.cover_depth = roundi(depth/float(PORTS.size()))
	var covered := ports>=SEAL_PORTS and sealed
	if t.buried!=covered:
		for col in range(center-t.track.half,center+t.track.half+1):
			_awake[col]=true
		t.buried=covered
		t.air_clock=0
		if covered:
			t._vel = Vector2.ZERO
			t.is_charging = false
		t.queue_redraw()
	return covered

func _catch(p:Packet, target:int) -> int:


	for t in units:
		if not is_instance_valid(t) or not t.track or not t.is_alive():
			continue
		if absi(p.x-roundi(t.position.x))>t.track.half+1:
			continue
		var base := t.track.base_at(p.x)
		if p.y-p.size>=base or target<floori(base)-2:
			continue
		var stop:=floori(base)-t.track.height-2
		if floori(p.y)<stop:
			continue
		var stored:=int(_aprons.get(t,0))
		var take:=mini(p.size,2*t.track.foot.size()-stored)
		if take>0:
			_aprons[t]=stored+take
			caught+=take
			peak_caught=maxi(peak_caught,stored+take)
			if p.horizontal:
				_drift(p.x,floori(base),p.horizontal*take,p.kind)
		if take<p.size:


			p.y=maxi(stop,0)
			p.speed=0.
			p.lateral=0.
		return take
	return -1

func _free_travel(speed:float,n:int) -> float:


	var dv:=GRAVITY*TICK
	if speed+dv*n<490.: return TICK*(n*speed+dv*n*(n+1)*.5)
	var ramp:=mini(n,maxi(0,floori((490.-speed)/dv)))
	return TICK*(ramp*speed+dv*ramp*(ramp+1)*.5+(n-ramp)*490.)

func _time_of_flight(p:Packet) -> float:
	var n:=maxi(1,_frame-p.last_tick)
	var travel:=minf(490.,p.speed+GRAVITY*TICK)*TICK if n==1 else _free_travel(p.speed,n)
	p.last_tick=_frame
	p.speed=minf(490.,p.speed+GRAVITY*TICK*n)
	return travel

func _floor_for(p:Packet) -> int:
	var start:=clampi(floori(p.y),0,ROCK)
	if start<=land._surface_cache[p.x]:
		return land._surface_cache[p.x]
	if land.grid[start*land.cols+p.x]:


		if not _edited.has(p.x):
			if not _spans.has(p.x) and p.ceiling<0:
				return land._surface_cache[p.x]
			if _spans.has(p.x):
				var ends:PackedInt32Array=_spans[p.x]
				var j:=ends.bsearch(start,false)
				if (j&1) and ends[j-1]>=p.ceiling:
					return ends[j-1]
		var y:=start
		var cap:=maxi(land._surface_cache[p.x],p.ceiling)


		var x:=p.x
		if y>cap and y<=_cap_end[x] and y>_cap_first[x]:
			y=maxi(cap,_cap_first[x])
		var data:=land.grid
		var width:=land.cols
		var at:=(y-1)*width+x
		while y>cap:
			var v:=data[at]
			if (v&7)!=M.SAND and not (v&LOOSE):
				break
			at-=width
			y-=1
		return y
	return interval_below(p.x,start)

func _front(p:Packet) -> float:


	var dt:=_frame-p.last_tick
	if dt<=0 or p.shed_by>=0:
		return p.y
	var travel:=_free_travel(p.speed,dt)
	var surface:=land._surface_cache[p.x]
	var limit:=surface if p.y<=surface else _floor_for(p)
	if bury and (not _bands_ready or _unit_bands[p.x>>5]) and not units.is_empty():
		limit=_obstacle(p,limit,travel,false)
	return minf(limit-1.,p.y+travel)

func _deposit(p:Packet,floor_y:int,allowed:int) -> int:


	if allowed<=0 or floor_y<1:
		return 0
	var x:=p.x
	var data:=land.grid
	var w:=land.cols
	var first:=maxi(0,floor_y-allowed)
	var surface:=land._surface_cache[x]
	if floor_y>surface:
		if data[(floor_y-1)*w+x]:
			return 0
		first=maxi(first,corridor(x,floor_y-1).x)
	if not _bands_ready or _unit_bands[x>>5]:
		for t in units:
			if not is_instance_valid(t) or not t.track or not t.is_alive() or absi(x-roundi(t.position.x))>t.track.half:
				continue
			var base:=t.track.base_at(x)
			if floor_y>floori(base)-t.track.height:
				first=maxi(first,ceili(base))
	if first>=floor_y:
		return 0
	var n:=floor_y-first
	var m:=M.SAND if _braced.has(x) and _braced[x].y>=floor_y else p.kind


	if land.flow._has_matter and (x&1):


		var fw:=land.flow.w
		var fluid:=land.flow.cells
		var cap:=-1 if floor_y<=surface else corridor(x,floor_y-1).x
		var paid:=0
		for row in range((floor_y>>1)-1,(first>>1)-1,-1):
			var i:=row*fw+(x>>1)
			var kind:=fluid[i]
			if not kind:
				continue
			if paid+floor_y-2*row+8>_mass_left and floor_y>2*row+2:
				first=2*row+2
				n=floor_y-first
				break
			if kind==M.WATER:
				_pending_water.append(Vector3i(x>>1,row,cap))
				_water_version=-1
				water_displaced+=1
			fluid[i]=0
			paid+=8
		if paid:
			land.flow.dirty=true
			land.flow.wake_world(x,first,floor_y)
			_mass_left-=paid
	for y in range(first,floor_y):
		data[y*w+x]=m
	land._surface_cache[x]=mini(surface,first)
	if floor_y!=surface or _spans.has(x):


		if floor_y<ROCK and not data[floor_y*w+x]:
			_edited[x]=0
		elif _spans.has(x) and not _edited.has(x):
			var runs:PackedInt32Array=_spans[x]
			var j:=runs.find(floor_y)
			if j<0 or (j&1) or (j>0 and first<=runs[j-1]):
				_edited[x]=0
			else:
				runs[j]=first
				_spans[x]=runs
		elif floor_y!=surface:
			_edited[x]=0
	for dx:int in [-1,1]:
		if not _spans.has(x+dx):
			continue
		var side:PackedInt32Array=_spans[x+dx]
		for j in range(1,side.size()-1,2):
			if side[j]>first and side[j]<=floor_y:
				_topology_dirty=true
				_structure=true
				break
	_changed=true
	deposited+=n
	_mass_left-=n
	_wake(x)
	if p.horizontal:
		_drift(x,floor_y,p.horizontal*n,p.kind)
	return n

func _land(p:Packet,travel:float) -> int:
	var free_front:=p.y+travel
	var end:=floori(free_front)+1
	var floor_y:=land._surface_cache[p.x]
	if p.y>floor_y:
		floor_y=_floor_for(p)
	if bury and (not _bands_ready or _unit_bands[p.x>>5]):
		floor_y = _obstacle(p,floor_y,travel)
	p.y = minf(floor_y-1.,free_front)
	if not bury:
		var accepted:=_catch(p,floor_y)
		if accepted>=0:
			return accepted
	if end<floor_y:
		return 0
	var due:=p.size
	if not p.gaps.is_empty():


		due-=p.gaps.bsearch(p.gaps[-1]-(end-floor_y))
	var allowed:=mini(due,_mass_left)
	var count:=_deposit(p,floor_y,allowed)
	if not p.gaps.is_empty() and count<p.size:
		var rest:=p.size-count
		var next_front:=free_front-count-(p.gaps[-1]-p.gaps[rest-1])
		p.gaps.resize(rest)
		if p.gaps[0]==p.gaps[-1]:
			p.gaps.clear()
		if count==due:

			p.y=next_front
			return count
	if count<p.size:
		p.y = maxi(0,floor_y-count-1)
		p.speed = 0
		p.lateral=0.
		if count<allowed and _mass_left>0:
			_divert(p,p.size-count)
	return count

func _divert(p:Packet, remaining:int) -> void:


	var y:=floori(p.y)
	for side:int in [-1,1]:
		for d in range(1,25):
			var x:=p.x+d*side
			if x<0 or x>=land.cols or land.grid[y*land.cols+x] or inside_hull(x,y):
				break
			var lane:=corridor(x,y)
			var roof:=-1 if lane.x<0 else lane.x
			var due:=_inbound[x] if roof<0 else int(_under_roof.get(Vector2i(x,roof),0))
			if lane.y-due-maxi(1,roof)<remaining:
				continue
			_reserve(p.x,p.ceiling,-remaining)
			_wake(p.x)
			_reserve(x,roof,remaining)
			p.x=x
			p.ceiling=roof
			p.horizontal=side
			return

func _glide(p:Packet) -> void:


	p.carry+=p.lateral*TICK
	p.lateral*=.979
	if p.carry<1.:
		return
	p.carry-=1.
	var x:=p.x+p.horizontal
	var y:=floori(p.y)
	if x<0 or x>=land.cols or y<1 or y>=ROCK or land.grid[y*land.cols+x] or land.grid[y*land.cols+p.x] or inside_hull(x,y,1):
		p.lateral=0.
		return
	var roof:=-1
	if y>=land._surface_cache[x]:
		roof=corridor(x,y).x
	_reserve(p.x,p.ceiling,-p.size)
	_wake(p.x)
	p.x=x
	p.ceiling=roof
	_reserve(x,roof,p.size)

func packet_count()->int:
	return _queue.size()-_head

func _advance_packets() -> void:


	_mass_left=MASS_BUDGET
	var before:=deposited
	var live:Array[Packet]=[]
	var visited:=0
	var limit:=mini(packet_count(),FALL_BUDGET)
	var open:=bury and _bands_ready
	var surface:=land._surface_cache
	var prev_speed:=-INF
	var prev_dt:=0
	var next_speed:=0.
	var travel:=0.
	while visited<limit and _mass_left>0:
		var p:=_queue[_head+visited]
		visited+=1
		if p.shed_by>=0 and _roll_off(p):
			p.last_tick=_frame
			live.append(p)
			continue
		if p.lateral>0.:
			_glide(p)
		var original := p.x
		var roof := p.ceiling


		var dt:=maxi(1,_frame-p.last_tick)
		if p.speed==prev_speed and dt==prev_dt:
			p.last_tick=_frame
			p.speed=next_speed
		else:
			prev_speed=p.speed
			prev_dt=dt
			travel=_time_of_flight(p)
			next_speed=p.speed
		if open and not _unit_bands[original>>5] and p.y+travel<surface[original]-1:
			p.y+=travel
			live.append(p)
			continue
		var n := _land(p,travel)
		p.size-=n
		in_flight-=n
		if n:
			_reserve(original,roof,-n)
			if not bury:
				_wake(original)
		if p.size:
			live.append(p)
		elif _stock.size()<land.cols:
			_stock.append(p)
	last_packets=visited
	last_mass=deposited-before
	paint_prefix=maxi(0,paint_prefix-visited)
	_head+=visited
	if _head==_queue.size():
		_queue=live
		_head=0
	else:
		if _head>=packet_count():
			_queue=_queue.slice(_head)
			_head=0
		_queue.append_array(live)
	land.queue_redraw()

func _feed_aprons() -> void:
	for t:TankUnit in _aprons.keys():
		var n:int = _aprons[t]
		var c := roundi(t.position.x)
		var a := t.track.half
		var done := 0


		var room:=t.track.lift_budget()
		var rows:=PackedInt32Array()
		var need:=PackedFloat64Array()
		var clear:=t.is_alive() and t.track.grounded and not t.track.pulling
		for i in 2*a+1:
			var x:=c+i-a
			var base:=t.track.base_at(x)
			var span:=corridor(x,floori(base)-t.track.height/2)
			room=minf(room,base-t.track.height-span.x)
			if span.y+.0001<base or room<-.0001:
				clear=false
				break
			rows.append(span.y-1)
			need.append(base-(span.y-1))
		if clear:

			for pass_index in 2:
				for offset in rows.size():
					if done>=n:
						break
					var j:=(offset+_frame*17)%rows.size()
					if (need[j]>0.)!=(pass_index==1) or need[j]>room+.00005:
						continue
					var x:=c+j-a
					var y:=rows[j]
					if y<1 or land.grid[y*land.cols+x]:
						continue
					_drop(x,y,M.SAND)
					_wake(x)
					done+=1
		if not done:


			for side:int in [-1,1]:
				var lip:=c+side*a
				var x:=lip+3*side
				if x<0 or x>=land.cols or n==done:
					continue
				var y:=floori(t.track.base_at(lip))-t.track.height/2
				var k:=0
				for d in mini(4,n-done):
					var row:=y-d
					if row<1 or row>=ROCK:
						break
					var open:=true
					for col in range(lip+side,x+side,side):
						if land.grid[row*land.cols+col] or inside_hull(col,row):
							open=false
							break
					if not open:
						break
					k+=1
				if k:
					_send(x,y,k,M.SAND,side,-1 if y<land._surface_cache[x] else corridor(x,y).x)
					done+=k
		released+=done
		caught-=done
		if n==done:
			_aprons.erase(t)
		else:
			_aprons[t]=n-done

func _relax(x:int) -> void:
	var top := land._surface_cache[x]
	for i in 3:
		if not _transfer(x,top,false) or land._surface_cache[x]!=top+1:
			break
		top+=1
	if not _spans.has(x):
		return
	var spans:PackedInt32Array=_spans[x]


	for i in range(2,spans.size(),2):
		var y := spans[i]
		if y>top and y<ROCK and not land.grid[(y-1)*land.cols+x]:
			for j in 3:
				if not _transfer(x,y,true):
					break
				y+=1

func _batch_width(x:int,y:int,dest:int,floor_y:int,m:int) -> int:


	if _spans.has(x) or _spans.has(x-1) or _spans.has(x+1):
		return 1
	var n:=mini(SLAB,(floor_y-_inbound[dest]-y-ceili(REST*absi(dest-x))+1)/2)
	if n<2:
		return 1
	if not _bands_ready or _unit_bands[x>>5]:
		for t in units:
			if is_instance_valid(t) and t.track and t.is_alive() and absi(roundi(t.position.x)-x)<=t.track.half+RADIUS+1:
				return 1
	var side:=signi(dest-x)
	for col in range(x+side,dest+side,side):
		n=mini(n,land._surface_cache[col]-_inbound[col]-y)
		if n<2:
			return 1
	var cells:=land.grid
	var w:=land.cols
	for j in range(1,n):
		if (cells[(y+j)*w+x]&~Terrain2D.SCORCH)!=(m&~Terrain2D.SCORCH):
			return j
	return n

func _pass_hull(x:int,col:int,y:int,level:int) -> int:


	var launch:=y
	for t in units:
		if not is_instance_valid(t) or not t.track or not t.is_alive() or absi(col-roundi(t.position.x))>t.track.half:
			continue
		var base:=t.track.base_at(col)
		if y>=floori(base)-t.track.height and y<ceili(base):


			if y<floori(t.track.base_at(x))-1 or ceili(base)>=level:
				_blocked[x]=Vector2i(col,y)
				return -1
			launch=maxi(launch,ceili(base))
	return launch

func _transfer(x:int, y:int, underground:bool) -> bool:


	if y>=ROCK or y<0:
		return false
	var cells:=land.grid
	var width:=land.cols
	var offset:=y*width
	var raw:=cells[offset+x]
	var m := raw&7
	if m==M.SAND and _braced.has(x):
		var hold: Vector2i = _braced[x]
		if units[hold.x].buried and y>=hold.y-SEAL_DEPTH:
			return false
	if m!=M.SAND and not (raw&LOOSE):
		return false
	if _spans.has(x) and not cells[offset+width+x]:
		return false


	var dest := x
	var dest_y := 0
	var roof := -1
	var steep := 0.0
	var best:=0.
	var first := 1 if _rng.randi()&1 else -1


	if (x==0 or cells[offset+x-1]) and (x+1==width or cells[offset+x+1]):
		return false
	var heights:=land._surface_cache
	var launch:=y
	var near:=false
	if not _bands_ready or _unit_bands[x>>5]:
		for t in units:
			if is_instance_valid(t) and t.track and absi(roundi(t.position.x)-x)<=t.track.half+RADIUS:
				near=true
				break
	for pass_index in 2:
		var side := first if not pass_index else -first
		for d in range(1,RADIUS+1):
			var col := x+d*side
			if col<0 or col>=width:
				break
			var level := heights[col]
			var ceil_y := -1
			var pending := _inbound[col]
			if level<=y:
				if cells[offset+col]:
					break
				var lane := corridor(col,y)
				level = lane.y
				ceil_y = lane.x
				pending = int(_under_roof.get(Vector2i(col,ceil_y),0))
			var diff := level-pending-y
			if diff<=0:
				break
			var from_y:=y
			if near:
				from_y=_pass_hull(x,col,y,level)
				if from_y<0:
					break
			if diff*REST_RUN<REST_RISE*d+REST_RUN:
				continue
			var s := float(diff)/d


			var score:=float(diff)+d*.4
			if score>best:
				best=score
				steep = s
				dest = col
				dest_y = level
				launch=from_y
				roof = ceil_y
	if dest==x:
		return false
	if _hot[x]<_frame:
		if _frame<_retry[x]:
			_sleeping[x]=true
			return false
		var relative := (atan(steep)-atan(REST))/(PI*.5-atan(REST))
		var p := 1.0-exp(-60.*(.12+.88*relative*relative)*TICK*START_PERIOD)
		if _rng.randf()>=p:
			_retry[x]=_frame+START_PERIOD
			_sleeping[x]=true
			return false
		slumps+=1
	_hot[x]=_frame+HOLD
	var side := signi(dest-x)


	var n:=1
	if not underground and roof<0 and dest_y-y>=7 and launch==y:
		n=_batch_width(x,y,dest,dest_y,raw)

	if _cap_end[x]>y: _cap_first[x]=maxi(_cap_first[x],y+n)
	for j in n:
		cells[(y+j)*width+x]=M.EMPTY
	land._recompute_column_surface(x)
	_changed = true
	migrated+=n
	slide_events+=1
	_wake(x)


	_drift(x,y,(dest-x)*n,m)
	_transition(x,y)
	if n>1:
		_transition(x,y+n-1)
	if n>1 or dest_y-y>2+absi(dest-x) or inside_hull(dest,dest_y-1,8):
		_send(dest,launch+n-1,n,M.SAND if m==M.SAND else M.SOIL|LOOSE,side,roof)
		if dest_y-launch>=12:
			_queue[-1].lateral=25.
	else:
		_drop(dest,dest_y-1,M.SAND if m==M.SAND else M.SOIL|LOOSE)
		_drift(dest,dest_y-1,side,m)
		_wake(dest)
	if not underground and land._surface_cache[x]>y+n:
		_edited[x]=0
		_structure = true


	return steep>=2. and (m==M.SAND or bool(raw&LOOSE))

func _sweep() -> void:


	var pressure:=maxi(packet_count(),last_packets)
	var cap:=clampi(EDGE_BUDGET-pressure*3/4-last_mass/32,108,EDGE_BUDGET)
	if pressure>800:
		cap=mini(cap,112)
	if last_links+last_broken+last_index>90:
		cap=mini(cap,80)
	var batch:=PackedInt32Array()
	var faces:=0
	for k:int in _awake:
		batch.append(k)
		faces+=_spans[k].size()/2 if _spans.has(k) else 1
		if faces>=cap:
			break
	_last_wake=NO_WAKE
	for x in batch:
		_awake.erase(x)
	_alternate=not _alternate
	if _alternate:
		batch.reverse()
	for x in batch:
		if _edited.has(x):
			_awake[x]=true
		else:
			_relax(x)
	work+=batch.size()
	last_work+=batch.size()
	swept+=1

func _finish() -> void:
	if not _changed:
		return
	for x:int in _shifted:
		var region:Vector2i = _shifted[x]
		land.flow.wake_world(x,region.x,region.y)
	_shifted.clear()
	if not _edited.is_empty():
		_structure = true
		paint_check=true
	land._changed()
	version+=1
	_changed = false

func _water() -> void:
	if _pending_water.is_empty():
		return


	if _water_version!=version or _water_flow!=land.flow.changes:
		_water_attempts=_pending_water.size()
		_water_version=version
		_water_flow=land.flow.changes
	for i in mini(WATER_BUDGET,_water_attempts):
		if _pending_water.is_empty():
			break
		if _water_at>=_pending_water.size():
			_water_at=0
		var q:=_pending_water[_water_at]
		_water_attempts-=1
		var col:=2*q.x+1
		var row:=q.y
		var cap:=q.z
		if not land.grid[(2*row+1)*land.cols+col]:
			row+=1
		elif cap<0:
			row=mini(row,land._surface_cache[col]/2)
		else:
			if cap>0 and not land.grid[(cap-1)*land.cols+col]:
				cap=corridor(col,cap-1).x
				q.z=cap
			while row*2-1>=cap and row>0 and land.grid[(2*row-1)*land.cols+col]:
				row-=1
		if row*2-1<cap or not land.flow.push_water(Vector2i(q.x,row),land.grid):
			_pending_water[_water_at]=q
			_water_at+=1
		else:
			_pending_water[_water_at]=_pending_water[-1]
			_pending_water.pop_back()

func water_reserve() -> int:
	return _pending_water.size()

func tick(dt:float) -> void:
	_dt+=dt
	last_work=0
	var steps := 0
	while _dt+1e-7>=TICK and steps<4:
		_dt-=TICK
		steps+=1
		_frame+=1
		last_index=0
		last_links=0
		last_broken=0
		last_peeled=0
		last_detached_mass=0
		_indexed_runs=0
		last_packets=0
		last_mass=0
		if _frame%START_PERIOD==0 and not _sleeping.is_empty():
			_awake.merge(_sleeping)
			_sleeping.clear()
		if _structure or _blocked or _braced or _queue or _aprons or _awake:
			_index_units()
		if not _blocked.is_empty():
			_unblock()
		if not _braced.is_empty():
			_check_bearings()
		if _structure:
			_structure_pass()
		if not _queue.is_empty():
			_advance_packets()
		if not _aprons.is_empty():
			_feed_aprons()
		if not _awake.is_empty():
			_sweep()
		_finish()
		_water()
		_bands_ready=false

func at_rest() -> bool:
	return not _structure and _edited.is_empty() and _sleeping.is_empty() and _awake.is_empty() and _queue.is_empty() and _aprons.is_empty()

func solid_mass() -> int:

	return land.grid.size()-land.grid.count(0)+in_flight+caught

func shade_horizon(horizon:PackedInt32Array) -> void:
	for x:int in _braced:
		var bearing:Vector2i = _braced[x]
		var top := land._surface_cache[x]

		if top>=bearing.y or (land.grid[top*land.cols+x]&7)!=M.SAND:
			continue


		if _spans.has(x) and not _edited.has(x):
			var runs:PackedInt32Array=_spans[x]
			if runs[1] < bearing.y:
				continue
			if runs[1]==bearing.y:
				horizon[x]=runs[2]
				continue
		var y := top
		var cells:=land.grid
		var w:=land.cols
		while y<bearing.y and (cells[y*w+x]&7)==M.SAND:
			y+=1
		if y==bearing.y:
			horizon[x]=interval_below(x,bearing.y)
