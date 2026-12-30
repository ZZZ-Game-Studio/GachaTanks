class_name CommunityCatalog
extends RefCounted


const FORMAT:="gt-kit-1"
const PATH:="user://community.json"
const LIMIT:=180
const MAX_BYTES:=12*1024*1024
const Media=preload("res://scripts/CommunityMedia.gd")
const MAX_IMAGE:=Media.MAX_BYTES
const HEIGHTS:=65
const TYPES:={"run":"无尽路线","stage":"关卡","enemy":"敌人","ammo":"弹药","pilot":"机师","upgrade":"强化","pool":"卡池"}
const TIPS:={
	"run":"关卡按顺序出场。可反复加入同一关，再选每波胜利后的强化。",
	"stage":"按顺序放置敌人。有首领时请选择歼灭。未手绘时按种子生成地形。",
	"enemy":"射后等待设为 0 时沿用默认节奏。敌人使用无限弹仓，瞄准另计。",
	"ammo":"继承原型效果。伤害按单次命中计算，装填设为 0 时不自动补充。",
	"pilot":"自选四个辅助技能，未填的槽位自动补齐。专属技、终极技和动作继承原型。",
	"upgrade":"每选一次叠加一层。将它放入路线的强化池，就能在波间选取。",
	"pool":"首位为主推机师，其余均分剩下的概率。独立试抽，不消耗招募券。"
}
const EFFECTS:={"damage":"炮弹伤害 +%","hull":"耐久上限 +点","shield":"每波护盾 +点","reload":"开火间隔 −%","skill":"技能冷却 −%","speed":"移动速度 +%","heal":"每波维修 +点","fan":"副弹数量 +枚","fan_power":"副弹伤害 +点"}
const STRIKES:={"wave":"随波次轮换","inferno":"燃烧空袭","frost":"冰冻空袭","sandstar":"落沙空袭","off":"关闭空袭"}
const OPTIONS:={"loop":{"forever":"无限循环","once":"打完结算"},"goal":{"battle":"歼灭","cache":"地下秘库","rescue":"补给阵地","elite":"精英截击"},"supply":{"stock":"有限弹仓","free":"无限弹药"}}


const FIELDS:={
	"run":[["stages","关卡顺序","stage",[],20],["upgrades","强化池","upgrade",[],80],["pilot","首发机师","pilot","kugong"],["ammo","自选弹药","ammo",[],9],["drive","战术核心","drive","cinder"],["loop","通关方式","loop","forever"],["growth","每波敌方耐久 +%","number",8,0,100]],
	"stage":[["map","战场","map","neon"],["enemies","敌人顺序","enemy",[],4],["goal","任务","goal","battle"],["seed","地形种子","number",818,1,999999],["surface","绘制地形","terrain",[]],["backdrop","自选背景","image",""]],
	"enemy":[["role","作战方式","role","tank"],["base","外观原型","base_pilot","algebra"],["round","主炮弹种","ammo","pop"],["hp","耐久","number",68,1,9999],["shield","护盾","number",4,0,999],["power","火力 %","number",65,5,500],["pace","移动速度 %","number",100,10,300],["body","车体贴图","image",""],["interval","射后等待（秒）","number",0.,0.,30.,.1],["strike","首领空袭","strike","wave"],["portrait","敌方肖像","image",""]],
	"pilot":[["base","机师原型","base_pilot","kugong"],["frame","底盘","frame","medium"],["ammo","随车弹药","ammo",[],9],["hp","耐久","number",120,1,9999],["shield","护盾","number",8,0,999],["power","火力 %","number",100,5,500],["portrait","机师肖像","image",""],["body","车体贴图","image",""],["skills","辅助技能","skill",[],4]],
	"ammo":[["base","弹药原型","base_ammo","gum"],["damage","伤害","number",36,0,999],["radius","爆破半径","number",9,1,38],["speed","初速 %","number",100,35,200],["gravity","重力 %","number",100,20,240],["gate","开火间隔（秒）","number",1.8,.3,30.,.1],["supply","弹仓","supply","stock"],["initial","初始弹数","number",5,1,99],["refill","装填（秒）","number",4.,0.,60.,.1],["limit","恢复上限","number",5,1,99],["body","弹体贴图","image",""]],
	"upgrade":[["effect","强化效果","effect","damage"],["value","每层增量","number",15,1,200],["cap","最多叠加","number",3,1,20],["icon","图标原型","base_ammo","star"],["body","自选图标","image",""]],
	"pool":[["roster","入池机师","pilot",[],40],["chance","主推概率 %","number",50,0,100],["portrait","卡背图","image",""]]
}
var reg:GameDataRegistry
var path:String
var records:Dictionary={}
var error:=""
var _seq:=0
var media:=Media.new()
var _base:Dictionary={}

func _init(data:GameDataRegistry,location:=PATH)->void:
	reg=data
	path=location
	for k in ["base_pilot","base_ammo","map","drive","upgrade","skill"]:
		_base[k]={}
	for id in SortieLoadout.SKILLS:
		if id not in ["special","ultimate"]: _base.skill[id]=SortieLoadout.skill(id).name
	for p in reg.pilots: _base.base_pilot[p.id]=p.name
	for a in reg.shells: _base.base_ammo[a.id]=a.name
	for m in reg.maps: _base.map[m.id]=m.name
	for id in EndlessRules.UPGRADES:
		if id not in ["weight","rig"]: _base.upgrade[id]=EndlessRules.UPGRADES[id].name
	for id in EndlessRules.DRIVES: _base.drive[id]=EndlessRules.DRIVES[id].name
	_base.merge({"role":Frontier.ROLES,"frame":SortieLoadout.CHASSIS_NAMES,"effect":EFFECTS,"enemy":Frontier.ROLES,"pilot":_base.base_pilot,"ammo":_base.base_ammo})
	_base.merge(OPTIONS)
	_base["strike"]=STRIKES

func fresh(kind:String)->Dictionary:
	var d:={"kind":kind,"name":"新"+str(TYPES[kind])}
	for field in FIELDS[kind]:
		d[field[0]]=[] if field[3] is Array else field[3]
	return d

func choices(kind:String)->Dictionary:
	var result:={}
	for id in records:
		if records[id].kind==kind: result[id]="★ "+str(records[id].name)
	result.merge(_base.get(kind,{}))
	return result

func label(kind:String,id:String)->String:
	if records.has(id): return records[id].name
	return _base.get(kind,{}).get(id,"默认")

func _fail(why:String)->bool:
	error=why
	return false

static func _valid_id(id:String)->bool:
	return id.begins_with("@") and id.length()<=12 and id.substr(1).is_valid_identifier()

func uid(reserved:Dictionary={})->String:
	while true:
		_seq+=1
		var value:="@u"+str(_seq)
		if not records.has(value) and not reserved.has(value): return value
	return ""

func picture(d:Dictionary,key:String)->Texture2D:
	return media.describe(d.get(key,"")).get("texture")

static func image_slots(kind:String)->Array[String]:
	var slots:Array[String]=[]
	for f in FIELDS[kind]:
		if f[2]=="image": slots.append(f[0])
	return slots


func scenery(level:Dictionary)->Array[Texture2D]:
	var layers:Array[Texture2D]=[]
	var custom:=media.describe(level.get("backdrop",""))
	if custom.get("transparent",true):
		layers.append(ArtUI.landscape(level.get("map","neon")))
	if custom.has("texture"): layers.append(custom.texture)
	return layers

func _reference(kind:String,id:Variant,db:Dictionary)->bool:
	if id is not String: return false
	if _base.get(kind,{}).has(id): return true
	return db.has(id) and (db[id] is Dictionary) and db[id].get("kind")==kind

func _number(value:Variant,a:float,z:float,integer:=true)->bool:
	if value is not float and value is not int: return false
	return is_finite(value) and value>=a and value<=z and (not integer or value==floorf(value))

func _validate(id:String,db:Dictionary)->bool:
	var rec:Variant=db[id]
	if not _valid_id(id) or rec is not Dictionary or not TYPES.has(rec.get("kind")):
		return _fail("作品编号或类别无效")
	var title:Variant=rec.get("name")
	if title is not String or title.strip_edges().is_empty() or title.length()>20 or title!=title.strip_edges(true,true):
		return _fail("请填写 1 至 20 个字的名称，去掉首尾空格")
	for character in title:
		if character.unicode_at(0)<32: return _fail("名称不能换行")
	var schema:Array=FIELDS[rec.kind]
	var allowed:=["kind","name"]
	for f in schema:
		var field:String=f[0]
		var kind:String=f[2]
		allowed.append(field)
		if not rec.has(field): rec[field]=[] if f[3] is Array else f[3]
		var v:Variant=rec[field]
		var bad:="请检查「%s」的%s"%[title,f[1]]
		if kind=="number":
			if not _number(v,f[4],f[5],f.size()==6): return _fail(bad)
			rec[field]=int(v) if f.size()==6 else float(v)
		elif kind=="image":
			if v is not String or v.length()>1400000: return _fail(bad)
		elif kind=="terrain":
			if v is not Array or (v.size()!=0 and v.size()!=HEIGHTS): return _fail(bad)
			for n in v:
				if not _number(n,264,536): return _fail(bad)
		elif f[3] is Array:
			if v is not Array or v.size()>f[4]: return _fail(bad)
			var seen:={}
			for ref in v:
				if not _reference(kind,ref,db): return _fail(bad+"，引用的作品不存在")
				if kind not in ["stage","enemy"] and seen.has(ref): return _fail(bad+"，有重复项")
				seen[ref]=true
		elif not _reference(kind,v,db):
			return _fail(bad+"，引用的作品不存在")
	for key in rec:
		if key not in allowed: return _fail("不支持的字段，请使用游戏导出的作品包")
	if rec.kind=="stage":
		var issue:=stage_issue(rec,db)
		if issue!="": return _fail(issue)
	return true

static func stage_issue(stage:Dictionary,db:Dictionary)->String:
	var leaders:=0
	for enemy in stage.enemies:
		if db.get(enemy,{}).get("role",enemy)=="boss": leaders+=1
	if leaders>1: return "「%s」只能有一位首领"%stage.name
	if leaders and stage.goal!="battle": return "「%s」有首领，任务须改为歼灭"%stage.name
	return ""

func promotion_issue(id:String,enemy:Dictionary)->String:
	if not id or enemy.role!="boss": return ""
	var pending:=records.duplicate()
	pending[id]=enemy
	for level in records.values():
		if level.kind!="stage" or not id in level.enemies: continue
		var issue:=stage_issue(level,pending)
		if issue!="": return issue+"。可点「另存一份」单独试战。"
	return ""

func _validate_all(db:Dictionary,check_pictures:=true)->bool:
	if db.size()>LIMIT: return _fail("作品库已满，最多 %d 项"%LIMIT)
	for id in db:
		if id is not String: return _fail("作品编号无效")
		if not _validate(id,db): return false
	return not check_pictures or _media_budget(db)

func _parse(raw:String,share:bool)->Dictionary:
	if raw.to_utf8_buffer().size()>MAX_BYTES:
		_fail("文件过大，限 12 MB")
		return {}
	var json:=JSON.new()
	if json.parse(raw)!=OK or json.data is not Dictionary:
		_fail("无法读取 JSON，请检查作品包")
		return {}
	var pack:Dictionary=json.data
	if pack.size()!=(3 if share else 2) or pack.get("format")!=FORMAT or pack.get("items") is not Dictionary:
		_fail("文件格式不符，需要氪金坦克社区作品包")
		return {}
	if share and (pack.get("root") is not String or not pack.items.has(pack.root)):
		_fail("没有找到主作品")
		return {}
	if not _validate_all(pack.items): return {}
	return pack

func open()->bool:
	error=""
	if not FileAccess.file_exists(path): return true
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>MAX_BYTES: return _fail("作品库文件无法读取")
	var pack:=_parse(file.get_as_text(),false)
	if not pack: return false
	records=pack.items
	return true

func _media_budget(db:Dictionary)->bool:
	var assets:={}
	var total:=0
	for rec in db.values():
		for field in image_slots(rec.kind):
			var v:String=rec.get(field,"")
			if not v or assets.has(v): continue
			assets[v]=true
			var pixels:=media.pixels(v)
			if pixels==0: return _fail("「%s」    /    %s"%[rec.name,media.error])
			total+=pixels
			if total>Media.MAX_PIXELS: return _fail("解码后素材超过 1600 万像素，请缩小图片或减少帧数")
	media.retain(assets)
	return true

func _commit(next:Dictionary)->bool:
	if not _media_budget(next): return false
	var text:=JSON.stringify({"format":FORMAT,"items":next})
	if text.to_utf8_buffer().size()>MAX_BYTES: return _fail("作品库超过 12 MB，请先导出并移除部分作品")
	var file:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return _fail("作品库无法写入")
	var success:=file.store_string(text)
	file.flush()
	success=success and file.get_error()==OK
	file.close()
	if not success or DirAccess.rename_absolute(path+".tmp",path)!=OK: return _fail("写入失败，原作品库已保留")
	records=next
	return true

func save(id:String,draft:Dictionary)->String:
	error=""
	var target:=uid() if id=="" else id
	var next:=records.duplicate(true)
	next[target]=draft.duplicate(true)
	if not _validate_all(next,false) or not _commit(next): return ""
	return target

func refs(d:Dictionary)->Array:
	var result:=[]
	for field in FIELDS[d.kind]:
		if field[2] not in TYPES: continue
		var v:Variant=d[field[0]]
		for id:String in (v if v is Array else [v]):
			if id.begins_with("@") and id not in result: result.append(id)
	return result

func remove(id:String)->bool:
	error=""
	for other in records:
		if id in refs(records[other]): return _fail("「%s」仍在引用它，请先修改该作品"%records[other].name)
	var next:=records.duplicate()
	if not next.erase(id): return _fail("没有找到作品")
	return _commit(next)

func _closure(db:Dictionary,id:String)->Dictionary:
	var result:={}
	var queue:=[id]
	while queue:
		var at:String=queue.pop_back()
		if result.has(at): continue
		result[at]=db[at]
		queue.append_array(refs(db[at]))
	return result

func export_item(id:String)->String:
	error=""
	if not records.has(id):
		_fail("请先保存作品")
		return ""
	var out:=JSON.stringify({"format":FORMAT,"root":id,"items":_closure(records,id)},"\t")
	if out.to_utf8_buffer().size()>MAX_BYTES:
		out=JSON.stringify({"format":FORMAT,"root":id,"items":_closure(records,id)})
	if out.to_utf8_buffer().size()>MAX_BYTES:
		_fail("作品包超过 12 MB")
		return ""
	return out

func import_item(text:String)->String:
	error=""
	var pack:=_parse(text,true)
	if not pack: return ""
	var items:Dictionary=pack.items
	if _closure(items,pack.root).size()!=items.size():
		_fail("作品包包含无关项目")
		return ""
	return _insert(items,pack.root)


func insert_sample(items:Dictionary,primary:String)->String:
	error=""
	var copy:=items.duplicate(true)
	if not copy.has(primary) or not _validate_all(copy): return ""
	return _insert(copy,primary)

func _insert(items:Dictionary,primary:String)->String:
	var mapping:={}
	var next:=records.duplicate(true)
	for key in items:
		mapping[key]=uid(next)
		next[mapping[key]]=items[key]
	for source in items.values():
		for f in FIELDS[source.kind]:
			if f[2] not in TYPES: continue
			var v:Variant=source[f[0]]
			if v is Array:
				for i in v.size(): v[i]=mapping.get(v[i],v[i])
			else: source[f[0]]=mapping.get(v,v)
	if not _validate_all(next,false) or not _commit(next): return ""
	return mapping[primary]
