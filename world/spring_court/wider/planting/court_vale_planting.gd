class_name CourtValePlanting
extends RefCounted
## Blossom Vale's planting (docs/lanes/court-planting-by-place.md, "Blossom
## Vale"; owner, 2026-12-06: "the color scheme of a cherry blossom forest ...
## a pastel pink and pastel blue theme", and "I don't mean that I don't want
## any darkness or depth"). It replaces the vale's decor recipe for trees and
## small plants, as CourtGlenPlanting does the glen's.
##
## The vale is a wood, so it is planted in two layers:
##   the fabric  every metre that is not a composed place, by the plan's
##               grammar: blossom in drifts of one pink (never salt-and-pepper),
##               a dark tree where drifts meet so every pale crown has a dark
##               one beside it, and a floor that follows the light. The wood
##               changes as you cross it (the dialects, Part): blush and open
##               in the west, the truest pink and closed in the heart, lilac
##               to the north-east, deep rose over blue in the east, old and
##               wide on the south bank.
##   the places  composed, and they claim their ground first. CourtValeWalk
##               holds the main walk (the Petal Climb, the Rim, the Growing
##               Wood, the Blossom Cathedral, the Turning, the Wisteria Walk,
##               the Blue Thread, the Spring Pool, the Glamour Glade) and
##               CourtValeMill the mill side (the Tending, the orchard and its
##               pond, the Stream Steps, the Mill Fall, the Fence Line, the Bee
##               Meadow). The groves and the river are still the fabric's.
## Pink is kept overhead and blue on the ground; white and blue trees are
## signs (a way divides; something is hidden near) and the fabric never plants one.

const ID := &"vale"
const LANE := &"vale_lane"
const TRACK := &"glade_track"
## The vale's small waters wear jade (the owner's rock-pool picture).
const WATER := {
	&"spring_pool": "res://world/spring_court/wider/fx/materials/mat_water_jade.tres",
	&"mill_pond": "res://world/spring_court/wider/fx/materials/mat_water_jade.tres",
}

## The wood's dialects.
enum Part { RIM, WEST, HEART, NORTH_EAST, EAST, RIVER, SOUTH }
## part -> its pinks [species, weight] (a drift takes one), the gap between
## trunks (m), the share of dark trees, a tree's size range, and its floor.
const PARTS := {
	# the rims: the wood pales out; small trees far apart
	Part.RIM: {"pinks": [[&"vale_cherry_blush", 1]], "gap": 21.0, "dark": 0.1, "size": [0.55, 0.85], "floor": &"dapple"},
	# the west shelf: blush, the youngest, the brightest wood (morning)
	Part.WEST: {"pinks": [[&"vale_cherry_blush", 3], [&"vale_cherry", 1]], "gap": 13.0, "dark": 0.08, "size": [0.8, 1.05], "floor": &"dapple"},
	# the heart: the truest pink, the tallest, closed (noon in a nave)
	Part.HEART: {"pinks": [[&"vale_cherry", 4], [&"vale_cherry_blush", 1]], "gap": 10.6, "dark": 0.1, "size": [1.05, 1.35], "floor": &"shade"},
	# the north-east shelf: lilac, half open, lit from the side (late afternoon)
	Part.NORTH_EAST: {"pinks": [[&"vale_cherry_lilac", 3], [&"vale_cherry_blush", 1], [&"vale_cherry", 1]], "gap": 12.6, "dark": 0.1, "size": [0.9, 1.15], "floor": &"spires"},
	# the east shelf: deep rose, widest apart and tallest, the most dark trees (dusk)
	Part.EAST: {"pinks": [[&"vale_cherry_rose", 3], [&"vale_cherry", 1]], "gap": 15.5, "dark": 0.2, "size": [1.15, 1.45], "floor": &"blue"},
	# the river: few, and the estate's willows (pale, long-boughed, over the water)
	Part.RIVER: {"pinks": [[&"willow", 1]], "gap": 30.0, "dark": 0.0, "size": [0.9, 1.15], "floor": &"none"},
	# the south bank: rose to raspberry, lower and wider, old (an old afternoon)
	Part.SOUTH: {"pinks": [[&"vale_cherry_rose", 1], [&"vale_cherry_raspberry", 1]], "gap": 15.0, "dark": 0.11, "size": [1.0, 1.3], "floor": &"long_grass"},
}
const DARK := &"vale_holm"
## The vale cherry's shapes (tools/blender/estate_tree.py, vale_cherry "forms": build a to h).
enum Form { UMBRELLA, TALL, WIDE, TWIN, LEANING, WEEPING, OLD, YOUNG }
## A wood is not one tree many times (owner, 2026-12-07: "vary tree shapes and flower patches so it
## doesn't look like we just dumped a bunch of assets in an area"). Every drift is a stand with its
## own history: the shapes that grow in it and how often, how close it stands (times the part's gap),
## and how big (times the part's sizes).
const STANDS := [
	# the common wood: umbrellas, some drawn up tall, a leaner at an edge, now and then an elder
	{"share": 0.38, "forms": [[Form.UMBRELLA, 5], [Form.TALL, 3], [Form.LEANING, 1], [Form.OLD, 1]], "gap": 1.0, "size": [0.85, 1.15]},
	# an old grove: few, wide and broken, far apart, their young coming up between them
	{"share": 0.16, "forms": [[Form.OLD, 4], [Form.WIDE, 4], [Form.TWIN, 2], [Form.YOUNG, 2]], "gap": 1.4, "size": [1.1, 1.5]},
	# a young stand: slim and close, all of an age, drawn up to the light
	{"share": 0.18, "forms": [[Form.YOUNG, 5], [Form.TALL, 4], [Form.UMBRELLA, 1]], "gap": 0.8, "size": [0.5, 0.82]},
	# a weeping stand
	{"share": 0.12, "forms": [[Form.WEEPING, 6], [Form.UMBRELLA, 2], [Form.WIDE, 1]], "gap": 1.15, "size": [0.85, 1.2]},
	# open-grown: wide parasols and twins with room round them
	{"share": 0.16, "forms": [[Form.WIDE, 5], [Form.TWIN, 3], [Form.LEANING, 2], [Form.UMBRELLA, 1]], "gap": 1.25, "size": [0.8, 1.1]},
]
## No stand closes its trunks nearer than this (the densest hectare may not pass 100 trees).
const GAP_FLOOR := 9.6
## A flower's patches (tools/grove/plants.py), from a swathe's heart out to its ragged edge.
const PATCHES := {
	"skybell": ["skybell_patch_d", "skybell_patch_a", "skybell_patch_c", "skybell_patch_e"],
	"forgetmenot": ["forgetmenot_patch_c", "forgetmenot_patch_a", "forgetmenot_patch_b", "forgetmenot_patch_b"],
	"daisy_pink": ["daisy_pink_patch_b", "daisy_pink_patch_a", "daisy_pink_patch_c", "daisy_pink_patch_c"],
	"spire_pink": ["spire_pink_patch_b", "spire_pink_patch_a", "spire_pink_patch_c", "spire_pink_patch_c"],
	"spire_blue": ["spire_blue_patch_b", "spire_blue_patch_a", "spire_blue_patch_c", "spire_blue_patch_c"],
	# the Bee Meadow's: every patch a mix, one colour leading; the thin scatter is all three
	"meadow_pink": ["meadow_pink_patch_a", "meadow_pink_patch_a", "meadow_mix_patch_b", "meadow_mix_patch_b"],
	"meadow_blue": ["meadow_blue_patch_a", "meadow_blue_patch_a", "meadow_mix_patch_b", "meadow_mix_patch_b"],
	"meadow_white": ["meadow_white_patch_a", "meadow_white_patch_a", "meadow_mix_patch_b", "meadow_mix_patch_b"],
}
## How thick a swathe's flowers stand in its heart (patches a square metre), by floor.
const SWATHE := 0.085
## A drift of one pink is about this far across.
const DRIFT := 58.0
## Trunks stand this far back from a way, and from a brook.
const WAY_BACK := 4.6
const BROOK_BACK := 5.0
## A tree's fallen petals: the colour that lies under each species.
const PETALS := {
	&"vale_cherry": "pink", &"vale_cherry_blush": "blush", &"vale_cherry_rose": "rose", &"vale_cherry_raspberry": "rose",
	&"vale_cherry_lilac": "lilac", &"vale_cherry_white": "white", &"nave_cherry": "pink",
}
## How far a wood's fallen petals are drawn (a petal is a pixel by then).
const PETALS_FAR := 54.0
## And its ferns (the stream is ferns from the Listening down to the Mill Fall).
const FERN_FAR := 100.0


## A way through the vale (a CourtHeight path), measured along itself.
class Way:
	extends RefCounted
	var pts := PackedVector2Array()
	var run := PackedFloat32Array()
	var length := 0.0

	## The path `id`, from the first of its points at or past `from_z`.
	static func of(id: StringName, from_z: float = -INF) -> Way:
		var w := Way.new()
		for path: Dictionary in CourtHeight.paths():
			if path["id"] != id:
				continue
			for p: Vector2 in (path["points"] as PackedVector2Array):
				if p.y < from_z:
					continue
				if not w.pts.is_empty():
					w.length += p.distance_to(w.pts[w.pts.size() - 1])
				w.pts.append(p)
				w.run.append(w.length)
		return w

	func _index(s: float) -> int:
		var k := run.bsearch(clampf(s, 0.0, length)) - 1
		return clampi(k, 0, pts.size() - 2)

	func at(s: float) -> Vector2:
		var k := _index(s)
		return pts[k].lerp(pts[k + 1], clampf((s - run[k]) / maxf(run[k + 1] - run[k], 0.001), 0.0, 1.0))

	func dir(s: float) -> Vector2:
		var a := at(maxf(s - 4.0, 0.0))
		var b := at(minf(s + 4.0, length))
		return (b - a).normalized()

	## A point `off` metres to the side of the way at s (side +1: to the right of
	## the way you are walking; -1: to the left).
	func beside(s: float, side: float, off: float) -> Vector2:
		var d := dir(s)
		return at(s) + Vector2(-d.y, d.x) * side * off

	## Vector2(how far along, how far off) for the way's nearest point to p.
	func nearest(p: Vector2) -> Vector2:
		var best := Vector2(0.0, INF)
		for k in pts.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1])
			var d := q.distance_to(p)
			if d < best.y:
				best = Vector2(run[k] + q.distance_to(pts[k]), d)
		return best


## Fractal rhythm (owner, 2026-12-07, of a walk set out pair by pair: "even rhythm is bad! it's not
## nature. think of it more like fractal rhythm"; and of the same walk with every tree jittered on
## its own: "this looks messy"). A composed place is set out neither on a beat nor by dice, but as
## a branch divides: marks along a..b where the stretch is cut near its golden section, each part
## cut again, and again, until no part is longer than `grain`. A mark is Vector2(where, depth):
## depth 0 is the first cut, the great beat; 1 the two after it; and so on down. So the gaps come
## as a family (0.38 to 1 of the grain), a long one beside a short one, the same figure is there
## at every scale, and what stands at a mark can be great or small by its depth. In order along.
static func rhythm(a: float, b: float, grain: float, rng: RandomNumberGenerator, depth: int = 0) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if b - a <= grain:
		return out
	var cut := 0.618 + rng.randf_range(-0.05, 0.05)
	if rng.randf() < 0.5:
		cut = 1.0 - cut
	var m := lerpf(a, b, cut)
	out.append_array(rhythm(a, m, grain, rng, depth + 1))
	out.append(Vector2(m, depth))
	out.append_array(rhythm(m, b, grain, rng, depth + 1))
	return out


## A place's own dice: what one composed place does with them never moves another.
static func dice(content: CourtRegionContent, place: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([content.seed, "vale", place])
	return rng


## The yaw that turns a model's +X toward `v` (a leaning tree's lean).
static func lean_yaw(v: Vector2) -> float:
	return atan2(-v.y, v.x)


## The vale's planting as scatter layers. Deterministic for a content's seed.
static func layers(content: CourtRegionContent) -> Array[ScatterLayer]:
	var plan := CourtGlenPlanting.Plan.new()
	plan.content = content
	plan.litter_far = PETALS_FAR   # (the composed places' petals and the wood's: one layer a colour)
	plan.fern_far = FERN_FAR
	plan.far_as_one = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([content.seed, "vale planting"])
	var walk := CourtValeWalk.new()
	walk.lay(content)
	var steps: Array[Callable] = [
		func() -> void: walk.plant(plan, rng),
		func() -> void: _fabric(plan, dice(content, "fabric"), walk),
	]
	for step in steps:
		if BuildCancel.requested(content.region_id):
			return []
		step.call()
	CourtGlenPlanting.keep_trunks(content.region_id, plan.trunks)
	return plan.out()


# --- the dialects ---------------------------------------------------------------

## Whether p lies south of the Thornwater.
static func south_of_river(p: Vector2) -> bool:
	var line := MacroHeight.THORNWATER
	var best := INF
	var south := false
	for k in line.size() - 1:
		var a := line[k]
		var b := line[k + 1]
		var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
		if d < best:
			best = d
			var along := b - a
			if along.x < 0.0:
				along = -along
				a = b
			south = along.x * (p.y - a.y) - along.y * (p.x - a.x) > 0.0
	return south


## The wood's dialect at p. `wob` wanders the borders so no dialect ends on a line.
static func part_at(p: Vector2, wob: FastNoiseLite) -> int:
	var river := MacroHeight.distance_to_river(p.x, p.y)
	if river < 42.0:
		return Part.RIVER
	if south_of_river(p):
		return Part.SOUTH
	var q := p + Vector2(wob.get_noise_2d(p.x, p.y), wob.get_noise_2d(p.y + 300.0, p.x - 200.0)) * 30.0
	if q.x < 700.0:
		return Part.RIM
	# the heart follows the lane from the Cathedral down to the mill
	var heart := INF
	for seg: Array in [[Vector2(800.0, 740.0), Vector2(900.0, 780.0)], [Vector2(900.0, 780.0), Vector2(970.0, 840.0)], [Vector2(970.0, 840.0), Vector2(1000.0, 880.0)]]:
		heart = minf(heart, Geometry2D.get_closest_point_to_segment(q, seg[0], seg[1]).distance_to(q))
	if heart < 72.0:
		return Part.HEART
	if q.x > 905.0 and q.y < 775.0:
		return Part.NORTH_EAST
	if q.x > 960.0:
		return Part.EAST
	return Part.WEST


## The drift p stands in: Vector3(its hash 0..1, how far its heart is, how far the next drift's is).
static func _drift(p: Vector2, salt: int) -> Vector3:
	var cell := Vector2i(floori(p.x / DRIFT), floori(p.y / DRIFT))
	var d1 := INF
	var d2 := INF
	var pick := 0.0
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var c := cell + Vector2i(dx, dz)
			var h := hash([salt, c.x, c.y])
			var heart := (Vector2(c) + Vector2(0.2 + 0.6 * float(h & 0xff) / 255.0, 0.2 + 0.6 * float((h >> 8) & 0xff) / 255.0)) * DRIFT
			var d := heart.distance_to(p)
			if d < d1:
				d2 = d1
				d1 = d
				pick = float((h >> 16) & 0xfff) / 4095.0
			elif d < d2:
				d2 = d
	return Vector3(pick, d1, d2)


static func _pink(part: int, pick: float) -> StringName:
	var pinks: Array = PARTS[part]["pinks"]
	var total := 0.0
	for e: Array in pinks:
		total += float(e[1])
	var at := pick * total
	for e: Array in pinks:
		at -= float(e[1])
		if at <= 0.0:
			return e[0]
	return pinks[0][0]


# --- the fabric -------------------------------------------------------------------

## Every tree that is not a composed place's, and the floor under it.
static func _fabric(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, walk: CourtValeWalk) -> void:
	var content := plan.content
	var wob := FastNoiseLite.new()
	wob.seed = content.seed + 3
	wob.frequency = 0.011
	var open := FastNoiseLite.new()   # where the canopy opens: small glades, so no wood runs on unbroken
	open.seed = content.seed + 5
	open.frequency = 0.017
	var clump := FastNoiseLite.new()  # trees stand in clumps and thin places, not at one spacing
	clump.seed = content.seed + 7
	clump.frequency = 0.03
	var fields := Fields.new(content.seed)
	var rect := content.bounding_rect()
	const STEP := 5.5
	var cands: Array[Vector2] = []
	var x := rect.position.x
	while x < rect.end.x:
		var z := rect.position.y
		while z < rect.end.y:
			cands.append(Vector2(x + rng.randf() * STEP, z + rng.randf() * STEP))
			z += STEP
		x += STEP
	# (a shuffle of the seed's own: Array.shuffle is the global generator's)
	for i in range(cands.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := cands[i]
		cands[i] = cands[j]
		cands[j] = t
	const CELL := 12.0
	var stood := {}   # cell -> [Vector3(x, z, gap)]
	# the composed places' trees are already standing: the fabric keeps its distance from them too
	for t in plan.trunks:
		var key := Vector2i(floori(t.x / CELL), floori(t.y / CELL))
		if not stood.has(key):
			stood[key] = []
		(stood[key] as Array).append(Vector3(t.x, t.y, 9.0))
	for p in cands:
		if not content.owns(p) or walk.claims(p):
			continue
		var part := part_at(p, wob)
		var spec: Dictionary = PARTS[part]
		var drift := _drift(p, content.seed)
		var stand: Dictionary = STANDS[_stand_of(drift.x)]
		var gap: float = float(spec["gap"]) * (0.86 + 0.28 * rng.randf())
		if part != Part.RIVER:
			gap = maxf(gap * float(stand["gap"]) * (1.0 + 0.3 * clump.get_noise_2d(p.x, p.y)), GAP_FLOOR)
		var glade := open.get_noise_2d(p.x, p.y)
		if glade > 0.42 and part != Part.HEART:
			continue   # a glade
		if glade > 0.28:
			gap *= 1.35   # and the wood thins toward it
		var key := Vector2i(floori(p.x / CELL), floori(p.y / CELL))
		var crowded := false
		var reach := ceili(gap / CELL)
		for dx in range(-reach, reach + 1):
			for dz in range(-reach, reach + 1):
				for o: Vector3 in stood.get(key + Vector2i(dx, dz), []):
					if Vector2(o.x, o.y).distance_to(p) < minf(gap, o.z):
						crowded = true
						break
				if crowded:
					break
			if crowded:
				break
		if crowded:
			continue
		if CourtLandHabitats.path_distance(p.x, p.y) < WAY_BACK or CourtHeight.distance_to_brook(p.x, p.y) < BROOK_BACK:
			continue
		if CourtGlenPlanting.steep(p) or CourtGlenPlanting.water(p):
			continue
		var species := _pink(part, drift.x)
		# the dark tree stands where two drifts meet, and now and then inside one
		var dark: float = spec["dark"]
		if rng.randf() < (dark * 3.2 if drift.z - drift.y < 9.0 else dark * 0.45):
			species = DARK
		var sizes: Array = spec["size"]
		var ages: Array = stand["size"]
		var mid: float = (float(sizes[0]) + float(sizes[1])) * 0.5
		var size := mid * rng.randf_range(ages[0], ages[1])
		var form := _form(stand, rng)
		var yaw := rng.randf() * TAU
		if part == Part.RIVER:
			size = rng.randf_range(sizes[0], sizes[1])
			# a reach of the river is one family of willow, with now and then its sibling
			# (and a far willow is a draw for every shape in every chunk)
			form = int(drift.x * 4095.0) + (1 if rng.randi() % 4 == 0 else 0)
		elif species == DARK:
			size = rng.randf_range(0.7, 1.3)
			form = rng.randi() % 3
		else:
			# at a glade's edge a tree grows out toward it: wide, or leaning into the light
			if glade > 0.2 and rng.randf() < 0.6:
				form = Form.LEANING if rng.randf() < 0.55 else Form.WIDE
			# a young one is small, an old one is not
			if form == Form.YOUNG:
				size = minf(size, mid * rng.randf_range(0.36, 0.72))
			elif form == Form.OLD or form == Form.WIDE:
				size = maxf(size, mid * rng.randf_range(0.95, 1.2))
			if form == Form.LEANING:
				# it leans the way the wood opens (up the glade field's slope)
				var to_light := Vector2(open.get_noise_2d(p.x + 4.0, p.y) - open.get_noise_2d(p.x - 4.0, p.y),
						open.get_noise_2d(p.x, p.y + 4.0) - open.get_noise_2d(p.x, p.y - 4.0))
				if to_light.length() > 0.001:
					yaw = lean_yaw(to_light.rotated(rng.randf_range(-0.5, 0.5)))
		if not plan.tree(species, form, p, yaw, size):
			continue
		if not stood.has(key):
			stood[key] = []
		# (a young one may have a neighbour close by: they come up in groups)
		(stood[key] as Array).append(Vector3(p.x, p.y, gap * (0.62 if form == Form.YOUNG and species != DARK else 1.0)))
		_floor(plan, rng, p, species, size, spec["floor"], gap, fields)
		if part == Part.RIVER or species == DARK:
			continue
		# what a wood has under and between its trees: an old or open-grown one has its seedlings
		# round it, knee to head high; and where the wood opens to a glade, the edge is bushes
		if (form == Form.OLD or form == Form.WIDE or form == Form.TWIN) and rng.randf() < 0.3:
			for k in 1 + rng.randi() % 2:
				var q := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3.0, 8.0)
				if CourtLandHabitats.path_distance(q.x, q.y) > WAY_BACK and not walk.claims(q) and not CourtGlenPlanting.steep(q):
					plan.tree(species, Form.YOUNG, q, rng.randf() * TAU, rng.randf_range(0.16, 0.36))
		if glade > 0.24 and rng.randf() < 0.4:
			var out := Vector2(open.get_noise_2d(p.x + 4.0, p.y) - open.get_noise_2d(p.x - 4.0, p.y),
					open.get_noise_2d(p.x, p.y + 4.0) - open.get_noise_2d(p.x, p.y - 4.0)).normalized()
			var bush: StringName = &"mound_blue" if (part == Part.EAST or part == Part.NORTH_EAST) and rng.randf() < 0.6 else &"mound_rose"
			for k in 1 + rng.randi() % 4:
				var q := p + out * rng.randf_range(3.5, 8.0) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 3.0)
				if CourtLandHabitats.path_distance(q.x, q.y) > WAY_BACK and not walk.claims(q) and CourtGlenPlanting.growable(q, 2.0):
					plan.shrub(bush, rng.randi(), q, rng.randf() * TAU, rng.randf_range(0.45, 1.25))


## The stand a drift is (an index into STANDS), from the drift's own number.
static func _stand_of(pick: float) -> int:
	# (the drift's number also picks its pink: stir it, so a pink is not always one kind of stand)
	var at := fposmod(pick * 7.31 + 0.17, 1.0)
	for i in STANDS.size():
		at -= float(STANDS[i]["share"])
		if at <= 0.0:
			return i
	return 0


static func _form(stand: Dictionary, rng: RandomNumberGenerator) -> int:
	var forms: Array = stand["forms"]
	var total := 0.0
	for e: Array in forms:
		total += float(e[1])
	var at := rng.randf() * total
	for e: Array in forms:
		at -= float(e[1])
		if at <= 0.0:
			return e[0]
	return forms[0][0]


# --- the floor ----------------------------------------------------------------------

## Where the wood's flowers lie: a field a flower (smooth noise over the ground), and a swathe
## is wherever its field stands over a level. So blue pools in a hollow of the field and runs out
## in tongues between the trunks, thick in its heart and ragged at its edge, and the next stretch
## of floor is bare. (It was a ring of the same patch round trunk after trunk.)
class Fields:
	extends RefCounted
	var blue := FastNoiseLite.new()
	var pink := FastNoiseLite.new()
	var spire := FastNoiseLite.new()
	var hue := FastNoiseLite.new()

	func _init(salt: int) -> void:
		var k := 0
		for f: FastNoiseLite in [blue, pink, spire, hue]:
			k += 1
			f.seed = salt + 11 * k
			f.frequency = 0.021
			f.fractal_octaves = 2
		hue.frequency = 0.012


## One of a flower's patches for a place in a swathe (depth 1 in its heart, 0 at its edge).
## (A wood's floor uses two of the four, its wide drift and its full patch at every size, and a
## border three: every patch is a layer, and a layer is a draw for every small chunk in sight.)
static func patch(kind: String, depth: float, rng: RandomNumberGenerator, floor: bool = false) -> String:
	var roll := depth + rng.randf_range(-0.3, 0.3)
	var builds: Array = PATCHES[kind]
	if floor:
		return builds[0 if roll > 0.7 else 1]
	return builds[0 if roll > 0.72 else (1 if roll > 0.3 else 3)]


static func lay(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, kind: String, p: Vector2, depth: float, floor: bool = false) -> void:
	plan.flower(patch(kind, depth, rng, floor), p, rng.randf() * TAU, rng.randf_range(0.8, 1.3) * (0.9 + 0.35 * depth), floor)


## A tree's share of a swathe: the flower `kind` over the ground within `reach` of it, wherever
## `field` stands over `level`, at `thick` patches a square metre in the swathe's heart.
static func _spread(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, at: Vector2, reach: float, field: FastNoiseLite, level: float,
		kind: String, thick: float) -> void:
	if field.get_noise_2d(at.x, at.y) < level - 0.14:
		return   # (a tree just outside still has the swathe's edge reaching under it)
	for k in int(thick * PI * reach * reach):
		var p := at + Vector2.from_angle(rng.randf() * TAU) * reach * sqrt(rng.randf())
		var over := field.get_noise_2d(p.x, p.y) - level
		if over < 0.0:
			continue
		var depth := clampf(over / 0.45, 0.0, 1.0)
		if rng.randf() > 0.25 + 0.75 * depth or not CourtGlenPlanting.growable(p, 1.2):
			continue
		lay(plan, rng, kind, p, depth, true)


## The floor under one fabric tree: it follows the light (the plan's three floors and no others),
## so it is laid from the tree that makes the shade; the flowers come in swathes (Fields).
static func _floor(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, at: Vector2, species: StringName, size: float, floor: StringName,
		gap: float, fields: Fields) -> void:
	if floor == &"none":
		return
	var crown := 6.2 * size
	# (a tree's share of the floor: a little over half way to its neighbours)
	var reach := gap * 0.62
	if species == DARK:
		# fern at a dark tree's foot, wherever it stands: a few, or a bank of them
		for k in 1 + rng.randi() % (7 if rng.randf() < 0.3 else 3):
			var p := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.2, 4.4)
			if CourtGlenPlanting.growable(p, 1.5):
				plan.fern(rng.randi() % 2, p, rng.randf() * TAU, rng.randf_range(0.8, 1.7))   # (two of the three: a layer is a draw)
	else:
		# petals lie under every blossom tree, in its colour: thick under one, a few under the next
		var colour: String = PETALS.get(species, "pink")
		for k in 1 + rng.randi() % 5:
			var p := at + Vector2.from_angle(rng.randf() * TAU) * crown * sqrt(rng.randf())
			if not CourtGlenPlanting.water(p):
				plan.litter(colour, p, rng.randf() * TAU, rng.randf_range(0.8, 1.7))
	match floor:
		&"shade":
			# blue pooled under the closed roof
			_spread(plan, rng, at, reach, fields.blue, 0.08, "skybell", SWATHE)
		&"blue":
			# and more of it with every step east: most of the floor, with bare tongues through it
			_spread(plan, rng, at, reach, fields.blue, -0.2, "skybell", SWATHE)
		&"dapple":
			# pink cushions in drifts where the light gets in, and here and there a pool of blue
			_spread(plan, rng, at, reach, fields.pink, 0.12, "daisy_pink", SWATHE * 0.8)
			_spread(plan, rng, at, reach, fields.blue, 0.36, "skybell", SWATHE)
		&"spires":
			# the borders spill into the wood: stands of spires in the gaps, one colour to a stand,
			# daisies round their feet
			var kind := "spire_blue" if fields.hue.get_noise_2d(at.x, at.y) > 0.0 else "spire_pink"
			_spread(plan, rng, at, reach, fields.spire, 0.14, kind, SWATHE * 0.7)
			_spread(plan, rng, at, reach, fields.pink, 0.26, "daisy_pink", SWATHE * 0.7)
			_spread(plan, rng, at, reach, fields.blue, 0.3, "skybell", SWATHE)
		&"long_grass":
			for k in int(0.05 * PI * reach * reach):
				var p := at + Vector2.from_angle(rng.randf() * TAU) * reach * sqrt(rng.randf())
				if fields.spire.get_noise_2d(p.x, p.y) > -0.1 and CourtGlenPlanting.growable(p, 1.5):
					plan.long_grass(p, rng.randf() * TAU, rng.randf_range(0.8, 1.6))
			_spread(plan, rng, at, reach, fields.pink, 0.3, "daisy_pink", SWATHE * 0.7)
