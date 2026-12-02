## Three pictures of the dev book at work (hand-in evidence, needs a window):
##   godot --path . res://dev/tools/dev_book_shot.tscn -- --out=<dir> [--jump=<id>]
## 1 a jump landing, 2 the book's pages over it, 3 after travelling to a
## whorl stone from the Places page, 4 a spawned wolf with frame stats on
## (she can't be hurt). Prints DEV_SHOT <file> for each.
extends Node

var out_dir := "user://dev_shots"
var jump_id := &"first_dinner"
var dev: DevMode


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--jump="):
			jump_id = StringName(arg.trim_prefix("--jump="))
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _run() -> void:
	dev = get_node(^"/root/DevHook/DevMode") as DevMode
	var jumper := StoryJumper.new()
	dev.add_child(jumper)
	# Built beside this node, then made the current scene (as a book jump makes
	# it), so this driver lives on.
	jumper.open(StoryJumper.table().get_jump(jump_id), false, get_tree().root)
	get_tree().current_scene = jumper.game
	while not jumper.is_placed:
		await get_tree().process_frame
	await get_tree().create_timer(6.0).timeout
	await _shot("1_jump_landing")
	dev.current = DevMode.jump_arg(jump_id, false)
	dev.toggle_book()
	await get_tree().create_timer(1.0, true).timeout
	await _shot("2_dev_book_story")
	dev.book.show_page(1)
	await get_tree().create_timer(0.5, true).timeout
	await _shot("2b_dev_book_places")
	for i in range(3, dev.book.pages.size()):
		dev.book.show_page(i)
		await get_tree().create_timer(0.5, true).timeout
		await _shot("2%s_dev_book_%s" % ["abcdefgh"[i - 1], String(dev.book.pages[i].name).to_lower()])
	var stone := DevPlaces.stones()[0]
	for s in DevPlaces.stones():
		if s.id == &"heron_stones":
			stone = s
	dev.book.close()
	var places := DevPlaces.new()
	dev.add_child(places)
	places.go_to_stone(stone)
	await places.arrived
	await get_tree().create_timer(6.0).timeout
	await _shot("3_travel_%s" % stone.id)
	DevCreatures.spawn(get_tree(), "res://creatures/wolves/wolf.tscn")
	dev.cheats().set_unhurt(true)
	dev.cheats().set_overlay(true)
	await get_tree().create_timer(3.0).timeout
	await _shot("4_wolf_with_frame_stats")
	get_tree().quit(0)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [out_dir, name]
	get_viewport().get_texture().get_image().save_png(path)
	print("DEV_SHOT %s" % path)
