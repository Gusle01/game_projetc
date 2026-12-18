extends SceneTree
# Run once with Godot --headless --script tools/bake_geology.gd.
# Linear data, not a colour texture. Each octave repeats exactly at tile edges.
const SIZE = 512

func octave(seed_value:int,freq:float,cellular=false) -> Image:
	var n = FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = freq/SIZE
	n.noise_type = FastNoiseLite.TYPE_CELLULAR if cellular else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_type = FastNoiseLite.FRACTAL_NONE
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	return n.get_seamless_image(SIZE,SIZE,false,false,0.24,true)

func _initialize():
	var warp = octave(312,4)
	var large = octave(57,8)
	var mid = octave(71,27)
	var chips = octave(682,72,true)
	var fine = octave(14,107)
	var joints = octave(33,6,true)
	var flakes = octave(118,19,true)
	var grain = RandomNumberGenerator.new()
	grain.seed = 721
	var out = Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var a = large.get_pixel(x,y).r-0.5
			var b = mid.get_pixel(x,y).r-0.5
			var f = fine.get_pixel(x,y).r-0.5
			var grit = grain.randf()-0.5
			var u = posmod(x+roundi(16*a+7*b+2*f),SIZE)
			var v = posmod(y+roundi(42*(warp.get_pixel(x,y).r-0.5)+6*a+5*b+2*f),SIZE)
			var fault = joints.get_pixel(u,v).r
			var plate = flakes.get_pixel(u,v).r
			var chips_height = chips.get_pixel(x,y).r
			var cleft = 1.0-smoothstep(0.0,0.09,fault)
			var strata = smoothstep(0.0,0.19,plate)
			var stone = 0.38+0.26*a+0.19*b+0.14*f+0.08*grit+0.16*strata+0.19*fault-0.26*cleft
			var soil = 0.44+0.29*a+0.29*b+0.25*f+0.17*grit+0.27*chips_height
			out.set_pixel(x,y,Color(stone,soil,0.5+0.51*f+0.49*grit,cleft*0.8+0.2*(1.0-strata)))
	out.generate_mipmaps()
	var texture = ImageTexture.create_from_image(out)
	quit(ResourceSaver.save(texture,"res://geology.res",ResourceSaver.FLAG_COMPRESS))
