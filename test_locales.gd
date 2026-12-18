extends SceneTree

const Loc = preload("res://locales.gd")

func _initialize():
	run.call_deferred()

func formats(pattern,value):
	var matches = []
	for hit in pattern.search_all(value): matches.append(hit.get_string())
	return matches

func run():
	var placeholders = RegEx.new()
	placeholders.compile("%([0-9.]*[dfs]|%)")
	for key in Loc.TEXT:
		var expected = formats(placeholders,key)
		assert(Loc.TEXT[key].size()==2)
		for value in Loc.TEXT[key]:
			assert(not value.is_empty() and formats(placeholders,value)==expected,key)
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	var m = g.menu
	g.started = false
	g.bag = [0,0,1]
	g.keys.custom = {KEY_F:KEY_O,g.keys.DIG:KEY_F8,KEY_I:KEY_F9,KEY_A:KEY_F7}
	g.guide.completed[0] = "발굴 수당 400원"
	g.progress.events[0] = "숨은 감정소 · 봉인된 유물 1개 · 보관칸 +1"
	m.show_page(-3)
	m.title_languages.get_node("en").pressed.emit()
	assert(Loc.language=="en" and m.start.text.contains("Start"))
	assert(g.LOOT[0]=="Copper" and g.guide.reward_text(0)=="Dig pay ₩400")
	assert(g.progress.event_text(0).ends_with("Slot +1"))
	assert(g.keys.text("LMB dig · F pick up")=="F8 dig · O pick up")
	assert(g.keys.text("A sign I saw · [I]")=="A sign I saw · [F9]")
	assert(g.atlas.rooms.cave0[1]=="Jade cave")
	g.hud.feed.push(48,true)
	m.show_page(-4)
	m.settings.sliders.music[0].value = 35
	m.settings.get_child(0).get_node("ja").pressed.emit()
	assert(m.title.text=="設定" and m.settings.sliders.music[0].value==35)
	assert(g.keys.text("左クリック 採掘 · F 拾う")=="F8 採掘 · O 拾う")
	assert(g.LOOT[0]=="銅" and g.atlas.rooms.cave0[1]=="翡翠の洞窟")
	assert(g.guide.nameplates[0].text=="鉱夫モル")
	assert(g.hud.feed.entries[0].note.text.contains("初発見"))
	assert(m.columns.item.text.contains("品名"))
	assert(not g.started and paused and g.bag==[0,0,1])
	var path = "user://language_%d.cfg" % Time.get_ticks_usec()
	g.save_path = g.Preferences.DEFAULT_SAVE
	assert(g.Preferences.save_local(g,path))
	assert(g.Preferences.language(g,path)=="ja")
	DirAccess.remove_absolute(path)
	g.save_path = ""
	m.show_page(m.HELP)
	assert(m.info.text.contains("O"))
	m.dismiss()
	assert(m.shop==-4)
	m.change_language("ko")
	assert(g.LOOT[0]=="구리" and g.guide.reward_text(0)=="발굴 수당 400원")
	assert(g.keys.text("좌클릭 채굴 · F 줍기")=="F8 채굴 · O 줍기")
	g.free()
	print("LANGUAGES PASS")
	quit()
