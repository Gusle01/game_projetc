extends RefCounted

const Loc = preload("res://locales.gd")
const KINDS = [2,4,5,13,34,35,37,38,41,44,46,53]
const SIDE = 368.0
const CENTER = Vector2.ONE*184
const HALF = 129.0

static func name_of(style):
	return Loc.t("브릴리언트 컷" if style==0 else "스텝 컷")

static func available(g,id):
	var q = g.quality
	if not g.lodge.inside or not q.carrying(id): return false
	var c = q.certificates[id]
	return c.kind in KINDS and c.get("finish",0)==2 and not c.has("gem") and g.bag.count(c.kind)>g.reserved(c.kind)

# The preferred plane is tied to the specimen, including across reloads.
static func axis(c,style):
	var degrees = posmod(hash([c.tag,c.lot,0x1548]),111)-55
	return Vector2.RIGHT.rotated(deg_to_rad(degrees+style*90))

static func evaluate(c,style,path):
	if style not in [0,1] or path.size()<2: return {}
	var d = axis(c,style)
	var a = path[0]-CENTER
	var b = path[-1]-CENTER
	if a.dot(d)>b.dot(d):
		var tmp = a
		a = b
		b = tmp
	if a.distance_to(-d*HALF)>27 or b.distance_to(d*HALF)>27: return {}
	var alignment = clampf(1.0-absf((b-a).normalized().cross(d))*2.6,0,1)
	var error = 0.0
	var distance = 0.0
	for i in range(1,path.size()):
		var p = path[i-1]-CENTER
		var v = path[i]-CENTER
		var span = p.distance_to(v)
		error += span*(absf(p.cross(d))+absf(v.cross(d)))*0.5
		distance += span
	var precision = clampf(1.0-error/distance/40.0-maxf(0,distance-320)/400,0,1)
	# Step cuts retain more mass. Brilliant cuts reward accurate alignment.
	var yield_rate = (0.43 if style==0 else 0.55)*(0.45+0.29*alignment+0.26*precision)
	var grams = maxi(1,floori(c.lot.y*yield_rate))
	var score = alignment*0.4+precision*0.6
	var multiplier = 0.58+float(grams)/c.lot.y+score*(0.40+0.39*float(c.lot.y)/c.lot.x)
	multiplier += score*score*(0.38 if style==0 else 0.11)
	return {"style":style,"grams":grams,"alignment":roundi(100*alignment),"precision":roundi(100*precision),"percent":roundi(100*multiplier),"sold":false}

static func price(g,c,gem):
	var q = g.quality
	var base = q.market(c.kind,q.assessed(c.kind,c.grade,c.tag))
	return g.social.sale(maxi(1,roundi(base*gem.percent/100.0)))

static func commit(g,id,style,path):
	if not available(g,id): return false
	var q = g.quality
	var c = q.certificates[id]
	var result = evaluate(c,style,path)
	if result.is_empty(): return false
	# Remove this specific stone even when a more valuable sibling sorts first.
	var pair = Vector2i(c.kind,c.grade)
	q.specimens[pair].erase(c.tag)
	if q.specimens[pair].is_empty(): q.specimens.erase(pair)
	q.pop_grade(c.kind,c.grade,q.bag,{})
	g.bag.erase(c.kind)
	c.gem = result
	if q.exhibits.get(c.kind)==id: g.lodge.refresh_gallery()
	g.sound.play("ring")
	g.SaveData.write(g)
	return true

static func sell(g,id):
	var c = g.quality.certificates.get(id,{})
	if not g.lodge.inside or not c.has("gem") or c.gem.sold: return false
	settle(g,c,price(g,c,c.gem))
	return true

static func settle(g,c,amount):
	if c.gem.sold or amount<=0: return false
	var debt = mini(g.travel.debt,amount)
	g.travel.debt -= debt
	g.cash += amount-debt
	c.gem.sold = true
	c.gem.receipt = amount
	g.guide.sold = true
	g.sound.play("sale")
	g.SaveData.write(g)
	return true

static func model(g,c):
	var obj = g.deposits.graded(c.kind,c.grade,g.assay.source(c.tag))
	for part in obj.get_children(): part.free()
	var brilliant = c.gem.style==0
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rings = []
	for layer in [Vector2(0.53,0.53),Vector2(0.83,0.34),Vector2(1,0.06),Vector2(1,0),Vector2(0.67,-0.32)]:
		var ring = []
		var sides = 16 if brilliant else 8
		for i in sides:
			var point = Vector3.RIGHT.rotated(Vector3.UP,TAU*i/sides+(PI/16 if rings.size()==1 else 0.0))
			if not brilliant:
				var corners = [Vector2(1,-0.68),Vector2(0.72,-1),Vector2(-0.72,-1),Vector2(-1,-0.68),Vector2(-1,0.68),Vector2(-0.72,1),Vector2(0.72,1),Vector2(1,0.68)]
				point = Vector3(corners[i].x*0.72,0,corners[i].y*1.12)
			ring.append(point*layer.x+Vector3.UP*layer.y)
		rings.append(ring)
	for i in rings[0].size():
		var j = (i+1)%rings[0].size()
		for v in [rings[0][j],rings[0][i],Vector3.UP*0.53,rings[-1][i],rings[-1][j],Vector3.DOWN*0.92]: st.add_vertex(v)
		for k in range(1,rings.size()):
			var top = rings[k-1]
			var base = rings[k]
			for v in [top[i],top[j],base[i],base[i],top[j],base[j]]: st.add_vertex(v)
	st.generate_normals()
	obj.mesh = st.commit()
	obj.scale = Vector3.ONE*(0.115+0.19*pow(c.gem.grams/700.0,1.0/3.0))
	obj.rotation = Vector3.ZERO
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://cut_gem.gdshader")
	mat.set_shader_parameter("tint",Color(g.deposits.COLORS[c.kind]))
	mat.set_shader_parameter("clarity",c.gem.precision/100.0)
	obj.material_override = mat
	return obj
