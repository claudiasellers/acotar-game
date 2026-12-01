## The opening film as New Game plays it (lane L33), captured on the Mac GPU:
##   godot res://tools/film/opening_film_shot.tscn -- <out_dir> [noclip] [until=<s>] [stills=<s>,<s>...]
## Stills at the script's key shots, a contact sheet, a 4 fps clip and
## timing (FilmCapture); a 6 fps clip packed in atlases. Script: /mnt/project-files/plans/film/scripts.md §1.
extends Node

## One still into each key shot (beat, then the next cut), read from the
## film's data so a retime moves them: land, court, beasts, slaves, war,
## treaty, wall, dusk, cottage, interior, mother, house, ships, the men,
## cane, foxglove, dawn, shoulder, eye, title, play.
const KEY_SHOTS: Array[StringName] = [&"land_fill", &"court", &"beasts", &"slaves", &"war", &"treaty",
		&"wall", &"ripple", &"cottage_ext", &"interior", &"mother", &"fall_house", &"fall_ships",
		&"fall_men", &"cane", &"foxglove", &"dawn", &"shoulder", &"wolf_eye", &"title", &"handover"]


static func key_stills() -> PackedFloat32Array:
	var d := OpeningFilm.DATA
	var out := PackedFloat32Array()
	for i in KEY_SHOTS.size():
		var at := d.beat_time(KEY_SHOTS[i])
		var nxt := d.beat_time(KEY_SHOTS[i + 1]) if i + 1 < KEY_SHOTS.size() else d.length + 3.0
		out.append(snappedf(at + (nxt - at) * 0.6, 0.1))
	return out


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var cap := FilmCapture.new()
	cap.name = "FilmCapture"
	cap.out = args[0] if args.size() > 0 else "user://opening_film_shot"
	cap.stills = key_stills()
	cap.fps = 0.0 if args.has("noclip") else 6.0
	cap.quit_after = OpeningFilm.DATA.length + 5.0
	for a in args:
		if a.begins_with("until="):
			cap.quit_after = float(a.substr(6))
		# stills=15,19,86 replaces the script's key shots (lane L67).
		if a.begins_with("stills="):
			cap.stills = PackedFloat32Array(Array(a.substr(7).split(",")).map(func(v: String) -> float: return float(v)))
	FilmCapture.size_root(get_tree().root)
	get_tree().root.add_child(cap)
	get_tree().change_scene_to_file(OpeningFilm.SCENE)
