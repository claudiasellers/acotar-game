## Three pictures of the dev book at work (hand-in evidence, needs a window):
##   godot --path . res://dev/tools/dev_book_shot.tscn -- --out=<dir> [--jump=<id>]
## 1 a jump landing, 2 the book's pages over it, 3 after travelling to a
## whorl stone from the Places page. Prints DEV_SHOT <file> for each.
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
	for i in [3, 4, 5]:
		dev.book.show_page(i)
		await get_tree().create_timer(0.5, true).timeout
		await _shot("2%s_dev_book_%s" % [["", "", "", "c", "d", "e"][i], String(dev.book.pages[i].name).to_lower()])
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
	get_tree().quit(0)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [out_dir, name]
	get_viewport().get_texture().get_image().save_png(path)
	print("DEV_SHOT %s" % path)
