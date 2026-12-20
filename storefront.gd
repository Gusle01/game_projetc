extends Node3D

const Parts = preload("res://character.gd")
const WALL = ["5b3831","243543","903e36","413654","294759"]
var game

func block(x,y,z,w,h,d,color):
	return game.box(self,Vector3(x,y,z),Vector3(w,h,d),color)

func build(town,id,p):
	game = town.game
	position = p
	var accent = "a5814e"
	block(0,1.52,0.74,3.34,1.95,0.1,WALL[id]).material_override = game.WOOD
	block(0,0.79,1.805,3.34,0.09,0.08,accent)
	block(0,0.12,1.81,3.34,0.16,0.09,"563839")
	block(0,2.99,1.97,2.13,0.68,0.07,WALL[id])
	block(0,2.67,1.95,3.93,0.085,0.13,"593137")
	for side in [-1,1]:
		var x = side*1.63
		block(x,1.29,1.71,0.17,2.48,0.16,"633f32").material_override = game.WOOD
		for y in [0.29,1.04,2.09]:
			block(x,y,1.71,0.23,0.1,0.21,accent)
		block(side*0.89,2.97,2.076,0.09,0.09,0.04,accent).rotate_z(PI/4)
		town.fixture(town.CABINET,p+Vector3(side*1.01,0.5,1.00),Vector3(1.08,1.15,0.97),PI/2)
		for j in 3:
			var sx = side*(0.69+j*0.29)
			stock(id,sx,1.41,1.03,j)
			stock(id,sx,0.956,1.61,2-j)
			if j!=1: stock(id,sx,1.837,1.035,1)
			stock(id,sx,0.977,1.035,0)

func stock(id,x,y,z,j):
	match id:
		0:
			for k in 1+j:
				var metal = "b99043" if j!=1 else "8f9a98"
				block(x,y+0.037+k*0.071,z,0.239,0.071,0.183,metal).rotate_y(0.11*k)
				block(x,y+0.075+k*0.071,z,0.177,0.011,0.128,metal).rotate_y(0.11*k)
		1:
			var h = 0.19+j*0.06
			block(x,y+h/2,z,0.19,h,0.16,"4a5758")
			block(x,y+h,z,0.24,0.062,0.19,"979b93").rotate_z(0.08)
			block(x,y+0.065,z,0.23,0.05,0.19,"394450")
		2:
			Parts.ball(self,Vector3(x,y+0.073,z),Vector3(0.247,0.17,0.307),["ae602b","bf783a","944d23"][j])
			for side in [-1,0,1]:
				Parts.ball(self,Vector3(x+side*0.054,y+0.152-abs(side)*0.01,z),Vector3(0.023,0.017,0.101),"e0ae6d").rotate_y(-0.32)
		3:
			var tint = ["488479","995242","67627e"][j]
			Parts.ball(self,Vector3(x,y+0.126,z),Vector3.ONE*0.22,tint)
			block(x,y+0.245,z,0.081,0.12,0.081,"a8bbae")
			block(x,y+0.31,z,0.112,0.052,0.112,"b57944")
		4:
			block(x,y+0.115,z,0.24,0.23,0.21,"b77546").material_override = game.WOOD
			block(x,y+0.12,z+0.11,0.052,0.22,0.021,"977244").rotate_z(0.78)
