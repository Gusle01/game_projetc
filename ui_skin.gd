extends RefCounted

const INSET = "0c151c"
const RADIUS = 5
const PANEL = "141e25"
const LINE = "52636b"
const GOLD = "ffca70"
const MINT = "7ae3c4"
const ALERT = "ff9e83"

const ROW = "263640"
const HOVER = "38515d"
const MUTED = "c0cfd4"

static func focus_ring():
	var ring = StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(RADIUS)
	ring.border_color = Color(GOLD)
	return ring

static func accent(style,color):
	style.border_color = Color(color)
	style.border_width_left = 4
	style.set_corner_radius_all(RADIUS)
	return style
