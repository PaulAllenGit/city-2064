class_name Sound
extends Node
## Sound effects and music, as in the web version (index.html, "sound"). The sounds are files made by
## tools/make_sounds.py from the web version's own recipe. The music is a loop of four chords, with short notes
## picked at random over it, sixteen chances a bar, each sent through an echo, so it never quite repeats.

const BAR := 6.4
const CHORDS := [[57, 60, 64, 67], [53, 57, 60, 64], [48, 55, 60, 64], [55, 59, 62, 64]]

var on_sfx := true
var on_music := true
var cache := {}
var pool: Array = [] ## players for effects, used in turn
var next := 0
var loop_player: AudioStreamPlayer
var notes: Array = [] ## players for the melody, through the echo
var last_step := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_buses()
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		pool.append(p)
	loop_player = AudioStreamPlayer.new()
	loop_player.bus = "Music"
	var s: AudioStreamWAV = load("res://sounds/music_loop.wav")
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	loop_player.stream = s
	add_child(loop_player)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "Melody"
		add_child(p)
		notes.append(p)


## Sfx and Music to the main output, which squeezes loud moments a little as the browser's compressor did;
## the melody goes through its own echo (0.6s, 45% fed back, darker each time) into Music.
func _buses() -> void:
	if AudioServer.get_bus_index("Sfx") >= 0:
		return
	AudioServer.set_bus_volume_db(0, 6.0) # a little louder than the web version, for a phone's speaker
	var lim := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, lim)
	for n in ["Sfx", "Music", "Melody"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, n)
		AudioServer.set_bus_send(i, "Music" if n == "Melody" else "Master")
	var d := AudioEffectDelay.new()
	d.dry = 1.0
	d.tap1_active = true
	d.tap1_delay_ms = 600
	d.tap1_level_db = 0.0
	d.tap2_active = false
	d.feedback_active = true
	d.feedback_delay_ms = 600
	d.feedback_level_db = linear_to_db(0.45)
	d.feedback_lowpass = 2600
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Melody"), d)


func set_switches(sfx: bool, music: bool) -> void:
	on_sfx = sfx
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Sfx"), not sfx)
	on_music = music
	if music and not loop_player.playing:
		loop_player.play()
		last_step = -1
	elif not music and loop_player.playing:
		loop_player.stop()


func play(name: String, db := 0.0) -> void:
	if not on_sfx:
		return
	if not cache.has(name):
		cache[name] = load("res://sounds/%s.wav" % name)
	var p: AudioStreamPlayer = pool[next]
	next = (next + 1) % pool.size()
	p.stream = cache[name]
	p.volume_db = db
	p.play()


func click() -> void: play("click")
func tap() -> void: play("tap")
func cancel() -> void: play("cancel")
func no() -> void: play("no")
func warn() -> void: play("warn")
func build(h: int) -> void: play("build%d" % clampi(h, 0, 2))
func lift(from: int, h: int) -> void: play("lift%d%d" % [clampi(from, 0, 2), clampi(h, 0, 2)])
func remove() -> void: play("remove")
func go() -> void: play("go")
func takeoff() -> void: play("takeoff")
func hop() -> void: play("hop")
func land(i: int) -> void: play("land%d" % (i % 3))
func win(n: int, scored: bool) -> void: play("win%d" % (n if scored else 0))


## The melody: on each sixteenth of a bar, about one chance in three of a note from the chord, an octave or two up.
func _process(_dt: float) -> void:
	if not on_music or not loop_player.playing:
		return
	var pos := loop_player.get_playback_position()
	var step := int(pos / (BAR / 16.0)) % 64
	if step == last_step:
		return
	last_step = step
	if randf() > 0.36:
		return
	var c: Array = CHORDS[step / 16]
	var m: int = c[randi() % c.size()] + (24 if randf() < 0.35 else 12)
	var key := "note%d" % m
	if not cache.has(key):
		cache[key] = load("res://sounds/%s.wav" % key)
	for p in notes:
		if not (p as AudioStreamPlayer).playing:
			(p as AudioStreamPlayer).stream = cache[key]
			(p as AudioStreamPlayer).play()
			return


## Quiet while the app is in the background.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		AudioServer.set_bus_mute(0, false)
