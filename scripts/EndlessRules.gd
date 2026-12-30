class_name EndlessRules
extends RefCounted


const ROUTE := ["neon", "rain", "marsh", "quarry", "ice", "workshop", "mesa", "ruins"]


const DRIVES := {
	"cinder":{"name":"赤焰齐射","icon":"inferno","tint":"#ff9874","detail":"每三炮追加两枚燃烧弹，分叉覆盖落点两侧。","evolve":"firefan","plus":"heat"},
	"tide":{"name":"潮汐电弧","icon":"chain","tint":"#74dcff","detail":"每两炮追加水弹，浸湿目标 4 秒。追击湿身目标附加 8 点电伤。","evolve":"overload","plus":"icelink"},
	"ore":{"name":"掘进工厂","icon":"drill","tint":"#ffda86","detail":"每挖掉 900 格地形获得 6 点护盾，每炮至多触发一次。","evolve":"seismic","plus":"sorter"}
}
const PATHS := {
	"start":{"name":"侦察先遣","tip":"炸开蓝色信标下的藏箱，回收 18 废铁。","color":"#72e7ef"},
	"rescue":{"name":"补给阵地","tip":"胜利后额外维修 20 点耐久。","color":"#93edbd"},
	"cache":{"name":"地下秘库","tip":"两处藏箱，各值 18 废铁。任开一箱，本波可免费刷新一次。","color":"#79dfff"},
	"elite":{"name":"精英截击","tip":"先锋强化装甲。获胜额外回收 30 废铁，优先出现传奇改造。","color":"#ff996c"},
	"boss":{"name":"首领来袭","tip":"拆舱解除减伤，半血开盾反击 2.8 秒。","color":"#ff7b77"}
}
const BOSSES := [
	{"name":"赤潮号","map":"mesa","shell":"inferno","tint":"#ff8960","hint":"燃烧弹会点燃地面，离开预警区。"},
	{"name":"凛冬号","map":"ice","shell":"frost","tint":"#83defd","hint":"冰弹减速并筑起冰墙，提前换位。"},
	{"name":"沉沙号","map":"quarry","shell":"sandstar","tint":"#ffd67c","hint":"落沙会封堵进气口，按住方向开火自救。"}
]
const UPGRADES := {
	"firefan":{"name":"流星火幕","text":"每次触发赤焰齐射时，再向两翼各发射一枚燃烧弹。","icon":"comet","cap":1},
	"heat":{"name":"余烬回收","text":"命中着火敌人主炮冷却减 0.6 秒，每轮齐射限一次。","icon":"flare","cap":1},
	"overload":{"name":"连锁放电","text":"电伤升至 14，跳向 420 像素内另一敌人造成 10 点伤害。","icon":"pixel","cap":1},
	"icelink":{"name":"急冻电极","text":"触发浸水电伤时，目标履带结霜，减速 2 秒。","icon":"frost","cap":1},
	"seismic":{"name":"余震引信","text":"产盾后 0.4 秒，落点余震造成 14 点范围伤害。","icon":"bunker","cap":1},
	"sorter":{"name":"磁力分选","text":"每次掘进工厂产盾时，回收 4 废铁，每波最多回收 20。","icon":"checksum","cap":1},
	"charge": {"name":"高能装药", "text":"所有炮弹伤害提高 10%。", "icon":"inferno", "cap":5},
	"hull": {"name":"复合装甲板", "text":"耐久上限增加 16，立即恢复 16 点耐久。", "icon":"bunker", "cap":4},
	"screen": {"name":"波形护盾器", "text":"每波开始时额外获得 8 点护盾。", "icon":"foamstack", "cap":3},
	"feeder": {"name":"双路供弹机", "text":"开火冷却时间缩短 8%。", "icon":"rail", "cap":3},
	"circuit": {"name":"并联冷却泵", "text":"技能冷却时间缩短 8%。", "icon":"emp", "cap":3},
	"rack": {"name":"扩容弹架", "text":"有限弹容量增加 1，每波额外补给 1 发。", "icon":"cluster", "cap":2},
	"field_kit": {"name":"随车修理班", "text":"此后每次获胜，额外恢复 5 点耐久。", "icon":"pad", "cap":2},
	"double_boost": {"name":"二级推进器", "text":"火箭助推可再发动一次。整备时记得带上火箭助推。", "icon":"comet", "cap":1},
	"hit_boost": {"name":"脉冲回流", "text":"命中敌人时，火箭助推冷却缩短 2 秒。每秒至多触发一次。", "icon":"airburst", "cap":1},
	"reflect": {"name":"反射棱镜", "text":"护盾吸收的伤害有 35% 反弹给攻击者。可搭配力场护盾。", "icon":"mirror", "cap":1},
	"siphon": {"name":"汲能炮管", "text":"对敌造成伤害时，按实际伤害的 6% 恢复耐久。", "icon":"vortex", "cap":1},
	"refill": {"name":"快速装填线", "text":"弹仓自动恢复一发所需的时间缩短 12%。", "icon":"roller", "cap":3},
	"expansion": {"name":"后备弹架", "text":"可再生弹种的自动恢复上限增加 1，最多至容量上限。", "icon":"star", "cap":2},
	"weight": {"name":"承重悬架", "text":"整备载重上限增加 10。", "icon":"anchor", "cap":5},
	"tracks": {"name":"越野履带", "text":"行进速度提高 12%，受到的击退降低 15%。", "icon":"spring", "cap":3},
	"rig": {"name":"轻量化弹体", "text":"所有弹种的装备重量降低 20%，向上取整。", "icon":"kite", "cap":1},
	"dual": {"name":"双联炮塔", "text":"每次射击都额外发射一枚副弹，副弹不占库存。", "icon":"prism", "cap":1},
	"factory": {"name":"移动兵工厂", "text":"原本只能补给的弹药也能自动装填。每 50 秒恢复一发，上限 1。", "icon":"drill", "cap":1},
	"barrage": {"name":"弹幕中枢", "text":"每炮追加 6 枚免费扇形副弹。单枚伤害随弹种基础间隔提高，最高 15。", "icon":"glitter", "cap":1},
	"surge": {"name":"相位充能", "text":"每次成功取消蓄力后引擎超频 2 秒，6 秒内只触发一次。", "icon":"phase", "cap":1},
	"kinetic": {"name":"动能回收", "text":"撞击敌车造成的伤害翻倍，并立刻恢复 12 点护盾。", "icon":"ricochet3", "cap":1},
	"repair": {"name":"应急抢修", "text":"立即恢复 36 点耐久。下一波额外获得 12 点护盾。", "icon":"garden", "cap":0},
	"burst": {"name":"过载弹仓", "text":"下一波炮弹伤害提高 38%，额外获得 10 点护盾。", "icon":"meteor", "cap":0},
	"rush": {"name":"速射协议", "text":"下一波开火冷却缩短 25%，每种有限弹药多带 1 发。", "icon":"shotgun", "cap":0},
	"guard": {"name":"前线掩护", "text":"下一波额外获得 24 点护盾，技能冷却时间缩短 20%。", "icon":"foam", "cap":0},
}
const BASIC := ["charge", "hull", "screen", "feeder", "circuit", "rack", "field_kit", "refill", "expansion", "weight", "tracks"]
const CORES := ["double_boost", "hit_boost", "reflect", "siphon", "rig", "dual", "surge", "kinetic"]
const LEGENDS := ["factory","barrage"]
const SUPPLIES := ["burst", "rush", "guard"]


static func paths(wave:int)->Array:
	match posmod(wave,5):
		0: return ["boss"]
		1: return ["start"] if wave==1 else ["cache","rescue"]
		2: return ["rescue","cache"]
		3: return ["cache","elite"]
		_: return ["rescue","elite"]

static func boss_spec(wave:int)->Dictionary:
	return BOSSES[posmod(maxi(1,wave/5)-1,BOSSES.size())]

static func route(run:Dictionary, wave:=-1)->String:
	var n:=int(run.get("wave",1)) if wave<1 else wave
	var opts:=paths(n)
	var id:=str(run.get("route",""))
	return id if n==int(run.get("wave",1)) and id in opts else opts[0]

static func landscape(run:Dictionary, wave:int, path:="")->String:
	var id:=route(run,wave) if path.is_empty() else path
	if id=="boss":
		return boss_spec(wave).map
	if wave==1:
		return "neon"
	var offset:=posmod(int(run.get("seed",0)),ROUTE.size())
	return ROUTE[posmod(offset+wave*3+paths(wave).find(id)*4,ROUTE.size())]

static func drive(run:Dictionary)->String:
	var key:=str(run.get("drive","cinder"))
	return key if DRIVES.has(key) else "cinder"

static func plan(run:Dictionary)->Dictionary:
	var wave:=int(run.wave)
	var path:=route(run)
	var core:=drive(run)
	var info:Dictionary=DRIVES[core]
	var ranks:Dictionary=run.get("ranks",{})
	return {"drive":core,"path":path,"map":landscape(run,wave),
		"boss":boss_spec(wave) if has_boss(wave) else {},
		"repair":repair_budget(wave,path,ranks),
		"evolve":ranks.has(info.evolve),"plus":ranks.has(info.plus),
		"seed":posmod(int(run.seed)+wave*193+paths(wave).find(path)*313,2147483647)}

static func new_run(pilot: Dictionary, best: int, frame_id := "",drive_id:="cinder") -> Dictionary:
	if frame_id not in SortieLoadout.CHASSIS_NAMES:
		frame_id = SortieLoadout.chassis(pilot)
	var hp := Arsenal.max_hp(frame_id)
	return {
		"frame":frame_id, "scrap":int(Arsenal.rules().starting_scrap),
		"stock":{}, "clocks":{}, "rerolls":0, "purchases":0,
		"active":true, "pilot_id":str(pilot.get("id", "kugong")),
		"wave":1, "best_wave":best, "hp":hp, "max_hp":hp,
		"shield":0, "dmg_bonus":0.0, "ranks":{}, "relics":[], "perks":[],
		"pending_draft":false, "draft_options":[], "seed":randi(), "supply":"",
		"nuke_wave":0,"drive":drive_id if DRIVES.has(drive_id) else "cinder","route":"start","free_rerolls":0,
		"vaults":0,"last_vaults":0,"last_scrap":0,"cleared":[],"ore":0,"salvo_clock":0,
	}


static func enemy_count(wave: int) -> int:
	return 1 + mini(3, floori(wave * 0.5))


static func has_boss(wave: int) -> bool:
	return wave % 5 == 0


static func map_id(wave: int) -> String:
	return ROUTE[(wave - 1) % ROUTE.size()]


static func reward(wave: int) -> int:
	return 45 + 10 * wave + (45 if has_boss(wave) else 0)


static func modifiers(run: Dictionary) -> Dictionary:
	var wave := maxi(1, int(run.get("wave", 1)))
	var ranks: Dictionary = run.get("ranks", {})
	var supply := str(run.get("supply", ""))
	var bonus_shield := int({"repair":12, "burst":10, "guard":24}.get(supply, 0))
	var reload_mult := 1.0 - 0.08 * int(ranks.get("feeder", 0))
	var skill_mult := 1.0 - 0.08 * int(ranks.get("circuit", 0))

	var enemy_hp := 64 if wave == 1 else 48 + 3 * (wave - 2) + floori(wave / 5.0)
	return {
		"hp":int(run.get("hp", 100)), "max_hp":int(run.get("max_hp", 100)),
		"shield":int(run.get("shield", 0)) + bonus_shield,
		"dmg_bonus":float(run.get("dmg_bonus", 0.0)) + (0.38 if supply == "burst" else 0.0),
		"reload_mult":reload_mult * (0.75 if supply == "rush" else 1.0),
		"skill_cd_mult":skill_mult * (0.8 if supply == "guard" else 1.0),
		"ammo_bonus":int(ranks.get("rack", 0)) + (1 if supply == "rush" else 0),
		"double_boost":ranks.has("double_boost"), "hit_boost":ranks.has("hit_boost"),
		"reflect":ranks.has("reflect"), "siphon":ranks.has("siphon"),
		"stock":run.get("stock",{}).duplicate(),"clocks":run.get("clocks",{}).duplicate(),
		"scrap":int(run.get("scrap",0)),
		"hull_bonus":16*int(ranks.get("hull",0)),
		"weight_bonus":10*int(ranks.get("weight",0)),
		"mass_mult":0.8 if ranks.has("rig") else 1.0,
		"record":{"time":float(run.get("run_time",0.)),"kills":int(run.get("run_kills",0)),
			"shots":int(run.get("run_shots",0)),"tickets":int(run.get("run_tickets",0)),"vaults":int(run.get("vaults",0))},
		"drive_mult":1.0+0.12*int(ranks.get("tracks",0)),
		"knockback_mult":1.0-0.15*int(ranks.get("tracks",0)),
		"refill_mult":1.0-0.12*int(ranks.get("refill",0)),
		"extra_limit":int(ranks.get("expansion",0)),
		"factory":ranks.has("factory"), "dual":ranks.has("dual"), "barrage":ranks.has("barrage"),
		"surge":ranks.has("surge"), "kinetic":ranks.has("kinetic"),
		"enemy_hp":enemy_hp,"mission":plan(run),"ore":int(run.get("ore",0)),"salvo_clock":int(run.get("salvo_clock",0)),
		"enemy_damage_mult":minf(1.25, 0.48 + 0.018 * (wave - 1)),
	}


static func _pick(rng: RandomNumberGenerator, pool: Array, previous: Array) -> String:

	var fresh := pool.filter(func(id: String) -> bool: return id not in previous)
	var options := pool if fresh.is_empty() else fresh
	var id: String = options[rng.randi_range(0, options.size() - 1)]
	pool.erase(id)
	return id


static func draft(run: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	var wave := int(run.get("wave", 1))
	rng.seed = int(run.get("seed", 0)) + wave * 7919 + int(run.get("rerolls",0))*104729
	var ranks: Dictionary = run.get("ranks", {})
	var previous: Array = run.get("previous_offers", [])
	var basics := []
	var cores := []
	var supplies := SUPPLIES.duplicate()
	for id in BASIC:
		if (wave > 1 or id in ["charge", "hull", "screen"]) and int(ranks.get(id, 0)) < int(UPGRADES[id].cap):
			basics.append(id)
	for id in CORES + (LEGENDS if has_boss(wave) else []):
		if not ranks.has(id):
			cores.append(id)

	var ratio := float(run.get("hp", 100)) / maxi(1, int(run.get("max_hp", 100)))
	if ratio < 0.9:
		supplies.append("repair")
	var ids := []
	var path:=route(run)
	var d:Dictionary=DRIVES[drive(run)]


	var special:=[]
	if path in ["boss","elite"]:
		for id in LEGENDS:
			if not ranks.has(id):
				special.append(id)
	if special.is_empty() and (wave==1 or wave%2==0 or path in ["boss","elite","cache"]):
		if not ranks.has(d.evolve):
			special.append(d.evolve)
		elif not ranks.has(d.plus):
			special.append(d.plus)


	if ratio<=.60 and (int(run.get("rerolls",0))==0 or special.is_empty()):
		supplies.erase("repair")
		ids.append("repair")
	if not special.is_empty():
		var guaranteed:=_pick(rng,special,previous)
		cores.erase(guaranteed)
		ids.append(guaranteed)
	for pool in [basics, cores]:
		if ids.size()>=3:
			break
		if not pool.is_empty():
			ids.append(_pick(rng, pool, previous))
	if ids.size() < 2 and not basics.is_empty():
		ids.append(_pick(rng, basics, previous))
	while ids.size() < 3:
		ids.append(_pick(rng, supplies, previous))
	if ids[0] == "repair":
		ids.push_back(ids.pop_front())
	var options := []
	for id in ids:
		var opt: Dictionary = UPGRADES[id].duplicate()
		opt.id = id
		opt.draft_kind = "relic" if opt.cap > 0 else "overdrive"
		opt.badge = "传奇改造" if id in LEGENDS else "战术核心" if id in CORES else ("持续改造" if opt.cap > 0 else "单波补给")
		if id in [d.evolve,d.plus]:
			opt.badge=d.name+"改造"
		options.append(opt)
	return options


static func repair_budget(wave:int,path:String,ranks:Dictionary)->int:
	return (20 if path=="rescue" else 0)+(14 if has_boss(wave) else 4)+5*int(ranks.get("field_kit",0))

static func settle(run: Dictionary, remaining_hp: int) -> void:
	var wave := int(run.wave)
	run.supply = ""
	run.rerolls = 0
	run.perks = []
	var hp := clampi(remaining_hp, 1, int(run.max_hp))
	var cleared_path:=route(run)
	run.cleared=run.get("cleared",[])
	run.cleared.append(cleared_path)
	if run.cleared.size()>5:
		run.cleared.pop_front()
	run.free_rerolls=int(cleared_path=="cache" and int(run.get("last_vaults",0))>0)
	var repairs := repair_budget(wave,cleared_path,run.get("ranks",{}))
	run.hp = mini(int(run.max_hp), hp + repairs)
	run.repaired = int(run.hp) - hp
	run.best_wave = maxi(int(run.get("best_wave", 0)), wave)
	run.pending_draft = true
	run.draft_options = draft(run)


static func choose(run: Dictionary, index: int) -> bool:
	var options: Array = run.get("draft_options", [])
	if not run.get("active", false) or not run.get("pending_draft", false) or index < 0 or index >= options.size():
		return false
	var id := str(options[index].get("id", ""))
	if not UPGRADES.has(id):
		return false
	if not grant(run,id):
		return false
	run.previous_offers = options.map(func(o: Dictionary) -> String: return str(o.id))
	run.wave = int(run.wave) + 1
	run.route = paths(int(run.wave))[0]
	run.free_rerolls=0
	run.last_vaults=0
	run.pending_draft = false
	run.draft_options = []
	run.rerolls = 0
	return true


static func grant(run:Dictionary, id:String) -> bool:
	if not UPGRADES.has(id):
		return false
	var item: Dictionary = UPGRADES[id]
	var ranks: Dictionary = run.get("ranks", {})
	if item.cap > 0:
		var level := int(ranks.get(id, 0))
		if level >= item.cap:
			return false
		ranks[id] = level + 1
		run.ranks = ranks
		run.relics.append(item.name)
	else:
		run.supply = id
		run.perks = [item.name]
	match id:
		"charge":
			run.dmg_bonus = float(run.get("dmg_bonus", 0.0)) + 0.10
		"hull":
			run.max_hp = int(run.max_hp) + 16
			run.hp = int(run.hp) + 16
		"screen":
			run.shield = int(run.get("shield", 0)) + 8
		"repair":
			run.hp = mini(int(run.max_hp), int(run.hp) + 36)
	return true


static func carry(run:Dictionary, result:Dictionary) -> void:
	run.run_shots=int(run.get("run_shots",0))+maxi(0,int(result.get("shots",0)))
	run.run_kills=int(run.get("run_kills",0))+maxi(0,int(result.get("kills",0)))
	run.run_time=float(run.get("run_time",0.))+maxf(0.,float(result.get("elapsed",0.)))
	run.max_hp = maxi(1,int(result.get("max_hp",run.max_hp)))
	run.frame = result.get("chassis",run.get("frame","medium"))
	run.last_scrap=maxi(0,int(result.get("scrap",0)))
	run.scrap = int(run.get("scrap",0))+run.last_scrap
	run.last_vaults=clampi(int(result.get("vaults",0)),0,2)
	run.vaults=int(run.get("vaults",0))+int(run.last_vaults)
	run.ore=clampi(int(result.get("ore",0)),0,899)
	run.salvo_clock=clampi(int(result.get("salvo_clock",0)),0,2)
	if not run.has("stock"):
		run.stock = {}
	if not run.has("clocks"):
		run.clocks = {}
	for id in result.get("stock",{}):
		var amount := int(result.stock[id])
		if amount>=0:
			run.stock[id] = amount
			run.clocks[id] = maxf(0,float(result.get("clocks",{}).get(id,0)))

static func offer(run:Dictionary, which:String) -> String:
	if which=="weight":
		return "" if int(run.ranks.get("weight",0))>=UPGRADES.weight.cap else "weight"
	if which=="skill":
		return "" if int(run.ranks.get("circuit",0))>=UPGRADES.circuit.cap else "circuit"
	if which not in ["legend","relic"]:
		return ""
	var pool:Array = LEGENDS if which=="legend" else CORES
	var avail:Array = pool.filter(func(id:String)->bool: return not run.ranks.has(id))
	if avail.is_empty():
		return ""
	return avail[posmod(int(run.seed)+int(run.wave)*7+int(run.get("purchases",0)),avail.size())]

static func reroll(run:Dictionary) -> bool:
	if not run.get("active",false) or not run.get("pending_draft",false):
		return false
	var cost := 0 if int(run.get("free_rerolls",0))>0 else int(Arsenal.rules().shop.reroll)
	if int(run.get("scrap",0))<cost:
		return false
	var old_ids:Array = run.draft_options.map(func(o:Dictionary)->String: return str(o.id))
	var trial := run.duplicate(true)
	trial.previous_offers = old_ids
	for i in 8:
		trial.rerolls = int(trial.get("rerolls",0))+1
		var next := draft(trial)
		if next.filter(func(o:Dictionary)->bool: return o.id not in old_ids).size()>=2:
			run.draft_options = next
			run.rerolls = trial.rerolls
			run.scrap = int(run.scrap)-cost
			if not cost:
				run.free_rerolls=0
			return true
	return false
