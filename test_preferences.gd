extends SceneTree

func _initialize():
	run.call_deferred()

func press(g,code):
	var key = InputEventKey.new()
	key.keycode = code
	key.pressed = true
	g._input(key)

func run():
	var scene = load("res://main.tscn")
	var path = "user://prefs_test_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var m = g.menu
	press(g,KEY_F1)
	assert(m.visible and m.shop==m.HELP)
	press(g,KEY_F1)
	assert(not m.visible)
	press(g,KEY_ESCAPE)
	assert(m.settings.visible)
	press(g,KEY_F1)
	assert(m.shop==m.HELP)
	press(g,KEY_ESCAPE)
	assert(m.shop==-4 and m.settings.visible)
	m.settings.sliders.music[0].value = 0
	m.settings.sliders.effects[0].value = 35
	m.settings.sliders.sensitivity[0].value = 1.35
	m.settings.sliders.fov[0].value = 88
	m.settings.switches.compact.button_pressed = true
	m.settings.switches.reduced.button_pressed = true
	m.settings.switches.vsync.button_pressed = false
	assert(g.sound.players[60].volume_db==-80)
	g.sound.impact(2,-35)
	assert(is_equal_approx(g.sound.players.drill.volume_db,-11+linear_to_db(0.35)))
	m.confirm()
	assert(g.hud.compact and is_equal_approx(g.sensitivity,1.35))
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.tool.reduced and g.hud.compact and g.camera.fov==88 and not g.vsync_enabled)
	assert(g.sound.music==0 and g.sound.effects==35 and not g.sound.muted)
	g.save_path = g.Preferences.DEFAULT_SAVE
	assert(g.Preferences.save_local(g,path+".cfg"))
	g.sound.set_mix(100,100)
	g.tool.reduced = false
	g.Preferences.load_local(g,path+".cfg")
	assert(g.tool.reduced and g.sound.music==0 and g.sound.effects==35)
	g.save_path = path
	g.message("타임캡슐 발견")
	g.deposits.drop(0,g.player.position+Vector3.UP*0.5)
	g.pickup()
	assert(g.notice.text=="타임캡슐 발견")
	var feed = g.hud.feed
	assert(feed.entries.size()==1)
	feed.push(0,false)
	assert(feed.entries.front().count==2)
	for k in [1,2,3]: feed.push(k,true)
	assert(feed.entries.size()==3 and feed.entries.back().kind==1)
	feed.tick(3)
	assert(feed.entries.is_empty())
	g.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path+".cfg")
	print("PREFERENCES PASS")
	quit()
