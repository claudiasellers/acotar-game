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
##   2  the Blossom         giant cherries in pairs across the lane, a dark
##      Cathedral           colonnade under one pink ceiling: wide bays and
##                          close piers, the great trees at the great beats
##                          (CourtValePlanting.rhythm); the aisle and the wall
##                          behind are the same figure an octave down each.
##                          Petals lie the length of the nave and fall in it;
##                          blue pools in the wide bays.
##   C  the Turning         the fork. One white tree (a way divides here),
##                          petals of three colours under it.
##   3  the Wisteria Walk   the glade track under arched boughs hung with
##                          flower, pink at the fork turning lilac, blue at
##                          the water, lilac again: a roof with light let in
##                          at a family of intervals, the great trees by the
##                          windows and leaning to them. Either side one
##                          border the whole way: a ribbon of daisy cushions,
##                          pink and powder-blue spires in drifts that cross
##                          the track, deep where a window lights them, long
##                          grass behind, mounds of blue at a window's back.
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
## The Cathedral: its columns stand this far off the lane's middle, in bays no longer than
## NAVE_BAY (CourtValePlanting.rhythm: 6.7 to 17.5 m, a long bay beside a short one); the aisle
## trees and the wall behind them are the same figure an octave down, AISLE_OFF and WALL_OFF out.
const NAVE_OFF := 7.0
const NAVE_BAY := 17.5
const AISLE_OFF := 17.5
const WALL_OFF := 27.0
const WALL_GRAIN := 10.5
## The Wisteria Walk, from WALK_FROM along the track, trunks about WALK_OFF from its middle. It is
## cut into phrases no longer than WALK_PHRASE and each phrase, on each side for itself, into
## trees no further apart than WALK_GRAIN. At a phrase's first cut the roof opens (a window: no
## tree within WINDOW of it on either side); at its second cuts it opens on one side
## (HALF_WINDOW); at the cuts below those a pair stands face to face.
const WALK_FROM := 16.0
const WALK_OFF := 3.7
const WALK_PHRASE := 30.0
const WALK_GRAIN := 7.5
const WINDOW := 5.0
const HALF_WINDOW := 4.0
const FORD_WINDOW := 7.0
## The borders: how deep under a closed roof and in a window's light, and how thick they stand
## (patches a square metre; cushions a metre of the edge).
const BORDER_SHADE := 2.8
const BORDER_LIGHT := 6.2
const BORDER_THICK := 1.9
const RIBBON_THICK := 1.7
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
## The walk's wisterias as planted, Vector3(along the track, side, size): the borders ask them for the light.
var _hung: Array[Vector3] = []
## Its windows, Vector3(along, half width, side: 0 both, or the one side it opens on).
var _windows: Array[Vector3] = []
var _tone: FastNoiseLite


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
	# (from here each place has its own dice: CourtValePlanting.dice)
	_cathedral(plan, CourtValePlanting.dice(content, "cathedral"))
	_turning(plan, CourtValePlanting.dice(content, "turning"))
	_wisteria(plan, CourtValePlanting.dice(content, "wisteria"))
	_thread(plan, CourtValePlanting.dice(content, "thread"))
	_pool(plan, CourtValePlanting.dice(content, "pool"))
	_glade(plan, CourtValePlanting.dice(content, "glade"))
	if mill != null:
		mill.plant(plan, CourtValePlanting.dice(content, "mill"))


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
	var from := GROW_TO + 5.0
	var to := nave_to()
	# The columns: a pair faces across the lane at every mark of the nave's rhythm, so the bays come
	# long and short (a wide bay, then piers standing close) and no two bays in a row are one bay.
	# What a column is goes by its depth in the rhythm, not by dice: the great beats are the great
	# trees, standing a little further back, and every column of a depth is the same build of the
	# four, its partner across the lane the next build (siblings, not twins).
	var columns := CourtValePlanting.rhythm(from, to, NAVE_BAY, rng)
	columns.push_front(Vector2(from, 1.0))
	columns.append(Vector2(to, 1.0))
	var sway := FastNoiseLite.new()   # a column stands a little on or back of its place, as its neighbours do
	sway.seed = plan.content.seed + 29
	sway.frequency = 1.0 / 40.0
	for k in columns.size():
		var s := columns[k].x
		var depth := int(columns[k].y)
		var size: float = [1.15, 1.08, 1.0, 0.94][mini(depth, 3)]
		for side: float in [-1.0, 1.0]:
			var along := s + 1.1 * sway.get_noise_2d(s, 40.0 * side)
			var p := lane.beside(along, side, NAVE_OFF + (size - 1.0) * 3.2 + 0.5 * sway.get_noise_2d(s * 2.0, 90.0 * side))
			plan.tree(&"nave_cherry", depth + (1 if side > 0.0 else 0), p, rng.randf() * TAU, size * rng.randf_range(0.98, 1.03))
	# The aisles are the nave's figure an octave down: every bay is cut again at its golden section,
	# and what stands there behind the columns goes by the bay. A wide bay has room for a nave tree
	# of the second size; a middling one is filled under the roof by a wide old cherry or a weeper;
	# where the piers stand close there is nothing behind them, and it is dark.
	for k in columns.size() - 1:
		var lo := columns[k].x
		var bay := columns[k + 1].x - lo
		for side: float in [-1.0, 1.0]:
			var cut := 0.618 if (k % 2 == 0) == (side > 0.0) else 0.382
			var a := lane.beside(lo + bay * cut, side, AISLE_OFF + (1.6 if bay > 13.0 else -0.8))
			if bay > 13.0:
				plan.tree(&"nave_cherry", k + (2 if side > 0.0 else 0), a, rng.randf() * TAU, lerpf(0.78, 0.92, clampf((bay - 13.0) / 4.5, 0.0, 1.0)))
			elif bay > 9.0:
				plan.tree(&"vale_cherry", Form.OLD if (k % 2 == 0) == (side > 0.0) else Form.WEEPING, a, rng.randf() * TAU, rng.randf_range(1.18, 1.36))
	# The walls, an octave down again: the wood's own cherries, lower, their crowns filling the height
	# under the nave's ceiling, greater at the great marks and further back at the small ones. Behind
	# a wide bay they are blossom, and the bay glows; behind close piers they are the dark tree, so
	# the dark comes in twos and threes where the columns crowd, and between the columns you see
	# blossom and shade, not sky.
	for side: float in [-1.0, 1.0]:
		for mark in CourtValePlanting.rhythm(from - 3.0, to + 8.0, WALL_GRAIN, rng):
			var depth := int(mark.y)
			var p := lane.beside(mark.x, side, WALL_OFF + 1.1 * (depth - 2) + rng.randf_range(-0.6, 0.6))
			if _bay(columns, mark.x) < 10.0:
				if plan.tree(CourtValePlanting.DARK, depth, p, rng.randf() * TAU, lerpf(1.3, 0.85, clampf(depth / 4.0, 0.0, 1.0))):
					for j in 2 + depth:
						var q := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.4, 4.0)
						if CourtGlenPlanting.growable(q, 1.5):
							plan.fern(rng.randi() % 2, q, rng.randf() * TAU, rng.randf_range(0.9, 1.7))
			else:
				var form: int = [Form.WIDE, Form.OLD, Form.UMBRELLA, Form.TWIN, Form.WEEPING, Form.TALL][mini(depth, 5)]
				plan.tree(&"vale_cherry", form, p, rng.randf() * TAU, lerpf(1.42, 1.0, clampf(depth / 4.0, 0.0, 1.0)) * rng.randf_range(0.96, 1.04))
	# the nave's floor: petals the whole length of it, thickest down the middle, drifted to one side
	# and the other as the wind left them
	var s := GROW_TO
	while s < to + 4.0:
		var drift := 5.0 * sway.get_noise_2d(s * 1.6, 200.0)
		for k in 8 + rng.randi() % 8:
			var p := lane.beside(s + rng.randf_range(-0.6, 0.6), 1.0, drift + rng.randfn(0.0, 6.5))
			plan.litter("pink", p, rng.randf() * TAU, rng.randf_range(0.9, 2.0))
		s += 1.2
	# and blue: it pools where the field has it, a great pool with lesser ones off it and specks off
	# those, and it has it most in the wide bays, where the light comes down; close piers stand clear
	var blue := FastNoiseLite.new()
	blue.seed = plan.content.seed + 23
	blue.frequency = 0.04
	blue.fractal_type = FastNoiseLite.FRACTAL_FBM
	blue.fractal_octaves = 3
	s = GROW_TO - 2.0
	while s < to + 6.0:
		var wide := clampf((_bay(columns, s) - 8.0) / 8.0, 0.0, 1.0)
		for k in 16:
			var off := rng.randf_range(NAVE_OFF - 2.6, WALL_OFF - 3.0) * (1.0 if rng.randf() < 0.5 else -1.0)
			var p := lane.beside(s + rng.randf_range(-0.8, 0.8), 1.0, off)
			var over := blue.get_noise_2d(p.x, p.y) + 0.02 + 0.2 * wide
			if over < 0.0 or rng.randf() > 0.3 + 0.7 * clampf(over / 0.3, 0.0, 1.0):
				continue
			if CourtGlenPlanting.growable(p, 1.0) and CourtLandHabitats.path_distance(p.x, p.y) > 2.4:
				CourtValePlanting.lay(plan, rng, "skybell", p, clampf(over / 0.3, 0.0, 1.0), true)
		s += 1.6


## How long the bay is that `s` along the lane lies in (between two columns).
static func _bay(columns: Array[Vector2], s: float) -> float:
	for k in columns.size() - 1:
		if s <= columns[k + 1].x:
			return columns[k + 1].x - columns[k].x
	return NAVE_BAY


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

## The wisteria that hangs at t along the track: pink at the fork, lilac between, blue-lilac
## where the walk comes to the water, lilac again to the glade. The colours change the way a drift
## ends, not at a line: a run of one, then an outlier or two of the next before it takes over.
func _hanging(t: float) -> StringName:
	var n := _tone.get_noise_1d(t)
	if t + 34.0 * n < 44.0:
		return &"wisteria_pink"
	if absf(t - ford) + 30.0 * n < 34.0:
		return &"wisteria_blue"
	return &"wisteria"


func _wisteria(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	_tone = FastNoiseLite.new()
	_tone.seed = plan.content.seed + 31
	_tone.frequency = 1.0 / 45.0
	_tone.fractal_type = FastNoiseLite.FRACTAL_FBM
	_tone.fractal_octaves = 3
	_hung.clear()
	_windows.clear()
	# The ford is the walk's great window, open to the sky and to the water: and it is as wide as the
	# land keeps it, for the head spring's own ground lies across the track beyond the water and no
	# tree may stand on it. So the walk is two tunnels with the ford's light between them, and its
	# rhythm is cut to what can be planted. The glade the walk ends in is a window too.
	var gap := Vector2(ford - FORD_WINDOW, ford + FORD_WINDOW)
	while gap.x > WALK_FROM + 20.0 and _kept(gap.x - 3.0):
		gap.x -= 3.0
	while gap.y < walk_end - 20.0 and _kept(gap.y + 3.0):
		gap.y += 3.0
	gap += Vector2(-3.0, 3.0)   # (the first ground either way that a tree can stand on)
	_windows.append(Vector3((gap.x + gap.y) * 0.5, (gap.y - gap.x) * 0.5, 0.0))
	_windows.append(Vector3(walk_end + 12.0, 12.0, 0.0))
	var thin_from := walk_end - 26.0
	# marks: [along, side, role, depth]. Role 0 a pair's tree, 1 one that stands alone at a mark, 2 the rest.
	var marks: Array = []
	var halves := 0
	for stretch: Vector2 in [Vector2(WALK_FROM, gap.x), Vector2(gap.y, walk_end)]:
		var phrases := CourtValePlanting.rhythm(stretch.x, stretch.y, WALK_PHRASE, rng)
		var cuts: Array[float] = [stretch.x]
		for m in phrases:
			cuts.append(m.x)
			match int(m.y):
				0:
					_windows.append(Vector3(m.x, WINDOW, 0.0))
				1:
					# the roof opens on one side, turn about; on the other one tree stands at the mark
					halves += 1
					var open_side := 1.0 if halves % 2 == 0 else -1.0
					_windows.append(Vector3(m.x, HALF_WINDOW, open_side))
					marks.append([m.x, -open_side, 1, 0])
				_:
					for side: float in [-1.0, 1.0]:
						marks.append([m.x, side, 0, 0])
		cuts.append(stretch.y)
		# a pair at the walk's mouth, and one either side of the ford
		for side: float in [-1.0, 1.0]:
			marks.append([stretch.x if stretch.x < ford else stretch.x + 0.5, side, 0, 0])
			if stretch.y < ford:
				marks.append([stretch.y - 0.5, side, 0, 0])
		# between the phrases' marks each side keeps its own time
		for side: float in [-1.0, 1.0]:
			for k in cuts.size() - 1:
				for m in CourtValePlanting.rhythm(cuts[k], cuts[k + 1], WALK_GRAIN, rng):
					marks.append([m.x, side, 2, int(m.y)])
	for mark: Array in marks:
		var t: float = mark[0]
		var side: float = mark[1]
		var role: int = mark[2]
		var depth: int = mark[3]
		# toward the glade the walk thins the way it was made: it loses its smallest marks first
		if role == 2 and t > thin_from and depth > 1 - int((t - thin_from) / 13.0):
			continue
		# the nearest window that opens over this side: how far its edge is, and which way it lies
		var light := INF
		var toward := 0.0
		var inside := false
		for w in _windows:
			if w.z != 0.0 and w.z != side:
				continue
			var d := absf(t - w.x) - w.y
			if d < 0.0 and role != 1:
				inside = true
			if d < light:
				light = d
				toward = signf(w.x - t)
		if inside:
			continue
		light = maxf(light, 0.0)
		# A tree by a window has had the light all its life: it is the greatest, and it leans to it.
		# Deep in a phrase they are slighter and go straight up. So size and lean change along the
		# walk as the light does, neighbour like neighbour, and not tree by tree.
		var size := lerpf(1.24, 0.84, smoothstep(0.0, 16.0, light)) * (1.0 - 0.04 * depth) * rng.randf_range(0.97, 1.03)
		if role == 0:
			size = maxf(size, 1.02)
		var p := track.beside(t, side, WALK_OFF + 0.15 + 1.6 * (size - 0.84))
		if CourtHeight.distance_to_brook(p.x, p.y) < 7.0:
			continue
		var pull := toward * (1.0 - smoothstep(0.0, 12.0, light))
		var lean := ((track.at(t) - p).normalized() + track.dir(t) * pull * 0.75).normalized()
		# the shape goes by what the tree is: a pair's is the arch, a window's the low one that
		# reaches furthest over, the rest the tall straight one and now and then the twin
		# (the pink wear the first two shapes of the four and the blue the other two: a layer is a draw)
		var species := _hanging(t)
		var shape := 0 if role == 0 else (1 if light < 3.5 else (3 if depth % 2 == 0 else 2))
		if species == &"wisteria_pink":
			shape = shape % 2
		elif species == &"wisteria_blue":
			shape = 2 + shape % 2
		if plan.tree(species, shape, p, CourtValePlanting.lean_yaw(lean), size):
			_hung.append(Vector3(t, side, size))
	_borders(plan, rng)
	# Behind the borders, where a window lets the sun down: mounds of blue as a family, one great
	# and the rest lesser the further from it, one of rose among them at a whole window; and through
	# a whole window, set back, a weeping cherry in the walk's own lilac.
	var n := 0
	for w in _windows:
		if w.y > WINDOW + 0.1:
			continue   # (the ford's and the glade's are not the walk's to dress here)
		n += 1
		for side: float in [-1.0, 1.0]:
			if w.z != 0.0 and w.z != side:
				continue
			var count := 4 if w.z == 0.0 else 2
			var turn := 1.0 if (n % 2 == 0) == (side > 0.0) else -1.0
			for m in count:
				var step := (0.0 if m == 0 else (2.9 if m == 1 else (-2.6 if m == 2 else 5.4))) * turn
				var q := track.beside(w.x + step + rng.randf_range(-0.5, 0.5), side, 10.6 + 0.7 * m + rng.randf_range(-0.4, 0.4))
				if CourtHeight.distance_to_brook(q.x, q.y) < 6.0 or q.distance_to(POOL) < 22.0 or CourtLandHabitats.path_distance(q.x, q.y) < 6.5:
					continue
				plan.shrub(&"mound_rose" if (w.z == 0.0 and m == 1) else &"mound_blue", n + m, q, rng.randf() * TAU, [1.35, 1.0, 0.8, 0.62][m])
			if w.z == 0.0 and (n % 2 == 0) == (side > 0.0):
				var back := track.beside(w.x - 1.5 * turn, side, 15.5)
				if CourtHeight.distance_to_brook(back.x, back.y) > 6.0 and back.distance_to(POOL) > 22.0:
					plan.tree(&"vale_cherry_lilac", Form.WEEPING, back, rng.randf() * TAU, 0.95)


## Whether no tree may stand beside the track at t, on one side or the other (the land's kept
## ground, or the water).
func _kept(t: float) -> bool:
	for side: float in [-1.0, 1.0]:
		var p := track.beside(t, side, WALK_OFF + 0.5)
		if CourtLandHabitats.keep_open(p.x, p.y) or CourtHeight.distance_to_brook(p.x, p.y) < 7.0:
			return true
	return false


## How much sky the walk's roof lets down at t along the track on one side: 1 in a window, 0 under
## trees standing close. (A wide gap between two trees is a small window of its own.)
func _light(t: float, side: float) -> float:
	var sum := 0.0
	for at: float in [t - 2.0, t, t + 2.0]:
		var cover := 0.0
		for tree in _hung:
			var reach := 5.2 * tree.z
			var d := absf(tree.x - at)
			if d < reach:
				cover += (1.0 - d / reach) * (1.0 if tree.y == side else 0.45)
		sum += 1.0 - clampf(cover / 1.3, 0.0, 1.0)
	return sum / 3.0


## The borders (the owner's first picture), both sides of the walk its whole length.
func _borders(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	for side: float in [-1.0, 1.0]:
		var edge := func(t: float, off: float) -> Vector2: return track.beside(t, side, off)
		var open := func(t: float) -> bool:
			var mid := track.at(t)
			# the border opens at the ford, and wider on the upstream side: the way to the pool
			var upstream := track.beside(t, side, 4.0).distance_to(POOL) < mid.distance_to(POOL)
			return CourtHeight.distance_to_brook(mid.x, mid.y) < (9.0 if upstream else 4.5)
		var light := func(t: float) -> float: return _light(t, side)
		# pink leads at the fork and blue at the water, as overhead; between, whichever the field has
		var lead := func(t: float) -> float:
			return 0.14 - 0.36 * (1.0 - smoothstep(24.0, 64.0, t)) + 0.3 * (1.0 - smoothstep(0.0, 44.0, absf(t - ford)))
		drifts(plan, rng, edge, 8.0, walk_end + 2.0, 2.1, open, light, lead)


## A border along an edge, the way a gardener sets one and a spring loosens it. `edge.call(t, off)`
## is the point `off` metres back from the edge at `t` metres along it; the border begins `front`
## metres back; `open.call(t)` is true where the edge is to stay bare; `light.call(t)` is how much
## sky reaches it there (0..1); `lead.call(t)` leans the colour there (+ blue, - pink).
##
## It is one thing its whole length, and it has an order from front to back: a ribbon of pink
## daisy cushions at the edge, never broken; then spires, short at the front and tall at the back;
## then long grass feathering into the wood. What changes along it changes for a reason and at
## more than one scale (CourtValePlanting.rhythm's kind of order, in a field):
##   depth   follows the light: a narrow band under a closed roof, a deep bay of flower where a
##           window lets the sun down, and a lesser swell wherever two trees stand wide;
##   colour  is drifts within drifts: blue against pink in great drifts that lie across both sides
##           of the way, lesser ones along their borders, and inside a drift a clump of the other
##           colour; where two drifts meet they run into each other and grass comes through;
##   height  rises to a drift's heart as well as to the back;
##   shade   rests the eye where the roof is closed: fern among fewer, lower spires.
static func drifts(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, edge: Callable, from: float, to: float, front: float,
		open: Callable, light: Callable, lead: Callable) -> void:
	var colour := FastNoiseLite.new()
	colour.seed = plan.content.seed + 41
	colour.frequency = 1.0 / 30.0
	colour.fractal_type = FastNoiseLite.FRACTAL_FBM
	colour.fractal_octaves = 3
	var clump := FastNoiseLite.new()
	clump.seed = plan.content.seed + 43
	clump.frequency = 1.0 / 4.5
	var frill := FastNoiseLite.new()
	frill.seed = plan.content.seed + 47
	frill.frequency = 1.0 / 18.0
	frill.fractal_type = FastNoiseLite.FRACTAL_FBM
	frill.fractal_octaves = 3
	var t := from
	var cushions := 0.0
	while t < to:
		if open.call(t):
			t += 1.0
			continue
		var lit: float = light.call(t)
		var at: Vector2 = edge.call(t, front)
		var depth := lerpf(BORDER_SHADE, BORDER_LIGHT, smoothstep(0.15, 0.85, lit)) * (1.0 + 0.5 * frill.get_noise_2d(at.x, at.y))
		var ribbon := 0.85 + 0.6 * frill.get_noise_2d(at.y * 2.3, at.x * 2.3)
		cushions += RIBBON_THICK
		while cushions >= 1.0:
			cushions -= 1.0
			CourtValePlanting.lay(plan, rng, "daisy_pink", edge.call(t + rng.randf(), front + rng.randf() * ribbon), 0.45 + 0.5 * lit)
		for k in int(depth * BORDER_THICK + rng.randf()):
			var back := rng.randf() ** 0.85
			var p: Vector2 = edge.call(t + rng.randf(), front + ribbon + back * depth)
			var f := colour.get_noise_2d(p.x, p.y) + float(lead.call(t))
			var blue := f > 0.0
			var heart := clampf((absf(f) - 0.03) / 0.22, 0.0, 1.0)
			if absf(f) < 0.05:
				if rng.randf() < 0.3:
					plan.long_grass(p, rng.randf() * TAU, rng.randf_range(0.8, 1.3))
					continue
				blue = rng.randf() < 0.5
			elif clump.get_noise_2d(p.x, p.y) > 0.46:
				blue = not blue
			if lit < 0.3 and rng.randf() < 0.3 * (1.0 - lit / 0.3):
				if CourtGlenPlanting.growable(p, 1.0):
					plan.fern(rng.randi() % 2, p, rng.randf() * TAU, rng.randf_range(0.9, 1.5))
				continue
			var size := (0.78 + 0.6 * back) * (0.88 + 0.26 * heart) * (0.86 + 0.2 * lit) * rng.randf_range(0.94, 1.06)
			plan.flower(CourtValePlanting.patch("spire_blue" if blue else "spire_pink", 0.32 + 0.68 * heart * (0.35 + 0.65 * back), rng), p, rng.randf() * TAU, size)
		for k in int(0.8 + rng.randf()):
			plan.long_grass(edge.call(t + rng.randf(), front + ribbon + depth + rng.randf_range(0.0, 1.6)), rng.randf() * TAU, rng.randf_range(0.9, 1.5))
		t += 1.0


static func sow(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, kind: String, p: Vector2, depth: float) -> void:
	CourtValePlanting.lay(plan, rng, kind, p, depth)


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
	# Round the lawn the same border, and the same rhythm sets what stands behind it: at the ring's
	# great marks the wood's edge is brought in over the border (a wide old cherry at the first, a
	# weeper at the next two, a leaner or a young one at the four below those), and where a tree
	# stands over it the border is in its shade and narrows; between the trees it is in the sun and
	# deep, with a family of mounds at its back at the next marks down (rose here) and one small
	# mound at the least.
	var ring := CourtValePlanting.rhythm(-PI, PI, 0.52, rng)
	var shade: Array[float] = []
	var n := 0
	for mark in ring:
		n += 1
		if absf(angle_difference(mark.x, mouth)) < 0.42:
			continue
		var depth := int(mark.y)
		var p := GLADE + Vector2.from_angle(mark.x) * (GLADE_RADIUS + 9.5 + 0.5 * depth)
		if depth <= 2:
			var form: int = [Form.WIDE, Form.WEEPING, Form.LEANING if n % 2 == 0 else Form.YOUNG][depth]
			var yaw := CourtValePlanting.lean_yaw(GLADE - p) if form == Form.LEANING else rng.randf() * TAU
			if plan.tree(&"vale_cherry_lilac" if depth % 2 == 0 else &"vale_cherry_blush", form, p, yaw, 0.6 if form == Form.YOUNG else [1.2, 1.0, 0.95][depth]):
				shade.append(mark.x)
		elif depth > 3:
			plan.shrub(&"mound_blue", n, GLADE + Vector2.from_angle(mark.x) * (GLADE_RADIUS + 8.6), rng.randf() * TAU, 0.7)
		else:
			for m in 3:
				var q := GLADE + Vector2.from_angle(mark.x + 0.085 * (m - 1)) * (GLADE_RADIUS + 9.0 + 1.1 * (m % 2))
				plan.shrub(&"mound_rose" if m != 1 else &"mound_blue", n + m, q, rng.randf() * TAU, [0.8, 1.3, 0.62][m])
	var light := func(t: float) -> float:
		var nearest := INF
		for a: float in shade:
			nearest = minf(nearest, absf(angle_difference(t / rim, a)) * rim)
		return smoothstep(2.0, 9.0, nearest)
	var lead := func(_t: float) -> float: return -0.04   # (the glade's own colour is rose: pink leads a little)
	drifts(plan, rng, edge, 0.0, TAU * rim, 0.3, open, light, lead)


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
