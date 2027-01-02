extends RefCounted

# A bent wire frame and its tongue share one surface on every wrist.
static var cached: ArrayMesh

static func build():
	if cached: return cached
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path = []
	for corner in 4:
		var a = corner*PI/2
		var center = Vector3(0,0.017*signf(cos(a+PI/4)),0.023*signf(sin(a+PI/4)))
		for step in 5:
			var theta = a+step*PI/8
			path.append(center+Vector3(0,cos(theta),sin(theta))*0.007)
	wire(st,path,0.0036,true)
	wire(st,[Vector3(0,0,-0.030),Vector3(-0.002,0,-0.017),Vector3(-0.002,0,0.021),Vector3(-0.006,0,0.030)],0.0026,false)
	st.index()
	cached = st.commit()
	return cached

static func wire(st,path,radius,loop):
	var rows = []
	var count = path.size()
	for j in count:
		var prev = path[(j+count-1)%count] if loop else path[maxi(0,j-1)]
		var next = path[(j+1)%count] if loop else path[mini(count-1,j+1)]
		var tangent = (next-prev).normalized()
		var axis = tangent.cross(Vector3.LEFT).normalized()
		var row = []
		for k in 10:
			var a = k*TAU/10
			var n = Vector3.LEFT*cos(a)+axis*sin(a)
			row.append([path[j]+n*radius,n])
		rows.append(row)
	for j in range(count if loop else count-1):
		var a = rows[j]
		var b = rows[(j+1)%count]
		for k in 10:
			var l = (k+1)%10
			for vertex in [a[k],b[k],a[l],a[l],b[k],b[l]]:
				st.set_normal(vertex[1])
				st.add_vertex(vertex[0])
