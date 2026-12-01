## Plays a FilmScript in real time: its score, its words and its beats.
##
## One FilmPlayer lives under the scene tree's root while a film plays, so a
## film can run across a scene change (the opening film does). A director
## script listens to `beat` and moves cameras and sets; the player only keeps
## time, shows lines, plays the score and the voice and holds the frame:
## - StoryControl is held at NONE for the whole film (re-asserted every frame,
##   so a story moment ending underneath can't hand control back early), and
##   released at the end.
## - EventBus.scene_space_started/finished(&"film_<id>") bracket the film, so
##   the dialogue, guidance and celebration layers stay quiet, and the HUD
##   hides (UiMode.FILM).
## - Skippable (FilmSkip). Paused with the tree (the pause menu).
## - The script's seen_flag (a fact.* flag, never a phase deed) is written on
##   every way out: finished, skipped, or freed early.
## A film's voice (FilmScript.voice) plays beside the score from 0:00.
## Time is the wall clock, pulled onto the voice's (else the score's) playback
## position when the audio device advances it, so lines and cuts land on her
## words. Films never play headless unless a test opts in.
## Contract: docs/contracts/film.md.
class_name FilmPlayer
extends Node

signal beat(beat_name: StringName)
signal line_shown(line: FilmLine)
signal finished(skipped: bool)

const NODE_NAME := &"FilmPlayer"
const BANK := "res://data/audio/act1_sound_bank.tres"
const LAYER_INSERT := UiLayers.FILM
const LAYER_VEIL := UiLayers.FILM + 3
const LAYER_TEXT := UiLayers.FILM + 4

## Tests set this to play films headless.
static var headless_opt_in := false

var data: FilmScript
var time: float = 0.0
var playing: bool = false
var skipped: bool = false
var ended: bool = false
var veil: ColorRect
var skip_control: FilmSkip
var music: AudioStreamPlayer
## The film's voice (FilmScript.voice), started, paused, sought and faded with the score.
var voice: AudioStreamPlayer

var _veil_layer: CanvasLayer
var _text_layer: CanvasLayer
var _next_line: int = 0
var _next_beat: int = 0
var _last_usec: int = 0
var _audio_started: bool = false
var _last_pos: float = -1.0
var _veil_tween: Tween


## True where films may play: a real display, or a test that opted in.
static func can_play() -> bool:
	return headless_opt_in or DisplayServer.get_name() != "headless"


## The film playing now, if any.
static func current(tree: SceneTree) -> FilmPlayer:
	return tree.root.get_node_or_null(NodePath(String(NODE_NAME))) as FilmPlayer


## Starts `film` under the root. Null when films can't play here or another
## film is still running.
static func start(tree: SceneTree, film: FilmScript) -> FilmPlayer:
	if film == null or not can_play() or current(tree) != null:
		return null
	var p := FilmPlayer.new()
	p.name = NODE_NAME
	p.data = film
	tree.root.add_child(p)
	return p


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_veil_layer = _layer(LAYER_VEIL, "FilmVeil")
	veil = ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color(0, 0, 0, 0)
	_veil_layer.add_child(veil)
	_text_layer = _layer(LAYER_TEXT, "FilmText")
	skip_control = FilmSkip.new()
	skip_control.skip.connect(skip)
	_text_layer.add_child(skip_control)
	music = AudioStreamPlayer.new()
	music.name = "Score"
	music.process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index(GameSettings.MUSIC_BUS) != -1:
		music.bus = GameSettings.MUSIC_BUS
	music.add_to_group(GameSettings.MUSIC_GROUP)
	add_child(music)
	voice = AudioStreamPlayer.new()
	voice.name = "Voice"
	voice.process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index(GameSettings.SOUND_BUS) != -1:
		voice.bus = GameSettings.SOUND_BUS
	voice.stream = data.voice
	add_child(voice)
	_load_score()
	playing = true
	_last_usec = Time.get_ticks_usec()
	StoryControl.hold(self, StoryControl.Mode.NONE)
	add_to_group(&"story_space_live")
	set_meta(&"story_space_id", space_id())
	EventBus.scene_space_started.emit(space_id())
	if data.bars > 0.0:
		Cine.of(get_tree()).bars_to(data.bars, 1.0)


func _layer(layer: int, layer_name: String) -> CanvasLayer:
	var l := CanvasLayer.new()
	l.name = layer_name
	l.layer = layer
	add_child(l)
	return l


func space_id() -> StringName:
	return StringName("film_%s" % data.id)


func _load_score() -> void:
	if data.music_cue == &"" or not ResourceLoader.exists(BANK):
		return
	var bank := load(BANK) as SoundBank
	var c := bank.cue(data.music_cue) if bank else null
	if c == null or c.streams.is_empty():
		return
	music.stream = c.streams[0]
	music.volume_db = c.volume_db


## Keeps the film's input ahead of the scene's own (the pause menu): the
## latest root child hears input first.
func take_input_lead() -> void:
	if get_parent():
		get_parent().move_child(self, -1)


func _input(event: InputEvent) -> void:
	if not playing:
		return
	if FilmSkip.is_skip_press(event):
		skip_control.press()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var dt := minf(float(now - _last_usec) / 1000000.0, 0.1)
	_last_usec = now
	if not playing:
		return
	var paused := get_tree().paused
	music.stream_paused = paused
	voice.stream_paused = paused
	if paused:
		return
	if StoryControl.mode != StoryControl.Mode.NONE:
		StoryControl.hold(self, StoryControl.Mode.NONE)
	if not _audio_started and (music.stream != null or voice.stream != null):
		_audio_started = true
		_play_audio(time)
	time += dt
	# Follow the voice (else the score) where it really advances (a real audio
	# device): lines and cuts land on her words. The Dummy driver (tests, Mac
	# probes) may not advance it, so the wall clock carries the film there.
	var clock := voice if voice.stream != null and voice.playing else music
	if _audio_started and clock.playing:
		var pos := clock.get_playback_position()
		if pos != _last_pos and pos > 0.0:
			var heard := pos + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
			time = heard if absf(heard - time) > 0.25 else lerpf(time, heard, 0.2)
		_last_pos = pos
	_fire_until(time)
	if time >= data.length:
		_finish(false)


## Fires every line and beat up to `t`, in order.
func _fire_until(t: float) -> void:
	while _next_beat < data.beats.size() and data.beats[_next_beat].at <= t:
		var b := data.beats[_next_beat]
		_next_beat += 1
		_fact(b.name)
		beat.emit(b.name)
	while _next_line < data.lines.size() and data.lines[_next_line].at <= t:
		var l := data.lines[_next_line]
		_next_line += 1
		if t - l.at < l.hold:
			# Narration is told; a speaker's line is said, under their name.
			LinePresenter.of(get_tree()).say(
					LinePresenter.Voice.TOLD if l.speaker == &"" else LinePresenter.Voice.SAID,
					String(l.speaker).capitalize(), l.text, self, l.hold - (t - l.at))
			line_shown.emit(l)


## Jumps to `t` (probes, tests): every beat before it fires, in order.
func seek(t: float) -> void:
	time = t
	_fire_until(t)
	if _audio_started:
		_play_audio(t)


## Starts the score and the voice together at `t` (both files start with the film).
func _play_audio(t: float) -> void:
	if music.stream != null:
		music.play(t)
	if voice.stream != null and t < voice.stream.get_length():
		voice.play(t)
	else:
		voice.stop()


## Fades the veil (a full-screen colour above the picture, under the words).
func veil_to(alpha: float, seconds: float, color: Color = Color.BLACK) -> void:
	if _veil_tween:
		_veil_tween.kill()
	veil.color = Color(color, veil.color.a)
	if seconds <= 0.0:
		veil.color.a = alpha
		return
	_veil_tween = create_tween()
	_veil_tween.tween_property(veil, ^"color:a", alpha, seconds)


func skip() -> void:
	if not playing:
		return
	skipped = true
	_finish(true)


func _finish(was_skipped: bool) -> void:
	if ended:
		return
	ended = true
	playing = false
	_mark_seen()
	if was_skipped:
		var fade := create_tween()
		fade.tween_property(music, ^"volume_db", -40.0, 1.0)
		fade.tween_callback(music.stop)
		# Her words go quicker than the music.
		var hush := create_tween()
		hush.tween_property(voice, ^"volume_db", -40.0, 0.4)
		hush.tween_callback(voice.stop)
	LinePresenter.of(get_tree()).clear()
	if data.bars > 0.0:
		Cine.of(get_tree()).bars_to(0.0, 1.2)
	StoryControl.release(self)
	EventBus.scene_space_finished.emit(space_id())
	finished.emit(was_skipped)
	var out := create_tween()
	out.tween_interval(1.4 if was_skipped else 0.6)
	out.tween_callback(queue_free)


## A beat named "fact.<x>" also writes that fact when it fires: the story
## moment playing the film waits on it to raise its deed at the right frame.
static func _fact(beat_name: StringName) -> void:
	var f := String(beat_name)
	if f.begins_with("fact.") and not WorldState.has_flag(f):
		WorldState.set_flag(f, true)


## Every fact the film writes, in order, ending with its seen flag. Used when
## the film can't play (headless) or ends early, so the story never waits.
static func facts_of(film: FilmScript) -> PackedStringArray:
	var out := PackedStringArray()
	for b in film.beats:
		if String(b.name).begins_with("fact."):
			out.append(String(b.name))
	if film.seen_flag != "":
		out.append(film.seen_flag)
	return out


func _mark_seen() -> void:
	# Skipped or cut short: the facts it never reached are still written.
	for f in facts_of(data):
		if not WorldState.has_flag(f):
			WorldState.set_flag(f, true)


func _exit_tree() -> void:
	# Freed early (a scene change, a test): still never leave the story waiting.
	if not ended:
		ended = true
		playing = false
		_mark_seen()
		StoryControl.release(self)
		EventBus.scene_space_finished.emit(space_id())
		finished.emit(true)
