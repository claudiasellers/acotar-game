## Dev cheats: can't be hurt, fly through walls, her speed, game speed and
## frozen creatures; slow motion through TimeScale. All of it lives here and nothing in the game reads it:
## each cheat works through the same calls play uses (Vitals iframes, her own
## speed exports, process modes), and only while it is switched on. DevMode
## makes this node the first time a cheat is touched, so a session that never
## opens the Cheats page never builds it.
class_name DevCheats
extends Node

const FLY_SPEED := 14.0
const FLY_SPRINT := 4.0
const SPEEDS := [1.0, 2.0, 4.0]
## Slow motion only: TimeScale owns the clock and never runs it faster than x1.
const GAME_SPEEDS := [0.25, 0.5, 1.0]
const TIME_ID := &"dev_game_speed"
const SPEED_KEYS := [&"walk_speed", &"run_speed", &"sprint_speed"]

var unhurt: bool = false
var flying: bool = false
var her_speed: float = 1.0
var frozen: bool = false
var overlay: DevPerfOverlay

## Feyre as the cheats last touched her, with her own speeds before any change.
var _feyre: CharacterBody3D
var _base_speeds: Dictionary = {}
var _fly_mask: int = 0
var _frozen_nodes: Array[Node] = []


func _ready() -> void:
	name = "DevCheats"
	# Cheats pause with the game, so flying never fights the open book.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_wake()


## Everything back as play has it. Called when this node leaves and before a
## jump or restart relaunches. Can't be hurt holds iframes for only 0.25 s at a
## time through Vitals.grant_iframes, so they run out on their own.
func release() -> void:
	set_game_speed(1.0)
	unhurt = false
	set_flying(false)
	set_her_speed(1.0)
	set_frozen(false)
	set_overlay(false)


func _exit_tree() -> void:
	release()


func set_unhurt(on: bool) -> void:
	unhurt = on
	_wake()


func set_flying(on: bool) -> void:
	if on == flying:
		return
	var f := _her()
	flying = on and f != null
	if f:
		if flying:
			_fly_mask = f.collision_mask
			f.collision_mask = 0
			f.velocity = Vector3.ZERO
			f.set_physics_process(false)
		else:
			f.collision_mask = _fly_mask
			f.set_physics_process(true)
	_wake()


func set_her_speed(scale: float) -> void:
	her_speed = scale
	_apply_speed(_her())
	_wake()


## Asks TimeScale, the clock's one owner; x1 lets go of the request.
static func set_game_speed(scale: float) -> void:
	if scale >= 1.0:
		TimeScale.release(TIME_ID)
	else:
		TimeScale.request(TIME_ID, scale)


func set_frozen(on: bool) -> void:
	frozen = on
	var tree := get_tree()
	if on:
		for node in tree.get_nodes_in_group(Creature.GROUP):
			_freeze(node)
		if not tree.node_added.is_connected(_on_node_added):
			tree.node_added.connect(_on_node_added)
	else:
		if tree.node_added.is_connected(_on_node_added):
			tree.node_added.disconnect(_on_node_added)
		for node in _frozen_nodes:
			if is_instance_valid(node):
				node.process_mode = Node.PROCESS_MODE_INHERIT
		_frozen_nodes.clear()


func set_overlay(on: bool) -> void:
	if on and not is_instance_valid(overlay):
		overlay = DevPerfOverlay.new()
		add_child(overlay)
	elif not on and is_instance_valid(overlay):
		overlay.queue_free()
		overlay = null


func has_overlay() -> bool:
	return is_instance_valid(overlay)


func _physics_process(delta: float) -> void:
	var f := _her()
	if f == null:
		return
	if f != _feyre:
		_feyre = f
		_base_speeds.clear()
		_apply_speed(f)
		if flying:
			flying = false
			set_flying(true)
	if unhurt:
		var v := Vitals.of(f)
		if v:
			v.grant_iframes(0.25)
	if flying:
		_fly(f, delta)


## Only runs while a cheat that needs a frame is on.
func _wake() -> void:
	set_physics_process(unhurt or flying or her_speed != 1.0)


func _fly(f: CharacterBody3D, delta: float) -> void:
	var input := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var yaw: float = f.call(&"camera_yaw") if f.has_method(&"camera_yaw") else f.rotation.y
	var move := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)
	move.y = float(Input.is_action_pressed(&"jump")) - float(Input.is_action_pressed(&"crouch"))
	var speed := FLY_SPEED * (FLY_SPRINT if Input.is_action_pressed(&"sprint") else 1.0)
	f.global_position += move * speed * delta
	f.velocity = Vector3.ZERO


func _apply_speed(f: CharacterBody3D) -> void:
	if f == null:
		return
	if _base_speeds.is_empty():
		for key in SPEED_KEYS:
			if key in f:
				_base_speeds[key] = f.get(key)
	for key in _base_speeds:
		f.set(key, float(_base_speeds[key]) * her_speed)


func _her() -> CharacterBody3D:
	return DevPlaces.feyre_in(get_tree())


func _freeze(node: Node) -> void:
	if is_instance_valid(node) and node.process_mode != Node.PROCESS_MODE_DISABLED:
		node.process_mode = Node.PROCESS_MODE_DISABLED
		_frozen_nodes.append(node)


## A creature streamed in while frozen joins its group in _ready, after this.
func _on_node_added(node: Node) -> void:
	if node is Creature:
		_freeze.call_deferred(node)
