# gate: needs:terrain
# gate: when:systems/audio/*,data/audio/*,audio/music/*,tools/audio/*,systems/settings/*,story/act1/act1_game.gd,story/film/*
## T165 contract: the soundtrack is heard. A new Story's opening has a region
## track playing on the Music bus, unmuted, loud enough to sit over the
## ambience; and every music cue in the bank brings its track to about the film
## scores' level (tools/audio/music.py TARGET_RMS_DB). Before T165 every track
## sat at a flat -9 dB, so the quiet ones played 10-20 dB under the wind and the
## owner heard no music at all.
extends GutTest

const GAME := "res://story/act1/act1_game.tscn"
## tools/audio/music.py TARGET_RMS_DB, with room for the sampled estimate and
## the peak ceiling that holds a few tracks under it.
const TARGET_DB := -22.0
const TOLERANCE_DB := 4.5
## The quietest a playing region track may reach the speakers (track RMS + cue
## + director level + Music bus). The ambience beds sit near -28 dBFS.
const AUDIBLE_DB := -30.0


func _reset() -> void:
	GameSettings.pending_load_slot = ""
	WorldStreamer.track(null)
	WorldStreamer.unload_all()
	WorldState.clear()
	Gameplay.reset()
	StoryControl.release()
	PhaseManager.phase_set = null
	PhaseManager.current_phase = &""


func after_each() -> void:
	_reset()


## RMS in dBFS of a stream, from short slices spread over its whole length.
static func track_rms_db(stream: AudioStream, slices: int = 32, frames: int = 2048) -> float:
	var pb := stream.instantiate_playback()
	var length := stream.get_length()
	var ss := 0.0
	var n := 0
	for i in slices:
		pb.start(length * (i + 0.5) / slices)
		var buf: PackedVector2Array = pb.mix_audio(1.0, frames)
		for v in buf:
			ss += v.x * v.x + v.y * v.y
		n += buf.size() * 2
		pb.stop()
	return linear_to_db(sqrt(ss / maxf(n, 1)))


func test_every_music_cue_reaches_the_score_level() -> void:
	var bank := load(SoundDirector.BANK_PATH) as SoundBank
	var count := 0
	for c: SoundCue in bank.cues:
		if not c.music or String(c.id).begins_with("music_film") or c.id == &"music_opening_film":
			continue
		assert_false(c.streams.is_empty(), "%s has a track" % c.id)
		if c.streams.is_empty():
			continue
		var heard := track_rms_db(c.streams[0]) + c.volume_db
		assert_almost_eq(heard, TARGET_DB, TOLERANCE_DB, "%s plays at %.1f dBFS RMS" % [c.id, heard])
		count += 1
	assert_gt(count, 15, "the region tracks, the solstice dance and the horror layer")


func test_the_opening_plays_region_music_out_loud() -> void:
	_reset()
	var game := (load(GAME) as PackedScene).instantiate()
	add_child_autofree(game)
	var d: SoundDirector = null
	var player: AudioStreamPlayer = null
	var waited := 0.0
	while waited < 30.0:
		await wait_seconds(0.5)
		waited += 0.5
		d = SoundDirector.current
		if d == null:
			continue
		for p in d._music:
			if p.playing and float(p.get_meta(&"level", 0.0)) >= 0.99:
				player = p
		if player:
			break
	assert_not_null(d, "act1_game runs a SoundDirector")
	assert_not_null(player, "a region track has faded in (space %s)" % (d.space if d else &"?"))
	if player == null:
		return
	assert_not_null(player.stream, "it has a real stream")
	assert_eq(player.bus, GameSettings.MUSIC_BUS, "it plays on the Music bus")
	var bus := AudioServer.get_bus_index(player.bus)
	assert_gt(bus, -1, "the Music bus exists")
	assert_false(AudioServer.is_bus_mute(bus), "the Music bus is not muted")
	var bus_db := AudioServer.get_bus_volume_db(bus)
	assert_gt(bus_db, -40.0, "the Music bus is turned up")
	assert_gt(player.volume_db, -40.0, "the player is turned up")
	var heard := track_rms_db(player.stream) + player.volume_db + bus_db
	assert_gt(heard, AUDIBLE_DB, "%s reaches the speakers at %.1f dBFS RMS" % [player.get_meta(&"cue", &""), heard])
