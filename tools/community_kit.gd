extends SceneTree


const Lib=preload("res://scripts/CommunityCatalog.gd")
const Trial=preload("res://scripts/CommunityRun.gd")
const Scene=preload("res://scenes/Battle.tscn")
const Media=preload("res://scripts/CommunityMedia.gd")
var registry:GameDataRegistry
var failures:=0

func _initialize()->void: call_deferred("_main")

func _schema()->Dictionary:
	var db:=Lib.new(registry)
	return {"format":Lib.FORMAT,"types":Lib.TYPES,"tips":Lib.TIPS,"fields":Lib.FIELDS,"choices":db._base,
		"limits":{"records":Lib.LIMIT,"file_bytes":Lib.MAX_BYTES,"image_bytes":Lib.MAX_IMAGE,
		"side":Lib.Media.MAX_SIDE,"pixels":Lib.Media.MAX_PIXELS,"heights":Lib.HEIGHTS,
		"gif_side":Lib.Media.Gif.MAX_SIDE,"gif_frames":Lib.Media.Gif.MAX_FRAMES,"gif_pixels":Lib.Media.Gif.PIXELS}}

func _verify(path:String,temp:String)->Dictionary:
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>Lib.MAX_BYTES: return {"error":"File inaccessible or too large"}
	var db:=Lib.new(registry,temp)
	var id:=db.import_item(f.get_as_text())
	f.close()
	if id=="": return {"error":db.error}
	var exported:=db.export_item(id)
	if exported=="": return {"error":db.error}
	var peer:=Lib.new(registry,temp)
	var peer_id:=peer.import_item(exported)
	if peer_id=="": return {"error":peer.error}
	var primary:Dictionary=peer.records[peer_id]
	var tour:=Trial.new(peer)
	var roster:Array=[""]
	if primary.kind=="pool":
		roster=primary.roster if primary.roster else ["kugong","algebra","change"]
		if tour.draw(primary,10).size()!=10: return {"error":"Pool did not draw ten"}
	var stages:=[]
	for who in roster:
		tour.start(peer_id,who)
		for wave in tour.stages.size():
			tour.state.wave=wave+1
			var cfg:=tour.config()
			var b:BattleController=Scene.instantiate()
			b.configure_battle(cfg)
			root.add_child(b)
			b.set_physics_process(false)
			var valid:=b.player_tank and b.enemy_tank and not b.current_shell().is_empty()
			if not b._bg or b._bg!=cfg.community.scenery.back(): valid=false
			if valid:
				for ammo in cfg.loadout:
					if not b._lookup_shell_or_weapon(ammo):
						valid=false
						break
			if valid:
				stages.append({"title":cfg.community.title,"pilot":cfg.community.pilot.name,"opponents":cfg.community.enemies.size(),"ammo":cfg.loadout.size()})
			b.free()
			if not valid: return {"error":"Scene failed at wave %d"%(wave+1)}
	return {"name":primary.name,"kind":primary.kind,"records":peer.records.size(),"roundtrip":true,"stages":stages}

func _prepare(args:PackedStringArray)->Dictionary:
	var kind:=args[2]
	var slot:=args[3]
	var mode:=args[4]
	var frame:=int(args[5])
	var focus:=Vector2(float(args[6]),float(args[7]))
	var zoom:=float(args[8])
	if not Lib.TYPES.has(kind) or not Lib.image_slots(kind).has(slot): return {"error":"Unknown image slot"}
	if mode not in ["keep","crop","pad"] or not focus.is_finite() or focus.clamp(Vector2.ZERO,Vector2.ONE)!=focus or not is_finite(zoom) or zoom<1. or zoom>4.:
		return {"error":"Invalid framing"}
	var f:=FileAccess.open(args[1],FileAccess.READ)
	if not f or not f.get_length() or f.get_length()>Media.LOCAL_BYTES: return {"error":"Invalid source or size"}
	var ready:=Media.prepare_local(f.get_buffer(f.get_length()))
	f.close()
	if ready.has("error"): return ready
	var data:=Media.decode(ready.bytes)
	if data.has("error"): return data
	if frame<0 or frame>data.frames.size(): return {"error":"Frame outside animation"}
	if mode!="keep":
		var source:=Marshalls.raw_to_base64(ready.bytes)
		var ratio:=Media.aspect_ratio(kind,slot)
		if data.frames.size()>1 and not frame:
			if mode!="crop": return {"error":"GIF accepts --fit keep or crop. Choose --frame N to pad a still."}
			ready=Media.crop_gif(source,ratio,focus,zoom)
		else:
			ready=Media.fit_still(source,ratio,mode=="crop",maxi(0,frame-1),focus,zoom)
	elif frame: ready=Media.pack_still(data.frames[frame-1])
	if ready.has("error"): return ready
	if mode!="keep" or frame: data=Media.decode(ready.bytes)
	if data.has("error"): return data


	return {"width":data.width,"height":data.height,"format":data.format,"frames":data.frames.size(),
		"encoded":Marshalls.raw_to_base64(ready.bytes)}

func _main()->void:
	registry=root.get_node("DataRegistry")
	var args:=OS.get_cmdline_user_args()
	var profile:GameProfileStore=root.get_node("ProfileStore")
	var before:=profile.profile.duplicate(true)
	if args.size()==1 and args[0]=="schema":
		print("GT_SCHEMA "+JSON.stringify(_schema()))
	elif args.size()==9 and args[0]=="prepare":
		var image:=_prepare(args)
		if image.has("error"):
			printerr(image.error)
			failures+=1
		else: print("GT_IMAGE "+JSON.stringify(image))
	elif args.size()>1 and args[0]=="verify":
		for i in range(1,args.size()):
			var temp:="user://kit-check-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
			var result:=_verify(args[i],temp)
			for filename in [temp,temp+".tmp"]:
				if FileAccess.file_exists(filename): DirAccess.remove_absolute(filename)
			if before!=profile.profile: result={"error":"Official save changed"}
			if result.has("error"): failures+=1
			result.file=args[i].get_file()
			print("GT_KIT "+JSON.stringify(result))
	else:
		printerr("Expected -- schema, -- verify FILE.json ... or -- prepare SOURCE KIND SLOT MODE FRAME X Y ZOOM")
		failures+=1
	quit(1 if failures else 0)
