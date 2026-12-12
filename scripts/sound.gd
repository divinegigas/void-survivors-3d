extends Node
## Sound effects and music. Every sound is a recording of the Android game's own synthesizer
## (www/audio.js), rendered offline, so the two games sound the same.
##   Sound.play("kill")       one-shot effect (repeats closer than its gap are skipped)
##   Sound.music("level1")    start a looping song ("level1", "menu"), or "" to stop
##   Sound.duck(0.12)         turn the music down (1 = full), e.g. while paused

const SFX := {
	cannon = preload("res://audio/sfx_cannon.ogg"), spread = preload("res://audio/sfx_spread.ogg"),
	wing = preload("res://audio/sfx_wing.ogg"), rockets = preload("res://audio/sfx_rockets.ogg"),
	kill = preload("res://audio/sfx_kill.ogg"), kill_big = preload("res://audio/sfx_kill_big.ogg"),
	gem = preload("res://audio/sfx_gem.ogg"), levelup = preload("res://audio/sfx_levelup.ogg"),
	pick = preload("res://audio/sfx_pick.ogg"), pick_uncommon = preload("res://audio/sfx_pick_uncommon.ogg"),
	pick_rare = preload("res://audio/sfx_pick_rare.ogg"), hit = preload("res://audio/sfx_hit.ogg"),
	warning = preload("res://audio/sfx_warning.ogg"), gameover = preload("res://audio/sfx_gameover.ogg"),
	click = preload("res://audio/sfx_click.ogg"), boss_die = preload("res://audio/sfx_boss_die.ogg"),
	victory = preload("res://audio/sfx_victory.ogg"),
}
## Songs: file and where the loop starts (seconds), from the Android song's intro length.
const SONGS := {
	level1 = ["res://audio/music_level1.ogg", 60.0],
	menu = ["res://audio/music_menu.ogg", 56.25],
}
const GAP := {kill = 0.045, kill_big = 0.045, gem = 0.03, hit = 0.2}   # as on Android
const DEFAULT_GAP := 0.07

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}
var _music: AudioStreamPlayer
var _song := ""
var _duck := 1.0
var _gem_combo := 0
var _gem_t := -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func play(name: String, pitch := 1.0) -> void:
	if not SFX.has(name):
		return
	var t := _now()
	if t - float(_last.get(name, -1.0)) < float(GAP.get(name, DEFAULT_GAP)):
		return
	_last[name] = t
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = SFX[name]
	p.pitch_scale = pitch
	p.volume_db = CFG.sound.sfx_db
	p.play()


## Gem pickup: quick pickups climb the scale, like the Android game.
func gem() -> void:
	var t := _now()
	_gem_combo = mini(_gem_combo + 1, 12) if t - _gem_t < 0.35 else 0
	_gem_t = t
	play("gem", pow(2.0, _gem_combo / 12.0))


func music(id: String) -> void:
	if id == _song:
		return
	_song = id
	if id == "" or not SONGS.has(id):
		_music.stop()
		return
	var s := load(SONGS[id][0]) as AudioStreamOggVorbis
	s.loop = true
	s.loop_offset = SONGS[id][1]
	_music.stream = s
	_music.play()


func duck(level: float) -> void:
	_duck = level


func _process(delta: float) -> void:
	var want: float = CFG.sound.music_db + linear_to_db(maxf(0.001, _duck))
	_music.volume_db = lerpf(_music.volume_db, want, minf(1.0, delta * 8.0))
