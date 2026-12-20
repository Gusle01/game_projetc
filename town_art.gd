extends Node3D

const FRONT = [Vector3(6,0.5,8.6),Vector3(-6,0.5,8.6)]
var town
var game
var wheel
var fire
var decorations = Node3D.new()

func setup(source):
	town = source
	game = town.game
	add_child(decorations)
	for i in 3:
		if town.built[i]: construct(i)
	decorate()

func block(parent,x,y,z,w,h,d,color,solid=false):
	return game.box(parent,Vector3(x,y,z),Vector3(w,h,d),color,solid)

func construct(i):
	var base = Node3D.new()
	add_child(base)
	if i==2:
		game.village.kit.attic(base)
		return
	base.position = FRONT[i]+Vector3.BACK*2
	var local = game.player.position-base.position
	if absf(local.x)<2.1 and absf(local.z)<1.95 and absf(local.y)<4:
		game.player.position = FRONT[i]+Vector3(0,0.1,-0.6)
	block(base,0,0.98,0,3.35,1.96,2.75,"34505a",true)
	game.village.kit.works(base,i)
	block(base,0,2.28,0,3.65,0.65,3.04,"157777" if i==0 else "a3432f")
	game.lodge.placard(base,town.NAMES[i]+"   [P]",Vector3(0,2.28,-1.77),0.005,PI)
	if i==0:
		for side in [-1,1]:
			block(base,side*0.68,3.72,0,0.28,2.57,1.33,"34777c").material_override = game.WOOD
		block(base,0,4.9,0,1.85,0.24,1.76,"ed993b").material_override = game.SLATE
		wheel = Node3D.new()
		base.add_child(wheel)
		wheel.position = Vector3(0,3.64,-0.96)
		for j in 8:
			var spoke = Node3D.new()
			wheel.add_child(spoke)
			spoke.rotation.z = j*PI/4
			block(spoke,0,0.51,0,0.15,1.05,0.16,"ffbf55").material_override = game.WOOD
			block(spoke,0,1.04,0,0.92,0.23,0.39,"243d4d")
		block(wheel,0,0,0,0.49,0.49,0.7,"e57531")
		for j in 5:
			var ore = game.deposits.loot_model(0)
			base.add_child(ore)
			ore.position = Vector3(j*0.47-0.94,1.1,-1.59)
			ore.rotate_z(j)
		block(base,0,0.73,-1.54,2.52,0.37,0.45,"975538").material_override = game.WOOD
	else:
		fire = block(base,0,1.1,-1.48,2.18,1.12,0.11,"49291c")
		fire.material_override.emission = Color("ff6719")
		for j in range(-2,3): block(base,j*0.42,1.1,-1.55,0.13,1.28,0.14,"412c32")
	animate(0)

func animate(dt):
	if wheel and town.copper<town.capacity() and not game.tool.reduced: wheel.rotate_z(-dt)
	if fire and fire.material_override.emission_enabled!=(town.recipe>=0):
		fire.material_override.emission_enabled = town.recipe>=0

func decorate():
	for child in decorations.get_children(): child.free()
	for side in [-1,1]:
		for j in town.level():
			var x = side*(3.3-j*0.44)
			block(decorations,x,3.13,8.04,0.36,0.81,0.11,["21a197","e35b42","ffbc3e"][j])
			block(decorations,x,3.13,7.97,0.17,0.17,0.04,"fff2b7").rotate_z(PI/4)
