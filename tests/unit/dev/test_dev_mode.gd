## Contract test for dev mode's book, relaunch, checkpoints and cheats
## (docs/contracts/dev_mode.md).
extends GutTest

var dev: DevMode
var started: Array[PackedStringArray] = []


func before_each() -> void:
	started.clear()
	dev = DevMode.new()
	dev.relaunch = func(args: PackedStringArray) -> void: started.append(args)
	add_child_autofree(dev)


func after_each() -> void:
	TimeScale.reset()
	GameSettings.pending_load_slot = ""
	DevCheckpoints.remove("gut_checkpoint")


func test_run_arg_is_read_from_the_command_line() -> void:
	assert_eq(DevMode.run_arg(PackedStringArray(["--x", "--dev-jump=naga:after"])), "--dev-jump=naga:after")
	assert_eq(DevMode.run_arg(PackedStringArray(["--dev-checkpoint=a"])), "--dev-checkpoint=a")
	assert_eq(DevMode.run_arg(PackedStringArray(["--new-story=slot_1"])), "")


func test_a_jump_starts_a_fresh_program() -> void:
	dev.jump_to(&"naga", true)
	assert_eq(started.size(), 1, "one fresh program")
	var args := started[0]
	assert_eq(args[args.size() - 1], "--dev-jump=naga:after", "told what to open")
	assert_eq(args[args.size() - 2], "--", "as a user argument")


func test_restart_opens_the_same_run_again() -> void:
	dev.restart()
	assert_eq(started.size(), 0, "a plain launch has nothing to restart")
	dev.current = DevMode.jump_arg(&"bite", false)
	dev.restart()
	assert_eq(started[0][started[0].size() - 1], "--dev-jump=bite")
	assert_string_contains(dev.describe_current(), "The bite")


func test_book_lists_every_scene_and_closes() -> void:
	dev.toggle_book()
	var book := dev.book
	assert_true(ScreenStack.has(book), "the book is a screen on the stack")
	var befores := book.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b.text == "Just before")
	assert_eq(befores.size(), StoryJumper.table().jumps.size(), "one row per scene")
	dev.toggle_book()
	assert_false(ScreenStack.has(book), "F1 again closes it")


func test_checkpoint_round_trip() -> void:
	assert_eq(DevCheckpoints.save("gut_checkpoint"), OK)
	var names := DevCheckpoints.list().map(func(c: Dictionary) -> String: return c.name)
	assert_has(names, "gut_checkpoint")
	assert_eq(DevCheckpoints.stage("gut_checkpoint"), OK)
	assert_eq(GameSettings.pending_load_slot, DevCheckpoints.SLOT, "loads through Continue, from its own slot")
	assert_false(SaveSystem.SLOTS.has(DevCheckpoints.SLOT), "never one of the owner's slots")
	assert_eq(DevCheckpoints.stage("not_there"), ERR_FILE_NOT_FOUND)


func test_book_has_its_eight_pages_without_a_game() -> void:
	dev.toggle_book()
	var names := dev.book.pages.map(func(p: Control) -> String: return p.name)
	assert_eq(names, ["Story", "Places", "Checkpoints", "Flags", "Feyre", "World", "Cheats", "Creatures"])
	assert_false(dev.has_cheats(), "opening the book builds no cheats")
	dev.toggle_book()


func test_world_page_only_moves_time_forward() -> void:
	assert_almost_eq(DevWorldPage.seconds_until(0.9, 0.27), 0.37 * Clock.DAY_LENGTH_SECONDS, 0.01)
	assert_almost_eq(DevWorldPage.seconds_until(0.27, 0.5), 0.23 * Clock.DAY_LENGTH_SECONDS, 0.01)


func test_every_item_can_be_given() -> void:
	var rows := DevFeyrePage.item_rows()
	var ids := {}
	for r in rows:
		ids[r.id] = true
	assert_gt(rows.size(), 100, "every item and ingredient is listed")
	assert_eq(ids.size(), rows.size(), "each once")


func test_flag_edits_go_through_world_state() -> void:
	var seen: Array[String] = []
	var on_deed := func(flag: String) -> void: seen.append(flag)
	EventBus.deed_performed.connect(on_deed)
	dev.toggle_book()
	var page := DevFlagsPage.new()
	page.book = dev.book
	var built := page._build()
	page._write("gut_dev_deed", true)
	page._write("fact.gut_dev_fact", false)
	assert_true(WorldState.has_flag("gut_dev_deed"))
	assert_eq(seen, ["gut_dev_deed"], "a deed is raised as a deed, a fact is only set")
	page._clear("gut_dev_deed")
	assert_false(WorldState.has_flag("gut_dev_deed"))
	EventBus.deed_performed.disconnect(on_deed)
	built.free()
	WorldState.clear()
	dev.toggle_book()


func test_cheats_are_built_on_first_touch_and_idle_when_off() -> void:
	var cheats := dev.cheats()
	assert_true(dev.has_cheats())
	assert_same(dev.cheats(), cheats, "one cheats node per session")
	assert_false(cheats.is_physics_processing(), "nothing runs while every cheat is off")
	cheats.set_unhurt(true)
	assert_true(cheats.is_physics_processing(), "can't be hurt keeps her iframes up each frame")
	cheats.set_unhurt(false)
	assert_false(cheats.is_physics_processing())
	cheats.set_flying(true)
	assert_false(cheats.flying, "no flying without Feyre")


func test_slow_motion_and_perf_overlay_switch_off_cleanly() -> void:
	DevCheats.set_game_speed(0.25)
	assert_almost_eq(Engine.time_scale, 0.25, 0.001, "slow motion through TimeScale")
	assert_true(TimeScale.is_requested(DevCheats.TIME_ID))
	DevCheats.set_game_speed(1.0)
	assert_false(TimeScale.is_requested(DevCheats.TIME_ID), "x1 lets go")
	assert_eq(Engine.time_scale, 1.0)
	var cheats := dev.cheats()
	assert_false(cheats.has_overlay(), "frame stats are off until asked for")
	cheats.set_overlay(true)
	assert_true(cheats.has_overlay())
	assert_string_contains(cheats.overlay.text.get_parsed_text(), "Draw calls")
	cheats.set_overlay(false)
	assert_false(cheats.has_overlay())


func test_freeze_holds_creatures_and_lets_them_go() -> void:
	var c := _hare()
	add_child_autofree(c)
	dev.cheats().set_frozen(true)
	assert_eq(c.process_mode, Node.PROCESS_MODE_DISABLED)
	var late := _hare()
	add_child_autofree(late)
	await get_tree().process_frame
	assert_eq(late.process_mode, Node.PROCESS_MODE_DISABLED, "a creature arriving while frozen freezes too")
	dev.cheats().set_frozen(false)
	assert_eq(c.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_eq(late.process_mode, Node.PROCESS_MODE_INHERIT)


func test_every_listed_creature_is_a_scene() -> void:
	var rows := DevCreatures.scenes()
	assert_gt(rows.size(), 20, "wolves, hostiles, fae, prey and wildlife are listed")
	for row in rows:
		assert_true(ResourceLoader.exists(row.path, "PackedScene"), row.path)


func _hare() -> Creature:
	var c := Creature.new()
	c.data = load("res://data/creatures/hare.tres")
	return c


func test_freeing_cheats_puts_game_speed_back() -> void:
	var cheats := dev.cheats()
	DevCheats.set_game_speed(0.25)
	cheats.set_overlay(true)
	cheats.free()
	assert_eq(Engine.time_scale, 1.0, "slow motion doesn't outlive the cheats")
	assert_false(dev.has_cheats())


func test_a_jump_puts_game_speed_back_first() -> void:
	dev.cheats()
	DevCheats.set_game_speed(0.25)
	dev.jump_to(&"naga", false)
	assert_eq(Engine.time_scale, 1.0, "reset before the relaunch")
