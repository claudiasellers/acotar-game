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
##               the Blue Thread, the Spring Pool, the Glamour Glade). The mill
##               side, the groves and the river are still the fabric's.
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
## The Bee Meadow (a place to come): the fabric leaves it to the grass.
const BEE_MEADOW := Vector2(758.0, 812.0)
const BEE_MEADOW_RADIUS := 50.0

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
const PETALS_FAR := 46.0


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


## The yaw that turns a model's +X toward `v` (a leaning tree's lean).
static func lean_yaw(v: Vector2) -> float:
	return atan2(-v.y, v.x)


## The vale's planting as scatter layers. Deterministic for a content's seed.
static func layers(content: CourtRegionContent) -> Array[ScatterLayer]:
	var plan := CourtGlenPlanting.Plan.new()
	plan.content = content
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([content.seed, "vale planting"])
	var walk := CourtValeWalk.new()
	walk.lay(content)
	var steps: Array[Callable] = [
		func() -> void: walk.plant(plan, rng),
		func() -> void: _fabric(plan, rng, walk),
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
	var build := 0
	for p in cands:
		if not content.owns(p) or walk.claims(p):
			continue
		if p.distance_to(BEE_MEADOW) < BEE_MEADOW_RADIUS:
			continue
		var part := part_at(p, wob)
		var spec: Dictionary = PARTS[part]
		var gap: float = float(spec["gap"]) * (0.86 + 0.28 * rng.randf())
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
		var drift := _drift(p, content.seed)
		var species := _pink(part, drift.x)
		# the dark tree stands where two drifts meet, and now and then inside one
		var dark: float = spec["dark"]
		if rng.randf() < (dark * 3.2 if drift.z - drift.y < 9.0 else dark * 0.45):
			species = DARK
		var sizes: Array = spec["size"]
		var size := rng.randf_range(sizes[0], sizes[1])
		if species == DARK:
			size = rng.randf_range(0.9, 1.25)
		build += 1
		if not plan.tree(species, build, p, rng.randf() * TAU, size):
			continue
		if not stood.has(key):
			stood[key] = []
		(stood[key] as Array).append(Vector3(p.x, p.y, gap))
		_floor(plan, rng, p, species, size, spec["floor"])


## The floor under one fabric tree: it follows the light (the plan's three
## floors and no others), so it is laid from the tree that makes the shade.
static func _floor(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, at: Vector2, species: StringName, size: float, floor: StringName) -> void:
	if floor == &"none":
		return
	var crown := 6.2 * size
	if species == DARK:
		# fern at a dark tree's foot, wherever it stands
		for k in 2 + rng.randi() % 2:
			var p := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.4, 3.6)
			if CourtGlenPlanting.growable(p, 1.5):
				plan.fern(rng.randi(), p, rng.randf() * TAU, rng.randf_range(0.9, 1.5))
		return
	# petals lie under every blossom tree, in its colour
	var colour: String = PETALS.get(species, "pink")
	for k in 2 + rng.randi() % 3:
		var p := at + Vector2.from_angle(rng.randf() * TAU) * crown * sqrt(rng.randf())
		if not CourtGlenPlanting.water(p):
			plan.litter(colour, p, rng.randf() * TAU, rng.randf_range(0.9, 1.6), PETALS_FAR)
	match floor:
		&"shade":
			# blue gathered at the trunks' feet
			if rng.randf() < 0.45:
				_feet(plan, rng, at, 6 + rng.randi() % 3, 0.9, 2.6)
		&"blue":
			# and more of it with every step east: a wash, not a ring
			if rng.randf() < 0.75:
				_feet(plan, rng, at, 8 + rng.randi() % 5, 0.9, 4.4)
		&"dapple":
			# pink cushions out where the light gets in, and a thread of blue
			if rng.randf() < 0.34:
				var heart := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(crown * 0.7, crown * 1.15)
				for k in 5 + rng.randi() % 3:
					var p := heart + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 1.5)
					if CourtGlenPlanting.growable(p, 1.5):
						plan.flower("daisy_pink_patch_a", p, rng.randf() * TAU, rng.randf_range(0.85, 1.3), true)
			elif rng.randf() < 0.16:
				_feet(plan, rng, at, 4, 1.0, 2.4)
		&"spires":
			# the borders spill into the wood: spires stand in the gaps, one colour to a stand
			if rng.randf() < 0.4:
				var patch := "spire_pink_patch_a" if rng.randf() < 0.5 else "spire_blue_patch_a"
				var heart := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(crown * 0.8, crown * 1.2)
				for k in 4 + rng.randi() % 3:
					var p := heart + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 1.6)
					if CourtGlenPlanting.growable(p, 1.5):
						plan.flower(patch, p, rng.randf() * TAU, rng.randf_range(0.9, 1.35), true)
			elif rng.randf() < 0.25:
				_feet(plan, rng, at, 5, 1.0, 2.6)
		&"long_grass":
			for k in 5 + rng.randi() % 4:
				var p := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.0, crown)
				if CourtGlenPlanting.growable(p, 1.5):
					plan.long_grass(p, rng.randf() * TAU, rng.randf_range(0.9, 1.5))


## Skybells round a trunk's foot: thick close in, small at the edge. (Not forget-me-nots:
## those are the Spring Pool's thread, and grow nowhere but on it.)
static func _feet(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, at: Vector2, count: int, from: float, to: float) -> void:
	for k in count:
		var r := lerpf(from, to, rng.randf() ** 0.8)
		var p := at + Vector2.from_angle(rng.randf() * TAU) * r
		if not CourtGlenPlanting.growable(p, 1.2):
			continue
		var outer := r > lerpf(from, to, 0.7)
		plan.flower("skybell_patch_c" if outer else "skybell_patch_a", p, rng.randf() * TAU, rng.randf_range(0.9, 1.4), true)
