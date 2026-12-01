## Contract test for the sound lane (L15): the bank covers every Act I space
## and deed, files stay small, and the director answers the events other lanes
## already emit (docs/contracts/audio.md).
extends GutTest

const ACT1_SPACES: Array[StringName] = [&"cottage", &"cottage_interior", &"hunting_forest",
	&"village", &"wall_seam", &"workshop", &"border_woods"]
## Every cue the director plays by name.
const DIRECTOR_CUES: Array[StringName] = [&"amb_dread", &"foot_snow", &"foot_wood", &"foot_grass",
	&"foot_jump", &"foot_land_snow", &"bow_draw", &"bow_release", &"bow_whoosh", &"bow_hit_flesh",
	&"bow_hit_wood", &"bow_hit_snow", &"bow_break", &"wolf_seize", &"wolf_bark_pain", &"wolf_growl_low",
	&"wolf_death", &"wolf_pack_growl", &"horror_wrong", &"beast_roar", &"beast_bellow_murderers",
	&"beast_bellow_who", &"beast_door_smash", &"beast_snarl", &"beast_claws", &"beast_cottage_rattle",
	&"beast_heartbeat", &"beast_footfall", &"beast_huff", &"beast_snap_arrow", &"ui_hover", &"ui_click",
	&"ui_open", &"ui_close", &"ui_celebrate"]
const MAX_FILE_BYTES := 2 * 1024 * 1024
## Recorded soundtrack tracks (tools/audio/music.py) may run to 5 MB (R15).
const MAX_MUSIC_BYTES := 5 * 1024 * 1024
const SPRING_MUSIC_FLAG := "first_dinner_eaten"

var bank: SoundBank
var director: SoundDirector


func before_each() -> void:
	bank = load(SoundDirector.BANK_PATH) as SoundBank


## Dread moods are held by HudLayout (30 s lapse) and outlive the director;
## left on, they hush the pickup log for the next test in the same engine.
func after_each() -> void:
	EventBus.mood_changed.emit(&"calm", 0.0, 0.0)


func _director() -> SoundDirector:
	director = SoundDirector.new()
	add_child_autofree(director)
	return director


func test_every_cue_has_streams_that_load_and_stay_small() -> void:
	assert_gt(bank.cues.size(), 40)
	for c: SoundCue in bank.cues:
		assert_false(c.streams.is_empty(), "%s has no streams" % c.id)
		for s: AudioStream in c.streams:
			assert_not_null(s, "%s has a missing stream" % c.id)
			if s == null:
				continue
			assert_gt(s.get_length(), 0.05, s.resource_path)
			var f := FileAccess.open(s.resource_path, FileAccess.READ)
			assert_lt(f.get_length(), MAX_MUSIC_BYTES if c.music else MAX_FILE_BYTES, s.resource_path)
			if c.loop:
				assert_true((c.pick() as AudioStreamOggVorbis).loop, "%s should loop" % c.id)


func test_director_cues_exist() -> void:
	for cue_id in DIRECTOR_CUES:
		assert_true(bank.has_cue(cue_id), "missing cue %s" % cue_id)


func test_every_space_has_a_bed_and_music_and_the_arrival_waits() -> void:
	for space in ACT1_SPACES:
		assert_true(bank.has_cue(StringName(bank.space_beds.get(space, &""))), "no bed for %s" % space)
	for space in bank.space_beds:
		if space == &"wall_seam":
			continue
		assert_true(bank.has_cue(StringName(bank.space_music.get(space, &""))), "no music for %s" % space)
	assert_false(bank.space_music.has(&"wall_seam"))
	for space in [&"border_woods", &"manor_estate", &"fae_village", &"suriel_glade"]:
		assert_eq(bank.space_music_after.get(space, ""), SPRING_MUSIC_FLAG,
			"canon: the Spring Court arrival has no music (%s)" % space)
	for space in [&"cottage", &"hunting_forest", &"village"]:
		assert_false(bank.space_music_after.has(space), "the human realm plays from the start")
	assert_eq(bank.space_surfaces.get(&"cottage_interior"), &"wood")
	assert_eq(bank.space_surfaces.get(&"border_woods"), &"grass")


func test_footsteps_follow_distance_and_stop_in_the_air() -> void:
	var cadence := FootstepCadence.new()
	var steps := 0
	for i in 100:  # 10 m at walking pace
		steps += int(cadence.advance(0.1, 1.6, true))
	assert_between(steps, 11, 14)
	var air := 0
	for i in 100:
		air += int(cadence.advance(0.1, 1.6, false))
	assert_eq(air, 0)
	assert_lt(10.0 / FootstepCadence.stride_length(10.0), 10.0 / FootstepCadence.stride_length(1.6))


func test_space_falls_back_to_the_map_without_regions() -> void:
	var d := _director()
	assert_eq(d.space_at(Vector3(0, 0, 900)), &"border_woods")
	assert_eq(d.space_at(Vector3(0, 0, 2000)), &"hunting_forest")


func test_space_change_swaps_bed_and_music() -> void:
	var d := _director()
	d._set_space(&"village")
	assert_eq(d._bed_cue, &"amb_village")
	assert_eq(d._music_cue, &"music_village")
	d._set_space(&"border_woods")
	assert_eq(d._bed_cue, &"amb_spring_arrival")
	assert_eq(d._music_cue, &"", "the arrival is hushed")
	assert_eq(d.surface, &"grass")


func test_the_court_music_begins_after_the_first_dinner() -> void:
	WorldState.set_flag(SPRING_MUSIC_FLAG, false)
	var d := _director()
	d._set_space(&"manor_estate")
	assert_eq(d._music_cue, &"")
	WorldState.set_flag(SPRING_MUSIC_FLAG, true)
	assert_eq(d._music_cue, &"music_manor_estate", "the deed's flag brings the music in")
	d._set_space(&"suriel_glade")
	assert_eq(d._music_cue, &"music_suriel_glade")
	WorldState.set_flag(SPRING_MUSIC_FLAG, false)


func test_the_horror_layer_rises_only_with_real_dread() -> void:
	var d := _director()
	assert_true(bank.has_cue(bank.dread_music))
	assert_true(bank.cue(bank.dread_music).music)
	EventBus.scene_space_started.emit(&"test_space")
	EventBus.mood_changed.emit(&"dread", 0.2, 0.05)
	await wait_seconds(0.2)
	assert_eq(d._dread_music.volume_db, SoundDirector.SILENT_DB, "low unease stays near-silent")
	EventBus.mood_changed.emit(&"dread", 1.0, 0.05)
	await wait_seconds(0.2)
	assert_gt(d._dread_music.volume_db, SoundDirector.SILENT_DB + 30.0, "a real threat brings the strings")
	EventBus.scene_space_finished.emit(&"test_space")


func test_a_story_score_holds_the_space_music() -> void:
	var d := _director()
	SoundDirector.cue(&"music_spring_estate")
	await wait_seconds(1.7)
	assert_almost_eq(d.score_hold, 1.0, 0.05)
	SoundDirector.stop_cue(&"music_spring_estate", 0.05)
	await wait_seconds(3.3)
	assert_almost_eq(d.score_hold, 0.0, 0.05, "the space music returns after the score")


func test_dread_silences_the_world_and_calm_brings_it_back() -> void:
	var d := _director()
	d._set_space(&"hunting_forest")
	EventBus.scene_space_started.emit(&"test_space")
	EventBus.mood_changed.emit(&"dread", 1.0, 0.05)
	await wait_seconds(0.2)
	assert_almost_eq(d.dread, 1.0, 0.01)
	assert_false(d.played.has(&"horror_wrong"), "story scenes bring their own horror")
	EventBus.mood_changed.emit(&"calm", 0.0, 0.05)
	await wait_seconds(0.2)
	assert_almost_eq(d.dread, 0.0, 0.01)
	EventBus.scene_space_finished.emit(&"test_space")


func test_roaming_dread_ends_on_the_wrong_sound() -> void:
	var d := _director()
	EventBus.mood_changed.emit(&"dread", 0.8, 0.05)
	assert_eq(int(d.played.get(&"horror_wrong", 0)), 1)


func test_the_beast_and_the_wolf_answer_story_cues() -> void:
	var d := _director()
	EventBus.story_actor_cue.emit(&"tamlin_beast", &"enter")
	EventBus.story_actor_cue.emit(&"tamlin_beast", &"enter")
	assert_eq(int(d.played.get(&"beast_door_smash", 0)), 1, "one door, however many announce it")
	EventBus.story_actor_cue.emit(&"tamlin_beast", &"accuse")
	assert_eq(int(d.played.get(&"beast_bellow_murderers", 0)), 1)
	EventBus.story_actor_cue.emit(&"great_wolf", &"seize_doe")
	EventBus.creature_hit.emit(&"w1", &"great_wolf", &"arrow_ash", &"side")
	EventBus.creature_killed.emit(&"w1", &"great_wolf", &"arrow", Vector3.ZERO)
	for cue_id in [&"wolf_seize", &"wolf_bark_pain", &"wolf_death"]:
		assert_eq(int(d.played.get(cue_id, 0)), 1, cue_id)
	assert_lt(d.dread, 0.5, "canon: the snow falls again after the first arrow")


func test_celebrations_chime_once() -> void:
	var d := _director()
	EventBus.celebration_requested.emit(&"deed", Vector3.ZERO)
	EventBus.celebration_requested.emit(&"deed", Vector3.ZERO)
	assert_eq(int(d.played.get(&"ui_celebrate", 0)), 1)


func test_buttons_sound_without_knowing_about_sound() -> void:
	var d := _director()
	var button := Button.new()
	add_child_autofree(button)
	button.pressed.emit()
	assert_eq(int(d.played.get(&"ui_click", 0)), 1)
	var quiet := Button.new()
	quiet.set_meta(&"silent", true)
	add_child_autofree(quiet)
	quiet.pressed.emit()
	assert_eq(int(d.played.get(&"ui_click", 0)), 1)


func test_arrow_impacts_by_what_they_hit() -> void:
	var tree := StaticBody3D.new()
	var beast := Node3D.new()
	beast.add_to_group(&"creature")
	var ground := Node3D.new()
	assert_eq(SoundDirector.arrow_hit_cue(tree, &"snow"), &"bow_hit_wood")
	assert_eq(SoundDirector.arrow_hit_cue(beast, &"snow"), &"bow_hit_flesh")
	assert_eq(SoundDirector.arrow_hit_cue(ground, &"snow"), &"bow_hit_snow")
	for n in [tree, beast, ground]:
		n.free()


func test_feyre_gets_feet_and_a_bow_voice_when_she_enters() -> void:
	var d := _director()
	var feyre := (load("res://characters/feyre/feyre.tscn") as PackedScene).instantiate() as Feyre
	add_child_autofree(feyre)
	await wait_physics_frames(3)
	assert_eq(d._feyre, feyre)
	assert_not_null(d._feet)
	assert_true(feyre.arrow_fired.is_connected(d._on_arrow_fired))
	assert_true(feyre.jump_motor.landed.is_connected(d._on_landed))


func test_the_suriel_screams_once_when_snared_and_the_snare_holds_it() -> void:
	var d := _director()
	EventBus.story_actor_cue.emit(&"suriel", &"stalk")
	EventBus.story_actor_cue.emit(&"suriel", &"snared")
	EventBus.story_actor_cue.emit(&"suriel", &"caught")
	assert_eq(int(d.played.get(&"suriel_sniff", 0)), 1)
	assert_eq(int(d.played.get(&"suriel_scream", 0)), 1, "one scream, however many announce it")
	assert_true(d._loops.has(&"snare_creak"))
	EventBus.journal_entry_added.emit(&"fact.suriel_home")
	assert_eq(int(d.played.get(&"suriel_voice", 0)), 1)
	EventBus.story_actor_cue.emit(&"suriel", &"freed")
	assert_false(d._loops.has(&"snare_creak"))
	assert_eq(int(d.played.get(&"snare_release", 0)), 1)


func test_the_naga_hiss_strike_hurt_and_die() -> void:
	var d := _director()
	EventBus.story_actor_cue.emit(&"naga_2", &"attack")
	EventBus.story_actor_cue.emit(&"naga_3", &"flee")
	EventBus.creature_hit.emit(&"naga_2", &"naga", &"knife", &"body")
	EventBus.creature_killed.emit(&"naga_2", &"naga", &"knife", Vector3.ZERO)
	EventBus.story_actor_cue.emit(&"tamlin", &"tears_a_throat")
	for cue_id in [&"naga_attack", &"naga_hiss", &"naga_hurt", &"naga_death", &"tamlin_throat_tear"]:
		assert_eq(int(d.played.get(cue_id, 0)), 1, cue_id)


func test_every_horror_cue_exists() -> void:
	for cue_id in [&"suriel_sniff", &"suriel_scream", &"suriel_voice", &"suriel_warning", &"snare_snap",
			&"snare_creak", &"snare_release", &"naga_hiss", &"naga_attack", &"naga_strike", &"naga_hurt",
			&"naga_death", &"tamlin_throat_tear", &"bogge_presence", &"bogge_whisper", &"bogge_passed",
			&"puca_ripple", &"puca_dart"]:
		assert_true(bank.has_cue(cue_id), "missing cue %s" % cue_id)


class FakeDialogue:
	extends Node
	signal line_spoken(line_id: StringName, speaker: StringName, text: String, at: Vector3, inner: bool)


func test_voiced_lines_duck_the_bed_and_music() -> void:
	var d := _director()
	var talk := FakeDialogue.new()
	talk.add_to_group(&"dialogue_director")
	add_child_autofree(talk)
	await wait_physics_frames(2)
	assert_true(talk.line_spoken.is_connected(d._on_line_spoken))
	talk.line_spoken.emit(&"no_such_line", &"lucien", "", Vector3.ZERO, false)
	assert_eq(d.voice_duck, 0.0, "no file, no duck")
	d.duck_for_voice(0.3)
	await wait_seconds(0.3)
	assert_gt(d.voice_duck, 0.9)
	await wait_seconds(1.0)
	assert_almost_eq(d.voice_duck, 0.0, 0.01)


func test_eventbus_lines_are_left_alone() -> void:
	var d := _director()
	var stray := FakeDialogue.new()
	add_child_autofree(stray)
	await wait_physics_frames(2)
	assert_false(EventBus.line_spoken.is_connected(d._on_line_spoken), "EventBus has its own shape")
	assert_false(stray.line_spoken.is_connected(d._on_line_spoken), "only group dialogue_director")
	EventBus.line_spoken.emit(&"lucien", "hello", &"calm", 1.0)
	await wait_physics_frames(1)
	assert_eq(d.voice_duck, 0.0)


func test_the_opening_film_score_plays_on_music_and_stops_on_skip() -> void:
	var d := _director()
	var c := bank.cue(&"music_opening_film")
	assert_not_null(c)
	assert_true(c.music)
	var film := load("res://data/film/opening_film.tres") as FilmScript
	assert_almost_eq(c.streams[0].get_length(), film.length, 0.5, "the score runs the film's length (its voice's timeline)")
	SoundDirector.cue(&"music_opening_film")
	var playing := d.get_children().filter(func(p: Node) -> bool: return p.get_meta(&"cue", &"") == &"music_opening_film")
	assert_eq(playing.size(), 1)
	assert_true(playing[0].is_in_group(GameSettings.MUSIC_GROUP))
	SoundDirector.stop_cue(&"music_opening_film", 0.05)
	await wait_seconds(0.2)
	assert_false(is_instance_valid(playing[0]))


func test_films_silence_space_music_and_halve_the_bed() -> void:
	var d := _director()
	EventBus.scene_space_started.emit(&"film_opening")
	await wait_seconds(1.7)
	assert_almost_eq(d.film_hold, 1.0, 0.01)
	EventBus.scene_space_started.emit(&"wolf_kill")
	EventBus.scene_space_finished.emit(&"wolf_kill")
	assert_almost_eq(d.film_hold, 1.0, 0.01, "only film_* spaces hold the music")
	EventBus.scene_space_finished.emit(&"film_opening")
	await wait_seconds(3.2)
	assert_almost_eq(d.film_hold, 0.0, 0.01)


func test_a_film_already_running_when_the_director_arrives_holds_the_music() -> void:
	var film := Node.new()
	film.add_to_group(&"story_space_live")
	film.set_meta(&"story_space_id", &"film_opening")
	add_child_autofree(film)
	var d := _director()
	assert_almost_eq(d.film_hold, 1.0, 0.001, "held from the first frame, no fade-in of region music under the score")
	for p in d._music:
		assert_almost_eq(p.volume_linear, 0.0, 0.01, "no space music audible while the film runs")
	EventBus.scene_space_finished.emit(&"film_opening")
	await wait_seconds(3.2)
	assert_almost_eq(d.film_hold, 0.0, 0.01, "the music comes back after the film hands back")


func test_cutscene_scores_match_the_film_lengths() -> void:
	for spec in [[&"music_film_eyes_open", 76.0], [&"music_film_night_court", 105.0], [&"music_film_silent_manor", 150.0]]:
		var c := bank.cue(spec[0])
		assert_not_null(c, spec[0])
		assert_true(c.music)
		assert_almost_eq(c.streams[0].get_length(), spec[1], 0.5, spec[0])


func test_a_space_freed_unfinished_stops_holding_the_film_duck_and_the_sting() -> void:
	var d := _director()
	var space := Node.new()
	add_child(space)
	space.add_to_group(&"story_space_live")
	space.set_meta(&"story_space_id", &"film_leaky")
	EventBus.scene_space_started.emit(&"film_leaky")
	await wait_seconds(1.7)
	assert_almost_eq(d.film_hold, 1.0, 0.01)
	space.free()
	await wait_seconds(3.4)
	assert_almost_eq(d.film_hold, 0.0, 0.01, "the film duck returns when its node is gone")
	EventBus.mood_changed.emit(&"dread", 0.8, 0.05)
	assert_eq(int(d.played.get(&"horror_wrong", 0)), 1, "the sting plays again after the leak")
