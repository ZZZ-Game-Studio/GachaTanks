class_name GameProfileStore
extends Node


signal profile_changed

const DEFAULT_SAVE_PATH := "user://gacha-tanks.json"
const SAVE_FORMAT := "GachaTanks/1"
const TOPUP_WAVE := 15
const TOPUP_TICKETS := 6480
const MAX_CREDITS := 9999999
const MAX_CONSTELLATION := 6
const CONSTELLATION_NAMES := ["驾照", "专精", "扩容", "重甲", "协同", "破晓"]
const CONSTELLATION_EFFECTS := ["解锁三底盘，护盾 +8", "专属多 1 发，补弹提速", "载重 +15，开火 CD −8%", "护盾 +8，大招再加盾", "技能冷却 −10% · 快充", "大招回弹，全弹种联射"]
const CONSTELLATION_COSTS := {"common":80, "rare":160, "epic":280, "legendary":500, "limited":800}

var save_path: String = DEFAULT_SAVE_PATH
var profile: Dictionary = {}


func _ready() -> void:
	load_profile()


func _reg() -> GameDataRegistry:
	return get_node_or_null("/root/DataRegistry") as GameDataRegistry


func create_default_profile() -> Dictionary:
	return {
		"format": SAVE_FORMAT,
		"selected_pilot_id": "kugong",
		"owned_pilots": ["kugong", "algebra", "first", "bento", "beat", "assistant"],
		"golden_pilots": ["kugong"],
		"constellations": {},
		"owned_pilot_skins": [],
		"equipped_pilot_skins": [],
		"owned_exclusive_weapons": ["ex_kugong"],


		"exclusive_override": {},
		"owned_cosmetics": [
			"skin_cyber", "imp_thunder", "imp_cyber", "imp_gold",
			"aura_orbit", "muzzle_prism", "trail_rainbow", "vic_goldrain"
		],
		"equipped_cosmetics": {
			"skin": "skin_cyber",
			"aura": "aura_orbit",
			"muzzle": "muzzle_prism",
			"trail": "trail_rainbow",
			"impact": "imp_cyber",
			"victory": "vic_goldrain",
		},
		"sorties": {},
		"frames": {},
		"stories": {},
		"credits": 3200,
		"fragments": 120,
		"campaign_cleared": {},
		"endless_run": {
			"active": false,
			"wave": 1,
			"hp": 100,
			"max_hp": 100,
			"shield": 0,
			"dmg_bonus": 0.0,
			"relics": [],
			"perks": [],
			"pending_draft": false,
			"draft_options": [],
			"best_wave": 0,
		},
		"gacha": {
			"pity5": 0,
			"pity4": 0,
			"standard_pity5": 0,
			"standard_pity4": 0,
			"guarantee_up": false,
			"weapon_pity5": 0,
			"weapon_pity4": 0,
			"weapon_fate_points": 0,
			"weapon_up_ids": ["ex_kugong", "ex_algebra"],
			"weapon_target": "ex_kugong",
			"cosmetic_pity": 0,
			"total_pulls": 0,
			"total_spent": 0,
			"topup_count": 0,
			"topup_total": 0,
			"checkin_days": 0,
			"last_checkin": "",
			"claimed_milestones": [],
			"history": [],
		},
		"prefs": {
			"language": "zh",
			"sfx_muted": false,
			"bgm_muted": false,
		},
	}


func load_profile(custom_path: String = "") -> void:
	if not custom_path.is_empty():
		save_path = custom_path
	profile = create_default_profile()
	if FileAccess.file_exists(save_path):
		var saved := _decode(FileAccess.get_file_as_string(save_path))
		if not saved.is_empty():
			profile = saved
	profile_changed.emit()


func save_profile(custom_path: String = "") -> bool:
	var target := custom_path if not custom_path.is_empty() else save_path


	var next := target+".writing"
	var f := FileAccess.open(next, FileAccess.WRITE)
	if f == null:
		return false
	var written := f.store_string(JSON.stringify(profile, "  "))
	f.flush()
	var ok := written and f.get_error()==OK
	f.close()
	if ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(next),ProjectSettings.globalize_path(target))==OK:
		return true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(next))
	return false


func import_backup_path() -> String:
	return save_path+".before-import"


func get_import_backup() -> String:
	var path := import_backup_path()
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func get_selected_pilot_id() -> String:
	return str(profile.get("selected_pilot_id", "kugong"))


func set_selected_pilot(pilot_id: String) -> void:
	profile["selected_pilot_id"] = pilot_id
	save_profile()
	profile_changed.emit()


func owned_pilots() -> Array:
	return profile["owned_pilots"]


func is_pilot_owned(pilot_id: String) -> bool:
	return owned_pilots().has(pilot_id)


func is_pilot_golden(pilot_id: String) -> bool:
	return (profile.get("golden_pilots", []) as Array).has(pilot_id)


func constellation_rank(pilot_id: String) -> int:
	if not is_pilot_owned(pilot_id):
		return 0
	return clampi(int(profile.get("constellations", {}).get(pilot_id, 0)), 0, MAX_CONSTELLATION)


func constellation_bonus(pilot_id: String) -> Dictionary:
	var rank := constellation_rank(pilot_id)
	return {
		"rank": rank,
		"shield": 16 if rank >= 4 else (8 if rank >= 1 else 0),
		"damage_mult": 1.10 if rank >= 6 else (1.05 if rank >= 2 else 1.0),
		"reload_mult": 0.92 if rank >= 3 else 1.0,
		"skill_cd_mult": 0.90 if rank >= 5 else 1.0,
	}


func constellation_cost(pilot_id: String) -> int:
	var tier := str(_reg().get_pilot(pilot_id).get("tier", ""))
	return int(CONSTELLATION_COSTS.get(tier, 0))


func unlock_constellation(pilot_id: String) -> bool:

	var cost := constellation_cost(pilot_id)
	var rank := constellation_rank(pilot_id)
	if not is_pilot_owned(pilot_id) or rank >= MAX_CONSTELLATION or cost <= 0 or cost > get_fragments():
		return false
	profile["fragments"] = get_fragments() - cost
	profile["constellations"][pilot_id] = rank + 1
	save_profile()
	profile_changed.emit()
	return true


func owned_exclusive_weapons() -> Array:
	return profile["owned_exclusive_weapons"]


func get_pilot_exclusive_weapon_id(pilot_id: String) -> String:
	var reg := _reg()
	if reg == null:
		return ""
	var p := reg.get_pilot(pilot_id)
	return str(p.get("exclusive_weapon_id", ""))


func owns_exclusive_weapon(pilot_id: String) -> bool:
	var wid := get_pilot_exclusive_weapon_id(pilot_id)
	return not wid.is_empty() and owned_exclusive_weapons().has(wid)


func grant_exclusive_weapon(weapon_id: String, commit: bool = true) -> void:
	if not owned_exclusive_weapons().has(weapon_id):
		owned_exclusive_weapons().append(weapon_id)
	if commit:
		save_profile()
		profile_changed.emit()


func is_exclusive_weapon_active(pilot_id: String) -> bool:
	if not owns_exclusive_weapon(pilot_id):
		return false
	var overrides: Dictionary = profile.get("exclusive_override", {})
	if overrides.has(pilot_id):
		return bool(overrides[pilot_id])
	return true


func set_exclusive_weapon_active(pilot_id: String, active: bool) -> void:
	if not owns_exclusive_weapon(pilot_id):
		return
	var overrides: Dictionary = profile.get("exclusive_override", {})
	overrides[pilot_id] = active
	profile["exclusive_override"] = overrides
	save_profile()
	profile_changed.emit()


func owned_cosmetics() -> Array:
	return profile["owned_cosmetics"]


func equipped_cosmetics() -> Dictionary:
	return profile["equipped_cosmetics"]


func equip_cosmetic(category: String, cosmetic_id: String) -> void:
	if not equipped_cosmetics().has(category):
		return
	if cosmetic_id != "" and (not owned_cosmetics().has(cosmetic_id) or _reg().get_cosmetic(cosmetic_id).get("category")!=category):
		return
	equipped_cosmetics()[category] = cosmetic_id
	save_profile()
	profile_changed.emit()


func get_pilot_loadout(pilot_id:String) -> Array[String]:
	var ids:Array[String] = []
	ids.assign(_reg().get_pilot(pilot_id).get("shell_ids",["pop"]))
	return ids


func get_credits() -> int:
	return int(profile.get("credits", 0))


func get_fragments() -> int:
	return int(profile.get("fragments", 0))


func add_credits(delta: int) -> void:
	profile["credits"] = maxi(0, get_credits() + delta)
	save_profile()
	profile_changed.emit()


func add_fragments(delta: int) -> void:
	profile["fragments"] = maxi(0, get_fragments() + delta)
	save_profile()
	profile_changed.emit()


func get_gacha_state() -> Dictionary:
	if not profile.has("gacha") or typeof(profile["gacha"]) != TYPE_DICTIONARY:
		profile["gacha"] = create_default_profile()["gacha"]
	return profile["gacha"]


func grant_pilot(pilot_id: String, golden: bool = false) -> bool:
	var is_new := not owned_pilots().has(pilot_id)
	if is_new:
		owned_pilots().append(pilot_id)
	else:
		profile["constellations"][pilot_id] = mini(MAX_CONSTELLATION, constellation_rank(pilot_id) + 1)
	if golden and not (profile["golden_pilots"] as Array).has(pilot_id):
		(profile["golden_pilots"] as Array).append(pilot_id)
	return is_new


func grant_cosmetic(cosmetic_id: String) -> bool:
	var is_new := not owned_cosmetics().has(cosmetic_id)
	if is_new:
		owned_cosmetics().append(cosmetic_id)
	return is_new


func topup_status() -> Dictionary:
	var reg := _reg()
	var total := reg.campaign_stages.size() if reg else 0
	var cleared := 0
	if reg:
		for stage in reg.campaign_stages:
			if int(get_campaign_cleared().get(stage.id, 0)) > 0:
				cleared += 1
	var best := int(get_endless_run().get("best_wave", 0))
	return {
		"cleared":cleared, "total":total, "wave":best,
		"unlocked":total > 0 and cleared == total and best >= TOPUP_WAVE,
		"progress":"战役 %d/%d    ·    无尽 %d/%d 波" % [cleared, total, mini(best, TOPUP_WAVE), TOPUP_WAVE],
	}


func record_topup() -> int:
	if not topup_status().unlocked:
		return 0
	var amount := mini(TOPUP_TICKETS, MAX_CREDITS - get_credits())
	if amount <= 0:
		return 0
	var g := get_gacha_state()
	g["topup_count"] = int(g.get("topup_count", 0)) + 1
	g["topup_total"] = int(g.get("topup_total", 0)) + amount
	profile["credits"] = get_credits() + amount
	save_profile()
	profile_changed.emit()
	return amount


func get_campaign_cleared() -> Dictionary:
	return profile.get("campaign_cleared", {})


func is_campaign_stage_unlocked(stage_idx: int) -> bool:
	if stage_idx <= 0:
		return true
	var reg := _reg()
	if reg == null or stage_idx >= reg.campaign_stages.size():
		return false
	var prev_id := str(reg.campaign_stages[stage_idx - 1]["id"])
	return get_campaign_cleared().has(prev_id)


func record_story_victory(pid: String) -> int:
	if not is_pilot_owned(pid):
		return 0
	var reward := 30 if profile.stories.has(pid) else 120
	profile.stories[pid] = true
	add_credits(reward)
	return reward


func record_campaign_victory(stage_id: String, stars: int = 3) -> int:
	var cleared: Dictionary = get_campaign_cleared()
	var first_clear := not cleared.has(stage_id)
	var prev := int(cleared.get(stage_id, 0))
	cleared[stage_id] = maxi(prev, stars)
	profile["campaign_cleared"] = cleared
	var reward := 0
	var reg := _reg()
	if reg != null:
		var st := reg.get_campaign_stage(stage_id)
		reward = int(st.get("reward", 100)) if first_clear else 30
	profile["credits"] = get_credits() + reward
	save_profile()
	profile_changed.emit()
	return reward


const RunRules := preload("res://scripts/EndlessRules.gd")


func get_endless_run() -> Dictionary:
	return profile.endless_run


func start_endless_run(drive_id:="cinder") -> Dictionary:
	var reg := _reg()
	var p := reg.get_pilot(get_selected_pilot_id()) if reg != null else {}
	var prev_best := int(get_endless_run().get("best_wave", 0))
	profile["endless_run"] = RunRules.new_run(p, prev_best, SortieLoadout.active_frame(self,p,SortieLoadout.read_preferences()),drive_id)
	save_profile()
	profile_changed.emit()
	return profile["endless_run"]


func select_endless_path(id:String)->bool:
	var run:=get_endless_run()
	if not run.active or run.get("pending_draft",false) or id not in RunRules.paths(int(run.wave)):
		return false
	var old:=RunRules.route(run)
	run.route=id
	if not save_profile():
		run.route=old
		return false
	profile_changed.emit()
	return true

func record_endless_wave_victory(remaining_hp: int, result:Dictionary = {}) -> Dictionary:
	var run := get_endless_run()
	if not run.get("active", false) or run.get("pending_draft", false):
		return run
	RunRules.carry(run,result)
	RunRules.settle(run, remaining_hp)
	var reward:=RunRules.reward(int(run.wave))
	run.run_tickets=int(run.get("run_tickets",0))+reward
	profile["credits"] = get_credits() + reward
	save_profile()
	profile_changed.emit()
	return run


func record_endless_defeat() -> void:
	var run := get_endless_run()
	var best := int(run.get("best_wave",0))
	run.clear()
	run.merge(create_default_profile().endless_run)
	run.best_wave = best
	run.scrap = 0
	run.stock = {}
	run.clocks = {}
	run.ranks = {}
	save_profile()
	profile_changed.emit()


func apply_endless_draft_choice(choice_idx: int) -> Dictionary:
	var run := get_endless_run()
	if RunRules.choose(run, choice_idx):
		save_profile()
		profile_changed.emit()
	return run


func refresh_endless_draft() -> bool:
	if not RunRules.reroll(get_endless_run()):
		return false
	save_profile()
	profile_changed.emit()
	return true


func buy_endless(item:String, ammo_id := "") -> bool:
	var run := get_endless_run()
	var prices:Dictionary = Arsenal.rules().shop
	if not run.active or run.pending_draft or not item in prices or item not in ["repair","ammo","skill","weight","relic","legend"]:
		return false
	var price := Arsenal.supply_price(ammo_id) if item=="ammo" else int(prices[item])
	if int(run.scrap)<price:
		return false
	match item:
		"repair":
			if run.hp>=run.max_hp:
				return false
			run.hp = mini(int(run.max_hp),int(run.hp)+30)
		"ammo":
			if ammo_id=="nuke" and int(run.get("nuke_wave",0))==run.wave: return false
			var pid := str(run.pilot_id)
			if ammo_id not in SortieLoadout.armory(self,_reg(),pid,false):
				return false
			var mods := RunRules.modifiers(run)
			var spec := Arsenal.spec(ammo_id,_reg().get_pilot(pid),mods,constellation_rank(pid))
			var before := Arsenal.entry_stock(ammo_id,spec,mods)
			if before<0 or before>=spec.capacity:
				return false
			var after := mini(int(spec.capacity),before+Arsenal.supply_count(ammo_id))

			run.stock[ammo_id] = maxi(0,after-int(mods.ammo_bonus))
			if ammo_id=="nuke": run.nuke_wave=int(run.wave)
			if after>=spec.auto_limit:
				run.clocks[ammo_id] = 0
		_:
			var id := RunRules.offer(run,item)
			if id=="" or not RunRules.grant(run,id):
				return false
			if item in ["legend","relic"]:
				run.purchases = int(run.get("purchases",0))+1
	run.scrap = int(run.scrap)-price
	save_profile()
	profile_changed.emit()
	return true


func get_lang() -> String:
	var prefs: Dictionary = profile.get("prefs", {})
	var l := str(prefs.get("language", "zh"))
	return l if l in ["zh", "en", "ja"] else "zh"


func set_lang(lang: String) -> void:
	var prefs: Dictionary = profile.get("prefs", {})
	prefs["language"] = lang if lang in ["zh", "en", "ja"] else "zh"
	profile["prefs"] = prefs
	save_profile()
	profile_changed.emit()


func is_sfx_muted() -> bool:
	return bool((profile.get("prefs", {}) as Dictionary).get("sfx_muted", false))


func set_sfx_muted(muted: bool) -> void:
	var prefs: Dictionary = profile.get("prefs", {})
	prefs["sfx_muted"] = muted
	profile["prefs"] = prefs
	save_profile()
	profile_changed.emit()


func is_bgm_muted() -> bool:
	return bool((profile.get("prefs", {}) as Dictionary).get("bgm_muted", false))


func set_bgm_muted(muted: bool) -> void:
	var prefs: Dictionary = profile.get("prefs", {})
	prefs["bgm_muted"] = muted
	profile["prefs"] = prefs
	save_profile()
	profile_changed.emit()


func export_save_json() -> String:
	return JSON.stringify(profile, "\t")


func _valid_run(run: Dictionary) -> bool:
	for field in ["ranks","stock","clocks"]:
		if not run.get(field,{}) is Dictionary: return false
		for count in run.get(field,{}).values():
			if typeof(count) not in [TYPE_INT,TYPE_FLOAT]: return false
	for field in ["relics","perks","draft_options","previous_offers"]:
		if not run.get(field,[]) is Array: return false
	for field in ["hp","max_hp","seed","wave","best_wave","scrap","rerolls","purchases","shield","dmg_bonus","repaired"]:
		if run.has(field) and typeof(run[field]) not in [TYPE_INT,TYPE_FLOAT]: return false
	if not run.get("pending_draft",false) is bool or not run.get("active",false) is bool: return false
	if not run.get("active",false): return true
	if run.get("wave",1)<1 or run.get("max_hp",1)<1: return false
	if not RunRules.DRIVES.has(run.get("drive","cinder")) or run.get("route",RunRules.route(run)) not in RunRules.paths(int(run.wave)):
		return false
	for k in ["run_shots","run_kills","run_time","run_tickets","nuke_wave","free_rerolls","vaults","last_vaults","last_scrap","ore","salvo_clock"]:
		if typeof(run.get(k,0)) not in [TYPE_INT,TYPE_FLOAT] or run.get(k,0)<0:
			return false
	if not run.get("cleared",[]) is Array or run.get("cleared",[]).size()>5: return false
	if run.get("pending_draft",false):
		if run.get("draft_options",[]).size() != 3: return false
		for offer in run.draft_options:
			if not offer is Dictionary or offer.get("id","") not in EndlessRules.UPGRADES: return false
	return true


func _matches_shape(data:Dictionary, example:Dictionary) -> bool:

	for key in example:
		if not data.has(key):
			return false
		var value:Variant = data[key]
		if typeof(example[key]) in [TYPE_INT,TYPE_FLOAT]:
			if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(value):
				return false
		elif typeof(value) != typeof(example[key]):
			return false
		elif example[key] is Dictionary and not _matches_shape(value,example[key]):
			return false
	return true


func _decode(text:String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(text)!=OK or parser.data is not Dictionary:
		return {}
	var saved:Dictionary = parser.data
	if str(saved.get("format",""))!=SAVE_FORMAT or not _matches_shape(saved,create_default_profile()):
		return {}
	var reg := _reg()
	if saved.selected_pilot_id not in saved.owned_pilots or reg.get_pilot(saved.selected_pilot_id).is_empty():
		return {}
	if saved.prefs.language not in ["zh","en","ja"] or not _valid_run(saved.endless_run):
		return {}
	if saved.endless_run.active:
		var run:Dictionary = saved.endless_run
		if run.get("pilot_id") not in saved.owned_pilots or run.get("frame") not in SortieLoadout.CHASSIS_NAMES:
			return {}
		if not run.has_all(["stock","clocks","scrap","ranks","seed"]):
			return {}
	for category in saved.equipped_cosmetics:
		var cid:Variant = saved.equipped_cosmetics[category]
		if cid!="" and (cid not in saved.owned_cosmetics or reg.get_cosmetic(cid).get("category")!=category):
			return {}
	for entry in saved.gacha.history:
		if entry is not Dictionary:
			return {}
	for seat in saved.sorties.values():
		if seat is not Dictionary or not _matches_shape(seat,{"ammo":[],"skills":[],"modules":[]}):
			return {}
	for rank in saved.constellations.values():
		if typeof(rank) not in [TYPE_FLOAT,TYPE_INT] or rank<0 or rank>MAX_CONSTELLATION:
			return {}
	GachaEngine.normalize_weapon_path(reg,saved.gacha)
	return saved


func import_save_json(text:String) -> Dictionary:
	var imported := _decode(text)
	if imported.is_empty():
		return {"ok":false,"error":"请粘贴本版游戏导出的完整存档。现有进度未更改。"}
	if not save_profile(import_backup_path()):
		return {"ok":false,"error":"无法备份现有存档，本次未导入。"}
	var previous := profile
	profile = imported
	if not save_profile():
		profile = previous
		return {"ok":false,"error":"写入失败，已保留原进度。"}
	profile_changed.emit()
	return {
		"ok": true,
		"pilots": owned_pilots().size(),
		"weapons": owned_exclusive_weapons().size(),
		"cosmetics": owned_cosmetics().size(),
		"credits": int(profile["credits"]),
		"fragments": int(profile["fragments"]),
		"lang": get_lang(),
	}
