# Dev mode contract (L94)

The owner's dev book: jump into any key scene, travel anywhere, keep
checkpoints, in one sitting. Debug builds only; none of it ships.

## Where it lives

| Part | File | Job |
|---|---|---|
| hook | `core/dev_hook.gd` (autoload `DevHook`, registered with the director's OK under R14) | starts `res://dev/dev_mode.gd` when `OS.is_debug_build()` and the file exists; never preloads, holds nothing |
| `DevMode` | `dev/dev_mode.gd` | F1 (read as a raw key here: the input map is untouched), relaunching, the run's own `--dev-*` argument |
| `DevBook` | `dev/book/dev_book.gd` | the screen: a `ScreenStack` screen in the journal theme's variations and button ranks; pages Story, Places, Checkpoints, Flags, Feyre, World, Cheats, Creatures |
| `DevFlagsPage` | `dev/book/dev_flags_page.gd` | every flag, searchable; set (a deed by `raise_deed`, a fact by `set_flag`) or clear one: a dev edit, never used by jumps |
| `DevFeyrePage` | `dev/book/dev_feyre_page.gd` | refill (vitals `rest`, stamina, nerve), fill the quiver, give any item or ingredient, wear any piece (`Gameplay.wardrobe`), whistle the mare (`MountDirector.whistle`) |
| `DevWorldPage` | `dev/book/dev_world_page.gd` | time forward only (`Clock.advance`) to an hour or the next morning; stop or run the clock |
| `DevCheatsPage` | `dev/book/dev_cheats_page.gd` | can't be hurt, fly, her speed x1/x2/x4, slow motion x0.25/x0.5/x1, frame stats |
| `DevCreaturesPage` | `dev/book/dev_creatures_page.gd` | spawn any creature in front of her, clear those within 80 m, freeze them all |
| `DevCheats` | `dev/cheats/dev_cheats.gd` | the cheat switches, made by `DevMode.cheats()` on first touch |
| `DevCreatures` | `dev/cheats/dev_creatures.gd` | the creature scenes (read from the creature folders), spawn, near, clear |
| `DevPerfOverlay` | `dev/cheats/dev_perf_overlay.gd` | FPS, worst frame, draw calls and VRAM against R9's budgets, objects, loaded regions |
| `StoryJump`, `StoryJumpTable` | `dev/story/story_jump*.gd`, `dev/story/story_jumps.tres` | one row per key scene, in story order |
| `StoryJumper` | `dev/story/story_jumper.gd` | writes a jump's story, opens the game, places her |
| `DevPlaces` | `dev/dev_places.gd` | travel to a region, story spot or whorl stone; the story is untouched |
| `DevCheckpoints` | `dev/dev_checkpoints.gd` | named whole-game snapshots in `user://dev_checkpoints/` |
| check | `dev/tools/verify_jump.tscn -- --jump=<id> [--after]` | one jump in the real game, headless: phase, flags, placement, hour, and nothing its scenes made fallen through the world |
| check | `dev/tools/verify_cheats.tscn [-- --jump=<id>]` | every cheat and creature tool in the real game, headless |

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

## Cheats

Cheats live in `DevCheats` and nothing in the game reads them: no flag, no
setting, no saved value. Each one works through what play already uses:

- **Can't be hurt** grants her `Vitals` iframes every physics frame. Hits land
  and creatures still attack; she takes no damage. A scene's own knockdown
  still happens.
- **Fly** stops her physics, clears her collision mask and moves her with the
  move keys, jump and crouch. Walking again gives both back.
- **Her speed** scales her `walk_speed`, `run_speed` and `sprint_speed` from
  her own values, and follows a new Feyre after a checkpoint load.
- **Slow motion** is a `TimeScale` request (`dev_game_speed`); x1 releases
  it. TimeScale owns the clock and never runs faster than x1, so there is no
  fast-forward: the World page moves time on instead.
- **Freeze** disables processing on the `creatures` group and on any creature
  that arrives while frozen; letting go restores exactly those.
- **Frame stats** is a CanvasLayer that exists only while it's shown.

`DevCheats` runs a physics frame only while can't be hurt, fly or a speed
other than x1 is on. `DevCheats.release()` puts all of it back (slow motion released, her body and speeds,
unfrozen, no overlay) when the node leaves the tree and before any jump,
checkpoint or restart relaunches. Can't be hurt holds iframes 0.25 s at a time
through `Vitals.grant_iframes`, so they run out on their own.

## Idle until opened

Tests run as debug builds, so dev mode is present in every GUT run. Until F1
it only reads its command line in `_ready` and waits in `_input`: no
`_process`, no WorldState or EventBus listeners. The pages are built when the
book opens and freed when it closes. No cheat node exists until a cheat is
touched.
