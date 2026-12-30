extends Control


const Media=preload("res://scripts/CommunityMedia.gd")
const Crop=preload("res://scripts/CommunityCrop.gd")
const L:=ArtUI.LIGHT
const C:=ArtUI.OCEAN
const G:=ArtUI.GOLD
const D:=ArtUI.DIM
const MID:=HORIZONTAL_ALIGNMENT_CENTER
const AREA:=Rect2(72,116,520,416)
const KEEP:=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
signal choose_file(key:String)
signal accept_asset(key:String,value:String)
signal dismissed
var library:CommunityCatalog
var key:=""
var kind:=""
var current:=""
var default_art:Texture2D
var _preview:Control
var _message:Label
var _pages:Control
var _index:=0
var _library:Array=[]
var _fit:=true
var _checker:=true
var _original:=""
var _note:=""
var _from_gif:=false
var _source:=""
var _frame:=-1
var _crop:Crop
var _focus:=Vector2(.5,.5)
var _zoom:=1.

func _draw()->void:
	draw_rect(AREA.grow(2),Color(C,.38))
	draw_rect(AREA,Color("#102335"))
	if _checker:
		for y in 16:
			for x in range(y%2,20,2):
				draw_rect(Rect2(AREA.position+Vector2(x,y)*26,Vector2(26,26)),Color("#20364a"))

func _btn(host:Node,r:Rect2,label:String,action:Callable,primary:=false,px:=17)->Button:
	var b:=ArtUI.button(host,r,label,action,primary,px)
	b.clip_text=true
	b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return b

func show_field(db:CommunityCatalog,record:Dictionary,field:Array,fallback:Texture2D)->void:
	library=db
	key=field[0]
	kind=record.kind
	current=record[key]
	default_art=fallback
	ArtUI.label(self,Rect2(72,21,328,59),str(CommunityCatalog.TYPES[kind])+"    /    "+str(field[1]),32,L,"serif")
	ArtUI.label(self,Rect2(74,73,780,28),"预览中的修改会在「应用素材」后写入草稿",16,D,"bold")
	_btn(self,Rect2(854,35,147,52),"取消",dismissed.emit)
	_btn(self,Rect2(1015,35,193,52),"应用素材",_apply,true,19)
	_preview=ArtUI.layer(self,Rect2(0,0,1280,720))
	var notes:="建议使用正方形图标，透明背景在战场上更清楚。"
	if kind=="pool": notes="卡背按 4:5 铺满，翻牌前就能看到。"
	elif kind=="stage": notes="建议横图 1024 × 466。透明处显示原战场，水位和地形不变。"
	elif key=="portrait": notes="肖像按方形取景，建议把脸放在画面中间。"
	elif kind in ["pilot","enemy"]: notes="车身按 52:29 绘制，朝右留出炮管。碰撞范围不变。"
	ArtUI.label(self,Rect2(636,115,580,45),notes,18,G,"bold")
	ArtUI.label(self,Rect2(637,162,575,60),"PNG、JPG、静态 WebP    /    大图自动缩小，原图最多 8 MB\n导出单张 ≤ 1 MB，静态图长边 ≤ 1024，GIF 长边 ≤ 512",16,L,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	var budget:="背景 GIF 建议 352 × 160，最多 18 帧" if kind=="stage" else "GIF 最多 48 帧，合计 ≤ 1048576 像素，建议 128 × 128"
	ArtUI.label(self,Rect2(637,218,580,34),budget,16,D)
	_btn(self,Rect2(637,271,296,53),"从设备选择图片",_choose,true,18)
	_btn(self,Rect2(948,271,258,53),"恢复游戏默认",set_value.bind(""))
	ArtUI.box(self,Rect2(637,348,570,1),ArtUI.LINE)
	ArtUI.label(self,Rect2(637,362,285,41),"从本机作品复用",19,L,"bold")
	_pages=ArtUI.layer(self,Rect2(637,360,572,250))
	var seen:={}
	for id in db.records:
		var rec:Dictionary=db.records[id]
		for slot in CommunityCatalog.image_slots(rec.kind):
			var v:String=rec.get(slot,"")
			if v=="" or seen.has(v): continue
			seen[v]=true
			var tag:String={"portrait":"肖像","body":"车体"}[slot] if rec.kind in ["pilot","enemy"] else ("背景" if slot=="backdrop" else CommunityCatalog.TYPES[rec.kind])
			_library.append([rec.name,tag,v])
	_gallery(0)
	_message=ArtUI.label(self,Rect2(72,628,1136,54),"",17,C,"bold",MID,true)
	set_value(current)

func _gallery(offset:int)->void:
	ArtUI.clear(_pages)
	if not _library:
		ArtUI.label(_pages,Rect2(0,65,570,85),"保存过的自选图片会出现在这里。\n同一张图也能给多个作品使用。",17,D,"",HORIZONTAL_ALIGNMENT_LEFT,true)
		return
	_index+=offset
	var pages:=ceili(_library.size()/4.)
	_btn(_pages,Rect2(390,0,50,40),"‹",_gallery.bind(-1),false,21).disabled=_index==0
	_btn(_pages,Rect2(518,0,50,40),"›",_gallery.bind(1),false,21).disabled=_index+1>=pages
	ArtUI.label(_pages,Rect2(442,0,73,40),"%d / %d"%[_index+1,pages],15,L,"bold",MID)
	for i in mini(4,_library.size()-4*_index):
		var entry:Array=_library[4*_index+i]
		var value:String=entry[2]
		var b:=_btn(_pages,Rect2((i%2)*288,57+(i/2)*94,278,83),"",set_value.bind(value))
		b.name="Reuse%d"%i
		ArtUI.image(b,Rect2(9,9,64,64),library.media.describe(value).texture,KEEP)
		ArtUI.label(b,Rect2(85,8,181,32),entry[0],16,L,"bold")
		ArtUI.label(b,Rect2(85,40,180,31),entry[1],15,C)

func _choose()->void:
	choose_file.emit(key)

func _apply()->void:
	if _crop:
		_confirm_frame()
		if _crop: return
	accept_asset.emit(key,current)

func _toggle_fit()->void:
	_fit=not _fit
	_show_current()

func _toggle_background()->void:
	_checker=not _checker
	queue_redraw()

func warn(text:String)->void:
	_message.text=text
	_message.add_theme_color_override("font_color",Color("#ff967f"))

func set_value(value:String,note:="")->void:
	var data:=library.media.describe(value)
	if data.has("error"):
		warn(data.error)
		return
	_original=value
	current=value
	_source=value
	_focus=Vector2(.5,.5)
	_zoom=1.
	_from_gif=false
	_frame=-1
	_note=note
	_show_current()

func _restore()->void:
	set_value(_original,_note)

func _frame_step(delta:int)->void:


	var data:=library.media.describe(current)
	var texture:=data.texture as AnimatedTexture
	if delta==0:
		_frame=texture.current_frame if _frame<0 else -1
	else:
		var index:=_frame if _frame>=0 else texture.current_frame
		_frame=posmod(index+delta,data.count)
	_show_current()

func _extract()->void:
	var data:=library.media.describe(current)
	if _frame<0 or data.get("count",0)<=_frame: return
	var copy:=Media.fit_still(current,float(data.width)/data.height,false,_frame)
	if copy.has("error"):
		warn(copy.error)
		return
	current=Marshalls.raw_to_base64(copy.bytes)
	_from_gif=true
	_source=current
	_focus=Vector2(.5,.5)
	_zoom=1.
	_frame=-1
	_show_current()

func _ratio()->float:
	return Media.aspect_ratio(kind,key)

func _begin_frame()->void:
	var source:=library.media.describe(_source)
	if not source.get("count",0): return
	ArtUI.clear(_preview)
	var dims:=Vector2i(source.width,source.height)
	var extent:=Vector2(dims)*minf(516./dims.x,410./dims.y)
	var rect:=Rect2(AREA.get_center()-extent*.5,extent)
	var art:Texture2D=source.texture
	var motion:bool=source.count>1
	if motion and _frame>=0:
		art=(art as AnimatedTexture).get_frame_texture(_frame)
	ArtUI.image(_preview,rect,art,TextureRect.STRETCH_SCALE)
	_crop=Crop.new()
	ArtUI.place(_preview,_crop,rect)
	_crop.configure(dims,_ratio(),_focus,_zoom)
	_btn(_preview,Rect2(401,35,137,46),"取消取景",_show_current)
	_btn(_preview,Rect2(550,35,137,46),"重新居中",_crop.reset)
	_btn(_preview,Rect2(699,35,134,46),"裁切全片" if motion else "按框裁切",_confirm_frame,true)
	_btn(_preview,Rect2(72,555,164,48),"缩小取景框",_crop.magnify.bind(.25))
	_btn(_preview,Rect2(250,555,164,48),"放大取景框",_crop.magnify.bind(-.25))
	_btn(_preview,Rect2(428,555,164,48),"切换底色",_toggle_background)
	_message.text="拖动金框选取区域。整段 GIF 会按同一个框裁切，播放速度不变。" if motion else "拖动金框选取要保留的区域。也可以用滚轮调整大小，方向键微调位置。"

func _confirm_frame()->void:
	if _crop: _compose(true,_crop.focus,_crop.zoom)

func _compose(crop:bool,focus:=Vector2(.5,.5),zoom:=1.)->void:


	var motion:bool=library.media.describe(_source).get("count",0)>1
	var copy:=Media.crop_gif(_source,_ratio(),focus,zoom) if motion else Media.fit_still(_source,_ratio(),crop,0,focus,zoom)
	if copy.has("error"):
		warn(copy.error)
		return
	var value:=Marshalls.raw_to_base64(copy.bytes)
	var checked:=library.media.describe(value)
	if checked.has("error"):
		warn(checked.error)
		return
	current=value
	_focus=focus
	_zoom=zoom
	_fit=true
	_show_current()

func _show_current()->void:
	var value:=current
	var data:=library.media.describe(value)
	if data.has("error"):
		warn(data.error)
		return
	ArtUI.clear(_preview)
	_crop=null
	var can_restore:bool=data.get("count",0)>1 and current!=_original
	var step:=133 if can_restore else 178
	var width:=121 if can_restore else 164
	_btn(_preview,Rect2(72,555,width,48),("原图比例" if _fit else "游戏比例") if can_restore else ("查看原图比例" if _fit else "查看游戏比例"),_toggle_fit)
	_btn(_preview,Rect2(72+step,555,width,48),"切换底色",_toggle_background)
	_btn(_preview,Rect2(72+step*2,555,width,48),"调整取景",_begin_frame).disabled=not data.get("count",0)
	if can_restore: _btn(_preview,Rect2(471,555,width,48),"还原动图",_restore)
	var art:Texture2D=data.get("texture",default_art)
	var info:="游戏默认"
	if data:
		var desc:="%d × %d"%[data.width,data.height]
		if data.count>1:
			_btn(_preview,Rect2(401,35,128,46),"暂停动图" if _frame<0 else "继续播放",_frame_step.bind(0))
			_btn(_preview,Rect2(541,35,84,46),"上一帧",_frame_step.bind(-1))
			_btn(_preview,Rect2(637,35,84,46),"下一帧",_frame_step.bind(1))
			_btn(_preview,Rect2(733,35,100,46),"用此帧",_extract).disabled=_frame<0
			desc+="    %d 帧    %.2f 秒"%[data.count,data.seconds]
			if _frame>=0:
				art=(art as AnimatedTexture).get_frame_texture(_frame)
				desc="%d / %d 帧"%[_frame+1,data.count]
		else:
			_btn(_preview,Rect2(401,35,137,46),"等比留边",_compose.bind(false))
			_btn(_preview,Rect2(550,35,137,46),"居中裁切",_compose.bind(true))
			_btn(_preview,Rect2(699,35,134,46),"还原动图" if _from_gif else "还原构图",_restore).disabled=current==_original
		info="%s    %s    %.1f KB"%[data.format,desc,data.bytes/1024.]
	var region:=AREA
	var draw_mode:=KEEP
	if _fit and value!="":
		var target:=Vector2(374,374)
		if kind in ["pilot","enemy"] and key=="body": target=Vector2(468,261)
		elif kind=="pool": target=Vector2(304,380)
		elif kind=="stage": target=Vector2(510,roundf(510./_ratio()))
		region=Rect2(AREA.get_center()-target*.5,target)
		draw_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED if kind in ["pilot","enemy"] and key=="portrait" else TextureRect.STRETCH_SCALE
		if kind=="stage" and data.get("transparent",false): ArtUI.image(_preview,region,default_art,TextureRect.STRETCH_SCALE)
	if art: ArtUI.image(_preview,region,art,draw_mode).name="PreviewImage"
	else: ArtUI.label(_preview,AREA,"沿用游戏默认",25,L,"serif",MID)
	ArtUI.box(_preview,Rect2(72,495,520,37),Color("#051423e8"))
	ArtUI.label(_preview,Rect2(75,495,514,37),("游戏比例" if _fit and data else "原图比例")+"    /    "+info,15,L,"bold",MID)
	_message.add_theme_color_override("font_color",C)
	var detail:="分享会包含原始图片及其元数据，请确认不含私人信息。"
	if not OS.has_feature("web"): detail="可将单张图片拖到这里。    "+detail
	if not _note.is_empty(): detail=_note
	if value!=_original:
		detail="只使用当前静态画面。点「还原动图」可以恢复 GIF。" if _from_gif else "构图已调整，分享时只包含新的 PNG 副本。"
		if can_restore: detail="已裁切整段 GIF。仍可调整取景，或点「还原动图」恢复原始画幅。"
	elif _frame>=0:
		detail="已暂停预览。点「用此帧」转为静态图，直接应用会保留整段动图。"
	elif data.get("count",0)>1:
		detail="「调整取景」裁切整段 GIF。想取单帧，请先暂停。原图分享前请检查元数据。"
	_message.text=detail
