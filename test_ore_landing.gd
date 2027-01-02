extends SceneTree

var hits = []
func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var d = g.deposits
	g.box(g,Vector3(0,19.5,0),Vector3(60,1,8),"444444",true)
	d.ore_landed.connect(func(point,normal,speed,kg): hits.append([point,normal,speed,kg]))
	var bodies = []
	for kind in d.Assay.FEED:
		var pos = Vector3(2*bodies.size()-21,22,0)
		var b = d.drop(kind,pos,1)
		b.angular_velocity = Vector3(2.1,0.2,-1)
		bodies.append(b)
	var other = d.drop(2,Vector3(0,22,2),1)
	var quartz = bodies[1]
	assert(quartz.kind==2 and quartz.get_child(0).shape==other.get_child(0).shape)
	g.pickup_target = quartz.pickup_key
	assert(quartz.model.get_instance_shader_parameter("target_light")==1.0)
	g.pickup_target = other.pickup_key
	assert(quartz.model.get_instance_shader_parameter("target_light")==0.0)
	g.pickup_target = null
	# The seeded mass changes how long a faceted specimen rocks before
	# settling. Require sustained rest within a bounded five-second window.
	var stable = 0
	for tick in 310:
		await physics_frame
		if tick<189: continue
		var resting = true
		for b in bodies:
			if b.linear_velocity.length()>=0.15:
				resting = false
				break
		stable = stable+1 if resting else 0
		if stable>=12: break
	assert(stable>=12)
	print("Landings ",hits.size())
	assert(hits.size()>=bodies.size() and hits.size()<3*bodies.size())
	assert(absf(hits[0][0].y-20)<0.04 and hits[0][1].y>0.95 and hits[0][2]>5.0)
	for b in bodies:
		var bottom = INF
		for v in b.transform*b.get_child(0).shape.points:
			bottom = minf(bottom,v.y)
		assert(absf(bottom-20)<0.05 and b.linear_velocity.length()<0.15)
	var count = hits.size()
	for i in 60: await physics_frame
	assert(hits.size()==count)
	g.quality.rates[2] = 135
	for b in [quartz,other]: g.collect_item(b.pickup_key)
	var entry = g.hud.feed.entries.front()
	assert(entry.count==2 and entry.note.text.contains("%d g"%(2*d.grams(2,1))))
	assert(entry.note.text.ends_with(g.hud.money(g.quality.market(2,2*g.quality.value(2,1)))))
	# After a long drill run the first specimen keeps its aiming surface
	# and inventory data even when its moving collider is simplified.
	var first = bodies[0]
	var faces = d.aim_shapes.duplicate()
	var latest
	for i in d.HULL_BUDGET:
		latest = d.drop(2,Vector3(i,25,0),1)
	assert(d.detailed.size()==d.HULL_BUDGET)
	assert(first.get_child(0).shape is SphereShape3D)
	assert(latest.get_child(0).shape is ConvexPolygonShape3D)
	assert(d.aim_shapes==faces and first.grade==1 and first.mass>0)
	d.take(latest.pickup_key)
	assert(d.detailed.size()==d.HULL_BUDGET-1)
	g.free()
	print("ORE LANDING PASS")
	quit()
