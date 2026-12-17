extends Node3D

const Parts = preload("res://character.gd")
var town
var game
var age = 0.0
var clouds = []
var puffs = []
var bugs = []
var flags = []
var glow = StandardMaterial3D.new()
var string_lights = StandardMaterial3D.new()

func build(village):
	town = village
	game = town.game
	string_lights.emission_enabled = true
	string_lights.albedo_color = Color("ffde8d")
	string_lights.emission = Color("ffca65")
	glow.emission_enabled = true
	glow.albedo_color = Color("ffe281")
	glow.emission = Color("ffd770")
	for side in [-1,1]:
		var p = Vector3(10.56*side,4.46,-8.4)
		game.box(self,p,Vector3(0.15,8,0.15),"784f36")
		lantern(p+Vector3.UP*4.05,0.4)
		for j in 5:
			var post = Vector3(side*6.95,1.33,j*2-5)
			lantern(post,0.21)
		for j in 12:
			var bug = Parts.ball(self,Vector3.ZERO,Vector3.ONE*0.056,"fff0a0")
			bug.material_override = glow
			bug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bugs.append([bug,Vector3(side*(7.3+sin(j)*0.6),1.12,j-5.9)])
	for j in 22:
		var a = knot(j)
		var b = knot(j+1)
		var rope = game.box(self,(a+b)/2,Vector3(a.distance_to(b)+0.01,0.031,0.03),"754935")
		rope.rotation.z = atan2(b.y-a.y,b.x-a.x)
		if j%2==1:
			game.box(self,a+Vector3.DOWN*0.16,Vector3(0.045,0.32,0.045),"563b35")
			var bead = Parts.ball(self,a+Vector3.DOWN*0.38,Vector3(0.19,0.24,0.19),"ffd892")
			bead.material_override = string_lights
			bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var banner = MeshInstance3D.new()
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in [Vector3(-0.34,0,0),Vector3(0,-0.72,0.06),Vector3(0.34,0,0)]: st.add_vertex(p)
		st.generate_normals()
		banner.mesh = st.commit()
		var m = StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(["ffbd40","f36b59","fff2c3","2ec8ba"][j%4])
		banner.material_override = m
		add_child(banner)
		banner.position = rope.position
		banner.rotation.z = rope.rotation.z
		flags.append(banner)
	for i in 7:
		var cloud = Node3D.new()
		add_child(cloud)
		var a = TAU*i/7
		cloud.position = Vector3(22*sin(a),9.5+2*cos(i*4),-22*cos(a))
		cloud.rotation.y = -a
		for j in range(-2,3):
			var part = Parts.ball(cloud,Vector3(j*1.33,0.2*cos(j*3),0),Vector3(3.8,3.6-abs(j)*1.12,3),"fff4da")
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clouds.append(cloud)
	for j in 5:
		var puff = Parts.ball(town.crowns[1],Vector3.ZERO,Vector3.ONE,"d1cbc2")
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puffs.append(puff)
	for i in game.shops.size():
		var stand = game.shops[i]+Vector3(0,0.04,2.58)
		game.box(self,stand,Vector3(2.25,0.025,0.89),game.COLORS[i])
		for sign_ in [-1,1]:
			game.box(self,stand+Vector3(sign_*0.94,0.015,0),Vector3(0.05,0.008,0.84),"fff1c3")
			var corner = stand+Vector3(sign_*1.47,0.17,-0.43)
			game.box(self,corner,Vector3(0.4,0.46,0.4),"a5533d")
			Parts.ball(self,corner+Vector3.UP*0.28,Vector3(0.57,0.44,0.55),"539c58")
			for n in 3:
				Parts.ball(self,corner+Vector3(0.15*(n-1),0.45-0.07*abs(n-1),0.13),Vector3.ONE*0.15,"ffdd72" if n==1 else "fff3c5")
	animate()

func lantern(p,s):
	game.box(self,p+Vector3.UP*s*0.65,Vector3(s,1.28*s,s),"ffe9a2").material_override = glow
	game.box(self,p+Vector3.UP*s*1.35,Vector3(1.35*s,0.24*s,1.35*s),"533c3c")

func knot(j):
	return Vector3((j-11)*0.96,7.03+1.36*pow((j-11)/11.0,2),-8.4)

func _process(dt):
	if game.menu.visible: return
	visible = game.player.position.y> -9 and not game.lodge.inside
	if not visible: return
	if not game.tool.reduced: age += dt
	animate()

func animate():
	string_lights.emission_energy_multiplier = 1.45*(1.0-town.daylight)+0.34*town.weather.rain
	glow.emission_energy_multiplier = 1.8-1.68*town.daylight
	for i in clouds.size(): clouds[i].position.x = 22*sin(TAU*i/7)+3.5*sin(age*0.042+i)
	for i in flags.size(): flags[i].rotation.x = 0.14+0.22*sin(age*2.1-i*0.74)
	for i in puffs.size():
		var t = fposmod(age*0.23+i*0.2,1.0)
		puffs[i].position = Vector3(-0.95+1.68*t*t,1.83+2.9*t,0)
		puffs[i].scale = Vector3.ONE*(0.05+0.62*sin(PI*t))
	for i in bugs.size():
		var pair = bugs[i]
		pair[0].visible = town.daylight<0.45 and town.weather.rain<0.1
		if pair[0].visible:
			pair[0].position = pair[1]+Vector3(sin(age+i),cos(age*1.3+i*4),sin(age*0.76+i))*0.41
