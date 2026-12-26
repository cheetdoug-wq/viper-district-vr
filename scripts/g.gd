extends Node
# Shared state: settings, save file, sound, haptics and handy references.
var models: Dictionary
var people := {}
var clips: Dictionary
var anims: AnimationLibrary
var game: Node3D  # main.gd
var world: Node3D
var player: Node3D
var fx: Node3D
var opts := {"turn": 0, "snap": 45, "turn_speed": 140, "vignette": true, "gore": 2, "body": true, "ammo": true, "master": 0.9, "music": 0.4, "voice": 1.0, "gun_angle": 0, "height": 0.0, "eye": 1.66, "span": 0.0, "fitted": false, "arm": 1.0, "hip": 0.545, "hip_w": 0.215, "hand_f": 0.0, "hand_u": 0.0, "hand_s": 1.0, "gun_yaw": 0, "seated": false, "left": false, "diff": 1, "squad": 2, "fake": true, "updates": true, "unlock": false, "grip_toggle": false, "laser": false, "easy_reload": false, "pull": true, "weapon_back": true, "sharp": 1.0, "edge": 2}
var save := {"cash": 0, "done": {}, "own": ["Handgun", "Taser", "Baton", "Smg"], "kills": 0, "arrests": 0, "best": {}, "armor": 0, "first": true, "seen": [], "load": [], "fit": {}, "look": {}}
var snd := {}
var pool: Array[AudioStreamPlayer3D] = []
var flat_pool: Array[AudioStreamPlayer] = []
var pi := 0
var fi := 0
var gap := {}
var now := 0.0
var slow := 1.0
var rate := 72.0
var music: AudioStreamPlayer
var music2: AudioStreamPlayer
var amb: AudioStreamPlayer
var voice: AudioStreamPlayer
var path := "user://save.json"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var j = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if j is Dictionary:
		for k in opts:
			if j.get("opts", {}).has(k):
				opts[k] = type_convert(j.opts[k], typeof(opts[k]))
		for k in save:
			if j.get("save", {}).has(k):
				save[k] = type_convert(j.save[k], typeof(save[k]))
		if int(j.get("v", 0)) < 4:  # the raid used to be number 10, where a new mission sits now
			for k in save:
				if save[k] is Dictionary and save[k].has("10"):
					if not save[k].has("99"):
						save[k]["99"] = save[k]["10"]
					save[k].erase("10")
	models = load("res://gen/models.res").d
	people = load("res://gen/people.res").d
	clips = load("res://gen/clips.res").d
	anims = load("res://gen/anims.res")
	Mats.setup()
	for i in 26:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 4.0
		p.max_distance = 70
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.max_db = 4
		p.panning_strength = 1.2
		add_child(p)
		pool.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		flat_pool.append(p)
	music = AudioStreamPlayer.new()
	add_child(music)
	music2 = AudioStreamPlayer.new()
	add_child(music2)
	amb = AudioStreamPlayer.new()
	add_child(amb)
	voice = AudioStreamPlayer.new()
	add_child(voice)
	apply_audio()

func write() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"v": 4, "opts": opts, "save": save}))

func apply_audio() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, opts.master)))
	music.volume_db = linear_to_db(maxf(0.0001, opts.music * 0.7))
	voice.volume_db = linear_to_db(maxf(0.0001, opts.voice)) + 2.0

func _process(dt: float) -> void:
	now += dt

func stream(n: String) -> AudioStream:
	if not snd.has(n):
		var s: AudioStream = null
		for e in [".wav", ".ogg"]:
			if ResourceLoader.exists("res://snd/" + n + e):
				s = load("res://snd/" + n + e)
				break
		if s == null and not n[-1].is_valid_int():  # numbered takes
			var L := []
			var i := 0
			while ResourceLoader.exists("res://snd/%s%d.wav" % [n, i]):
				L.append(load("res://snd/%s%d.wav" % [n, i]))
				i += 1
			if L.size():
				var r := AudioStreamRandomizer.new()
				for x in L:
					r.add_stream(-1, x)
				r.random_pitch = 1.06
				s = r
		snd[n] = s
	return snd[n]

# a sound in the world. vol 0..1.5, reach = how far it carries
func play(n: String, at: Vector3, vol := 1.0, pitch := 1.0, reach := 4.0, wait := 0.0) -> AudioStreamPlayer3D:
	if wait > 0.0:
		if gap.get(n, -9.0) > now - wait:
			return null
		gap[n] = now
	var s := stream(n)
	if s == null or not at.is_finite():
		return null
	var p: AudioStreamPlayer3D = null
	for i in pool.size():
		pi = (pi + 1) % pool.size()
		if not pool[pi].playing:
			p = pool[pi]
			break
	if p == null:
		pi = (pi + 1) % pool.size()
		p = pool[pi]
	p.stream = s
	p.global_position = at
	p.unit_size = reach
	p.volume_db = linear_to_db(maxf(0.001, vol))
	p.pitch_scale = clampf(pitch * randf_range(0.96, 1.04) * lerpf(0.55, 1.0, slow), 0.1, 4.0)
	p.play()
	return p

func ui(n: String, vol := 0.8) -> void:
	fi = (fi + 1) % flat_pool.size()
	var p := flat_pool[fi]
	p.stream = stream(n)
	p.volume_db = linear_to_db(vol)
	p.pitch_scale = 1.0
	p.play()

# dispatcher and trainer lines: one at a time, on top of everything
func say(n: String, urgent := false) -> void:
	var t := n + "_%d" % (randi() % 2)
	var s := stream(t)
	if s == null:
		s = stream(n + "_0")
	if s == null or (voice.playing and not urgent):
		return
	voice.stream = s
	voice.play()

func set_music(n: String, a := "") -> void:
	if n == "":
		music.stop()
	elif not music.playing or music.stream != stream(n):
		music.stream = stream(n)
		looped(music.stream)
		music.play()
	if a != "-":
		if a == "":
			amb.stop()
		else:
			amb.stream = stream(a)
			looped(amb.stream)
			amb.volume_db = -6 if a == "club" else -14
			amb.play()
func looped(s: AudioStream) -> AudioStream:
	if s is AudioStreamOggVorbis:
		s.loop = true
	elif s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	return s

func set_slow(k: float) -> void:
	slow = k
	Engine.time_scale = k
	Engine.physics_ticks_per_second = int(round(rate / k))

static func damp(a: float, b: float, r: float, dt: float) -> float:
	return lerpf(a, b, 1.0 - exp(-r * dt))
func cash(n: int, why := "") -> void:
	save.cash = int(save.cash) + n
	ui("cash", 0.6)
	if game:
		game.toast(("+$%d  %s" % [n, why]) if n > 0 else "-$%d  %s" % [-n, why])
func mesh(n: String) -> ArrayMesh:
	return models.guns[n].mesh
