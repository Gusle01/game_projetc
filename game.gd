extends Node3D

const Loc = preload("res://locales.gd")

const SPAWN = Vector3(0,0.55,4)
const SHOP_BATCHES = [1,3,5]
const PRICES = {"steel":220,"drill":500,"bag":400,"bread":50,"stamina":250}
const _SHOPS = ["매입소", "철물점", "빵집", "연구소", "승강기"]
static var SHOPS:
	get: return Loc.group("game.SHOPS", _SHOPS)

const COLORS = ["e78735","347482","cc5255","7563aa","39445a"]
const Rules = preload("res://mining_rules.gd")
const Catalog = preload("res://catalog.gd")
var LOOT:
	get: return Catalog.NAMES
const VALUES = Catalog.VALUES
var engraving = preload("res://engraving.gd").new()
var forge = preload("res://forge.gd").new()
var building = preload("res://building.gd").new()
var atlas = preload("res://mine_map.gd").new()
var keys = preload("res://bindings.gd").new()
var travel = preload("res://travel.gd").new()
var risk = preload("res://risk.gd").new()
var hollows = preload("res://hollows.gd").new()
var trail = preload("res://trail.gd").new()
var social = preload("res://residents.gd").new()
var town = preload("res://town.gd").new()
var workshop = preload("res://workshop.gd").new()
var lodge = preload("res://homestead.gd").new()
var career = preload("res://career.gd").new()
var steam = preload("res://steam_achievements.gd").new()
var guide = preload("res://guide.gd").new()
var progress = preload("res://progression.gd").new()
var terrain = preload("res://terrain.gd").new()
var player = CharacterBody3D.new()
var camera = Camera3D.new()
var atmosphere = preload("res://atmosphere.gd").new()
var lower_body = preload("res://miner_legs.gd").new()
var lamp = OmniLight3D.new()
var tool = preload("res://equipment.gd").new()
var village = preload("res://village.gd").new()
var day_time = 0.4
const DAY_SECONDS = 720.0
var shops = []
var hud = preload("res://hud.gd").new()
var hint = Label.new()
var notice = Label.new()
var bag = []
var quality = preload("res://ore_quality.gd").new()
var assay = preload("res://assay.gd").new()
var refinery = preload("res://refinery.gd").new()
var held = {}
var favorites = {}
var orders = preload("res://orders.gd").new()
var office = preload("res://mine_office.gd").new()
var cash = 0:
	set(value):
		office.record(value-cash)
		cash = value
var stamina = 100.0
var maximum = 100
var bread = 0
const _TOOLS = ["나무 삽","강철 곡괭이","전동 드릴","태양 드릴"]
static var TOOLS:
	get: return Loc.group("game.TOOLS", _TOOLS)

const RADII = [1.17,1.35,1.65,1.94]
const DELAYS = [0.98,0.86,0.42,0.32]
const COSTS = [5,3,5,4]
var drill = false
var steel = false
var equipped = 0
var solved = false
var rewarded = false
var sensitivity = 1.0
var resumed = false
var started = false
var lift = false
var checkpoint = null
var deepest = null
var express = false
var relic = false
var layout = preload("res://mine_layout.gd").new()
var cooldown = 0.0
var timer = 0.0
var recall = 0.0
const SaveData = preload("res://save_data.gd")
const Preferences = preload("res://preferences.gd")
var graphics = preload("res://graphics.gd").new()
var from_backup = false
var unreadable = false
var save_path = Preferences.DEFAULT_SAVE
var mine_index = 0
var vsync_enabled = true
var recall_latched = false
var closing = false
var block_mouse = false
var discovered = {}
var sites = preload("res://buried_sites.gd").new()
var expedition = preload("res://expedition.gd").new()
var deposits = preload("res://deposits.gd").new()
var menu = preload("res://menu.gd").new()
var sound = preload("res://sound.gd").new()
var capacity = 10
var autosave = 0.0
var wave_delay = 0.0
var strike = preload("res://strike.gd").new()
var swing = 0.0
var stroke_time = 0.24
var blasting = preload("res://blasting.gd").new()
var rail = preload("res://railway.gd").new()
var haul = preload("res://haulage.gd").new()
var mining = preload("res://mining_fx.gd").new()
var release_to_dig = false
var lighting_timer = 0.0
var inspection = preload("res://field_inspection.gd").new()
var pickup_target = null:
	set(value):
		if value==pickup_target: return
		if deposits.loose.has(pickup_target): deposits.loose[pickup_target].focus(false)
		pickup_target = value
		if deposits.loose.has(value): deposits.loose[value].focus(true)
var pickup_in_reach = false

func box(parent, pos, size, tint, fixed=false):
	var mesh = BoxMesh.new()
	mesh.size = size
	var obj = MeshInstance3D.new()
	obj.mesh = mesh
	if parent == tool: obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	obj.material_override = mat
	parent.add_child(obj)
	obj.position = pos
	if fixed:
		var body = StaticBody3D.new()
		obj.add_child(body)
		var shape = CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		body.add_child(shape)
	return obj

const WOOD = preload("res://nature/weathered_brown_planks.res")
const SLATE = preload("res://nature/roof_slates_02.res")

func yard():
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.tonemap_exposure = 0.86
	env.environment.ssao_radius = 0.78
	env.environment.ssao_intensity = 1.65
	env.environment.ssao_power = 1.28
	env.environment.volumetric_fog_length = 18.0
	env.environment.volumetric_fog_albedo = Color("a5b3bc")
	env.environment.volumetric_fog_anisotropy = 0.24
	env.environment.volumetric_fog_sky_affect = 0.0
	env.environment.sky = Sky.new()
	env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var sky = ShaderMaterial.new()
	sky.shader = preload("res://village_sky.gdshader")
	sky.set_shader_parameter("cloud_map",preload("res://nature/cloud_noise.res"))
	env.environment.glow_hdr_threshold = 1.14
	env.environment.glow_hdr_scale = 1.15
	env.environment.glow_strength = 0.91
	env.environment.sky.sky_material = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("fff4df")
	env.environment.ambient_light_energy = 0.32
	add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-32,0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 38.0
	sun.directional_shadow_split_1 = 0.26
	sun.directional_shadow_fade_start = 0.79
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 0.68
	sun.shadow_blur = 1.35
	sun.light_energy = 0.56
	add_child(sun)
	for side in [-1,1]:
		box(self,Vector3(side*13,0,0),Vector3(10,1,36),"80b451",true).material_override = terrain.mat
		box(self,Vector3(0,0,side*13),Vector3(16,1,10),"80b451",true).material_override = terrain.mat
	for j in range(-9,10):
		box(self,Vector3(j,0.505,-7.64),Vector3(0.97,0.025,1.5),"cfaa78").material_override = WOOD
	for i in SHOPS.size():
		var p = Vector3((i-2)*4,0.5,-10)
		shops.append(p)
		box(self,p+Vector3(0,1.4,-0.3),Vector3(3.6,2.8,2.0),"f6dfae",true).material_override = WOOD
		box(self,p+Vector3(0,0.85,1.61),Vector3(3.2,0.2,0.38),"995435",true).material_override = WOOD
		var signboard = Label3D.new()
		Loc.sign_text(signboard,_SHOPS[i])
		signboard.font_size = 68
		signboard.pixel_size = 0.0055
		signboard.outline_size = 18
		add_child(signboard)
		signboard.position = p+Vector3(0,2.96,2.17)
		keeper(p+Vector3(0,0,1.15),i)
	box(self,Vector3(0,2,11),Vector3(7,3,5),"ffd69d",true).material_override = WOOD
	add_child(village)
	village.build(env.environment,sun)

func keeper(p,i):
	var npc = preload("res://character.gd").new()
	add_child(npc)
	npc.position = p
	npc.build(i)
	npc.settings = tool

func label(node, pos, size):
	add_child(node)
	node.position = pos
	node.add_theme_font_size_override("font_size",size)
	node.add_theme_constant_override("outline_size",7)
	node.add_theme_color_override("font_outline_color",Color("182636"))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func switch_mine(index):
	if started or closing or index==mine_index or index<0 or index>=Preferences.MINES.size(): return
	var tree = get_tree()
	if tree.current_scene!=self: return
	tree.set_meta("mine_index",index)
	tree.paused = false
	if tree.reload_current_scene()!=OK:
		tree.paused = true
		tree.set_meta("mine_index",mine_index)

func _ready():
	if get_tree().current_scene==self and save_path==Preferences.DEFAULT_SAVE:
		mine_index = get_tree().get_meta("mine_index",0)
		save_path = Preferences.MINES[mine_index]
	Loc.select(Preferences.language(self))
	# Menu input and portraits stay responsive while SceneTree pauses physics.
	process_mode = Node.PROCESS_MODE_ALWAYS
	deposits.process_mode = Node.PROCESS_MODE_PAUSABLE
	get_tree().auto_accept_quit = false
	orders.game = self
	engraving.game = self
	engraving.rng.randomize()
	forge.game = self
	forge.rng.randomize()
	add_child(mining)
	terrain.dug.connect(mining.check_floor)
	tool.soil_sifted.connect(mining.sift)
	add_child(blasting)
	add_child(workshop)
	workshop.game = self
	add_child(terrain)
	add_child(haul)
	haul.setup(self)
	add_child(rail)
	rail.setup(self)
	deposits.terrain = terrain
	deposits.quality = quality
	terrain.ores = deposits.ores
	add_child(deposits)
	deposits.ore_landed.connect(ore_landing,CONNECT_DEFERRED)
	add_child(expedition)
	add_child(sites)
	add_child(trail)
	add_child(hollows)
	add_child(risk)
	add_child(travel)
	add_child(building)
	add_child(social)
	add_child(sound)
	add_child(menu)
	add_child(guide)
	add_child(lodge)
	yard()
	player.collision_layer = 4
	add_child(player)
	var col = CollisionShape3D.new()
	col.shape = CapsuleShape3D.new()
	col.shape.radius = 0.32
	col.shape.height = 1.72
	col.position.y = 0.86
	player.add_child(col)
	player.floor_max_angle = 1.05
	player.floor_snap_length = 0.3
	player.position = SPAWN
	player.add_child(camera)
	camera.position.y = 1.52
	camera.rotation.x = -0.11
	camera.near = 0.04
	camera.far = 56.0
	camera.add_child(lamp)
	lamp.omni_range = 6
	lamp.light_energy = 0.0
	player.add_child(lower_body)
	lower_body.setup(tool)
	camera.add_child(tool)
	equip(0)
	add_child(hud)
	add_child(inspection)
	menu.exit_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.exit_shade.color = menu.shade.color
	menu.exit_shade.size = menu.shade.size
	menu.exit_shade.hide()
	add_child(menu.exit_shade)
	label(hint,Vector2(0,654),18)
	label(notice,Vector2(0,589),19)
	for l in [hint,notice]:
		l.add_theme_constant_override("outline_size",1)
		l.size.x = 1280
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.modulate = Color("ffdf88")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if DisplayServer.get_name()!="headless":
		vsync_enabled = DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED
	resumed = SaveData.restore(self)
	Preferences.load_local(self)
	if not resumed:
		deposits.generate(randi())
		layout.roll(deposits.world_seed)
		workshop.generate(true)
		trail.layout({})
		risk.layout({})
	progress.setup(self)
	sites.generate(self)
	expedition.generate()
	trail.build()
	risk.build()
	atlas.setup(self)
	guide.setup()
	lodge.setup(self)
	workshop.setup()
	add_child(town)
	town.setup(self)
	office.setup(self)
	social.setup()
	tool.visible = not lodge.inside and not rail.driver.line
	village.update(day_time)
	add_child(atmosphere)
	atmosphere.setup(self)
	building.setup()
	graphics.apply(self)
	career.sync(self,false)
	add_child(steam)
	started = get_tree().current_scene != self
	if not started: menu.show_page(-3)

func set_vsync(enabled):
	vsync_enabled = enabled
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED)
		vsync_enabled = DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and started and not closing and not menu.visible:
		inspection.close()
		menu.show_page(-4)
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and not closing:
		closing = true
		if menu.visible and (menu.shop==-4 or menu.help_from_settings): Preferences.save_local(self)
		if started: SaveData.write(self)
		get_tree().paused = true
		if not sound.muted: sound.toggle()
		# Let the audio thread release active playbacks before tearing down the scene.
		await get_tree().create_timer(0.18).timeout
		get_tree().quit()

func eat():
	if bread > 0 and stamina < maximum:
		bread -= 1
		stamina = min(maximum,stamina+60)
		message(Loc.t("빵을 먹었습니다"))
		SaveData.write(self)
	else: message(Loc.t("빵이 없거나 이미 체력이 가득 찼어요"))

func message(s):
	notice.text = keys.text(s)
	timer = 3.5

func _input(event):
	if closing or travel.trip!=null: return
	var raw = 0
	if event is InputEventKey and event.pressed and not event.echo: raw = event.keycode
	if event is InputEventMouseButton and event.pressed: raw = -event.button_index
	var code = keys.action(raw)
	if inspection.visible:
		inspection.handle(event,code)
		get_viewport().set_input_as_handled()
		return
	if menu.visible:
		var showpiece = refinery.art.showpiece
		if showpiece and showpiece.stage>=0:
			if raw in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER]:
				showpiece.finish()
				get_viewport().set_input_as_handled()
			return
		if menu.shop==menu.FACILITY and get_viewport().gui_get_focus_owner() is LineEdit and raw!=KEY_ESCAPE: return
		if menu.shop==menu.KEYS:
			if keys.waiting and raw!=0 and (not keys.conflict or raw>0):
				keys.capture(raw)
				get_viewport().set_input_as_handled()
			elif raw==KEY_ESCAPE:
				menu.dismiss()
				get_viewport().set_input_as_handled()
			return
		if menu.shop==menu.HELP and not menu.controls_only and raw>0 and code in FieldMenu.IDS:
			open_field(code)
			get_viewport().set_input_as_handled()
			return
		if raw<0: return
		if menu.shop==menu.DEEP and raw in [KEY_1,KEY_2,KEY_3,KEY_R]: code = raw
		if raw in [KEY_LEFT,KEY_RIGHT] and (menu.page_count>1 or menu.shop==menu.BOOK): code = raw
		if event is InputEventKey and event.pressed and not event.echo:
			if code==KEY_N and menu.shop>=0:
				social.panel.open(menu.shop,menu.shop)
			elif code==KEY_I and menu.shop==menu.BOOK:
				menu.show_page(menu.RISK)
			elif code==KEY_L and menu.shop==-4:
				atmosphere.toggle()
				menu.settings.refresh()
			elif code==KEY_F1 and menu.can_return_to_field():
				menu.return_to_field()
			elif code==KEY_F1 and menu.shop==-4:
				menu.show_page(menu.HELP)
			elif code==KEY_F1 and menu.shop==menu.HELP:
				menu.dismiss()
			elif menu.page_count>1 and code in [KEY_LEFT,KEY_RIGHT]:
				menu.turn_page(menu.page_count,1 if code==KEY_RIGHT else -1)
			elif menu.shop==menu.BOOK and menu.book.etching and code==KEY_ESCAPE:
				menu.book.close_etching()
			elif menu.shop==menu.BOOK and menu.book.confirming and code==KEY_ESCAPE:
				menu.book.cancel()
			elif menu.shop==menu.BOOK and menu.book.inspecting and code in [KEY_ESCAPE,KEY_LEFT,KEY_RIGHT]:
				if code==KEY_ESCAPE: menu.book.inspect(false)
				else: menu.book.preview(clampi(menu.book.sample+(1 if code==KEY_RIGHT else -1),0,5))
			elif (code in [KEY_ESCAPE,KEY_TAB,KEY_J,KEY_Q]
					or (code==KEY_M and menu.shop==menu.MAP)
					or (code==KEY_G and menu.shop==menu.BUILD)
					or (code==KEY_V and menu.shop==menu.TRAVEL)
					or (code==KEY_I and menu.shop==menu.RISK)
					or (code==KEY_N and menu.shop==menu.LIFE)
					or (code==KEY_Y and menu.shop==menu.REPORT)
					or (code==KEY_P and menu.shop in [menu.TOWN,menu.OFFICE])
					or (code==KEY_U and menu.shop==menu.WORKSHOP)
					or (code==KEY_K and menu.shop==menu.BOOK)):
				menu.dismiss()
			elif menu.shop==menu.DEEP and code in [KEY_1,KEY_2,KEY_3,KEY_R]:
				expedition.deep.shortcut(code)
			elif code==KEY_ENTER and get_viewport().gui_get_focus_owner() is Button:
				return
			elif code in [KEY_E,KEY_ENTER]:
				menu.shortcut()
			else: return
			get_viewport().set_input_as_handled()
		return
	if rail.start!=null and code in [KEY_ESCAPE,keys.CANCEL]:
		rail.cancel()
		return
	if building.selecting>=0 and code!=0:
		if code in [KEY_ESCAPE,keys.CANCEL,KEY_G]:
			building.cancel()
			return
		if code==keys.DIG:
			if not block_mouse: building.confirm()
			return
		if code in [KEY_X,KEY_E]: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		menu.show_page(-4)
		return
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseButton and event.pressed:
			block_mouse = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if rail.driver.line:
		if event is InputEventMouseMotion:
			rail.driver.look = clampf(rail.driver.look-event.relative.x*0.0025*sensitivity,-1.5,1.5)
			rail.driver.pitch = clampf(rail.driver.pitch-event.relative.y*0.0025*sensitivity,-0.97,0.75)
		if code not in [KEY_F8,KEY_F5,KEY_L,KEY_F6]: return
	if rail.tipping and code not in [KEY_F2,KEY_F5,KEY_ESCAPE]: return
	if rail.pushing and code in [KEY_E,KEY_G,KEY_Z,KEY_V,KEY_X,KEY_R,KEY_1,KEY_2,KEY_3,KEY_4]:
		rail.park()
	if rail.start!=null and code in [KEY_E,KEY_G,KEY_Z,KEY_V,KEY_X,KEY_R]: rail.cancel()
	if blasting.armed and code in [keys.DIG,keys.CANCEL]:
		if code==keys.CANCEL: blasting.cancel()
		elif not block_mouse: blasting.pending = true
		return
	if code==keys.CANCEL:
		inspection.examine()
		return
	if event is InputEventMouseMotion:
		var turn = -event.relative.x*0.0025*sensitivity
		if rail.steer(player.rotation.y+turn): player.rotate_y(turn)
		camera.rotation.x = clamp(camera.rotation.x-event.relative.y*0.0025*sensitivity,-1.56,1.45)
	if code!=0:
		if code in FieldMenu.IDS:
			open_field(code)
			return
		match code:
			KEY_E:
				if lodge.inside: menu.show_page(-9)
				elif player.position.distance_to(lodge.DOOR)<2.4: lodge.enter()
				elif building.target!=null: building.interact()
				elif risk.active>=0: risk.claim()
				elif hollows.nearby()>=0: hollows.claim()
				elif trail.nearby()>=0: trail.unlock()
				elif sites.nearby()>=0: sites.interact()
				elif guide.nearby()>=0: menu.show_page(-8)
				elif expedition.nearby()>=0: expedition.unlock()
				elif expedition.at_clock(): menu.show_page(-6)
				elif office.nearby(): office.open()
				elif town.nearby(): town.open()
				elif workshop.at_crane(): menu.workbench.open(menu,2)
				elif nearby()>=0: menu.show_page(nearby())
			KEY_G:
				if lodge.inside:
					lodge.page = (lodge.page+1)%maxi(1,ceili(discovered.size()/6.0))
					lodge.refresh_gallery()
				else: menu.show_page(menu.BUILD)
			KEY_Y: menu.show_page(menu.REPORT)
			KEY_C: workshop.scan()
			KEY_T: lodge.scan()
			KEY_Z: travel.ladder()
			KEY_R:
				if lodge.inside:
					recall_latched = true
					lodge.leave()
			KEY_H: guide.toggle()
			KEY_F1: menu.show_page(menu.HELP)
			KEY_Q: menu.show_page(-5)
			KEY_1,KEY_2,KEY_3,KEY_4: equip(code-KEY_1)
			KEY_L: atmosphere.toggle()
			KEY_X: blasting.toggle()
			KEY_F2: rail.toggle()
			KEY_F3: rail.rail_key()
			KEY_F4: rail.remove()
			KEY_F7: rail.switch_key()
			KEY_F8: rail.driver.toggle()
			KEY_O: haul.use()
			KEY_F: pickup()
			KEY_B: eat()
			KEY_F6:
				message(Loc.t("소리 켜짐") if sound.toggle() else Loc.t("소리 꺼짐"))
				if not Preferences.save_local(self): message(Loc.t("소리 설정을 저장하지 못했어요"))
			KEY_F5:
				if not save_path.is_empty():
					message(Loc.t("탐험 저장 완료"))
					SaveData.write(self)

const FieldMenu = preload("res://field_menu.gd")

func open_field(code):
	if menu.visible and code==KEY_V:
		if rail.pushing: rail.park()
		if rail.start!=null: rail.cancel()
	match code:
		KEY_K: menu.book.open(forge.target if forge.target>=0 else equipped)
		KEY_I: menu.show_page(menu.RISK)
		KEY_N: social.panel.open()
		KEY_P: town.open()
		KEY_U: menu.workbench.open(menu)
		KEY_V: travel.open()
		KEY_J: menu.show_page(-2)
		KEY_TAB: menu.show_page(-1)
		KEY_M: atlas.open()

func nearby():
	var result = -1
	var distance = 3.4
	for i in shops.size():
		var d = player.position.distance_to(shops[i])
		if d < distance:
			distance = d
			result = i
	return result

func net_sale():
	return maxi(0,total()-travel.debt)

func sale_offer(common=false):
	var amount = total(null,common)
	if common and amount>0: return Loc.t("일반 품목 판매   +%d원")%maxi(0,amount-travel.debt)
	if amount==0: return Loc.t("판매할 물건이 없습니다")
	return (Loc.t("보관분 제외 판매") if reserved_count()>0 else Loc.t("전부 판매"))+Loc.t("  +%d원") % maxi(0,amount-travel.debt)

func reserve_limit(kind):
	return capacity if held.has(kind) else lodge.required(kind)+orders.required(kind)+forge.required(kind)+office.required(kind)

func reserved(kind):
	return mini(bag.count(kind),reserve_limit(kind))

func reserved_count():
	var unique = {}
	for k in bag: unique[k] = true
	var count = 0
	for k in unique: count += reserved(k)
	return count

# Price and settlement share one partition, including rounding of the shop bonus.
func sale_limit(kind,common):
	var limit = reserve_limit(kind)
	if not common: return limit
	if Catalog.TIERS[kind]>0: return bag.size()
	# Preserve graded copies in addition to those earmarked for recipes.
	return limit+quality.bag.get(kind,[]).size()

func sale_kept(kind,common):
	return mini(bag.count(kind),sale_limit(kind,common))

func sale_value(kind,count,common):
	return quality.sell_amount(kind,count,true,common)

func total(kept=null,common=false):
	var sum = 0
	var sold = {}
	var used = {}
	for kind in bag:
		if used.get(kind,0)<sale_limit(kind,common):
			used[kind] = used.get(kind,0)+1
			if kept!=null: kept.append(kind)
		else:
			sold[kind] = sold.get(kind,0)+1
	for kind in sold: sum += sale_value(kind,sold[kind],common)
	return social.sale(sum)

func pay(price):
	if cash < price:
		message(Loc.t("%d원이 더 필요해요") % (price-cash))
		return false
	cash -= price
	return true

func equip(index):
	if not [true,steel,drill,rewarded][index]:
		message(Loc.t("아직 잠긴 장비입니다 · 철물점 또는 Q 의뢰 확인"))
		return
	strike.precise.stop(self)
	blasting.cancel()
	equipped = index
	swing = 0.0
	tool.resistance = 1.0
	tool.equip(index,forge.ranks[index],workshop.selected[index],engraving.tiers[index],forge.pick.tier,forge.service.parts[index])
	tool.set_wear(forge.service.wear[index]/float(forge.service.MAX_WEAR))

func buy_steel():
	if not steel and pay(social.price(1,PRICES.steel)):
		var first_tool = guide.learning()
		steel = true
		equip(1)
		sound.play("sale")
		message(Loc.t("첫 장비 완료 · 강철 곡괭이 장착 · 돌을 캘 수 있어요") if first_tool else Loc.t("강철 곡괭이 장착 · 체력 소모가 3으로 줄었어요"))
		SaveData.write(self)

func claim():
	if not solved or rewarded: return
	rewarded = true
	equip(3)
	sound.play("sale")
	message(Loc.t("의뢰 완료 · 태양 드릴을 받았습니다"))
	SaveData.write(self)

# Discounts round per unit, so splitting a purchase never changes the price.
func store_cost(shop,unit,batches):
	return social.price(shop,unit)*batches

func trade(i,batches=1,common=false):
	if batches not in SHOP_BATCHES: return
	var before = cash
	match i:
		0:
			var kept = []
			var amount = total(kept,common)
			if amount==0:
				message(Loc.t("판매할 물건이 없습니다"))
				return
			guide.sold = true
			var paid = mini(travel.debt,amount)
			travel.debt -= paid
			amount -= paid
			cash += amount
			var sold_counts = {}
			for k in bag: sold_counts[k] = sold_counts.get(k,0)+1
			for k in kept: sold_counts[k] -= 1
			quality.settle(sold_counts,common)
			bag = kept
			message(Loc.t("판매 완료   +%d원") % amount + (Loc.t("   ·   구조비 −%d원") % paid if paid else "") + (Loc.t("   ·   %d개 보관") % kept.size() if not kept.is_empty() else ""))
		1:
			if drill and capacity<20 and pay(social.price(1,PRICES.bag)):
				capacity += 10
				message(Loc.t("가방을 %d칸으로 늘렸어요") % capacity)
			elif not drill and pay(social.price(1,PRICES.drill)):
				var first_tool = guide.learning()
				drill = true
				equip(2)
				message(Loc.t("첫 장비 완료 · 전동 드릴 장착 · 채굴 키를 길게 누르세요") if first_tool else Loc.t("전동 드릴 장착!  더 넓고 빠르게 채굴합니다"))
		2:
			if pay(store_cost(2,PRICES.bread,batches)):
				bread += batches*(2 if lodge.expanded.has(2) else 1)
				message(Loc.t("빵을 샀어요   ·   B로 먹기"))
		3:
			if pay(social.price(3,PRICES.stamina)):
				var amount = 30 if lodge.expanded.has(3) else 20
				maximum += amount
				stamina += amount
				message(Loc.t("최대 체력 +%d") % amount)
		4:
			travel.build()
			return
	if cash != before: sound.play("sale")
	SaveData.write(self)

func legacy_return(fast):
	if not travel.at_terminal() or not (express if fast else lift): return
	var target = deepest if fast else checkpoint
	if target==null: return
	if menu.visible: menu.dismiss()
	player.position = target
	player.velocity = Vector3.ZERO
	SaveData.write(self)

func master_strike(hit,normal):
	if tool.rank!=5 or tool.reduced or wave_delay>0: return
	wave_delay = 0.24
	if DisplayServer.get_name()=="headless": return
	var wave = preload("res://master_impact.gd").new()
	add_child(wave)
	wave.start(hit,normal,equipped,tool.hue())

var next_landing = 0

func ore_landing(point,normal,speed,kg):
	var frame = Engine.get_physics_frames()
	if frame<next_landing or camera.global_position.distance_squared_to(point)>144.0: return
	next_landing = frame+ceili(0.065*Engine.physics_ticks_per_second)
	var soft = Rules.required(terrain,Vector3i((point-normal*0.1).round()))==Rules.SOFT
	var strength = clampf(speed*sqrt(kg)/7.0,0.1,1.0)
	sound.ore_impact(point,soft,strength,kg)
	if strength>0.44 and not tool.reduced and graphics.quality>0 and normal.y>0.25:
		mining.plume(point+normal*0.04,normal,terrain.strata(point.y,normal.y),soft,true)

func pickup_range():
	var reach = 1.65+progress.levels[5]*0.35+engraving.power(engraving.MAGNET)
	if engraving.active(3): reach += 0.4
	if lodge.following: reach += 1.0
	if lodge.made.has(2): reach += 0.7
	if social.crafted[0]: reach += 0.35
	return reach

func nearest_item():
	return deposits.closest(player.position,pickup_range())

func discover(kind,standard="find"):
	var first = not discovered.has(kind)
	discovered[kind] = true
	var tier = Catalog.TIERS[kind]
	if first and tier>0:
		hud.discovery.present(kind,tool.reduced)
		sound.play(standard if standard in ["ring","rare","hero","legend"] else ["","rare","hero","legend"][tier])
	else: sound.play(standard)

func pickup():
	pickup_hint()
	if pickup_target!=null and not pickup_in_reach:
		message(Loc.t("조금 더 가까이 다가가세요"))
		return
	var key = pickup_target if pickup_target!=null else nearest_item()
	if key==null:
		message(Loc.t("가까이에 주울 물건이 없어요"))
		return
	collect_item(key)

func collect_item(key):
	if bag.size()>=capacity:
		message(Loc.t("가방이 가득 찼어요   ·   Tab 가방   /   V 탐험 준비"))
		return
	var q = deposits.loose[key].grade
	var tag = deposits.loose[key].appraisal(deposits.world_seed)
	var kind = deposits.take(key)
	quality.add(kind,q,quality.bag,tag)
	quality.register(deposits.world_seed,kind,q,tag)
	if key is Vector3i:
		career.collect(kind,key)
		trail.record(kind,q)
		quality.log_find(kind,q,-key.y)
	elif not discovered.has(kind):
		quality.log_find(kind,q,clampi(roundi(0.5-player.position.y),0,500))
	engraving.collect(key)
	bag.append(kind)
	if q>0 or discovered.has(kind) or Catalog.TIERS[kind]==0 or hud.discovery.outranks(kind):
		hud.feed.push(kind,not discovered.has(kind),q,tag)
	discover(kind,["find","ring","rare","hero","legend"][q])
	if q>=2 and not tool.reduced: trail.burst(player.position+Vector3.UP*0.95-camera.global_basis.z*1.4)
	pickup_target = null
	if bag.size()==capacity and workshop.automatic: workshop.send()
	if bag.size()==capacity and timer<=0:
		message(Loc.t("가방이 가득 찼어요   ·   Tab 가방   /   V 탐험 준비"))

func pickup_hint():
	var reach = pickup_range()
	pickup_target = deposits.aimed(camera,player.position,reach)
	pickup_in_reach = pickup_target!=null and deposits.reachable(pickup_target,player.position,reach)

func dig_interval(depth,tool_id=equipped,rank=forge.ranks[tool_id]):
	var interval = progress.delay(depth,tool_id)*workshop.delay_factor(tool_id,rank)*(0.9 if lodge.expanded.has(1) else 1.0)
	# Taper stacked bonuses while preserving a gain from each upgrade.
	var knee = DELAYS[tool_id]*0.55
	return interval if interval>=knee else knee*0.6+interval*0.4

func dig_radius(tool_id=equipped,rank=forge.ranks[tool_id]):
	return RADII[tool_id]+progress.RADIUS_GAIN*progress.levels[2]+workshop.radius_bonus(tool_id,rank)

func cut_interval(cell,required):
	var depth = -cell.y
	var bed = terrain.bed(cell.y)
	var resistance = [1.0,0.72,0.88][bed]
	if required==Rules.SOFT:
		resistance = Rules.ground_drag(self,cell)
		if equipped!=0: resistance *= DELAYS[0]/DELAYS[equipped]*1.55
	if risk.active==2 and not risk.gear.has(2): resistance *= 1.6
	return dig_interval(depth)*resistance*(2 if stamina<=0 else 1)


var work_load = 0.0

func strike_feedback(hit,normal,required,ore,removed,burst,partial,cell):
	var bed = terrain.bed(roundi(hit.y))
	cooldown = cut_interval(cell,required)
	engraving.spend_stamina()
	forge.service.strike(self,required)
	if not partial: engraving.after_dig(removed,ore,burst)
	stroke_time = cooldown
	var boring = equipped>=2 and tool.drilling
	swing = 0.0 if boring else 1.0
	guide.strike(ore,cooldown)
	if boring and ore<0: guide.impact = 0.0
	if not partial: master_strike(hit,normal)
	var layer = mining.surface(hit.y) if bed==terrain.ROCK else (0 if bed==terrain.SAND else 3)
	if required==Rules.SOFT: layer = 3 if bed==terrain.GRAVEL else 0
	if required>=Rules.HARD: layer = 5 if required==Rules.HARD else 2
	if required>Rules.SOFT: layer = mining.material_layer(terrain.ores.get(cell,-1),layer)
	tool.resistance = mining.hardness(layer,ore>=0)+0.12*maxi(0,required-1)
	var response = mining.mineral_load(terrain.ores.get(cell,-1)) if required>Rules.SOFT else 1.0
	tool.resistance *= response
	if required==Rules.SOFT: tool.resistance *= Rules.ground_drag(self,cell)
	sound.impact(equipped,hit.y,ore>=0,layer,guide.hit_tier,partial,boring,response)
	var debris = terrain.strata(hit.y,normal.y)
	if required==Rules.SOFT: debris = Color("905b36").darkened(0.32*Rules.moisture(self,cell))
	work_load = minf(1.0,work_load+[0.19,0.23,0.17,0.16][equipped]*tool.resistance)
	tool.embedded = partial and equipped==1
	if deposits.veins.members.has(cell) and terrain.ores.has(cell):
		debris = debris.lerp(Color(Catalog.COLORS[terrain.ores[cell]]),0.48)
	var water = Rules.moisture(self,cell)
	if required!=Rules.SOFT:
		water = water*0.57 if terrain.mat.get_shader_parameter("groundwater") else 0.0
	water = maxf(water,atmosphere.seepage.mud_at(hit))
	tool.contact(debris,water,removed.size(),normal)
	atmosphere.disturb(hit,water,normal,debris)
	if not boring: strike.kick(tool,partial,ore>=0,layer,normal)
	mining.burst(hit,normal,layer,debris,equipped,ore,tool.reduced,partial,-camera.global_basis.z)

func dig(hit,normal=Vector3.UP,blast=false,focused=false,chiseled=null):
	if blast and (not blasting.armed or blasting.stock<=0): return
	if terrain.protected_cells.has(Vector3i(hit.round())) and sites.indoors():
		message(Loc.t("방 바닥은 튼튼해요   ·   입구로 나가 옆에서 더 내려가세요"))
		return
	var cell = strike.target_cell(terrain,hit+normal*0.35,normal) if focused else Vector3i(hit.round())
	if focused and (not terrain.solid(cell) or terrain.protected_cells.has(cell) or absi(cell.x)>6 or absi(cell.z)>6 or cell.y< -terrain.LIMIT):
		message(Loc.t("채굴 구역 끝입니다"))
		return
	var power = Rules.STONE if blast else Rules.equipped(self)
	var required = Rules.required(terrain,cell)
	if cell.y>=-terrain.LIMIT and terrain.solid(cell) and required>power:
		if blast: blasting.status = Rules.advice(self,required)
		else: strike.prompt = Rules.hint(self,cell)
		return
	if chiseled!=null and (not focused or blast or cell!=chiseled or not strike.precise.eligible(self,cell)): return
	if focused and required>Rules.SOFT and chiseled==null:
		if strike.chip(self,cell,required,hit,normal):
			strike_feedback(hit,normal,required,-1,[],false,true,cell)
			return
	var radius = blasting.RADIUS if blast else dig_radius()
	var burst = chiseled==null and not blast and engraving.proc(engraving.BURST)
	if burst: radius += 0.8
	var fallen = []
	var center = Vector3(cell) if focused and Vector3i(hit.round())!=cell else hit
	var shape = Rules.cut_frame(equipped,normal,camera.global_basis.x,-camera.global_basis.z) if focused and not blast else null
	if shape!=null: center = Rules.cut_center(center,equipped,normal,-camera.global_basis.z)
	# Count only faces already opened before this blow. A wide tool cannot
	# earn a precision bonus by removing neighbouring rock in the same pass.
	var faces = 0
	if focused and not blast and equipped==1 and deposits.veins.exposed(self,cell):
		faces = deposits.veins.faces(terrain,cell)
	if chiseled!=null:
		center = Vector3(cell)
		radius = 0.0
	var removed = terrain.excavate(center,radius,fallen,mini(power,required) if focused else power,focused,shape,cell)
	if removed.is_empty():
		message(Loc.t("500m 도달!  V 승강기 확인") if hit.y<=-terrain.LIMIT else Loc.t("채굴 구역 끝입니다"))
		return
	atmosphere.seepage.expose(removed)
	haul.collect_cut(removed,hit,focused and equipped==0 and not blast)
	risk.chain(removed,fallen,power)
	hollows.chain(removed,fallen,power)
	for mined in removed:
		if terrain.ores.get(mined,-1) in quality.MINERALS and not deposits.collected.has(mined):
			office.report.mined += 1
	var method = deposits.DroppedItem.CHIPPED if blast or equipped>=2 else deposits.DroppedItem.NORMAL
	var ore = deposits.reveal(removed,not tool.reduced and not blast,Vector3.ZERO if blast else normal,cell if faces>=2 or chiseled!=null else null,method)
	if (faces>=2 or chiseled!=null) and cell in removed and deposits.loose.has(cell):
		var piece = deposits.loose[cell]
		var result = Loc.t("정밀 채굴")+"  ·  "+quality.label(piece.grade)+" "+LOOT[piece.kind]
		if faces>=3:
			var extra = deposits.drop(piece.kind,piece.position+normal*0.26)
			extra.linear_velocity = normal*0.88+Vector3.UP*0.55
			result += "  ·  "+Loc.t("일반 원석 +1")
		message(result)
	workshop.observe(0,removed)
	blasting.collapse(fallen)
	if focused and not blast and graphics.quality>0:
		terrain.leave_track(hit+normal*0.35,normal,camera.global_basis.x,equipped,radius*1.45+0.95)
	if blast:
		cooldown = 0.85
		swing = 0
		blasting.detonate(hit,normal,removed)
	else:
		strike_feedback(hit,normal,required,ore,removed,burst,false,cell)
	if bag.size()>=capacity and not (timer>0 and (notice.text.begins_with(Loc.t("타임캡슐")) or notice.text.begins_with(Loc.t("탐험 사건")) or notice.text.begins_with(Loc.t("비밀 상자")))):
		message(Loc.t("가방이 가득 찼어요   ·   남은 광물은 다시 주울 수 있어요"))
	if not relic and layout.found_capsule(hit,removed):
		relic = true
		cash += 300
		message(Loc.t("타임캡슐 발견!   ‘%dm 아래 초록빛을 찾아.’   ·   300원 획득") % expedition.depth(0))

	lodge.dig_pose(hit)
	lodge.uncover(removed)
	if risk.active<0: trail.strike(removed)
	if focused or blast: trail.roof.inspect(self,removed)
	if blast: SaveData.write(self)

func home(show_report=false,record_point=true):
	work_load = 0.0
	tool.clean()
	building.cancel()
	travel.climbing = -1
	travel.docked = false
	risk.reset()
	var completed = trail.finish()
	blasting.cancel()
	workshop.banner_left = 0.0
	if record_point and player.position.y < -0.5:
		checkpoint = player.position
		if deepest == null or checkpoint.y < deepest.y: deepest = checkpoint
	player.position = Vector3(-8,0.56,-7.5)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0
	camera.rotation.x = -0.12
	stamina = maximum
	recall = 0
	message(Loc.t("무료 회복 완료   ·   E로 매입소에서 판매하세요"))
	SaveData.write(self)
	if show_report and completed: menu.show_page(menu.REPORT)

func _physics_process(dt):
	if inspection.visible: return
	if menu.visible or closing or travel.trip!=null:
		strike.cancel(self)
		return
	strike.settle(camera,dt,tool.reduced)
	swing = max(0,swing-dt/stroke_time)
	step_player(dt)
	update_effort(dt)
	tool.follow_aim(dt,player.rotation.y,camera.rotation.x)
	tool.animate(dt,swing,Vector2(player.velocity.x,player.velocity.z).length())
	lower_body.update_pose(self,dt)
	sound.breathe(tool.breath_phase,tool.fatigue)

func update_effort(dt):
	var exertion = 1.0-smoothstep(0.0,0.4,stamina/float(maximum))
	var pushing = rail.pushing and not rail.blocked and player.velocity.slide(Vector3.UP).length_squared()>0.1
	var moving_load = haul.load_ratio() if pushing else 0.0
	var working = swing>0 or strike.duration>0 or pushing
	var recovery = 0.065 if working else 0.21
	if building.services.ventilated: recovery *= 2
	work_load = clampf(work_load+dt*(moving_load*0.24-recovery),0,1)
	var effort = maxf(exertion,work_load*0.88)
	tool.fatigue = lerpf(tool.fatigue,effort,1.0-exp(-dt*(2.9 if effort>tool.fatigue else 1.18)))

func step_player(dt):
	hud.interaction = ""
	engraving.remaining = maxf(0,engraving.remaining-dt)
	hud.slots.update_state(self,dt)
	hud.feed.tick(dt)
	hud.discovery.tick(dt)
	autosave += dt
	if autosave >= 10:
		autosave = 0
		SaveData.write(self)
	career.step(self,dt)
	lodge.step(dt)
	workshop.observe(dt)
	town.tick(dt)
	var indoors = sites.indoors()
	tool.position.y = -0.095 if indoors else 0.0
	timer -= dt
	if timer <= 0: notice.text = ""
	cooldown = max(0,cooldown-dt)
	wave_delay = maxf(0,wave_delay-dt)
	if day_time+dt/DAY_SECONDS>=1.0:
		social.next_day()
		village.weather.cycle = (village.weather.cycle+1)%4
	day_time = fposmod(day_time+dt/DAY_SECONDS,1.0)
	social.update_party()
	village.weather.tick(dt)
	lighting_timer -= dt
	if lighting_timer<=0 or abs(village.daylight-smoothstep(-0.17,0.32,sin(TAU*(day_time-0.25))))>0.1:
		village.update(day_time)
		lighting_timer = 0.1
	building.services.tick(dt)
	atmosphere.update(dt)
	building.water_tick(dt)
	building.lighting(dt)
	sound.ambience(dt,0.5-player.position.y,village.daylight,village.weather.rain if village.weather.outdoors() else 0.0)
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		strike.cancel(self)
		pickup_target = null
		hud.queue_redraw()
		hint.text = Loc.t("클릭하여 계속하기")
		return
	if rail.driver.line:
		hint.text = ""
		atlas.survey()
		hud.queue_redraw()
		return
	var dir = Vector3(int(keys.down(KEY_D))-int(keys.down(KEY_A)),0,int(keys.down(KEY_S))-int(keys.down(KEY_W)))
	var vel = player.basis*dir.normalized()*5*(1+progress.levels[4]*0.08)
	var pack_load = clampf(haul.ore_weight()/24.0,0,1)
	tool.burden = minf(1.0,pack_load*0.6+(0.0 if rail.parked else haul.load_ratio()))
	vel *= 1.0-0.12*pack_load
	if player.is_on_floor() and player.position.y< -8:
		vel *= 1.0-maxf(0.14*atmosphere.seepage.mud_at(player.position),building.water_depth*0.7)
	if rail.pushing:
		var burden = haul.load_ratio()
		vel *= 0.71-0.18*burden
		var previous = Vector3(player.velocity.x,0,player.velocity.z)
		# A loaded cart resists sideways changes. Braking stays responsive.
		var braking = vel.is_zero_approx() or previous.dot(vel)<0.0
		var acceleration = 17.0-3.0*burden if braking else 14.0-7.0*burden
		vel = previous.move_toward(vel,dt*acceleration)
		rail.blocked = vel!=Vector3.ZERO and rail.footing(player.position+vel*dt,player.rotation.y)==null
		if rail.blocked or rail.tipping: vel = Vector3.ZERO
	elif not rail.parked: vel *= 1.0-0.15*haul.load_ratio()
	player.velocity.x = vel.x
	player.velocity.z = vel.z
	if not rail.pushing and player.is_on_floor() and keys.down(KEY_SPACE): player.velocity.y = 6.5
	player.velocity.y -= 18*dt
	travel.move(dir,keys.down(KEY_SPACE))
	if not rail.pushing: travel.step_up(dt,keys.down(KEY_SPACE))
	var falling = player.velocity.y
	player.move_and_slide()
	rail.advance(dt)
	sound.walk(player,falling)
	if lodge.inside:
		strike.cancel(self)
		hint.text = ""
		pickup_hint()
		hud.queue_redraw()
		return
	player.position.x = clamp(player.position.x,-14,14)
	player.position.z = clamp(player.position.z,-14,14)
	if player.position.y < -terrain.LIMIT-6:
		travel.rescue()
		return
	atlas.survey()
	hollows.tick(dt)
	expedition.enter(expedition.room())
	progress.cross(0.5-player.position.y)
	if career.land(self): return
	trail.tick(dt)
	if travel.trip!=null: return
	if risk.tick(dt,falling): return
	if travel.charge(dt,keys.down(KEY_R),dir!=Vector3.ZERO or keys.down(KEY_SPACE) or keys.down(keys.DIG) or strike.precise.cell!=null): return
	if not keys.down(keys.DIG) and not (equipped==1 and keys.down(KEY_SHIFT)):
		release_to_dig = false
		block_mouse = false
	if rail.pushing or rail.start!=null or building.selecting>=0 or blasting.armed or recall>0 or release_to_dig or block_mouse:
		strike.cancel(self)
		if building.selecting>=0: building.update_preview()
		elif blasting.armed: blasting.tick()
	else:
		var pressed = keys.down(keys.DIG)
		strike.advance(self,dt,pressed,equipped==1 and keys.down(KEY_SHIFT))
		if not pressed and strike.duration<=0 and cooldown<=0 and risk.active<0:
			stamina = min(maximum,stamina+dt*1.5)
	if risk.active<0 and building.nearby(5,3.0): stamina = minf(maximum,stamina+dt*7)
	building.focus()
	haul.focus()
	var i = nearby()
	hud.queue_redraw()
	hint.text = ""
	var room = expedition.room()
	var resident = guide.nearby()
	var site = sites.nearby()
	# Use the same priority as E so the prompt always describes the selected action.
	if player.position.distance_to(lodge.DOOR)<2.4:
		hud.interaction = Loc.t("내 집  ·  박물관과 제작대")
	elif building.selecting>=0:
		hint.text = building.NAMES[building.selecting]+(Loc.t("   ·   좌클릭 설치") if building.ready_to_place else Loc.t("   ·   설치 불가"))+Loc.t("   /   우클릭 취소")
		if building.selecting>=8 and building.ready_to_place:
			hint.text += "   ·   "+building.services.placement_hint(building.selecting,building.preview.position)
	elif building.target!=null:
		hud.interaction = building.prompt()
	elif risk.active>=0:
		hud.interaction = risk.prompt()
		if hud.interaction.is_empty(): hint.text = risk.hint()
	elif hollows.nearby()>=0:
		hud.interaction = Loc.t("보물상자 열기")
	elif trail.nearby()>=0:
		hud.interaction = Loc.t("숨겨진 보물 상자 열기")
	elif site>=0:
		hud.interaction = sites.prompt(site)
	elif resident>=0:
		hud.interaction = guide.NAMES[resident]+Loc.t("와 대화하기")
	elif expedition.nearby()>=0:
		hud.interaction = expedition.deep.prompt(room) if room in [5,6] else Loc.t("보물상자 열기")
	elif expedition.at_clock():
		hud.interaction = Loc.t("멈춘 시계 조사하기")
	elif office.nearby():
		hud.interaction = Loc.t("광산 사무실")
	elif town.nearby():
		hud.interaction = Loc.t("마을 관리   ·   생산과 정산")
	elif workshop.at_crane():
		hud.interaction = Loc.t("광물 운송소   ·   창고 관리")
	elif i>=0:
		hud.interaction = menu.PEOPLE[i]+Loc.t("와 대화하기   ·   ")+SHOPS[i]
	elif room>=0:
		hint.text = expedition.NAMES[room] + (Loc.t("   ·   상자 개봉 완료   /   J 도감") if expedition.opened.has(room) else Loc.t("   ·   금빛 상자를 찾으세요"))
	else:
		hint.text = travel.hint()
		if hint.text.is_empty() and guide.enabled and not relic: hint.text = layout.capsule_hint(player)
		if hint.text.is_empty(): hint.text = risk.hint()
		if hint.text.is_empty(): hint.text = sites.hint()
		if hint.text.is_empty(): hint.text = trail.hint()
		if hint.text.is_empty(): hint.text = hollows.hint()
	pickup_hint()
	if building.selecting<0 and travel.climbing>=0 and hud.interaction.is_empty(): hint.text = travel.hint()
	if release_to_dig or recall>0:
		hud.interaction = ""
		hint.text = Loc.t("귀환석 사용 중   %d%%   ·   움직이면 취소") % (recall*100/travel.duration()) if recall>0 else Loc.t("동굴 발견   ·   채굴을 계속하려면 채굴 키를 놓고 다시 누르세요")
	hint.text = keys.text(hint.text)
