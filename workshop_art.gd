extends Node3D

const Loc = preload("res://locales.gd")

var workshop
var game
var crane = Node3D.new()
var windmill = Node3D.new()
var drone = Node3D.new()
var crates = []
var age = 0.0

func block(parent,pos,dims,tint,glow=false):
	var obj = game.box(parent,pos,dims,tint)
	if glow:
		obj.material_override.emission_enabled = true
		obj.material_override.emission = Color(tint)*0.8
	return obj

func build(owner):
	workshop = owner
	game = owner.game
	add_child(crane)
	crane.position = Vector3(-11.7,0.5,-9)
	block(crane,Vector3.ZERO,Vector3(3.1,0.24,2.1),"34505c")
	for side in [-1,1]:
		block(crane,Vector3(side*1.32,1.65,0),Vector3(0.23,3.3,0.38),"247578")
		block(crane,Vector3(side*1.32,0.4,0),Vector3(0.46,0.8,0.59),"f5b044")
		block(crane,Vector3(side*0.98,2.79,0),Vector3(0.18,1.22,0.21),"45a9a0").rotation.z = side*0.8
	block(crane,Vector3(0,3.36,0),Vector3(3.36,0.5,0.64),"164052")
	game.lodge.placard(crane,Loc.t("광물 운송소"),Vector3(0,3.36,0.34),0.006)
	for j in 3:
		var c = Node3D.new()
		crane.add_child(c)
		crates.append(c)
		c.position = Vector3((j-1)*0.78,0.52,0.26)
		game.village.kit.piece(c,"Prop_Crate",Vector3.DOWN*0.39,Vector3(0.66,0.73,0.71))
		for sign_ in [-1,1]:
			block(c,Vector3(sign_*0.24,0,0),Vector3(0.075,0.8,0.8),"ffcf6b")
		block(c,Vector3(0,0,0.4),Vector3(0.2,0.2,0.03),"88ffe9",true).rotation.z = PI/4
	block(crane,Vector3(0,2.31,0),Vector3(0.055,1.55,0.055),"384050")
	block(crane,Vector3(0,1.56,0),Vector3(0.48,0.35,0.4),"ffab38")
	for side in [-1,1]:
		block(crane,Vector3(side*0.21,1.33,0),Vector3(0.09,0.33,0.15),"394c5a").rotation.z = side*0.53
	add_child(windmill)
	windmill.position = Vector3(2.34,6.25,9.03)
	block(windmill,Vector3(0,-1.26,0),Vector3(0.24,2.73,0.24),"744836").material_override = game.WOOD
	var wheel = Node3D.new()
	windmill.add_child(wheel)
	wheel.position.z = -0.2
	for j in 6:
		var blade = Node3D.new()
		wheel.add_child(blade)
		blade.rotation.z = j*PI/3
		block(blade,Vector3(0,0.64,0),Vector3(0.22,1,0.09),"57d2c0" if j%2 else "fff0c6")
	block(wheel,Vector3(0,0,-0.12),Vector3.ONE*0.33,"ffae42")
	rotor = wheel
	game.camera.add_child(drone)
	drone.scale = Vector3.ONE*0.084
	block(drone,Vector3.ZERO,Vector3(1.45,0.97,0.84),"ffaf37")
	block(drone,Vector3(0,0,0.44),Vector3(1.21,0.69,0.12),"143047")
	for side in [-1,1]:
		block(drone,Vector3(side*0.28,0.04,0.52),Vector3(0.15,0.33,0.04),"70ffeb",true)
		block(drone,Vector3(side*0.85,0,0),Vector3(0.24,0.55,0.55),"308b91")
		block(drone,Vector3(side*0.85,-0.31,0),Vector3(0.2,0.09,0.4),"6bf9ff",true)
	block(drone,Vector3(0,0.65,0),Vector3(0.065,0.4,0.065),"172d34")
	block(drone,Vector3(0,0.87,0),Vector3.ONE*0.22,"7bffe8",true)
	for obj in drone.get_children(): obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drone.hide()
	update_facilities()

var rotor
func update_facilities():
	crane.visible = workshop.freight>0
	for j in 3: crates[j].visible = j<workshop.freight
	windmill.visible = workshop.robot

func _process(dt):
	drone.visible = workshop.robot and not game.menu.visible and not game.lodge.inside and game.lodge.radar=="광맥" and game.lodge.scan_left>0
	if game.menu.visible: return
	age += dt
	if windmill.visible: rotor.rotation.z += dt*0.74
	if drone.visible:
		drone.position = Vector3(-0.57,-0.21+0.012*sin(age*4),-0.63)
		drone.rotation = Vector3(0.2,0.56,0.08*sin(age*3))
