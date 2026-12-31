extends RefCounted

const Loc = preload("res://locales.gd")

const FIELDS = ["cash","bag","bread","maximum","stamina","drill","capacity","lift","express","deepest","checkpoint","relic"]

static func exists(path):
	return FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")

static func write(game):
	var path = game.save_path
	if path.is_empty(): return false
	game.career.sync(game)
	var data = {
		"career":game.career.state(),
		"haul":game.haul.state(),"rail":game.rail.state(),
		"layout": game.layout.data,
		"quality": game.quality.state(),
		"assay": game.assay.state(),
		"workwear":game.tool.abrasion,
		"soil":game.tool.soil_state(),
		"refinery": game.refinery.state(),
		"social": game.social.state(),
		"hollows": game.hollows.state(),
		"trail": game.trail.state(),
		"risk": game.risk.state(),
		"travel": game.travel.state(),
		"atlas":game.atlas.state(),"building":game.building.state(),
		"town": game.town.state(),"office":game.office.state(),
		"engraving": game.engraving.state(),
		"version": 8, "charges": game.blasting.stock, "sites": game.sites.state(), "forge": game.forge.state(), "workshop": game.workshop.state(), "orders": game.orders.state(), "held": game.held, "favorites": game.favorites, "lodge": game.lodge.state(), "sold": game.guide.sold, "guide": game.guide.enabled,
		"encounters": game.guide.completed, "levels": game.progress.levels, "events": game.progress.events,
		"appraisals": game.progress.appraisals, "record": game.progress.record,
		"weather_cycle": game.village.weather.cycle, "day_time": game.day_time, "steel": game.steel, "equipped": game.equipped,
		"solved": game.solved, "rewarded": game.rewarded,
		"deep_solved": game.expedition.deep.solved, "opened": game.expedition.opened, "visited": game.expedition.visited,
		"discovered": game.discovered, "seed": game.deposits.world_seed, "starter_seam":game.deposits.starter_seam,
		"vein_voids":game.deposits.veins.excluded,
		"legacy_voids":game.deposits.legacy_voids,
		"drops": game.deposits.snapshot(), "collected": game.deposits.collected, "holes": game.terrain.holes, "fractures":game.terrain.fractures,
		"position": game.player.position, "yaw": game.player.rotation.y,
		"pitch": game.camera.rotation.x
	}
	data.merge(game.Preferences.capture(game))
	for key in FIELDS:
		data[key] = game.get(key)
	var file = FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file:
		file.store_var(data)
		file.flush()
		var ok = file.get_error()==OK
		file.close()
		if ok and commit(game,path): return true
	game.message(Loc.t("저장 실패 · 디스크 여유 공간을 확인하세요"))
	return false

static func commit(game,path):
	# Keep a previously loaded fallback intact while replacing a broken main save.
	var previous = path+".bad" if game.from_backup else path+".bak"
	var moved = FileAccess.file_exists(path)
	if moved and DirAccess.rename_absolute(path,previous)!=OK: return false
	if DirAccess.rename_absolute(path+".tmp",path)!=OK:
		if moved: DirAccess.rename_absolute(previous,path)
		return false
	game.from_backup = false
	return true

static func read_slot(path):
	if not FileAccess.file_exists(path): return {}
	var file = FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<8: return {}
	# store_var prefixes its payload with the byte count. Reject truncated files before decoding.
	if file.get_32()!=file.get_length()-4: return {}
	file.seek(0)
	var data = file.get_var()
	if not data is Dictionary or data.get("version") not in [2,3,4,5,6,7,8]: return {}
	if not data.has_all(FIELDS+["holes","collected","seed","position","yaw","pitch"]): return {}
	if not data.bag is Array or not data.holes is Dictionary or not data.collected is Dictionary: return {}
	if not data.position is Vector3 or not data.position.is_finite(): return {}
	for kind in data.bag:
		if not kind is int or kind<0 or kind>=preload("res://catalog.gd").VALUES.size(): return {}
	return data

static func restore(game):
	var path = game.save_path
	if path.is_empty(): return false
	if path==game.Preferences.DEFAULT_SAVE and not exists(path):
		for version in range(7,1,-1):
			path = "user://yard_v%d.save"%version
			if exists(path): break
	if not exists(path): return false
	var data = read_slot(path)
	if data.is_empty():
		data = read_slot(path+".bak")
		game.from_backup = not data.is_empty()
	if data.is_empty():
		game.unreadable = true
		game.save_path = ""
		game.message(Loc.t("저장 파일을 읽지 못했습니다. 원본을 보호하려고 자동 저장을 껐어요."))
		return false
	for key in FIELDS: game.set(key,data[key])
	game.haul.restore(data.get("haul",{}))
	game.travel.restore(data.get("travel",{}))
	game.atlas.restore(data.get("atlas",{}))
	game.building.restore(data.get("building",{}))
	game.blasting.stock = data.get("charges",0)
	game.progress.record = data.get("record",maxf(0,0.5-game.deepest.y) if game.deepest!=null else 0.0)
	game.career.restore(data.get("career",{}),game.progress.record)
	game.guide.sold = data.get("sold",game.drill or data.get("steel",false))
	game.guide.enabled = data.get("guide",true)
	game.guide.completed = data.get("encounters",{})
	game.progress.levels = data.get("levels",game.progress.levels)
	game.progress.events = data.get("events",{})
	game.progress.appraisals = data.get("appraisals",0)
	game.lodge.restore(data.get("lodge",{}))
	game.held = data.get("held",{})
	game.favorites = data.get("favorites",{})
	game.orders.restore(data.get("orders",{}))
	game.quality.restore(data.get("quality",{}))
	game.tool.abrasion = clampf(data.get("workwear",0.0),0,1)
	game.assay.restore(data.get("assay",{}))
	game.refinery.restore(data.get("refinery",{}))
	game.layout.data = data.get("layout",{})
	game.terrain.holes = data.holes
	game.terrain.fractures = data.get("fractures",{})
	game.sites.restore(data.get("sites",{}))
	game.expedition.visited = data.get("visited",{})
	game.expedition.deep.solved = data.get("deep_solved",{})
	game.expedition.opened = data.get("opened",{})
	game.discovered = data.get("discovered",{})
	game.deposits.generate(data.seed,data.get("starter_seam",false))
	game.deposits.migrate_seams(data)
	game.deposits.collected = data.collected
	game.social.restore(data.get("social",{}))
	game.office.restore(data.get("office",{}))
	game.town.restore(data.get("town",{}))
	game.workshop.restore(data.get("workshop",{}))
	game.engraving.restore(data.get("engraving",{}))
	game.forge.restore(data.get("forge",{}))
	game.workshop.generate(not data.has("workshop"))
	game.trail.layout(data.get("trail",{}))
	game.risk.layout(data.get("risk",{}))
	game.hollows.restore(data.get("hollows",{}))
	game.deposits.restore_drops(data.get("drops",{}))
	if game.career.ended and not data.has("career"): game.career.start_survey(game)
	for cell in data.collected:
		if game.deposits.ores.has(cell):
			game.discovered[game.deposits.ores[cell]] = true
	for kind in game.bag: game.discovered[kind] = true
	game.player.position = data.position
	game.player.rotation.y = data.yaw
	game.camera.rotation.x = data.pitch
	game.village.weather.cycle = clampi(data.get("weather_cycle",0),0,3)
	game.day_time = data.get("day_time",0.4)
	game.steel = data.get("steel",false)
	game.solved = data.get("solved",false)
	game.rewarded = data.get("rewarded",false)
	game.Preferences.apply(game,data)
	game.rail.restore(data.get("rail",{}))
	game.equip(data.get("equipped",2 if game.drill else 0))
	game.tool.restore_soil(data.get("soil",{}))
	game.message(Loc.t("이전 탐험을 이어갑니다"))
	return true
