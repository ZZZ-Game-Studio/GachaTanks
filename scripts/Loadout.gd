class_name SortieLoadout
extends RefCounted


const PATH := "user://gacha-controls.cfg"
const AMMO_SLOTS := 9
const UTILITY_SLOTS := 4
const SKILLS := {
	"boost":    ["火箭助推", "助推", 7.0, "短暂升空，越过深沟。悬空时也可以开炮。"],
	"shield":   ["力场护盾", "护盾", 14.0, "立即获得 18 点护盾，最多叠至 40 点。"],
	"dash":     ["紧急后撤", "后撤", 6.0, "取消蓄力，向炮口的反方向快速滑行。"],
	"aps":      ["主动拦截", "拦截", 12.0, "在 4 秒内拦截第一枚靠近车体的敌弹。"],
	"bridge":   ["泡沫搭桥", "搭桥", 10.0, "填平脚下的弹坑，形成可以通行的缓坡。"],
	"flare":    ["干扰弹", "干扰", 9.0, "持续 3 秒，使逼近的敌方炮弹偏转。"],
	"repair":   ["战地急修", "急修", 18.0, "修补车体，立即恢复 12 点生命。"],
	"scan":     ["火控计算机", "火控", 8.0, "4 秒内显示目标运动预判和推荐射角。"],
	"mine":     ["伏击地雷", "布雷", 11.0, "在当前位置布雷，敌人靠近时引爆。"],
	"turbo":    ["快速复进", "复进", 12.0, "立即清除主炮开火冷却。不会补充库存。"],
	"cloak":    ["光学迷彩", "迷彩", 15.0, "隐藏目标特征，令敌人 3 秒内无法锁定。"],
	"vortex":   ["引力陷阱", "牵引", 13.0, "短时间牵引最近的敌人，打乱对方阵形。"],
	"jump": ["液压弹跳","起跳",5.0,"快速弹起，在空中可以转向开炮。"],
	"overrun": ["履带超频","超频",9.0,"4 秒内移动、加速和爬坡能力提高。"],
	"phase": ["相位穿梭","穿梭",10.0,"沿炮口朝向跃迁 195 像素，可穿过敌车和薄墙。"],
	"anchor": ["锚定装置","锚定",10.0,"5 秒内固定车体，免疫后坐与击退，减伤 35%。再按解除。"],
	"deflect": ["偏转力场","偏转",13.0,"3 秒内扭转周边敌弹的轨迹。"],
	"reactive": ["反应装甲","装甲",14.0,"抵消下一次至少造成 12 点伤害的炮击。"],
	"mirror": ["镜面护盾","反弹",16.0,"2 秒内把逼近的炮弹反射回攻击者。"],
	"wall": ["紧急筑墙","筑墙",9.0,"在炮口前方制造高墙，拦截低弧炮弹。"],
	"borer": ["地形钻机","钻机",8.0,"向前开凿短通道。动态地形中同时夯实洞壁，基岩除外。"],
	"turret": ["自动炮台","炮台",22.0,"放置炮台，在 12 秒内自行瞄准并连射。"],
	"medic": ["维修无人机","维修",24.0,"部署跟随无人机，12 秒内每 2 秒修复 3 点耐久。"],
	"twin": ["双联发射","双联",13.0,"下一发攻击追加一枚平行副弹。"],
	"powder": ["超压火药","超压",11.0,"下一发炮弹初速提高 30%，轨迹预览同步更新。"],
	"detonate": ["空中引爆","引爆",5.0,"主动引爆已发射的全部我方在途弹。"],
	"copy": ["弹药复制","复制",24.0,"下一炮不消耗库存，包括不可再生弹药。"],
	"emp": ["电磁脉冲","干扰",14.0,"近处敌人暂停瞄准和射击 3 秒。"],
	"smoke": ["烟雾发生器","烟幕",15.0,"6 秒内大幅降低敌人瞄准精度。"],
	"wind": ["风向控制","控风",13.0,"6 秒内沿炮口方向生成强顺风。"],
	"decoy": ["全息诱饵","诱饵",18.0,"在原地留下 5 秒替身，吸引敌人瞄准。"],
	"ice": ["冷冻装置","冷冻",15.0,"使附近敌人减速 5 秒并打断其移动。"],
	"radar": ["卫星侦察","侦察",11.0,"8 秒内标出所有敌军的方位、距离与剩余耐久。"],
	"airdrop": ["弹药空投","空投",25.0,"给一种未满的有限弹药补 2 发，可超过自动恢复上限。"],
	"airstrike": ["空中支援","空袭",24.0,"对最近敌人的位置进行三轮定点轰炸。"],
	"rewind": ["战术回溯","回溯",16.0,"回到 3 秒前的位置。保留当前耐久和弹药。"],
	"convert": ["能量转换","转换",10.0,"消耗 8 盾，当前所有弹种的装填进度前进 8 秒。"],
	"special":  ["驾驶员技", "专属", 16.0, "驾驶员根据底盘特性发动专属技能。"],
	"ultimate": ["饱和齐射", "齐射", 0.0, "能量蓄满时发动，下一炮追加两枚副弹。"],
}
const MODULES := {
	"auto_aps":["自动防御","每 22 秒自动拦下一颗敌弹。"],
	"armour":["防爆衬层","溅射伤害降低 25%。"],
	"rescue":["紧急弹射","每战一次抵挡致命炮击，起飞并保留 1 点耐久。"],
	"field_repair":["应急维修","每战首次低于 35% 耐久时修理 18 点。"],
	"stabilizer":["炮身稳定器","后坐与击退降低 70%。"],
	"capacitor":["预充电容","开战时终极能量达到 45%。"]
}
const CHASSIS_NAMES := {"heavy":"重型", "medium":"中型", "light":"轻型"}
const ACTIONS := {
	"left":"向左移动", "right":"向右移动", "up":"抬高炮口", "down":"压低炮口",
	"fire":"开火 / 蓄力", "cancel":"取消蓄力 / 破障", "flip":"调转炮口",
	"power_down":"降低力度", "power_up":"提高力度",
	"ammo1":"弹药 1", "ammo2":"弹药 2", "ammo3":"弹药 3", "ammo4":"弹药 4",
	"ammo5":"弹药 5", "ammo6":"弹药 6", "ammo7":"弹药 7", "ammo8":"弹药 8", "ammo9":"弹药 9",
	"skill1":"辅助 1", "skill2":"辅助 2", "skill3":"辅助 3", "skill4":"辅助 4",
	"skill5":"驾驶员技", "skill6":"终极技",
	"prev":"上一种弹药","next":"下一种弹药",
}

static func default_keys() -> Dictionary:
	return {
		"left":KEY_LEFT, "right":KEY_RIGHT, "up":KEY_UP, "down":KEY_DOWN,
		"fire":KEY_SPACE, "cancel":KEY_X, "flip":KEY_F,
		"power_down":KEY_Z, "power_up":KEY_C,
		"ammo1":KEY_1, "ammo2":KEY_2, "ammo3":KEY_3, "ammo4":KEY_4, "ammo5":KEY_5,
		"ammo6":KEY_6, "ammo7":KEY_7, "ammo8":KEY_8, "ammo9":KEY_9,
		"skill1":KEY_Q, "skill2":KEY_W, "skill3":KEY_E, "skill4":KEY_R,
		"skill5":KEY_A, "skill6":KEY_S,
		"prev":KEY_D,"next":KEY_G,
	}


static func key_label(code:int) -> String:
	match code:
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_SPACE: return "空格"
		KEY_ESCAPE: return "Esc"
		KEY_ENTER: return "回车"
		KEY_BACKSPACE: return "退格"
	return OS.get_keycode_string(code).trim_prefix("Kp ")


static func default_skills() -> Array[String]:
	return ["boost", "shield", "dash", "aps", "special", "ultimate"]


static func skill(id:String) -> Dictionary:
	var values:Array = SKILLS.get(id, ["未装备", "空", 0.0, "请选择一项辅助技能。"])
	return {"name":values[0], "short":values[1], "cd":values[2], "desc":values[3]}


static func driver_skill(pilot:Dictionary,ultimate := false) -> Dictionary:
	var kit:String = pilot.get("kit","lab")
	if ultimate:
		var titles := {"lab":["天穹裁决","裁决","对最近目标降下三发轨道炮。"],"control":["棱镜风暴","棱镜","发射三枚自动追踪的星弹。"],"spark":["万花齐放","齐放","下一炮向两侧追加六枚副弹。"],"grove":["古树壁垒","壁垒","恢复 25 耐久，获得 30 护盾并立起反射屏障。"],"rush":["闪电突袭","突袭","6 秒内极速开炮，移动加速并立刻完成当前冷却。"],"splash":["潮汐涌动","潮汐","向交战范围内敌人发射水弹并施加减速。"]}
		var spec:Array = titles.get(kit,titles.lab)
		return {"name":spec[0],"short":spec[1],"cd":0.0,"desc":spec[2]}
	var info := special(chassis(pilot))
	match kit:
		"control": info.merge({"name":"星图校准","short":"校准","desc":"开启火控和主动拦截各 6 秒。"},true)
		"spark": info.merge({"name":"电弧过载","short":"过载","desc":"下一炮获得双联发射和超压火药。"},true)
		"grove": info.merge({"name":"生机护航","short":"生机","desc":"部署维修无人机并立即获得 14 护盾。"},true)
	return info


static func special(frame:String) -> Dictionary:
	var info := skill("special")
	match frame:
		"heavy":
			info.merge({"name":"堡垒装甲", "short":"堡垒", "desc":"开启强化装甲，5 秒内受到的伤害降低 60%。"}, true)
		"medium":
			info.merge({"name":"应急补给", "short":"补给", "desc":"获得 12 点护盾，同时恢复 8 点生命。"}, true)
		"light":
			info.merge({"name":"疾风速射", "short":"速射", "desc":"进入速射状态，持续 3 秒。"}, true)
	return info


static func chassis(pilot:Dictionary) -> String:

	match str(pilot.get("kit","")):
		"rush", "spark": return "light"
		"lab", "grove": return "heavy"
	return "medium"


static func cooldown(shell_id:String) -> float:
	return float(Arsenal.base(shell_id).fire_cd)


static func read_preferences() -> ConfigFile:
	var file := ConfigFile.new()
	if FileAccess.file_exists(PATH) and file.load(PATH) != OK:
		file.clear()
	return file


static func use_touch(file:ConfigFile)->bool:
	return bool(file.get_value("device","touch",DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")))

static func dynamic_terrain(file:ConfigFile) -> bool:
	return bool(file.get_value("device","live_soil",false))


static func read_keys(file:ConfigFile) -> Dictionary:
	var saved:Variant = file.get_value("keyboard","bindings",{})
	var values := default_keys()
	if saved is not Dictionary:
		return values
	var used:Array[int] = []
	for action in values:
		var code:Variant = saved.get(action,values[action])
		if code is not int or code <= 0 or code == KEY_ESCAPE or code in used:
			return default_keys()
		values[action] = code
		used.append(code)
	return values


static func bind_key(bindings:Dictionary, action:String, code:int) -> bool:
	if not bindings.has(action) or code in [KEY_ESCAPE, KEY_NONE, KEY_UNKNOWN]:
		return false
	var other:Variant = bindings.find_key(code)
	if other != null:
		bindings[other] = bindings[action]
	bindings[action] = code
	return true


static func put_item(slots:Array, index:int, id:String) -> void:
	if index < 0 or index >= slots.size():
		return
	var other := slots.find(id)
	if not id.is_empty() and other != -1:
		slots[other] = slots[index]
	slots[index] = id


static func normalize_ammo(raw:Array, available:Array) -> Array[String]:
	var slots:Array[String] = []
	for i in AMMO_SLOTS:
		var id := str(raw[i]) if i < raw.size() else ""
		slots.append(id if id in available and id not in slots else "")
	if slots.count("") == AMMO_SLOTS:
		slots[0] = "pop"
	return slots


static func normalize_skills(raw:Array) -> Array[String]:
	var slots := default_skills()
	for i in mini(UTILITY_SLOTS,raw.size()):
		var id := str(raw[i])
		if id == "" or (id in SKILLS and id not in ["special","ultimate"]):
			put_item(slots,i,id)
	return slots


static func trim_ammo(slots:Array) -> Array[String]:
	var compact:Array[String] = []
	compact.assign(slots)
	while not compact.is_empty() and compact.back() == "":
		compact.pop_back()
	return compact


static func armory(st:GameProfileStore, reg:GameDataRegistry, pid:String, local:bool) -> Array[String]:
	var ids:Array[String] = []
	var p := reg.get_pilot(pid)
	var ex := ArtUI.exclusive_id(p)
	if not ex.is_empty() and (local or st.owns_exclusive_weapon(pid)):
		ids.append(ex)
	var sig := str(p.get("built_in_signature",{}).get("id",""))
	if not sig.is_empty():
		ids.append(sig)
	for shell in reg.shells:
		ids.append(str(shell.id))
	return ids


static func kit_section(pid:String, seat:int = -1) -> String:
	return ("solo." if seat < 0 else "local%d." % seat) + pid


static func active_frame(st:GameProfileStore, p:Dictionary, file:ConfigFile, seat:int = -1) -> String:
	var fallback := chassis(p)
	if seat < 0 and st.constellation_rank(p.id) < 1:
		return fallback
	var value:String = file.get_value(kit_section(p.id,seat),"frame",fallback) if seat >= 0 else str(st.profile.frames.get(p.id,fallback))
	return value if value in CHASSIS_NAMES else fallback


static func kit(st:GameProfileStore, reg:GameDataRegistry, pid:String, file:ConfigFile, seat:int = -1, reset:bool = false, frame_id:String = "") -> Dictionary:
	var p := reg.get_pilot(pid)
	var local := seat >= 0
	var frame := frame_id if frame_id in CHASSIS_NAMES else active_frame(st,p,file,seat)
	var rank := 0 if local else st.constellation_rank(pid)
	if not local and rank < 1:
		frame = chassis(p)
	var section := kit_section(pid,seat) + "." + frame
	var ids := armory(st,reg,pid,local)
	var raw:Array = p.get("shell_ids",[]).duplicate() if local else st.get_pilot_loadout(pid).duplicate()
	var ex := ArtUI.exclusive_id(p)
	var sig := str(p.get("built_in_signature",{}).get("id",""))
	if sig in ids and p.get("signature_shell","") in raw:
		raw[raw.find(p.signature_shell)] = sig
	if ex in ids and (local or st.is_exclusive_weapon_active(pid)) and ex not in raw:
		raw.append(ex)
	var skills:Array = default_skills()
	var modules := ["",""]
	var saved:Dictionary = {}
	if not reset:
		if local:
			for field in ["ammo","skills","modules"]:
				if file.has_section_key(section,field):
					saved[field] = file.get_value(section,field)
		elif st.profile.sorties.get(section) is Dictionary:
			saved = st.profile.sorties[section]
	if saved.get("ammo") is Array:
		raw = saved.ammo
	if saved.get("skills") is Array:
		skills = saved.skills
	if saved.get("modules") is Array:
		for i in mini(2,saved.modules.size()):
			if saved.modules[i] in MODULES:
				put_item(modules,i,saved.modules[i])
	var config := {
		"pid":pid,"section":section,"ids":ids,"frame":frame,"rank":rank,
		"ammo":normalize_ammo(raw,ids),"skills":normalize_skills(skills),"modules":modules,
	}

	if saved.is_empty():
		for i in range(AMMO_SLOTS-1,0,-1):
			if Arsenal.cost(config,local) <= Arsenal.capacity(frame,rank):
				break
			config.ammo[i] = ""
	return config


static func saved_ammo(st:GameProfileStore, reg:GameDataRegistry, pid:String) -> Array[String]:
	return trim_ammo(kit(st,reg,pid,read_preferences()).ammo)


static func shell_info(reg:GameDataRegistry, pilot:Dictionary, id:String) -> Dictionary:
	if id.begins_with("sig_"):
		if id != "sig_" + str(pilot.id):
			return {}
		var built_in:Dictionary = pilot.built_in_signature.duplicate()
		built_in.name = reg.art_data[pilot.id].builtin
		var base := reg.get_shell(str(pilot.signature_shell))
		built_in.description = "驾驶员专属 · " + str(base.get("description",""))
		return built_in
	return reg.get_weapon(id) if id.begins_with("ex_") else reg.get_shell(id)


static func shell_icon(reg:GameDataRegistry, pilot:Dictionary, id:String) -> Texture2D:
	if id.begins_with("ex_"):
		return reg.load_texture(str(reg.get_weapon(id).get("icon","")))
	if id.is_empty():
		return null
	return ArtUI.tex("ammo",str(pilot.get("signature_shell","pop")) if id.begins_with("sig_") else id)


static var _cutout:ShaderMaterial

static func shell_image(host:Node, rect:Rect2, reg:GameDataRegistry, pilot:Dictionary, id:String) -> TextureRect:
	var image := ArtUI.image(host,rect,shell_icon(reg,pilot,id))
	if not _cutout:
		_cutout = ShaderMaterial.new()
		_cutout.shader = preload("res://assets/art/upgrade_icon.gdshader")
	image.material = _cutout
	return image
