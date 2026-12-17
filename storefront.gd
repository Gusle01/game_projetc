extends Node3D

const Parts = preload("res://character.gd")
const WALL = ["5b3831","243543","903e36","413654","294759"]
const TRIM = ["ffcf70","a9e2e2","fff1b5","e9c6ff","ffbb46"]
var game

func block(x,y,z,w,h,d,color):
	return game.box(self,Vector3(x,y,z),Vector3(w,h,d),color)

func build(town,id,p):
	game = town.game
	position = p
	var accent = TRIM[id]
	var paint = game.COLORS[id]
	block(0,1.52,0.74,3.34,1.95,0.1,WALL[id])
	block(0,0.79,1.805,3.34,0.09,0.08,accent)
	block(0,0.12,1.81,3.34,0.16,0.09,"563839")
	block(0,2.99,1.97,2.13,0.68,0.07,accent)
	block(0,2.67,1.95,3.93,0.085,0.13,"593137")
	for side in [-1,1]:
		var x = side*1.63
		block(x,1.29,1.71,0.17,2.48,0.16,"633f32")
		for y in [0.29,1.04,2.09]:
			block(x,y,1.71,0.23,0.1,0.21,accent)
		block(side*0.89,2.97,2.076,0.09,0.09,0.04,accent).rotate_z(PI/4)
		block(side*1.29,1.93,1.36,0.21,0.31,0.17,"fff0bd")
		for h in [1.75,2.1]:
			block(side*1.29,h,1.6,0.29,0.065,0.25,"4b3736")
		block(side*0.99,1.37,0.995,1.02,0.073,0.38,"ba7951")
		block(side*0.99,1.31,1.15,1.02,0.045,0.089,"f6ba67")
		for j in 3:
			var sx = side*(0.69+j*0.29)
			stock(id,sx,1.41,1.03,j)
			stock(id,sx,0.956,1.61,2-j)
		for y in [1.88,2.12]:
			block(side*0.77,y,0.82,0.56,0.047,0.1,paint)
	for j in range(-4,5):
		Parts.ball(self,Vector3(j*0.41,2.19,2.03),Vector3(0.411,0.221,0.095),paint if j%2==0 else "fff2c4")
	# Upper silhouettes move with the existing shop upgrade.
	var top = town.crowns[id]
	match id:
		0:
			for side in [-1,1]:
				game.box(top,Vector3(side*0.81,0.17,1.13),Vector3(1.74,0.09,0.11),accent).rotate_z(-side*0.56)
		1:
			for j in 3:
				game.box(top,Vector3((j-1)*0.95,1.65-j*0.44,0),Vector3(0.74,0.092,0.79),accent)
		2:
			for side in [-1,1]:
				for j in 3:
					Parts.ball(top,Vector3(side*(1.13+j*0.13),0.28+j*0.19,0.3),Vector3(0.16,0.38,0.16),"ffca55").rotate_z(-side*0.64)
		3:
			for j in 5:
				game.box(top,Vector3((j-2)*0.39,0.18,1.4-abs(j-2)*0.11),Vector3(0.108,0.108,0.06),accent).rotate_z(PI/4)
		4:
			for side in [-1,1]:
				game.box(top,Vector3(side*0.91,2.56,0),Vector3(0.44,0.16,0.57),accent)

func stock(id,x,y,z,j):
	match id:
		0:
			for k in 1+j:
				Parts.ball(self,Vector3(x,y+0.046+k*0.074,z),Vector3(0.255,0.107,0.245),"ffbd36" if j!=1 else "c5edf3")
		1:
			var h = 0.19+j*0.06
			block(x,y+h/2,z,0.19,h,0.16,"88aabe")
			block(x,y+h,z,0.24,0.09,0.19,"c8e4e6").rotate_z(0.08)
			block(x,y+0.065,z,0.23,0.05,0.19,"394450")
		2:
			Parts.ball(self,Vector3(x,y+0.115,z),Vector3(0.29,0.24,0.32),"ea8933")
			for side in [-1,1]:
				Parts.ball(self,Vector3(x+side*0.048,y+0.206,z+0.035),Vector3(0.035,0.048,0.136),"ffe09b").rotate_z(0.42)
		3:
			var tint = ["53ded8","fa7998","b79fff"][j]
			Parts.ball(self,Vector3(x,y+0.126,z),Vector3.ONE*0.22,tint)
			block(x,y+0.245,z,0.081,0.12,0.081,"cbf4f1")
			block(x,y+0.31,z,0.112,0.052,0.112,"b57944")
		4:
			block(x,y+0.115,z,0.24,0.23,0.21,"b77546")
			block(x,y+0.12,z+0.11,0.052,0.22,0.021,"f9d481").rotate_z(0.78)
