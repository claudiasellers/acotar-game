# Audio contract (sound lane, L15)

The game's sound is one node, `SoundDirector` (`systems/audio/sound_director.gd`),
added by the game scene (`story/act1/act1_game.gd`). It only listens, so a lane
gets sound by emitting what it already emits. Sound files are self-made and CC0;
`tools/audio/gen_act1_audio.py` rebuilds them and `data/audio/act1_sound_bank.tres`
from fixed seeds. The soundtrack is recorded music by Kevin MacLeod, CC BY 4.0,
encoded by `tools/audio/music.py`; every track is credited in `audio/CREDITS.md`
(title, artist, source page, licence), which the game's credits must carry.

## What already makes a sound

| Event (owner) | Sound |
|---|---|
| Feyre crosses a space (`WorldStreamer.region_at`, cottage interior anchor) | ambience bed crossfade 2.5 s, music crossfade 4 s (`SoundBank.space_music`) |
| `EventBus.flag_changed` for a space's `SoundBank.space_music_after` flag | that space's music fades in. Every Spring Court region waits on `first_dinner_eaten` (canon: the arrival is hushed) |
| `EventBus.mood_changed(&"dread", i, s)` (GradeDirector's settled mood) | bed x (1-i), music x (1-i)^2, sub-bass dread bed x i, and the horror music (`SoundBank.dread_music`, `music_dread`) x smoothstep(0.35, 0.85, i), so low unease stays near-silent and a real threat brings the strings. Outside a story scene, a dread rising past 0.5 plays the one wrong sound (`horror_wrong`) |
| Any music cue played by name (`SoundDirector.cue`: the films, the solstice dance's `music_spring_estate`) | space music and the horror layer fade out (1.5 s) while it sounds and return after (3 s) |
| `WallSenseVolume.proximity_changed(a)` | bed and music drop to 10% at the line |
| Feyre moves on the floor | footstep per stride (0.6–2.1 m by speed), surface by space: snow, wood (cottage interior), grass (Prythian) |
| `Feyre.jump_motor.jumped / landed` | cloth whoosh; heavy snow landing above 7 m/s impact |
| `Feyre.is_drawing` rises / falls | bow creak starts / stops |
| `Feyre.arrow_fired(arrow)` | string release (the ash arrow's own, else the bow's own `bow_release_<bow id>` if the bank has one, else the hunting bow's); whoosh rides the arrow; `arrow.hit` → flesh (any `Creature` or group `creature`), a clatter on stone (`Arrow.is_stone`), wood (`StaticBody3D`, CSG), else snow; `arrow.broke` → snap |
| `BowController.let_down` / `quiver_empty` | the string eased forward with nothing loosed / her hand patting an empty quiver |
| `BowController.draw_amount` at 1 while drawing | the string creak loop, pitching up 25% with `BowController.fatigue()` |
| `BowController.arrow_type_changed(item)` | `arrow_select_<type>`: each arrow type's own short sound |
| `BowController.focus_changed(on)` | an inhale and her heartbeat loop / an exhale; the `Ambience` bus (the beds' own, sending to Sound) hushes through its two effects, an amplify to `hush_duck_db` and a low-pass to 800 Hz. No player's volume is changed |
| `Interactor` collects a stuck arrow | `arrow_retrieve` at the arrow, under Juice's pickup chime |
| `LostNudge` (tracking) | the creature's `CreatureData.lost_cue`: `wolf_growl_low`, `deer_lost`, `hare_lost` |
| `story_actor_cue(&"great_wolf", &"seize_doe")` | the wolf bursts from cover and takes the doe |
| `creature_hit(_, &"great_wolf", ...)` | bark of pain; first hit adds his low growl and lifts dread to 0.45 (canon: the snow falls again) |
| `creature_killed(_, &"great_wolf", ...)` | whine, whimper, slowing breaths |
| `WolfPack.target_acquired / lunged` | pack growl |
| `story_actor_cue(&"tamlin_beast", &"enter")` or `BeastActor` stage `BREAK` (once per 5 s) | door gives, roar, then a snarl loop at the beast and her heartbeat loop |
| `tamlin_beast` `accuse` / `speak` / `snap_ash_arrow` | MURDERERS bellow + claws in the table / WHO KILLED HIM bellow + plates rattling / the arrow snaps |
| `tamlin_beast` `lead`, `leave`; stages `LEAD`, `WITHDRAW`, `GONE`; dread below 0.3 | snarl and heartbeat fade out |
| `BeastActor` `APPROACH` / `PRESENCE` / `LOOM` | huff and footfalls |
| `story_actor_cue(&"suriel", ...)`: `stalk` / `snared`, `caught` / `naga_are_coming` / `freed` (L26) | wheezing sniffing / the snare snaps and the Suriel screams once, then a rope-creak loop / urgent rasp with a far hiss / the creak stops, the tether goes, it bolts |
| `Suriel.screamed` | the same scream (once per 1.5 s) |
| `EventBus.journal_entry_added("fact.suriel_<id>")` | the Suriel answers: a wordless rasp (voice lane may layer words) |
| `story_actor_cue(&"naga*", &"attack")`, `stagger`/`flee` | scales through leaves then a rearing hiss; hiss |
| `Naga.struck_player`; `creature_hit` / `creature_killed` kind `naga` | talons raking; hissing shriek; gurgling death and thrashing |
| `story_actor_cue(&"tamlin", &"tears_a_throat")` | a wet rip under a roar |
| `Bogge.manifested` / `begged` / `passed` (L25) | flat (in her head): sub throb, icy whine and chattering teeth loop / whispers circling her / the cold lets go |
| `Puca.image_changed` / `darted` | a quiet watery shimmer / a shimmer whoosh (canon: it is silent) |
| `DreadField.wrong_sound(at)` | the wrong sound at that spot (once per 1.5 s) |
| `line_spoken(line_id, ...)` on a node in group `dialogue_director` (dialogue lane; `EventBus.line_spoken` is not used) | when `res://audio/voice/<line_id>.ogg` exists: bed -7 dB, music -10.5 dB for the file's length. The dialogue lane plays the file itself |
| `scene_space_started` / `finished` with an id starting `film_` (cinematic lane) | space music fades to silence (1.5 s) and beds to 50% until the last film space finishes (3 s back). The film plays its own score |
| `EventBus.celebration_requested` | harp sweep, bell chord, glitter (once per 1.5 s) |
| Any `BaseButton` (hover, focus, press) | glass tick, soft bell. Set meta `silent` = true to opt out |
| `get_tree().paused` turns on / off | harp rise / fall; the bed ducks 6 dB while paused |
| `SatchelSounds.play(&"pickup")` | `res://audio/ui/satchel_pickup.ogg` (its own loader) |

Pickup, craft, unlock and outfit chimes stay with `Juice` (feedback lane).

## Calling it directly

`SoundDirector.cue(&"<cue_id>", position)` plays a cue (flat when the position
is left out). `SoundDirector.stop_cue(&"<cue_id>", seconds)` fades out every
play of a cue still sounding (a skipped film). The opening film's score is
`music_opening_film` (Music bus, the film's length): FilmPlayer plays it once at 0:00 beside the film's voice, and it carries
every section itself, each starting on a beat of the voice's timeline and ducked under the voice (`tools/audio/film.py`, `tools/film/opening_voice.py`). The cutscenes work the same way: `music_film_eyes_open` (76 s), `music_film_night_court` (105 s) and `music_film_silent_manor` (150 s), timed to plans/film/cutscene_cues.md (`tools/audio/cutscenes.py`). It does nothing when no director is running, so tools and tests
need no guard. Cue ids are listed in `data/audio/act1_sound_bank.tres`.

## Adding sound

- New space: add its region id to `SPACE_BEDS` and `SPACE_SURFACES` in the
  generator and to `SPACE_MUSIC` in `tools/audio/music.py` (leave it out for
  silence), and rerun the generator.
- New track: a `TRACKS` row in `tools/audio/music.py` (licence must allow games:
  CC0 or CC BY, never NC/ND), `python3 tools/audio/music.py <mp3 dir>`, then the
  generator for the bank and credits. Music files stay under 5 MB.
- New sound file: a function and a `SOUNDS` row in the generator, a `CUES` row,
  and rerun. Keep each file under 2 MB (the contract test checks this).
- Buses: music players join `GameSettings.MUSIC_GROUP`, everything else lands on
  `Sound`, so the pause menu's two sliders cover all of it.

## Canon (Storykeeper, 30 Oct)

The wolf arrives in silence ("The forest went silent. The wind died."), barks
when hit, growls, and dies whining. The beast cuts a quiet room with a roar,
snow bursting in, bellows "MURDERERS!" and "WHO KILLED HIM?", shakes the
plates, sinks its claws into the table; Feyre's heartbeat pounds. The Spring
Court arrival is hushed: breeze and small birds, no music. The court's music
begins once `first_dinner_eaten` is raised.
