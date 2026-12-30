extends RefCounted


const LOOP:="NETSCAPE2.0"
var region:Rect2i
var _bytes:=PackedByteArray()
var _background:=-1
var _global_minimum:=2
var _first:=true
var repeats:=-1

func _init(src:PackedByteArray,clip:Rect2i,global_size:int)->void:
	region=clip
	_bytes=src.slice(0,13+global_size)
	_bytes[4]=57
	_bytes.encode_u16(6,clip.size.x)
	_bytes.encode_u16(8,clip.size.y)
	if _bytes[11]*3<global_size:
		_background=_bytes[11]
		_global_minimum=maxi(2,(_bytes[10]&7)+1)


static func encode(pixels:PackedByteArray,minimum:int)->PackedByteArray:
	var codes:Dictionary[int,int]={}
	var clear:=1<<minimum
	var next:=clear+2
	var width:=minimum+1
	var out:=PackedByteArray()
	out.resize(2*pixels.size()+16)
	var bit:=width
	out.encode_u32(0,clear)
	var prefix:=pixels[0]
	for i in range(1,pixels.size()):
		var k:=pixels[i]
		var pair:=(prefix<<8)|k
		var code:int=codes.get(pair,-1)
		if code>=0:
			prefix=code
			continue
		var at:=bit>>3
		out.encode_u32(at,out[at]|(prefix<<(bit&7)))
		bit+=width
		if width<12 and next==(1<<width): width+=1
		if next<4096:
			codes[pair]=next
			next+=1
		else:
			at=bit>>3
			out.encode_u32(at,out[at]|(clear<<(bit&7)))
			bit+=width
			codes.clear()
			next=clear+2
			width=minimum+1
		prefix=k
	var at:=bit>>3
	out.encode_u32(at,out[at]|(prefix<<(bit&7)))
	bit+=width
	if width<12 and next==(1<<width): width+=1
	at=bit>>3
	out.encode_u32(at,out[at]|((clear+1)<<(bit&7)))
	out.resize((bit+width+7)>>3)
	return out

func _word(v:int)->void:
	_bytes.append(v&255)
	_bytes.append(v>>8)

func _control(disposal:int,delay:int,alpha:int,rect:Rect2i)->void:
	_bytes.append_array(PackedByteArray([0x21,0xf9,4,(disposal<<2)|int(alpha>=0)]))
	_word(delay)
	_bytes.append_array(PackedByteArray([maxi(alpha,0),0,0x2c]))
	for v in [rect.position.x,rect.position.y,rect.size.x,rect.size.y]: _word(v)

func _write(minimum:int,indices:PackedByteArray)->void:
	_bytes.append(minimum)
	var blocks:=encode(indices,minimum)
	for at in range(0,blocks.size(),255):
		var size:=mini(255,blocks.size()-at)
		_bytes.append(size)
		_bytes.append_array(blocks.slice(at,at+size))
	_bytes.append(0)

func add(rect:Rect2i,flags:int,palette:PackedByteArray,minimum:int,indices:Image,delay:int,disposal:int,alpha:int)->void:

	if _first and repeats>=0:
		_bytes.append_array(PackedByteArray([0x21,0xff,11]))
		_bytes.append_array(LOOP.to_ascii_buffer())
		_bytes.append_array(PackedByteArray([3,1]))
		_word(repeats)
		_bytes.append(0)
	var inner:=region.intersection(rect)
	if not inner.has_area():


		var dot:=Rect2i(0,0,1,1)
		if _first and alpha<0 and _background>=0:
			_control(1,delay,-1,dot)
			_bytes.append(0)
			_write(_global_minimum,PackedByteArray([_background]))
		else:
			_control(1,delay,0,dot)
			_bytes.append_array(PackedByteArray([128,0,0,0,0,0,0]))
			_write(2,PackedByteArray([0]))
	else:
		_control(disposal,delay,alpha,Rect2i(inner.position-region.position,inner.size))


		_bytes.append((flags&0x87) if flags&128 else 0)
		if flags&128: _bytes.append_array(palette)
		var tile:=indices.get_region(Rect2i(inner.position-rect.position,inner.size))
		_write(minimum,tile.get_data())
	_first=false

func finish()->PackedByteArray:
	_bytes.append(0x3b)
	return _bytes
