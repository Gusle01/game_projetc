extends Node

# GodotSteam is optional. Only the actual game scene can attach to the client.
var api
var app_id = 0
var pending = {}
var sending = {}
var delay = 0.0
var timeout = 0.0
var initialized = false

func start(career):
	var id = int(ProjectSettings.get_setting("deepyard/steam_app_id",0))
	if id<=0 or not Engine.has_singleton("Steam"): return
	attach(Engine.get_singleton("Steam"),id,career)

func attach(client,id,career):
	for method in ["steamInitEx","run_callbacks","getAppID","loggedOn","setAchievement","storeStats"]:
		if not client.has_method(method): return
	if not client.has_signal("user_stats_stored"): return
	api = client
	app_id = id
	api.user_stats_stored.connect(stored)
	career.achievement_unlocked.connect(enqueue)
	for key in career.unlocked: enqueue(key)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)

func enqueue(id):
	if id in preload("res://career.gd").IDS and not sending.has(id): pending[id] = true

func retry():
	pending.merge(sending)
	sending.clear()
	delay = 30.0

func stored(id,result):
	if id!=app_id or sending.is_empty(): return
	if result==1: sending.clear()
	else: retry()

func _process(dt):
	if not api:
		set_process(false)
		return
	delay = maxf(0,delay-dt)
	if not initialized:
		if delay>0: return
		var status = api.steamInitEx(app_id)
		if status.get("status",-1)!=0:
			delay = 30.0
			return
		initialized = true
	api.run_callbacks()
	if not sending.is_empty():
		timeout -= dt
		if timeout<=0: retry()
		return
	if pending.is_empty() or delay>0: return
	delay = 5.0
	if api.getAppID()!=app_id or not api.loggedOn(): return
	for key in pending.keys():
		if api.setAchievement(key):
			sending[key] = true
			pending.erase(key)
	if not sending.is_empty():
		timeout = 30.0
		if not api.storeStats(): retry()
