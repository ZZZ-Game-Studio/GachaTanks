class_name ShotRules
extends RefCounted


const SPARK_KINDS := ["bounce","marble","mirror","split","scatter","glitter","cluster","shotgun","ricochet3","prism","airburst","boomerang"]
const CRATER_RADIUS_SCALE := 4.6
const MIST_HEAL := 22
const STATUS_SECONDS := 2
const WET_ICE_EXTRA := 1
const CONTACT_ROUNDS := ["pop","rapid","he"]

static func resolve(reg:GameDataRegistry, item_id:String) -> Dictionary:
	if item_id.begins_with("sig_"):
		var id := item_id.trim_prefix("sig_")
		var pilot := reg.get_pilot(id)
		if pilot.is_empty():
			return {}
		var base := reg.get_shell(pilot.signature_shell)
		var custom: Dictionary = base.duplicate(true)
		custom.merge(pilot.get("built_in_signature",{}),true)


		custom.sim = base.sim
		custom.description = base.description
		custom["name"] = str(reg.art_data[id].builtin)
		custom["id"] = item_id
		return custom
	var w := reg.get_weapon(item_id)
	if not w.is_empty():

		var base_s := reg.get_shell(str(w.get("kind", "pop")))
		if base_s.is_empty():
			for shell in reg.shells:
				if shell.kind == w.kind:
					base_s = shell
					break
		var merged := w.duplicate(true)
		if not base_s.is_empty():
			merged.sim = base_s.sim
			merged.description = base_s.description
			merged["physics"] = base_s.get("physics", {})
			merged["scatter"] = base_s.get("scatter", 1)
			merged["multi_blast"] = base_s.get("multi_blast", false)
		return merged
	return reg.get_shell(item_id)


static func prepare(data:Dictionary, id:String, passive:String, gravity:float, powder:bool) -> Dictionary:
	var perk:Dictionary = data.get("perk",{})
	data["radius"] = (float(data.get("radius",7))+float(perk.get("radiusDelta",0)))*(1.1 if passive=="lab" and id!="pop" else 1.0)
	var physics:Dictionary = data.get("physics",{})
	if powder:
		physics.speed_scale = float(physics.get("speed_scale",1.0))*1.3
	physics.gravity_scale = float(physics.get("gravity_scale",1.0))*gravity
	data.physics = physics
	return data

static func damage_bonus(pilot:Dictionary) -> float:
	return float(pilot.get("stats",{}).get("dmg",0))*.015

static func apply_power(data:Dictionary,shell_id:String,pilot:Dictionary,bonus:float,local:bool,stars:Dictionary,player:=true,enemy_mult:=1.) -> float:

	var perk: Dictionary = data.get("perk",{})
	var multiplier := 1.0+bonus
	if not local:
		multiplier *= float(stars.get("damage_mult",1.0)) if player else enemy_mult
		if pilot.get("kit","")=="spark" and str(data.kind) in SPARK_KINDS:
			multiplier *= 1.12
	if not local and player and str(data.kind) != "pop":

		multiplier *= 1.0 + 0.08 * maxf(0,float(data.get("custom_gate",SortieLoadout.cooldown(shell_id)))-2.0)
	data["mult"] = multiplier*(1+float(perk.get("damagePct",0))*0.01)
	if player and not local and (shell_id.begins_with("sig_") or shell_id==pilot.signature_shell):
		if pilot.signature_bonus.get("type")=="damage":
			data.mult *= 1.12
		if int(stars.get("rank",0))>=2:
			data.mult *= 1.18
	return multiplier

static func impact_damage(data:Dictionary,falloff:=1.,enemy:=true,wet:=false) -> int:
	var amount := roundi(float(data.damage)*float(data.get("mult",1.0))*falloff)
	var sim:String = data.get("sim",data.kind)
	if sim in ["bounce","marble","ricochet3","mirror"]:
		amount=roundi(amount*(1.+.10*clampi(int(data.get("banks",0)),0,3)))
	if sim=="boomerang" and data.get("returned",false):
		amount=roundi(amount*1.25)
	if wet and sim in ["spark","chain"]:
		amount=roundi(amount*(1.2 if sim=="spark" else 1.15))
	if sim=="pad" and not enemy:
		amount = roundi(amount*.5)
	if enemy:
		amount += int(data.get("perk",{}).get("burnBonus",0))
	return amount

static func cut_radius(sim:String,radius:float)->float:
	if sim in ["foam","foamstack","frost","sandstar","wall","bridge","pad","mist","heal","checksum"]: return 0.
	if sim=="acid": return 19.
	return maxf(14.,radius)*(1.55 if sim=="bloom" else 1.)

static func hit_radius(sim:String, radius:float) -> float:
	return 192.0 if sim=="chain" else maxf(115 if sim=="bunker" else 53,radius*1.9)

static func drift_factor(data:Dictionary,passive:String) -> float:
	var drift := float(data.get("physics",{}).get("wind_scale",1.0))*(0.85 if passive=="control" else 1.0)
	return drift * maxf(.1,1.-float(data.get("perk",{}).get("windResist",0)))

static func salvo_cap(mult:float) -> int:
	return roundi(46*mult)
