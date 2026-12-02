## Headless check of the dev book's Cheats and Creatures pages in the real game:
##   tools/mq/godot.sh res://dev/tools/verify_cheats.tscn [-- --jump=<id>]
## Jumps to a free-roam scene, then checks each cheat through the game's own
## systems: a wolf bite does nothing while she can't be hurt and hurts again
## after; flying lifts her through the air with jump held and she stands again
## when it's switched off; x2 doubles her run speed and x1 puts it back; game speed sets
## the clock through TimeScale; a spawned wolf stands in front of her, freezes, and is
## cleared; every listed creature spawns; the perf overlay shows draw calls and goes away.
## Prints DEV_CHEATS ok|fail <why>; exit 0 on ok.
extends Node

var dev: DevMode
var feyre: CharacterBody3D
var notes: PackedStringArray = []


func _ready() -> void:
	var id := &"halls"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--jump="):
			id = StringName(arg.trim_prefix("--jump="))
	_run.call_deferred(id)


func _run(id: StringName) -> void:
	dev = get_node(^"/root/DevHook/DevMode") as DevMode
	var jumper := StoryJumper.new()
	dev.add_child(jumper)
	jumper.open(StoryJumper.table().get_jump(id), false, get_tree().root)
	get_tree().current_scene = jumper.game
	while not jumper.is_placed:
		await get_tree().process_frame
	await _wait(2.0)
	feyre = DevPlaces.feyre_in(get_tree())
	if feyre == null:
		return _done(false, "no Feyre after the jump")
	if dev.has_cheats():
		return _done(false, "cheats were built before anyone touched them")
	var why := await _unhurt()
	if why == "": why = await _fly()
	if why == "": why = _speed()
	if why == "": why = await _creatures()
	if why == "": why = await _overlay()
	_done(why == "", why if why != "" else "; ".join(notes))


func _unhurt() -> String:
	var v := Vitals.of(feyre)
	var bite := AttackTable.resolve(&"wolf_bite")
	v.rest(true)
	dev.cheats().set_unhurt(true)
	await _wait(0.5)
	var before := v.health
	v.take_hit(&"dev_test", bite)
	if v.health < before:
		return "a bite hurt her while she couldn't be hurt (%.0f -> %.0f)" % [before, v.health]
	dev.cheats().set_unhurt(false)
	await _wait(0.5)
	v.take_hit(&"dev_test", bite)
	if v.health >= before:
		return "a bite did nothing after switching it off"
	notes.append("unhurt ok (bite %.0f after)" % (before - v.health))
	v.rest(true)
	return ""


func _fly() -> String:
	var y0 := feyre.global_position.y
	dev.cheats().set_flying(true)
	Input.action_press(&"jump")
	await _wait(1.0)
	Input.action_release(&"jump")
	var rose := feyre.global_position.y - y0
	if rose < DevCheats.FLY_SPEED * 0.6:
		return "flying rose only %.1f m in 1 s" % rose
	dev.cheats().set_flying(false)
	await _wait(4.0)
	if not feyre.is_physics_processing() or feyre.collision_mask == 0:
		return "walking again didn't give her body back"
	# She lands wherever she was (a roof or an upper floor counts) and stands.
	if not feyre.is_on_floor() and absf(feyre.velocity.y) > 1.0:
		return "still falling 4 s after walking again (vy %.1f)" % feyre.velocity.y
	notes.append("fly ok (rose %.1f m)" % rose)
	return ""


func _speed() -> String:
	var base: float = feyre.get(&"run_speed")
	dev.cheats().set_her_speed(2.0)
	if not is_equal_approx(feyre.get(&"run_speed"), base * 2.0):
		return "x2 gave run speed %s from %s" % [feyre.get(&"run_speed"), base]
	dev.cheats().set_her_speed(1.0)
	if not is_equal_approx(feyre.get(&"run_speed"), base):
		return "x1 didn't put her speed back"
	DevCheats.set_game_speed(0.5)
	var slow := Engine.time_scale
	DevCheats.set_game_speed(1.0)
	if not is_equal_approx(slow, 0.5) or Engine.time_scale != 1.0:
		return "game speed didn't follow the buttons"
	notes.append("speed ok")
	return ""


func _creatures() -> String:
	var wolf := DevCreatures.spawn(get_tree(), "res://creatures/wolves/wolf.tscn")
	if wolf == null:
		return "no wolf spawned"
	var flat := Vector2(wolf.global_position.x - feyre.global_position.x, wolf.global_position.z - feyre.global_position.z).length()
	if absf(flat - DevCreatures.AHEAD) > 1.5:
		return "the wolf landed %.1f m away" % flat
	await _wait(1.0)
	dev.cheats().set_frozen(true)
	var held := wolf.global_position
	await _wait(2.0)
	if wolf.process_mode != Node.PROCESS_MODE_DISABLED or wolf.global_position.distance_to(held) > 0.01:
		return "the wolf kept moving while frozen"
	dev.cheats().set_frozen(false)
	if wolf.process_mode == Node.PROCESS_MODE_DISABLED:
		return "the wolf stayed frozen"
	var near := DevCreatures.near(get_tree()).size()
	var cleared := DevCreatures.clear_near(get_tree())
	await get_tree().process_frame
	if is_instance_valid(wolf) or cleared != near or DevCreatures.near(get_tree()).size() != 0:
		return "clearing left creatures behind"
	var failed: PackedStringArray = []
	for row in DevCreatures.scenes():
		if DevCreatures.spawn(get_tree(), row.path) == null:
			failed.append(row.name)
	await _wait(3.0)
	var every := DevCreatures.clear_near(get_tree(), INF)
	if failed.size() > 0:
		return "couldn't spawn %s" % ", ".join(failed)
	notes.append("creatures ok (all %d listed spawned, cleared %d then %d)" % [DevCreatures.scenes().size(), cleared, every])
	return ""


func _overlay() -> String:
	dev.cheats().set_overlay(true)
	await _wait(0.6)
	var shown := dev.cheats().overlay.text.get_parsed_text()
	if not shown.contains("Draw calls"):
		return "the overlay shows no draw calls: %s" % shown
	dev.cheats().set_overlay(false)
	await get_tree().process_frame
	if dev.cheats().has_overlay():
		return "the overlay stayed up"
	notes.append("overlay ok")
	return ""


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _done(ok: bool, why: String) -> void:
	print("DEV_CHEATS %s %s" % ["ok" if ok else "fail", why])
	get_tree().quit(0 if ok else 1)
