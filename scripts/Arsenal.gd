class_name Arsenal
extends RefCounted


static var _rules: Dictionary = {}

static func rules() -> Dictionary:
	if _rules.is_empty():
		_rules = JSON.parse_string(FileAccess.get_file_as_string("res://data/battle_rules.json"))
	return _rules

static func frame(id: String) -> Dictionary:
	return rules().chassis.get(id, rules().chassis.medium)

static func base(id: String) -> Dictionary:
	var index := "signature" if id.begins_with("sig_") else ("exclusive" if id.begins_with("ex_") else id)
	return rules().ammo.get(index, rules().ammo.pop)

static func spec(id: String, pilot: Dictionary, mods: Dictionary = {}, rank: int = 0, local := false) -> Dictionary:
	var out:Dictionary=mods.get("custom_stock",{}).get(id,base(id)).duplicate()
	if local or int(out.initial) < 0:
		return out
	var special := id.begins_with("sig_") or id.begins_with("ex_")
	var native:bool = id.begins_with("sig_") or id == pilot.get("signature_shell","")
	if native and pilot.get("signature_bonus",{}).get("type","") == "ammo":
		out.initial += int(pilot.signature_bonus.get("delta",1))
	if pilot.get("kit","") == "grove" and id in ["confetti","comet","inferno","geyser","foam","foamstack","sandstar","frost"]:
		out.initial += 1
	if special and rank >= 2:
		out.initial += 1
		out.refill_cd *= 0.8
	if id.begins_with("ex_"):
		out.initial += int(pilot.get("ex_ammo",0))
	out.initial += int(mods.get("ammo_bonus",0))
	out.capacity += int(mods.get("ammo_bonus",0))
	out.initial = mini(int(out.initial),int(out.capacity))
	if out.refill_cd == 0 and mods.get("factory",false):
		out.refill_cd = 50.0
		out.auto_limit = 1
	if out.refill_cd > 0:
		out.refill_cd *= float(mods.get("refill_mult",1))
		out.auto_limit = mini(int(out.capacity),int(out.auto_limit)+int(mods.get("extra_limit",0)))
	return out

static func entry_stock(id:String, s:Dictionary, mods:Dictionary) -> int:
	if int(s.initial)<0:
		return -1
	var carried:Dictionary = mods.get("stock",{})
	var n := int(carried[id])+int(mods.get("ammo_bonus",0)) if carried.has(id) else int(s.initial)
	return clampi(n,0,int(s.capacity))

static func supply_price(id:String)->int:
	return int(rules().shop.nuke if id=="nuke" else rules().shop.ammo)

static func supply_count(id:String)->int:
	return 1 if id=="nuke" else 2

static func shell_weight(id:String,mods:Dictionary) -> int:
	return ceili(float(base(id).weight)*float(mods.get("mass_mult",1.0)))

static func cost(kit: Dictionary, local := false, mods: Dictionary = {}) -> int:
	var total := 0
	for id in kit.ammo:
		if id != "":
			total += shell_weight(id,mods)
	if not local:
		for id in kit.skills:
			total += int(rules().skill_weight.get(id,0))
		for id in kit.get("modules",[]):
			total += int(rules().module_weight.get(id,0))
	return total

static func capacity(chassis: String, rank: int, mods: Dictionary = {}) -> int:
	return int(frame(chassis).weight)+(15 if rank>=3 else 0)+int(mods.get("weight_bonus",0))

static func max_hp(chassis: String, mods: Dictionary = {}) -> int:
	if mods.has("hp_override"): return int(mods.hp_override)
	return maxi(1,roundi(float(frame(chassis).hp)*float(mods.get("hull_mult",1.0))) + int(mods.get("hull_bonus",0)))

var inventory: Dictionary = {}
var clocks: Dictionary = {}
var specs: Dictionary = {}
var last_shot := ""
var gate := 0.0
var gate_max := 1.0
var reserve := false

func configure(slots: Array, pilot: Dictionary, mods: Dictionary, rank: int, local: bool) -> void:
	specs.clear()
	inventory.clear()
	clocks.clear()
	gate = 0.0
	reserve = false
	for id in slots:
		if id == "" or specs.has(id):
			continue
		var s := spec(id,pilot,mods,rank,local)
		specs[id] = s
		inventory[id] = entry_stock(id,s,mods)
		clocks[id] = minf(float(mods.get("clocks",{}).get(id,0)),float(s.refill_cd)) if inventory[id]<s.auto_limit else 0.0

func tick(dt: float, rate := 1.0) -> void:

	gate -= dt*rate
	if gate < 1e-8:
		gate = 0.0
	for id in specs:
		var s: Dictionary = specs[id]
		if s.refill_cd <= 0 or inventory[id] >= s.auto_limit:
			clocks[id] = 0.0
			continue
		clocks[id] += dt
		while clocks[id]+0.00001 >= s.refill_cd and inventory[id] < s.auto_limit:
			clocks[id] = maxf(0,clocks[id]-s.refill_cd)
			inventory[id] += 1
		if inventory[id] >= s.auto_limit:
			clocks[id] = 0.0

func supply(id: String, amount: int) -> int:
	if not specs.has(id) or inventory[id] < 0 or amount <= 0:
		return 0
	var before := int(inventory[id])
	inventory[id] = mini(int(specs[id].capacity),before+amount)
	if inventory[id] >= specs[id].auto_limit:
		clocks[id] = 0.0
	return int(inventory[id])-before

func has_rounds() -> bool:
	for n in inventory.values():
		if n != 0:
			return true
	return false

func commit(id: String, interval: float, free_round := false) -> bool:
	if gate > 0.0 or not inventory.has(id) or inventory[id] == 0:
		return false
	if inventory[id] > 0 and not free_round:
		inventory[id] -= 1
	gate_max = maxf(0.01,interval)
	gate = interval
	last_shot = id
	return true


func can_refill() -> bool:
	for id in specs:
		if specs[id].refill_cd > 0 and inventory[id] < specs[id].auto_limit:
			return true
	return false
