extends RefCounted

const Loc = preload("res://locales.gd")

# Title-screen changes must not start an expedition or touch its saved position.
const PATH = "user://yard_preferences.cfg"
const DEFAULT_SAVE = "user://yard_v8.save"
const MINES = [DEFAULT_SAVE,"user://yard_mine2.save","user://yard_mine3.save"]

# Language belongs to this device, independent of the expedition save.
static func language(game,path=PATH):
	var config = ConfigFile.new()
	if game.save_path in MINES and FileAccess.file_exists(path) and config.load(path)==OK:
		var code = config.get_value("settings","language","ko")
		if code is String and Loc.LANGUAGES.has(code): return code
	return "ko"

static func capture(game):
	return {
		"bindings":game.keys.custom.duplicate(),"key_schema":2,
		"headlamp":game.atmosphere.enabled,"brightness":game.atmosphere.brightness,"echo":game.sound.echo_level,
		"fov":game.camera.fov,"sensitivity":game.sensitivity,
		"compact":game.hud.compact,"muted":game.sound.muted,
		"music":game.sound.music,"effects":game.sound.effects,
		"vsync":game.vsync_enabled,"reduced":game.tool.reduced
	}

static func apply(game,data):
	game.keys.restore(data.get("bindings",{}),data.get("key_schema",1)<2)
	game.atmosphere.enabled = data.get("headlamp",true)
	game.atmosphere.brightness = clampi(data.get("brightness",100),40,160)
	game.sound.echo_level = clampi(data.get("echo",70),0,100)
	game.camera.fov = clampf(data.get("fov",75),65,95)
	game.sensitivity = clampf(data.get("sensitivity",1.0),0.5,2.0)
	game.tool.reduced = data.get("reduced",false)
	game.hud.compact = data.get("compact",false)
	game.sound.set_mix(data.get("music",100),data.get("effects",100))
	if game.sound.muted!=data.get("muted",false): game.sound.toggle()
	if data.has("vsync"): game.set_vsync(data.vsync)

static func save_local(game,path=PATH):
	if game.save_path not in MINES: return true
	var config = ConfigFile.new()
	var data = capture(game)
	data.language = Loc.language
	data.quality_mode = game.graphics.quality
	data.frame_limit = game.graphics.limit
	data.show_fps = game.graphics.show_fps
	for key in data:
		config.set_value("settings",key,data[key])
	return config.save(path)==OK

static func load_local(game,path=PATH):
	if game.save_path not in MINES or not FileAccess.file_exists(path): return
	var config = ConfigFile.new()
	if config.load(path)!=OK or not config.has_section("settings"): return
	var data = capture(game)
	data.key_schema = 1
	data.quality_mode = 2
	data.frame_limit = 0
	data.show_fps = false
	for key in data:
		var value = config.get_value("settings",key,data[key])
		if typeof(value)==typeof(data[key]): data[key] = value
	apply(game,data)
	game.graphics.restore(data)
	if game.atmosphere.game!=null: game.graphics.apply(game)
