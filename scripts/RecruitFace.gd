extends Control


const Light = preload("res://scripts/RecruitLight.gd")
const BOLD = preload("res://assets/type/DisplaySans.otf")
const SERIF = preload("res://assets/type/DisplaySerif.otf")
const LATIN = preload("res://assets/type/BarlowCondensed_700Bold_Italic.ttf")
const CREST = preload("res://assets/brand/crest.svg")
const STAR = "res://assets/art/recruit/astrolabe.png"
const HOUSES = "res://assets/art/recruit/houses.png"
const SPECIAL = "res://assets/art/recruit/special.png"
const RECT := Rect2(0,0,400,500)

const BACKS := {
	"up_kugong":[STAR,Rect2(0,0,1122,1402)],
	"up_algebra":[HOUSES,Rect2(3,3,555,659)],
	"up_aegis":[HOUSES,Rect2(565,3,554,659)],
	"up_valkyrie":[HOUSES,Rect2(3,671,555,727)],
	"up_marshal":[HOUSES,Rect2(565,671,554,727)],
	"weapon":[SPECIAL,Rect2(5,3,636,800)],
	"cosmetic":[SPECIAL,Rect2(653,3,635,800)],
	"portrait_skin":[SPECIAL,Rect2(1300,3,636,800)]
}
const FOCUS := {"lim_marshal":.654,"lim_valkyrie":.609,"kugong":.502,"algebra":.658,"lim_aegis":.573,"std_xian":.615}
var data: Dictionary
var banner_id := ""
var front := false
var swatch: Texture2D
var emblem: Texture2D
var _preview: Control
var tone := Color.WHITE
var rank := 1

static func foil_color(tier: String) -> Color:
	if tier == "limited": return Color("#ffe082")
	if tier == "legendary": return Color("#ffae54")
	return UIStyle.tier_color(tier)

func setup(item:Dictionary, banner:String, face:bool) -> void:
	data = item
	banner_id = banner
	front = face
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rank = UIStyle.tier_rank(data.get("tier","common"))
	tone = foil_color(data.get("tier","common"))
	if not front:
		if BACKS.has(banner_id):
			emblem = load(BACKS[banner_id][0])
		return
	var id := str(data.get("id",""))
	var reg := get_node("/root/DataRegistry") as GameDataRegistry
	match str(data.get("kind","")):
		"pilot": swatch = data.custom_portrait if data.get("custom_portrait") is Texture2D else ArtUI.hero(id)
		"portrait_skin": swatch = PilotSkin.painting(id)
		"weapon": swatch = ArtUI.tex("gear",id,str(data.get("icon","")))
		"cosmetic":
			var icon := CosmeticCardPreview.new()
			icon.setup(reg.get_cosmetic(id))
			icon.mouse_filter = MOUSE_FILTER_IGNORE
			add_child(icon)
			_preview = icon
			resized.connect(_fit_icon)
			_fit_icon()
		_: swatch = ArtUI.tex("gear","credit")
	queue_redraw()

func _fit_icon() -> void:
	_preview.size = Vector2(300,218)
	_preview.position = size*Vector2(.125,.135)
	_preview.scale = size/RECT.size

func _standard_back() -> void:
	draw_rect(RECT, ArtUI.INK)
	var center := Vector2(200,220)
	Light.glow(self,center,305.,Color("#284e78",.7))
	for r in [170.,175.,179.]:
		draw_arc(center,r,0,TAU,100,Color(ArtUI.GOLD,.46),1.2,true)
	for i in 72:
		var dir:=Vector2.from_angle(i*TAU/72.)
		draw_line(center+dir*168,center+dir*(154 if i%6==0 else 162),ArtUI.GOLD,1.8,true)
	draw_texture_rect(CREST,Rect2(82,102,236,236),false)
	draw_string(SERIF,Vector2(0,385),"氪金坦克",HORIZONTAL_ALIGNMENT_CENTER,400,39,ArtUI.GOLD)
	draw_string(LATIN,Vector2(0,425),"G A C H A    T A N K S",HORIZONTAL_ALIGNMENT_CENTER,400,20,ArtUI.LIGHT)
	draw_rect(RECT.grow(-14), Color(ArtUI.GOLD,.63),false,2.)

func _portrait() -> void:
	var view := Rect2(6,6,388,384)
	var src := swatch.get_size()
	var win := view.size / maxf(view.size.x/src.x,view.size.y/src.y)
	var center := Vector2(FOCUS.get(str(data.id),.5),.43) * src
	var pos := (center-win*.5).clamp(Vector2.ZERO,src-win)
	draw_texture_rect_region(swatch,view,Rect2(pos,win))
	var clear := Color(ArtUI.INK,0.)
	draw_polygon(PackedVector2Array([Vector2(6,229),Vector2(394,229),Vector2(394,391),Vector2(6,391)]),PackedColorArray([clear,clear,ArtUI.INK,ArtUI.INK]))

func _face() -> void:
	draw_rect(RECT,ArtUI.INK)
	Light.glow(self,Vector2(200,215),238.,Color(tone,.26))
	if swatch:
		if str(data.get("kind","")) in ["pilot","portrait_skin"]:
			_portrait()
		else:
			draw_texture_rect(swatch,Rect2(79,59,242,242),false)
	var caption := str(data.get("name","星辉"))
	if caption.is_empty(): caption = "星辉"
	var subtitle := str(data.get("subtitle",""))
	var rank_up := bool(data.get("rank_up",false))
	if rank_up:
		subtitle = "命座 +1    ·    第 %d 阶" % int(data.get("rank",1))
	elif subtitle.length()>17:
		subtitle = subtitle.left(16)+"…"
	var badge := "初次获得" if data.get("is_new",false) else ("星辉 +%d" % int(data.get("fragments",0)))
	if data.get("community"): badge="社区试抽"
	var height := 23
	draw_rect(Rect2(15,15,135,38),Color("#031024dc"))
	draw_string(BOLD,Vector2(16,42),UIStyle.tier_label(str(data.get("tier","common"))),HORIZONTAL_ALIGNMENT_CENTER,132,height,tone)
	draw_rect(Rect2(243,15,142,38),Color("#031024dc"))
	draw_string(BOLD,Vector2(244,42),badge,HORIZONTAL_ALIGNMENT_CENTER,140,height,ArtUI.LIGHT)
	for i in rank:
		var pt := Vector2(200+(i-(rank-1)*.5)*38.,339.)
		Light.glow(self,pt,39.,Color(tone,.77))
		Light.five(self,pt,18.,tone)
		Light.five(self,pt+Vector2(-1,-2),11.,tone.lightened(.44))
	var fs := clampi(floori(362./maxi(1,caption.length())),19,36)
	if caption.length()>18:caption=caption.left(17)+"…"
	draw_string(BOLD,Vector2(12,404),caption,HORIZONTAL_ALIGNMENT_CENTER,376,fs,ArtUI.LIGHT)
	var subsize := clampi(floori(356./maxi(1,subtitle.length())),19,25)
	draw_string(BOLD,Vector2(12,455),subtitle,HORIZONTAL_ALIGNMENT_CENTER,376,subsize,ArtUI.OCEAN if rank_up else tone)
	if data.get("golden",false) and str(data.get("kind",""))=="pilot":
		Light.glint(self,Vector2(199,27),18.,ArtUI.GOLD)
	draw_rect(RECT.grow(-11),Color(tone,.62),false,1.7)

func _draw() -> void:
	if size.x < 1.:return
	draw_set_transform(Vector2.ZERO,0.,size/RECT.size)
	if front: _face()
	elif data.get("custom_back") is Texture2D:
		draw_texture_rect(data.custom_back,RECT,false)
	elif emblem:
		draw_texture_rect_region(emblem,RECT,BACKS[banner_id][1])
	else: _standard_back()
	draw_rect(RECT.grow(-3),tone,false,6.)
	for i in 4:
		var dir := Vector2(-1. if i<2 else 1.,-1. if i%2==0 else 1.)
		var corner := RECT.size*.5+dir*Vector2(192,242)
		draw_polyline(PackedVector2Array([corner-Vector2(dir.x*37,0),corner,corner-Vector2(0,dir.y*37)]),tone.lightened(.46),3.,true)
