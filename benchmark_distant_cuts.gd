extends SceneTree

# Stress only the cost of rebuilding an unrelated surface section.
func _initialize(): run.call_deferred()

func run():
	var t = preload("res://terrain.gd").new()
	root.add_child(t)
	for i in 2000:
		var cell = Vector3i(i%13-6,-30-i/13,0)
		t.fractures[cell] = {"point":Vector3(cell),"normal":Vector3.BACK,"travel":Vector3.UP,"drilled":false,"fraction":0.5,"damage":1}
	t.rebuild()
	assert(t.fractures.size()==2000)
	var times = []
	for i in 140:
		var now = Time.get_ticks_usec()
		t.rebuild_section(0)
		if i>=10: times.append(Time.get_ticks_usec()-now)
	times.sort()
	print("2000 distant cuts, surface median/p95 us ",times[65]," / ",times[123])
	print("SECTION REBUILD PASS")
	t.free()
	quit()
