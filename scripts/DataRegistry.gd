class_name GameDataRegistry
extends Node


var pilots: Array[Dictionary] = []
var pilots_by_id: Dictionary = {}

var shells: Array[Dictionary] = []
var shells_by_id: Dictionary = {}

var weapons: Array[Dictionary] = []
var weapons_by_id: Dictionary = {}

var cosmetics: Array[Dictionary] = []
var cosmetics_by_id: Dictionary = {}

var maps: Array[Dictionary] = []
var maps_by_id: Dictionary = {}

var passives: Array[Dictionary] = []
var passives_by_id: Dictionary = {}

var campaign_stages: Array[Dictionary] = []
var campaign_by_id: Dictionary = {}

var endless_data: Dictionary = {}

var stories: Dictionary = {}
var art_data: Dictionary = {}
var load_errors: Array[String] = []
var _texture_cache: Dictionary = {}


func _ready() -> void:
	reload_all()


func reload_all() -> void:
	load_errors.clear()
	pilots.clear()
	pilots_by_id.clear()
	shells.clear()
	shells_by_id.clear()
	weapons.clear()
	weapons_by_id.clear()
	cosmetics.clear()
	cosmetics_by_id.clear()
	maps.clear()
	maps_by_id.clear()
	passives.clear()
	passives_by_id.clear()
	campaign_stages.clear()
	campaign_by_id.clear()
	endless_data.clear()

	_load_table("res://data/pilots.json", pilots, pilots_by_id)
	_load_table("res://data/shells.json", shells, shells_by_id)
	_load_table("res://data/weapons.json", weapons, weapons_by_id)
	_load_table("res://data/cosmetics.json", cosmetics, cosmetics_by_id)
	_load_table("res://data/maps.json", maps, maps_by_id)
	_load_table("res://data/passives.json", passives, passives_by_id)
	_load_table("res://data/campaign.json", campaign_stages, campaign_by_id)
	_load_raw_dict("res://data/endless.json", endless_data)

	stories.clear()
	_load_raw_dict("res://data/stories.json",stories)
	art_data.clear()
	_load_raw_dict("res://data/art.json",art_data)
	for p in pilots:
		p.ex_ammo = int(get_weapon(ArtUI.exclusive_id(p)).get("perk",{}).get("ammoDelta",0))
	for w in weapons:
		var legend:String=art_data.get(w.exclusive_pilot_id,{}).get("legend","")
		if legend!="":
			w.name=legend


func _load_table(path: String, out_array: Array[Dictionary], out_map: Dictionary) -> void:
	if not FileAccess.file_exists(path):
		var msg := "Missing data file: %s" % path
		load_errors.append(msg)
		push_error("[DataRegistry] " + msg)
		return

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		var msg := "Failed to open data file: %s" % path
		load_errors.append(msg)
		push_error("[DataRegistry] " + msg)
		return

	var text := file.get_as_text()
	file.close()

	var json := JSON.new()
	var err := json.parse(text)
	if err != OK:
		var msg := "JSON parse error in %s at line %d: %s" % [path, json.get_error_line(), json.get_error_message()]
		load_errors.append(msg)
		push_error("[DataRegistry] " + msg)
		return

	var data: Variant = json.data
	if typeof(data) != TYPE_DICTIONARY or not data.has("items") or typeof(data["items"]) != TYPE_ARRAY:
		var msg := "Unexpected schema in %s (expected {items: [...]})" % path
		load_errors.append(msg)
		push_error("[DataRegistry] " + msg)
		return

	for item in data["items"]:
		if typeof(item) == TYPE_DICTIONARY and item.has("id"):
			var entry: Dictionary = item
			out_array.append(entry)
			out_map[str(entry["id"])] = entry


func get_pilot(pilot_id: String) -> Dictionary:
	return pilots_by_id.get(pilot_id, {})


func get_shell(shell_id: String) -> Dictionary:
	return shells_by_id.get(shell_id, {})


func get_weapon(weapon_id: String) -> Dictionary:
	return weapons_by_id.get(weapon_id, {})


func get_cosmetic(cosmetic_id: String) -> Dictionary:
	return cosmetics_by_id.get(cosmetic_id, {})


func get_map(map_id: String) -> Dictionary:
	return maps_by_id.get(map_id, {})


func get_passive(passive_id: String) -> Dictionary:
	return passives_by_id.get(passive_id, {})


func get_campaign_stage(stage_id: String) -> Dictionary:
	return campaign_by_id.get(stage_id, {})


func _load_raw_dict(path: String, out_dict: Dictionary) -> void:
	if not FileAccess.file_exists(path):
		var msg := "Missing data file: %s" % path
		load_errors.append(msg)
		push_error("[DataRegistry] " + msg)
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		load_errors.append("Failed to open: %s" % path)
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or typeof(json.data) != TYPE_DICTIONARY:
		load_errors.append("Invalid JSON dict: %s" % path)
		return
	for k in json.data.keys():
		out_dict[k] = json.data[k]


func get_cosmetics_by_category(category: String) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for c in cosmetics:
		if str(c.get("category", "")) == category:
			res.append(c)
	return res


func load_texture(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if _texture_cache.has(res_path):
		return _texture_cache[res_path]

	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			tex = loaded

	if tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.new()
			if img.load(abs_path) == OK:
				tex = ImageTexture.create_from_image(img)

	if tex != null:
		_texture_cache[res_path] = tex
	return tex
