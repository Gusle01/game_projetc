extends Node3D

const COLORS = ["ffab54","a4ff60","ffda99","c88aff","ff722d","41dfff","ff4322","56ffc9"]
var chambers = {}
var motes = []
var pads = []
var lamp = OmniLight3D.new()
var marker
var game

func piece(room,pos,dims,color,light=0.0):
	var obj = game.box(room,pos,dims,color)
	if light>0:
		obj.material_override.emission_enabled = true
		obj.material_override.emission = Color(color)*light
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return obj

func setup(r):
	game = r.game
	hide()
	add_child(lamp)
	lamp.omni_range = 6
	lamp.light_energy = 1.8
	for i in r.rooms:
		var room = Node3D.new()
		add_child(room)
		room.position = Vector3(r.rooms[i])+Vector3.DOWN*0.5
		room.name = "Zone%d" % i
		chambers[i] = room
		var tint = COLORS[i]
		for side in [-1,1]:
			var x = side*1.92
			if i in [0,7]:
				var stone = "785140" if i==0 else "25465b"
				piece(room,Vector3(x,1.7,-1.6),Vector3(0.34,3.5,0.4),stone)
				for h in [0.35,2.93]:
					piece(room,Vector3(x,h,-1.6),Vector3(0.48,0.22,0.5),tint,0.45)
				if side==1: piece(room,Vector3(0,3.27,-1.6),Vector3(4.3,0.32,0.54),stone)
			for j in 5:
				var z = -1.72+0.73*j
				var h = 0.6+0.28*((j*3+side+1)%5)
				match i:
					1:
						piece(room,Vector3(x,h*0.5,z),Vector3(0.13,h,0.13),"638748")
						piece(room,Vector3(x,h,z),Vector3(0.68,0.16,0.57),tint,0.52).rotate_z(side*0.2)
						piece(room,Vector3(x,h+0.14,z),Vector3(0.34,0.15,0.33),"5bc581",0.3)
					2:
						for k in 5:
							var a = k*0.43
							piece(room,Vector3(side*(0.45+1.51*cos(a)),0.11+3.12*sin(a),z),Vector3(0.18,1.45-0.19*k,0.22),tint).rotate_z(side*a)
					3:
						var gem = piece(room,Vector3(x,h*0.6,z),Vector3(0.34,h*1.65,0.36),tint,0.35)
						var tip = CylinderMesh.new()
						tip.top_radius = 0
						tip.bottom_radius = 0.25
						tip.radial_segments = 4
						tip.height = 0.45
						var point = piece(gem,Vector3.UP*(h*0.825+0.225),Vector3.ONE,"f5baff",0.42)
						point.mesh = tip
						point.rotate_y(PI/4)
						gem.rotate_z(side*0.37)
						gem.rotate_y(0.68)
					4,6:
						piece(room,Vector3(x,0.03,z),Vector3(0.94,0.18,0.78),tint,1.3)
						piece(room,Vector3(x,0.14,z),Vector3(0.52,h*0.32,0.44),"3f3140").rotate_z(side*0.3)
					5:
						piece(room,Vector3(x,h*0.43,z),Vector3(0.095,h,0.13),"41cd99",0.3).rotate_z(side*0.21)
		if i==5:
			var water = piece(room,Vector3(0,0.72,0),Vector3(4.95,0.03,4.95),tint,0.25)
			water.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			water.material_override.albedo_color = Color("2dbeff88")
		if i==7:
			for x in [-1.34,1.34,0]:
				piece(room,Vector3(x,0.03,0),Vector3(1.21,0.14,1.21),"294654")
				pads.append(piece(room,Vector3(x,0.12,0),Vector3(0.69,0.05,0.69),tint,0.9))
				pads.back().rotate_y(PI/4)
	for j in 24:
		motes.append(piece(self,Vector3.ZERO,Vector3.ONE*0.035,"ffffff",0.85))
	marker = MeshInstance3D.new()
	marker.mesh = TorusMesh.new()
	marker.mesh.inner_radius = 1.07
	marker.mesh.outer_radius = 1.15
	marker.material_override = StandardMaterial3D.new()
	marker.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override.albedo_color = Color("ff5634")
	add_child(marker)

func preview(r):
	for i in r.rooms:
		if r.game.player.position.distance_squared_to(Vector3(r.rooms[i]))<81:
			update_room(r,i)
			return
	if visible: hide()

func update_room(r,i=-1):
	if i<0: i = r.active
	show()
	for id in chambers: chambers[id].visible = id==i
	var base = Vector3(r.rooms[i])
	lamp.position = base+Vector3.UP*1.9
	lamp.light_color = Color(COLORS[i])
	marker.visible = r.active in [0,6]
	marker.position = Vector3(r.target.x,base.y-0.31,r.target.z)
	if i==7:
		for j in pads.size(): pads[j].visible = j==r.step or r.paid.has(7)
	var t = 0.0 if game.tool.reduced else r.elapsed
	for j in motes.size():
		var p = motes[j]
		p.material_override.emission = lamp.light_color
		p.position = base+Vector3(sin(j*17.0)*2.1,fposmod(j*1.47+t*(-1.6 if i==0 else 0.46),3.7)-0.33,cos(j*13.0)*2.1)

func erupt(target,y):
	if game.tool.reduced: return
	for j in 11:
		var origin = Vector3(target.x,y-0.4,target.z)
		var lava = piece(self,origin,Vector3(0.1,0.38,0.1),"ff9923",1.3)
		var path = lava.create_tween()
		var peak = origin+Vector3(sin(j*2.4)*0.7,1.1+j%4*0.49,cos(j*2.4)*0.7)
		path.tween_property(lava,"position",peak,0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		path.tween_property(lava,"position",peak+Vector3.DOWN*3,0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		path.tween_callback(lava.queue_free)
