class_name CombatInfo
extends RefCounted


const UTILITY := {
	"boost":["向上初速","%d 像素/秒","喷射时间","0.52 秒","垂直起飞，越过地形。空中可转向、蓄力、开炮。"],
	"shield":["增加护盾","18 点","叠加上限","40 点","立即生效，持续至受到伤害。护盾已达 40 点时不会消耗冷却。"],
	"dash":["后撤初速","250 像素/秒","向上初速","110 像素/秒","立即取消蓄力，向炮口反方向跳开。保留当前弹药。"],
	"aps":["拦截半径","124 像素","有效时间","4 秒","自动摧毁第一枚进入范围的敌弹，拦截成功后效果结束。"],
	"bridge":["覆盖范围","左右各 128 像素","平台宽度","57 像素","填起车体下方的凹地，中央形成平台，两侧衔接缓坡。"],
	"flare":["作用半径","158 像素","持续时间","3 秒","打断制导，将逼近的敌弹向外弹开。每枚弹只偏转一次。"],
	"repair":["恢复耐久","12 点","作用对象","自己","立即修复，不能超过最大耐久。满耐久不会消耗技能。"],
	"scan":["目标预判","1.1 秒后","显示时间","4 秒","根据目标移动估计位置，显示推荐发射角度和力度。"],
	"mine":["触发距离","62 像素","布设上限","4 枚","在车下布雷。敌人靠近时引爆，基础伤害 29。超出上限会替换最早一枚。"],
	"turbo":["开火冷却","立即清零","补充弹药","0 发","可立刻再开一炮。弹仓继续独立装填。主炮就绪时不消耗技能。"],
	"cloak":["隐藏时间","3 秒","作用对象","敌方瞄准","让敌方暂时失去锁定，已经在空中的炮弹仍会造成伤害。"],
	"vortex":["牵引速度","98 像素/秒","持续时间","2.5 秒","记录最近敌人的横坐标，把靠近你的目标向该位置拉回。"],
	"jump":["向上初速","%d 像素/秒","喷射时间","0.3 秒","快速跃起躲开低弧炮弹，空中仍可瞄准开火。"],
	"overrun":["移动速度","×1.75","持续时间","4 秒","加快履带并增强抓地力，便于冲出弹坑。蓄力时仍会停车。"],
	"phase":["位移距离","195 像素","移动方向","炮口朝向","取消蓄力，穿过沿途的战车或障碍后落地，最远到地图边界。"],
	"anchor":["减伤","35%","最长时间","5 秒","固定车体，免受后坐与击退。再次按下可提前解除。"],
	"deflect":["偏转半径","158 像素","持续时间","3 秒","将来弹向外推开，解除制导。可连续处理多枚不同的敌弹。"],
	"reactive":["触发伤害","至少 12 点","抵消次数","1 次","抵消下一次达到门槛的伤害。小额伤害不会消耗这层装甲。"],
	"mirror":["反射半径","115 像素","持续时间","2 秒","拦截进圈的敌弹，向发射者回击。回击继承来弹的基础伤害。"],
	"wall":["生成距离","前方 78 像素","堆筑半径","42 像素","在炮口朝向筑起泡沫墙，能拦截低弧弹，也会挡住自己的炮口。"],
	"borer":["开凿次数","6 次","每次半径","34 像素","朝炮口方向开凿，最远中心距车体 145 像素。动态地形中同时夯实洞壁，基岩不可破坏。"],
	"turret":["基础伤害","每发 11 点","持续时间","12 秒","部署固定炮台，0.4 秒后首射，之后每 2.75 秒攻击一次最近敌人。"],
	"medic":["每次修复","3 点","持续时间","12 秒","跟随战车，每 2 秒修复一次，最多恢复 18 点耐久。"],
	"twin":["追加副弹","1 枚","基础伤害","每枚 15 点","下一炮附带平行副弹，副弹不额外消耗弹药。"],
	"powder":["初速加成","+30%","有效次数","下一炮","增加射程，瞄准线同步变化。取消蓄力会保留强化。"],
	"detonate":["引爆范围","全地图","作用对象","己方在途弹","立刻引爆所有飞行中的己方炮弹。没有可引爆目标时不消耗技能。"],
	"copy":["免消耗","1 发","有效次数","下一炮","下一炮不扣库存，适用于不能再生的特殊弹。开火冷却照常计算。"],
	"emp":["干扰半径","590 像素","干扰时间","约 3 秒","范围内敌人暂停瞄准与射击，在途炮弹继续飞行。附近无敌人时不消耗技能。"],
	"smoke":["瞄准误差","×3","持续时间","6 秒","干扰敌人计算射角和力度，对已经发射的炮弹无效。"],
	"wind":["顺风风速","5 米/秒","持续时间","6 秒","风向随炮口左右朝向改变。双方新发射的炮弹都会受影响。"],
	"decoy":["存在时间","5 秒","放置位置","当前车位","留下静止的诱饵，引开敌人的瞄准。放下后及时离开原位。"],
	"ice":["冷冻半径","590 像素","减速时间","约 5 秒","打断范围内敌人的移动，并使其移速降低 35%。附近无敌人时不消耗技能。"],
	"radar":["侦察范围","全地图","持续时间","8 秒","标出敌方位置、距离和剩余耐久，便于追踪画面外的敌人。"],
	"airdrop":["补充弹数","2 发","受益弹仓","随机 1 个","随机选择一个未满的有限弹仓。可以超过自动恢复上限，但不能超过容量。"],
	"airstrike":["轰炸次数","3 次","基础伤害","每发 23 点","锁定最近敌人当前的位置。0.3 秒后首击，随后每隔 0.28 秒落下一发。"],
	"rewind":["回溯时间","约 3 秒","回溯内容","位置","取消蓄力并回到先前位置，保留当前耐久和弹药。需要先记录一段行驶轨迹。"],
	"convert":["消耗护盾","8 点","装填推进","8 秒","推进所有可自动装填的弹仓，不影响主炮冷却。护盾不足或无弹仓在装填时无效。"]
}
const SIGNATURE := {
	"lab":["减伤","60%","持续时间","5 秒","启动堡垒装甲，降低直接命中、溅射和环境伤害。"],
	"control":["拦截半径","124 像素","持续时间","6 秒","同时开启火控计算机和主动拦截。拦下第一枚来弹后，火控仍继续工作。"],
	"spark":["初速加成","+30%","追加副弹","1 枚","下一炮同时获得超压和双联强化。副弹基础伤害 15，不额外消耗库存。"],
	"grove":["增加护盾","14 点","维修时间","12 秒","立刻获得护盾。跟随的无人机每 2 秒恢复 3 点耐久，最多恢复 18 点。"],
	"rush":["开火冷却流速","×2.5","持续时间","3 秒","主炮冷却加速，弹仓自动装填的速度保持不变。"],
	"splash":["增加护盾","12 点","恢复耐久","8 点","同时修复战车并为自身追加护盾。"]
}
const ULTIMATE := {
	"lab":["轨道打击","3 发","基础伤害","每发 23 点","锁定最近敌人的当前位置，0.3 秒后首击，后两发间隔 0.28 秒，横向间距 40 像素。"],
	"control":["追踪弹","3 枚","基础伤害","每枚 23 点","朝炮口方向发射三枚制导弹，自动追踪附近目标。"],
	"spark":["追加副弹","6 枚","基础伤害","每枚 15 点","下一炮向两侧追加六枚副弹，不额外消耗弹药。"],
	"grove":["恢复耐久","25 点","增加护盾","30 点","同时展开 3 秒反射屏障，拦截半径 115 像素。"],
	"rush":["开火冷却流速","×2.5","持续时间","6 秒","立即清除当前开火冷却，移速提升至 1.75 倍。弹仓独立补充。"],
	"splash":["水平距离","870 像素内","基础伤害","每发 37 点","向范围内的每个敌人投下一发水弹，并令其减速 35%，持续约 5 秒。"]
}

static func seconds(value:float) -> String:
	return (str(roundi(value)) if is_equal_approx(value,roundf(value)) else String.num(value,2))+" 秒"

static func skill(id:String,pilot:Dictionary,frame:String,stars:Dictionary,mods:Dictionary) -> Dictionary:
	var driver := id in ["special","ultimate"]
	var ultimate := id=="ultimate"
	var data := SortieLoadout.driver_skill(pilot,ultimate) if driver else SortieLoadout.skill(id)
	var entries:Dictionary = (ULTIMATE if ultimate else SIGNATURE) if driver else UTILITY
	var key:String = pilot.kit if driver else id
	var values:Array = entries[key].duplicate()
	var cd := float(data.cd)*float(mods.get("skill_cd_mult",1))*float(stars.get("skill_cd_mult",1))
	var cost := int(Arsenal.rules().skill_weight.get(id,0))
	if id in ["boost","jump"]:
		var jet := float(Arsenal.frame(frame).jet)
		values[1] = values[1]%roundi((425 if id=="boost" else 320)*jet)
		if id=="boost" and mods.get("double_boost",false):
			values[4] += " 冷却中可再升空一次，初速 %d 像素/秒。"%roundi(310*jet)
	var rank := int(stars.get("rank",0))
	var requirement := "100 能量" if ultimate else seconds(cd)
	var notes := "技能效果按当前底盘、命座和远征强化计算。"
	if ultimate:
		notes = "每秒恢复 %s 能量，主炮开火 +6，击伤敌方耐久也能回能。"%("2.35" if rank>=5 else "1.35")
		if rank>=4: notes += " 发动时护盾 +15。"
		if rank>=6: notes += " 各弹仓 +1 发，清空开火冷却，12 秒内每炮额外发射 2 枚副弹。"
	elif not mods.is_empty() and (id in ["medic","repair"] or (id=="special" and key in ["grove","splash"])):
		notes = "远征途中持续冷却。离开交战范围也能恢复此技能。"
	elif cd < float(data.cd):
		notes = "已计入冷却加成，原始冷却 "+seconds(float(data.cd))+"。"
	return {"id":id,"name":data.name,"kind":("终极技" if ultimate else "驾驶员技") if driver else "通用辅助",
		"primary":("消耗  " if ultimate else "冷却  ")+requirement+"    ·    载重 %d"%cost,
		"secondary":values[0]+" "+values[1]+"    "+values[2]+" "+values[3],"description":values[4],
		"fields":[[values[0],values[1]],[values[2],values[3]],["发动消耗" if ultimate else "冷却时间",requirement],["载重",str(cost)]],
		"notes":notes,"cd":cd,"skill":true}

static func weapon_effects(shell:Dictionary,local:=false) -> String:
	var p:Dictionary=shell.get("perk",{})
	if p.is_empty(): return ""
	var values:=PackedStringArray()


	if not local and p.has("ammoDelta"): values.append("初装+%d 发"%p.ammoDelta)
	if p.has("damagePct"): values.append("伤害+%d%%"%p.damagePct)
	if p.has("radiusDelta"): values.append("扩大溅射")
	if p.has("windResist"): values.append("抗风 %d%%"%roundi(p.windResist*100.))
	if p.has("knockbackPct"):
		values.append(("牵引" if shell.kind=="vortex" else "水平击退")+"+%d%%"%p.knockbackPct)
	if p.has("bouncesDelta"): values.append("弹跳+%d 次"%p.bouncesDelta)
	if p.has("healOnHit"): values.append("命中自修 %d"%p.healOnHit)
	if p.has("burnBonus"): values.append("对敌追加 %d 点"%p.burnBonus)
	if p.get("empDrain",false):
		values.append("下回合行动力降至 %d%%"%roundi(TankUnit.EMP_FUEL*100.) if local else "干扰 %d 秒"%ShotRules.STATUS_SECONDS)
	if p.get("frostSlow",false):
		values.append("下回合行动力降至 %d%%"%roundi(TankUnit.FROST_FUEL*100.) if local else "减速 %d%%"%roundi((1.-TankUnit.FROST_SPEED)*100.))
	return "「%s」"%p.badge+"，".join(values)

static func ammo(reg:GameDataRegistry,id:String,pilot:Dictionary,stars:Dictionary,mods:Dictionary,local:=false,gravity:=1.) -> Dictionary:
	var shell := ShotRules.resolve(reg,id).duplicate(true)
	var passive := "" if local else str(pilot.kit)
	var bonus := 0.0 if local else ShotRules.damage_bonus(pilot)+float(mods.get("dmg_bonus",0))
	ShotRules.prepare(shell,id,passive,gravity,false)
	ShotRules.apply_power(shell,id,pilot,bonus,local,stars)
	var spec := Arsenal.spec(id,pilot,mods,int(stars.get("rank",0)),local)
	var stock := Arsenal.entry_stock(id,spec,mods)
	var weight := Arsenal.shell_weight(id,mods)
	var fire_cd := float(spec.fire_cd)*float(mods.get("reload_mult",1))*float(stars.get("reload_mult",1))
	var kind := str(shell.kind)
	var sim := str(shell.get("sim",kind))
	var radius := ShotRules.hit_radius(sim,float(shell.radius)*ShotRules.CRATER_RADIUS_SCALE)
	var shots := maxi(1,int(shell.get("scatter",1)))
	var damage := ShotRules.impact_damage(shell)
	var cap := ShotRules.salvo_cap(float(shell.mult))
	if sim!="nuke":
		damage = mini(cap,damage)
	var value := "%d 点"%damage if shots==1 else "%d × %d 枚"%[damage,shots]
	var rounds := "无限" if stock<0 else "%d / %d 发"%[stock,spec.capacity]
	var refill := "无需装填" if stock<0 else "仅靠补给"
	var limit := "无限" if stock<0 else "不自动恢复"
	if spec.refill_cd > 0:
		refill = seconds(spec.refill_cd)+" / 发"
		limit = "%d 发"%spec.auto_limit
	var ex := id.begins_with("ex_")
	var sig := id.begins_with("sig_")
	var tag := "神铸专武" if ex else ("驾驶员专属弹" if sig else str(shell.tag))
	var speed := roundi(TankUnit.MAX_LAUNCH_SPEED*float(shell.physics.get("speed_scale",1.)))
	var wind := roundi(100.*ShotRules.drift_factor(shell,passive))
	var summary := str(shell.get("description",""))
	if sim=="mist":
		summary = "落点距自己 92 像素以内时恢复 %d 耐久，不伤自己。能灭火，不挖坑。"%ShotRules.MIST_HEAL
	elif sim=="chain":
		summary = "落点周围 192 像素内电击，伤害随距离衰减。水中目标额外受 15% 伤害。"
	elif sim=="frost":
		summary="生成冰壳。目标下回合行动力减至 %d%%。"%roundi(TankUnit.FROST_FUEL*100.) if local else "生成冰壳。减速 %d%%，持续 %d 秒。目标已入水时持续 %d 秒。"%[roundi((1.-TankUnit.FROST_SPEED)*100.),ShotRules.STATUS_SECONDS,ShotRules.STATUS_SECONDS+ShotRules.WET_ICE_EXTRA]
	elif sim=="emp":
		summary="敌我均受影响。下回合行动力减至 %d%%。"%roundi(TankUnit.EMP_FUEL*100.) if local else "干扰 %d 秒。敌方中断瞄准，自己被波及时无法使用技能。"%ShotRules.STATUS_SECONDS
	elif sim=="ricochet3":
		var hops:=int(shell.physics.hops)+int(shell.get("perk",{}).get("bouncesDelta",0))
		summary="最多弹地 %d 次，碰车即炸。每跳增伤 10%%，最多计 3 次。"%hops
	elif sim=="nuke":
		summary = "大范围爆破，同样会伤及自己。"+("远征强化已启用自动装填。" if spec.refill_cd>0 else "仅靠补给恢复库存。")
	var perk := weapon_effects(shell,local)
	if not perk.is_empty():
		summary += "\n"+perk
	var extras := {"split":2,"prism":2,"airburst":4,"cluster":5,"meteor":3,"geyser":3}
	var note := "单枚基础伤害 %d。直击按当前配装计算，未扣除目标防护。溅射伤害随距离衰减。"%shell.damage
	if shots>1 or kind in extras:
		note = ("主弹之外另有 %d 枚子弹。"%extras[kind] if kind in extras else "多发齐射。")+"同一轮对同一目标合计最多 %d 点，未计目标防护。"%cap
	var effects:Dictionary=shell.get("perk",{})
	if not local and effects.get("empDrain",false) and sim!="emp":
		note+=" 命中打断敌方瞄准，已发射的炮弹继续飞行。"
	if not local and effects.get("frostSlow",false) and sim!="frost":
		note+=" 减速持续 %d 秒，水中时长相同。"%ShotRules.STATUS_SECONDS
	if local:
		note += " 每回合装填时钟前进 5 秒。"
	var timing := "每回合 1 炮" if local else seconds(fire_cd)
	var second := "备弹 "+rounds
	if stock>=0:
		second += "   ·   "+(seconds(spec.refill_cd)+" 补 1 发" if spec.refill_cd>0 else "仅靠补给")
	return {"id":id,"name":shell.name,"kind":tag,"damage":damage,"shots":shots,"radius":radius,"fire_cd":fire_cd,"refill_cd":spec.refill_cd,"stock":stock,
		"primary":"伤害 "+value+"   ·   "+timing+"   ·   载重 %d"%weight,
		"secondary":second,"description":summary,"notes":note,"skill":false,
		"fields":[["直击伤害",value],["溅射半径","%.1f 像素"%radius],["开火间隔",timing],["载重",str(weight)],
			["出击 / 容量",rounds],["自动装填",refill],["恢复上限",limit],["满蓄初速","%d 像素/秒"%speed],
			["受风系数","%d%%"%wind],["重力系数","%.2f 倍"%float(shell.physics.get("gravity_scale",1.))]]}
