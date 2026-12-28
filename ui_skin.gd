extends RefCounted

const PANEL = "0e222e"
const LINE = "446774"
const GOLD = "ffcf79"
const MINT = "79ebc6"
const ALERT = "ff9e83"

const ROW = "1c3b4b"
const HOVER = "2b5968"
const MUTED = "b7d1db"

static func focus_ring():
	var ring = StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(9)
	ring.border_color = Color(GOLD)
	return ring

static func accent(style,color):
	style.border_color = Color(color)
	style.border_width_left = 4
	style.set_corner_radius_all(9)
	return style
