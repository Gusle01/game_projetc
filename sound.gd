extends Node

const RATE = 22050
var echo_level = 70
var cave_bus = ""
var reverb = AudioEffectReverb.new()
var reflections = AudioEffectDelay.new()
var stride = 0.0
var last_mix = -1.0
var last_room = false
var muted = false
var music = 100
var effects = 100
var base_db = {}
var players = {}
var clips = {}
var beat = 0
var region = 0
var clock = Timer.new()
# A shared pulse index keeps the phrase moving across layer changes.
const MUSIC = [
	[48,60,67,64,72,0,67,0,57,64,69,72,67,0,64,0,53,60,64,69,67,0,60,0,55,62,67,69,62,0,0,0],
	[57,0,64,0,60,0,0,0,53,60,0,64,0,0,62,0],
	[48,0,60,0,0,55,0,0,48,0,0,62,0,60,0,0],
	[53,60,0,69,0,67,64,0,57,0,64,72,69,0,0,0],
	[55,0,62,0,0,57,0,0,53,60,0,0,55,0,0,0],
	[60,0,67,0,72,0,0,64,0,69,0,0,67,0,0,0],
	[48,0,55,48,0,0,60,0,53,0,60,0,48,0,0,0],
	[53,0,60,64,0,0,72,0,57,0,64,0,69,0,67,0]
]
const TEMPO = [0.50,0.62,0.54,0.43,0.71,0.58,0.41,0.63]
const PITCH = [1.0,0.89,0.75,1.0,0.75,1.12,0.67,0.94]
const AMBIENT = ["bird","drop","metal","cricket","wind","ripple","ember","bells"]

# Short flange scrape with a second axle click. Playback follows wheel travel.
func wheel_noise():
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	var data = PackedByteArray()
	var rng = RandomNumberGenerator.new()
	rng.seed = 153
	data.resize(2*int(RATE*0.21))
	var noise = 0.0
	for i in int(RATE*0.21):
		var t = float(i)/RATE
		noise = lerpf(noise,rng.randf_range(-1,1),0.33)
		var click = exp(-70*t)+(0.6*exp(-90*(t-0.047)) if t>=0.047 else 0.0)
		var ring = sin(TAU*182*t)+0.3*sin(TAU*1450*t)
		var sample = (noise*1.4+ring*click)*(1.0-t/0.21)
		data.encode_s16(2*i,clampi(int(16500*sample),-32767,32767))
	wav.data = data
	return wav

# A loose clod disperses gradually. A rock chip makes two short clicks.
func debris_sound(stone):
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	var data = PackedByteArray()
	var rng = RandomNumberGenerator.new()
	rng.seed = 154 if stone else 155
	var frames = int(RATE*(0.14 if stone else 0.31))
	data.resize(2*frames)
	var noise = 0.0
	for i in frames:
		var t = float(i)/RATE
		noise = lerpf(noise,rng.randf_range(-1,1),0.72 if stone else 0.13)
		var value = noise*1.7*exp(-10*t)+0.44*sin(TAU*(105-140*t)*t)*exp(-28*t)
		if stone:
			var click = exp(-92*t)
			if t>0.052: click += 0.43*exp(-105*(t-0.052))
			value = (noise+0.38*sin(TAU*1860*t)+0.24*sin(TAU*3010*t))*click
		data.encode_s16(i*2,clampi(int(value*21000*(1.0-t*RATE/frames)),-32767,32767))
	wav.data = data
	return wav

func tone(hz, duration, rough=false):
	var sample = AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	var data = PackedByteArray()
	var frames = int(RATE*duration)
	data.resize(frames*2)
	for i in frames:
		var t = float(i)/RATE
		var phase = TAU*hz*t
		var wave = sin(phase)+0.24*sin(phase*2)
		if rough: wave = sin(phase*(1.0-2*t))+randf_range(-0.55,0.55)
		var env = min(1,t*300)*pow(1-t/duration,3)
		data.encode_s16(i*2,int(15500*wave*env))
	sample.data = data
	return sample

func chime(notes):
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	var data = PackedByteArray()
	var frames = int(RATE*(0.48+notes.size()*0.085))
	data.resize(frames*2)
	for i in frames:
		var mix = 0.0
		for j in notes.size():
			var t = float(i)/RATE-j*0.085
			if t<0: break
			var phase = TAU*notes[j]*t
			mix += (sin(phase)+0.18*sin(2.01*phase))*minf(t*180,1.0)*exp(-t*10)
		data.encode_s16(i*2,int(9500*mix))
	wav.data = data
	return wav

const Mining = preload("res://mining_fx.gd")

# A low strike with a second, staggered texture of grains or resonant overtones.
func sweep(index):
	players.swing.pitch_scale = 1.17 if index==1 else 0.91
	play("swing")

func air_cut():
	var clip = AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var data = PackedByteArray()
	var rng = RandomNumberGenerator.new()
	rng.seed = 931
	var frames = int(RATE*0.117)
	data.resize(frames*2)
	var air = 0.0
	for i in frames:
		var t = float(i)/frames
		air = lerpf(air,rng.randf_range(-1,1),0.08+0.36*t)
		data.encode_s16(i*2,int(22000*air*pow(sin(PI*t),2)*t))
	clip.data = data
	return clip

# The attack and the stone resonance are separate from the tool ringing.
# Each surface has two short, inharmonic modes and its own decay rate.
const STONE_MODES = {
	1: Vector3(426,1531,24),
	2: Vector3(1781,3217,13),
	5: Vector3(154,683,32),
	7: Vector3(563,1942,18)
}
var alternates = {}
var second_hit = {}

func contact(layer,variant=0):
	var sample = AudioStreamWAV.new()
	sample.mix_rate = RATE
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	var data = PackedByteArray()
	var rng = RandomNumberGenerator.new()
	rng.seed = 407+layer+variant*103
	var onsets = [0.043,0.087,0.164] if variant==0 else [0.026,0.113,0.185]
	var brittle = STONE_MODES.has(layer)
	var modes = STONE_MODES.get(layer,Vector3.ZERO)
	var frames = int(RATE*0.31)
	data.resize(frames*2)
	var hz = [88,312,832,174,136,71,485,532][layer]
	var filtered = 0.0
	for i in frames:
		var t = float(i)/RATE
		var phase = TAU*hz*t
		var noise = rng.randf_range(-1,1)
		filtered = lerpf(filtered,noise,0.18)
		var tail = 0.0
		match layer:
			0: tail = 2.1*filtered+0.24*sin(phase*0.7)
			1: tail = 0.32*sin(phase*2.71)+0.5*noise
			2: tail = 0.38*sin(phase*1.502)+0.21*sin(phase*2.02)
			3: tail = noise*pow(cos(t*92),6)+filtered
			4: tail = 1.6*filtered+0.45*sin(phase*(1.5-t*2))
			5: tail = 0.55*sin(phase*0.72)+noise*pow(cos(t*61),12)
			6: tail = 0.48*sin(phase*(0.63+1.6*t))+filtered
			7: tail = 0.36*sin(phase*1.33)+0.24*sin(phase*2.5)
		var wave = 0.7*sin(phase)*exp(-31*t)+tail*pow(1.0-t/0.31,2)
		if brittle:
			var ring = sin(TAU*modes.x*t)*0.46+sin(TAU*modes.y*t)*0.28*exp(-15*t)
			var grit = (noise-filtered)*exp(-90*t)
			wave = wave*0.62+ring*exp(-modes.z*t)+0.64*grit
		# Three small, staggered impacts trail the initial strike.
		var chip = 0.0
		for onset in onsets:
			var age = t-onset
			if age>=0.0 and age<0.06:
				var tick = sin(phase*3.19)*0.48+noise*0.52 if brittle else filtered
				chip += tick*exp(-79*age)*minf(age*1800,1.0)*(1.0-onset*4.0)
		var amplitude = (wave+chip*0.67)*minf(1,t*950)
		data.encode_s16(i*2,clampi(int(12300*amplitude),-30000,30000))
	sample.data = data
	return sample

# Synthesize the tool separately from the existing eight terrain textures.
func tool_voice(index):
	var sample = AudioStreamWAV.new()
	sample.mix_rate = RATE
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	var rng = RandomNumberGenerator.new()
	rng.seed = 2300+index
	var frames = int(RATE*[0.24,0.25,0.17,0.16][index])
	var data = PackedByteArray()
	data.resize(frames*2)
	var low = 0.0
	var phase = 0.0
	for i in frames:
		var t = float(i)/RATE
		var noise = rng.randf_range(-1,1)
		low = lerpf(low,noise,0.21)
		var fundamental = [84,117,92,128][index]
		phase += TAU*(fundamental+108*exp(-t*72))/RATE
		var wave = 0.79*sin(phase)*exp(-t*27)+0.52*noise*exp(-t*120)
		match index:
			0: wave += (low*1.6+0.26*sin(phase*2.31))*exp(-t*18)
			1: wave += (0.32*sin(TAU*687*t)+0.16*sin(TAU*1118*t)+0.38*noise)*exp(-t*16)
			2: wave += (0.49*sin(phase*2.45)+0.55*noise)*pow(cos(PI*34*t),4)*exp(-t*9)
			3: wave += (0.39*sin(phase*2.15)+0.18*sin(phase*3.23)+0.52*low)*exp(-t*12)
		var envelope = minf(1.0,t*1250)*minf(1.0,(frames-1-i)/(RATE*0.028))
		data.encode_s16(i*2,roundi(23100*tanh(wave)*envelope))
	sample.data = data
	return sample

# Short grains of grit against a blade or a rotating bit. Generated once,
# with a separate RNG so audio never changes the mine layout.
func friction(rotating):
	var sample = AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sample.loop_end = RATE/2
	var rng = RandomNumberGenerator.new()
	rng.seed = 5802 if rotating else 105
	var data = PackedByteArray()
	data.resize(sample.loop_end*2)
	var low = 0.0
	var mid = 0.0
	var grit = 0.0
	var drag = 0.0
	for i in sample.loop_end:
		var t = float(i)/RATE
		var noise = rng.randf_range(-1,1)
		low = lerpf(low,noise,0.065)
		mid = lerpf(mid,noise,0.47)
		grit *= 0.983
		if rng.randf()<0.007: grit = rng.randf_range(0.32,1.0)
		drag = lerpf(drag,grit,0.012)
		var wave = (mid-low)*(0.48+grit)+low*1.4+drag*noise
		if rotating:
			var flute = pow(0.5+0.5*cos(TAU*42*t+0.43*sin(TAU*6*t)),4)
			wave = (0.62*wave+0.28*sin(TAU*254*t)+0.12*sin(TAU*1246*t))*(0.34+1.36*flute)
		var fade = minf(1.0,minf(i,sample.loop_end-1-i)/70.0)
		data.encode_s16(i*2,roundi(tanh(wave)*fade*24900))
	sample.data = data
	return sample

func scrape(pressure,pry,water,rate):
	var blade = players.scrape
	if muted or effects<=0:
		stop_scrape()
		return
	blade.pitch_scale = (1.12-0.36*water-0.29*pry)*sqrt(rate)
	base_db.scrape = -18.0+6.0*sin(PI*pressure)+3.0*sin(PI*pry)-8.0*pry-2.0*water
	update_level("scrape")
	if not blade.playing: play("scrape")

func stop_scrape():
	players.scrape.stop()

func _ready():
	cave_bus = "Cavern_"+str(get_instance_id())
	AudioServer.add_bus()
	var slot = AudioServer.bus_count-1
	AudioServer.set_bus_name(slot,cave_bus)
	reverb.damping = 0.62
	reverb.predelay_msec = 38
	reverb.wet = 0.0
	reflections.feedback_active = false
	reflections.tap1_pan = -0.37
	reflections.tap2_pan = 0.42
	AudioServer.add_bus_effect(slot,reflections)
	AudioServer.add_bus_effect(slot,reverb)
	sync_echo()
	clips.scrape = friction(false)
	clips.grinding = friction(true)
	clips.swing = air_cut()
	clips.inhale = breath_sample(true)
	clips.exhale = breath_sample(false)
	clips.rain = rainfall()
	clips.drip = water_drop()
	clips.fracture = rock_split()
	clips.mill = mill_motor()
	clips.lamp_on = tone(650,0.095)
	clips.lamp_off = tone(350,0.085)
	clips.foot = tone(115,0.115,true)
	clips.rail_roll = wheel_noise()
	clips.earth_fall = debris_sound(false)
	clips.stone_skip = debris_sound(true)
	clips.boot = tone(84,0.165,true)
	for layer in Mining.SURFACES.size():
		clips[Mining.SURFACES[layer]] = contact(layer)
		if STONE_MODES.has(layer): alternates[Mining.SURFACES[layer]] = contact(layer,1)
	clips.vein = chime([392,587,784,1175])
	for note in [48,53,55,57,60,62,64,67,69,72]:
		clips[note] = tone(440*pow(2.0,(note-69)/12.0),1.6)
	clips.blast = tone(92,0.6,true)
	clips.dig = tool_voice(0)
	clips.drill = tool_voice(2)
	clips.rotary = rotary_motor()
	clips.hammering = rotary_motor(true)
	clips.thud = tone(74,0.16)
	clips.steel = tool_voice(1)
	clips.solar = tool_voice(3)
	clips.ring = tone(1244,0.16)
	for i in 3: clips["signal%d" % i] = tone([523,659,784][i],0.48)
	clips.find = tone(988,0.26)
	clips.sale = tone(1318,0.4)
	clips.forged = chime([523,659,784,1047])
	clips.steady = chime([440,440])
	clips.lower = chime([392,330,262])
	clips.rare = chime([659,988])
	clips.hero = chime([587,740,880])
	clips.legend = chime([523,659,784,1047,1319])
	for key in AMBIENT: clips[key] = call_sample(key)
	for key in clips:
		var player = AudioStreamPlayer.new()
		player.stream = clips[key]
		if key in Mining.SURFACES or key in AMBIENT or key in ["earth_fall","stone_skip","fracture","drip","swing","foot","boot","dig","blast","steel","solar","drill","ring","rotary","hammering","scrape","grinding"]:
			player.bus = cave_bus
		base_db[key] = -22 if key is int or key in AMBIENT else -10
		if key is String and key=="swing": base_db[key] = -18
		if key in ["earth_fall","stone_skip"]: base_db[key] = -19
		if key in ["foot","boot","drip","fracture","rail_roll"]: base_db[key] = -24
		player.volume_db = base_db[key]
		add_child(player)
		players[key] = player
	clock.wait_time = 0.5
	clock.timeout.connect(next_beat)
	add_child(clock)
	clock.start()

var impacts = []

func ore_impact(point,soft,strength,kg):
	var clip = clips.earth_fall if soft else clips.stone_skip
	play_at(point,clip,clampf(1.28-0.34*kg,0.69,1.2),lerpf(-24,-9,strength))

func drip_at(point,pitch):
	var deep = smoothstep(8,380,-point.y)
	play_at(point,clips.drip,pitch*(1.0-0.15*deep),-22.0+deep*2.0)

# Drops, ore and small rock strikes share four spatial voices and the mine bus.
func play_at(point,clip,pitch,db):
	if muted or effects<=0 or DisplayServer.get_name()=="headless": return
	var voice
	for slot in impacts:
		if not slot.playing:
			voice = slot
			break
	if not voice:
		if impacts.size()>=4: return
		voice = AudioStreamPlayer3D.new()
		voice.bus = cave_bus
		voice.unit_size = 1.7
		voice.max_distance = 12.0
		add_child(voice)
		impacts.append(voice)
	voice.stream = clip
	voice.global_position = point
	voice.pitch_scale = pitch
	voice.volume_db = db+linear_to_db(effects/100.0)
	voice.play()

func set_mix(music_level,effects_level):
	music = clampi(roundi(music_level),0,100)
	effects = clampi(roundi(effects_level),0,100)
	for voice in impacts: voice.stop()
	for key in players: update_level(key)
	sync_echo()

func update_level(key):
	var percent = music if key is int else effects
	players[key].volume_db = base_db[key]+linear_to_db(percent/100.0) if percent>0 else -80.0

func layer(depth):
	var zone = 0
	for boundary in [2,49,100,150,201,370,440]:
		if depth<boundary: break
		zone += 1
	if depth>=251 and depth<301: return 6
	return zone

func next_beat():
	var pattern = MUSIC[region]
	var note = pattern[beat%pattern.size()]
	if note:
		players[note].pitch_scale = PITCH[region]
		play(note)
	clock.wait_time = TEMPO[region]
	beat = (beat+1)%32

func play(key):
	if not muted and (music if key is int else effects)>0 and DisplayServer.get_name() != "headless":
		players[key].play()

func toggle():
	muted = not muted
	sync_echo()
	if muted:
		for voice in impacts: voice.stop()
		for player in players.values(): player.stop()
	return not muted

# Short synthesized calls with quiet gaps between phrases.
func call_sample(kind):
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	var data = PackedByteArray()
	data.resize(RATE*2)
	var phase = 0.0
	for i in RATE:
		var t = float(i)/RATE
		var hz = 0.0
		var env = 0.0
		match kind:
			"bird":
				hz = 1750+530*sin(28*t)+300*t
				env = pow(max(0,sin(t*TAU*3)),2)*(1-t)
			"cricket":
				hz = 3450+105*sin(68*t)
				env = pow(max(0,sin(t*TAU*17)),2)*sin(PI*t)
			"metal":
				hz = 280+15*cos(t*35)
				env = exp(-t*6)*min(1,t*160)
			"wind":
				hz = 138+22*sin(t*6)+11*cos(t*3)
				env = 0.38*sin(t*PI)
			"ripple":
				var u = fmod(t,0.2)
				hz = 410+180*sin(t*11)+900*u
				env = sin(PI*t)*exp(-u*17)*min(1,u*240)
			"ember":
				hz = 78+sin(t*45)*22+cos(t*91)*24
				env = sin(t*PI)*(0.6+0.22*sin(t*27))
			"bells":
				hz = 784 if t<0.35 else 988
				var u = t if t<0.35 else t-0.35
				env = min(1,u*130)*exp(-u*7)
			"drop":
				var u = fmod(t,0.25)
				hz = 470+470*(1-exp(-u*40))
				env = exp(-u*19)*min(1,u*290)*pow(0.4,floor(t*4))
		phase += TAU*hz/RATE
		data.encode_s16(i*2,int(9200*sin(phase)*env))
	wav.data = data
	return wav

var next_call = 2.0
# Integer frequencies and a one-second loop keep the drive train in phase.
func mill_motor():
	var sample = AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sample.loop_end = RATE
	var data = PackedByteArray()
	data.resize(2*RATE)
	var rng = RandomNumberGenerator.new()
	rng.seed = 1173
	var rumble = 0.0
	for i in RATE:
		var t = float(i)/RATE
		rumble = lerpf(rumble,rng.randf_range(-1,1),0.09)
		var drive = 0.22*sin(TAU*59*t)+0.08*sin(TAU*177*t)
		var tick = exp(-17*fposmod(t*11.0,1.0))
		var clank = 0.64*sin(TAU*438*t)+0.21*rng.randf_range(-1,1)
		data.encode_s16(i*2,int(15200*(drive+rumble*0.92+tick*clank)))
	sample.data = data
	return sample

func rock_split():
	var clip = AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var rng = RandomNumberGenerator.new()
	rng.seed = 7771
	var data = PackedByteArray()
	var frames = int(RATE*0.58)
	data.resize(frames*2)
	var low = 0.0
	for i in frames:
		var t = float(i)/RATE
		var noise = rng.randf_range(-1,1)
		low = lerpf(low,noise,0.075)
		var wave = low*exp(-5*t)
		for onset in [0.0,0.035,0.12,0.173,0.32]:
			var age = t-onset
			if age>=0:
				wave += (noise*0.3+sin(TAU*(158-350*age)*age)*0.47)*exp(-39*age)*(1-2*onset)
		var fade = smoothstep(0,0.001,t)*(1-smoothstep(0.45,0.58,t))
		data.encode_s16(i*2,clampi(int(19600*wave*fade),-30000,30000))
	clip.data = data
	return clip

func water_drop():
	# The short splash precedes the rising resonance of a trapped air bubble.
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	var data = PackedByteArray()
	var count = int(0.23*RATE)
	data.resize(count*2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 181
	for i in count:
		var t = float(i)/RATE
		var tap = rng.randf_range(-0.52,0.52)*exp(-175*t)
		var u = maxf(0,t-0.009)
		var bubble = sin(TAU*(575*u+2150*u*u))*exp(-41*u)
		var ring = sin(TAU*1470*u)*exp(-72*u)
		var fade = smoothstep(0,0.001,t)*(1-smoothstep(0.18,0.23,t))
		data.encode_s16(i*2,int(18800*fade*(tap+0.76*bubble+0.29*ring)))
	wav.data = data
	return wav

func rainfall():
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = RATE*2
	var data = PackedByteArray()
	data.resize(wav.loop_end*2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 2424
	var low = 0.0
	var tap = 0.0
	for i in wav.loop_end:
		var noise = rng.randf_range(-1,1)
		low = lerpf(low,noise,0.19)
		tap *= 0.992
		if rng.randf()<0.002: tap = rng.randf_range(0.18,0.58)
		data.encode_s16(i*2,int(14600*(low+noise*(0.16+tap))))
	wav.data = data
	return wav

func ambience(dt,depth,daylight,rain=0.0):
	if rain>0.001 and not muted and effects>0:
		base_db.rain = -17.0+linear_to_db(rain)
		update_level("rain")
		if not players.rain.playing: play("rain")
	elif players.rain.playing:
		players.rain.stop()
	region = layer(depth)
	next_call -= dt
	if next_call>0 or muted or rain>0.3: return
	var deep = smoothstep(12,420,depth)
	next_call = randf_range(3.2,7.1)*(1.0+deep*0.29)
	var key = "cricket" if region==0 and daylight<=0.5 else AMBIENT[region]
	players[key].pitch_scale = randf_range(0.87,1.1)*(1.0-0.14*deep)
	play(key)

# Seamless motor whine and a separate pneumatic rattle. Only the
# cutting layer follows pressure, so the motor never retriggers per cell.
func rotary_motor(hammer=false):
	var sample = AudioStreamWAV.new()
	sample.mix_rate = RATE
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sample.loop_end = RATE
	var data = PackedByteArray()
	data.resize(RATE*2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 1523
	var filtered = 0.0
	for i in RATE:
		var t = float(i)/RATE
		var noise = rng.randf_range(-1,1)
		filtered = lerpf(filtered,noise,0.32)
		var turn = TAU*41*t+0.13*sin(TAU*7*t)
		var wave = 0.41*sin(turn*2.0)+0.23*sin(turn*4.0)+0.11*sin(turn*17.0)+0.34*filtered
		if hammer:
			var age = fposmod(t*23.0+0.03*sin(TAU*5*t),1.0)
			var strike = (1.0-exp(-85*age))*exp(-5.7*age)
			var knock = sin(age*TAU*7.6)+0.46*sin(age*TAU*15.8)
			wave = (knock+0.78*noise)*strike+0.45*filtered
		var taper = minf(1.0,minf(t,1.0-t)*900)
		data.encode_s16(i*2,clampi(roundi(wave*14600*taper),-28000,28000))
	sample.data = data
	return sample

const MOTOR_LAYERS = ["rotary","hammering","grinding"]

func drive(speed,pressure,solar,free_run=0.0,material=1,depth=0.0):
	var bite = clampf(pressure,0,1)*smoothstep(0.03,0.64,depth)*(1.0-free_run)
	for key in MOTOR_LAYERS:
		var player = players[key]
		if muted or effects<=0 or (key=="grinding" and bite<0.01):
			if player.playing: player.stop()
			continue
		if key=="rotary":
			player.pitch_scale = (1.27 if solar else 1.0)*(0.58+0.53*speed-0.14*pressure+0.13*free_run)
			base_db[key] = -24.0+speed*11-1.6*bite
		elif key=="grinding":
			var timbre = [0.68,0.96,1.36,0.79,0.74,0.65,0.86,1.08][material]
			player.pitch_scale = timbre*(1.21 if solar else 1.0)*(0.72+0.38*speed-0.17*bite)
			base_db[key] = -14.0+linear_to_db(bite)
		else:
			player.pitch_scale = (1.32 if solar else 1.0)*(0.98+0.12*pressure)
			base_db[key] = -46.0+minf(1.0,pressure)*(30 if solar else 37)
		update_level(key)
		if not player.playing: play(key)

func stop_motor():
	for key in MOTOR_LAYERS:
		if players.has(key): players[key].stop()

func impact(tool_index,y,ore=false,layer_index=-1,tier=0,partial=false,boring=false,response=1.0):
	var body = ["dig","steel","drill","solar"][tool_index]
	var layer_id = Mining.surface(y) if layer_index<0 else layer_index
	var surface = Mining.SURFACES[layer_id]
	var pitch = (0.87+0.13*Mining.hardness(layer_id,ore))*sqrt(response)
	var layers = [surface] if boring else [body,surface]
	var resonance = [0.88,1.0,1.13,0.94,0.92,0.81,0.96,1.06][layer_id]
	if not partial and y< -5 and layer_id in [1,2,5,7] and not players.fracture.playing:
		players.fracture.pitch_scale = resonance*lerpf(1.16,0.68,clampf(-y/500.0,0,1))
		play("fracture")
	if ore: layers.append("ring")
	for key in layers:
		players[key].pitch_scale = pitch*randf_range(0.96,1.04)*(1.18 if partial else 1.0)
		if key==surface:
			if alternates.has(key):
				second_hit[key] = not second_hit.get(key,false)
				players[key].stream = alternates[key] if second_hit[key] else clips[key]
			var enclosed = (1.0-clampf(last_span,0,1))*smoothstep(4.0,20.0,-y)
			players[key].pitch_scale *= resonance*(1.0-0.045*enclosed)
		if key==body: players[key].pitch_scale *= lerpf(1.0,resonance,0.5)
		# A rising major chord distinguishes valuable strikes from plain rock.
		if key=="ring": players[key].pitch_scale *= [1.0,1.12246,1.25992,1.49831][tier]
		base_db[key] = -11 if key==body else (-19+min(tier,2) if key=="ring" else -14)
		if partial: base_db[key] -= 3 if key==body else 6
		elif key==surface and ore: base_db[key] -= 2
		if boring and key==surface: base_db[key] -= 5
		update_level(key)
		play(key)

func _exit_tree():
	var slot = AudioServer.get_bus_index(cave_bus)
	if slot>0: AudioServer.remove_bus(slot)

var last_size = -1.0
var last_span = -1.0
var last_length = -1.0

func space(amount,room,openness=0.0,depth=0.0,span=1.0,length=1.0):
	# Early reflections depend on the nearest opposing walls, while
	# the length of the decay still follows the entire excavated volume.
	var width = 1.0 if room else smoothstep(1.0,8.0,span)
	var size = lerpf(0.78,1.0,openness) if room else openness*0.75
	var deep = smoothstep(12.0,420.0,depth)
	size += deep*0.12*(1.0-size)
	var wet = amount*lerpf(0.23,0.48,size)*echo_level/100.0
	if is_equal_approx(last_mix,wet) and room==last_room and is_equal_approx(size,last_size) and width==last_span and last_length==length: return
	last_length = length
	# Two wall returns before the diffuse tail. The existing cavity scan
	# provides the shortest and longest spans in metres, including the shaft.
	var ms_per_metre = 1000.0/343.0
	reflections.tap1_delay_ms = 4.0+ms_per_metre*lerpf(1.0,8.0,width)
	reflections.tap2_delay_ms = reflections.tap1_delay_ms+ms_per_metre*maxf(length,span)
	reflections.tap1_level_db = -12.0-4.0*width+linear_to_db(maxf(wet*2.6,0.001))
	reflections.tap2_level_db = reflections.tap1_level_db-4.0+1.8*deep
	last_span = width
	last_size = size
	last_mix = wet
	last_room = room
	reverb.predelay_msec = lerpf(11,43,size)+18.0*width
	reverb.damping = lerpf(0.65,0.36,size)+0.075*(1.0-width)
	# Long narrow galleries absorb more high frequencies than open chambers.
	var gallery = (1.0-width)*size
	reverb.damping += gallery*0.13+deep*0.048
	reverb.room_size = lerpf(0.46,0.90,size)-0.09*gallery
	reverb.spread = lerpf(0.32,0.85,size)+0.15*width
	reverb.hipass = lerpf(0.18,0.04,size)
	reverb.wet = wet
	sync_echo()

func sync_echo():
	var slot = AudioServer.get_bus_index(cave_bus)
	var active = reverb.wet>0 and effects>0 and not muted
	if slot<=0: return
	for i in 2:
		if AudioServer.is_bus_effect_enabled(slot,i)!=active:
			AudioServer.set_bus_effect_enabled(slot,i,active)

# Filtered air, triggered at the start of each half of the chest cycle.
func breath_sample(inhale):
	var sample = AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	var frames = roundi(RATE*(0.83 if inhale else 0.94))
	var data = PackedByteArray()
	data.resize(frames*2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 323 if inhale else 324
	var low = 0.0
	var high = 0.0
	for i in frames:
		var t = float(i)/frames
		var air = rng.randf_range(-1.0,1.0)
		high = lerpf(high,air,0.39 if inhale else 0.23)
		low = lerpf(low,air,0.16 if inhale else 0.045)
		var pulse = smoothstep(0,0.22,t)*(1.0-smoothstep(0.34,1,t))
		data.encode_s16(i*2,roundi((high-low)*pulse*21300))
	sample.data = data
	return sample

var inhaling = true

func breathe(phase,fatigue):
	var rising = cos(phase)>0.0
	if rising==inhaling: return
	inhaling = rising
	if fatigue<0.36 or muted or effects<=0: return
	var key = "inhale" if rising else "exhale"
	base_db[key] = lerpf(-30.0,-16.0,smoothstep(0.36,0.94,fatigue))-(3.0 if rising else 0.0)
	update_level(key)
	players[key].pitch_scale = 0.78+0.26*fatigue
	play(key)

func walk(player,falling):
	if not player.is_on_floor():
		stride = 0.0
		return
	stride += player.get_position_delta().slide(Vector3.UP).length()
	if falling> -6.0 and stride<1.85: return
	stride = 0.0
	var key = "foot" if player.position.y> -5 else "boot"
	players[key].pitch_scale = randf_range(0.88,1.10) if falling> -6 else 0.7
	base_db[key] = -24 if falling> -6 else -17
	update_level(key)
	play(key)
