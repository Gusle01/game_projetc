extends RefCounted

const SCALE = [0.70,0.85,1.0]
const LIMITS = [0,30,60,120]
const LABELS = ["성능","균형","고화질"]
var quality = 2
var limit = 0
var show_fps = false

func apply(g):
	var viewport = g.get_viewport()
	viewport.scaling_3d_scale = SCALE[quality]
	viewport.mesh_lod_threshold = [3.0,2.0,1.0][quality]
	Engine.max_fps = limit
	g.village.field.density = [0.32,0.66,1.0][quality]
	g.village.field.refresh()
	g.village.surroundings.set_detail(quality)
	g.village.update(g.day_time)
	g.building.refresh_time = 0
	g.mining.trim_rubble(g.mining.RUBBLE_LIMIT[quality])
	g.atmosphere.last_quiet = null
	g.atmosphere.update(0)
	g.hud.queue_redraw()

func restore(data):
	quality = clampi(data.get("quality_mode",2),0,2)
	limit = data.get("frame_limit",0)
	if limit not in LIMITS: limit = 0
	show_fps = data.get("show_fps",false)
