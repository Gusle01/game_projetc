extends RefCounted

# Refine only the triangles beneath unfinished cuts. Coordinates are sampled
# on the original surface, so repeated remeshing cannot deepen an old cut.
var sites = []
var nearby = {}
var positions
var normals
var colors
var seams
var midpoints = {}
var triangles = PackedInt32Array()

func refine(cuts,index,terrain,vertices,axes,tints,minerals,indices):
	for cell in cuts:
		if index<terrain.section(cell.y+1) or index>terrain.section(cell.y-1): continue
		var cut = cuts[cell]
		for mark in [cut]+cut.get("history",[]):
			if not mark.has("drilled"): continue
			sites.append(mark)
			# Index the small support of each mark once per section rebuild.
			var lo = Vector3i((mark.point-Vector3.ONE*0.42).floor())
			var hi = Vector3i((mark.point+Vector3.ONE*0.42).floor())
			for x in range(lo.x,hi.x+1):
				for y in range(lo.y,hi.y+1):
					for z in range(lo.z,hi.z+1):
						var key = Vector3i(x,y,z)
						if not nearby.has(key): nearby[key] = []
						nearby[key].append(mark)
	if sites.is_empty(): return indices
	positions = vertices
	normals = axes
	colors = tints
	seams = minerals
	for i in range(0,indices.size(),3):
		split(indices[i],indices[i+1],indices[i+2],3,sites)
	for i in positions.size():
		var candidates = nearby.get(Vector3i(positions[i].floor()))
		if candidates==null: continue
		var offset = Vector3.ZERO
		for site in candidates:
			var delta = positions[i]-site.point
			if delta.length_squared()>0.17: continue
			var n = site.normal
			if absf(delta.dot(n))>0.235: continue
			var radial = delta.slide(n)
			var radius = radial.length()
			var depth = 0.23*site.fraction
			if not site.drilled:
				# An asymmetric gouge, widest just ahead of the pick.
				var along = radial.dot(site.travel)
				radial -= site.travel*(along*0.49+0.043)
				# Irregular shoulders aligned with the axe travel. Keep the same
				# ridges on later blows and when rebuilding a saved wall.
				var crosswise = radial.dot(n.cross(site.travel))
				var facet = sin(crosswise*71.0+along*29.0)*cos(along*52.0)
				radius = radial.length()*(1.36+0.16*facet)
				depth *= 0.68
			var weight = 1.0-smoothstep(0.106,0.206,radius)
			if weight==0: continue
			var rim = weight*(1.0-weight)*4.0
			var lip = 0.0 if site.drilled else 0.034*rim*site.fraction
			offset += n*(lip-depth*weight)
			var slope = weight*(1.0-weight)*depth*42.0
			normals[i] = (normals[i]-radial.normalized()*slope).normalized()
			colors[i] = colors[i].darkened(0.36*weight).lightened(0.09*rim)
		positions[i] += offset.limit_length(0.19)
	return triangles

func middle(a,b):
	var key = Vector2i(mini(a,b),maxi(a,b))
	if midpoints.has(key): return midpoints[key]
	var id = positions.size()
	midpoints[key] = id
	positions.append((positions[a]+positions[b])*0.5)
	normals.append((normals[a]+normals[b]).normalized())
	colors.append(colors[a].lerp(colors[b],0.5))
	if not seams.is_empty():
		var tint = Color.hex(seams[a]).lerp(Color.hex(seams[b]),0.5)
		seams.append(tint.to_rgba32())
	return id

func split(a,b,c,level,marks):
	if level>0:
		var bounds = AABB(positions[a],Vector3.ZERO).expand(positions[b]).expand(positions[c]).grow(0.42)
		var inside = marks
		if marks.size()>1:
			inside = []
			for site in marks:
				if bounds.has_point(site.point): inside.append(site)
		if not inside.is_empty() and bounds.has_point(inside[0].point):
			var ab = middle(a,b)
			var bc = middle(b,c)
			var ca = middle(c,a)
			split(a,ab,ca,level-1,inside)
			split(ab,b,bc,level-1,inside)
			split(ca,bc,c,level-1,inside)
			split(ab,bc,ca,level-1,inside)
			return
	triangles.append(a)
	triangles.append(b)
	triangles.append(c)
