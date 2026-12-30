class_name GroundFlow
extends RefCounted


const SCALE := 2
const BLOCK := 12
const AIR := 0
const SAND := 3
const WATER := 4
const FIRE := 5

const WATER8:=0x0404040404040404
const WATER4:=0x04040404
const SAND8:=0x0303030303030303
const SAND4:=0x03030303
const LIFE := 49
const FLAME_TICKS := 120
const FLUID_DT := 1.0/30.0
const MAX_TILES := 32
var _ignition := {}
var _has_matter := false


var display_top := 0


var _first_row:=0
var _end_row:=0
var trim_pending:=false
var uphill := 0
var downhill := 0
var ignited := 0
var doused := 0
var clock := 0
var w:int
var h:int
var stop:int
var stride:int
var tiles:int
var cells := PackedByteArray()
var heat := PackedByteArray()
var sand_top := PackedInt32Array()

var _bed_top:=PackedInt32Array()
var _active := {}
var _queue:Array = []
var _at := 0
var _bias := -1
var _rng := RandomNumberGenerator.new()
var _pending := {}
var dirty := false
var moved := 0
var quenched := 0
var visits := 0
var elapsed := 0.0
var _slice := 0
var texture:ImageTexture
var live := false
var changes := 0

func build(width:int,height:int,bedrock:int,seed_value:int,top:PackedInt32Array,water_level:int) -> void:
	_bed_top=top
	_ignition.clear()
	_has_matter = water_level>0
	display_top = water_level/SCALE*SCALE if water_level>0 else height
	uphill = 0
	downhill = 0
	ignited = 0
	doused = 0
	clock = 0
	w = width/SCALE
	h = height/SCALE
	stop = bedrock/SCALE
	_first_row=water_level/SCALE if water_level>0 else h
	_end_row=stop if water_level>0 else 0
	trim_pending=false
	stride = ceili(w/float(BLOCK))
	tiles = ceili(h/float(BLOCK))*stride
	_rng.seed = seed_value
	var field := Image.create(w,h,false,Image.FORMAT_R8)
	field.fill(Color.BLACK)
	if water_level>0:
		var blue := Color(WATER/255.0,0,0)
		for x in range(150,w-150):
			var depth := (top[x*2+1]-water_level)/2
			if depth>0:
				field.fill_rect(Rect2i(x,water_level/2,1,depth),blue)
	cells = field.get_data()
	heat.resize(w*h)
	heat.fill(0)
	sand_top.resize(w)
	sand_top.fill(h)
	texture = ImageTexture.create_from_image(field)
	_active.clear()
	_queue.clear()
	_pending.clear()
	_at = 0
	dirty = false
	elapsed = 0
	visits = 0


func draw_rows()->Vector2i:
	trim_pending=false
	if _first_row<_end_row:
		var n:=mini(BLOCK,_end_row-_first_row)
		var offset:=_first_row*w
		if cells.slice(offset,offset+n*w).count(AIR)==n*w:
			_first_row+=n
			trim_pending=true
		n=mini(BLOCK,_end_row-_first_row)
		offset=_end_row*w
		if n and cells.slice(offset-n*w,offset).count(AIR)==n*w:
			_end_row-=n
			trim_pending=true
	if _first_row>=_end_row:
		_first_row=h
		_end_row=0
		trim_pending=false
		return Vector2i(-1,-1)

	return Vector2i(_first_row-1,_end_row+1)*SCALE

func upload() -> void:
	if dirty:
		texture.update(Image.create_from_data(w,h,false,Image.FORMAT_R8,cells))
		dirty = false

func _wake(l:int,y0:int,r:int,y1:int) -> void:
	for by in range(maxi(0,y0-1)/BLOCK,mini(stop-1,y1+1)/BLOCK+1):
		for bx in range(maxi(0,l-1)/BLOCK,mini(w-1,r+1)/BLOCK+1):
			_active[by*stride+bx] = true

func _recover_sand(x:int) -> void:
	var old := sand_top[x]
	if old>=h:
		return
	for y in range(old,stop):
		if cells[y*w+x]==SAND:
			sand_top[x] = y
			return
	sand_top[x] = h

func add(center:Vector2,radii:Vector2,kind:int,soil:PackedByteArray,offsets:=PackedInt32Array()) -> int:
	if radii.x<=0 or radii.y<=0: return 0
	var c := center/2
	var rad := radii/2
	var left := maxi(0,floori(c.x-rad.x))
	var right := mini(w-1,ceili(c.x+rad.x))
	var count := 0
	var low:=floori(c.y-rad.y)
	var high:=ceili(c.y+rad.y)
	var data:=cells
	var width:=w
	var pitch:=width*4
	var batch:=kind==SAND and _bed_top.size()==2*width
	for x in range(left,right+1):
		var nx := (x+.5-c.x)/rad.x
		if absf(nx)>1:
			continue
		var dy := sqrt(1.0-nx*nx)*rad.y
		var cy:=c.y
		if 2*x+1<offsets.size():
			cy+=offsets[2*x+1]*.5
			low=mini(low,floori(cy-dy))
			high=maxi(high,ceili(cy+dy))
		var first:=maxi(1,ceili(cy-dy-.5))
		var end:=mini(stop,floori(cy+dy-.5)+1)
		if first>=end: continue
		if batch:


			var clear:=mini(end,mini(sand_top[x],_bed_top[2*x+1]>>1))
			if clear>first:
				for j in range(first*width+x,clear*width+x,width):
					data[j]=SAND
				sand_top[x]=first
				count+=clear-first
				first=clear
		var index:=first*pitch+width*2+x*2+1
		for y in range(first,end):
			var s:=index
			index+=pitch
			if soil[s]!=AIR:
				continue
			var i:=y*width+x
			if data[i]==AIR or (kind==WATER and data[i]==FIRE) or (kind==SAND and data[i]!=SAND):
				data[i] = kind
				count+=1
				if kind==FIRE:
					heat[i] = FLAME_TICKS if live else LIFE
				if kind==SAND:
					sand_top[x] = mini(sand_top[x],y)
	if count:
		_has_matter = true
		_first_row=mini(_first_row,maxi(1,low))
		_end_row=maxi(_end_row,mini(stop,high+1))
		display_top = mini(display_top,maxi(0,low-1)*SCALE)
		_wake(left,low,right,high)
		dirty = true
	return count

func clear_disc(center:Vector2,radius:float,only:=0) -> int:
	var c := center/2
	var r := radius/2
	var left := maxi(0,floori(c.x-r))
	var right := mini(w-1,ceili(c.x+r))
	if not _has_matter or center.y+radius<display_top:

		if not live or _has_matter: _wake(left,floori(c.y-r)-1,right,ceili(c.y+r))
		return 0
	var removed := 0
	for x in range(left,right+1):
		var sq := r*r-(x+.5-c.x)*(x+.5-c.x)
		if sq<0:
			continue
		var dy := sqrt(sq)
		var sand := false
		for y in range(maxi(0,ceili(c.y-dy-.5)),mini(stop,floori(c.y+dy-.5)+1)):
			var i := y*w+x
			if cells[i] and (only==AIR or cells[i]==only):
				sand = sand or cells[i]==SAND
				cells[i] = AIR
				removed+=1
		if sand:
			_recover_sand(x)
	if removed:
		dirty = true
	if not live or _has_matter:
		_wake(left,floori(c.y-r)-1,right,ceili(c.y+r))
	return removed

func cover(soil:PackedByteArray, bounds:Rect2i) -> void:

	var rect := bounds.intersection(Rect2i(0,0,w*2,h*2))
	for x in range(rect.position.x/2,(rect.end.x+1)/2):
		var cleared := false
		for y in range(rect.position.y/2,(rect.end.y+1)/2):
			var i := y*w+x
			if cells[i] and soil[(y*2+1)*w*2+x*2+1]:
				cleared = cleared or cells[i]==SAND
				cells[i] = AIR
				dirty = true
		if cleared:
			_recover_sand(x)
	_wake(rect.position.x/2,rect.position.y/2,rect.end.x/2,rect.end.y/2)

func _begin() -> void:
	moved = 0
	quenched = 0
	visits = 0
	_queue = _active.keys()
	_active.clear()
	_queue.sort()
	_queue.reverse()
	_bias = 1 if _rng.randi()&1 else -1
	_at = 0
	_slice = maxi(1,ceili(_queue.size()/5.0))

func step(soil:PackedByteArray) -> void:
	if _at>=_queue.size():
		_begin()
	_process_blocks(soil,_queue.size()-_at)

func tick(dt:float,soil:PackedByteArray) -> void:
	if live:
		if not _has_matter:
			return
		elapsed = minf(.1,elapsed+dt)
		if _at>=_queue.size():
			if _active.is_empty():
				elapsed = 0
				return
			if elapsed<FLUID_DT-.000001:
				return
			elapsed-=FLUID_DT
			_begin()
		_process_blocks(soil,MAX_TILES)
		return
	elapsed+=dt
	if _at>=_queue.size():
		if elapsed<.08333 or _active.is_empty():
			return
		elapsed = 0
		_begin()
	_process_blocks(soil,mini(14,_slice))

func _process_blocks(soil:PackedByteArray,limit:int) -> void:
	var end := mini(_at+limit,_queue.size())
	var before := moved+quenched
	for index in range(_at,end):
		if live:
			_live_block(_queue[index],soil)
		else:
			_update_block(_queue[index],soil)
	_at = end
	if live and _at==_queue.size():
		_flush_flames(soil)
		clock+=1
	for x in _pending:
		_recover_sand(x)
	_pending.clear()
	if moved+quenched>before:
		dirty = true
		changes+=1


func _sealed(i:int,x0:int,x1:int,eight:int,four:int)->bool:
	var below:=i+w
	if cells.decode_u64(below)!=eight or cells.decode_u32(below+8)!=four: return false
	if x0>0 and (cells[i-1]!=cells[i] or cells[below-1]!=cells[i]): return false
	if x1<w and (cells[i+12]!=cells[i] or cells[below+12]!=cells[i]): return false
	return true


func _clear_below(i:int,first:int,soil:PackedByteArray)->bool:
	if cells.decode_u64(i+w) or cells.decode_u32(i+w+8): return false
	for at in range(first,first+24,2):
		if soil[at]: return false
	return true

func _move_lane(i:int,to:int,eight:int,four:int)->void:
	cells.encode_u64(to,eight)
	cells.encode_u32(to+8,four)
	cells.encode_u64(i,0)
	cells.encode_u32(i+8,0)
	moved+=12

func _update_block(block:int,soil:PackedByteArray) -> void:
	var x0 := (block%stride)*BLOCK
	var y0 := (block/stride)*BLOCK
	var x1 := mini(x0+BLOCK,w)
	var changed := false
	var fire_alive := false
	var above := false
	var left := false
	var right := false
	var below := false
	var ww := w*2
	for y in range(mini(y0+BLOCK,stop)-1,maxi(0,y0-1),-1):
		var row := y*w
		if x1-x0==12:
			var i0:=row+x0
			var a:=cells.decode_u64(i0)
			var b:=cells.decode_u32(i0+8)
			if not a and not b: continue
			if (a==WATER8 and b==WATER4) or (a==SAND8 and b==SAND4):
				if _sealed(i0,x0,x1,a,b):
					visits+=12
					continue
				if _clear_below(i0,(y*2+3)*ww+1+2*x0,soil):
					visits+=12
					_move_lane(i0,i0+w,a,b)
					if a==SAND8:
						for col in range(x0,x1):
							_pending[col]=true
							sand_top[col]=mini(sand_top[col],y+1)
					changed=true
					above=above or y<=y0+1
					left=true
					right=true
					below=below or y>=y0+BLOCK-2
					continue
		var i_soil := (y*2+1)*ww+1
		var under := i_soil+ww*2


		for k in range(x1-x0):
			var x := x1-k-1 if _bias>0 else x0+k
			var i := row+x
			var m := cells[i]
			if m==AIR:
				continue
			visits+=1
			var j := i+w
			var sx := x*2
			if m==FIRE:
				if cells[j]==WATER or cells[i-w]==WATER or (x>0 and cells[i-1]==WATER) or (x+1<w and cells[i+1]==WATER) or heat[i]<=1:
					cells[i] = AIR
					quenched+=1
					changed = true
					continue
				heat[i]-=1
				fire_alive = true
			var nx := x
			if (cells[j]!=AIR and not (m==SAND and cells[j]==WATER)) or soil[under+sx]:
				if m==FIRE:
					continue
				var side := _bias if (x+y)%2==0 else -_bias
				if x+side>=0 and x+side<w and cells[j+side]==AIR and not soil[under+sx+side*2]:
					j+=side
					nx+=side
				elif x-side>=0 and x-side<w and cells[j-side]==AIR and not soil[under+sx-side*2]:
					j-=side
					nx-=side
				elif m==WATER and (cells[i-w]==WATER or cells[i-w]==SAND) and x+_bias>=0 and x+_bias<w and not cells[i+_bias] and not soil[i_soil+sx+2*_bias]:
					j = i+_bias
					nx+=_bias
				else:
					continue
			cells[i] = cells[j] if m==SAND else AIR
			cells[j] = m
			if m==SAND:
				_pending[x] = true
				sand_top[nx] = mini(sand_top[nx],y+1)
			elif m==FIRE:
				heat[j]=heat[i]
			changed = true
			moved+=1
			above = above or y<=y0+1
			left = left or x<=x0+1
			right = right or x>=x1-2
			below = below or y>=y0+BLOCK-2
	if changed or fire_alive:
		_active[block] = true
	if changed:
		_end_row=maxi(_end_row,mini(stop,y0+BLOCK+1))
		var l := x0-1 if left else x0+2
		var r := x1+1 if right else x1-3
		_wake(l,y0-1 if above else y0+2,r,y0+BLOCK if below else y0+BLOCK-3)


func wake_world(x:int,top:int,bottom:int) -> void:
	if _has_matter:
		_wake(x/2,top/2,x/2,bottom/2)

func push_water(q:Vector2i,soil:PackedByteArray) -> bool:


	var xx := q.x
	for step in range(1,stop):
		var y := q.y-step
		if y<=0:
			break
		var at := (y*2+1)*w*2+xx*2+1
		if soil[at]:
			var diverted := false
			for d:int in [_bias,-_bias]:
				if xx+d>0 and xx+d<w and not soil[at+2*d] and not soil[at+4*w+2*d]:
					xx+=d
					diverted = true
					break
			if not diverted:
				return false
		var idx := y*w+xx
		if cells[idx]!=WATER:
			if cells[idx]==FIRE:
				doused+=1
			cells[idx]=WATER
			_first_row=mini(_first_row,y)
			_end_row=maxi(_end_row,y+1)
			display_top = mini(display_top,y*SCALE)
			dirty=true
			changes+=1
			_wake(xx,y,xx,y)
			return true
	return false

func _beside_water(i:int,x:int) -> bool:
	return cells[i+w]==WATER or cells[i-w]==WATER or (x>0 and cells[i-1]==WATER) or (x+1<w and cells[i+1]==WATER)

func _light(x:int,y:int,life:int,soil:PackedByteArray) -> void:


	if x<0 or x>=w or life<8:
		return
	for dy in range(-2,3):
		var row := y+dy
		if row<1 or row>=stop:
			continue
		var at := (row*2+1)*2*w+2*x+1
		if soil[at] or not soil[at+w*4] or (soil[at+w*4]&7) in [2,7]:
			continue
		var i := row*w+x
		if cells[i] or _ignition.has(i) or _beside_water(i,x):
			return
		var chance := .63 if dy<0 else (.25 if dy==0 else .075)
		if _rng.randf()<chance:
			_ignition[i] = Vector2i(life-2,dy)
		return

func _flush_flames(soil:PackedByteArray) -> void:
	for i:int in _ignition:
		var x := i%w
		var y := i/w
		if cells[i] or _beside_water(i,x):
			continue
		var data:Vector2i = _ignition[i]
		var h := 4+_rng.randi_range(0,4)
		for k in range(mini(y,h)):
			var idx := i-k*w
			if cells[idx] or soil[((y-k)*2+1)*2*w+2*x+1] or _beside_water(idx,x):
				break
			cells[idx] = FIRE
			heat[idx] = maxi(1,data.x-k*2)
		_first_row=mini(_first_row,maxi(1,y-h))
		_end_row=maxi(_end_row,y+1)
		display_top = mini(display_top,maxi(0,y-h)*SCALE)
		_wake(x,y-h,x,y)
		ignited+=1
		uphill+=int(data.y<0)
		downhill+=int(data.y>0)
		moved+=1
	_ignition.clear()


func _falls_three(i:int,first:int,soil:PackedByteArray)->bool:
	var target:=i+w
	for k in 3:
		if cells.decode_u64(target) or cells.decode_u32(target+8): return false
		target+=w
	var dy:=w*4
	for at in range(first,first+24,2):
		if soil[at] or soil[at+dy] or soil[at+dy+dy]: return false
	return true

func _live_block(block:int,soil:PackedByteArray) -> void:
	var x0 := (block%stride)*BLOCK
	var y0 := (block/stride)*BLOCK
	var x1 := mini(x0+BLOCK,w)
	var any_fire := false
	var changed := false
	var min_x := x1
	var max_x := x0
	var min_y := y0+BLOCK
	var max_y := y0
	var stride_y := 4*w
	for y in range(mini(y0+BLOCK,stop)-1,maxi(1,y0)-1,-1):
		var row := y*w


		if x1-x0==12:
			var i0:=row+x0
			var a:=cells.decode_u64(i0)
			var b:=cells.decode_u32(i0+8)
			if not a and not b: continue
			if a==WATER8 and b==WATER4:
				var same:=_sealed(i0,x0,x1,a,b)
				if same or (y+3<stop and _falls_three(i0,(y*2+3)*w*2+1+x0*2,soil)):
					if not same:
						_move_lane(i0,i0+3*w,a,b)
						changed=true


					min_x=x0
					max_x=x1-1
					min_y=mini(min_y,y)
					max_y=maxi(max_y,y)
					visits+=12
					continue
		var start := (y*2+1)*w*2+1
		for k in x1-x0:
			var x := x1-1-k if _bias>0 else x0+k
			var i := row+x
			var m := cells[i]
			if not m:
				continue
			visits+=1
			min_x=mini(min_x,x)
			max_x=maxi(max_x,x)
			min_y=mini(min_y,y)
			max_y=maxi(max_y,y)
			var here := start+x*2
			var under := here+stride_y
			var next := i+w
			if m==FIRE:
				var wet := _beside_water(i,x)
				if wet or heat[i]<=1:
					quenched+=1
					doused+=int(wet)
					cells[i]=AIR
					changed=true
					continue
				heat[i]-=1
				any_fire=true


				if soil[under]:
					_light(x-1,y,heat[i],soil)
					_light(x+1,y,heat[i],soil)
					continue
				if cells[next]:
					continue
				heat[next]=heat[i]
			else:
				if not soil[under] and cells[next]!=WATER:


					for step in range(2,4):
						if y+step>=stop or soil[here+step*stride_y] or cells[next] or cells[next+w]==WATER:
							break
						next+=w
				else:

					if x>0 and x+1<w and cells[next-1]==WATER and cells[next+1]==WATER and (cells[i-w]!=WATER or (cells[i-1]==WATER and cells[i+1]==WATER)):
						continue
					next=-1
					var side := _bias if (x+y)%2==0 else -_bias
					for attempt in 2:
						var d:=side if not attempt else -side
						if x+d<0 or x+d>=w or soil[here+2*d] or soil[under+2*d]:
							continue
						if cells[i+w+d]!=WATER:
							next=i+w+d
							break
					if next<0 and cells[i-w]==WATER:
						for attempt in 2:
							var d:=_bias if not attempt else -_bias
							if x+d>=0 and x+d<w and not soil[here+2*d] and cells[i+d]!=WATER:
								next=i+d
								break
					if next<0:
						continue
				if cells[next]==FIRE:
					doused+=1
					quenched+=1
			cells[next]=m
			cells[i]=AIR
			moved+=1
			changed=true
	if any_fire:
		_active[block]=true
	if changed:
		_end_row=maxi(_end_row,mini(stop,max_y+4))
		_wake(min_x-1,min_y,max_x+1,max_y+3)
