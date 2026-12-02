# Dev mode contract (L94)

The owner's dev book: jump into any key scene, travel anywhere, keep
checkpoints, in one sitting. Debug builds only; none of it ships.

## Where it lives

| Part | File | Job |
|---|---|---|
| hook | `core/dev_hook.gd` (autoload `DevHook`, registered with the director's OK under R14) | starts `res://dev/dev_mode.gd` when `OS.is_debug_build()` and the file exists; never preloads, holds nothing |
| `DevMode` | `dev/dev_mode.gd` | F1 (read as a raw key here: the input map is untouched), relaunching, the run's own `--dev-*` argument |
| `DevBook` | `dev/book/dev_book.gd` | the screen: a `ScreenStack` screen in the journal theme's variations and button ranks; pages Story, Places, Checkpoints, Flags, Feyre, World |
| `DevFlagsPage` | `dev/book/dev_flags_page.gd` | every flag, searchable; set (a deed by `raise_deed`, a fact by `set_flag`) or clear one: a dev edit, never used by jumps |
| `DevFeyrePage` | `dev/book/dev_feyre_page.gd` | refill (vitals `rest`, stamina, nerve), fill the quiver, give any item or ingredient, wear any piece (`Gameplay.wardrobe`), whistle the mare (`MountDirector.whistle`) |
| `DevWorldPage` | `dev/book/dev_world_page.gd` | time forward only (`Clock.advance`) to an hour or the next morning; stop or run the clock |
| `StoryJump`, `StoryJumpTable` | `dev/story/story_jump*.gd`, `dev/story/story_jumps.tres` | one row per key scene, in story order |
| `StoryJumper` | `dev/story/story_jumper.gd` | writes a jump's story, opens the game, places her |
| `DevPlaces` | `dev/dev_places.gd` | travel to a region, story spot or whorl stone; the story is untouched |
| `DevCheckpoints` | `dev/dev_checkpoints.gd` | named whole-game snapshots in `user://dev_checkpoints/` |
| check | `dev/tools/verify_jump.tscn -- --jump=<id> [--after]` | one jump in the real game, headless |

Nothing outside `dev/`, `tests/` and `tools/` names `res://dev/` or a dev class,
except the hook (`tests/unit/dev/test_dev_release.gd`).

## Release

`export_presets.cfg`'s Release preset excludes `dev/*` (and `tests/*`, `tools/*`,
`addons/gut/*`). A release export is not a debug build and has no dev folder, so
the hook loads nothing. The test fails if the preset stops excluding `dev/*`.

## A story jump

1. The book relaunches the program (`OS.create_instance`, as New Game over a
   story does, T144) with `-- --dev-jump=<id>` or `<id>:after`. Every jump
   starts from a fresh program: nothing of the last scene survives.
2. `StoryJumper.write_story`: a fresh story, `PhaseManager.start`, then each
   earlier row's `leaves` in order, deeds by `WorldState.raise_deed` (the
   ladder climbs on its own exit conditions; **the phase is never set**), facts
   and heard lines by `set_flag`; `gains` and `sells` on the bag; the row's
   `kit` (just before only). The row's hour is set once the game is built
   (Act1Game opens a new game at dawn).
3. The game scene is built after that, as a load builds it, with
   `Act1Game.start_region` / `start_anchor`. Act1Game finds a start anchor
   whenever its region makes it (the house and woods build theirs late).
4. `near` stands her beside a node under the anchor; `use_spot` stands her on
   an outdoor point once its region is in.
5. A jumped game saves to the `dev_jump` slot, never the owner's three, and
   doesn't autosave.

A row's `phase` is what the ladder must reach from the rows before it; the
test checks it, nothing sets it. New chapters (p7, p8) add rows at the end.

## Checkpoints

`SaveSystem.snapshot()` as JSON. Loading one relaunches with
`--dev-checkpoint=<name>`, copies it into the `dev_checkpoint` slot and opens
the game through the title's Continue path (`GameSettings.pending_load_slot`).

## Idle until opened

Tests run as debug builds, so dev mode is present in every GUT run. Until F1
it only reads its command line in `_ready` and waits in `_input`: no
`_process`, no WorldState or EventBus listeners. The pages are built when the
book opens and freed when it closes.
