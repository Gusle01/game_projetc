extends RefCounted

var game
var door
var safe_lid
var lid
var load_mesh

func box(parent,x,y,z,w,h,d,color,fixed=false):
	return game.box(parent,Vector3(x,y,z),Vector3(w,h,d),color,fixed)

func glow(node,color):
	var mat = node.material_override
	mat.emission_enabled = true
	mat.emission = Color(color)
	mat.emission_energy_multiplier = 1.5

func build(r,id,sites):
	var lamp = OmniLight3D.new()
	r.add_child(lamp)
	lamp.position = Vector3(0,2.1,0.35)
	lamp.light_color = Color(["ffbc74","79dfff","ffa655"][id])
	lamp.light_energy = 2.1
	lamp.omni_range = 5
	for side in [-1,1]:
		for z in [-1.95,1.38]:
			box(r,side*2.04,1.55,z,0.23,3.1,0.22,"633828")
		for y in [0.19,2.92]:
			box(r,side*2.04,y,-0.3,0.24,0.22,3.68,"885032")
	for z in [-1.95,1.38]:
		box(r,0,3.04,z,4.36,0.32,0.32,"9f5b36")
	for i in 9:
		box(r,0,0.18+i*0.34,-2.03,4.12,0.326,0.12,["75422d","814b32","985a38"][i%3] if id!=1 else "243960")
	box(r,0,3.26,-0.2,4.32,0.12,3.52,"402c2b")
	if id==sites.CABIN:
		cabin(r,sites)
	elif id==sites.VAULT:
		vault(r,sites.done.has(id))
	else:
		cart(r,sites.done.has(id),sites.freight)

func lantern(r,x,y,z):
	for dy in [-0.21,0.21]:
		box(r,x,y+dy,z,0.34,0.07,0.34,"412d28")
	glow(box(r,x,y,z,0.25,0.4,0.25,"ffbd54"),"ffbe53")
	box(r,x,y+0.3,z,0.07,0.15,0.07,"412d28")

func cabin(r,sites):
	for i in 12:
		box(r,0,0.02,i*0.285-1.86,4.12,0.06,0.27,["aa6a42","915637"][i%2])
	for side in [-1,1]:
		for i in 8:
			box(r,side*1.48,0.18+i*0.36,1.4,1.1,0.342,0.15,["884a2b","ad683c"][i%2],true)
		box(r,side*0.9,1.42,1.44,0.17,2.84,0.24,"4d2d26",true)
		lantern(r,side*1.48,1.85,1.61)
	box(r,0,2.68,1.45,1.82,0.42,0.22,"603a27")
	if not sites.done.has(sites.DOOR):
		door = box(r,0,1.23,1.27,1.64,2.46,0.12,"513126",true)
		for j in 6: box(door,(j-2.5)*0.27,0,0.07,0.25,2.4,0.05,"396261")
		for y in [-0.81,0.81]: box(door,0,y,0.13,1.64,0.13,0.1,"251f25")
		box(door,0.55,-0.06,0.2,0.15,0.15,0.17,"ffd472")
	# A writing desk with a bound open journal and a wall map.
	box(r,-1.13,0.87,-1.43,1.7,0.14,0.88,"bd8046",true)
	for x in [-1.83,-0.44]:
		box(r,x,0.43,-1.43,0.14,0.86,0.7,"603428",true)
	lantern(r,-1.76,1.19,-1.58)
	box(r,-1.02,0.99,-1.29,0.86,0.09,0.55,"8c3022")
	for x in [-1.22,-0.82]:
		box(r,x,1.05,-1.29,0.38,0.05,0.49,"ffdf98")
		for j in 4: box(r,x,1.08,-1.44+j*0.09,0.25,0.01,0.018,"754630")
	box(r,-1,2.13,-1.93,1.24,0.86,0.06,"e7b97d")
	for j in 6:
		box(r,-1.42+0.15*j,2.13+sin(j)*0.2,-1.89,0.09,0.05,0.02,"774739")
	for angle in [-0.78,0.78]: box(r,-0.52,1.95,-1.87,0.26,0.06,0.03,"bf3427").rotation.z = angle
	box(r,1.2,0.8,-1.47,1.34,1.6,0.9,"23303d",true)
	box(r,1.2,0.8,-1,1.18,1.44,0.05,"151529")
	safe_lid = box(r,1.2,0.8,-0.95,1.07,1.31,0.08,"bb803b")
	box(safe_lid,0,0,0.06,0.94,1.17,0.06,"325160")
	for j in 3:
		box(safe_lid,(j-1)*0.28,0.18,0.14,0.19,0.32,0.11,"ffcd6a")
	box(safe_lid,0,-0.24,0.16,0.55,0.09,0.12,"efa855")
	safe_lid.visible = not sites.done.has(sites.SAFE)
	box(r,0,0.064,0.06,1.64,0.02,1.5,"922e32")
	for z in [-0.57,0.69]: box(r,0,0.078,z,1.64,0.01,0.08,"f8b547")

func open_door(reduced):
	if reduced:
		door.position.x = -1.72
	else:
		door.create_tween().tween_property(door,"position:x",-1.72,0.34).set_trans(Tween.TRANS_SINE)

func vault(r,opened):
	for i in 2:
		var star = box(r,0,1.94,-1.8,0.28,1.06,0.12,"ffe683")
		star.rotation.z = i*PI/2
		glow(star,"ffad38")
	box(r,0,1.94,-1.72,0.54,0.54,0.14,"fff1a3").rotation.z = PI/4
	for i in 12:
		var angle = i*TAU/12
		var ray = box(r,0.82*sin(angle),1.94+0.82*cos(angle),-1.89,0.08,0.4 if i%3 else 0.78,0.08,"60e9fa")
		ray.rotation.z = -angle
		glow(ray,"49d4ee")
	for side in [-1,1]:
		for j in 4:
			var gem = box(r,side*(1.36+j*0.19),0.37,-0.9+0.38*j,0.32,1.12+sin(j)*0.56,0.35,"4ae8eb")
			gem.rotation.z = side*(j-2)*0.2
			glow(gem,"123867")
	box(r,0,0.36,-0.72,1.74,0.72,1.08,"183658",true)
	for x in [-0.72,0.72]: box(r,x,0.38,-0.72,0.14,0.76,1.12,"ffc45a")
	lid = box(r,0,0.89,-0.72,1.82,0.34,1.15,"d79538")
	box(lid,0,-0.12,0.61,0.4,0.44,0.1,"24334b")
	glow(box(lid,0,-0.12,0.69,0.2,0.2,0.09,"7efffc"),"6fefff")
	lid.visible = not opened

func cart(r,empty,freight):
	for j in 8: box(r,j*0.57-2,0.06,-0.72,0.27,0.12,1.72,"583123")
	for z in [-1.2,-0.24]:
		box(r,0,0.16,z,4.4,0.12,0.13,"83929a")
		for x in [-0.61,0.61]:
			box(r,x,0.41,z,0.41,0.41,0.17,"283241").rotation.z = PI/4
			box(r,x,0.41,z+0.1,0.19,0.19,0.09,"d79d52")
	box(r,0,1,-0.72,1.9,0.86,1.03,"44586a",true)
	for y in [0.64,1.38]: box(r,0,y,-0.72,2.06,0.13,1.14,"c2803a")
	for x in [-0.75,0,0.75]: box(r,x,1,-0.17,0.09,0.78,0.08,"202938")
	load_mesh = Node3D.new()
	r.add_child(load_mesh)
	for j in 7:
		box(load_mesh,(j-3)*0.24,1.47+0.11*sin(j),-0.68,0.38,0.4,0.38,game.Catalog.COLORS[freight[j%3]]).rotation.z = j
	load_mesh.visible = not empty
	lantern(r,1.66,2.57,1.22)
