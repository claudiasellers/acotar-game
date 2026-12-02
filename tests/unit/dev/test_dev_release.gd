## Contract test: dev mode never ships. The release preset leaves dev/ out, the
## one hook into it (core/dev_hook.gd) is inert without the folder, and no
## game file refers to dev/ or its classes (docs/contracts/dev_mode.md).
extends GutTest

const HOOK := "res://core/dev_hook.gd"
const PRESETS := "res://export_presets.cfg"
const DEV_CLASSES: Array[String] = ["StoryJumper", "StoryJumpTable", "StoryJump", "DevMode", "DevBook",
	"DevPlaces", "DevCheckpoints"]
## Bigger files are baked data (meshes, terrain), never a reference.
const MAX_BYTES := 2_000_000
## Folders that never ship either (the release preset leaves them out too).
const NOT_SHIPPED: Array[String] = ["res://dev", "res://tests", "res://tools", "res://addons", "res://.godot"]


func test_release_preset_leaves_dev_out() -> void:
	var cfg := ConfigFile.new()
	assert_eq(cfg.load(PRESETS), OK, "export_presets.cfg reads")
	var release := ""
	for section in cfg.get_sections():
		if section.count(".") == 1 and String(cfg.get_value(section, "name", "")).begins_with("Release"):
			release = section
	assert_ne(release, "", "a Release preset exists")
	var excluded := String(cfg.get_value(release, "exclude_filter", "")).split(",", false)
	var trimmed: Array = Array(excluded).map(func(f: String) -> String: return f.strip_edges())
	assert_has(trimmed, "dev/*", "the Release preset excludes dev/")
	assert_eq(String(cfg.get_value(release, "include_filter", "")), "", "nothing is forced back in")


func test_presets_hold_no_secrets() -> void:
	var text := FileAccess.get_file_as_string(PRESETS).to_lower()
	for word in ["password", "keystore", "apple_id", "api_key", "identity="]:
		assert_false(text.contains(word), "no %s in export_presets.cfg" % word)


func test_hook_is_inert_without_dev() -> void:
	var hook := load(HOOK) as GDScript
	assert_null(hook.call(&"start", "res://dev/not_here/dev_mode.gd"), "no dev folder: nothing loaded, no error")
	var dev: Node = hook.call(&"start", hook.get_script_constant_map()["ENTRY"])
	assert_not_null(dev, "a debug build with dev/ starts dev mode")
	dev.free()


func test_hook_never_preloads_dev() -> void:
	var src := FileAccess.get_file_as_string(HOOK)
	assert_false(src.contains("preload("), "the hook loads dev/ only after checking it is there")
	for cls in DEV_CLASSES:
		assert_false(src.contains(cls), "the hook names no dev class (%s)" % cls)


func test_no_game_file_refers_to_dev() -> void:
	var offenders: PackedStringArray = []
	_scan("res://", offenders)
	assert_eq(offenders, PackedStringArray(), "only core/dev_hook.gd may name dev/; found: %s" % ", ".join(offenders))


func _scan(dir: String, offenders: PackedStringArray) -> void:
	for sub in DirAccess.get_directories_at(dir):
		var path := dir.path_join(sub)
		if not NOT_SHIPPED.has(path):
			_scan(path, offenders)
	for file in DirAccess.get_files_at(dir):
		if not (file.ends_with(".gd") or file.ends_with(".tscn") or file.ends_with(".tres") or file == "project.godot"):
			continue
		var path := dir.path_join(file)
		if path == HOOK:
			continue
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null or f.get_length() > MAX_BYTES:
			continue   # baked data, not code
		f.close()
		var src := FileAccess.get_file_as_string(path)
		if src.contains("res://dev/"):
			offenders.append(path)
			continue
		if file.ends_with(".gd"):
			for cls in DEV_CLASSES:
				if RegEx.create_from_string("\\b%s\\b" % cls).search(src):
					offenders.append("%s (%s)" % [path, cls])
					break

