extends RefCounted

# Static props share immutable finishes across rooms and shop stalls.
static var cache = {}

static func aged(tint,alloy=true):
	var key = tint+str(alloy)
	if not cache.has(key):
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://aged_surface.gdshader")
		mat.set_shader_parameter("grain",preload("res://geology.res"))
		mat.set_shader_parameter("tint",Color(tint))
		mat.set_shader_parameter("alloy",alloy)
		cache[key] = mat
	return cache[key]

static func plank(tint):
	if not cache.has(tint):
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://timber.gdshader")
		mat.set_shader_parameter("grain_map",preload("res://geology.res"))
		mat.set_shader_parameter("tint",Color(tint))
		mat.set_shader_parameter("grain_axis",0)
		cache[tint] = mat
	return cache[tint]
