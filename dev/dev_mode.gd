## Dev mode, debug builds only (started by core/dev_hook.gd; a release export
## has no dev/ folder). F1 opens the dev book anywhere, over the title or the
## game.
##
## A story jump or a checkpoint never reuses the running program: it starts a
## fresh one with what to open on its command line (--dev-jump=<id>[:after] or
## --dev-checkpoint=<name>) and quits, the way New Game over a story does
## (title_screen.gd, T144). Every jump therefore starts from nothing, so
## jumping A, then B, then A again leaves exactly what one jump to A leaves.
class_name DevMode
extends Node

const JUMP_ARG := "--dev-jump="
const CHECKPOINT_ARG := "--dev-checkpoint="
const AFTER := ":after"
const OPEN_KEY := KEY_F1

## What this program was started to open ("" for a plain launch): Restart opens it again.
var current: String = ""
var book: DevBook
var jumper: StoryJumper
var _cheats: DevCheats
## Starts the fresh program and quits this one (tests swap it).
var relaunch: Callable = func(args: PackedStringArray) -> void:
	OS.create_instance(args)
	get_tree().quit()


func _ready() -> void:
	name = "DevMode"
	process_mode = Node.PROCESS_MODE_ALWAYS
	current = run_arg(OS.get_cmdline_user_args())
	if current != "":
		_open_run.call_deferred(current)


static func run_arg(args: PackedStringArray) -> String:
	for arg in args:
		if arg.begins_with(JUMP_ARG) or arg.begins_with(CHECKPOINT_ARG):
			return arg
	return ""


static func jump_arg(id: StringName, after: bool) -> String:
	return JUMP_ARG + String(id) + (AFTER if after else "")


## The fresh program's arguments: this project (an editor's engine finds no
## game in "/") and what it should open.
static func relaunch_args(arg: String) -> PackedStringArray:
	var args := PackedStringArray()
	if not OS.has_feature("template"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--", arg])
	return args


## A short line for the book: what this run was opened as.
func describe_current() -> String:
	if current.begins_with(JUMP_ARG):
		var spec := current.trim_prefix(JUMP_ARG)
		var row := StoryJumper.table().get_jump(StringName(spec.trim_suffix(AFTER)))
		if row:
			return "%s, %s" % [row.title, "just after" if spec.ends_with(AFTER) else "just before"]
	elif current.begins_with(CHECKPOINT_ARG):
		return "Checkpoint \"%s\"" % current.trim_prefix(CHECKPOINT_ARG)
	return ""


func jump_to(id: StringName, after: bool) -> void:
	_release_cheats()
	relaunch.call(relaunch_args(jump_arg(id, after)))


func load_checkpoint(checkpoint: String) -> void:
	_release_cheats()
	relaunch.call(relaunch_args(CHECKPOINT_ARG + checkpoint))


func restart() -> void:
	if current != "":
		_release_cheats()
		relaunch.call(relaunch_args(current))


## The cheats, made the first time one is touched.
func cheats() -> DevCheats:
	if not has_cheats():
		_cheats = DevCheats.new()
		add_child(_cheats)
	return _cheats


func has_cheats() -> bool:
	return is_instance_valid(_cheats)


func _release_cheats() -> void:
	if has_cheats():
		_cheats.release()


func toggle_book() -> void:
	if book and is_instance_valid(book):
		book.close()
		book = null
	else:
		book = DevBook.new(self)
		add_child(book)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == OPEN_KEY:
		toggle_book()
		get_viewport().set_input_as_handled()


func _open_run(arg: String) -> void:
	if arg.begins_with(JUMP_ARG):
		var spec := arg.trim_prefix(JUMP_ARG)
		var row := StoryJumper.table().get_jump(StringName(spec.trim_suffix(AFTER)))
		if row == null:
			push_error("DevMode: no story jump '%s'" % spec)
			return
		jumper = StoryJumper.new()
		add_child(jumper)
		jumper.open(row, spec.ends_with(AFTER))
	else:
		var err := DevCheckpoints.open(get_tree(), arg.trim_prefix(CHECKPOINT_ARG))
		if err != OK:
			push_error("DevMode: can't open checkpoint '%s' (%s)" % [arg, error_string(err)])
