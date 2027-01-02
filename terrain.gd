extends StaticBody3D

signal surface_changed
signal dug(cells)

# Surface nets on a small integer grid. Store only excavated samples.
const AXES = [Vector3i.RIGHT, Vector3i.UP, Vector3i.BACK]
const Rules = preload("res://mining_rules.gd")
const Assay = preload("res://assay.gd")
const Catalog = preload("res://catalog.gd")
var ores = {}
var mineral_edges = {}
var mineral_sums = {}
var holes := {}
var fractures := {}
var recent_cuts = []
var section_cuts = {}

# Adjacent sections share corners. Keep references to the original marks.
func index_cut(cell):
	for index in range(section(cell.y+1),section(cell.y-1)+1):
		if fractures.has(cell):
			if not section_cuts.has(index): section_cuts[index] = {}
			section_cuts[index][cell] = fractures[cell]
		elif section_cuts.has(index):
			section_cuts[index].erase(cell)
			if section_cuts[index].is_empty(): section_cuts.erase(index)

# Cosmetic tracks sit on the newly exposed face, never on the removed voxel.
const TRACK_LIMIT = 3
var tracks = []
var pending_track = null
var track_frame = -1

func leave_track(origin,normal,across,slot,reach):
	track_frame = Engine.get_physics_frames()
	pending_track = [origin,normal,across,slot,reach]
	set_physics_process(true)

func _physics_process(_dt):
	# Wait for the replacement collision shapes to enter the space.
	if Engine.get_physics_frames()==track_frame: return
	set_physics_process(false)
	if pending_track==null: return
	var request = pending_track
	pending_track = null
	var start = request[0]+request[1]*0.12
	var end = request[0]-request[1]*request[4]
	var ray = PhysicsRayQueryParameters3D.create(start,end,1)
	var hit = get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit or hit.collider!=self or hit.normal.dot(request[1])<0.35: return
	var axis = request[2].slide(hit.normal).normalized()
	if axis.length_squared()<0.5: return
	for i in range(tracks.size()-1,-1,-1):
		if tracks[i][0].distance_squared_to(hit.position)<0.09: tracks.remove_at(i)
	tracks.push_front([hit.position,hit.normal,axis,mini(2,request[3])])
	if tracks.size()>TRACK_LIMIT: tracks.pop_back()
	var centers = PackedVector4Array()
	var axes = PackedVector3Array()
	var normals = PackedVector3Array()
	centers.resize(TRACK_LIMIT)
	axes.resize(TRACK_LIMIT)
	normals.resize(TRACK_LIMIT)
	for i in tracks.size():
		var p = tracks[i][0]
		centers[i] = Vector4(p.x,p.y,p.z,tracks[i][3])
		normals[i] = tracks[i][1]
		axes[i] = tracks[i][2]
	mat.set_shader_parameter("track_centers",centers)
	mat.set_shader_parameter("track_axes",axes)
	mat.set_shader_parameter("track_normals",normals)
	mat.set_shader_parameter("track_count",tracks.size())

# Keep a bounded set of scars visible while looking away. All damage is
# still stored by cell, including cuts outside this small shader cache.
func remember_cut(cell):
	index_cut(cell)
	recent_cuts.erase(cell)
	if fractures.has(cell): recent_cuts.push_front(cell)
	if recent_cuts.size()>3: recent_cuts.pop_back()
	var marks = PackedVector4Array()
	var normals = PackedVector3Array()
	marks.resize(3)
	normals.resize(3)
	var strokes = PackedVector3Array()
	strokes.resize(3)
	var count = 0
	for key in recent_cuts:
		var cut = fractures[key]
		for mark in [cut]+cut.get("history",[]):
			var p = mark.point
			marks[count] = Vector4(p.x,p.y,p.z,0.35+0.96*mark.get("fraction",0.4))
			normals[count] = mark.normal
			if not mark.get("drilled",true):
				strokes[count] = mark.get("travel",Vector3.ZERO)
			count += 1
			if count==3: break
		if count==3: break
	mat.set_shader_parameter("scars",marks)
	mat.set_shader_parameter("scar_normals",normals)
	mat.set_shader_parameter("pick_strokes",strokes)
	mat.set_shader_parameter("scar_count",count)

const LIMIT = 500
const HEIGHT = 4
var sections = {}
var revision = 0
# Edges are keyed by twice their midpoint, so each transition has one integer key.
var boundaries = {}
var sums = {}
var gradients = {}
var attributes = {}
var points = {}
var changed = {}
var protected_cells = {}
var mat = ShaderMaterial.new()

# Prefer a shorter diagonal on twisted rock walls. Keep floor and ceiling
# triangulation stable for the player, rails and hanging structures.
func alternate(face):
	if face[0].y>=-6 or face[0].y==face[2].y: return false
	var a: Vector3 = points[face[0]]
	var b: Vector3 = points[face[1]]
	var c: Vector3 = points[face[2]]
	var d: Vector3 = points[face[3]]
	if b.distance_squared_to(d)>=a.distance_squared_to(c)*0.94: return false
	return (b-a).cross(d-a).dot((c-b).cross(d-b))>0.001
const SIGNS = [-1,1]

func _ready():
	set_physics_process(false)
	mat.shader = preload("res://ground.gdshader")
	mat.set_shader_parameter("gravel",preload("res://nature/gravelly_sand.res"))
	mat.set_shader_parameter("gravel_surface",preload("res://nature/gravelly_sand_surface.res"))
	mat.set_shader_parameter("forest",preload("res://nature/forest_floor.res"))
	mat.set_shader_parameter("forest_surface",preload("res://nature/forest_floor_surface.res"))
	mat.set_shader_parameter("cliff",preload("res://nature/rock_face.res"))
	mat.set_shader_parameter("cliff_surface",preload("res://nature/rock_face_surface.res"))
	mat.set_shader_parameter("geology",preload("res://geology.res"))

func solid(p: Vector3i) -> bool:
	return p.y <= 0 and not holes.has(p)

# Two thin beds per 30m. Only newly unsupported material can come down.
enum { ROCK, SAND, GRAVEL }
static func bed(y:int) -> int:
	if y>=0: return ROCK
	match (-y)%30:
		4,5: return SAND
		10,11: return GRAVEL
	return ROCK

func excavate(hit: Vector3, radius: float, fallen=null, power=Rules.EXTREME,focused=false,shape=null,target=null) -> Array[Vector3i]:
	if boundaries.is_empty(): rebuild()
	var center = Vector3i(hit.round())
	var removed: Array[Vector3i] = []
	var span = floori(radius*(1.22 if shape!=null else 1.0)+0.5)
	var radius2 = radius*radius
	# Clip the search box up front. Skip empty rows before dictionary lookups,
	# but always include a forced target and preserve shaped tool cuts.
	for x in range(maxi(-span,-6-center.x),mini(span,6-center.x)+1):
		var dx = center.x+x-hit.x
		for y in range(maxi(-span,-LIMIT-center.y),mini(span,-center.y)+1):
			var dy = center.y+y-hit.y
			if shape==null and target==null and dx*dx+dy*dy>radius2: continue
			for z in range(maxi(-span,-6-center.z),mini(span,6-center.z)+1):
				var p = center + Vector3i(x,y,z)
				var offset = Vector3(p)-hit
				if shape!=null: offset = shape*offset
				if p!=target and offset.length_squared()>radius2: continue
				if protected_cells.has(p) or holes.has(p): continue
				# Leave embedded ore and unfinished cuts for a direct strike.
				if focused and p!=(target if target!=null else center) and (fractures.has(p) or (p.y< -5 and ores.has(p))): continue
				if power>=Rules.EXTREME or Rules.required(self,p)<=power:
					holes[p] = true
					removed.append(p)
	# Expand upward before remeshing. All released ores retain their original IDs.
	for i in removed.size():
		var above = removed[i]+Vector3i.UP
		while bed(above.y)!=ROCK and solid(above) and not protected_cells.has(above) and Rules.required(self,above)<=power:
			if focused and (fractures.has(above) or (above.y< -5 and ores.has(above))): break
			holes[above] = true
			removed.append(above)
			if fallen!=null: fallen.append(above)
			above += Vector3i.UP
	var dirty = {}
	for p in removed:
		if fractures.erase(p):
			mark_dent(p)
			index_cut(p)
		if p in recent_cuts: remember_cut(p)
		update_edges(p)
		# A changed cell corner can be shared only by samples one layer away.
		for y in range(p.y-1,p.y+2):
			dirty[section(y)] = true
	flush_points()
	for index in dirty: rebuild_section(index)
	if not removed.is_empty():
		revision += 1
		dug.emit(removed)
	for p in removed:
		if p.y==0:
			surface_changed.emit()
			break
	return removed

# A solid sample shares eight surface-net corners. Recompute from their
# original crossings so repeated strikes and reloads never compound offsets.
const CORNERS = [Vector3i.ZERO,Vector3i.RIGHT,Vector3i.UP,Vector3i.BACK,
	Vector3i(1,1,0),Vector3i(0,1,1),Vector3i(1,0,1),Vector3i.ONE]

func mark_dent(cell):
	for corner in CORNERS:
		var key = cell-corner
		if sums.has(key):
			attributes.erase(key)
			changed[key] = true

func indent(cell):
	if not fractures.has(cell): return
	mark_dent(cell)
	if changed.is_empty(): return
	flush_points()
	for index in range(section(cell.y+1),section(cell.y-1)+1):
		if boundaries.has(index): rebuild_section(index)

func dent_offset(cell,point):
	var offset = Vector3.ZERO
	for corner in CORNERS:
		var cut = fractures.get(cell+corner)
		if cut==null: continue
		offset += dent(cut,point)
		for prior in cut.get("history",[]): offset += dent(prior,point)
	return offset.limit_length(0.16)

func dent(mark,point):
	var delta = point-mark.point
	if absf(delta.dot(mark.normal))>0.45: return Vector3.ZERO
	# Deeper impacts spread along the bedding. Keep the displacement
	# cap so overlapping cuts never invert the collision surface.
	var stress = smoothstep(18.0,360.0,-mark.point.y)
	delta.y *= 1.0+stress*0.32
	var falloff = 1.0-smoothstep(0.25,1.12+0.18*stress,delta.length())
	return -mark.normal*falloff*0.22*mark.get("fraction",0.4)

func section(y):
	return maxi(0,floori(-y / float(HEIGHT)))

func rebuild():
	tracks.clear()
	pending_track = null
	mat.set_shader_parameter("track_count",0)
	section_cuts.clear()
	for cell in fractures: index_cut(cell)
	recent_cuts.clear()
	mat.set_shader_parameter("scar_count",0)
	for cell in fractures.keys().slice(-3): remember_cut(cell)
	revision += 1
	boundaries.clear()
	mineral_edges.clear()
	mineral_sums.clear()
	sums.clear()
	gradients.clear()
	attributes.clear()
	points.clear()
	for x in range(-8,9):
		for z in range(-8,9):
			update_edges(Vector3i(x,1,z))
	for p in holes: update_edges(p)
	var dirty = sections.duplicate()
	dirty.merge(boundaries)
	flush_points()
	for index in dirty: rebuild_section(index)

	surface_changed.emit()

# Only the six edges touching a newly empty sample can change. The four
# surrounding cells share a vertex average even across section boundaries.
func update_edges(a: Vector3i):
	var index = section(a.y)
	if not boundaries.has(index): boundaries[index] = {}
	for i in 3:
		for sign_dir in SIGNS:
			var b: Vector3i = a+AXES[i]*sign_dir
			var key = a+b
			if not solid(b):
				var other = boundaries.get(section(b.y))
				if other!=null and other.has(key):
					update_points(key,other[key],-1)
					other.erase(key)
				continue
			var base = a if sign_dir==1 else b
			var u: Vector3i = AXES[(i+1)%3]
			var v: Vector3i = AXES[(i+2)%3]
			var quad = [base,base-u,base-u-v,base-v]
			if sign_dir<0: quad.reverse()
			# Only an exposed underground crossing can colour the wall.
			var kind = ores.get(b,-1)
			if b.y<0 and Assay.FEED.has(kind):
				mineral_edges[key] = Color(Catalog.COLORS[kind])
			boundaries[index][key] = quad
			update_points(key,quad,1)

func update_points(key: Vector3i,quad,delta: int):
	var mid = Vector3(key)*0.5
	# Every crossing contributes one unit toward open air. The winding
	# carries its sign, even when an old crossing is being removed.
	var direction = Vector3(quad[2]-quad[0]).cross(Vector3(quad[1]-quad[0]))*delta
	var contribution = Vector4(mid.x,mid.y,mid.z,1)*delta
	var ore = mineral_edges.get(key)
	if ore!=null:
		if delta<0: mineral_edges.erase(key)
		for corner in quad:
			var total = mineral_sums.get(corner,Color(0,0,0,0))+ore*delta
			if total.a<0.5: mineral_sums.erase(corner)
			else: mineral_sums[corner] = total
	for cell in quad:
		attributes.erase(cell)
		var sum: Vector4 = sums.get(cell,Vector4.ZERO)+contribution
		if sum.w==0:
			gradients.erase(cell)
			sums.erase(cell)
			points.erase(cell)
		else:
			gradients[cell] = gradients.get(cell,Vector3.ZERO)+direction
			sums[cell] = sum
			changed[cell] = true

# Accumulate all edits before displacing a shared corner. A single cut may
# remove and recreate all of its edges, but only the final normal matters.
func flush_points():
	for cell in changed:
		if not sums.has(cell): continue
		var sum: Vector4 = sums[cell]
		var point = Vector3(sum.x,sum.y,sum.z)/sum.w
		# Offset shared corners, never individual triangles. Keep walkable
		# floors, entrances and unstable sand/gravel beds undisturbed.
		if point.y < -6.0 and bed(cell.y)==ROCK:
			var normal = gradients[cell].normalized()
			var face = 1.0-smoothstep(0.36,0.78,normal.y)
			var ledge = sin(point.y*2.61+point.x*0.47-point.z*0.38)
			var chip = float(hash(cell)&1023)/1023.0-0.5
			# Ease the sharpest inside and outside bends toward the shared
			# cell centre, leaving planar walls and walkable surfaces intact.
			var center = Vector3(cell)+Vector3.ONE*0.5
			var bend = 1.0-maxf(absf(normal.x),absf(normal.z))
			point += normal*face*(0.061*ledge+0.12*chip+0.43*bend*(center-point).dot(normal))
		if section_cuts.has(section(cell.y)): point += dent_offset(cell,point)
		points[cell] = point

	changed.clear()

func rebuild_section(index):
	var faces: Array = boundaries.get(index,{}).values()
	if not sections.has(index):
		if faces.is_empty(): return
		var mesh = MeshInstance3D.new()
		mesh.material_override = mat
		var collision = CollisionShape3D.new()
		add_child(mesh)
		add_child(collision)
		sections[index] = [mesh,collision]
	var surface = sections[index][0]
	var collider = sections[index][1]
	if faces.is_empty():
		surface.mesh = null
		collider.shape = null
		return
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	var seams = PackedInt32Array()
	var indices = PackedInt32Array()
	indices.resize(faces.size()*6)
	var write: int = 0
	var ids: Dictionary[Vector3i,int] = {}
	var has_ore = not mineral_sums.is_empty()
	# Physics consumes triangle soup. Only send distinct vertices to the GPU.
	# Saddles need a separate normal per face even when positions coincide.
	var quad = Vector4i.ZERO
	for face in faces:
		for corner in 4:
			var key: Vector3i = face[corner]
			var cached: int = ids.get(key,-1)
			if cached>=0:
				quad[corner] = cached
				continue
			var vertex = attributes.get(key)
			if vertex==null:
				var point: Vector3 = points[key]
				var normal: Vector3 = gradients[key].normalized()
				if normal==Vector3.ZERO:
					# Opposite crossings at a saddle cancel each other out.
					var a: Vector3 = points[face[0]]
					normal = (points[face[2]]-a).cross(points[face[1]]-a).normalized()
				var tint = mineral_sums.get(key,Color(0,0,0,0))
				if tint.a>0:
					var strength = minf(1.0,tint.a*0.68)
					tint = (tint/tint.a).srgb_to_linear()*strength
				vertex = [point,normal,strata(point.y,normal.y),tint.to_abgr32()]
				if gradients[key]!=Vector3.ZERO: attributes[key] = vertex
			var id: int = vertices.size()
			if attributes.has(key): ids[key] = id
			quad[corner] = id
			vertices.append(vertex[0])
			normals.append(vertex[1])
			colors.append(vertex[2])
			if has_ore: seams.append(vertex[3])
		var flip = alternate(face)
		indices[write] = quad.x
		indices[write+1] = quad.y
		indices[write+2] = quad.w if flip else quad.z
		indices[write+3] = quad.y if flip else quad.x
		indices[write+4] = quad.z
		indices[write+5] = quad.w
		write += 6
	if section_cuts.has(index):
		var detail = preload("res://cut_detail.gd").new()
		indices = detail.refine(section_cuts[index],index,self,vertices,normals,colors,seams,indices)
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh = ArrayMesh.new()
	if not seams.is_empty():
		arrays[Mesh.ARRAY_CUSTOM0] = seams.to_byte_array()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	surface.mesh = mesh
	# Preserve exact winding and triangle order for strike face lookups.
	var collision = PackedVector3Array()
	collision.resize(indices.size())
	for i in indices.size(): collision[i] = vertices[indices[i]]
	var shape = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(collision)
	collider.shape = shape

func strata(y: float,ny: float) -> Color:
	var material = bed(roundi(y))
	if material==SAND: return Color("ad865e")
	if material==GRAVEL: return Color("787269")
	if y>0.4 and ny>0.85: return Color(0x87bc57ff)
	if y > -5: return Color(0x89593bff)
	if y >= -11: return Color(0x705d50ff)
	if y >= -19: return Color(0x655f57ff)
	if y >= -33: return Color(0x505359ff)
	if y >= -48: return Color(0x484447ff)
	if y >= -99: return Color(0x665345ff)
	if y >= -149: return Color(0x43534cff)
	if y >= -200: return Color(0x755644ff)
	if y >= -250: return Color(0x464c52ff)
	if y >= -300: return Color(0x513e39ff)
	if y >= -369: return Color(0x38494eff)
	if y >= -439: return Color(0x493631ff)
	return Color(0x3e4541ff)
