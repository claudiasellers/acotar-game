## Contract test for dev mode's book, relaunch and checkpoints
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


func test_book_has_its_six_pages_without_a_game() -> void:
	dev.toggle_book()
	var names := dev.book.pages.map(func(p: Control) -> String: return p.name)
	assert_eq(names, ["Story", "Places", "Checkpoints", "Flags", "Feyre", "World"])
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
