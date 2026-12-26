extends Node3D

const Loc = preload("res://locales.gd")

const Parts = preload("res://character.gd")
var game
var rings = []
var age = 0.0
var pools = []
var motes = []

func stone(p,size,hue,glow=false):
	var b = game.box(self,p,size,hue)
	if glow:
		b.material_override.emission_enabled = true
		b.material_override.emission = Color(hue)*0.7
	elif size.length()>0.6:
		b.material_override = preload("res://finishes.gd").aged(hue,false)
	return b

func build(i,base):
	var hue = game.expedition.HUES[i]
	var y = base.y
	game.expedition.light_at(base+Vector3(0,2.2,1.1),hue,1.0)
	if i==9:
		temple(base)
		return
	var hot = i==8
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://underground_pool.gdshader")
	mat.set_shader_parameter("hot",hot)
	var pivot = Vector3(0,y,0.5)+game.expedition.offset(i)
	for side in [-1,1]:
		var p = pivot+Vector3.RIGHT*side*2.95
		var water = MeshInstance3D.new()
		add_child(water)
		var plane = PlaneMesh.new()
		plane.size = Vector2(2.64,6.7)
		plane.subdivide_width = 14
		plane.subdivide_depth = 28
		water.mesh = plane
		water.material_override = mat
		water.position = p+Vector3.UP*0.09
		pools.append(water)
		game.expedition.light_at(p+Vector3.UP*1.3,hue,1.15)
		for j in 8:
			var h = 0.6+1.7*abs(sin(j*5.4))
			var loc = p+Vector3(side*1.04,0,j*0.83-2.8)
			if hot:
				stone(loc+Vector3.UP*h/2,Vector3(0.8,h,0.72),"402d40").rotation.y = j*0.5
				stone(loc+Vector3.UP*h,Vector3(0.66,0.05,0.6),"ff602c",true)
			else:
				var stem = loc-Vector3.RIGHT*side*0.36
				stone(stem+Vector3.UP*h*0.29,Vector3(0.07,h*0.58,0.07),"57b9b4")
				Parts.ball(self,stem+Vector3.UP*h*0.58,Vector3(0.56,0.34,0.56),"64ffea")
			var speck = stone(p+Vector3(0.7*sin(j),0,j*0.76-2.7),Vector3.ONE*0.064,"ffda67" if hot else "ceffff",true)
			motes.append([speck,y,j+side])
	if hot:
		for j in 9:
			var rock = Vector3(cos(PI*j/8)*2.1,y+1.35+sin(PI*j/8)*2.1,-3.3)+game.expedition.offset(8)
			stone(rock,Vector3(0.57+0.065*sin(j*7),0.89,0.63+0.06*cos(j*3)),"6e3a38").rotation.z = PI*j/8
			stone(rock+Vector3.BACK*0.35,Vector3(0.12,0.47,0.08),"ff9631",true).rotation.z = PI*j/8
	else:
		Parts.ball(self,base+Vector3(0,2.5,-1),Vector3.ONE*1.12,"b1faff")
		for j in 9:
			var a = TAU*j/9
			stone(base+Vector3(cos(a),2.5+sin(a),-1),Vector3(0.12,0.38,0.12),"89fafa",true).rotation.z = a-PI/2

func temple(base):
	for side in [-1,1]:
		for j in 3:
			var p = Vector3(side*2.78,base.y,-2.3+j*2.25)+game.expedition.offset(9)
			stone(p+Vector3.UP*1.6,Vector3(0.68,3.2,0.68),"997248")
			for h in [0.2,2.85,3.2]:
				stone(p+Vector3.UP*h,Vector3(0.92,0.23,0.92),"dcaa58")
			for h in [0.95,1.6,2.25]:
				stone(p+Vector3(0,h,0.36),Vector3(0.21,0.21,0.04),"76fff1",true).rotation.z = PI/4
		game.expedition.light_at(Vector3(side*2.2,base.y+1.2,1)+game.expedition.offset(9),"54ffaa",1.15)
	for j in 3:
		var hoop = TorusMesh.new()
		hoop.outer_radius = 1.22-j*0.21
		hoop.inner_radius = hoop.outer_radius-0.085
		var ring = game.deposits.detail(self,hoop,base+Vector3(0,2.34,-0.92),"ffca57" if j!=1 else "72ffaf")
		ring.rotation.x = PI/2
		rings.append(ring)
	stone(base+Vector3(0,2.34,-0.92),Vector3.ONE*0.6,"64ffc4",true).rotation.z = PI/4

func _process(dt):
	if game.menu.visible or game.player.position.y> -320: return
	if not game.tool.reduced: age += dt
	for j in rings.size(): rings[j].rotation.y = sin(age*(0.45+j*0.2))*0.75
	for m in motes: m[0].position.y = m[1]+0.2+fposmod(age*0.55+m[2]*0.8,2.3)
	for p in pools:
		var delta = (game.player.position-p.position).abs()
		if delta.y<0.4 and delta.x<1.32 and delta.z<3.35:
			var hot = p.position.y< -380
			game.stamina = clampf(game.stamina+dt*(-7 if hot else 10),0,game.maximum)
			game.hint.text = Loc.t("용암 열기   ·   체력 감소") if hot else Loc.t("호수의 기운   ·   체력 회복")
