extends SceneTree

class Client:
	signal user_stats_stored(id,result)
	var online = false
	var id = 789
	var batch = []
	var stores = 0
	var allowed = false
	func steamInitEx(_id): return {"status":0}
	func run_callbacks(): pass
	func getAppID(): return id
	func loggedOn(): return online
	func setAchievement(key):
		batch.append(key)
		return true
	func storeStats():
		stores += 1
		return allowed

func _initialize():
	var s = preload("res://steam_achievements.gd").new()
	var c = preload("res://career.gd").new()
	c.unlocked["FIRST_TRADE"] = true
	var client = Client.new()
	s.attach(client,789,c)
	s._process(1)
	client.online = true
	client.id = 1
	s._process(6)
	assert(client.batch.is_empty())
	client.id = 789
	c.achievement_unlocked.emit("SURVEY")
	s._process(6)
	assert(client.stores==1 and s.pending.size()==2)
	client.allowed = true
	s._process(31)
	assert(s.sending.size()==2 and client.stores==2)
	client.user_stats_stored.emit(1,1)
	assert(s.sending.size()==2)
	client.user_stats_stored.emit(789,2)
	assert(s.pending.size()==2)
	s._process(31)
	c.achievement_unlocked.emit("ARTISAN")
	client.user_stats_stored.emit(789,1)
	assert(s.pending.keys()==["ARTISAN"] and s.sending.is_empty())
	s._process(6)
	s._process(31)
	assert(s.pending.has("ARTISAN"))
	s._process(31)
	client.user_stats_stored.emit(789,1)
	assert(s.pending.is_empty() and s.sending.is_empty())
	s.free()
	print("STEAM MOCK PASS")
	quit()
