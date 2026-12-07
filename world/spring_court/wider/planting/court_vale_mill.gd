class_name CourtValeMill
extends RefCounted
## Blossom Vale's mill side, composed (docs/lanes/court-planting-by-place.md,
## "Blossom Vale": places 6 to 9 and the stretches F, G and H). From the fork
## the lane goes on down to the mill; the stream comes down to it from the
## Spring Pool by its own way; and from the mill a fence leads to the meadow.
##
##   F  the Tending         the lane from the fork. The wild cherries get
##                          smaller and fall into line before you notice they
##                          have: by the mill they are apple rows. A rail fence
##                          begins beside the lane.
##   7  the Cider Mill      the old orchard: apples in rows (the only straight
##      and its pond        lines in the vale), blossom white touched pink over
##                          young green, mown under, a gap where one has died
##                          and a young one where one was replanted. The pond
##                          (its banks eased to the water: LAKE_SHORES) with
##                          lilies in rafts, mown on the mill's side, grown up
##                          on the far one under a weeping cherry.
##   6  the Stream Steps    the stream's own way down from the ford: three
##                          falls (CourtHeight.BROOK_STEPS), each with a still
##                          reach under it and each its own: one under a bough,
##                          one in ferns, one open to the sun. The east bank is
##                          kept clear to walk.
##   G  the Listening       below the mill the ferns thicken and the stones
##   8  the Mill Fall       go bare and dark; then the stream goes over the
##                          bluff in one fall of 8 m (BROOK_STEPS' second run)
##                          into a dell cut back into it: bare stone the water
##                          breaks on, fern deep under the wall, dark trees
##                          either side so it is white from the river.
##   H  the Fence Line      a rail fence runs west from the orchard through
##                          the blush wood, long grass along it, a gap where
##                          the stile is; it stops where the wood does.
##   9  the Bee Meadow      no trees. Tall daisies in drifts of pink, of blue
##                          and of white, each drift with the others through
##                          it, long grass, and the ruined tower on its knoll.
##
## Variety is the rule here as in the wood (owner, 2026-12-07): the rows are
## straight but no two apples are one tree, and nothing else is in rows.

const Way := CourtValePlanting.Way
const Form := CourtValePlanting.Form

const MILL := Vector2(1000.0, 880.0)
const POND := Vector2(1040.0, 875.0)
const POND_RADIUS := 18.0
const MEADOW := Vector2(758.0, 812.0)
const MEADOW_RADIUS := 52.0
const TOWER := Vector2(760.0, 820.0)
## The rows reach this far from the mill, and the trees begin to fall into line
## this far from it; the yard round the mill is clear to YARD.
const ORCHARD := 84.0
const TENDING := 150.0
const YARD := 21.0
## Between rows, and between trees in a row (m).
const ROW := 9.5
const IN_ROW := 8.0
## South of this the ground goes over the bluff: no rows.
const BLUFF := 912.0
## The fence's line from the orchard's edge to the meadow's.
const FENCE := [Vector2(917.0, 868.0), Vector2(866.0, 851.0), Vector2(813.0, 826.0)]
const RAIL := 3.16   # a fence rail's length (CourtAssets fence_rail)
## The stream is a step where its water falls more than this in one stride (m in 3 m).
const STEP_FALL := 0.9
## The meadow's flowers are drawn stem by stem this far (it is open: every patch within the
## court's 60 m is in sight at once, three thousand of them).
const MEADOW_NEAR := 32.0

var walk: CourtValeWalk
var stream: Way            # the vale stream, measured from its head
var levels := PackedFloat32Array()
var falls: Array[int] = []  # the stream points the water falls from
var _stream_coarse: Way


func lay(w: CourtValeWalk) -> void:
	walk = w
	stream = Way.new()
	for b: Dictionary in CourtHeight.brooks():
		if b["id"] != &"vale_stream":
			continue
		levels = b["levels"]
		for p: Vector2 in (b["points"] as PackedVector2Array):
			if not stream.pts.is_empty():
				stream.length += p.distance_to(stream.pts[stream.pts.size() - 1])
			stream.pts.append(p)
			stream.run.append(stream.length)
	for k in levels.size() - 1:
		if levels[k] - levels[k + 1] > STEP_FALL:
			falls.append(k)
	_stream_coarse = CourtValeWalk._thin(stream)


func ready() -> bool:
	return walk != null and walk.ready() and stream != null and stream.pts.size() >= 2


## The three Stream Steps: the stream points where it steps down above the mill (the falls
## that stand alone; the Mill Fall is a run of them).
func steps() -> Array[int]:
	var out: Array[int] = []
	for i in falls.size():
		var k := falls[i]
		var alone := (i == 0 or falls[i - 1] != k - 1) and (i == falls.size() - 1 or falls[i + 1] != k + 1)
		if alone and stream.pts[k].y < MILL.y:
			out.append(k)
	return out


func claims(p: Vector2) -> bool:
	if not ready():
		return false
	if p.distance_to(MEADOW) < MEADOW_RADIUS + 3.0:
		return true
	if p.distance_to(MILL) < ORCHARD + 6.0 or p.distance_to(POND) < POND_RADIUS + 12.0:
		return true
	if p.x > 780.0 and p.x < 1040.0 and p.y > 690.0:
		for k in FENCE.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, FENCE[k], FENCE[k + 1]).distance_to(p) < 7.5:
				return true
		var s := _stream_coarse.nearest(p)
		if s.y < 15.0 and s.x > 28.0:
			return true
		var l := walk._lane_coarse.nearest(p)
		if l.x > walk.fork + 14.0 and l.y < 44.0:
			return true
	return false


func plant(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	if not ready():
		return
	_rows(plan, rng)
	_pond(plan, rng)
	_steps(plan, rng)
	_fall(plan, rng)
	_fence(plan, rng)
	_meadow(plan, rng)


# --- F: the Tending, and 7: the orchard ---------------------------------------------

func _rows(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	var lane := walk.lane
	# the rows run the way the lane comes in
	var u := lane.dir(lane.length - 6.0)
	var v := u.orthogonal()
	var reach := int(TENDING / IN_ROW) + 2
	# (the second of the Stream Steps is the green one, in ferns under dark trees: the rows stop short of it)
	var green_a := Vector2.INF
	var green_b := Vector2.INF
	var st := steps()
	if st.size() > 1:
		var down := (stream.pts[st[1] + 1] - stream.pts[st[1]]).normalized()
		green_a = stream.pts[st[1]] - down * 6.0
		green_b = stream.pts[st[1]] + down * 24.0
	for j in range(-reach, reach + 1):
		for i in range(-reach, reach + 1):
			var p := MILL + u * (i * IN_ROW + (IN_ROW * 0.5 if j % 2 != 0 else 0.0)) + v * (j * ROW)
			var from_mill := p.distance_to(MILL)
			var on_lane := lane.nearest(p)
			var in_orchard := from_mill < ORCHARD and p.y < BLUFF
			var in_tending := on_lane.x > walk.fork + 18.0 and on_lane.y < 40.0 and from_mill < TENDING + 20.0
			if not in_orchard and not in_tending:
				continue
			# wild at the fork, kept at the mill: how far a tree stands off its place in the row
			var wild := clampf((from_mill - ORCHARD * 0.75) / (TENDING - ORCHARD * 0.75), 0.0, 1.0)
			p += Vector2.from_angle(rng.randf() * TAU) * (0.35 + 6.5 * wild ** 1.3) * sqrt(rng.randf())
			if p.distance_to(MILL) < YARD or p.distance_to(POND) < POND_RADIUS + 6.0 or p.y > BLUFF:
				continue
			if CourtHeight.distance_to_brook(p.x, p.y) < 7.0 or CourtLandHabitats.path_distance(p.x, p.y) < 5.0:
				continue
			if Geometry2D.get_closest_point_to_segment(p, green_a, green_b).distance_to(p) < 15.0:
				continue
			if CourtGlenPlanting.steep(p):
				continue
			var roll := rng.randf()
			if roll < 0.09 + 0.1 * wild:
				continue   # one has died, and nobody has replanted
			if rng.randf() < wild:
				# still the wood's cherry, getting smaller as it nears the rows
				var form: int = [Form.UMBRELLA, Form.TALL, Form.OLD, Form.TWIN, Form.WIDE][rng.randi() % 5]
				if plan.tree(&"vale_cherry", form, p, rng.randf() * TAU, lerpf(0.78, 1.25, wild) * rng.randf_range(0.88, 1.12)):
					for k in 1 + rng.randi() % 4:
						plan.litter("pink", p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.5, 6.0), rng.randf() * TAU, rng.randf_range(0.9, 1.6))
				continue
			# an apple: no two the same tree. A replanted one is young; a leaner leans along its row.
			var young := roll > 0.9
			var shape := rng.randi() % 4
			var yaw := rng.randf() * TAU
			if shape == 1:
				yaw = CourtValePlanting.lean_yaw(u * (1.0 if rng.randf() < 0.5 else -1.0)) + rng.randf_range(-0.4, 0.4)
			var size := rng.randf_range(0.42, 0.6) if young else rng.randf_range(0.86, 1.14) * (1.12 if shape == 3 else 1.0)
			if plan.tree(&"vale_apple", shape, p, yaw, size):
				# mown under: nothing but its own fallen blossom, and thin
				for k in rng.randi() % 4:
					plan.litter("white", p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.4, 3.6) * size, rng.randf() * TAU, rng.randf_range(0.8, 1.4))
	# the first rail of fence: beside the lane where the trees begin to stand in line, a gap in it
	# where a gate was
	var s := lane.length - 104.0
	var n := 0
	while s < lane.length - 26.0:
		n += 1
		var a := lane.beside(s, -1.0, 5.6)
		var b := lane.beside(s + RAIL, -1.0, 5.6)
		if n != 9 and n != 10 and CourtHeight.distance_to_brook(a.x, a.y) > 5.0:
			_rail(plan, rng, a, b)
		s += RAIL


## One rail of fence from a to b, and what grows where the scythe does not reach.
func _rail(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, a: Vector2, b: Vector2) -> void:
	plan.prop(&"fence_rail", (a + b) * 0.5, CourtValePlanting.lean_yaw(b - a))
	for k in rng.randi() % 4:
		var p := a.lerp(b, rng.randf()) + (b - a).orthogonal().normalized() * rng.randf_range(-0.7, 0.7)
		plan.long_grass(p, rng.randf() * TAU, rng.randf_range(0.8, 1.4))
	if rng.randf() < 0.22:
		CourtValePlanting.lay(plan, rng, "daisy_pink", a + Vector2.from_angle(rng.randf() * TAU) * 0.5, 0.2, true)


func _pond(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	var level := NAN
	for lake: Dictionary in CourtHeight.lakes():
		if lake["id"] == &"mill_pond":
			level = lake["level"]
	if is_nan(level):
		return
	# lilies in three rafts, each drifted against a different shore; open water between
	for raft: Array in [[0.6, 9.0, 24], [2.9, 11.0, 17], [4.5, 6.0, 10]]:
		var heart := POND + Vector2.from_angle(raft[0]) * float(raft[1])
		for k in int(raft[2]):
			var p := heart + Vector2(rng.randfn(0.0, 2.8), rng.randfn(0.0, 2.8))
			if p.distance_to(POND) < POND_RADIUS - 1.4:
				plan.afloat("lily_a" if rng.randf() < 0.6 else "lily_b", p, level, rng.randf() * TAU, rng.randf_range(1.0, 1.8))
	# The mill's shore (west) is mown to the water. The far shore is the pond's own: a weeping
	# cherry over the water and a young one beside it, and the bank grown up in three stands
	# (fern, then long grass, then fern again) with turf between them, so it is a bank and not a
	# collar; pink cushions come down to the water on the east, where the way goes on to the
	# Blue Hollow (the Darkening's first beat).
	var over := POND + Vector2.from_angle(-0.35) * (POND_RADIUS + 4.0)
	plan.tree(&"vale_cherry", Form.WEEPING, over, rng.randf() * TAU, 1.45)
	plan.tree(&"vale_cherry_blush", Form.YOUNG, POND + Vector2.from_angle(0.7) * (POND_RADIUS + 7.0), rng.randf() * TAU, 0.5)
	for stand: Array in [[-1.25, 0.34, 0], [-0.3, 0.3, 1], [0.95, 0.42, 0], [1.9, 0.26, 1]]:   # bearing, spread, fern or long grass
		for k in 34:
			var a := rng.randfn(stand[0], stand[1])
			var p := POND + Vector2.from_angle(a) * (POND_RADIUS + 0.3 + 5.5 * rng.randf() ** 1.6)
			if not CourtGlenPlanting.growable(p, 0.8):
				continue
			if int(stand[2]) == 0 and k % 4 != 0:
				_fern(plan, rng, p)
			else:
				plan.long_grass(p, rng.randf() * TAU, rng.randf_range(1.0, 1.8))
	for k in 30:
		var a := rng.randfn(0.3, 0.3)
		var out := 1.2 + 9.0 * rng.randf() ** 1.4
		var p := POND + Vector2.from_angle(a) * (POND_RADIUS + out)
		if CourtGlenPlanting.growable(p, 0.8):
			CourtValePlanting.lay(plan, rng, "daisy_pink", p, 1.0 - out / 10.2, true)
	# in the shallows: a bay of reeds and cattails on the north-west shore, and blue flags in two
	# clumps on the mill's own (the vale's blue, at the water)
	for k in 30:
		var p := POND + Vector2.from_angle(rng.randfn(3.95, 0.3)) * (POND_RADIUS + rng.randf_range(-1.9, 0.4))
		plan.plant(&"cattail" if k % 5 == 0 else &"reed_clump", p, rng.randf() * TAU, rng.randf_range(0.75, 1.15), 150.0)
	for clump: Array in [[2.35, 9], [3.2, 5]]:
		for k in int(clump[1]):
			var p := POND + Vector2.from_angle(rng.randfn(clump[0], 0.09)) * (POND_RADIUS + rng.randf_range(-0.8, 1.0))
			plan.plant(&"iris_clump", p, rng.randf() * TAU, rng.randf_range(0.85, 1.25), 150.0)
	# stones: a few at the water's edge by the stands, half in and half out
	for k in 9:
		plan.stone(k, POND + Vector2.from_angle(rng.randfn([-1.25, 0.95, 1.9][k % 3], 0.25)) * (POND_RADIUS + rng.randf_range(-1.4, 1.0)), rng.randf() * TAU, rng.randf_range(0.7, 2.0), k % 2 == 0)


# --- 6: the Stream Steps ---------------------------------------------------------------

func _steps(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	var which := 0
	for k in steps():
		var lip := stream.pts[k]
		var down := (stream.pts[k + 1] - lip).normalized()
		var across := -down.orthogonal()   # toward the west bank (you walk the east one)
		_sill(plan, rng, lip, down, across)
		var pool := lip + down * 9.0
		match which:
			0:
				# under a bough: a wide old cherry on the far bank, leaning out over the still reach,
				# its petals on the water's edge; blue under it
				var at := pool + across * 8.5
				if plan.tree(&"vale_cherry", Form.LEANING, at, CourtValePlanting.lean_yaw(pool - at), 1.3):
					for j in 40:
						var p := at + Vector2.from_angle(rng.randf() * TAU) * 8.0 * sqrt(rng.randf())
						if not CourtGlenPlanting.water(p):
							plan.litter("pink", p, rng.randf() * TAU, rng.randf_range(0.9, 1.7))
					for j in 26:
						var p := at + Vector2(rng.randfn(0.0, 3.2), rng.randfn(0.0, 3.2))
						if CourtGlenPlanting.growable(p, 2.6):
							CourtValePlanting.lay(plan, rng, "skybell", p, 1.0 - minf(p.distance_to(at) / 7.0, 1.0), true)
			1:
				# in ferns: both banks deep in them from the fall down the reach, moss on the stones,
				# two dark trees close over it. No flower: this one is green and wet.
				for j in 70:
					var t := rng.randf_range(-4.0, 22.0)
					var p := lip + down * t + across * rng.randf_range(3.0, 9.5) * (1.0 if rng.randf() < 0.5 else -1.0)
					if CourtGlenPlanting.growable(p, 2.4):
						if j % 9 == 0:
							plan.plant(&"moss_mound", p, rng.randf() * TAU, rng.randf_range(0.5, 1.0), 140.0, false)
						else:
							_fern(plan, rng, p)
				plan.tree(CourtValePlanting.DARK, 2, lip - down * 3.0 + across * 11.0, rng.randf() * TAU, 1.1)
				plan.tree(CourtValePlanting.DARK, 1, pool + down * 4.0 + across * 10.5, rng.randf() * TAU, 0.9)
				plan.tree(CourtValePlanting.DARK, 0, lip + down * 2.0 - across * 13.5, rng.randf() * TAU, 1.2)   # (and one back from the bank you walk: you go under it)
			_:
				# open: no tree near it. Sun on the water, daisies in a drift down the near bank, long
				# grass, a group of blue mounds across it.
				for j in 70:
					var t := rng.randfn(8.0, 6.0)
					var off := 10.5 * rng.randf() ** 1.7   # thick at the water, a few far up the bank
					var p := lip + down * (t + off * 0.5) - across * (3.4 + off)
					if CourtGlenPlanting.growable(p, 2.6):
						if j % 4 == 0:
							plan.long_grass(p, rng.randf() * TAU, rng.randf_range(0.9, 1.5))
						else:
							CourtValePlanting.lay(plan, rng, "daisy_pink", p, (1.0 - minf(absf(t - 8.0) / 12.0, 1.0)) * (1.0 - off / 12.0), true)
				for m in 3:
					plan.shrub(&"mound_blue", m, pool + across * (9.0 + 2.2 * m) + down * rng.randf_range(-3.0, 3.0), rng.randf() * TAU, rng.randf_range(0.7, 1.3))
		which += 1


## A fall's stones: great ones either side of the lip, more down both banks of the drop, bare
## ones standing in the reach below. The water comes between them (cascades).
func _sill(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, lip: Vector2, down: Vector2, across: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		plan.stone(rng.randi(), lip + across * side * rng.randf_range(2.8, 3.5) + down * rng.randf_range(-0.6, 0.8), rng.randf() * TAU, rng.randf_range(2.2, 3.4))
		for j in 2 + rng.randi() % 3:
			plan.stone(rng.randi(), lip + across * side * rng.randf_range(3.2, 6.5) + down * rng.randf_range(-2.5, 5.0), rng.randf() * TAU, rng.randf_range(0.9, 2.4))
	for j in 5 + rng.randi() % 5:
		plan.stone(rng.randi(), lip + down * rng.randf_range(3.0, 11.0) + across * rng.randf_range(-2.6, 2.6), rng.randf() * TAU, rng.randf_range(0.5, 1.3), true)


# --- G: the Listening, and 8: the Mill Fall -----------------------------------------------

func _fall(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	var top := _lip()
	if top < 0:
		return
	var lip := stream.pts[top]
	var out := (stream.pts[top + 1] - lip).normalized()
	var side := out.orthogonal()
	# G, the Listening: from the mill down to the lip the fern thickens and the stones go bare and dark
	var from := stream.nearest(MILL + Vector2(0.0, 10.0)).x
	var s := from
	while s < stream.run[top] - 1.0:
		var g := clampf((s - from) / (stream.run[top] - from), 0.0, 1.0)
		var here := stream.at(s)
		var down := stream.dir(s)
		var across := down.orthogonal()
		for bank: float in [-1.0, 1.0]:
			for j in int(1.0 + 4.0 * g + rng.randf()):
				var p := here + across * bank * rng.randf_range(3.2, 5.0 + 6.0 * g) + down * rng.randf_range(-1.5, 1.5)
				if CourtGlenPlanting.growable(p, 2.4):
					_fern(plan, rng, p, lerpf(0.7, 1.0, g))
			if rng.randf() < g * (1.0 if g > 0.85 else 0.35):
				plan.stone(rng.randi(), here + across * bank * rng.randf_range(2.6, 4.6), rng.randf() * TAU, rng.randf_range(1.2, 3.2), true)
		s += 2.6
	# 8, the Mill Fall: the stream goes over the bluff in one fall (CourtHeight.BROOK_STEPS) into a
	# dell cut back into it. A great bare stone either side of the lip, the water between them;
	for bank: float in [-1.0, 1.0]:
		plan.stone(rng.randi(), lip + side * bank * rng.randf_range(2.9, 3.4) - out * rng.randf_range(0.2, 1.0), rng.randf() * TAU, rng.randf_range(2.8, 3.8), true)
	# at its foot a heap of them that the water breaks on, the greatest under the fall;
	for j in 10:
		var t := rng.randf_range(2.6, 7.5)
		plan.stone(j, lip + out * t + side * rng.randfn(0.0, 2.6), rng.randf() * TAU, lerpf(3.6, 1.2, (t - 2.6) / 4.9) * rng.randf_range(0.75, 1.15), true)
	# and smaller ones standing down the still reach under it.
	for j in 9:
		plan.stone(j, lip + out * rng.randf_range(8.0, 22.0) + side * rng.randf_range(-2.3, 2.3), rng.randf() * TAU, rng.randf_range(0.6, 1.4), true)
	# Mossed boulders lie against the wall's foot where they fell from it, either side, great ones
	# and lesser, and a few have rolled further;
	for j in 18:
		var bank := 1.0 if j % 2 == 0 else -1.0
		var rolled := j % 4 == 3
		var great := not rolled and j % 3 != 0
		# (the great ones bare and dark like the wall's own rock wet; moss on the lesser)
		plan.stone(j, lip + out * (rng.randf_range(5.5, 10.0) if rolled else rng.randf_range(2.6, 4.6)) + side * bank * rng.randf_range(4.8, 21.0), rng.randf() * TAU,
			rng.randf_range(2.4, 4.4) if great else rng.randf_range(1.0, 2.1), great)
	# fern hangs over the wall's edge from above;
	for j in 46:
		var p := lip - out * rng.randf_range(2.2, 4.2) + side * rng.randf_range(4.0, 24.0) * (1.0 if j % 2 == 0 else -1.0)
		if CourtGlenPlanting.growable(p, 2.4):
			_fern(plan, rng, p)
	# and the dell is fern: deep under the wall, thinning down its flanks toward the river, moss
	# on what rock shows through.
	for j in 210:
		var t := 1.5 + 30.0 * rng.randf() ** 1.5
		var w := rng.randf_range(3.3, 5.0 + 17.0 * (1.0 - t / 31.5) * sqrt(rng.randf()))
		var p := lip + out * t + side * w * (1.0 if rng.randf() < 0.5 else -1.0)
		if not CourtGlenPlanting.growable(p, 2.4):
			continue
		if j % 9 == 0:
			plan.plant(&"moss_mound", p, rng.randf() * TAU, rng.randf_range(0.5, 1.1), 140.0, false)
		else:
			_fern(plan, rng, p, lerpf(1.1, 0.75, t / 31.5))   # (waist-high under the wall, less down the flanks)
	# Dark trees on the bluff either side of the lip and on the dell's flanks below, so the water is
	# white against them from the river; and one rose cherry weeping over the edge.
	var n := 0
	for spot: Array in [[-4.0, 10.5], [-1.5, -14.5], [-9.0, 16.0], [9.0, -15.5], [13.0, 14.5], [-12.0, -23.0]]:
		n += 1
		plan.tree(CourtValePlanting.DARK, n, lip + out * float(spot[0]) + side * float(spot[1]), rng.randf() * TAU, rng.randf_range(0.85, 1.3))
	plan.tree(&"vale_cherry_rose", Form.WEEPING, lip - out * 5.5 - side * 7.0, rng.randf() * TAU, 1.15)


## A fern where fern is the point: the tall shuttlecock (tools/grove fern_tall), and one in six the
## low rosette at its foot. (The low one lies in the grass and is seen from above as flat blades;
## a bank of them does not read as fern.)
func _fern(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator, p: Vector2, big: float = 1.0) -> void:
	if rng.randi() % 6 == 0:
		plan.fern(rng.randi() % 2, p, rng.randf() * TAU, rng.randf_range(0.9, 1.6))
	else:
		plan.fern(rng.randi() % 2, p, rng.randf() * TAU, rng.randf_range(0.65, 1.2) * big, true)


## The Mill Fall's lip: the stream point the water goes over the bluff from (the first fall below
## the mill), or -1.
func _lip() -> int:
	for k in falls:
		if stream.pts[k].y > MILL.y:
			return k
	return -1


# --- H: the Fence Line --------------------------------------------------------------------

func _fence(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	var n := 0
	for k in FENCE.size() - 1:
		var a: Vector2 = FENCE[k]
		var b: Vector2 = FENCE[k + 1]
		var along := (b - a).normalized()
		var d := 0.0
		while d + RAIL <= a.distance_to(b) + 0.5:
			n += 1
			# (a gap where the stile is: you cross here)
			if n != 14:
				_rail(plan, rng, a + along * d, a + along * (d + RAIL))
			# long grass along it, thick, and seeding into the wood on the side nobody walks
			for j in 3 + rng.randi() % 4:
				var p := a + along * (d + rng.randf() * RAIL) + along.orthogonal() * rng.randf_range(-0.5, 3.4)
				plan.long_grass(p, rng.randf() * TAU, rng.randf_range(0.9, 1.7))
			d += RAIL


# --- 9: the Bee Meadow ---------------------------------------------------------------------

func _meadow(plan: CourtGlenPlanting.Plan, rng: RandomNumberGenerator) -> void:
	# three fields, one a colour: where pink stands highest the drift is pink, and so on, so the
	# colours lie in drifts twenty or thirty metres across with ragged borders, each with the
	# others through it (every patch is a mix); where all three are low the meadow is grass
	var fields: Array[FastNoiseLite] = []
	for k in 3:
		var f := FastNoiseLite.new()
		f.seed = plan.content.seed + 41 + 13 * k
		f.frequency = 0.03
		fields.append(f)
	var kinds := ["meadow_pink", "meadow_blue", "meadow_white"]
	for k in 5400:
		var p := MEADOW + Vector2.from_angle(rng.randf() * TAU) * MEADOW_RADIUS * sqrt(rng.randf())
		var best := 0
		var top := -INF
		for i in 3:
			var here := fields[i].get_noise_2d(p.x, p.y)
			if here > top:
				top = here
				best = i
		# (thinner toward the meadow's edge, so the wood's floor takes over from it)
		var edge := clampf((MEADOW_RADIUS - p.distance_to(MEADOW)) / 8.0, 0.0, 1.0)
		var depth := clampf((top + 0.05) / 0.4, 0.0, 1.0) * edge
		if depth <= 0.0 or rng.randf() > 0.2 + 0.8 * depth:
			if rng.randf() < 0.16 and CourtGlenPlanting.growable(p, 1.0):
				plan.long_grass(p, rng.randf() * TAU, rng.randf_range(0.8, 1.6))
			continue
		if p.distance_to(TOWER) < 7.0 or not CourtGlenPlanting.growable(p, 1.0):
			continue
		plan.flower(CourtValePlanting.patch(kinds[best], depth, rng), p, rng.randf() * TAU, rng.randf_range(0.85, 1.4), false, MEADOW_NEAR)


# --- what the places hand the region besides plants ------------------------------------------

## Butterflies and pollen over the meadow. [[fx id, Vector3(x, height over the ground, z)]]
static func effects(_content: CourtRegionContent) -> Array:
	var out: Array = []
	for spot: Array in [[-18.0, -10.0], [14.0, 6.0], [-4.0, 24.0]]:
		out.append([&"fx_butterflies", Vector3(MEADOW.x + float(spot[0]), 1.2, MEADOW.y + float(spot[1]))])
	out.append([&"fx_pollen_motes", Vector3(MEADOW.x, 2.0, MEADOW.y - 14.0)])
	out.append([&"fx_pollen_motes", Vector3(MEADOW.x + 22.0, 2.0, MEADOW.y + 12.0)])
	# spray where the Mill Fall lands
	for fall: Dictionary in cascades(_content):
		var top: Vector3 = fall["top"]
		var foot: Vector3 = fall["foot"]
		if top.y - foot.y > 5.0:
			out.append([&"fx_water_mist", Vector3(foot.x, 1.4, foot.z)])
			out.append([&"fx_water_mist", Vector3(foot.x, 1.0, foot.z + 3.0)])
	return out


## White water wherever the stream falls: at each of the Stream Steps, and stride after stride
## down the Mill Fall. [{top, foot, width}]
static func cascades(_content: CourtRegionContent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in CourtHeight.brooks():
		if b["id"] != &"vale_stream":
			continue
		var pts: PackedVector2Array = b["points"]
		var lv: PackedFloat32Array = b["levels"]
		for k in lv.size() - 1:
			if lv[k] - lv[k + 1] <= STEP_FALL:
				continue
			var down := (pts[k + 1] - pts[k]).normalized()
			var top := pts[k] - down * 0.4
			var foot := pts[k + 1] + down * 0.9
			out.append({"top": Vector3(top.x, lv[k] + 0.04, top.y), "foot": Vector3(foot.x, lv[k + 1] + 0.03, foot.y), "width": 3.0})
	return out
