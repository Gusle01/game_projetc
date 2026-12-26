extends Node3D

const WALL = ["5b3831","243543","903e36","413654","294759"]
var game

func block(x,y,z,w,h,d,color):
	var part = game.box(self,Vector3(x,y,z),Vector3(w,h,d),color)
	if color=="a5814e": part.material_override = preload("res://finishes.gd").aged(color)
	elif color=="593137": part.material_override = preload("res://finishes.gd").plank(color)
	return part

func build(town,id,p):
	game = town.game
	position = p
	var accent = "a5814e"
	block(0,1.52,0.74,3.34,1.95,0.1,WALL[id]).material_override = game.WOOD
	block(0,0.79,1.805,3.34,0.09,0.08,accent)
	block(0,2.67,1.95,3.93,0.085,0.13,"593137")
	for side in [-1,1]:
		var x = side*1.63
		block(x,1.29,1.71,0.17,2.48,0.16,"633f32").material_override = game.WOOD
		for y in [0.29,1.04,2.09]:
			block(x,y,1.71,0.23,0.1,0.21,accent)
		town.fixture(town.CABINET,p+Vector3(side*1.01,0.5,1.00),Vector3(1.08,1.15,0.97),PI/2)
	preload("res://market_stock.gd").new().build(self,id)
