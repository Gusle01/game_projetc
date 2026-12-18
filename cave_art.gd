extends RefCounted

const Parts = preload("res://character.gd")
var game
var groups = {}
var locks = {}
var tips = {}
var current = -1
var glow_texture = GradientTexture2D.new()

func build(owner,parent):
	game = owner
	var gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0,0.12,0.34,0.65,1])
	gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.66),Color(1,1,1,0.25),Color(1,1,1,0.07),Color(1,1,1,0)])
	glow_texture.gradient = gradient
	glow_texture.fill = GradientTexture2D.FILL_RADIAL
	glow_texture.fill_from = Vector2(0.5,0.5)
	glow_texture.fill_to = Vector2(1,0.5)
	glow_texture.width = 96
	glow_texture.height = 96
	game.deposits.glow_art = self
	for i in 10:
		var r = Node3D.new()
		parent.add_child(r)
		groups[i] = r
		r.position = game.expedition.offset(i)+Vector3.UP*(game.expedition.FLOORS[i]-0.5)
		r.hide()
		var chest = game.expedition.chests[i].get_parent().position-r.position
		locks[i] = halo(r,Vector3(chest.x,0.72,chest.z+0.56),1.12,"ffad37",0.36)
		match i:
			0,1,5: crystals(r,i)
			2: lanterns(r)
			3,7: mushrooms(r,i)
			6,8:
				for side in [-1,1]:
					for z in [-2,1.4]:
						halo(r,Vector3(side*2.8,0.55,z),3.1,"ff6023",0.4)
			9: halo(r,Vector3(chest.x,2.34,-2.7),3.6,"6bffd4",0.82)

func show_room(i):
	# Start rendering while the player is still approaching through a tunnel.
	if i<0:
		for k in groups:
			if absf(groups[k].position.y-game.player.position.y)<8:
				i = k
				break
	if tips.has(i):
		for anchor in tips[i]:
			tips[i][anchor].visible = game.terrain.solid(anchor)
	if i>=0: locks[i].visible = not game.expedition.opened.has(i)
	if current==i: return
	if groups.has(current): groups[current].hide()
	current = i
	if groups.has(i): groups[i].show()

func glow_material(tint):
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = glow_texture
	mat.albedo_color = tint
	return mat

func halo(r,p,diameter,tint,opacity):
	var quad = QuadMesh.new()
	quad.size = Vector2.ONE*diameter
	quad.material = glow_material(Color(Color(tint),opacity))
	var obj = MeshInstance3D.new()
	obj.mesh = quad
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.visibility_range_begin = 0.65
	r.add_child(obj)
	obj.position = p
	return obj

func emit(obj,color,strength):
	var mat = obj.material_override
	mat.emission_enabled = true
	mat.emission = Color(color)*strength

func crystals(r,i):
	tips[i] = {}
	for side in [-1,1]:
		var tint = game.expedition.HUES[i] if i!=5 else ("56daff" if side<0 else "d489ff")
		for z in [-1,2]:
			halo(r,Vector3(2.93*side,0.82,z+0.45),3.9,tint,0.64)
		for j in 4:
			var tip = game.deposits.model(34 if side<0 else 35)
			r.add_child(tip)
			var cell = Vector3i(side*(j+1),game.expedition.FLOORS[i],j-1)+Vector3i(game.expedition.offset(i))
			var height = 0
			while game.expedition.floors[i].has(cell+Vector3i.UP*height): height += 1
			tips[i][cell+Vector3i.UP*height] = tip
			tip.position = Vector3(cell.x,height-0.18,cell.z)-game.expedition.offset(i)
			tip.scale = Vector3(0.95,2.4+0.9*(j%3),0.95)
			tip.rotation = Vector3(PI,0.5*j,side*0.15)
			emit(tip,tint,0.46)
	if i==5:
		for j in 3:
			halo(r,Vector3((j-1)*1.21,2.22+0.47*(1-abs(j-1)),-2.4),2.1,game.expedition.deep.HUES[j],0.63)

func lanterns(r):
	for side in [-1,1]:
		for z in [-2.7,0.0,2.5]:
			var base = Vector3(2.2*side,2,z)
			game.box(r,base+Vector3.UP*0.55,Vector3(0.034,1.06,0.034),"322329")
			for dy in [-0.2,0.2]:
				game.box(r,base+Vector3.UP*dy,Vector3(0.33,0.075,0.33),"4b302a")
			emit(game.box(r,base,Vector3(0.24,0.35,0.24),"ffac31"),"ffaf36",1.42)
			halo(r,base+Vector3.BACK*0.18,2.4,"ff9c39",0.82)
			if z==0.0:
				game.expedition.light_at(r.position+base-Vector3.RIGHT*side*0.4,"ff8b38",1.0)

func mushrooms(r,i):
	for side in [-1,1]:
		for k in 3:
			var base = Vector3(side*(1.68+k*0.16),0,k*2.4-2.35)
			var hue = ("72fdf0" if side<0 else "ff92bb") if i==3 else "75cbff"
			for j in 3:
				var height = [0.53,0.27,0.36][j]*(1+0.22*sin(k*3+side))
				var foot = base+Vector3((j-1)*0.27,0,0.3*sin(j*3.7))
				var top = foot+Vector3.UP*height
				Parts.ball(r,foot+Vector3.UP*height*0.5,Vector3(0.11,height+0.08,0.11),"d7eece")
				var cap = Parts.ball(r,top,Vector3(1.21,0.73,1.21)*height,hue)
				emit(cap,hue,0.52)
				emit(Parts.ball(r,top-Vector3.UP*height*0.12,Vector3(1.25,0.23,1.25)*height,"d4fbff"),hue,0.93)
				for n in 4:
					var dot = top+Vector3(cos(n*1.7)*0.38,0.27,sin(n*1.7)*0.38)*height
					emit(Parts.ball(r,dot,Vector3.ONE*height*0.14,"fff3d2"),"ffffcf",0.8)
			halo(r,base+Vector3(0,0.46,0.4),2.3,hue,0.62)
