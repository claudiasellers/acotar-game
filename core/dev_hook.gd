## Starts dev mode (res://dev/, the F1 dev book) in a debug build that has the
## dev folder. A release export leaves dev/ out (export_presets.cfg) and is not
## a debug build, so here this does nothing and loads nothing. No state, and
## nothing in the game refers to it or to dev/.
extends Node

const ENTRY := "res://dev/dev_mode.gd"


func _ready() -> void:
	var dev := start(ENTRY)
	if dev:
		add_child(dev)


## A dev mode node from `entry`, or null when this isn't a debug build or the
## script isn't there (never an error).
static func start(entry: String) -> Node:
	if not OS.is_debug_build() or not ResourceLoader.exists(entry):
		return null
	var script := load(entry) as GDScript
	return script.new() as Node if script else null
