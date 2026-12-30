class_name UIStyle
extends RefCounted

const BG_DARK := Color("#070d1a")
const BG_PANEL := Color(0.042, 0.083, 0.135, 0.94)
const BG_CARD := Color(0.058, 0.115, 0.176, 0.91)
const BORDER_SUBTLE := Color("#304457")
const BORDER_GOLD := Color("#eab35c")
const TEXT_PRIMARY := Color("#f8fafc")
const TEXT_MUTED := Color("#a2b5c6")
const TEXT_GOLD := Color("#ffd383")

const TIER_COLORS := {
	"limited": Color("#ff9977"),
	"legendary": Color("#eab35c"),
	"epic": Color("#c9a3ff"),
	"rare": Color("#38bdf8"),
	"common": Color("#a2b5c6"),
}

const TIER_LABELS := {
	"limited": "5★ 限定",
	"legendary": "4★ 传说",
	"epic": "3★ 史诗",
	"rare": "2★ 稀有",
	"common": "1★ 普通",
}

const TIER_RANK := {
	"limited": 5,
	"legendary": 4,
	"epic": 3,
	"rare": 2,
	"common": 1,
}


static func tier_color(tier: String) -> Color:
	return TIER_COLORS.get(tier, Color("#a2b5c6"))


static func tier_label(tier: String) -> String:
	return str(TIER_LABELS.get(tier, tier))


static func tier_rank(tier: String) -> int:
	return int(TIER_RANK.get(tier, 1))


static func panel(bg: Color = BG_PANEL, border: Color = BORDER_SUBTLE, radius: int = 10, pad_h: int = 12, pad_v: int = 10, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(mini(radius,4))
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func style_button(btn: Button, bg: Color, border: Color, text_col: Color = TEXT_PRIMARY, radius: int = 8) -> void:

	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var gold:=bg.to_html(false) in ["d97706","b45309","f59e0b","92400e"]
	if gold:
		bg=TEXT_GOLD
		border=Color("#ffe8a5")
		text_col=BG_DARK
	else:
		bg=Color("#102235").lerp(bg,.36)
		border=Color(border,.52)
	for state in ["normal","hover","pressed","disabled","hover_pressed"]:
		var edge:=border
		var fill:=bg
		if state.begins_with("hover"):
			fill=bg.lightened(.12)
			edge=TEXT_GOLD if gold else Color("#bceffc")
		if state=="pressed":
			fill=bg.darkened(.12)
		if state=="disabled":
			fill=Color("#101d2b")
			edge=BORDER_SUBTLE
		btn.add_theme_stylebox_override(state,panel(fill,edge,mini(3,radius),10,6,1))
	for prop in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		btn.add_theme_color_override(prop,text_col)
	btn.add_theme_color_override("font_disabled_color",TEXT_MUTED)
