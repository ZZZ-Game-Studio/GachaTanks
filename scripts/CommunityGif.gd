extends RefCounted


const CropWriter=preload("res://scripts/CommunityGifCrop.gd")
const MAX_SIDE:=512
const MAX_FRAMES:=48
const PIXELS:=1048576
const LIMIT_HINT:="GIF 至多 512 边长、48 帧、总计 1048576 像素，可试 128 × 128"
const BAD:="GIF 不完整或编码不受支持，请重新导出"
var _data:PackedByteArray
var _pos:=0

func _palette(flags:int)->PackedByteArray:
	if not flags&128: return PackedByteArray()
	var size:=3*(2<<(flags&7))
	_pos+=size
	if _pos>_data.size(): return PackedByteArray()
	return _data.slice(_pos-size,_pos)


func _blocks(collect:bool)->PackedByteArray:
	var result:=PackedByteArray()
	while _pos<_data.size():
		var n:=_data[_pos]
		_pos+=1
		if n==0: return result
		if _pos+n>_data.size(): break
		if collect: result.append_array(_data.slice(_pos,_pos+n))
		_pos+=n
	_pos=_data.size()+1
	return PackedByteArray()


static func _lzw(bits:PackedByteArray,minimum:int,colors:PackedByteArray,alpha:int,pixels:int,indexed:=false)->PackedByteArray:
	var bad:=PackedByteArray()
	if minimum<2 or minimum>8 or colors.is_empty(): return bad
	var clear:=1<<minimum
	var stop:=clear+1
	var avail:=stop+1
	var width:=minimum+1
	var previous:=-1
	var stride:=1 if indexed else 4
	var table:Array[PackedByteArray]=[]
	table.resize(4096)
	for i in mini(clear,colors.size()/3):
		table[i]=PackedByteArray([i]) if indexed else PackedByteArray([colors[3*i],colors[3*i+1],colors[3*i+2],0 if i==alpha else 255])
	var result:=PackedByteArray()
	var bit:=0
	var end:=bits.size()*8
	bits.resize(bits.size()+4)
	var full:=stride*pixels

	var fuel:=2*pixels+32
	while bit+width<=end and fuel>0:
		fuel-=1
		var code:=(bits.decode_u32(bit>>3)>>(bit&7))&((1<<width)-1)
		bit+=width
		if code==clear:
			avail=stop+1
			width=minimum+1
			previous=-1
			continue
		if code==stop: return result if result.size()==full else bad
		if code>avail or (code==avail and previous<0): return bad
		var element:PackedByteArray
		if code==avail:
			element=table[previous].duplicate()
			element.append_array(element.slice(0,stride))
		else:
			element=table[code]
		if element.is_empty() or result.size()+element.size()>full: return bad
		result.append_array(element)
		if previous>=0 and avail<4096:
			var word:=table[previous].duplicate()
			word.append_array(element.slice(0,stride))
			table[avail]=word
			avail+=1
			if width<12 and avail==(1<<width): width+=1
		previous=code
	return bad

static func _deinterlace(rgba:PackedByteArray,w:int,h:int,fmt:=Image.FORMAT_RGBA8)->Image:
	var ordered:=Image.create_empty(w,h,false,fmt)
	var src:=Image.create_from_data(w,h,false,fmt,rgba)
	var n:=0
	for pass_info in [Vector2i(0,8),Vector2i(4,8),Vector2i(2,4),Vector2i(1,2)]:
		for y in range(pass_info.x,h,pass_info.y):
			ordered.blit_rect(src,Rect2i(0,n,w,1),Vector2i(0,y))
			n+=1
	return ordered

func read(bytes:PackedByteArray,clip:=Rect2i())->Dictionary:
	var bad:={"error":BAD}
	if bytes.size()<14 or bytes.slice(0,6).get_string_from_ascii() not in ["GIF89a","GIF87a"]: return bad
	_data=bytes
	_pos=13
	var w:=bytes.decode_u16(6)
	var h:=bytes.decode_u16(8)
	if w<=0 or h<=0 or maxi(w,h)>MAX_SIDE: return {"error":LIMIT_HINT}
	var global:=_palette(bytes[10])
	var writer:CropWriter
	if clip!=Rect2i():
		if not clip.has_area() or not Rect2i(0,0,w,h).encloses(clip): return bad
		writer=CropWriter.new(bytes,clip,global.size())
	var n:=0
	var bg:=int(bytes[11])*3
	var paper:=Color.TRANSPARENT
	if bg+2<global.size(): paper=Color8(global[bg],global[bg+1],global[bg+2])
	var canvas:=Image.create_empty(w,h,false,Image.FORMAT_RGBA8)
	var frames:Array[Image]=[]
	var delays:=PackedFloat32Array()
	var disposal:=0
	var delay:=0
	var alpha:=-1
	while _pos<bytes.size():
		var block:=bytes[_pos]
		_pos+=1
		if block==0x3b:
			if not n: return bad
			if writer: return {"bytes":writer.finish(),"count":n}
			return {"format":"GIF","width":w,"height":h,"frames":frames,"delays":delays}
		if block==0x21 and _pos<bytes.size():
			var ext:=bytes[_pos]
			_pos+=1
			if ext==0xf9:
				if _pos+6>bytes.size() or bytes[_pos]!=4 or bytes[_pos+5]!=0: return bad
				var options:=bytes[_pos+1]
				disposal=(options>>2)&7
				if disposal>3: return bad
				delay=bytes.decode_u16(_pos+2)
				alpha=bytes[_pos+4] if options&1 else -1
				_pos+=6
			elif ext==1: return {"error":"GIF 包含纯文本层，请导出为图像帧"}
			elif writer and ext==0xff and n==0:
				var extension:=_blocks(true)
				if extension.size()==14 and extension[11]==1 and extension.slice(0,11)==CropWriter.LOOP.to_ascii_buffer():
					writer.repeats=extension.decode_u16(12)
			else: _blocks(false)
			continue
		if block!=0x2c or _pos+9>bytes.size(): return bad
		n+=1
		if n>MAX_FRAMES or w*h*n>PIXELS: return {"error":LIMIT_HINT}
		var rect:=Rect2i(bytes.decode_u16(_pos),bytes.decode_u16(_pos+2),bytes.decode_u16(_pos+4),bytes.decode_u16(_pos+6))
		if not rect.has_area() or rect.end.x>w or rect.end.y>h: return bad
		var flags:=bytes[_pos+8]
		_pos+=9
		var palette:=_palette(flags) if flags&128 else global
		if palette.is_empty() or _pos>=bytes.size(): return bad
		var minimum:=bytes[_pos]
		_pos+=1
		var rgba:=_lzw(_blocks(true),minimum,palette,alpha,rect.get_area(),writer!=null)
		if rgba.is_empty(): return bad
		var rw:=rect.size.x
		var rh:=rect.size.y
		var fmt:=Image.FORMAT_L8 if writer else Image.FORMAT_RGBA8
		var tile:=_deinterlace(rgba,rw,rh,fmt) if flags&64 else Image.create_from_data(rw,rh,false,fmt,rgba)
		if writer:
			writer.add(rect,flags,palette,minimum,tile,delay,disposal,alpha)
			disposal=0
			delay=0
			alpha=-1
			continue
		var background:=Color.TRANSPARENT if alpha>=0 else paper
		if not frames: canvas.fill(background)
		var before:=canvas
		canvas=canvas.duplicate()
		canvas.blend_rect(tile,Rect2i(0,0,rw,rh),rect.position)
		frames.append(canvas)

		delays.append(0.10 if delay<=1 else maxf(0.04,delay*0.01))
		if disposal==2:
			canvas=canvas.duplicate()
			canvas.fill_rect(rect,background)
		elif disposal==3:
			canvas=before
		disposal=0
		delay=0
		alpha=-1
	return bad
