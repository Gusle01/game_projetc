extends RefCounted

const Loc = preload("res://locales.gd")
const Assay = preload("res://assay.gd")
const Catalog = preload("res://catalog.gd")
const DIRECTIONS = [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK,Vector3i.DOWN,Vector3i.UP]
var members = {}
var extensions = {}
var excluded = {}

# Grow short, bending runs from existing deposits without moving any item
# or advancing the generator used by rooms and the starter shaft.
func grow(ores,world):
	var rng = RandomNumberGenerator.new()
	rng.seed = world ^ 0x11511
	var bands = {}
	for p in ores:
		if p.y> -9 or not Assay.FEED.has(ores[p]): continue
		var band = floori(-p.y/5.0)
		if not bands.has(band): bands[band] = []
		bands[band].append(p)
	for band in bands:
		var options = bands[band]
		var start = options[rng.randi_range(0,options.size()-1)]
		var kind = ores[start]
		var cursor = start
		var direction = rng.randi_range(0,3)
		for step in rng.randi_range(2,4):
			if step>0 and rng.randf()<0.56: direction = rng.randi_range(0,5)
			var previous = cursor
			for attempt in 6:
				var p = cursor+DIRECTIONS[(direction+attempt)%6]
				if absi(p.x)>6 or absi(p.z)>6 or (p.x==0 and p.z==4): continue
				if ores.has(p) or p.y> -9 or p.y< -500 or floori(-p.y/5.0)!=band: continue
				if kind>=Catalog.NICKEL:
					var limits = Catalog.BANDS[kind-Catalog.NICKEL]
					if -p.y<limits[0] or -p.y>limits[1]: continue
				direction = (direction+attempt)%6
				ores[p] = kind
				extensions[p] = true
				members[p] = kind
				members[start] = kind
				cursor = p
				break
			if cursor==previous: break

func migrate(ores,data):
	if data.has("vein_voids"):
		excluded = data.vein_voids
	else:
		var cuts = data.get("fractures",{})
		for p in extensions:
			if data.holes.has(p) or cuts.has(p): excluded[p] = true
	for p in excluded:
		if extensions.has(p): ores.erase(p)

func faces(t,cell):
	var count = 0
	for d in DIRECTIONS:
		if t.holes.has(cell+d): count += 1
	return count

func exposed(g,cell):
	return members.has(cell) and g.terrain.ores.get(cell,-1)==members[cell] and g.deposits.visible_ores.has(cell) and g.terrain.solid(cell)

func next_cell(t,cell):
	for d in DIRECTIONS:
		var p = cell+d
		if members.get(p,-1)==members[cell] and t.solid(p) and not t.protected_cells.has(p) and t.ores.get(p,-1)==members[cell]:
			return p
	return null

func hint(g,cell):
	var title = Loc.t("%s 광맥")%g.LOOT[members[cell]]
	var next = next_cell(g.terrain,cell)
	if next!=null:
		var offset = g.camera.global_basis.inverse()*Vector3(next-cell)
		if offset.z< -0.86: title += " "+Loc.t("안쪽")
		elif offset.z>0.86: title += " "+Loc.t("뒤쪽")
		else: title += " "+["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(offset.x,offset.y)*4/PI),8)]
	var count = faces(g.terrain,cell)
	var action = Loc.t("옆 암석을 파서 2면 노출")
	if g.equipped!=1: action = Loc.t("곡괭이로 정밀 채굴")
	elif count>=2 and g.quality.at(g.deposits.world_seed,cell,members[cell])==4:
		action = Loc.t("최고 등급 · 원석 1개 추가" if count>=3 else "최고 등급 · 3면 노출 시 원석 추가")
	elif count>=3: action = Loc.t("정밀 채굴 · 등급 상승 + 원석 1개")
	elif count==2: action = Loc.t("등급 상승 · 3면 노출 시 원석 추가")
	return title+"  ·  "+Loc.t("%d면 노출")%count+"  ·  "+action
