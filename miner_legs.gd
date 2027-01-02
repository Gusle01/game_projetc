extends Node3D

# First-person clothing only. The player's capsule remains the only collider.
var boots = []
var thighs = []
var shins = []
var pads = []
var fabric
var boot_hide
var damp = 0.0
var last_glove
var last_damp = -1.0
var floor_ray = PhysicsRayQueryParameters3D.new()

func setup(tool):
	hide()
	floor_ray.collision_mask = 1
	fabric = tool.workwear(false)
	boot_hide = tool.LEATHER.duplicate()
	boot_hide.uv1_triplanar = true
	boot_hide.uv1_scale = Vector3.ONE*4.5
	var upper = boot_mesh([[0.038,0.081,0.165,-0.053],[0.069,0.083,0.163,-0.053],
		[0.102,0.079,0.149,-0.045],[0.132,0.073,0.091,-0.002],
		[0.181,0.073,0.083,0.004],[0.228,0.079,0.085,0.006]])
	var outsole = boot_mesh([[0.002,0.082,0.166,-0.053],[0.032,0.087,0.172,-0.053],[0.047,0.084,0.17,-0.053]])
	for side in [-1,1]:
		var foot = Node3D.new()
		add_child(foot)
		boots.append(foot)
		tool.part(foot,Vector3.ZERO,upper,"573c28").material_override = boot_hide
		tool.part(foot,Vector3.ZERO,outsole,"282b29")
		var cap = SphereMesh.new()
		cap.radial_segments = 18
		cap.rings = 7
		var toe = tool.part(foot,Vector3(0,0.064,-0.174),cap,"3e403f")
		toe.scale = Vector3(0.153,0.102,0.113)
		var collar = tool.tube(foot,Vector3.UP*0.22,0.034,0.085,0.084,"282b29")
		collar.scale.z = 1.05
		for row in 4:
			for sign_x in [-1,1]:
				var start = Vector3(0.037*sign_x,0.12+0.019*row,-0.155+0.016*row)
				var end = start+Vector3(-0.074*sign_x,0.019,0.016)
				var lace = tool.tube(foot,(start+end)*0.5,start.distance_to(end),0.0043,0.0043,"ffc454")
				lace.basis = Basis(Quaternion(Vector3.UP,(end-start).normalized()))
		for leg in [thighs,shins]:
			var part = tool.part(self,Vector3.ZERO,tool.canvas_shape(),"34463e")
			part.material_override = fabric
			leg.append(part)
		var joint = tool.part(shins.back(),Vector3(0,0.43,0),cap,"34463e")
		joint.scale = Vector3(0.19,0.63,0.19)
		joint.material_override = fabric
		var guard = Node3D.new()
		add_child(guard)
		pads.append(guard)
		var pad = tool.part(guard,Vector3.ZERO,cap,"3e403f")
		pad.scale = Vector3(0.183,0.232,0.113)
		for row in range(-1,2):
			var ridge = tool.part(guard,Vector3(0,row*0.039,-0.048),cap,"484a46")
			ridge.scale = Vector3(0.146,0.035,0.031)

# Cross sections follow the rounded toe box, tapered instep and ankle.
func boot_mesh(rows):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous = []
	for row in rows:
		var ring = []
		for j in 24:
			var angle = TAU*j/24.0
			var x = sin(angle)
			var z = cos(angle)
			ring.append(Vector3(signf(x)*pow(absf(x),0.74)*row[1],row[0],row[3]+signf(z)*pow(absf(z),0.74)*row[2]))
		if not previous.is_empty():
			for j in 24:
				var k = (j+1)%24
				for point in [previous[j],ring[j],ring[k],previous[j],ring[k],previous[k]]:
					st.add_vertex(point)
		previous = ring
	st.generate_normals()
	st.index()
	return st.commit()

func segment(node,a,b,width):
	node.position = (a+b)*0.5
	node.basis = Basis(Quaternion(Vector3.UP,(a-b).normalized()))
	node.scale = Vector3(width,a.distance_to(b)+0.064,width)

func update_pose(g,dt):
	var tool = g.tool
	var rain = g.village.weather.rain if g.village.weather.outdoors() else 0.0
	var moisture = maxf(g.building.water_depth,0.66*rain)
	moisture = clampf(maxf(moisture,tool.fatigue*0.43),0,1)
	damp = move_toward(damp,moisture,dt*(0.43 if moisture>damp else 0.06))
	if last_glove!=tool.glove_material or absf(last_damp-damp)>0.005 or (last_damp>0 and damp==0):
		last_damp = damp
		last_glove = tool.glove_material
		for mat in [tool.glove_material,tool.left_glove,tool.sleeve.get_child(0).material_override]:
			mat.set_shader_parameter("damp",damp)
	visible = g.camera.rotation.x< -0.61 and not g.inspection.visible and g.travel.climbing<0 and not g.rail.driver.line and g.travel.trip==null
	if not visible: return
	fabric.set_shader_parameter("abrasion",tool.abrasion)
	fabric.set_shader_parameter("buildup",tool.cloth_dust)
	fabric.set_shader_parameter("residue",tool.cloth_tint)
	fabric.set_shader_parameter("smear",tool.glove_mud)
	fabric.set_shader_parameter("damp",maxf(damp,g.building.water_depth))
	boot_hide.albedo_color = Color("967863").lerp(Color("45342b"),maxf(damp,tool.glove_mud))
	var velocity = g.player.basis.inverse()*g.player.velocity
	velocity.y = 0
	var gait = 0.0 if tool.reduced or not g.player.is_on_floor() else tool.stride_weight
	var shift = 0.0 if tool.reduced else clampf(tool.transfer,-0.5,1.0)
	var bend = 0.0 if tool.reduced else tool.crouch
	var turn = 0.0 if tool.reduced else tool.twist*(-1.0 if tool.kind==1 else 1.0)
	# Shift the visual stance behind the aim ray when leaning over a shaft.
	# Floor probes follow each sole. Camera and collision capsule stay fixed.
	var lean = smoothstep(1.04,1.53,-g.camera.rotation.x)
	var balance = Vector3.ZERO if tool.reduced else tool.stance*(1.0-gait)
	if tool.kind==1:
		balance.x *= -1
		balance.z *= -1
	var sway = 0.048*balance.x+0.027*gait*cos(tool.stride_phase)+0.032*shift+0.072*turn
	for i in 2:
		var side = i*2-1
		var phase = tool.stride_phase+i*PI
		var step = velocity.normalized()*sin(phase)*0.185*gait
		var flight = maxf(0,cos(phase))
		var lift = flight*flight*0.093*gait
		var foot = boots[i]
		var sole = Vector3(side*(0.152+0.046*lean)+step.x*0.35,0,-0.058+step.z+0.235*lean)
		var at = to_global(sole)
		floor_ray.from = at+Vector3.UP*0.34
		floor_ray.to = at+Vector3.DOWN*0.28
		var floor_hit = get_world_3d().direct_space_state.intersect_ray(floor_ray)
		var up = Vector3.UP
		if floor_hit and floor_hit.normal.y>0.55:
			var slope = global_basis.inverse()*floor_hit.normal
			var tilt = minf(1.0,0.42/maxf(0.001,Vector3.UP.angle_to(slope)))
			if not tool.reduced: up = Vector3.UP.slerp(slope,tilt*(1.0-0.75*flight*gait))
			sole.y = clampf(floor_hit.position.y-at.y,-0.15,0.23)
		foot.position = sole+Vector3.UP*lift
		# Toe down on push-off, heel first on landing. Keep stance planted.
		var pitch = lift*2.9*sin(phase)*(-velocity.normalized().z)
		var planted = Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,-side*0.14)
		foot.basis = planted*Basis(Vector3.RIGHT,pitch)
		var hip = Vector3(side*0.135+sway,0.90-0.052*shift-0.14*bend,0.46+0.13*lean+0.055*bend-0.061*side*turn)
		# Pelvis moves over the supporting leg without moving either boot.
		hip += Vector3(0,-0.038*balance.y-0.022*side*balance.x,0.071*balance.y-0.037*side*balance.z)
		var ankle = foot.position+foot.basis.y*0.18
		var knee = hip.lerp(ankle,0.53)+Vector3(side*(0.026+0.032*bend),0,-0.043-0.055*shift-0.69*lift-0.111*bend)
		knee += Vector3(step.x*0.42,-0.012*shift,-0.032*lift)
		knee += Vector3(0.019*balance.x,-0.018*side*balance.x,-0.045*side*balance.x-0.022*balance.y)
		pads[i].position = knee+Vector3(0,0.045,-0.084)
		pads[i].rotation.x = 0.67+lift-0.28*bend
		segment(thighs[i],hip,knee,1.16)
		segment(shins[i],knee,ankle,0.86)
