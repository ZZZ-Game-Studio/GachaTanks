extends RefCounted


const Gif=preload("res://scripts/CommunityGif.gd")
const MAX_BYTES:=1048576
const MAX_SIDE:=1024


const LOCAL_BYTES:=8*1024*1024
const LOCAL_SIDE:=4096
const LOCAL_PIXELS:=8388608
const LOCAL_HINT:="静态原图最多 8 MB、长边 4096、总计 8388608 像素。GIF 限 1 MB"
const MAX_PIXELS:=16777216
const CACHE_PIXELS:=4194304
const UNSUPPORTED:="可选 PNG、JPG、静态 WebP 或 GIF，每张不超过 1 MB"
const TOO_BIG:="静态图长边最多 1024，GIF 长边最多 512"
const MOTION:="动态图片请用 GIF，暂不支持动态 WebP 或 APNG"
var error:=""
var _cache:Dictionary={}
var _sizes:Dictionary={}
var _used:=0

static func _be(b:PackedByteArray,p:int)->int:
	return (int(b[p])<<8)+b[p+1]

static func _dim(b:PackedByteArray,p:int)->Vector2i:
	return Vector2i((_be(b,p)<<16)+_be(b,p+2),(_be(b,p+4)<<16)+_be(b,p+6))

static func _jpeg(b:PackedByteArray)->Vector2i:
	var p:=2
	while p+4<=b.size() and b[p]==255:
		while p<b.size() and b[p]==255: p+=1
		if p+3>b.size(): break
		var marker:=b[p]
		p+=1
		if marker in [0xda,0xd9]: break
		var n:=_be(b,p)
		if n<2 or p+n>b.size(): break
		if marker in [0xc0,0xc1,0xc2] and n>=8:
			return Vector2i(_be(b,p+5),_be(b,p+3))
		p+=n
	return Vector2i.ZERO

static func _webp(b:PackedByteArray)->Vector2i:
	var p:=12
	var canvas:=Vector2i.ZERO
	if b.decode_u32(4)+8!=b.size(): return Vector2i.ZERO
	while p+8<=b.size():
		var tag:=b.decode_u32(p)
		var n:=b.decode_u32(p+4)
		p+=8
		if p+n>b.size(): break
		var size:=Vector2i.ZERO
		if tag==0x58385056 and n==10:
			if b[p]&2: return -Vector2i.ONE
			canvas=Vector2i(b.decode_u16(p+4)+1+(b[p+6]<<16),b.decode_u16(p+7)+1+(b[p+9]<<16))
			if maxi(canvas.x,canvas.y)>LOCAL_SIDE: return canvas
		elif tag==0x4c385056 and n>=5 and b[p]==47:
			var bits:=b.decode_u32(p+1)
			size=Vector2i(1+(bits&16383),1+((bits>>14)&16383))
		elif tag==0x20385056 and n>=10:
			size=Vector2i(b.decode_u16(p+6)&16383,b.decode_u16(p+8)&16383)
		elif tag in [0x4d494e41,0x464d4e41]: return -Vector2i.ONE
		if size!=Vector2i.ZERO:
			if canvas!=Vector2i.ZERO and canvas!=size: return Vector2i.ZERO
			return size
		p+=n+(n&1)
	return Vector2i.ZERO

static func _inspect(b:PackedByteArray)->Dictionary:
	if b.size()<14: return {"error":UNSUPPORTED}
	if b.slice(0,3)==PackedByteArray([71,73,70]): return {"format":"GIF"}
	var size:=Vector2i.ZERO
	var type:=""
	if b.size()>=45 and b.slice(0,16).hex_encode()=="89504e470d0a1a0a0000000d49484452":
		type="PNG"
		size=_dim(b,16)
		var p:=33
		while p+12<=b.size():
			var tag:=b.decode_u32(p+4)
			if tag==0x4c546361: return {"error":MOTION}
			if tag==0x54414449: break
			p+=12+(_be(b,p)<<16)+_be(b,p+2)
	elif b[0]==255 and b[1]==216:
		type="JPG"
		size=_jpeg(b)
	elif b.decode_u32(0)==0x46464952 and b.decode_u32(8)==0x50424557:
		type="WebP"
		size=_webp(b)
	else: return {"error":UNSUPPORTED}
	if size==-Vector2i.ONE: return {"error":MOTION}
	if size.x<=0 or size.y<=0: return {"error":TOO_BIG}
	return {"format":type,"size":size}

static func decode(b:PackedByteArray)->Dictionary:
	if b.size()>MAX_BYTES: return {"error":UNSUPPORTED}
	var header:=_inspect(b)
	if header.has("error"): return header
	if header.format=="GIF": return Gif.new().read(b)
	if maxi(header.size.x,header.size.y)>MAX_SIDE: return {"error":TOO_BIG}
	return _read_still(b,header.format,header.size)

static func _read_still(b:PackedByteArray,type:String,size:Vector2i)->Dictionary:
	var img:=Image.new()
	var err:=FAILED
	match type:
		"PNG": err=img.load_png_from_buffer(b)
		"JPG": err=img.load_jpg_from_buffer(b)
		"WebP": err=img.load_webp_from_buffer(b)
	if err!=OK or img.get_size()!=size: return {"error":"图片数据不完整，请重新导出"}
	if img.get_format()!=Image.FORMAT_RGBA8: img.convert(Image.FORMAT_RGBA8)
	return {"format":type,"width":size.x,"height":size.y,"frames":[img],"delays":[]}


static func pack_still(image:Image)->Dictionary:
	var extent:=maxi(image.get_width(),image.get_height())
	var target:=mini(extent,MAX_SIDE)
	for attempt in 3:
		var copy:=image
		if target<extent:
			copy=image.duplicate()
			var factor:=float(target)/extent
			copy.resize(maxi(1,roundi(image.get_width()*factor)),maxi(1,roundi(image.get_height()*factor)),Image.INTERPOLATE_CUBIC)
		var png:=copy.save_png_to_buffer()
		if png.is_empty(): break
		if png.size()<=MAX_BYTES: return {"bytes":png}
		target=496 if attempt else maxi(496,floori(target*sqrt(float(MAX_BYTES)/png.size())*.93))
	return {"error":"无法生成图片副本，请先缩小原图"}

static func prepare_local(b:PackedByteArray)->Dictionary:
	if b.size()>LOCAL_BYTES: return {"error":LOCAL_HINT}
	var header:=_inspect(b)
	if header.has("error"): return header
	if header.format=="GIF":
		if b.size()>MAX_BYTES: return {"error":"GIF 最多 1 MB，可尝试减小画面或减少帧数"}
		return {"bytes":b}
	var size:Vector2i=header.size
	var extent:=maxi(size.x,size.y)
	if extent>LOCAL_SIDE or size.x*size.y>LOCAL_PIXELS: return {"error":LOCAL_HINT}
	if extent<=MAX_SIDE and b.size()<=MAX_BYTES: return {"bytes":b}
	var source:=_read_still(b,header.format,size)
	if source.has("error"): return source
	var result:=pack_still(source.frames[0])
	result.note="原图 %d × %d    /    预览与分享使用压缩副本，设备原图未改动。"%[size.x,size.y]
	return result

static func aspect_ratio(kind:String,key:String)->float:
	if key=="body" and kind in ["pilot","enemy"]: return 52./29.
	if key=="portrait" and kind=="pool": return 4./5.
	if key=="backdrop" and kind=="stage": return 1290./587.
	return 1.

static func _fit_size(src:Vector2i,ratio:float,crop:bool)->Vector2i:
	var target:=src
	if (src.x>src.y*ratio)==crop:
		target.x=maxi(1,roundi(src.y*ratio))
	else:
		target.y=maxi(1,roundi(src.x/ratio))
	return target


static func crop_rect(src:Vector2i,ratio:float,focus:=Vector2(.5,.5),zoom:=1.)->Rect2i:
	var bounds:=_fit_size(src,ratio,true)
	var cut:=Vector2i((Vector2(bounds)/clampf(zoom,1.,4.)).round()).maxi(1)
	var offset:=Vector2i((focus*Vector2(src)-Vector2(cut)*.5).floor())
	return Rect2i(offset.clamp(Vector2i.ZERO,src-cut),cut)

static func crop_gif(value:String,ratio:float,focus:=Vector2(.5,.5),zoom:=1.)->Dictionary:
	var src:=Marshalls.base64_to_raw(value)
	if src.size()<14 or src.size()>MAX_BYTES: return {"error":UNSUPPORTED}
	if not is_finite(ratio) or ratio<.25 or ratio>4. or not focus.is_finite() or not is_finite(zoom):
		return {"error":"图片比例超出可调整范围"}
	var size:=Vector2i(src.decode_u16(6),src.decode_u16(8))
	if mini(size.x,size.y)<1 or maxi(size.x,size.y)>Gif.MAX_SIDE: return {"error":Gif.LIMIT_HINT}
	var clipped:=Gif.new().read(src,crop_rect(size,ratio,focus,zoom))
	if clipped.has("error"): return clipped
	if clipped.bytes.size()>MAX_BYTES: return {"error":"裁切后的 GIF 仍超过 1 MB，请缩小取景框。"}
	return clipped

static func fit_still(value:String,ratio:float,crop:bool,frame:=0,focus:=Vector2(.5,.5),zoom:=1.)->Dictionary:
	var data:=decode(Marshalls.base64_to_raw(value))
	if data.has("error"): return data
	if not is_finite(ratio) or ratio<=0 or frame<0 or frame>=data.frames.size():
		return {"error":"无法读取这一帧"}
	var img:Image=data.frames[frame]
	var src:=img.get_size()
	if not crop and is_equal_approx(ratio,float(src.x)/src.y): return pack_still(img)
	if ratio<.25 or ratio>4.: return {"error":"图片比例超出可调整范围"}
	if crop:
		return pack_still(img.get_region(crop_rect(src,ratio,focus,zoom)))
	var target:=_fit_size(src,ratio,false)
	if target==src: return pack_still(img)
	var canvas:=Image.create_empty(target.x,target.y,false,Image.FORMAT_RGBA8)
	canvas.fill(Color(0,0,0,0))
	canvas.blit_rect(img,Rect2i(Vector2i.ZERO,src),(target-src)/2)
	return pack_still(canvas)

static func _texture(data:Dictionary)->Texture2D:
	var frames:Array=data.frames
	if frames.size()==1:
		frames[0].generate_mipmaps()
		return ImageTexture.create_from_image(frames[0])
	var animation:=AnimatedTexture.new()
	animation.frames=frames.size()
	for i in frames.size():
		frames[i].generate_mipmaps()
		animation.set_frame_texture(i,ImageTexture.create_from_image(frames[i]))
		animation.set_frame_duration(i,data.delays[i])
	return animation


func describe(value:String)->Dictionary:
	if value=="": return {}
	if _cache.has(value): return _cache[value]
	if value.length()>1398104 or value.length()%4!=0: return {"error":UNSUPPORTED}
	var check:=RegEx.create_from_string("\\A[A-Za-z0-9+/]+={0,2}\\z")
	if not check.search(value): return {"error":UNSUPPORTED}
	var raw:=Marshalls.base64_to_raw(value)
	var data:=decode(raw)
	if data.has("error"): return data
	var frames:int=data.frames.size()
	var pixels:int=data.width*data.height*frames
	while _used+pixels>CACHE_PIXELS or _cache.size()>=24:
		var old:String=_cache.keys()[0]
		_used-=_cache[old].pixels
		_cache.erase(old)
	var seconds:=0.
	for delay in data.delays: seconds+=delay
	var item:={"seconds":seconds,"format":data.format,"width":data.width,"height":data.height,"count":frames,"bytes":raw.size(),"pixels":pixels,"texture":_texture(data)}
	item.transparent=false
	for img:Image in data.frames:
		if img.detect_alpha()!=Image.ALPHA_NONE:
			item.transparent=true
			break
	_cache[value]=item
	_used+=pixels
	if _sizes.size()>=512: _sizes.clear()
	_sizes[value]=pixels
	return item


func thumbnail(value:String,cached_only:=false)->Texture2D:
	if value.is_empty(): return null
	var item:Dictionary=_cache.get(value,{}) if cached_only else describe(value)
	var tex:Texture2D=item.get("texture")
	if tex is AnimatedTexture: return tex.get_frame_texture(0)
	return tex

func pixels(value:String)->int:
	if _sizes.has(value): return _sizes[value]
	var item:=describe(value)
	error=item.get("error","")
	return int(item.get("pixels",0))

func retain(values:Dictionary)->void:
	for v in _cache.keys():
		if not values.has(v):
			_used-=_cache[v].pixels
			_cache.erase(v)
	for v in _sizes.keys():
		if not values.has(v): _sizes.erase(v)
