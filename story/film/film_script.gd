## A film as data: its length, score, lines and beats. FilmPlayer plays it;
## a director script listens to its beats. Contract: docs/contracts/film.md.
class_name FilmScript
extends Resource

@export var id: StringName
@export var length: float = 60.0
## SoundBank cue played once at 0:00 (one continuous score), or none.
@export var music_cue: StringName = &""
## The film's spoken voice: one file that starts with the film (0:00 in the
## file is 0:00 in the film), played on the Sound bus beside the score. The
## score is mixed to duck under it. Null: captions only.
@export var voice: AudioStream
## Written when the film ends, however it ends (finished, skipped or freed).
## Always a fact.* flag, never a phase deed (R2). Empty: write nothing.
@export var seen_flag: String = ""
## Letterbox (Cine.bars_to): 1 is 2.39:1.
@export var bars: float = 1.0
@export var lines: Array[FilmLine] = []
@export var beats: Array[FilmBeat] = []


func line(line_id: StringName) -> FilmLine:
	for l in lines:
		if l.id == line_id:
			return l
	return null


func beat_time(beat_name: StringName) -> float:
	for b in beats:
		if b.name == beat_name:
			return b.at
	return -1.0


## Seconds from one beat to another: a shot that runs until the next cut
## lasts span(this, next), so retiming the data retimes the film.
func span(from: StringName, to: StringName) -> float:
	return maxf(beat_time(to) - beat_time(from), 0.1)
