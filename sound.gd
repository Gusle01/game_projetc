extends Node

const RATE = 22050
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

func _ready():
	for note in [48,53,55,57,60,62,64,67,69,72]:
		clips[note] = tone(440*pow(2.0,(note-69)/12.0),1.6)
	clips.dig = tone(120,0.18,true)
	clips.drill = tone(205,0.15,true)
	clips.stone = tone(396,0.12,true)
	clips.crystal = tone(740,0.34)
	clips.thud = tone(74,0.16)
	clips.steel = tone(545,0.22)
	clips.solar = tone(310,0.15)
	clips.gravel = tone(204,0.24,true)
	clips.echo = tone(622,0.38)
	clips.basalt = tone(96,0.24,true)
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
		base_db[key] = -22 if key is int or key in AMBIENT else -10
		player.volume_db = base_db[key]
		add_child(player)
		players[key] = player
	clock.wait_time = 0.5
	clock.timeout.connect(next_beat)
	add_child(clock)
	clock.start()

func set_mix(music_level,effects_level):
	music = clampi(roundi(music_level),0,100)
	effects = clampi(roundi(effects_level),0,100)
	for key in players: update_level(key)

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
	if muted:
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
func ambience(dt,depth,daylight):
	region = layer(depth)
	next_call -= dt
	if next_call>0 or muted: return
	next_call = randf_range(3.2,7.1)
	var key = "cricket" if region==0 and daylight<=0.5 else AMBIENT[region]
	players[key].pitch_scale = randf_range(0.87,1.1)
	play(key)

func impact(tool_index,y,ore=false):
	var body = ["dig","steel","drill","solar"][tool_index]
	var surface = "thud" if y>-5 else ("stone" if y>-19 else ("crystal" if y>-48 else "gravel"))
	if y<=-200: surface = "echo" if y>=-250 else "basalt"
	var layers = [body,surface]
	if ore: layers.append("ring")
	for key in layers:
		players[key].pitch_scale = randf_range(0.91,1.09)
		base_db[key] = -11 if key==body else -15
		update_level(key)
		play(key)
