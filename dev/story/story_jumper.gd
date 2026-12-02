## Opens the real game just before (or just after) a key scene, as a played
## game would stand there (dev book, Story page).
##
## The story is written first, onto a fresh one, in the order play writes it:
## PhaseManager starts its ladder, then every earlier row's deeds are raised
## (the ladder climbs through its own exit conditions; the phase is never set),
## its facts and heard lines set, its items gained or sold. The hour is set once the game is built (a new
## game opens at dawn).
## Only then is the game scene built, the way a save load builds it: every
## node reads the story in its own _ready. Feyre starts at the row's anchor
## (Act1Game.start_anchor), beside its `near` node, or on its outdoor spot.
##
## A jump from the book relaunches the program first (DevMode.relaunch), so
## nothing of the scene before survives; tools and tests call open() with a
## host instead and get the game as a child of it.
class_name StoryJumper
extends Node

const TABLE_PATH := "res://dev/story/story_jumps.tres"
const GAME_SCENE := "res://story/act1/act1_game.tscn"
const PHASES := preload("res://data/phases/spring_court_phases.tres")
## A jumped game saves here, never over the owner's three slots.
const DEV_SLOT := "dev_jump"

signal placed(feyre: Node3D)

var jump: StoryJump
var after: bool = false
var game: Node
var is_placed: bool = false


static func table() -> StoryJumpTable:
	return load(TABLE_PATH) as StoryJumpTable


## Writes the story a jump starts from. No scene is touched.
static func write_story(t: StoryJumpTable, id: StringName, played: bool) -> void:
	var at := t.index_of(id)
	assert(at >= 0, "no story jump '%s'" % id)
	WorldState.clear()
	WorldDeltas.from_dict({})
	Gameplay.reset()
	StoryControl.release()
	SaveSystem.begin_new(DEV_SLOT)
	SaveSystem.autosave_enabled = false
	PhaseManager.start(PHASES)
	for i in at + (1 if played else 0):
		var row := t.jumps[i]
		for flag: String in row.leaves:
			if flag.begins_with("fact.") or flag.begins_with("dlg."):
				WorldState.set_flag(flag)
			else:
				WorldState.raise_deed(flag)
		for item: StringName in row.gains:
			Gameplay.inventory.add(item, int(row.gains[item]))
		for item: String in row.sells:
			Gameplay.inventory.sell(StringName(item), Gameplay.inventory.count(StringName(item)))
	var j := t.jumps[at]
	if not played:
		for item: StringName in j.kit:
			var short := int(j.kit[item]) - Gameplay.inventory.count(item)
			if short > 0:
				Gameplay.inventory.add(item, short)
	Clock.from_dict({"time_of_day": j.time_of_day, "day": 1})
	PhaseManager.evaluate()


## Writes the story, builds the game and places her. With a host the game
## becomes its child; without one it replaces the current scene.
func open(row: StoryJump, played: bool, host: Node = null) -> void:
	jump = row
	after = played
	write_story(table(), row.id, played)
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	game.set(&"start_region", row.region)
	game.set(&"start_anchor", &"" if row.use_spot else row.anchor)
	game.set(&"opening_shot", "")
	# Her anchor's region builds in the background; she waits for it.
	game.set(&"spawn_timeout", 1.0e9)
	game.ready.connect(_on_game_ready, CONNECT_ONE_SHOT)
	if host:
		host.add_child(game)
	else:
		get_tree().change_scene_to_node(game)


func _on_game_ready() -> void:
	# A new game opens at dawn (Act1Game._ready); the scene's own hour wins.
	Clock.from_dict({"time_of_day": jump.time_of_day, "day": 1})
	var feyre := game.get(&"feyre") as Node3D
	if jump.use_spot:
		var p := Vector3(jump.spot.x, WorldHeight.height_at(jump.spot.x, jump.spot.y) + 1.0, jump.spot.y)
		feyre.position = p
		WorldStreamer.update_for(p)
	set_process(true)


func _ready() -> void:
	set_process(false)


func _process(_delta: float) -> void:
	if game == null or not is_instance_valid(game):
		set_process(false)
		return
	if jump.use_spot and not bool(game.get(&"spawned")) and WorldStreamer.is_loaded(jump.region):
		game.set(&"spawn_timeout", 0.0)   # her region is in: stand her on the spot
	if not bool(game.get(&"spawned")):
		return
	var feyre := game.get(&"feyre") as CharacterBody3D
	if not feyre.is_physics_processing():
		return
	set_process(false)
	if jump.near != &"":
		_stand_beside(feyre)
	is_placed = true
	placed.emit(feyre)


## Beside the row's `near` node, on the room side of it.
func _stand_beside(feyre: CharacterBody3D) -> void:
	var anchor := find_anchor(get_tree(), jump.anchor)
	var near := anchor.find_child(String(jump.near), true, false) as Node3D if anchor else null
	if near == null:
		return
	var to_room := anchor.global_position - near.global_position
	to_room.y = 0.0
	var spot := near.global_position + to_room.normalized() * minf(0.9, to_room.length())
	spot.y = feyre.global_position.y
	feyre.call(&"teleport", spot)


static func find_anchor(tree: SceneTree, id: StringName) -> Node3D:
	for a in tree.get_nodes_in_group(&"story_anchor"):
		if StringName(a.get_meta(&"anchor_id", a.name)) == id:
			return a as Node3D
	return null
