## Named checkpoints for the dev book: the whole game as a save holds it
## (SaveSystem.snapshot), kept in their own folder, never in the owner's slots.
## Opening one goes through the title's Continue path (a load), from a slot of
## its own, so the checkpoint file itself is never written over.
class_name DevCheckpoints
extends RefCounted

const DIR := "user://dev_checkpoints"
## The slot a checkpoint is loaded from; the game saves there while it runs.
const SLOT := "dev_checkpoint"
const GAME_SCENE := "res://story/act1/act1_game.tscn"


static func path_of(checkpoint: String) -> String:
	return "%s/%s.json" % [DIR, checkpoint]


## A name that is safe as a file name, or "" for none left.
static func clean(checkpoint: String) -> String:
	return checkpoint.strip_edges().validate_filename()


static func save(checkpoint: String, from: String = "") -> Error:
	var name := clean(checkpoint)
	if name.is_empty():
		return ERR_INVALID_PARAMETER
	var err := DirAccess.make_dir_recursive_absolute(DIR)
	if err != OK:
		return err
	var data := SaveSystem.snapshot()
	data["dev"] = {"name": name, "from": from}
	var file := FileAccess.open(path_of(name), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t"))
	return file.get_error()


## Newest first: {name, saved_at, phase}.
static func list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(DIR):
		return out   # none saved yet
	for file in DirAccess.get_files_at(DIR):
		if not file.ends_with(".json"):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [DIR, file]))
		if data is Dictionary:
			out.append({"name": file.get_basename(), "saved_at": int(data.get("saved_at", 0)),
				"phase": String(data.get("phase", {}).get("phase", ""))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.saved_at > b.saved_at)
	return out


static func remove(checkpoint: String) -> void:
	if FileAccess.file_exists(path_of(checkpoint)):
		DirAccess.remove_absolute(path_of(checkpoint))


## Opens the game on the checkpoint, as Continue does.
static func open(tree: SceneTree, checkpoint: String) -> Error:
	var err := stage(checkpoint)
	return err if err != OK else tree.change_scene_to_file(GAME_SCENE)


## Copies the checkpoint into its slot and points the next game start at it.
static func stage(checkpoint: String) -> Error:
	if not FileAccess.file_exists(path_of(checkpoint)):
		return ERR_FILE_NOT_FOUND
	var err := DirAccess.make_dir_recursive_absolute(SaveSystem.SAVE_DIR)
	if err == OK:
		err = DirAccess.copy_absolute(path_of(checkpoint), "%s/%s.json" % [SaveSystem.SAVE_DIR, SLOT])
	if err != OK:
		return err
	GameSettings.pending_load_slot = SLOT
	return OK
