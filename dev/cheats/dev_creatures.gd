## Dev creature tools: every creature scene the game has, spawned in front of
## Feyre, and clearing the ones near her. The list is read from the creature
## folders, so a new creature shows up without touching this file.
class_name DevCreatures
extends RefCounted

## Folder -> heading in the book. Only whole creatures, not site set-pieces.
const DIRS := [
	["res://creatures/wolves", "Wolves"],
	["res://creatures/hostile", "Hostile"],
	["res://creatures/fae", "Fae"],
	["res://creatures/prey", "Prey"],
	["res://creatures/ambient/scenes", "Spring wildlife"],
]
const AHEAD := 8.0
const CLEAR_RADIUS := 80.0


## [{heading, path, name}] for every spawnable scene, in folder order.
static func scenes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in DIRS:
		var files := Array(DirAccess.get_files_at(d[0])).map(func(f: String) -> String: return f.trim_suffix(".remap"))
		files = files.filter(func(f: String) -> bool: return f.ends_with(".tscn"))
		files.sort()
		for f in files:
			out.append({"heading": d[1], "path": "%s/%s" % [d[0], f], "name": DevBook.pretty(f.get_basename())})
	return out


## Where a spawn lands: AHEAD metres in front of her, on the ground below.
static func spawn_point(feyre: CharacterBody3D) -> Vector3:
	var yaw: float = feyre.call(&"camera_yaw") if feyre.has_method(&"camera_yaw") else feyre.rotation.y
	var at := feyre.global_position + Vector3(0.0, 0.0, -AHEAD).rotated(Vector3.UP, yaw)
	var space := feyre.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 6.0, at + Vector3.DOWN * 30.0, 1)
	ray.exclude = [feyre.get_rid()]
	var hit := space.intersect_ray(ray)
	return hit.position + Vector3.UP * 0.1 if hit else at


## Spawns one creature in the running game; null when there's no game.
static func spawn(tree: SceneTree, path: String) -> Node3D:
	var feyre := DevPlaces.feyre_in(tree)
	var packed := load(path) as PackedScene
	if feyre == null or packed == null:
		return null
	var node := packed.instantiate() as Node3D
	if node == null:
		return null
	var at := spawn_point(feyre)
	node.position = at
	tree.current_scene.add_child(node)
	node.look_at(Vector3(feyre.global_position.x, at.y, feyre.global_position.z), Vector3.UP, true)
	return node


## Creatures within `radius` of her (all of them when there's no Feyre).
static func near(tree: SceneTree, radius: float = CLEAR_RADIUS) -> Array[Node3D]:
	var feyre := DevPlaces.feyre_in(tree)
	var out: Array[Node3D] = []
	for node in tree.get_nodes_in_group(Creature.GROUP):
		var c := node as Node3D
		if c and (feyre == null or c.global_position.distance_to(feyre.global_position) <= radius):
			out.append(c)
	return out


static func clear_near(tree: SceneTree, radius: float = CLEAR_RADIUS) -> int:
	var gone := near(tree, radius)
	for c in gone:
		c.queue_free()
	return gone.size()
