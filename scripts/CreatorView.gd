class_name CreatorView
extends Control

signal closed
signal sortie(cfg:Dictionary)
const Lib=preload("res://scripts/CommunityCatalog.gd")
const Trial=preload("res://scripts/CommunityRun.gd")
const Files=preload("res://scripts/CommunityFiles.gd")
const Canvas=preload("res://scripts/CommunityCanvas.gd")
const Relief=preload("res://scripts/CommunityRelief.gd")
const Face=preload("res://scripts/RecruitFace.gd")
const Turn=preload("res://scripts/RecruitTurn.gd")
const K:=ArtUI.INK
const C:=ArtUI.OCEAN
const D:=ArtUI.DIM
const L:=ArtUI.LIGHT
const G:=ArtUI.GOLD
const R:=Color("#ff967f")
const TILE:=Color("#112338ef")
const FULL:=Rect2(0,0,1280,720)
const MID:=HORIZONTAL_ALIGNMENT_CENTER
const RIGHT:=HORIZONTAL_ALIGNMENT_RIGHT
const ICONS:={"run":"comet","stage":"foam","enemy":"anchor","ammo":"rapid","pilot":"star","upgrade":"glitter","pool":"prism"}
var library:CommunityCatalog
var library_path:=Lib.PATH
var files:=Files.new()
var tour:CommunityRun
var pane:Control
var modal:Control
var hint:Label
var input:LineEdit
var draft:Dictionary={}
var active_id:=""
var kind:="run"
var dirty:=false
var page:=0
var _pending:Callable
var _field:Array=[]
var _picks:Array=[]
var _search:LineEdit
var _list:Control
var _chosen:Control
var _page_index:=0
var _selection_page:=0
var _terrain:CommunityRelief
var _hand:Array=[]
var _opened:Dictionary={}
var _displays:Dictionary={}
var _flipping:=false
var _turns:Dictionary={}
var _last_tap:=-1
var _recruit:=""
var _current_draw:=""
var _loading:=false
var _numbers:Dictionary={}
var _canvas:Canvas
var _shelf:Control
var _query:=""
const PER_PAGE:=6

func _ready()->void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	add_child(files)
	files.received.connect(_received)
	files.status.connect(_file_status)
	if not OS.has_feature("web"): get_window().files_dropped.connect(_files_dropped)
	library=Lib.new(get_node("/root/DataRegistry"),library_path)
	var loaded:=library.open()
	pane=ArtUI.layer(self,FULL)
	_load_kind("run")
	if not loaded:
		_loading=true
		_tell("原作品库读取失败，已停止写入    /    "+library.error,true)

func _file_status(text:String)->void:
	if _canvas: _canvas.warn(text)
	else: _tell(text)

func _files_dropped(paths:PackedStringArray)->void:
	if not is_visible_in_tree() or (modal and not _canvas): return
	if paths.size()!=1:
		_file_status("请一次拖入一张图片或一个作品包")
		return
	if _canvas:
		files.dropped(_canvas.key,paths[0])
		return
	if paths[0].get_extension().to_lower()=="json":
		_safe(files.dropped.bind("",paths[0]))
		return
	for f in Lib.FIELDS[kind]:
		if f[2]!="image": continue
		var tile:Control=pane.find_child("Asset_"+str(f[0]),true,false)
		if Lib.image_slots(kind).size()>1 and not tile.get_global_rect().has_point(get_global_mouse_position()): continue
		_open_canvas(f)
		files.dropped(f[0],paths[0])
		return
	_tell("请把图片拖到对应的素材栏，或先点开图片预览",true)

func _tell(text:String,bad:=false)->void:
	if is_instance_valid(hint):
		hint.text=text
		hint.add_theme_color_override("font_color",R if bad else C)

func _btn(host:Node,r:Rect2,label:String,action:Callable,primary:=false,px:=17)->Button:
	var button:=ArtUI.button(host,r,label,action,primary,px)
	button.clip_text=true
	button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return button

func _input_line(host:Node,r:Rect2,placeholder:String,value:String)->LineEdit:
	var line:=LineEdit.new()
	ArtUI.place(host,line,r)
	line.mouse_filter=MOUSE_FILTER_STOP
	line.placeholder_text=placeholder
	line.text=value
	line.add_theme_stylebox_override("normal",UIStyle.panel(Color("#091a2f"),ArtUI.LINE,3,12,3))
	line.add_theme_stylebox_override("focus",UIStyle.panel(Color("#10273b"),C,3,12,3))
	line.add_theme_font_size_override("font_size",18)
	line.add_theme_color_override("font_color",L)
	line.clear_button_enabled=true
	return line

func _ids(category:String)->Array:
	var ids:=[]
	for id in library.records:
		if library.records[id].kind==category: ids.append(id)
	ids.sort_custom(func(a:String,b:String)->bool: return a.naturalnocasecmp_to(b)>0)
	return ids

func _load_kind(category:String,index:=0)->void:
	kind=category
	_query=""
	var ids:=_ids(kind)
	page=clampi(index,0,maxi(0,(ids.size()-1)/PER_PAGE))
	_select(ids[page*PER_PAGE] if ids else "")

func _select(id:String)->void:
	files.cancel()
	active_id=id
	if id!="":
		draft=library.records[id].duplicate(true)
		kind=draft.kind
		if id not in _filtered(): _query=""
		page=maxi(0,_filtered().find(id)/PER_PAGE)
	else:
		draft=library.fresh(kind)
	dirty=false
	_render()

func _changed()->void:
	dirty=true
	_tell("有未保存的修改    /    「试战」和「导出」会先保存当前作品")

func _safe(action:Callable)->void:
	if not dirty: action.call();return
	_pending=action
	_popup()
	ArtUI.label(modal,Rect2(110,210,1060,75),"要保留对「%s」的修改吗？"%draft.name,32,L,"bold",MID)
	_btn(modal,Rect2(296,375,210,58),"继续编辑",_dismiss)
	_btn(modal,Rect2(526,375,210,58),"放弃修改",_proceed.bind(false))
	_btn(modal,Rect2(756,375,228,58),"保存并继续",_proceed.bind(true),true)

func _proceed(keep:bool)->void:
	_dismiss()
	if not keep or _save(): _pending.call()

func _popup()->void:
	_dismiss()
	modal=ArtUI.layer(self,FULL)
	modal.mouse_filter=MOUSE_FILTER_STOP
	ArtUI.box(modal,FULL,Color(K,.975))

func _dismiss()->void:
	files.cancel()
	_canvas=null
	if is_instance_valid(modal):
		remove_child(modal)
		modal.queue_free()
	modal=null

func _back()->void:
	closed.emit()

func _unhandled_key_input(e:InputEvent)->void:
	if not visible or not (e is InputEventKey and e.is_pressed() and not e.echo and e.keycode==KEY_ESCAPE): return
	get_viewport().set_input_as_handled()
	if _flipping: return
	if modal:
		_dismiss()
		tour=null
	else: _safe(_back)

func _render()->void:
	ArtUI.clear(pane)
	ArtUI.image(pane,FULL,ArtUI.landscape("rain"))
	ArtUI.box(pane,FULL,Color("#04101eea"))
	ArtUI.fade(pane,Rect2(0,0,1280,78),[Color("#112840"),Color(K)],[0,1])
	ArtUI.box(pane,Rect2(0,77,1280,1),ArtUI.LINE)
	_btn(pane,Rect2(24,15,99,46),"←  返回",_safe.bind(_back))
	ArtUI.label(pane,Rect2(148,8,230,60),"社区创作室",31,L,"serif")
	ArtUI.label(pane,Rect2(340,18,438,41),"LOCAL    /    本机作品库    ·    与官方进度独立",16,D,"bold")
	_btn(pane,Rect2(843,15,187,46),"载入示例",_safe.bind(_demo))
	_btn(pane,Rect2(1044,15,206,46),"导入作品包",_safe.bind(_choose_file))
	for i in Lib.TYPES.size():
		var key:String=Lib.TYPES.keys()[i]
		var tab:=_btn(pane,Rect2(26+i*176,96,169,54),"%s   %d"%[Lib.TYPES[key],_ids(key).size()],_safe.bind(_load_kind.bind(key)),false,18)
		ArtUI.style(tab,false,key==kind,18)
		if key==kind: ArtUI.box(tab,Rect2(0,51,169,3),C)
	var panel:=ArtUI.layer(pane,Rect2(26,167,310,523))
	ArtUI.box(panel,Rect2(0,0,310,523),TILE)
	_btn(panel,Rect2(12,12,286,49),"＋    新建"+str(Lib.TYPES[kind]),_safe.bind(_select.bind("")))
	var filter_box:=_input_line(panel,Rect2(12,71,286,42),"搜索本类作品 / 编号",_query)
	filter_box.name="FindWork"
	filter_box.text_changed.connect(_filter_shelf)
	_shelf=ArtUI.layer(panel,Rect2(0,115,310,408))
	_show_shelf()
	_form()

func _filtered()->Array:
	var ids:=_ids(kind)
	var term:=_query.strip_edges().to_lower()
	if term=="": return ids
	if term.begins_with("#") and term.length()>1: term="@u"+term.substr(1)
	if term.begins_with("@u") and term.length()>2: return [term] if term in ids else []
	return ids.filter(func(id:String)->bool: return id.contains(term) or str(library.records[id].name).to_lower().contains(term))

func _filter_shelf(text:String)->void:
	_query=text
	_show_shelf(0)

func _show_shelf(index:=-1)->void:
	var panel:=_shelf
	ArtUI.clear(panel)
	var ids:=_filtered()
	var pages:=maxi(1,ceili(ids.size()/float(PER_PAGE)))
	page=clampi(index if index>=0 else page,0,pages-1)
	for i in mini(ids.size()-page*PER_PAGE,PER_PAGE):
		var key:String=ids[page*PER_PAGE+i]
		var rec:Dictionary=library.records[key]
		var btn:=_btn(panel,Rect2(12,8+i*56,286,50),"",_safe.bind(_select.bind(key)))
		ArtUI.style(btn,false,key==active_id,16)
		var icon:=_choice_art(kind,key,true)
		if not icon: icon=ArtUI.tex("ammo",ICONS[kind])
		var mode:=TextureRect.STRETCH_KEEP_ASPECT_COVERED if kind in ["stage","run"] else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ArtUI.image(btn,Rect2(8,6,38,38),icon,mode)
		ArtUI.label(btn,Rect2(55,0,166,50),rec.name,17,L,"bold")
		btn.tooltip_text=rec.name+"    /    "+key
		ArtUI.label(btn,Rect2(223,0,52,50),"#"+key.substr(2),15,C,"italic",RIGHT)
	if ids.is_empty():
		ArtUI.image(panel,Rect2(92,44,126,126),ArtUI.tex("ammo",ICONS[kind]),TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		ArtUI.label(panel,Rect2(15,182,280,44),"没找到匹配的作品" if _query else "还没有保存的"+str(Lib.TYPES[kind]),18,L,"bold",MID)
		ArtUI.label(panel,Rect2(18,231,274,95),"换个词，或清空搜索框。" if _query else "右侧已填好默认值。\n改个名字就能试，或载入示例。",16,D,"",MID,true)
	_btn(panel,Rect2(12,350,79,43),"‹",_show_shelf.bind(page-1),false,24).disabled=page==0
	_btn(panel,Rect2(219,350,79,43),"›",_show_shelf.bind(page+1),false,24).disabled=page>=pages-1
	ArtUI.label(panel,Rect2(91,350,128,43),"%02d    /    %02d"%[page+1,pages],20,L,"italic",MID)

func _form()->void:
	_numbers.clear()
	var host:=ArtUI.layer(pane,Rect2(353,167,897,523))
	ArtUI.box(host,Rect2(0,0,897,523),Color("#0c1c2ff5"))
	ArtUI.box(host,Rect2(0,0,4,99),G)
	ArtUI.label(host,Rect2(23,9,170,54),str(Lib.TYPES[kind])+"名称",18,G,"bold")
	input=_input_line(host,Rect2(137,13,408,47),"名称",draft.name)
	input.max_length=20
	input.text_changed.connect(func(v:String): draft.name=v;_changed())
	_btn(host,Rect2(567,13,109,46),"另存一份",_copy,false,15).disabled=active_id==""
	_btn(host,Rect2(685,13,85,46),"移除",_delete,false,15).disabled=active_id==""
	var lead:=ArtUI.label(host,Rect2(22,64,756,40),Lib.TIPS[kind],16,D)
	_preview(host)
	ArtUI.box(host,Rect2(22,108,852,1),ArtUI.LINE)
	var schema:Array=Lib.FIELDS[kind]
	for i in schema.size():
		var f:Array=schema[i]
		var x:=22+(i%2)*432
		var y:=122+(i/2)*48
		ArtUI.label(host,Rect2(x,y,158,41),f[1],16,L,"bold")
		var rect:=Rect2(x+158,y,258,40)
		var value:Variant=draft[f[0]]
		match f[2]:
			"number":
				var number:=SpinBox.new()
				number.name="Number_"+f[0]
				ArtUI.place(host,number,Rect2(rect.position,Vector2(149,40)))
				var range_text:="%s – %s"%[str(f[4]),str(f[5])]
				if f[5]>=99999: range_text="1 – 999999"
				var bounds:=ArtUI.label(host,Rect2(rect.position+Vector2(154,0),Vector2(101,40)),range_text,15,D,"bold",RIGHT)
				_numbers[f[0]]=[number,bounds,range_text]
				number.mouse_filter=MOUSE_FILTER_STOP
				number.min_value=f[4]
				number.max_value=f[5]
				number.step=f[6] if f.size()>6 else 1
				number.value=float(value)
				var line:=number.get_line_edit()
				line.select_all_on_focus=true
				line.add_theme_font_size_override("font_size",18)
				line.add_theme_stylebox_override("normal",UIStyle.panel(Color("#122b40"),ArtUI.LINE,3,10,3))
				number.value_changed.connect(_numeric.bind(f))
			"terrain":
				_btn(host,rect,"调整地形曲线" if value else "地图默认    /    手绘",_relief,false,16)
			"image":
				var tile:=_btn(host,rect,"",_open_canvas.bind(f))
				tile.name="Asset_"+str(f[0])
				var data:=library.media.describe(value)
				var thumb:Texture2D=data.get("texture",_fallback(f[0]))
				if thumb: ArtUI.image(tile,Rect2(6,3,42,34),thumb,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
				var label:="选图 / GIF" if not data else "%s    %d 帧"%[data.format,data.count]
				ArtUI.label(tile,Rect2(52,0,148,40),label,16,L,"bold")
				ArtUI.label(tile,Rect2(195,0,52,40),"预览",15,C,"bold",RIGHT)
			_:
				var txt:=""
				if value is Array:
					txt={"skill":"默认四技","pilot":"默认三人","ammo":"随车推荐","enemy":"标准战车","upgrade":"官方强化","stage":"默认靶场"}.get(f[2],"默认")
					if value: txt="%02d    /    %s"%[value.size(),library.label(f[2],value[0])]
				else: txt=library.label(f[2],value)
				var selector:=_btn(host,rect,txt+"    ›",_picker.bind(f),false,16)
				selector.name="Edit_"+str(f[0])
				if f[2]=="strike" and draft.role!="boss":
					selector.disabled=true
					selector.text="选择首领后可用"
	_sync_supply()
	if kind=="enemy" and draft.role=="boss":
		var tip:="空袭和主炮独立。半血后，空袭由一路变为三路。"
		if draft.strike=="wave": tip="空袭按波次轮换燃烧、冰冻、落沙。单独试战按第 1 波计算。"
		if draft.strike=="off": tip="只保留主炮和装甲舱，半血后也没有空袭。"
		var issue:=library.promotion_issue(active_id,draft)
		if issue:
			lead.text=issue
			lead.add_theme_color_override("font_color",R)
		ArtUI.label(host,Rect2(458,362,416,55),tip,15,C,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	elif kind=="enemy":
		ArtUI.label(host,Rect2(458,362,416,41),"敌方肖像显示在血条旁，可以和车体分开换。",15,D)
	elif kind=="pilot":
		var row:=_btn(host,Rect2(454,314,416,40),"",_picker.bind(schema.back()))
		row.name="SkillStrip"
		var equipped:=SortieLoadout.normalize_skills(draft.skills)
		var details:=PackedStringArray()
		for i in SortieLoadout.UTILITY_SLOTS:
			var info:=SortieLoadout.skill(equipped[i])
			ArtUI.skill_image(row,Rect2(10+i*103,4,32,32),equipped[i])
			ArtUI.label(row,Rect2(48+i*103,0,54,40),info.short,15,L,"bold")
			details.append(info.name)
		row.tooltip_text="   /   ".join(details)
		if draft.skills.size()<SortieLoadout.UTILITY_SLOTS:
			ArtUI.label(host,Rect2(455,357,416,36),"空位已按实际出战配置补齐",15,D)
	elif kind=="ammo":
		var sprite:=library.picture(draft,"body")
		var row:=_btn(host,Rect2(454,362,416,40),"",_open_canvas.bind(schema.back()))
		row.name="ShellSize"
		if sprite:
			ArtUI.label(row,Rect2(12,0,214,40),"弹体实战尺寸  ·  22 px",16,L,"bold")
			for i in 3:
				ArtUI.box(row,Rect2(225+i*62,4,57,32),[K,Color("#528292"),Color("#f0e0bd")][i])
				ArtUI.image(row,Rect2(242+i*62,9,22,22),sprite,TextureRect.STRETCH_SCALE)
		else:
			ArtUI.label(row,Rect2(12,0,398,40),"沿用原型弹道特效    /    换图后可预览实战尺寸",15,D,"bold")
	if schema.size()<9: _summary(host)
	ArtUI.box(host,Rect2(22,421,852,1),ArtUI.LINE)
	hint=ArtUI.label(host,Rect2(22,423,859,34),"",15,C,"bold")
	_btn(host,Rect2(22,463,188,46),"保存作品",_save)
	_btn(host,Rect2(221,463,170,46),"导出作品",_export)
	_btn(host,Rect2(405,463,178,46),"分享码",_share)
	_btn(host,Rect2(595,463,279,46),"卡池试抽    →" if kind=="pool" else "开始试战    →",_play,true,19)
	_tell("有未保存的修改" if dirty else ("已保存到本机    /    "+active_id if active_id else "新草稿    /    空白素材使用游戏原画"))

func _sync_supply()->void:
	if kind!="ammo": return
	for id in ["initial","refill","limit"]:
		var row:Array=_numbers[id]
		var number:SpinBox=row[0]
		var info:Label=row[1]
		var reason:=""
		if draft.supply=="free": reason="无限时停用"
		elif id=="limit" and float(draft.refill)==0.: reason="不自动装填"
		number.editable=reason==""
		number.modulate=Color.WHITE if reason=="" else Color(.72,.78,.86,.45)
		info.text=row[2] if reason=="" else reason

func _numeric(value:float,f:Array)->void:
	draft[f[0]]=int(value) if f.size()==6 else value
	if f[0]=="refill": _sync_supply()
	_changed()

func _preview(host:Control)->void:
	var img:Texture2D
	if kind in ["pilot","enemy"] and draft.body!="":
		var box:=Rect2(788,12,86,86)
		ArtUI.box(host,box.grow(1),Color(C,.33))
		ArtUI.box(host,box,K)
		_preview_slot(host,Rect2(788,12,86,45),"body",library.picture(draft,"body"))
		var face:=library.picture(draft,"portrait")
		_preview_slot(host,Rect2(788,59,86,39),"portrait",face if face else ArtUI.avatar(draft.base))
		return
	if kind in ["ammo","enemy","upgrade","pilot","pool"]:
		img=library.picture(draft,"portrait" if kind in ["pilot","enemy","pool"] else "body")
	elif kind=="stage": img=library.picture(draft,"backdrop")
	if not img:
		if kind in ["pilot","enemy"]: img=ArtUI.avatar(draft.base)
		elif kind=="stage": img=ArtUI.field_preview(draft.map)
		elif kind=="pool" and draft.roster:
			var pid:String=draft.roster[0]
			img=ArtUI.avatar(library.records.get(pid,{}).get("base",pid))
		else: img=ArtUI.tex("ammo",draft.get("icon",draft.get("base",ICONS[kind])))
	var r:=Rect2(788,12,86,86)
	ArtUI.box(host,r.grow(1),Color(C,.33))
	ArtUI.box(host,r,K)
	var slot:String={"pilot":"portrait","enemy":"portrait","pool":"portrait","stage":"backdrop"}.get(kind,"body")
	_preview_slot(host,r,slot,img)

func _preview_slot(host:Control,r:Rect2,slot:String,img:Texture2D)->void:
	for f in Lib.FIELDS[kind]:
		if f[0]!=slot or f[2]!="image": continue
		var tile:=_btn(host,r,"",_open_canvas.bind(f))
		tile.name="Preview_"+slot
		tile.tooltip_text="更换"+str(f[1])+"    /    图片或 GIF"
		ArtUI.image(tile,Rect2(Vector2.ONE*2,r.size-Vector2.ONE*4),img,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		var corner:=Rect2(r.size-Vector2(34,19),Vector2(33,18))
		ArtUI.box(tile,corner,Color(K,.89))
		ArtUI.label(tile,corner,"换图",12,C,"bold",MID)
		return
	ArtUI.image(host,r,img,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)

func _scene_preview(host:Control,r:Rect2,level:Dictionary)->void:
	for layer in library.scenery(level): ArtUI.image(host,r,layer)

func _summary(host:Control)->void:
	var height:int=123 if Lib.FIELDS[kind].size()<=6 else 86
	var r:=Rect2(22,406-height,852,height)
	var p:=ArtUI.layer(host,r)
	var stage:Dictionary=draft if kind=="stage" else {}
	if kind=="run" and draft.stages: stage=library.records[draft.stages[0]]
	_scene_preview(p,Rect2(Vector2.ZERO,r.size),stage)
	if kind=="stage" and draft.surface:
		var trace:=Relief.new()
		ArtUI.place(p,trace,Rect2(Vector2.ZERO,r.size))
		trace.configure(draft.surface,false)
	ArtUI.fade(p,Rect2(Vector2.ZERO,r.size),[Color(K,.94),Color(K,.73),Color(K,.09)],[0,.55,1])
	var desc:String={"run":"默认使用靶场，可选择已保存的关卡","stage":"左右拖动绘制地形，地图影响背景和水位","pool":"翻开卡牌后能直接用抽到的机师试战","upgrade":"单独试战时，开局即获得一层强化","pilot":"战前沿用键位设置，命座和官方仓库独立","enemy":"单独试战时，默认由赛琳驾驶重型战车迎战"}.get(kind,"")
	for f in Lib.FIELDS[kind]:
		if f[3] is Array and f[2]!="terrain" and draft[f[0]]:
			var names:PackedStringArray=[]
			for id in draft[f[0]]: names.append(library.label(f[2],id))
			desc="   →   ".join(names)
			break
	ArtUI.label(p,Rect2(16,6,649,30),"PREVIEW     /     "+str(Lib.TYPES[kind]),17,G,"italic")
	ArtUI.label(p,Rect2(16,29,807,height-30),desc,17,L,"bold")

func _picker(f:Array)->void:
	_popup()
	_field=f
	var value:Variant=draft[f[0]]
	_picks=value.duplicate() if value is Array else [value]
	_page_index=0
	_selection_page=0
	ArtUI.label(modal,Rect2(47,29,760,57),"选择"+str(f[1]),34,L,"serif")
	_btn(modal,Rect2(1060,38,166,47),"取消",_dismiss)
	_search=_input_line(modal,Rect2(47,109,757,46),"按名称或编号搜索    /    ★ 为本机作品","")
	_search.text_changed.connect(_query_changed)
	_list=ArtUI.layer(modal,Rect2(47,174,758,489))
	_chosen=ArtUI.layer(modal,Rect2(836,109,390,554))
	_choices()

func _query_changed(_text:String)->void:
	_page_index=0
	_choices()

func _move_page(n:int,selected:bool)->void:
	if selected: _selection_page+=n
	else: _page_index+=n
	_choices()

func _choice_art(group:String,key:String,cached_only:=false)->Texture2D:
	var art:Texture2D
	var d:Dictionary=library.records.get(key,{})
	if group=="skill":
		art=ArtUI.skill_icon(key)
	elif group in ["pilot","base_pilot"]:
		art=library.media.thumbnail(d.get("portrait",""),cached_only) if d else null
		if not art: art=ArtUI.avatar(d.get("base",key))
	elif group=="strike" and key in ["frost","inferno","sandstar"]:
		art=ArtUI.tex("ammo",key)
	elif group in ["ammo","base_ammo","upgrade","drive"]:
		if d: art=library.media.thumbnail(d.get("body",""),cached_only)
		if not art:
			var info:Dictionary=EndlessRules.UPGRADES.get(key,EndlessRules.DRIVES.get(key,d))
			art=ArtUI.tex("ammo",info.get("icon",d.get("base",key)))
	elif group in ["map","stage"]:
		if d: art=library.media.thumbnail(d.get("backdrop",""),cached_only)
		if not art: art=ArtUI.field_preview(d.get("map",key))
	elif group=="enemy" and d:
		art=library.media.thumbnail(d.get("portrait",""),cached_only)
		if not art: art=library.media.thumbnail(d.get("body",""),cached_only)
		if not art: art=ArtUI.avatar(d.base)
	elif group=="pool" and d:
		art=library.media.thumbnail(d.get("portrait",""),cached_only)
		if not art and d.roster: art=_choice_art("pilot",d.roster[0],cached_only)
	elif group=="run" and d and d.stages:
		art=_choice_art("stage",d.stages[0],cached_only)
	return art

func _choices()->void:
	ArtUI.clear(_list)
	ArtUI.clear(_chosen)
	var group:String=_field[2]
	var source:=library.choices(group)
	var keys:=[]
	var query:=_search.text.strip_edges().to_lower()
	var multi:=_field[3] is Array
	for key in source:
		if query.is_empty() or query in (str(source[key])+str(key)).to_lower(): keys.append(key)
	var pages:=maxi(1,ceili(keys.size()/12.))
	_page_index=clampi(_page_index,0,pages-1)
	for i in mini(12,keys.size()-12*_page_index):
		var key:String=keys[_page_index*12+i]
		var r:=Rect2((i%3)*255,(i/3)*101,246,92)
		var btn:=_btn(_list,r,"",_add_choice.bind(key))
		btn.name="Option_"+key.replace("@","user")
		var active:=key in _picks
		ArtUI.style(btn,false,active,17)
		var d:Dictionary=library.records.get(key,{})
		var art:=_choice_art(group,key)
		var start:=75 if art else 15
		if art: ArtUI.image(btn,Rect2(9,17,58,58),art,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		var caption:=str(source[key])
		if group in ["base_pilot","pilot"] and not d: caption=caption.get_slice("·",1).strip_edges() if "·" in caption else caption
		ArtUI.label(btn,Rect2(start,12,238-start,40),caption,17,L,"bold")
		var marker:=("已选 × %d"%_picks.count(key)) if active else ("本机  "+key if d else key)
		btn.tooltip_text=str(source[key])+"   "+key
		if group=="skill":
			var skill:=SortieLoadout.skill(key)
			marker=("已选    /    " if active else "")+"冷却 %.1f 秒"%skill.cd
			btn.tooltip_text=skill.name+"    "+marker+"\n"+skill.desc
		ArtUI.label(btn,Rect2(start,51,237-start,27),marker,14,C if active or d else D,"bold")
	if keys.is_empty():
		var msg:="没找到匹配项，换个关键词试试。" if source else "还没有关卡。先在「关卡」页保存一关，\n或返回后载入示例路线。"
		ArtUI.label(_list,Rect2(10,155,731,100),msg,20,D,"bold",MID,true)
	_btn(_list,Rect2(0,424,145,51),"上一页",_move_page.bind(-1,false)).disabled=_page_index==0
	ArtUI.label(_list,Rect2(185,423,383,52),"%d 项      ·      %d / %d"%[keys.size(),_page_index+1,pages],18,D,"bold",MID)
	_btn(_list,Rect2(603,424,145,51),"下一页",_move_page.bind(1,false)).disabled=_page_index>=pages-1
	ArtUI.box(_chosen,Rect2(0,0,390,554),TILE)
	var suffix:="   %d / %d"%[_picks.size(),_field[4]] if multi else ""
	ArtUI.label(_chosen,Rect2(18,9,362,38),"已选"+suffix,21,C,"bold")
	var instructions:="点击左侧项目即可替换"
	if multi:
		instructions="点击右侧移除，未选时自动使用默认值"
		if group in ["stage","enemy"]: instructions="可重复添加，按顺序出场，点击下方移除"
		if group=="skill": instructions="按选择顺序装备，剩余位置由默认技能补齐"
		if group=="pilot": instructions="第一位为主推机师，点击下方移除"
		if _picks.size()>=int(_field[4]): instructions="已达到上限，移除一项后可继续添加"
	ArtUI.label(_chosen,Rect2(18,47,360,32),instructions,15,D)
	var sections:=maxi(1,ceili(_picks.size()/7.))
	_selection_page=clampi(_selection_page,0,sections-1)
	for i in mini(7,_picks.size()-_selection_page*7):
		var n:=_selection_page*7+i
		var key:String=_picks[n]
		var y:=87+i*44
		var entry:=_btn(_chosen,Rect2(15,y,360,40),"",_drop.bind(n))
		entry.disabled=not multi
		ArtUI.label(entry,Rect2(13,0,35,40),"%02d"%(n+1),17,G,"italic")
		var mark:=_choice_art(group,key,true)
		var left:=87 if mark else 53
		if mark: ArtUI.image(entry,Rect2(46,4,32,32),mark,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		entry.tooltip_text=library.label(group,key)
		ArtUI.label(entry,Rect2(left,0,319-left,40),entry.tooltip_text,16,L,"bold")
		if multi: ArtUI.label(entry,Rect2(319,0,36,40),"×",22,R,"bold",MID)
	if sections>1:
		_btn(_chosen,Rect2(16,402,87,37),"‹",_move_page.bind(-1,true),false,19).disabled=_selection_page==0
		_btn(_chosen,Rect2(286,402,87,37),"›",_move_page.bind(1,true),false,19).disabled=_selection_page>=sections-1
		ArtUI.label(_chosen,Rect2(108,402,173,37),"%d / %d"%[_selection_page+1,sections],17,L,"italic",MID)
	_btn(_chosen,Rect2(16,483,130,52),"恢复默认",_default_choice)
	_btn(_chosen,Rect2(155,483,219,52),"确认选择",_apply_choice,true,19)

func _drop(n:int)->void:
	_picks.remove_at(n)
	_choices()

func _default_choice()->void:
	_picks=[] if _field[3] is Array else [_field[3]]
	_choices()

func _add_choice(key:String)->void:
	if _field[3] is not Array:
		_picks=[key]
		_apply_choice()
		return
	if key in _picks and _field[2] not in ["stage","enemy"]:
		_picks.erase(key)
	elif _picks.size()<int(_field[4]):
		_picks.append(key)
		_selection_page=(_picks.size()-1)/7
	_choices()

func _apply_choice()->void:
	var value:Variant=_picks.duplicate() if _field[3] is Array else _picks[0]
	if value!=draft[_field[0]]:
		draft[_field[0]]=value
		dirty=true
	_dismiss()
	_render()

func _relief()->void:
	_popup()
	ArtUI.label(modal,Rect2(78,31,990,62),"绘制地形    /    "+draft.name,32,L,"serif")
	ArtUI.label(modal,Rect2(78,94,1050,38),"拖动绘制地表，左侧为我方，右侧为敌方。进入战场会平滑过陡的接缝。",18,D,"bold")
	var r:=Rect2(80,151,1120,367)
	_scene_preview(modal,r,draft)
	_terrain=Relief.new()
	ArtUI.place(modal,_terrain,r)
	_terrain.configure(draft.surface)
	ArtUI.label(modal,Rect2(83,522,1077,40),"高地与低谷可反复修改。恢复地图默认后将重新按种子生成地形。",16,C)
	_btn(modal,Rect2(80,600,113,56),"取消",_dismiss)
	var undo:=_btn(modal,Rect2(205,600,109,56),"撤销",_terrain.undo)
	var redo:=_btn(modal,Rect2(326,600,109,56),"重做",_terrain.redo)
	undo.disabled=true
	redo.disabled=true
	_terrain.edits_changed.connect(func():
		undo.disabled=not _terrain.can_undo()
		redo.disabled=not _terrain.can_redo())
	_btn(modal,Rect2(447,600,129,56),"平滑一次",_terrain.soften)
	_btn(modal,Rect2(588,600,142,56),"重画为平地",_terrain.reset)
	_btn(modal,Rect2(742,600,183,56),"恢复地图默认",_use_surface.bind(true))
	_btn(modal,Rect2(937,600,263,56),"应用地形",_use_surface.bind(false),true,20)

func _use_surface(reset:bool)->void:
	draft.surface=[] if reset else _terrain.profile.duplicate()
	dirty=true
	_dismiss()
	_render()

func _fallback(key:String)->Texture2D:
	if kind=="stage": return ArtUI.landscape(draft.map)
	if kind in ["pilot","enemy"] and key=="portrait": return ArtUI.avatar(draft.base)
	if kind in ["pilot","enemy"]: return ArmorPaint.hull(library.reg.get_pilot(draft.base).get("faction","star"))
	if kind=="pool": return Face.CREST
	return ArtUI.tex("ammo",draft.get("icon",draft.get("base",ICONS[kind])))

func _open_canvas(f:Array)->void:
	_popup()
	_canvas=Canvas.new()
	ArtUI.place(modal,_canvas,FULL)
	_canvas.show_field(library,draft,f,_fallback(f[0]))
	_canvas.choose_file.connect(files.choose)
	_canvas.dismissed.connect(_dismiss)
	_canvas.accept_asset.connect(_use_asset)

func _use_asset(field:String,value:String)->void:
	if draft[field]!=value:
		draft[field]=value
		dirty=true
	_dismiss()
	_render()

func _save(as_copy:=false)->bool:
	if _loading:
		_tell("作品库读取失败，未覆盖原文件",true)
		return false
	for n:SpinBox in pane.find_children("*","SpinBox",true,false):
		if n.get_line_edit().has_focus(): n.apply()
	draft.name=input.text.strip_edges()
	if not as_copy and kind=="enemy":
		var issue:=library.promotion_issue(active_id,draft)
		if issue:
			_tell("未覆盖原敌人，修改仍保留在草稿里。",true)
			return false
	var id:=library.save("" if as_copy else active_id,draft)
	if id.is_empty():
		_tell(library.error,true)
		return false
	_select(id)
	_tell(("已保存副本" if as_copy else "已保存")+"    /    "+draft.name+"    "+active_id)
	return true

func _copy()->void:
	_save(true)

func _delete()->void:
	_popup()
	ArtUI.label(modal,Rect2(98,207,1084,77),"移除本机作品「%s」？"%library.records[active_id].name,33,L,"serif",MID)
	ArtUI.label(modal,Rect2(89,298,1102,44),"无法撤销，关联素材会保留。被其他作品引用时不能移除。",18,D,"bold",MID)
	_btn(modal,Rect2(386,390,232,58),"取消",_dismiss)
	_btn(modal,Rect2(647,390,232,58),"确认移除",_remove,true,18)

func _remove()->void:
	_dismiss()
	if _loading: return
	if not library.remove(active_id):
		_tell(library.error,true)
		return
	_load_kind(kind,page)
	_tell("已移除本机作品")

func _saved()->bool:
	if not dirty and active_id!="": return true
	return _save()

func _export()->void:
	if not _saved(): return
	var content:=library.export_item(active_id)
	if content=="": _tell(library.error,true)
	else: files.save_share(content,draft.name)

func _share()->void:
	if not _saved(): return
	var text:=library.export_item(active_id)
	if not text: _tell(library.error,true);return
	_popup()
	var short:=text.length()<50000
	ArtUI.label(modal,Rect2(99,55,1048,74),"分享    /    "+draft.name,32,L,"serif")
	ArtUI.label(modal,Rect2(99,130,1080,48),"包含关联的自定义作品和图片。对方导入时会创建独立副本。",18,C,"bold")
	if short:
		var body:=_text_box(false)
		body.text=text
		body.select_all()
		_btn(modal,Rect2(557,592,296,60),"复制分享码",_clipboard.bind(body),true,19)
	else:
		ArtUI.label(modal,Rect2(99,262,1053,85),"作品含有较大素材，请直接导出 JSON 文件分享。",22,L,"bold",MID)
	_btn(modal,Rect2(99,592,193,60),"返回",_dismiss)
	_btn(modal,Rect2(866,592,306,60),"导出作品包",_share_file,not short,19)

func _share_file()->void:
	_dismiss()
	_export()

func _clipboard(body:TextEdit)->void:
	body.grab_focus()
	body.select_all()
	DisplayServer.clipboard_set(body.text)
	ArtUI.box(modal,Rect2(96,542,1093,45),K)
	ArtUI.label(modal,Rect2(99,543,1082,42),"已请求复制。若浏览器不允许，可用 Ctrl / ⌘ + C 复制所选内容。",16,C,"bold")

func _text_box(write:bool)->TextEdit:
	var body:=TextEdit.new()
	ArtUI.place(modal,body,Rect2(98,186,1076,350))
	body.mouse_filter=MOUSE_FILTER_STOP
	body.add_theme_font_size_override("font_size",16)
	body.add_theme_color_override("font_color",L)
	body.add_theme_stylebox_override("normal",UIStyle.panel(TILE,ArtUI.LINE,3,12,9))
	body.placeholder_text="把朋友发来的分享码粘贴到这里"
	body.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	body.editable=write
	body.name="ShareText"
	return body

func _choose_file()->void:
	_popup()
	ArtUI.label(modal,Rect2(99,55,1058,74),"导入作品",34,L,"serif")
	ArtUI.label(modal,Rect2(99,130,1080,49),"可选择 JSON 文件（最多 12 MB）或粘贴分享码。不会覆盖现有作品。",18,C,"bold")
	var body:=_text_box(true)
	_btn(modal,Rect2(99,592,193,60),"返回",_dismiss)
	_btn(modal,Rect2(557,592,296,60),"导入分享码",func():_received("",body.text.strip_edges()),false,19)
	_btn(modal,Rect2(866,592,306,60),"选择 JSON 文件",_browse,true,19)

func _browse()->void:
	_dismiss()
	files.choose()

func _received(field:String,value:String)->void:
	if field!="":
		if _canvas and field==_canvas.key: _canvas.set_value(value,files.image_note)
		return
	if _loading:
		_dismiss()
		_tell("作品库未打开，未导入",true)
		return
	var before:=library.records.size()
	var id:=library.import_item(value)
	if id.is_empty():
		if modal:
			ArtUI.box(modal,Rect2(97,541,1082,42),K)
			ArtUI.label(modal,Rect2(99,542,1075,39),library.error,17,R,"bold")
		else: _tell(library.error,true)
		return
	_dismiss()
	_select(id)
	_tell("已导入「%s」及 %d 项关联作品"%[draft.name,library.records.size()-before-1])

func _demo()->void:
	if _loading: return

	var profile:=[]
	for i in Lib.HEIGHTS:
		profile.append(roundi(425+31*sin(float(i)*.20)-92*exp(-pow((i-31.)/6.,2.))))
	var scenes:={
		"@run":{"kind":"run","name":"雾港夜航","stages":["@port","@ridge","@chief"],"upgrades":["@side","@hull","repair","field_kit","feeder","overload","reflect"],"pilot":"@scarlet","loop":"once","drive":"tide"},
		"@port":{"kind":"stage","name":"灯塔密信","enemies":["scout"],"goal":"cache","map":"rain","surface":profile},
		"@ridge":{"kind":"stage","name":"雪线追兵","enemies":["@patrol","drone"],"goal":"elite","map":"ice"},
		"@chief":{"kind":"stage","name":"午夜拦截","enemies":["boss"],"map":"neon"},
		"@patrol":{"kind":"enemy","name":"冰原巡卫","base":"algebra","role":"guard","hp":62,"round":"frost","shield":18,"pace":74},
		"@ball":{"kind":"ammo","name":"潮声弹","base":"soda","damage":48,"radius":14,"speed":116,"gate":1.5,"initial":6,"limit":3,"refill":3.},
		"@scarlet":{"kind":"pilot","name":"星港领航员","base":"algebra","hp":152,"skills":["boost","shield","repair","aps"],"ammo":["@ball","rapid","drill","pop"],"power":125,"shield":17},
		"@side":{"kind":"upgrade","name":"两翼护航","effect":"fan","value":2,"cap":2,"icon":"comet"},
		"@hull":{"kind":"upgrade","name":"船坞补强","effect":"hull","value":35,"cap":2,"icon":"anchor"}
	}
	scenes["@pool"]={"kind":"pool","name":"雾港来信","roster":["@scarlet","kugong","change"],"chance":60}
	var id:=library.insert_sample(scenes,"@run")
	if not id: _tell(library.error,true);return
	_select(id)
	_tell("已载入三关路线与「雾港来信」卡池    /    现在可试战或修改任一素材")

func _play()->void:
	if not _saved(): return
	_recruit=""
	if kind=="pool":
		_deal(1)
	else: _enter()

func _enter()->void:
	tour=Trial.new(library)
	tour.start(active_id,_recruit)
	_continue()

func _continue()->void:
	_dismiss()
	hide()
	sortie.emit(tour.config())

func return_from_battle(result:Dictionary)->void:
	show()
	if not tour: return
	tour.settle(result)
	if tour.done:
		var msg:="完成试战" if result.won else ("试战败北" if int(result.remaining_hp)<=0 else "已退出试战")
		_tell("%s    /    %s    ·    第 %d 波    /    官方进度不变"%[msg,tour.caption,tour.state.wave])
		tour=null
		return
	_refit()

func _exit_trial()->void:
	tour=null
	_dismiss()
	_tell("已结束本次试战，作品保留在本机")

func _refit()->void:
	_popup()
	var run:=tour.state
	ArtUI.label(modal,Rect2(52,19,864,69),"社区试战    /    第 %d 波    %s"%[run.wave,tour.stage().name],31,L,"serif")
	_btn(modal,Rect2(1021,30,206,46),"结束试战",_exit_trial)
	ArtUI.label(modal,Rect2(52,97,886,47),"耐久   %d / %d      ·      废铁   %d      ·      选取强化后进入下一波"%[run.hp,run.max_hp,run.scrap],19,C,"bold")
	var cost:=int(Arsenal.rules().shop.repair)
	_btn(modal,Rect2(910,97,317,46),"维修 +%d    /    %d 废铁"%[mini(30,run.max_hp-run.hp),cost],_restock.bind("")).disabled=run.hp>=run.max_hp or run.scrap<cost
	var n:=tour.options.size()
	if not n:
		ArtUI.label(modal,Rect2(244,215,793,84),"本路线可用强化已全部取得",26,L,"bold",MID)
		_btn(modal,Rect2(465,344,350,63),"继续试战",_continue,true,20)
	for i in n:
		var id:String=tour.options[i]
		var option:Dictionary=library.records.get(id,EndlessRules.UPGRADES.get(id,{}))
		var btn:=_btn(modal,Rect2(640-n*198+8+i*396,170,380,322),"",_choose_upgrade.bind(i))
		btn.name="Perk"+str(i)
		var art:=library.picture(option,"body")
		ArtUI.image(btn,Rect2(146,22,86,86),art if art else ArtUI.tex("ammo",option.icon),TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		ArtUI.label(btn,Rect2(9,110,362,48),option.name,24,G,"bold",MID)
		ArtUI.label(btn,Rect2(25,166,330,94),tour.describe(id),17,L,"",MID,true)
		var tag:="本波补给" if not option.cap else ("第 %d / %d 层"%[int(run.ranks.get(id,0))+1,option.cap])
		ArtUI.label(btn,Rect2(20,258,340,46),tag+"    ·    选择出击  →",17,C,"bold",MID)
	ArtUI.label(modal,Rect2(52,506,1159,42),"弹药整备    /    点击购买，下方显示本次补给所需废铁",17,D,"bold")
	var supply:=tour.market()
	for i in tour.kit.size():
		var key:String=tour.kit[i]
		var info:Dictionary=supply[key]
		var button:=_btn(modal,Rect2(52+i*131,558,125,121),"",_restock.bind(key))
		button.disabled=not info.can
		ArtUI.label(button,Rect2(4,6,117,40),library.label("ammo",key),15,L,"bold",MID)
		ArtUI.label(button,Rect2(6,46,113,30),"无限" if info.stock<0 else "%d / %d"%[info.stock,info.cap],16,G,"bold",MID)
		var txt:="已满" if not info.add else "+%d 发   ·   %d"%[info.add,info.price]
		if info.bought: txt="已补给"
		ArtUI.label(button,Rect2(3,79,119,32),txt,15,C if info.can else D,"bold",MID)

func _restock(id:String)->void:
	if tour.shop(id): _refit()

func _choose_upgrade(i:int)->void:
	if tour.pick(i): _continue()

func _pool_data(id:String)->Dictionary:
	var personal:Dictionary=library.records.get(id,{})
	var base:Dictionary=library.reg.get_pilot(personal.get("base",id))
	return {"kind":"pilot","id":base.id,"name":library.label("pilot",id),"tier":base.tier,"community":true,
		"subtitle":"主推机师" if id==_current_draw else "社区机师","custom_portrait":library.picture(personal,"portrait"),
		"custom_back":library.picture(draft,"portrait")}

func _deal(n:int)->void:
	if _flipping: return
	_popup()
	_hand=Trial.new(library).draw(draft,n)
	_opened.clear()
	_turns.clear()
	_last_tap=-1
	_displays.clear()
	_current_draw=draft.roster[0] if draft.roster else "kugong"
	_recruit=""
	ArtUI.image(modal,FULL,ArtUI.landscape("neon"))
	ArtUI.box(modal,FULL,Color(K,.84))
	ArtUI.label(modal,Rect2(59,20,912,69),"卡池试抽   /   "+draft.name,31,L,"serif")
	_btn(modal,Rect2(1030,32,188,48),"返回编辑",_exit_hand)
	var percent:=100 if draft.roster.size()==1 else int(draft.chance)
	ArtUI.label(modal,Rect2(59,88,1139,38),"主推  %s    ·    概率 %d%%    /    点击翻开，再点已翻开的卡可切换试战机师。"%[library.label("pilot",_current_draw),percent],17,C,"bold")
	for i in n:
		var r:=Rect2(155+199*(i%5),143+222*(i/5),166,207.5) if n>1 else Rect2(469,136,342,427.5)
		var btn:=_btn(modal,r,"",_flip.bind(i))
		btn.name="Card"+str(i)
		_displays[i]=btn
		_face(i,false)
	_btn(modal,Rect2(58,614,215,61),"单抽",_deal.bind(1),false,19)
	_btn(modal,Rect2(285,614,223,61),"十连",_deal.bind(10),false,19)
	_btn(modal,Rect2(827,614,392,61),"翻开一张卡试战",_enter,true,19).name="TestPilot"
	modal.get_node("TestPilot").disabled=true
	if n>1:
		_btn(modal,Rect2(529,614,272,61),"翻开其余  ·  %d"%n,_flip_rest,false,18).name="OtherCards"
		ArtUI.label(modal,Rect2(862,84,358,38),"免费试抽    ·    不写入图鉴",16,D,"bold",RIGHT)
	else:
		ArtUI.label(modal,Rect2(517,616,299,56),"免费试抽    ·    不写入图鉴",16,D,"bold",MID)

func _exit_hand()->void:
	_turns.clear()
	_flipping=false
	_dismiss()

func _face(i:int,revealed:bool)->void:
	var slot:Button=_displays[i]
	ArtUI.clear(slot)
	var face:=Face.new()
	ArtUI.place(slot,face,Rect2(Vector2.ZERO,slot.size))
	face.setup(_pool_data(_hand[i]),"standard",revealed)

func _flip(i:int)->void:
	if _turns.has(i): return
	_last_tap=i
	if _opened.has(i):
		_update_hand()
		return
	var slot:Button=_displays[i]
	var small:=_hand.size()>1
	var turn:=Turn.new()
	_turns[i]=turn
	var host:Control=slot if small else modal
	slot.get_child(0).hide()
	host.add_child(turn)
	turn.completed.connect(_revealed.bind(i))
	turn.begin(_pool_data(_hand[i]),"standard",Rect2(Vector2.ZERO,slot.size) if small else slot.get_global_rect(),small)
	_update_hand()

func _revealed(i:int)->void:
	_turns.erase(i)
	_opened[i]=true
	_face(i,true)
	_update_hand()

func _flip_rest()->void:

	for index in _hand.size():
		if not _opened.has(index) and not _turns.has(index):
			if _last_tap<0: _last_tap=index
			_opened[index]=true
			_face(index,true)
			var target:Control=_displays[index].get_child(0)
			target.pivot_offset=target.size*.5
			target.scale.x=.06
			var anim:=target.create_tween()
			anim.tween_property(target,"scale:x",1.,.2).set_delay(.025*index)
	_update_hand()

func _update_hand()->void:
	_flipping=not _turns.is_empty()
	var left:=_hand.size()-_opened.size()-_turns.size()
	if _hand.size()>1:
		var rest:Button=modal.get_node("OtherCards")
		rest.text="翻开其余  ·  %d"%left if left else ("翻开中" if _flipping else "全部翻开")
		rest.disabled=left==0
	for j in _opened:
		_displays[j].modulate=Color.WHITE if _last_tap==j else Color(.75,.81,.89)
	var action:Button=modal.get_node("TestPilot")
	action.disabled=_flipping or _last_tap<0
	if _opened.has(_last_tap):
		_recruit=_hand[_last_tap]
		action.text="试战    /    "+library.label("pilot",_recruit)+"    →"
	elif _flipping: action.text="翻开中"
