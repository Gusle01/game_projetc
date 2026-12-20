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
		block(side*1.29,1.93,1.36,0.21,0.31,0.17,"fff0bd")
		for h in [1.75,2.1]:
			block(side*1.29,h,1.6,0.29,0.065,0.25,"4b3736")
		block(side*0.99,1.37,0.995,1.02,0.073,0.38,"ba7951").material_override = game.WOOD
		block(side*0.99,1.31,1.15,1.02,0.045,0.089,"876240")
		for j in 3:
			var sx = side*(0.69+j*0.29)
			stock(id,sx,1.41,1.03,j)
			stock(id,sx,0.956,1.61,2-j)
		block(side*0.81,2.05,0.84,0.88,0.077,0.119,"504133")
		for j in 3:
			var hook = side*(0.56+0.25*j)
			block(hook,2.05,0.912,0.025,0.043,0.04,"af946c")
			if id in [0,1,4]:
				block(hook,1.87,0.93,0.043,0.43,0.047,"976a43").rotate_z(0.06)
				block(hook,1.708,0.93,0.16,0.085,0.065,"484a47" if j!=1 else "8c8880")
			else:
				block(hook,1.92,0.925,0.04,0.236,0.033,"8c6740")
				Parts.ball(self,Vector3(hook,1.78,0.93),Vector3(0.118,0.192,0.046),"ae8050" if id==2 else "566a54")
		for dx in [-0.092,0.092]:
			block(side*1.29+dx,1.93,1.64,0.021,0.33,0.034,"393431")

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
