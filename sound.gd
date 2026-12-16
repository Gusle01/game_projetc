extends Node

const RATE = 22050
var muted = false
var players = {}
var clips = {}
var beat = 0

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

func _ready():
	for note in [48,53,55,57,60,62,64,67,69,72]:
		clips[note] = tone(440*pow(2.0,(note-69)/12.0),1.6)
	clips.dig = tone(120,0.18,true)
	clips.drill = tone(205,0.15,true)
	clips.stone = tone(396,0.12,true)
	clips.crystal = tone(740,0.34)
	clips.find = tone(988,0.26)
	clips.sale = tone(1318,0.4)
	for key in clips:
		var player = AudioStreamPlayer.new()
		player.stream = clips[key]
		player.volume_db = -22 if key is int else -10
		add_child(player)
		players[key] = player
	var clock = Timer.new()
	clock.wait_time = 0.5
	clock.timeout.connect(next_beat)
	add_child(clock)
	clock.start()

func next_beat():
	const PATTERN = [48,60,67,64,72,0,67,0,57,64,69,72,67,0,64,0,53,60,64,69,67,0,60,0,55,62,67,69,62,0,0,0]
	var note = PATTERN[beat]
	if note: play(note)
	beat = (beat+1)%PATTERN.size()

func play(key):
	if not muted and DisplayServer.get_name() != "headless":
		players[key].play()

func toggle():
	muted = not muted
	if muted:
		for player in players.values(): player.stop()
	return not muted
