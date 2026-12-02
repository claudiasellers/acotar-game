## One row of the dev book's Story page: a key scene, where it starts, and what
## playing it leaves behind. A jump to a scene replays the rows before it, in
## story order, onto a fresh story (StoryJumper); the scene's own row is left
## unplayed (just before) or played too (just after).
##
## Flags in `leaves` are written the way play writes them: plain deeds through
## WorldState.raise_deed (PhaseManager climbs its ladder from them), facts
## ("fact.") and heard lines ("dlg.") through WorldState.set_flag.
class_name StoryJump
extends Resource

## Stable id, used on the command line of a relaunch (--dev-jump=<id>).
@export var id: StringName
## What the owner sees in the book.
@export var title: String
## The chapter heading it sits under (the phase's own name).
@export var chapter: String
## The phase PhaseManager reaches from the rows before this one. Checked, never set.
@export var phase: StringName
## Where she starts: a story anchor (group story_anchor) in `region`.
@export var region: StringName
@export var anchor: StringName
## Optional: a node under the anchor she stands beside (a bed, a stall).
@export var near: StringName
## Optional, when no anchor fits: an outdoor point (x, z) in `region`, on the ground.
@export var use_spot: bool = false
@export var spot: Vector2
## Clock.time_of_day when the scene starts (0..1, 0.27 dawn, 0.9 night).
@export_range(0.0, 1.0) var time_of_day: float = 0.5
## What playing this scene writes, in the order play writes it.
@export var leaves: PackedStringArray = []
## Items playing it puts in her bag, and items it sells (all of that item).
@export var gains: Dictionary = {}
@export var sells: PackedStringArray = []
## What she brings into this scene that earlier rows don't give (a prepared kit).
@export var kit: Dictionary = {}
