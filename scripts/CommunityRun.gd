class_name CommunityRun
extends RefCounted


const R:=preload("res://scripts/EndlessRules.gd")
var library:CommunityCatalog
var spec:Dictionary={}
var state:Dictionary={}
var pilot:Dictionary={}
var selected:String
var kit:Array=[]
var skills:Array[String]=[]
var stages:Array=[]
var options:Array=[]
var done:=false
var _rng:=RandomNumberGenerator.new()
var earned:Dictionary={}
var single:=false
var caption:=""

func _init(db:CommunityCatalog)->void:
	library=db
	_rng.randomize()

func start(id:String,as_pilot:="")->void:
	var record:Dictionary=library.records[id]
	selected=id
	spec=record if record.kind=="run" else library.fresh("run")
	caption=record.name
	single=record.kind!="run"
	stages=[]
	kit=[]
	earned={}
	options=[]
	done=false
	var starter:=library.fresh("stage")
	starter.name="靶场演练"
	starter.enemies=["tank"]
	if record.kind=="stage": stages.append(record)
	if record.kind=="enemy": starter.enemies=[id]
	if record.kind=="pilot": spec.pilot=id
	if record.kind=="upgrade": spec.upgrades=[id]
	if record.kind=="ammo": spec.ammo=[id,"pop"]
	for key in spec.stages: stages.append(library.records[key])
	if stages.is_empty(): stages.append(starter)
	var pid:=str(as_pilot if as_pilot!="" else spec.pilot)
	var personal:Dictionary=library.records.get(pid,{})
	var base:=library.reg.get_pilot(personal.get("base",pid))
	pilot=base.duplicate(true)
	skills=SortieLoadout.normalize_skills(personal.get("skills",[]))
	var frame:=SortieLoadout.chassis(pilot)
	var hp:=Arsenal.max_hp(frame)
	if personal:
		pilot.name=personal.name
		pilot["creator_name"]=true
		pilot.stats.armor=int(personal.shield)
		pilot.stats.dmg=0
		pilot["portrait"]=library.picture(personal,"portrait")
		pilot["body"]=library.picture(personal,"body")
		frame=personal.frame
		hp=int(personal.hp)
	state=R.new_run(pilot,0,frame,spec.drive)
	state.max_hp=hp
	state.hp=hp
	state.scrap=0
	state.dmg_bonus=float(personal.get("power",100))*.01-1.
	state.route="start"
	kit=spec.ammo.duplicate()
	if not kit and personal: kit=personal.ammo.duplicate()
	if not kit: kit=["pop","rapid","soda","drill","inferno"]
	if record.kind=="upgrade": grant(id)

func stage()->Dictionary:
	return stages[(int(state.wave)-1)%stages.size()]

func _ammo(id:String,data:Dictionary,mods:Dictionary)->void:
	if not library.records.has(id) or data.has(id): return
	var custom:Dictionary=library.records[id]
	var sd:=library.reg.get_shell(custom.base).duplicate(true)
	sd.merge({"id":id,"name":custom.name,"damage":int(custom.damage),"radius":int(custom.radius),
		"model":library.picture(custom,"body"),"template":custom.base,"custom_gate":float(custom.gate)},true)
	sd.physics.speed_scale=float(custom.speed)*.01
	sd.physics.gravity_scale=float(custom.gravity)*.01
	data[id]=sd
	var free:bool=custom.supply=="free"
	mods.custom_stock[id]={"fire_cd":float(custom.gate),"weight":0,"initial":-1 if free else int(custom.initial),
		"capacity":maxi(int(custom.initial),int(custom.limit)),"auto_limit":0 if free else int(custom.limit),"refill_cd":0. if free else float(custom.refill)}

func _foe(id:String,rounds:Dictionary,mods:Dictionary)->Dictionary:
	var item:Dictionary=library.records.get(id,{})
	var role:=str(item.get("role",id))
	var base:=str(item.get("base","algebra"))
	var data:=library.reg.get_pilot(base).duplicate(true)
	var life:=int(item.get("hp",{"tank":62,"scout":47,"turret":69,"guard":78,"drone":36,"repair":63,"boss":162}[role]))
	data.name=item.get("name",Frontier.ROLES[role])
	data.stats.armor=int(item.get("shield",{"guard":25,"boss":15}.get(role,4)))
	data.stats.dmg=0
	data["body"]=library.picture(item,"body")
	data["portrait"]=library.picture(item,"portrait")
	data["creator_name"]=true
	var shell:=str(item.get("round","pop"))
	_ammo(shell,rounds,mods)
	var growth:=1.+minf(25.,float(spec.growth)*.01*(int(state.wave)-1))
	return {"role":role,"pilot":data,"hp":mini(99999,roundi(life*growth)),"round":shell,
		"power":float(item.get("power",65))*.01,"pace":float(item.get("pace",100))*.01,"interval":float(item.get("interval",0.))}

func config()->Dictionary:
	var level:=stage()
	var mods:=R.modifiers(state)
	mods["custom_stock"]={}
	var rounds:={}
	for id in kit: _ammo(id,rounds,mods)
	var foes:=[]
	var chief:={}
	for key in (level.enemies if level.enemies else ["tank"]):
		var enemy:=_foe(key,rounds,mods)
		if enemy.role=="boss":
			chief=R.BOSSES[(int(state.wave)-1)%R.BOSSES.size()].duplicate()
			var strike:String=library.records.get(key,{}).get("strike","wave")
			if strike=="off":
				chief.shell=""
				chief.hint="留意主炮，瞄准装甲舱。"
			elif strike!="wave":
				for plan:Dictionary in R.BOSSES:
					if plan.shell==strike: chief=plan.duplicate()
			chief.name=enemy.pilot.name
		foes.append(enemy)
	var goal:=str(level.goal) if not chief else "boss"
	var plan:Dictionary=mods.mission
	plan.merge({"path":goal,"map":level.map,"boss":chief,"seed":int(level.seed),
		"repair":(14 if chief else 4)+(20 if goal=="rescue" else 0)+5*int(state.ranks.get("field_kit",0))+int(earned.get("heal",0))},true)
	mods["hp_override"]=int(state.max_hp)
	mods.shield+=int(earned.get("shield",0))
	mods.reload_mult=maxf(.2,float(mods.reload_mult)-.01*float(earned.get("reload",0)))
	mods.skill_cd_mult=maxf(.2,float(mods.skill_cd_mult)-.01*float(earned.get("skill",0)))
	mods.drive_mult=minf(3.,float(mods.drive_mult)+.01*float(earned.get("speed",0)))
	mods["custom_fan"]=mini(8,int(earned.get("fan",0)))
	mods["fan_power"]=mini(90,int(earned.get("fan_power",0)))
	if mods.fan_power and not mods.custom_fan and not mods.dual and not mods.barrage:
		mods.custom_fan=1
	var prefs:=SortieLoadout.read_preferences()
	return {"mode":"endless","wave":int(state.wave),"map_id":level.map,"seed":int(level.seed),"chassis":state.frame,
		"endless_mods":mods,"loadout":kit.duplicate(),"player_pilot_id":pilot.id,"enemy_pilot_id":foes[0].pilot.id,
		"keys":SortieLoadout.read_keys(prefs),"skills":skills.duplicate(),"live_soil":SortieLoadout.dynamic_terrain(prefs),
		"community":{"title":level.name,"pilot":pilot,"enemies":foes,"rounds":rounds,"surface":level.surface,"scenery":library.scenery(level),
		"last":single or (spec.loop=="once" and int(state.wave)>=stages.size())}}

func describe(id:String)->String:
	if R.UPGRADES.has(id): return R.UPGRADES[id].text
	var u:Dictionary=library.records[id]
	var extra:String={"skill":"，最多缩短至 20%","reload":"，最多缩短至 20%","speed":"，最快 300%","fan":"，最多 8 枚","fan_power":"，最多增加 90 点"}.get(u.effect,"")
	return "%s  %d%s。最多 %d 层。"%[CommunityCatalog.EFFECTS[u.effect],u.value,extra,u.cap]

func grant(id:String)->bool:
	if R.UPGRADES.has(id):
		if not R.grant(state,id): return false
	else:
		var rec:Dictionary=library.records.get(id,{})
		if rec.get("kind")!="upgrade" or int(state.ranks.get(id,0))>=rec.cap: return false
		state.ranks[id]=int(state.ranks.get(id,0))+1
		var amount:=int(rec.value)
		match rec.effect:
			"damage": state.dmg_bonus+=amount*.01
			"hull":
				state.max_hp+=amount
				state.hp+=amount
			_: earned[rec.effect]=int(earned.get(rec.effect,0))+amount
	return true

func settle(result:Dictionary)->void:
	var cfg:=config()
	done=not result.get("won",false) or bool(cfg.community.last)
	options=[]
	if not result.get("won",false): return
	R.carry(state,result)
	state.hp=mini(state.max_hp,int(result.remaining_hp)+int(cfg.endless_mods.mission.repair))
	if done: return
	state.perks=[]
	state.supply=""
	var allowed:Array=spec.upgrades.duplicate()
	if not allowed: allowed=R.UPGRADES.keys()
	var skip:=["weight","rig"]
	for key in R.DRIVES:
		if key!=spec.drive: skip.append_array([R.DRIVES[key].evolve,R.DRIVES[key].plus])
	for key in allowed:
		if key in skip: continue
		var item:Dictionary=library.records.get(key,R.UPGRADES.get(key,{}))
		if item.cap==0 or int(state.ranks.get(key,0))<item.cap: options.append(key)
	while options.size()>3: options.remove_at(_rng.randi_range(0,options.size()-1))
	state.wave=int(state.wave)+1

func pick(index:int)->bool:
	if done or index<0 or index>=options.size(): return false
	if not grant(options[index]): return false
	options.clear()
	return true

func draw(pool:Dictionary,n:int)->Array:
	var roster:Array=pool.roster if pool.roster else ["kugong","algebra","change"]
	var result:=[]
	for i in clampi(n,1,10):
		var first:bool=roster.size()==1 or _rng.randi_range(1,100)<=pool.chance
		result.append(roster[0] if first else roster[_rng.randi_range(1,roster.size()-1)])
	return result

func market()->Dictionary:
	var stock:={}
	var mods:Dictionary=config().endless_mods
	for id in kit:
		var s:=Arsenal.spec(id,pilot,mods)
		var before:=Arsenal.entry_stock(id,s,mods)
		var cost:=Arsenal.supply_price(id)
		var key:String=library.records.get(id,{}).get("base",id)
		var once:bool=key=="nuke" and state.nuke_wave==state.wave
		if key=="nuke": cost=Arsenal.supply_price(key)
		var count:=mini(Arsenal.supply_count(key),int(s.capacity)-before) if before>=0 else 0
		stock[id]={"price":cost,"stock":before,"cap":int(s.capacity),"add":count,"bought":once,
			"can":not once and count>0 and state.scrap>=cost,"bonus":mods.ammo_bonus,"auto":s.auto_limit}
	return stock

func shop(id:String)->bool:
	if done or state.wave<2: return false
	if id=="":
		var cost:=int(Arsenal.rules().shop.repair)
		if state.hp>=state.max_hp or state.scrap<cost: return false
		state.scrap-=cost
		state.hp=mini(int(state.max_hp),int(state.hp)+30)
		return true
	var chosen:Dictionary=market().get(id,{})
	if not chosen.get("can",false): return false
	var n:=int(chosen.stock)+int(chosen.add)
	state.stock[id]=maxi(0,n-int(chosen.bonus))
	if n>=chosen.auto: state.clocks[id]=0.
	if library.records.get(id,{}).get("base",id)=="nuke": state.nuke_wave=int(state.wave)
	state.scrap-=int(chosen.price)
	return true
