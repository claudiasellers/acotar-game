## Headless check of one story jump in the real game (dev book, slice 1):
##   tools/mq/godot.sh res://dev/tools/verify_jump.tscn -- --jump=<id> [--after]
## Writes the story and opens the game exactly as the dev book's relaunch does,
## then checks: PhaseManager reached the row's phase on its own, the row's own
## flags are unset (just before) or set (just after), Feyre was placed and is
## standing on ground near her start at the row's hour (the clock runs while
## a far region streams in, so within 0.05 of a day), and is still standing 3 s later.
## Prints DEV_JUMP ok|fail <id> <why>; exit 0 on ok.
extends Node

const PLACE_TIMEOUT := 900.0
const NEAR_METRES := 4.0

var jumper: StoryJumper


func _ready() -> void:
	var id := ""
	var after := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--jump="):
			id = arg.trim_prefix("--jump=")
		elif arg == "--after":
			after = true
	var row := StoryJumper.table().get_jump(StringName(id))
	if row == null:
		return _done(false, id, "no such jump")
	_run.call_deferred(row, after)


func _run(row: StoryJump, after: bool) -> void:
	var t0 := Time.get_ticks_msec()
	jumper = StoryJumper.new()
	add_child(jumper)
	jumper.open(row, after, self)
	if String(PhaseManager.current_phase) != String(row.phase) and not after:
		return _done(false, row.id, "phase %s, table says %s" % [PhaseManager.current_phase, row.phase])
	for flag in row.leaves:
		if WorldState.has_flag(flag) != after:
			return _done(false, row.id, "flag %s is %s" % [flag, WorldState.has_flag(flag)])
	while not jumper.is_placed:
		if (Time.get_ticks_msec() - t0) / 1000.0 > PLACE_TIMEOUT:
			return _done(false, row.id, "never placed (loaded %s)" % [WorldStreamer.loaded_ids()])
		await get_tree().process_frame
	var feyre := jumper.game.get(&"feyre") as CharacterBody3D
	var start := _start_point(row)
	var flat := Vector2(feyre.global_position.x - start.x, feyre.global_position.z - start.z).length()
	# A scene that starts the moment she lands may set her on its own mark
	# (it holds her controls while it does); anything else is a bad landing.
	if flat > NEAR_METRES and StoryControl.mode == StoryControl.Mode.FULL:
		return _done(false, row.id, "placed %.1f m from her start %s (at %s)" % [flat, start, feyre.global_position])
	if absf(Clock.time_of_day - row.time_of_day) > 0.05:
		return _done(false, row.id, "the hour is %.3f, the row says %.3f" % [Clock.time_of_day, row.time_of_day])
	var placed_at := feyre.global_position
	await get_tree().create_timer(3.0).timeout
	if not feyre.is_on_floor() and absf(feyre.velocity.y) > 1.0:
		return _done(false, row.id, "falling at %s (vy %.1f)" % [feyre.global_position, feyre.velocity.y])
	# A scene may take her straight away (a staged walk, a carry): that is it starting.
	_done(true, row.id, "phase %s, placed at %s, %.1f m on after 3 s (control %s), %.0f s" % [
		PhaseManager.current_phase, placed_at, placed_at.distance_to(feyre.global_position),
		StoryControl.Mode.keys()[StoryControl.mode], (Time.get_ticks_msec() - t0) / 1000.0])


func _start_point(row: StoryJump) -> Vector3:
	if row.use_spot:
		return Vector3(row.spot.x, 0.0, row.spot.y)
	var a := StoryJumper.find_anchor(get_tree(), row.anchor)
	return a.global_position if a else Vector3.INF


func _done(ok: bool, id: Variant, why: String) -> void:
	print("DEV_JUMP %s %s %s" % ["ok" if ok else "fail", id, why])
	get_tree().quit(0 if ok else 1)
