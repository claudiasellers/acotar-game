## Go to a place without touching the story (dev book, Places page): any
## region, any story spot from the jump table, any whorl stone. Feyre is moved
## with Feyre.teleport, the streamer is pointed there, and she is held still
## until there is ground under her, the way the game holds her at a spawn.
class_name DevPlaces
extends Node

const REGION_DIRS: Array[String] = ["res://data/regions/human_realm", "res://data/regions/spring_court"]
const STONE_DIR := "res://data/fast_travel"
const ANCHOR_WAIT := 180.0
const GROUND_WAIT := 30.0

signal arrived(ok: bool)

var _feyre: CharacterBody3D
var _anchor_id: StringName = &""
var _wait: float = 0.0
var _phase: int = 0   # 0 idle, 1 waiting for the anchor, 2 waiting for ground


## The top-level regions, by name.
static func regions() -> Array[RegionDef]:
	var out: Array[RegionDef] = []
	for dir in REGION_DIRS:
		for file in DirAccess.get_files_at(dir):
			var f := file.trim_suffix(".remap")
			if not f.ends_with(".tres"):
				continue
			var r := load("%s/%s" % [dir, f]) as RegionDef
			if r:
				out.append(r)
	out.sort_custom(func(a: RegionDef, b: RegionDef) -> bool: return String(a.id) < String(b.id))
	return out


static func stones() -> Array[WhorlStoneDef]:
	var out: Array[WhorlStoneDef] = []
	for file in DirAccess.get_files_at(STONE_DIR):
		var f := file.trim_suffix(".remap")
		if not f.ends_with(".tres"):
			continue
		var s := load("%s/%s" % [STONE_DIR, f]) as WhorlStoneDef
		if s:
			out.append(s)
	out.sort_custom(func(a: WhorlStoneDef, b: WhorlStoneDef) -> bool: return String(a.id) < String(b.id))
	return out


## Every story spot in the jump table once: {region, anchor}.
static func spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	for row in StoryJumper.table().jumps:
		if row.use_spot or seen.has(row.anchor):
			continue
		seen[row.anchor] = true
		out.append({"region": row.region, "anchor": row.anchor})
	return out


## The player in the running game, or null (the title has none).
static func feyre_in(tree: SceneTree) -> CharacterBody3D:
	var scene := tree.current_scene
	return scene.get(&"feyre") as CharacterBody3D if scene and &"feyre" in scene else null


static func ground_point(xz: Vector2) -> Vector3:
	return Vector3(xz.x, WorldHeight.height_at(xz.x, xz.y) + 1.0, xz.y)


func go_to_point(at: Vector3) -> bool:
	if not _take():
		return false
	_move(at)
	_phase = 2
	return true


func go_to_region(r: RegionDef) -> bool:
	return go_to_point(ground_point(Vector2(r.center.x, r.center.z)))


func go_to_stone(s: WhorlStoneDef) -> bool:
	return go_to_point(ground_point(s.position))


## The anchor if it is already built; else her region first, then the anchor
## as soon as the region has made it.
func go_to_anchor(region_id: StringName, anchor_id: StringName) -> bool:
	if not _take():
		return false
	var a := StoryJumper.find_anchor(get_tree(), anchor_id)
	if a:
		_move(a.global_position + Vector3.UP * 0.1)
		_phase = 2
		return true
	var r := WorldStreamer.get_region(region_id)
	if r:
		_move(ground_point(Vector2(r.center.x, r.center.z)))
	_anchor_id = anchor_id
	_phase = 1
	return true


func _take() -> bool:
	_feyre = feyre_in(get_tree())
	if _feyre == null:
		return false
	_wait = 0.0
	return true


func _move(at: Vector3) -> void:
	_feyre.set_physics_process(false)
	_feyre.call(&"teleport", at)
	WorldStreamer.update_for(at)


func _process(delta: float) -> void:
	if _phase == 0:
		return
	if not is_instance_valid(_feyre):
		_phase = 0
		return
	_wait += delta
	if _phase == 1:
		var a := StoryJumper.find_anchor(get_tree(), _anchor_id)
		if a:
			_move(a.global_position + Vector3.UP * 0.1)
			_phase = 2
			_wait = 0.0
		elif _wait > ANCHOR_WAIT:
			_finish(false)
		return
	if _has_ground() or _wait > GROUND_WAIT:
		_finish(_has_ground())


func _has_ground() -> bool:
	var from := _feyre.global_position + Vector3.UP * 1.0
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.0, _feyre.collision_mask, [_feyre.get_rid()])
	return not _feyre.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _finish(ok: bool) -> void:
	_phase = 0
	_feyre.set_physics_process(true)
	arrived.emit(ok)
