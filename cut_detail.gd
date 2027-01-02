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
		for saved in [cut]+cut.get("history",[]):
			if not saved.has("drilled"): continue
			var mark = saved.duplicate()
			var kind = terrain.ores.get(cell,-1)
			if cell.y<0 and terrain.Assay.FEED.has(kind):
				# Match CUSTOM0's little-endian premultiplied colour layout.
				var tint = Color(terrain.Catalog.COLORS[kind]).srgb_to_linear()
				mark.mineral = Color.hex(tint.to_abgr32())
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
		split(indices[i],indices[i+1],indices[i+2],4,sites)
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
			var split_depth = 0.0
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
				# Two staggered shear planes extend from the notch along the
				# pick stroke. Deepen the same channels on subsequent hits.
				var run = absf(along)
				var reach = 0.17+0.21*site.fraction
				var bend = 0.022*sin(27.0*along)+0.24*along
				var branch = absf(crosswise-bend)
				var fork_wall = crosswise+0.52*along+0.016*sin(41.0*along)
				var fork = absf(fork_wall)
				var width = 0.064+0.023*site.fraction
				var edge = minf(branch,fork+0.014)
				var groove = (1.0-smoothstep(0.0,width,edge))*smoothstep(0.06,0.15,run)
				groove *= 1.0-smoothstep(reach-0.10,reach,run)
				split_depth = 0.062*site.fraction*groove
				colors[i] = colors[i].darkened(0.64*groove)
				var side = n.cross(site.travel)
				var wall = crosswise-bend if branch<fork+0.014 else fork_wall
				normals[i] = (normals[i]-side*clampf(wall/width,-1,1)*groove*1.6).normalized()
				offset -= n*split_depth
			else:
				# The pilot cuts first. Successive passes widen the shoulder
				# without moving the centre or consuming any random state.
				depth *= 1.0+0.15*(1.0-smoothstep(0.012,0.092,radius))
				radius += (1.0-site.fraction)*0.041*smoothstep(0.045,0.15,radius)
			var weight = 1.0-smoothstep(0.106,0.206,radius)
			if site.has("mineral") and not seams.is_empty():
				# Illuminate a narrow ribbon at the bottom of a real cut. Extend
				# its two ends along the cleavage as the face loses material.
				var axis = site.travel
				var run = delta.dot(axis)
				var crosscut = delta.dot(n.cross(axis))
				var path = 0.024*sin(28.0*run+site.point.y)+0.32*run
				var ribbon = 1.0-smoothstep(0.014,0.048+0.06*site.fraction,absf(crosscut-path))
				ribbon *= 1.0-smoothstep(0.12,0.17+0.23*site.fraction,absf(run))
				var cover = clampf(weight+split_depth*18.0+ribbon,0,1)*site.fraction
				if cover>0:
					seams[i] = Color.hex(seams[i]).lerp(site.mineral,cover).to_rgba32()
			if weight==0: continue
			var rim = weight*(1.0-weight)*4.0
			var lip = 0.0 if site.drilled else 0.034*rim*site.fraction
			if not site.drilled:
				# A slab breaks free between the forks only after the first notch.
				var run = delta.dot(site.travel)
				var span = absf(delta.dot(n.cross(site.travel))+0.13*run)
				var slab = smoothstep(0.04,0.13,run)*(1.0-smoothstep(0.18,0.30,run))
				slab *= (1.0-smoothstep(0.016,0.086,span))*smoothstep(0.32,0.85,site.fraction)
				lip -= 0.058*slab
				colors[i] = colors[i].lightened(0.13*slab)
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
		if marks.size()>1 or level==1:
			inside = []
			for site in marks:
				if level==1 and site.drilled: continue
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
