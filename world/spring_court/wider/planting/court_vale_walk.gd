class_name CourtValeWalk
extends RefCounted
## Blossom Vale's main walk, composed (docs/lanes/court-planting-by-place.md,
## "Blossom Vale": the places, the hand-overs and the stretches; owner,
## 2026-12-06: "make a plan for each before just planting! also plans for
## transitions too", "make each place feel a little special"). You come up the
## lane from the court and walk it in this order:
##
##   A  the Petal Climb     the lane climbs bare turf. Petals lie on it before a
##                          single tree shows: they have blown over the rim.
##                          Half way, one bent blossom sapling, alone.
##   1  the Rim             between the two knolls the ground falls away. Bare,
##                          but for a slim sapling on each knoll's shoulder.
##   B  the Growing Wood    going down, the trees grow as you walk: saplings at
##                          your shoulder, then twice your height, then four
##                          times, blush deepening to pink. A window south to
##                          the Bee Tower; a low mass of blossom on the verge.
##   2  the Blossom         giant cherries in two rows, a dark colonnade under
##      Cathedral           one pink ceiling, an aisle row behind each and dark
##                          trees behind those. Petals lie the length of the
##                          nave and fall in it; blue at every column's foot.
##   C  the Turning         the fork. One white tree (a way divides here),
##                          petals of three colours under it.
##   3  the Wisteria Walk   the glade track under arched boughs hung with
##                          flower, pink at the fork turning lilac then blue-
##                          lilac; either side a border of daisy cushions,
##                          pink and powder-blue spires in runs, long grass
##                          behind, and mounds of rose and blue at its back.
##   D  the Blue Thread     at the ford the border opens upstream, a blue tree
##                          stands by (something is hidden near), and
##                          forget-me-nots run up both banks.
##   5  the Spring Pool     the stream's head: clear jade water in mossed
##                          boulders, a little fall into it, a pink bough over
##                          it from either side, dark trees behind, fern, rose
##                          mounds. Open on the side you come by.
##   4  the Glamour Glade   the walk thins and opens into sun; the border fans
##                          out round the lawn, which stays open (the story's).
##
## Each claims its ground: CourtValePlanting's fabric plants only what is left.

const Way := CourtValePlanting.Way
const Form := CourtValePlanting.Form

const POOL := Vector2(1006.0, 680.0)
const POOL_RADIUS := 9.0
const GLADE := Vector2(1150.0, 660.0)
const GLADE_RADIUS := 28.0
## Along the lane, from where it enters the vale (m): where the Rim begins and
## ends, and where the Growing Wood gives way to the Cathedral.
const RIM_FROM := 236.0
const RIM_TO := 264.0
const GROW_TO := 340.0
## The climb is bare this far either side of the lane.
const CLIMB_BARE := 78.0
## The Rim's two saplings, on the knolls' shoulders.
const RIM_SAPLINGS := [Vector2(707.0, 710.0), Vector2(731.0, 684.0)]
## The Cathedral: its columns stand this far off the lane's middle and this far
## apart along it; the aisle rows and the dark trees behind them.
const NAVE_OFF := 7.0
const NAVE_STEP := 12.0
const AISLE_OFF := 17.5
const WALL_OFF := 27.0
## The Wisteria Walk: a pair every WALK_STEP metres, trunks WALK_OFF from the
## track's middle, from WALK_FROM along it.
const WALK_FROM := 16.0
const WALK_STEP := 8.0
const WALK_OFF := 3.7
## The Spring Pool: the side you come by (bearing from the pool, +z is south)
## and the half-angle kept open there.
const POOL_DOOR := PI * 0.5
const POOL_DOOR_HALF := 0.95
## The fall comes in on the north side, through a notch in the boulders this wide (rad either side).
const FALL_NOTCH := 0.17
## The sill stone the fall slides over: its size, and how high its top stands over its ground
## (a boulder stands 0.63 m over its ground at size 1: tools/grove/plants.py BOULDER).
const FALL_SILL := 2.0
const BOULDER_RISE := 0.63

var content: CourtRegionContent
var lane: Way
var track: Way
var _lane_coarse: Way
var _track_coarse: Way
var _bounds := Rect2()
## Where the glade track leaves the lane (along the lane), where the track
## crosses the vale stream (along the track), and where the walk gives way to the glade.
var fork := 0.0
var ford := 0.0
var walk_end := 0.0
## The mill side (CourtValeMill): laid with the walk, because it goes on from the walk's lane.
var mill: CourtValeMill


func lay(c: CourtRegionContent) -> void:
	content = c
	lane = Way.of(CourtValePlanting.LANE, 499.0)
	track = Way.of(CourtValePlanting.TRACK)
	if lane.pts.size() < 2 or track.pts.size() < 2:
		return
	_lane_coarse = _thin(lane)
	_track_coarse = _thin(track)
	fork = lane.nearest(track.pts[0]).x
	var best := INF
	var t := 0.0
	while t < track.length:
		var q := track.at(t)
		var d := CourtHeight.distance_to_brook(q.x, q.y)
		if d < best:
			best = d
			ford = t
		t += 1.0
	walk_end = track.length - (GLADE_RADIUS + 6.0)
	_bounds = Rect2(lane.pts[0], Vector2.ZERO)
	for p in lane.pts:
		_bounds = _bounds.expand(p)
	for p in track.pts:
		_bounds = _bounds.expand(p)
	_bounds = _bounds.expand(GLADE).expand(POOL).grow(CLIMB_BARE + 45.0)
	mill = CourtValeMill.new()
	mill.lay(self)


static func _thin(w: Way) -> Way:
	var out := Way.new()
	for k in w.pts.size():
		if k % 3 == 0 or k == w.pts.size() - 1:
			out.pts.append(w.pts[k])
			out.run.append(w.run[k])
	out.length = w.length
	return out


func ready() -> bool:
	return lane != null and lane.pts.size() >= 2 and track != null and track.pts.size() >= 2


## Whether a composed place holds p: the fabric plants nothing there.
func claims(p: Vector2) -> bool:
	if not ready():
		return false
	if mill != null and mill.claims(p):
		return true
	if not _bounds.has_point(p):
		return false
	if p.distance_to(POOL) < 31.0 or p.distance_to(GLADE) < GLADE_RADIUS + 12.0:
		return true
	var l := _lane_coarse.nearest(p)
	if l.x < RIM_TO:
		if l.y < CLIMB_BARE:
			return true
	elif l.x < fork + 14.0 and l.y < 33.0:
		return true
	var t := _track_coarse.nearest(p)
	return t.y < 11.5 and t.x < walk_end + 4.0


func plant(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	if not ready():
		return
	_climb(plan, rng)
	_rim(plan, rng)
	_growing(plan, rng)
	_cathedral(plan, rng)
	_turning(plan, rng)
	_wisteria(plan, rng)
	_thread(plan, rng)
	_pool(plan, rng)
	_glade(plan, rng)
	if mill != null:
		mill.plant(plan, rng)


# --- A: the Petal Climb, and 1: the Rim ----------------------------------------------

func _climb(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	# petals before trees: none at the foot, a few, then more, thick at the rim
	var s := 60.0
	while s < RIM_TO:
		var g := clampf((s - 60.0) / (RIM_FROM - 60.0), 0.0, 1.0)
		var count := int(lerpf(0.0, 3.4, g ** 1.7) + rng.randf())
		for k in count:
			var p := lane.beside(s + rng.randf_range(-1.0, 1.0), 1.0, rng.randfn(0.0, 2.6 + 3.0 * g))
			plan.litter("blush", p, rng.randf() * TAU, rng.randf_range(0.8, 1.5))
		s += 1.6
	# one bent sapling, alone, half way up: bowed down the lane by the wind off the vale
	var at := lane.beside(150.0, -1.0, 7.5)
	if plan.tree(&"vale_thorn", 1, at, CourtValePlanting.lean_yaw(-lane.dir(150.0)), 0.62):
		for k in 16:
			var p := at - lane.dir(150.0) * rng.randf_range(0.0, 5.0) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.2, 2.6)
			plan.litter("blush", p, rng.randf() * TAU, rng.randf_range(0.9, 1.4))
		for k in 4:
			var p := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.8, 1.9)
			if CourtGlenPlanting.growable(p, 1.0):
				plan.flower("daisy_pink_patch_a", p, rng.randf() * TAU, rng.randf_range(0.8, 1.1))


func _rim(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	for k in RIM_SAPLINGS.size():
		var at: Vector2 = RIM_SAPLINGS[k]
		if plan.tree(&"vale_cherry_blush", Form.YOUNG, at, rng.randf() * TAU, 0.56 - 0.12 * k):
			for j in 10:
				plan.litter("blush", at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 3.4), rng.randf() * TAU, rng.randf_range(0.9, 1.4))
	# the petals lie thickest where the lane goes through
	var gate := lane.at((RIM_FROM + RIM_TO) * 0.5)
	for k in 70:
		var p := gate + Vector2(rng.randfn(0.0, 6.0), rng.randfn(0.0, 6.0))
		plan.litter("blush", p, rng.randf() * TAU, rng.randf_range(0.9, 1.6))


# --- B: the Growing Wood -------------------------------------------------------------

func _growing(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	# They grow as you walk: a sapling at your shoulder, then twice your height, then four times.
	# Not in ranks: thrown down as a wood seeds itself, close where they are small and in threes
	# and fours, with a forerunner or two (one grown tree out among the saplings, a sapling late
	# among the grown), and every shape a young cherry takes.
	var stood: Array[Vector3] = []   # x, z, the room it keeps
	for attempt in 900:
		var s := rng.randf_range(RIM_TO, GROW_TO - 2.0)
		var g := clampf((s - RIM_TO) / (GROW_TO - RIM_TO), 0.0, 1.0)
		var off := rng.randf_range(4.8, 31.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var p := lane.beside(s, 1.0, off)
		var room := lerpf(3.6, 9.8, g) * rng.randf_range(0.8, 1.25)
		var free := true
		for o in stood:
			if Vector2(o.x, o.y).distance_to(p) < minf(room, o.z):
				free = false
				break
		if not free:
			continue
		var size := lerpf(0.26, 1.12, g ** 0.85) * rng.randf_range(0.82, 1.2)
		var odd := rng.randf()
		if odd < 0.05 and g < 0.5:
			size = rng.randf_range(0.8, 1.0)        # a forerunner: grown, alone among the small
		elif odd > 0.93 and g > 0.5:
			size = rng.randf_range(0.3, 0.45)        # and a late seedling among the grown
		var species: StringName = &"vale_cherry_blush" if g + rng.randf_range(-0.14, 0.14) < 0.6 else &"vale_cherry"
		var form: int = Form.YOUNG if size < 0.55 else [Form.TALL, Form.UMBRELLA, Form.UMBRELLA, Form.TWIN, Form.LEANING, Form.WEEPING][rng.randi() % 6]
		var yaw := rng.randf() * TAU
		if form == Form.LEANING:
			yaw = CourtValePlanting.lean_yaw((lane.at(s) - p).rotated(rng.randf_range(-0.4, 0.4)))   # in over the lane
		if absf(off) > 24.0 and g > 0.45 and rng.randf() < 0.3:
			species = CourtValePlanting.DARK
			form = rng.randi() % 3
			size = rng.randf_range(0.7, 1.05)
		if not plan.tree(species, form, p, yaw, size):
			continue
		stood.append(Vector3(p.x, p.y, room))
		if species == CourtValePlanting.DARK:
			continue
		var colour := "blush" if species == &"vale_cherry_blush" else "pink"
		for k in 1 + rng.randi() % 4:
			plan.litter(colour, p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 1.0 + 5.0 * size), rng.randf() * TAU, rng.randf_range(0.9, 1.5))
	# pink cushions in drifts among the young ones, where the light still gets in: three or four
	# drifts, each a run of its own length, thick in its middle
	for d in 7:
		var s := rng.randf_range(RIM_TO + 2.0, lerpf(RIM_TO, GROW_TO, 0.72))
		var side := 1.0 if d % 2 == 0 else -1.0
		var heart := lane.beside(s, side, rng.randf_range(4.0, 20.0))
		var along := lane.dir(s).rotated(rng.randf_range(-0.7, 0.7))
		var length := rng.randf_range(5.0, 14.0)
		for k in int(length * 4.0):
			var t := rng.randfn(0.0, 0.36)
			var q := heart + along * t * length + along.orthogonal() * rng.randfn(0.0, 1.0 + 1.2 * (1.0 - minf(absf(t) * 2.0, 1.0)))
			if CourtGlenPlanting.growable(q, 1.0) and CourtLandHabitats.path_distance(q.x, q.y) > 2.2:
				CourtValePlanting.lay(plan, rng, "daisy_pink", q, 1.0 - minf(absf(t) * 2.2, 1.0), true)
	# its incident: a bough come down in full flower, lying along the verge
	var s0 := RIM_TO + (GROW_TO - RIM_TO) * 0.56
	for k in 4:
		var p := lane.beside(s0 + 2.2 * k, -1.0, 4.3 + 0.45 * k)
		plan.shrub(&"mound_rose", k, p, rng.randf() * TAU, [0.5, 0.74, 0.62, 0.42][k], 0.3)
		for j in 8:
			plan.litter("pink", p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.2, 2.6), rng.randf() * TAU, rng.randf_range(0.9, 1.4))
	# and the petals on the lane itself, more as the wood closes
	var along_lane := RIM_TO
	while along_lane < GROW_TO:
		var g := (along_lane - RIM_TO) / (GROW_TO - RIM_TO)
		for k in 1 + int(g * 2.0 + rng.randf()):
			plan.litter("blush" if g < 0.6 else "pink", lane.beside(along_lane, 1.0, rng.randfn(0.0, 3.2)), rng.randf() * TAU, rng.randf_range(0.9, 1.5))
		along_lane += 1.8


# --- 2: the Blossom Cathedral --------------------------------------------------------

func nave_to() -> float:
	return fork - 4.0


func _cathedral(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	var blue := FastNoiseLite.new()   # where the nave's blue pools (the floor is not striped with it)
	blue.seed = plan.content.seed + 23
	blue.frequency = 0.045
	var build := rng.randi()
	var s := GROW_TO + 5.0
	while s < nave_to():
		for side: float in [-1.0, 1.0]:
			# the columns: this is the one place in the wood that is set out, a pair facing across
			# the lane every twelve metres. But no two are one tree: four builds, each its own girth.
			var p := lane.beside(s + rng.randf_range(-0.7, 0.7), side, NAVE_OFF + rng.randf_range(-0.45, 0.45))
			build += 1 + rng.randi() % 2
			plan.tree(&"nave_cherry", build, p, rng.randf() * TAU, rng.randf_range(0.92, 1.1))
			# the aisle behind is the wood's again: a tall one most steps, sometimes none, and
			# where there is none a weeper or a wide old cherry fills under the roof
			var a := lane.beside(s + NAVE_STEP * 0.5 + rng.randf_range(-2.0, 2.0), side, AISLE_OFF + rng.randf_range(-2.4, 2.4))
			var roll := rng.randf()
			if roll < 0.62:
				build += 1
				plan.tree(&"nave_cherry", build, a, rng.randf() * TAU, rng.randf_range(0.72, 0.92))
			elif roll < 0.86:
				plan.tree(&"vale_cherry", Form.WEEPING if rng.randf() < 0.5 else Form.OLD, a, rng.randf() * TAU, rng.randf_range(1.15, 1.4))
		s += NAVE_STEP
	# the walls: behind the aisles the wood's own cherries, lower, in every shape, their crowns filling
	# the height under the nave's ceiling, and dark trees among them in twos and threes: between the
	# columns you see blossom and shade, not sky
	s = GROW_TO + 2.0
	var dark_run := 0
	while s < nave_to() + 8.0:
		for side: float in [-1.0, 1.0]:
			var p := lane.beside(s + rng.randf_range(-2.5, 2.5), side, WALL_OFF + rng.randf_range(-2.6, 4.0))
			if dark_run > 0 or rng.randf() < 0.2:
				dark_run = (dark_run - 1) if dark_run > 0 else rng.randi() % 3
				if plan.tree(CourtValePlanting.DARK, rng.randi() % 3, p, rng.randf() * TAU, rng.randf_range(0.85, 1.3)):
					for k in 1 + rng.randi() % 5:
						var q := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.4, 4.0)
						if CourtGlenPlanting.growable(q, 1.5):
							plan.fern(rng.randi() % 2, q, rng.randf() * TAU, rng.randf_range(0.9, 1.7))
			else:
				var form: int = [Form.UMBRELLA, Form.WIDE, Form.OLD, Form.WEEPING, Form.TWIN, Form.TALL][rng.randi() % 6]
				plan.tree(&"vale_cherry", form, p, rng.randf() * TAU, rng.randf_range(1.0, 1.42))
		s += rng.randf_range(7.5, 11.5)
	# the nave's floor: petals the whole length of it, thickest down the middle, drifted to one side
	# and the other as the wind left them
	s = GROW_TO
	while s < nave_to() + 4.0:
		var drift := 2.4 * sin(s * 0.11)
		for k in 8 + rng.randi() % 8:
			var p := lane.beside(s + rng.randf_range(-0.6, 0.6), 1.0, drift + rng.randfn(0.0, 6.5))
			plan.litter("pink", p, rng.randf() * TAU, rng.randf_range(0.9, 2.0))
		s += 1.2
	# and blue: pooled in the aisles and round the columns' feet where the field has it, a long
	# pool here, a column standing clear of it there
	s = GROW_TO - 2.0
	while s < nave_to() + 6.0:
		for k in 16:
			var off := rng.randf_range(NAVE_OFF - 2.6, WALL_OFF - 3.0) * (1.0 if rng.randf() < 0.5 else -1.0)
			var p := lane.beside(s + rng.randf_range(-0.8, 0.8), 1.0, off)
			var over := blue.get_noise_2d(p.x, p.y) + 0.12
			if over < 0.0 or rng.randf() > 0.3 + 0.7 * clampf(over / 0.3, 0.0, 1.0):
				continue
			if CourtGlenPlanting.growable(p, 1.0) and CourtLandHabitats.path_distance(p.x, p.y) > 2.4:
				CourtValePlanting.lay(plan, rng, "skybell", p, clampf(over / 0.3, 0.0, 1.0), true)
		s += 1.6


## Blue gathered at one tree's foot (a sign tree's: the wood's own blue lies in swathes): skybells,
## or the thread's forget-me-nots. Thick on one side, thinning round.
func _blue_foot(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, at: Vector2, count: int, from: float, to: float, thread: bool = false) -> void:
	var thick_side := rng.randf() * TAU
	for k in count:
		var a := thick_side + rng.randfn(0.0, 1.3)
		var r := lerpf(from, to, rng.randf() ** 0.8)
		var p := at + Vector2.from_angle(a) * r
		if CourtGlenPlanting.growable(p, 1.0):
			CourtValePlanting.lay(plan, rng, "forgetmenot" if thread else "skybell", p, 1.0 - (r - from) / maxf(to - from, 0.1), not thread)


# --- C: the Turning -------------------------------------------------------------------

## Where the white tree stands: in the fork, between the lane and the track.
func white_tree() -> Vector2:
	var between := (lane.dir(fork + 6.0) + track.dir(6.0)).normalized()
	return lane.at(fork) + between * 16.0


func _turning(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	var at := white_tree()
	# (wide and old: the one tree at the fork that has had room all its life)
	if not plan.tree(&"vale_cherry_white", Form.WIDE, at, rng.randf() * TAU, 1.2):
		return
	# petals of three colours meet under it: its own, the nave's, the walk's
	for k in 90:
		var p := at + Vector2.from_angle(rng.randf() * TAU) * 9.5 * sqrt(rng.randf())
		var toward_nave := (p - at).dot(-lane.dir(fork))
		var toward_walk := (p - at).dot(track.dir(8.0))
		var colour := "white"
		if rng.randf() < 0.45:
			colour = "pink" if toward_nave > toward_walk else "lilac"
		plan.litter(colour, p, rng.randf() * TAU, rng.randf_range(0.9, 1.6))


# --- 3: the Wisteria Walk, and D: the Blue Thread --------------------------------------

## The wisteria that hangs at t along the track: pink at the fork, turning
## lilac, then blue-lilac toward the ford and past it.
static func _hanging(t: float, k: int) -> StringName:
	if t < 38.0:
		return &"wisteria_pink" if t < 26.0 or k % 2 == 0 else &"wisteria"
	if t < 74.0:
		return &"wisteria"
	return &"wisteria_blue" if k % 3 == 1 else &"wisteria"


func _wisteria(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	var k := 0
	var t := WALK_FROM
	while t < walk_end:
		k += 1
		# toward the glade the pairs become single trees on alternate sides: the tunnel thins before it opens
		var thinning := t > walk_end - 42.0
		for side: float in [-1.0, 1.0]:
			if thinning and (k % 2 == 0) == (side > 0.0):
				continue
			# not a row of posts: each stands a little on or back, nearer or further, in one of four
			# shapes and its own size, and now and then one is missing and the light comes in
			if not thinning and rng.randf() < 0.1:
				continue
			var p := track.beside(t + rng.randf_range(-1.8, 1.8) + (1.5 if side > 0.0 else 0.0), side, WALK_OFF + rng.randf_range(-0.3, 1.1))
			if CourtHeight.distance_to_brook(p.x, p.y) < 7.0:
				continue   # the ford stays open to the sky and to the water
			# it leans in over the track, a little along it
			var across := (track.at(t) - p).normalized().rotated(rng.randf_range(-0.45, 0.45))
			# (the pink ones wear two of the four shapes and the blue the other two: a layer is a draw)
			var species := _hanging(t, k)
			var shape := rng.randi() % 4
			if species == &"wisteria_pink":
				shape = shape % 2
			elif species == &"wisteria_blue":
				shape = 2 + shape % 2
			plan.tree(species, shape, p, CourtValePlanting.lean_yaw(across), rng.randf_range(0.82, 1.18))
		t += WALK_STEP * rng.randf_range(0.8, 1.25) * (1.25 if thinning else 1.0)
	_borders(plan, rng)
	# behind the borders: mounds of rose and blue in ones, twos and threes, and between the groups a
	# weeping cherry in the walk's own lilac or a young one coming up
	t = WALK_FROM - 4.0
	var n := 0
	while t < walk_end - 6.0:
		for side: float in [-1.0, 1.0]:
			n += 1
			var p := track.beside(t + rng.randf_range(-3.0, 3.0) + (5.5 if side > 0.0 else 0.0), side, rng.randf_range(8.0, 11.0))
			if CourtHeight.distance_to_brook(p.x, p.y) < 6.0 or p.distance_to(POOL) < 22.0:
				continue
			var roll := rng.randf()
			if roll < 0.14:
				plan.tree(&"vale_cherry_lilac", Form.WEEPING if rng.randf() < 0.6 else Form.YOUNG, p, rng.randf() * TAU, rng.randf_range(0.5, 0.95))
				continue
			var species: StringName = &"mound_blue" if n % 3 != 0 else &"mound_rose"
			for m in 1 + rng.randi() % 3:
				var q := p + Vector2.from_angle(rng.randf() * TAU) * (2.2 * m)
				if CourtLandHabitats.path_distance(q.x, q.y) > 6.5:
					plan.shrub(species, n + m, q, rng.randf() * TAU, rng.randf_range(0.6, 1.35) * (1.0 - 0.18 * m))
		t += rng.randf_range(9.0, 16.0)


## The borders (the owner's first picture), as a gardener would set them and a spring would loosen
## them: bed after bed, each its own thing and its own length and depth, never the same mix for
## two metres. A bed is one of:
##   spires   a stand of one colour, short at the front and tall at the back, daisies at its feet
##   cushion  daisies right across the bed, a few spires of the other colour standing out of them
##   mixed    pink and blue in ones and twos with long grass through them
##   green    a rest for the eye: fern and long grass, no flower
##   breath   turf to the track's edge and one clump alone on it
func _borders(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	for side: float in [-1.0, 1.0]:
		var edge := func(t: float, off: float) -> Vector2: return track.beside(t, side, off)
		var open := func(t: float) -> bool:
			var mid := track.at(t)
			# the border opens at the ford, and wider on the upstream side: the way to the pool
			var upstream := track.beside(t, side, 4.0).distance_to(POOL) < mid.distance_to(POOL)
			return CourtHeight.distance_to_brook(mid.x, mid.y) < (9.0 if upstream else 4.5)
		beds(plan, rng, edge, 8.0, walk_end + 2.0, 2.1, open)


## Beds along an edge (see _borders). `edge.call(t, off)` is the point `off` metres back from the
## edge at `t` metres along it; the beds begin `front` metres back; `open.call(t)` is true where
## the edge is to stay bare.
static func beds(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, edge: Callable, from: float, to: float, front: float, open: Callable) -> void:
	var t := from
	var blue := rng.randf() < 0.5
	while t < to:
		var length := rng.randf_range(2.6, 8.5)
		var depth := rng.randf_range(2.2, 4.8)
		var roll := rng.randf()
		var kind := "spires" if roll < 0.4 else ("cushion" if roll < 0.6 else ("mixed" if roll < 0.76 else ("green" if roll < 0.9 else "breath")))
		if kind == "spires" or kind == "cushion":
			blue = not blue if rng.randf() < 0.75 else blue
		var tall := "spire_blue" if blue else "spire_pink"
		var other := "spire_pink" if blue else "spire_blue"
		var count := int(length * depth * (0.3 if kind == "breath" else (1.0 if kind == "green" else 2.0)))
		if kind == "breath":
			count = 0
			var at: Vector2 = edge.call(t + length * 0.5, front + depth * 0.5)
			if not open.call(t + length * 0.5):
				for k in 3:
					sow(plan, rng, tall, at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 0.7), 1.0)
		for k in count:
			var u := rng.randf()
			var at_t := t + u * length
			if at_t > to or open.call(at_t):
				continue
			# (a bed is deepest in its middle and comes forward to nothing at its ends)
			var room := depth * (0.35 + 0.65 * sin(u * PI))
			var back := rng.randf() ** 0.8
			var p: Vector2 = edge.call(at_t, front + back * room)
			match kind:
				"spires":
					if back < 0.22:
						sow(plan, rng, "daisy_pink", p, 0.3)
					else:
						plan.flower(patch(tall, back, rng), p, rng.randf() * TAU, rng.randf_range(0.85, 1.25) + 0.55 * back)
				"cushion":
					if rng.randf() < 0.88:
						sow(plan, rng, "daisy_pink", p, 0.4 + 0.6 * sin(u * PI))
					else:
						plan.flower(patch(other, 0.1, rng), p, rng.randf() * TAU, rng.randf_range(1.0, 1.5))
				"mixed":
					var pick := rng.randf()
					if pick < 0.3:
						plan.flower(patch(tall, 0.1, rng), p, rng.randf() * TAU, rng.randf_range(0.8, 1.4))
					elif pick < 0.55:
						plan.flower(patch(other, 0.1, rng), p, rng.randf() * TAU, rng.randf_range(0.8, 1.4))
					elif pick < 0.75:
						sow(plan, rng, "daisy_pink", p, 0.1)
					else:
						plan.long_grass(p, rng.randf() * TAU, rng.randf_range(0.8, 1.4))
				"green":
					if rng.randf() < 0.45 and CourtGlenPlanting.growable(p, 1.0):
						plan.fern(rng.randi() % 2, p, rng.randf() * TAU, rng.randf_range(0.9, 1.7))
					else:
						plan.long_grass(p, rng.randf() * TAU, rng.randf_range(0.9, 1.6))
		# long grass at the back of most beds, where the border gives way to the wood
		if kind != "breath":
			for k in int(length * 0.7):
				var at_t := t + rng.randf() * length
				if at_t < to and not open.call(at_t):
					plan.long_grass(edge.call(at_t, front + depth + rng.randf_range(0.0, 1.6)), rng.randf() * TAU, rng.randf_range(0.9, 1.5))
		t += length + (rng.randf_range(0.4, 2.2) if rng.randf() < 0.3 else 0.0)


static func sow(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, kind: String, p: Vector2, depth: float) -> void:
	CourtValePlanting.lay(plan, rng, kind, p, depth)


static func patch(kind: String, depth: float, rng: RandomNumberGenerator) -> String:
	return CourtValePlanting.patch(kind, depth, rng)


## The stream between the pool and the ford, as points down it.
func _stream() -> PackedVector2Array:
	var out := PackedVector2Array()
	var cross := track.at(ford)
	for b: Dictionary in CourtHeight.brooks():
		if b["id"] != &"vale_stream":
			continue
		for p: Vector2 in (b["points"] as PackedVector2Array):
			out.append(p)
			if p.distance_to(cross) < 3.5:
				break
	return out


func _thread(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	var stream := _stream()
	if stream.size() < 2:
		return
	# forget-me-nots up both banks from the ford to the pool: the thread you follow
	for k in stream.size() - 1:
		var a := stream[k]
		var b := stream[k + 1]
		var along := (b - a).normalized()
		var across := Vector2(-along.y, along.x)
		for side: float in [-1.0, 1.0]:
			for j in 9:
				var p := a.lerp(b, rng.randf()) + across * side * rng.randf_range(2.8, 5.6)
				if CourtGlenPlanting.growable(p, 2.6) and p.distance_to(POOL) > POOL_RADIUS + 1.0:
					sow(plan, rng, "forgetmenot", p, 1.0 - float(j) / 9.0)
	# the blue tree: something is hidden near. On the far bank from the way you take, so it is seen across the water
	var cross := track.at(ford)
	var up := (POOL - cross).normalized()
	var at := cross + up * 9.5 + Vector2(-up.y, up.x) * 10.5
	# (a weeping one: nothing else at the ford hangs to the water)
	if not plan.tree(&"vale_cherry_blue", Form.WEEPING, at, rng.randf() * TAU, 1.12):
		at = cross + up * 9.5 - Vector2(-up.y, up.x) * 10.5
		plan.tree(&"vale_cherry_blue", Form.WEEPING, at, rng.randf() * TAU, 1.12)
	_blue_foot(plan, rng, at, 14, 1.0, 4.2, true)


# --- 5: the Spring Pool ---------------------------------------------------------------

## Whether a bearing from the pool is in the side you come by.
static func _in_door(a: float, extra: float = 0.0) -> bool:
	return absf(angle_difference(a, POOL_DOOR)) < POOL_DOOR_HALF + extra


static func _round_pool(a: float, r: float) -> Vector2:
	return POOL + Vector2.from_angle(a) * r


func _pool(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	# the boulders, round three sides, as a fall of rock lies and not as a necklace: three heaps (the
	# great one where the water comes in, one on the west bank, a lesser on the east) and between them
	# the bank is lesser stones at its foot and fern on it. In each heap the stones are every
	# size, the biggest low and in the water (the bank is 1.3 to 2 m over the water: they are its face).
	var north := -PI * 0.5
	var heaps := [[north, 0.55, 1.0], [north - 1.25, 0.34, 0.8], [north + 1.05, 0.3, 0.62]]   # bearing, spread, how great
	var n := 0
	var a := POOL_DOOR + POOL_DOOR_HALF
	while a < POOL_DOOR + TAU - POOL_DOOR_HALF:
		var off_north := absf(angle_difference(a, north))
		var heap := 0.0
		for h: Array in heaps:
			var d := angle_difference(a, h[0]) / float(h[1])
			heap = maxf(heap, float(h[2]) * exp(-d * d))
		n += 1
		# (the notch the water comes through is left for the fall's own stones, below)
		if off_north > FALL_NOTCH:
			# at the bank's foot: always something, great in a heap and small between
			plan.stone(n, _round_pool(a, POOL_RADIUS - 0.5 + rng.randf_range(-0.5, 0.4)), rng.randf() * TAU, lerpf(rng.randf_range(1.7, 2.7), rng.randf_range(2.6, 4.2), heap))
			# on the bank: only in a heap
			if rng.randf() < heap * 1.25:
				plan.stone(n + 1, _round_pool(a + rng.randf_range(-0.1, 0.14), POOL_RADIUS + 1.9 + rng.randf_range(-0.4, 0.9)), rng.randf() * TAU, rng.randf_range(1.2, 2.2) + 2.6 * heap * rng.randf())
		if rng.randf() < heap and off_north > FALL_NOTCH * 0.5:
			# and behind and between, so a heap has a back to it; one of them small, fallen further
			plan.stone(n + 2, _round_pool(a + rng.randf_range(-0.12, 0.12), POOL_RADIUS + 4.6 + rng.randf_range(0.0, 2.6)), rng.randf() * TAU, rng.randf_range(1.0, 3.0) * (0.6 + 0.6 * heap))
		if heap < 0.35 and rng.randf() < 0.7:
			# between the heaps the bank is fern and moss
			var q := _round_pool(a + rng.randf_range(-0.08, 0.08), POOL_RADIUS + rng.randf_range(1.2, 3.4))
			if CourtGlenPlanting.growable(q, 0.6):
				plan.fern(rng.randi() % 2, q, rng.randf() * TAU, rng.randf_range(1.0, 1.9))
		a += rng.randf_range(0.13, 0.24)
	# the fall: a great stone either side of the notch, a low sill between them that the water
	# slides over (CourtValeWalk.cascades), and one behind, so it comes out of the heap and not off a bank
	for side: float in [-1.0, 1.0]:
		plan.stone(1 if side > 0.0 else 2, _round_pool(north + side * (FALL_NOTCH + 0.13), POOL_RADIUS + 1.4), 0.7 * side, 4.4 + 0.4 * side)
	plan.stone(0, _round_pool(north, POOL_RADIUS + 2.6), 0.4, FALL_SILL)
	plan.stone(2, _round_pool(north + 0.04, POOL_RADIUS + 6.0), 1.9, 4.0)
	# smaller bare stones in the shallows all round, and a few on the shore you come down to:
	# seen through the water
	for k in 40:
		a = rng.randf() * TAU
		var r := POOL_RADIUS + rng.randf_range(-2.4, 0.5)
		if _in_door(a, -0.3) and r > POOL_RADIUS - 0.5 and rng.randf() < 0.7:
			continue   # the shore you come down to is mostly turf
		plan.stone(k, _round_pool(a, r), rng.randf() * TAU, rng.randf_range(0.6, 1.5), true)
	# moss and fern in the boulders' feet
	for k in 30:
		a = rng.randf() * TAU
		if _in_door(a, -0.2):
			continue
		var p := _round_pool(a, POOL_RADIUS + rng.randf_range(1.6, 7.0))
		if k % 3 == 0:
			plan.plant(&"moss_mound", p, rng.randf() * TAU, rng.randf_range(1.0, 1.9), 140.0, false)
		elif CourtGlenPlanting.growable(p, 1.0):
			plan.fern(rng.randi() % 2, p, rng.randf() * TAU, rng.randf_range(1.0, 1.8))
	# a pink bough over the water from either side of the fall
	# (one leaning out over it, one wide and low on the other bank)
	var east := _round_pool(-0.55, 14.5)
	plan.tree(&"vale_cherry", Form.LEANING, east, CourtValePlanting.lean_yaw(POOL - east), 1.26)
	plan.tree(&"vale_cherry_rose", Form.WIDE, _round_pool(PI + 0.52, 15.0), rng.randf() * TAU, 0.95)
	# the dark behind them: what the jade and the pink are seen against
	var build := 0
	for spot: Array in [[north + 0.42, 22.0], [north - 0.5, 23.5], [north - 0.05, 27.0], [north + 1.0, 25.0], [north - 1.1, 26.0]]:
		build += 1
		plan.tree(CourtValePlanting.DARK, build, _round_pool(spot[0], spot[1]), rng.randf() * TAU, rng.randf_range(1.05, 1.3))
	# rose mounds between the boulders and the trees
	for spot: Array in [[north - 0.85, 14.5], [north + 0.2, 16.0], [north + 1.25, 13.5], [PI - 0.1, 13.0]]:
		build += 1
		plan.shrub(&"mound_rose", build, _round_pool(spot[0], spot[1]), rng.randf() * TAU, rng.randf_range(0.9, 1.25))
	# the thread arrives: blue along the shore either side of where the stream leaves
	for k in 80:
		a = POOL_DOOR + rng.randf_range(-1.0, 1.0) * (POOL_DOOR_HALF + 0.25)
		var p := _round_pool(a, POOL_RADIUS + rng.randf_range(0.7, 4.2))
		if CourtGlenPlanting.growable(p, 2.6):
			sow(plan, rng, "forgetmenot", p, 1.0 - absf(angle_difference(a, POOL_DOOR)) / (POOL_DOOR_HALF + 0.25))
	# and its petals on the turf and at the water's edge
	for k in 46:
		var p := _round_pool(rng.randf() * TAU, POOL_RADIUS + rng.randf_range(0.2, 9.0))
		if not CourtGlenPlanting.water(p):
			plan.litter("pink", p, rng.randf() * TAU, rng.randf_range(0.9, 1.5))


# --- 4: the Glamour Glade -------------------------------------------------------------

func _glade(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	# the way in: the track's mouth, kept open
	var mouth := (track.at(walk_end) - GLADE).angle()
	# the walk's borders fan out round the lawn: the same beds, bent round it (measured along its rim)
	var rim := GLADE_RADIUS + 1.0
	var edge := func(t: float, off: float) -> Vector2: return GLADE + Vector2.from_angle(t / rim) * (rim + off)
	var open := func(t: float) -> bool: return absf(angle_difference(t / rim, mouth)) < 0.26
	beds(plan, rng, edge, 0.0, TAU * rim, 0.3, open)
	# behind them mounds in groups, and the wood's edge brought in to stand over the border here
	# and there: a weeper, a wide old one, a pair of young
	var n := 0
	var a := -PI
	while a < PI:
		n += 1
		if absf(angle_difference(a, mouth)) > 0.42:
			var p := GLADE + Vector2.from_angle(a + rng.randf_range(-0.08, 0.08)) * (GLADE_RADIUS + rng.randf_range(8.0, 11.5))
			if rng.randf() < 0.3:
				var form: int = [Form.WEEPING, Form.WIDE, Form.YOUNG, Form.LEANING][rng.randi() % 4]
				var yaw := CourtValePlanting.lean_yaw(GLADE - p) if form == Form.LEANING else rng.randf() * TAU
				plan.tree(&"vale_cherry_lilac" if rng.randf() < 0.6 else &"vale_cherry_blush", form, p, yaw, rng.randf_range(0.45, 0.7) if form == Form.YOUNG else rng.randf_range(0.85, 1.15))
			else:
				for m in 1 + rng.randi() % 3:
					plan.shrub(&"mound_rose" if n % 3 != 0 else &"mound_blue", n + m, p + Vector2.from_angle(rng.randf() * TAU) * (2.0 * m), rng.randf() * TAU, rng.randf_range(0.6, 1.35))
		a += rng.randf_range(0.24, 0.46)


# --- what the places hand the region besides plants -----------------------------------

## Petals in the air: over the rim before any tree, down the nave, under the
## white tree, over the pool. [[fx id, Vector3(x, height over the ground, z)]]
static func effects(content: CourtRegionContent) -> Array:
	var out: Array = []
	var walk := CourtValeWalk.new()
	walk.lay(content)
	if not walk.ready():
		return out
	out.append_array(CourtValeMill.effects(content))
	var rim := walk.lane.at(RIM_FROM + 6.0)
	out.append([&"fx_cherry_petals", Vector3(rim.x, 3.0, rim.y)])
	var s := GROW_TO + 18.0
	while s < walk.nave_to():
		var p := walk.lane.at(s)
		out.append([&"fx_cherry_petals", Vector3(p.x, 11.0, p.y)])
		s += 34.0
	var white := walk.white_tree()
	out.append([&"fx_cherry_petals", Vector3(white.x, 8.0, white.y)])
	var bough := _round_pool(-0.55, 10.0)
	out.append([&"fx_cherry_petals", Vector3(bough.x, 7.0, bough.y)])
	return out


## The Spring Pool's little fall: over the boulders on its north side, into the water.
static func cascades(content: CourtRegionContent) -> Array[Dictionary]:
	var all := _pool_cascade(content)
	all.append_array(CourtValeMill.cascades(content))
	return all


static func _pool_cascade(content: CourtRegionContent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not content.owns(POOL):
		return out
	var level := NAN
	for lake: Dictionary in CourtHeight.lakes():
		if lake["id"] == &"spring_pool":
			level = lake["level"]
	if is_nan(level):
		return out
	# from the sill stone's top down into the water
	var lip := _round_pool(-PI * 0.5, POOL_RADIUS + 2.3)
	var foot := _round_pool(-PI * 0.5, POOL_RADIUS - 1.6)
	var top := maxf(WorldHeight.height_at(lip.x, lip.y) + BOULDER_RISE * FALL_SILL * 0.92, level + 1.6)
	out.append({"top": Vector3(lip.x, top, lip.y), "foot": Vector3(foot.x, level + 0.02, foot.y), "width": 1.5})
	return out
