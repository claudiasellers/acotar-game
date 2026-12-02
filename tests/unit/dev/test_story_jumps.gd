## Contract test for the dev book's story jumps (docs/contracts/dev_mode.md):
## every row is reachable through the phase ladder from the deeds before it,
## the phase is never set by hand, and jumps never leak into one another.
extends GutTest

var table: StoryJumpTable


func before_each() -> void:
	table = StoryJumper.table()


func after_each() -> void:
	WorldState.clear()
	Gameplay.reset()
	PhaseManager.phase_set = null
	PhaseManager.current_phase = &""
	SaveSystem.autosave_enabled = true
	SaveSystem.begin_new("slot_0")


func test_rows_are_whole_and_unique() -> void:
	var ids := {}
	var regions := {}
	for r in DevPlaces.regions():
		regions[r.id] = true
	assert_eq(table.jumps.size(), 33, "the 33 scenes the owner picked")
	for row in table.jumps:
		assert_false(ids.has(row.id), "%s is listed once" % row.id)
		ids[row.id] = true
		assert_false(row.title.is_empty(), "%s has a title" % row.id)
		assert_true(regions.has(row.region), "%s starts in a real region (%s)" % [row.id, row.region])
		assert_true(row.use_spot or row.anchor != &"", "%s starts at an anchor or a spot" % row.id)


func test_each_jump_reaches_its_phase_through_the_ladder() -> void:
	var order: Array[StringName] = []
	for p in (load("res://data/phases/spring_court_phases.tres") as PhaseSet).phases:
		order.append(p.id)
	var last := -1
	for row in table.jumps:
		StoryJumper.write_story(table, row.id, false)
		assert_eq(PhaseManager.current_phase, row.phase, "%s just before: phase from the deeds" % row.id)
		for flag in row.leaves:
			assert_false(WorldState.has_flag(flag), "%s just before: its own %s is still to do" % [row.id, flag])
		var at := order.find(row.phase)
		assert_true(at >= last, "%s: the story never goes back a phase" % row.id)
		last = at
		StoryJumper.write_story(table, row.id, true)
		for flag in row.leaves:
			assert_true(WorldState.has_flag(flag), "%s just after: %s done" % [row.id, flag])


func test_jumps_do_not_leak() -> void:
	StoryJumper.write_story(table, &"suriel", false)
	var flags := WorldState.all_flags()
	var bag := Gameplay.inventory.count(&"ing_sinew")
	var phase := PhaseManager.current_phase
	StoryJumper.write_story(table, &"carriage", true)
	StoryJumper.write_story(table, &"suriel", false)
	assert_eq(WorldState.all_flags(), flags, "A, B, A: the same flags as A alone")
	assert_eq(Gameplay.inventory.count(&"ing_sinew"), bag, "the same bag")
	assert_eq(PhaseManager.current_phase, phase, "the same phase")


func test_jumped_game_saves_away_from_the_owners_slots() -> void:
	StoryJumper.write_story(table, &"wolf_kill", false)
	assert_false(SaveSystem.SLOTS.has(SaveSystem.active_slot), "a jumped game never saves over a story slot")
	assert_false(SaveSystem.autosave_enabled, "and doesn't autosave")
