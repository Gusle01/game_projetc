extends Control

# Presentation only. The refinery has already accepted and saved the lot.
const Loc = preload("res://locales.gd")
const LENGTH = [3.45,3.9,4.65]
var g
var art
var camera = Camera3D.new()
var light = OmniLight3D.new()
var pieces = []
var spray = []
var raw_purity = 0.0
var removed = 0
var lost = 0
var next_impact = 0
var motor = AudioStreamPlayer.new()
var elapsed = 0.0
var stage = -1
var precise = false
var alloy
var message = Label.new()
var result = Label.new()
var skip = Button.new()

func setup(game):
	g = game
	art = g.refinery.art
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	hide()
	size = Vector2(1280,720)
	camera.near = 0.025
	camera.fov = 44
	g.lodge.room.add_child(camera)
	camera.add_child(light)
	light.position = Vector3(-0.55,0.44,-0.12)
	light.omni_range = 4.5
	light.light_color = Color("fff0da")
	light.light_energy = 0.58
	light.hide()
	add_child(motor)
	for label in [message,result]:
		label.add_theme_font_size_override("font_size",24 if label==message else 19)
		label.modulate = Color("ffdc94" if label==message else "d4eee7")
		add_child(label)
	message.position = Vector2(45,625)
	result.position = Vector2(45,661)
	skip.position = Vector2(996,636)
	skip.custom_minimum_size = Vector2(243,48)
	skip.add_theme_font_size_override("font_size",18)
	skip.add_theme_stylebox_override("normal",g.menu.style("255363"))
	skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skip.pressed.connect(finish)
	add_child(skip)

func play(lot,fine):
	if g.tool.reduced or not g.lodge.inside or stage>=0: return
	var output = g.refinery.batch
	lost = lot.metal-output.metal
	removed = lot.mass-output.mass-lost
	stage = lot.stage
	precise = fine
	elapsed = 0.0
	alloy = Color(g.Catalog.COLORS[lot.kind])
	art.tray.hide()
	art.bar.hide()
	art.readout.text = "%d g" % lot.mass
	var unit = art.units[stage+1]
	var operation = [Loc.t("파쇄"),Loc.t("정밀 세척") if fine else Loc.t("일반 세척"),Loc.t("제련")][stage]
	message.text = "%s    /    %s   ×%d" % [operation,g.LOOT[lot.kind],lot.count]
	result.text = Loc.t("중량   %d g  →  %d g") % [lot.mass,output.mass]+"       "+Loc.t("순도   %.1f%%  →  %.1f%%") % [100.0*lot.metal/lot.mass,100.0*output.metal/output.mass]
	skip.text = Loc.t("건너뛰기")+"   [Esc]"
	var ore = g.deposits.loot_model(lot.kind)
	var mat = ore.material_override.duplicate()
	raw_purity = float(lot.metal)/lot.mass
	mat.set_shader_parameter("purity",raw_purity)
	mat.set_shader_parameter("cleaned",[0.0,0.18,0.98][stage])
	for i in [16,16,8][stage]:
		var chip = MeshInstance3D.new()
		chip.mesh = ore.mesh
		chip.material_override = mat.duplicate() if stage==0 and i<3 else mat
		unit.add_child(chip)
		pieces.append(chip)
	ore.free()
	var grain = SphereMesh.new()
	grain.radial_segments = 6
	grain.rings = 2
	var finish_mat = StandardMaterial3D.new()
	finish_mat.albedo_color = [alloy,Color("a6dfec"),Color("ff9e30")][stage]
	finish_mat.roughness = 0.26
	finish_mat.emission_enabled = stage==2
	finish_mat.emission = Color("ff7619")*2.7
	grain.material = finish_mat
	for j in 24:
		var bead = MeshInstance3D.new()
		bead.mesh = grain
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		unit.add_child(bead)
		spray.append(bead)
	next_impact = 0
	if not g.sound.muted and g.sound.effects>0 and DisplayServer.get_name()!="headless":
		motor.stream = g.sound.clips[["mill","rain","rain"][stage]]
		motor.pitch_scale = [1.0,1.32,0.38][stage]
		motor.volume_db = [-15.0,-17.0,-14.0][stage]+linear_to_db(g.sound.effects/100.0)
		motor.play()
	g.menu.center.hide()
	g.menu.shade.hide()
	g.menu.tip.clear()
	camera.make_current()
	light.show()
	show()
	set_process(true)
	pose(0.0)

func _process(dt):
	if not g.lodge.inside or g.tool.reduced or not g.menu.visible or g.menu.shop!=g.menu.WORKSHOP:
		finish()
		return
	elapsed += dt
	if elapsed>=LENGTH[stage]:
		finish()
		return
	if stage==0 and next_impact<3 and elapsed>=1.29+0.35*next_impact:
		g.sound.play("rock")
		next_impact += 1
	if stage==2 and next_impact==0 and elapsed>=3.77:
		g.sound.play("steel")
		next_impact = 1
	pose(elapsed)

func pose(t):
	var unit = art.units[stage+1]
	var travel = smoothstep(0.0,LENGTH[stage],t)
	var focus = Vector3(0,1.47,0.35)
	var eye = Vector3(0.33,1.86,1.95)
	match stage:
		0:
			var pan = smoothstep(0.3,2.3,t)
			focus = Vector3(0.61*(1-pan),1.86-0.50*pan,0.28)
			eye = focus+Vector3(0.37-0.6*travel,0.48,1.81-0.10*pan)
			crush(t)
		1:
			eye.x -= travel*0.69
			wash(t)
		2:
			var pan = smoothstep(1.0,3.8,t)
			focus = Vector3(0,1.40-pan*0.20,0.39)
			eye = focus+Vector3(0.38-travel*0.59,0.39+0.32*pan,1.50-pan*0.30)
			smelt(t)
	splash(t)
	camera.global_position = unit.to_global(eye)
	camera.look_at(unit.to_global(focus))
	queue_redraw()

func crush(t):
	var distance = minf(t,1.97)*0.88
	for j in art.treads.size():
		art.treads[j].position.x = 0.25+fposmod(j*0.08-distance,1.28)
	for j in 2:
		art.gears[j].rotation.z = (1 if j else -1)*t*4.6+j*PI/12
	for i in pieces.size():
		var piece = pieces[i]
		var age = t-(i%3)*0.35
		if i<3:
			var drop = maxf(0.0,age-0.96)
			var bite = smoothstep(0.26,0.36,drop)
			piece.visible = bite<1
			piece.position = Vector3(maxf(0,1.09-age*0.88),2.204-5.2*drop*drop,0.25+0.105*bite)
			piece.scale = Vector3.ONE*maxf(0.001,0.43*(1-bite))
			piece.material_override.set_shader_parameter("crack",bite)
			piece.rotation = Vector3(i*0.84,0.54+i,drop*5.0)
		else:
			var fall = age-1.29-0.019*(i%5)
			piece.visible = fall>=0
			var u = clampf(fall/0.27,0,1)
			var hop = 0.042*sin(PI*clampf((fall-0.27)/0.16,0,1))
			piece.position = Vector3(0.184*sin(i*2.4)*u,1.43-0.327*u*u+hop,0.425+0.035*sin(i))
			piece.rotation = Vector3(u*i,2.3*i,u*4.6)
			piece.scale = Vector3.ONE*(0.10+0.024*(i%4))

func wash(t):
	var fill = smoothstep(0.0,0.47,t)
	var clean = smoothstep(0.56,3.29,t)
	var spin = (4.6 if precise else 3.6)*minf(t,3.5)
	art.rim.rotation.z = spin
	art.bath.set_shader_parameter("clock",t)
	art.bath.set_shader_parameter("silt",fill*(1-clean))
	for j in 2:
		var stream = art.streams[j]
		var strength = smoothstep(0.0,0.18,t-j*0.4)*(1.0-smoothstep(2.85,3.45,t-j*0.31))
		stream.visible = strength>0.01
		stream.scale.x = strength*(1.0+0.12*sin(28*t))
		stream.scale.z = stream.scale.x
		stream.material_override.set_shader_parameter("clock",t)
		stream.material_override.set_shader_parameter("silt",0.0 if j==0 else 1-clean*0.77)
	var mat = pieces[0].material_override
	mat.set_shader_parameter("cleaned",0.18+0.80*clean)
	mat.set_shader_parameter("water",fill)
	mat.set_shader_parameter("purity",lerpf(raw_purity,float(g.refinery.batch.metal)/g.refinery.batch.mass,clean))
	for i in pieces.size():
		var angle = i*2.4+spin*(0.72+0.046*(i%5))
		var d = (0.15+0.025*(i%5))*Vector2(cos(angle),sin(angle))
		var settle = smoothstep(2.94,3.71,t)
		d.y = lerpf(d.y-0.045,-0.24+0.028*(i%4)+d.x*d.x*1.9,settle)
		pieces[i].position = Vector3(d.x,1.52+d.y,0.46)
		pieces[i].rotation = Vector3(angle,i*0.53,angle)
		pieces[i].scale = Vector3.ONE*(0.107+0.016*(i%5))

func smelt(t):
	var melt = smoothstep(0.0,1.72,t)
	var fill = smoothstep(1.68,3.15,t)
	var cool = smoothstep(3.12,4.33,t)
	art.fire.show()
	art.fire.light_energy = 0.29+(0.89+0.15*sin(32*t)+0.09*sin(21*t))*melt*(1-cool)
	art.heat.set_shader_parameter("clock",t)
	art.heat.set_shader_parameter("heat",0.28+0.71*melt-0.68*cool)
	art.pour.visible = t>1.55 and t<3.18
	var length = smoothstep(1.55,1.72,t)*(1.0-smoothstep(3.0,3.18,t))
	art.pour.scale = Vector3(0.9+0.09*sin(t*29),maxf(0.001,length),1.0)
	art.pour.position.y = 1.319-length*0.1425
	art.pour.material_override.set_shader_parameter("heat",1.0)
	art.pour.material_override.set_shader_parameter("clock",t)
	art.casting.visible = fill>0
	art.casting.scale = Vector3(1.06,maxf(0.001,fill)*0.54,0.73)
	art.casting.position.y = 1.019+0.05*fill
	art.casting.material_override.set_shader_parameter("alloy",alloy)
	art.casting.material_override.set_shader_parameter("heat",1-cool)
	art.casting.material_override.set_shader_parameter("clock",t)
	for i in pieces.size():
		var piece = pieces[i]
		piece.position = Vector3(0.18*sin(2.4*i),1.45+0.066*(i%3)-0.037*melt,0.434)
		piece.visible = melt<1
		piece.scale = Vector3.ONE*maxf(0.001,0.27*(1-melt))

# Short ballistic arcs from the rollers, drain lips or casting surface.
func splash(t):
	for i in spray.size():
		var bead = spray[i]
		var start = Vector3(0,1.44,0.48)
		var age = t-1.285-0.35*(i%3)-0.009*(i%8)
		var side = 1 if i%2 else -1
		var speed = Vector3(side*(0.44+0.28*sin(i*4.3)),0.73+0.26*cos(i),0.12)
		var size_mm = 0.018
		if stage==1:
			age = fposmod(t+i*0.137,0.31)
			start = Vector3(side*0.49,1.218,0.35)
			speed = Vector3(0.33*sin(i),0.61+0.37*cos(i),0.18)
			size_mm = 0.011 if t>0.18+(0.4 if side>0 else 0.0) and t<3.53 else 0.0
		elif stage==2:
			start = Vector3(0,art.casting.position.y+0.042,0.462)
			age = fposmod(t+i*0.237,0.45)
			size_mm = 0.009 if t>1.72 and t<3.14 else 0.0
			speed.y *= 1.42
		var p = start+speed*age+Vector3.DOWN*4.91*age*age
		bead.visible = size_mm>0 and age>=0 and p.y>start.y-(0.38 if stage==0 else 0.012)
		if bead.visible:
			bead.position = p
			bead.scale = Vector3(0.86,1.45,0.86)*size_mm

func _draw():
	if stage<0: return
	var t = smoothstep([1.28,0.56,1.72][stage],[2.32,3.29,3.77][stage],elapsed)
	var caption = Loc.t("제거한 불순물 %d g   ·   유효 성분 손실 %d g") % [roundi(removed*t),roundi(lost*t)]
	var font = ThemeDB.fallback_font
	var width = font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	draw_rect(Rect2(28,24,width+32,44),Color("081820ed"))
	draw_string(font,Vector2(44,53),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("94efd2"))
	draw_rect(Rect2(0,608,1280,112),Color("081820f5"))
	draw_rect(Rect2(0,606,1280,3),Color("36484a"))
	draw_rect(Rect2(0,606,1280*elapsed/LENGTH[stage],3),Color("eaba69"))

func finish():
	if stage<0: return
	set_process(false)
	hide()
	light.hide()
	g.camera.make_current()
	motor.stop()
	for bead in spray: bead.free()
	spray.clear()
	for piece in pieces: piece.free()
	pieces.clear()
	for stream in art.streams: stream.hide()
	art.pour.hide()
	art.casting.hide()
	art.bath.set_shader_parameter("silt",0.0)
	art.update(g)
	stage = -1
	g.menu.center.visible = g.menu.shop!=-3
	g.menu.shade.visible = g.menu.center.visible
