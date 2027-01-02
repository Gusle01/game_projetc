extends RefCounted

# Static fittings share one indexed surface, including the recessed bolt sockets.
static var covers = {}
static func build(solar):
	if covers.has(solar): return covers[solar]
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var dark = Color("171c20")
	var steel = Color("929a98")
	var rim = Color("50595b")
	for j in range(-4,5):
		var span = sqrt(0.081*0.081-pow(j*0.017,2))
		slat(st,Transform3D(Basis(Vector3.RIGHT,PI+0.32),Vector3(0,-0.251,j*0.017)),span,0.005,rim)
	for j in 6:
		var center = Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6)*0.095
		center.y = -0.241
		var mount = Transform3D(Basis(Vector3.RIGHT,PI),center)
		ring(st,mount,12,0.009,0.0,0.009,0.002,dark)
		ring(st,mount,12,0.009,0.002,0.006,0.002,rim)
		ring(st,mount,6,0.007,0.002,0.007,0.007,rim)
		ring(st,mount,6,0.007,0.007,0.006,0.008,steel)
		ring(st,mount,6,0.006,0.008,0.003,0.008,steel)
		ring(st,mount,6,0.003,0.008,0.003,0.005,dark)
		ring(st,mount,6,0.003,0.005,0.0,0.005,dark)
	if not solar:
		for side in [-1,1]:
			for j in 7:
				var y = -0.048+j*0.020
				var frame = Transform3D(Basis(Vector3.UP,side*PI/2)*Basis(Vector3.RIGHT,PI/2),Vector3(side*(0.113-y*0.042),y,0))
				slat(st,frame,0.043,0.010,dark)
				frame.origin += Vector3(side*0.006,0.003,0)
				slat(st,frame,0.039,0.004,rim)
	st.generate_normals()
	st.index()
	covers[solar] = st.commit()
	return covers[solar]

static func ring(st,frame,n,r0,y0,r1,y1,tint):
	st.set_color(tint)
	for j in n:
		var a = Vector3.BACK.rotated(Vector3.UP,TAU*j/n)
		var b = Vector3.BACK.rotated(Vector3.UP,TAU*(j+1)/n)
		var p = frame*(a*r0+Vector3.UP*y0)
		var q = frame*(b*r0+Vector3.UP*y0)
		var r = frame*(a*r1+Vector3.UP*y1)
		var s = frame*(b*r1+Vector3.UP*y1)
		for v in [p,r,q]: st.add_vertex(v)
		if r1>0:
			for v in [q,r,s]: st.add_vertex(v)

static func slat(st,frame,span,h,tint):
	# Chamfered outer face with inset ends.
	var rows = []
	for x in [-span,-span+0.003,span-0.003,span]:
		var row = []
		var scale = 0.58 if abs(x)==span else 1.0
		for yz in [Vector2(-0.019,-h),Vector2(0.003,-h),Vector2(0.005,-h*0.55),Vector2(0.005,h*0.55),Vector2(0.003,h),Vector2(-0.019,h)]:
			row.append(frame*Vector3(x,yz.x*scale,yz.y*scale))
		rows.append(row)
	st.set_color(tint)
	for j in 3:
		var a = rows[j]
		var b = rows[j+1]
		for k in 6:
			var l = (k+1)%6
			for v in [a[k],b[k],a[l],a[l],b[k],b[l]]: st.add_vertex(v)
	for k in range(1,5):
		for v in [rows[0][0],rows[0][k],rows[0][k+1],rows[3][0],rows[3][k+1],rows[3][k]]: st.add_vertex(v)
