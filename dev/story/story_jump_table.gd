## Every key scene the dev book can jump to, in story order (dev/story/story_jumps.tres).
class_name StoryJumpTable
extends Resource

@export var jumps: Array[StoryJump] = []


func index_of(id: StringName) -> int:
	for i in jumps.size():
		if jumps[i].id == id:
			return i
	return -1


func get_jump(id: StringName) -> StoryJump:
	var i := index_of(id)
	return jumps[i] if i >= 0 else null


## Every flag a jump writes, in order: the rows before it, and its own when `after`.
func flags_for(id: StringName, after: bool) -> PackedStringArray:
	var out := PackedStringArray()
	var end := index_of(id) + (1 if after else 0)
	for i in maxi(end, 0):
		out.append_array(jumps[i].leaves)
	return out
