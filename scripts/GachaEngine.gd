class_name GachaEngine
extends RefCounted


const PULL_COST: int = 160
const GOLDEN_DROP_RATE: float = 0.08
const GILD_COSTS := {"common":40, "rare":80, "epic":160, "legendary":300, "limited":400}
const PILOT_COSTS := {"common":20, "rare":50, "epic":120, "legendary":280}
const STANDARD_5_IDS: Array[String] = ["std_star", "std_magic", "std_xian", "std_wild", "std_iron"]

const DUP_FRAGMENTS := {
	"common": 5,
	"rare": 15,
	"epic": 40,
	"legendary": 120,
	"limited": 200,
}

const WEAPON_FRAGMENT_COSTS := {
	"epic": 180,
	"legendary": 400,
}

const COSMETIC_FRAGMENT_COSTS := {
	"common": 40,
	"rare": 80,
	"epic": 160,
	"legendary": 320,
}

const BANNERS := [
	{
		"id": "up_kugong", "kind": "limited", "badge": "星环池 ①", "accent": "#38bdf8",
		"name": "星环联邦 UP · 差三分钟",
		"subtitle": "5★ 限定「零号女武神·赛琳」概率 UP · 74 软保底 / 90 硬保底 · 50/50 大保底",
		"limited_id": "kugong", "featured_4": ["chaos", "leg_skyeye"],
	},
	{
		"id": "up_algebra", "kind": "limited", "badge": "秘银池 ②", "accent": "#a855f7",
		"name": "秘银圣庭 UP · 星图的背面",
		"subtitle": "5★ 限定「秘库掌钥人·奥菲莉亚」概率 UP · 74 软保底 / 90 硬保底 · 50/50 大保底",
		"limited_id": "algebra", "featured_4": ["frog", "leg_reddrake"],
	},
	{
		"id": "up_aegis", "kind": "limited", "badge": "太虚池 ③", "accent": "#ef4444",
		"name": "太虚仙宗 UP · 山门三百级",
		"subtitle": "5★ 限定「南峰剑主·沈照庭」概率 UP · 74 软保底 / 90 硬保底 · 50/50 大保底",
		"limited_id": "lim_aegis", "featured_4": ["leg_cinnabar", "leg_elixir"],
	},
	{
		"id": "up_valkyrie", "kind": "limited", "badge": "野性池 ④", "accent": "#f97316",
		"name": "野性街区 UP · 九家车铺",
		"subtitle": "5★ 限定「九铺联名·阿绯」概率 UP · 74 软保底 / 90 硬保底 · 50/50 大保底",
		"limited_id": "lim_valkyrie", "featured_4": ["leg_shark", "leg_panther"],
	},
	{
		"id": "up_marshal", "kind": "limited", "badge": "铁血池 ⑤", "accent": "#dc2626",
		"name": "铁血重工 UP · 第一发的秘密",
		"subtitle": "5★ 限定「旧炮元帅·马洛」概率 UP · 74 软保底 / 90 硬保底 · 50/50 大保底",
		"limited_id": "lim_marshal", "featured_4": ["leg_ironhammer", "leg_bulwark"],
	},
	{
		"id": "standard", "kind": "standard", "badge": "常驻池", "accent": "#38bdf8",
		"name": "常驻标准池 · 港口招募处",
		"subtitle": "5 位常驻五星机师（74 软保底 / 90 硬保底），收录全部非限定机师",
		"featured_4": ["chaos", "frog", "leg_cinnabar", "leg_shark"],
	},
	{
		"id": "weapon", "kind": "weapon", "badge": "武器池", "accent": "#f59e0b",
		"name": "神铸武器池 · 师傅留了一手",
		"subtitle": "34 把角色绑定神铸专武 · 自选双 UP（出金 75% 命中，1 命定必出定轨）· 63 软保底 / 80 硬保底",
	},
	{
		"id": "cosmetic", "kind": "cosmetic", "badge": "外观池", "accent": "#f472b6",
		"name": "霓虹外观池 · 战车涂装",
		"subtitle": "80 款装扮与特效（6 大类全覆盖）· 10 抽保底史诗及以上外观 · 支持星辉直兑",
	},
]

const MILESTONES := [
	{"id": "whale", "pilot_id": "lim_whale", "name": "临时住户·九号", "desc": "累计通过免费充值中心到账满 3 次", "target": 3},
	{"id": "pity", "pilot_id": "lim_pity", "name": "守冬人·温黛", "desc": "累计抽卡满 100 抽（16,000 券）", "target": 100},
	{"id": "checkin", "pilot_id": "lim_checkin", "name": "百工祖师·墨三省", "desc": "累计每日签到满 7 天", "target": 7},
	{"id": "dex", "pilot_id": "lim_dex", "name": "银色压尾车·索北", "desc": "机师图鉴收集满 50 位不同角色", "target": 50},
	{"id": "endless", "pilot_id": "lim_endless", "name": "压场主唱·琼姐", "desc": "通关全部 12 关战役且无尽突破第 20 波", "target": 20},
]

const CHECKIN_REWARDS := [
	{"day": 1, "credits": 320, "fragments": 10},
	{"day": 2, "credits": 320, "fragments": 15},
	{"day": 3, "credits": 480, "fragments": 20},
	{"day": 4, "credits": 480, "fragments": 25},
	{"day": 5, "credits": 640, "fragments": 30},
	{"day": 6, "credits": 800, "fragments": 40},
	{"day": 7, "credits": 1600, "fragments": 60},
]


static func get_banner(banner_id: String) -> Dictionary:
	for b in BANNERS:
		if str(b["id"]) == banner_id:
			return b
	return BANNERS[0]


static func five_star_rate(pity_next: int, soft: int = 74, hard: int = 90) -> float:
	if pity_next >= hard:
		return 1.0
	if pity_next >= soft:
		return clampf(0.008 + float(pity_next - soft + 1) * 0.06, 0.008, 1.0)
	return 0.008


static func pull_banner(store: GameProfileStore, reg: GameDataRegistry, banner_id: String, count: int, rng: RandomNumberGenerator = null) -> Dictionary:
	if count not in [1, 10, 100] or get_banner(banner_id).id != banner_id:
		return {"ok": false, "error":"无效卡池或抽数", "results":[]}
	var cost := PULL_COST * count
	if store.get_credits() < cost:
		return {"ok": false, "error": "招募券不足（需要 %d，当前 %d）" % [cost, store.get_credits()], "results": []}

	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var banner := get_banner(banner_id)
	var bkind := str(banner["kind"])
	var g := store.get_gacha_state()
	store.profile["credits"] = store.get_credits() - cost
	g["total_pulls"] = int(g.get("total_pulls", 0)) + count
	g["total_spent"] = int(g.get("total_spent", 0)) + cost

	var results: Array[Dictionary] = []
	for _i in range(count):
		var item: Dictionary
		if bkind == "weapon":
			item = _roll_weapon_single(store, reg, g, rng)
		elif bkind == "cosmetic":
			item = _roll_cosmetic_single(store, reg, g, rng)
		else:
			item = _roll_pilot_single(store, reg, banner, g, rng)
		results.append(item)


	var hist: Array = g.get("history", [])
	for r in results:
		hist.push_front({
			"banner": banner_id,
			"id": str(r["id"]),
			"name": str(r["name"]),
			"tier": str(r["tier"]),
			"kind": str(r["kind"]),
			"rank": int(r.get("rank", 0)),
		})
	if hist.size() > 200:
		hist.resize(200)
	g["history"] = hist

	store.save_profile()
	store.profile_changed.emit()

	var highest := "common"
	for r in results:
		if UIStyle.tier_rank(str(r["tier"])) > UIStyle.tier_rank(highest):
			highest = str(r["tier"])

	return {
		"ok": true,
		"banner_id": banner_id,
		"banner_kind": bkind,
		"count": count,
		"cost": cost,
		"highest_tier": highest,
		"results": results,
	}


static func _roll_pilot_single(store: GameProfileStore, reg: GameDataRegistry, banner: Dictionary, g: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var is_limited_banner := str(banner["kind"]) == "limited"
	var p5_key := "pity5" if is_limited_banner else "standard_pity5"
	var p4_key := "pity4" if is_limited_banner else "standard_pity4"
	var p5 := int(g.get(p5_key, 0)) + 1
	var p4 := int(g.get(p4_key, 0)) + 1

	var tier := "common"
	var rate5 := five_star_rate(p5, 74, 90)
	var r := rng.randf()
	if r < rate5:
		tier = "limited"
		p5 = 0
		p4 = 0
	elif p4 >= 10 or r < rate5 + 0.065:
		tier = "legendary" if rng.randf() < 0.25 else "epic"
		p4 = 0
	elif r < 0.36:
		tier = "rare"
	else:
		tier = "common"

	g[p5_key] = p5
	g[p4_key] = p4

	var chosen_pilot: Dictionary = {}
	var was_guarantee := false
	var lost_5050 := false

	if tier == "limited":
		if is_limited_banner:
			var gu := bool(g.get("guarantee_up", false))
			var up_id := str(banner.get("limited_id", "kugong"))
			if gu or rng.randf() < 0.5:
				chosen_pilot = reg.get_pilot(up_id)
				was_guarantee = gu
				g["guarantee_up"] = false
			else:
				var std_id := STANDARD_5_IDS[rng.randi() % STANDARD_5_IDS.size()]
				chosen_pilot = reg.get_pilot(std_id)
				g["guarantee_up"] = true
				lost_5050 = true
		else:
			var std_id := STANDARD_5_IDS[rng.randi() % STANDARD_5_IDS.size()]
			chosen_pilot = reg.get_pilot(std_id)
	else:
		var pool: Array[Dictionary] = []
		for p in reg.pilots:
			if str(p.get("tier", "common")) == tier:
				pool.append(p)
		if pool.is_empty():
			chosen_pilot = reg.pilots[rng.randi() % reg.pilots.size()]
		else:
			chosen_pilot = pool[rng.randi() % pool.size()]

	if chosen_pilot.is_empty():
		chosen_pilot = reg.pilots[0]

	var pid := str(chosen_pilot["id"])
	var golden := rng.randf() < GOLDEN_DROP_RATE
	var prev := store.constellation_rank(pid)
	var is_new := store.grant_pilot(pid, golden)
	var rank := store.constellation_rank(pid)
	var subtitle := str(chosen_pilot.get("faction_name", ""))
	var frags := 0
	if not is_new:
		frags = int(DUP_FRAGMENTS.get(tier, 5))
		if rank > prev:
			subtitle = "命座 %d / 6    %s" % [rank, GameProfileStore.CONSTELLATION_EFFECTS[rank - 1]]
		else:
			frags += ceili(frags * 0.5)
			subtitle = "命座已满    ·    星辉额外 +50%"
		store.profile["fragments"] = store.get_fragments() + frags

	return {
		"kind": "pilot",
		"id": pid,
		"name": str(chosen_pilot.get("name", pid)),
		"tier": tier,
		"is_new": is_new,
		"golden": golden,
		"fragments": frags,
		"was_guarantee": was_guarantee,
		"lost_5050": lost_5050,
		"portrait": str(chosen_pilot.get("assets", {}).get("portrait", "")),
		"subtitle": subtitle,
		"rank":rank,
		"rank_up":rank > prev,
	}


static func normalize_weapon_path(reg:GameDataRegistry,g:Dictionary) -> void:


	var candidates:Array = []
	if g.get("weapon_up_ids") is Array:
		candidates = g.weapon_up_ids.duplicate()
	for w in reg.weapons:
		candidates.append(w.id)
	var pair := []
	for wid in candidates:
		if wid is String and wid not in pair and reg.get_weapon(wid).get("tier","")=="legendary":
			pair.append(wid)
		if pair.size() == 2: break
	g.weapon_up_ids = pair
	var target := str(g.get("weapon_target",""))
	if not target.is_empty() and reg.get_weapon(target).is_empty():
		target = pair[0]
		g.weapon_fate_points = 0
	if reg.get_weapon(target).get("tier","") != "legendary":
		g.weapon_fate_points = 0
	elif target not in pair:
		pair[1] = target
	g.weapon_target = target
	g.weapon_fate_points = clampi(int(g.get("weapon_fate_points",0)),0,1)


static func set_weapon_path(store:GameProfileStore,reg:GameDataRegistry,up:Array,target:String) -> bool:
	if up.size()!=2 or up[0]==up[1]:
		return false
	for wid in up:
		if not wid is String or reg.get_weapon(wid).get("tier","")!="legendary":
			return false
	if not target.is_empty() and target not in up and reg.get_weapon(target).get("tier","")!="epic":
		return false
	var g := store.get_gacha_state()
	var before := g.duplicate(true)
	g.weapon_up_ids = up.duplicate()
	if g.weapon_target != target:
		g.weapon_fate_points = 0
	g.weapon_target = target
	if not store.save_profile():
		store.profile.gacha = before
		return false
	store.profile_changed.emit()
	return true


static func _roll_weapon_single(store: GameProfileStore, reg: GameDataRegistry, g: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var wp5 := int(g.get("weapon_pity5", 0)) + 1
	var wp4 := int(g.get("weapon_pity4", 0)) + 1
	var rate5 := five_star_rate(wp5, 63, 80)
	var up_ids: Array = g.get("weapon_up_ids", ["ex_kugong", "ex_algebra"])
	var target_id := str(g.get("weapon_target", "ex_kugong"))
	var target := reg.get_weapon(target_id)
	var fate := int(g.get("weapon_fate_points", 0))

	if wp5>=80 or rng.randf() < rate5:
		g["weapon_pity5"] = 0
		g["weapon_pity4"] = 0
		var chosen_w: Dictionary
		var tracked:bool = target.get("tier","") == "legendary"
		if tracked and fate>=1:
			chosen_w = target
		elif rng.randf() < 0.75 and not up_ids.is_empty():
			chosen_w = reg.get_weapon(str(up_ids[rng.randi() % up_ids.size()]))
		else:
			var off: Array[Dictionary] = []
			for w in reg.weapons:
				if w.tier == "legendary" and w.id not in up_ids:
					off.append(w)
			chosen_w = off[rng.randi() % off.size()] if not off.is_empty() else reg.get_weapon(up_ids[0])
		g.weapon_fate_points = 1 if tracked and chosen_w.id!=target_id else 0

		var wid := str(chosen_w["id"])
		var is_new := not store.owned_exclusive_weapons().has(wid)
		store.grant_exclusive_weapon(wid, false)
		var frags := 0
		if not is_new:
			frags = 120
			store.profile["fragments"] = store.get_fragments() + frags
		return {
			"kind": "weapon",
			"id": wid,
			"name": str(chosen_w.get("name", wid)),
			"tier": "legendary",
			"is_new": is_new,
			"golden": true,
			"fragments": frags,
			"icon": str(chosen_w.get("icon", "")),
			"subtitle": "神铸专武 · " + str(chosen_w.get("pilot_name", "")),
		}

	g["weapon_pity5"] = wp5

	g["weapon_pity4"] = wp4
	if wp4 >= 10 or rng.randf() < 0.06:
		var epic_ws: Array[Dictionary] = []
		for w in reg.weapons:
			if str(w.get("tier", "")) == "epic":
				epic_ws.append(w)
		if not epic_ws.is_empty():
			g["weapon_pity4"] = 0
			var ew := target if target.get("tier","")=="epic" and rng.randf()<0.35 else epic_ws[rng.randi() % epic_ws.size()]
			var ewid := str(ew["id"])
			var is_new := not store.owned_exclusive_weapons().has(ewid)
			store.grant_exclusive_weapon(ewid, false)
			var frags := 0 if is_new else 40
			if frags > 0:
				store.profile["fragments"] = store.get_fragments() + frags
			return {
				"kind": "weapon",
				"id": ewid,
				"name": str(ew.get("name", ewid)),
				"tier": "epic",
				"is_new": is_new,
				"golden": false,
				"fragments": frags,
				"icon": str(ew.get("icon", "")),
				"subtitle": "4★ 神铸专武 · " + str(ew.get("pilot_name", "")),
			}


	var tier := "rare" if rng.randf() < 0.35 else "common"
	var frags := 15 if tier == "rare" else 6
	store.profile["fragments"] = store.get_fragments() + frags
	return {
		"kind": "fragment",
		"id": "frag_" + tier,
		"name": "神铸星辉 ×%d" % frags,
		"tier": tier,
		"is_new": false,
		"golden": false,
		"fragments": frags,
		"subtitle": "可用于直兑神铸专武",
	}


static func _roll_cosmetic_single(store: GameProfileStore, reg: GameDataRegistry, g: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var cp := int(g.get("cosmetic_pity", 0)) + 1
	var r := rng.randf()
	var tier := "rare"
	if cp >= 10:
		tier = "legendary" if rng.randf() < 0.28 else "epic"
		cp = 0
	elif r < 0.06:
		tier = "legendary"
		cp = 0
	elif r < 0.24:
		tier = "epic"
		cp = 0
	elif r < 0.72:
		tier = "rare"
	else:
		tier = "common"
	g["cosmetic_pity"] = cp

	var pool: Array[Dictionary] = []
	for c in reg.cosmetics:
		if str(c.get("tier", "rare")) == tier:
			pool.append(c)
	if pool.is_empty():
		pool = reg.cosmetics
	var item: Dictionary = pool[rng.randi() % pool.size()]
	var cid := str(item["id"])
	var is_new := store.grant_cosmetic(cid)
	var frags := 0
	if not is_new:
		frags = int(DUP_FRAGMENTS.get(tier, 10))
		store.profile["fragments"] = store.get_fragments() + frags

	return {
		"kind": "cosmetic",
		"id": cid,
		"name": str(item.get("name", cid)),
		"tier": tier,
		"category": str(item.get("category", "skin")),
		"is_new": is_new,
		"golden": tier == "legendary",
		"fragments": frags,
		"subtitle": str(item.get("desc", "")),
	}


static func exchange_pilot(store: GameProfileStore, reg: GameDataRegistry, pilot_id: String, gild: bool) -> bool:
	var tier := str(reg.get_pilot(pilot_id).get("tier", ""))
	var cost := int((GILD_COSTS if gild else PILOT_COSTS).get(tier, 0))
	if cost <= 0 or store.get_fragments() < cost or store.is_pilot_owned(pilot_id) != gild:
		return false
	if gild:
		if store.is_pilot_golden(pilot_id):
			return false
		store.profile.golden_pilots.append(pilot_id)
	else:
		store.grant_pilot(pilot_id)
	store.profile.fragments = store.get_fragments() - cost
	store.save_profile()
	store.profile_changed.emit()
	return true


static func redeem_weapon(store: GameProfileStore, reg: GameDataRegistry, weapon_id: String) -> Dictionary:
	var w := reg.get_weapon(weapon_id)
	if w.is_empty():
		return {"ok": false, "error": "未知专武"}
	if store.owned_exclusive_weapons().has(weapon_id):
		return {"ok": false, "error": "已拥有该神铸专武"}
	var cost := int(WEAPON_FRAGMENT_COSTS.get(str(w.get("tier", "legendary")), 400))
	if store.get_fragments() < cost:
		return {"ok": false, "error": "星辉不足（需要 %d）" % cost}
	store.profile["fragments"] = store.get_fragments() - cost
	store.grant_exclusive_weapon(weapon_id)
	return {"ok": true, "weapon_id": weapon_id, "cost": cost}


static func redeem_cosmetic(store: GameProfileStore, reg: GameDataRegistry, cosmetic_id: String) -> Dictionary:
	var c := reg.get_cosmetic(cosmetic_id)
	if c.is_empty():
		return {"ok": false, "error": "未知外观"}
	if store.owned_cosmetics().has(cosmetic_id):
		return {"ok": false, "error": "已拥有该外观"}
	var cost := int(COSMETIC_FRAGMENT_COSTS.get(str(c.get("tier", "rare")), 80))
	if store.get_fragments() < cost:
		return {"ok": false, "error": "星辉不足（需要 %d）" % cost}
	store.profile["fragments"] = store.get_fragments() - cost
	store.grant_cosmetic(cosmetic_id)
	store.save_profile()
	store.profile_changed.emit()
	return {"ok": true, "cosmetic_id": cosmetic_id, "cost": cost}


static func daily_checkin(store: GameProfileStore, day_key: String = "") -> Dictionary:
	var today := day_key if not day_key.is_empty() else Time.get_date_string_from_system()
	var g := store.get_gacha_state()
	if str(g.get("last_checkin", "")) == today:
		return {"ok": false, "error": "今日已签到"}
	var next_day := int(g.get("checkin_days", 0)) + 1
	g["checkin_days"] = next_day
	g["last_checkin"] = today
	var reward: Dictionary = CHECKIN_REWARDS[mini(next_day, CHECKIN_REWARDS.size()) - 1]
	store.profile["credits"] = store.get_credits() + int(reward["credits"])
	store.profile["fragments"] = store.get_fragments() + int(reward["fragments"])
	store.save_profile()
	store.profile_changed.emit()
	return {"ok": true, "day": next_day, "credits": int(reward["credits"]), "fragments": int(reward["fragments"])}


static func get_milestone_progress(store: GameProfileStore) -> Array[Dictionary]:
	var g := store.get_gacha_state()
	var claimed: Array = g.get("claimed_milestones", [])
	var out: Array[Dictionary] = []
	for m in MILESTONES:
		var mid := str(m["id"])
		var cur := 0
		var target := int(m["target"])
		match mid:
			"whale": cur = int(g.get("topup_count", 0))
			"pity": cur = int(g.get("total_pulls", 0))
			"checkin": cur = int(g.get("checkin_days", 0))
			"dex": cur = store.owned_pilots().size()
			"endless":
				var status := store.topup_status()
				cur = int(status.wave) if status.total > 0 and status.cleared == status.total else 0
		var entry: Dictionary = m.duplicate(true)
		entry["current"] = cur
		entry["claimed"] = claimed.has(mid)
		entry["can_claim"] = (cur >= target) and not claimed.has(mid)
		out.append(entry)
	return out


static func claim_milestone(store: GameProfileStore, milestone_id: String) -> Dictionary:
	for st in get_milestone_progress(store):
		if str(st["id"]) == milestone_id:
			if bool(st["claimed"]):
				return {"ok": false, "error": "已领取"}
			if not bool(st["can_claim"]):
				return {"ok": false, "error": "尚未达成条件"}
			var g := store.get_gacha_state()
			(g["claimed_milestones"] as Array).append(milestone_id)
			store.grant_pilot(str(st["pilot_id"]), true)
			store.save_profile()
			store.profile_changed.emit()
			return {"ok": true, "pilot_id": str(st["pilot_id"])}
	return {"ok": false, "error": "未知里程碑"}
