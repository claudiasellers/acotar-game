class_name CourtGreatTrees
extends RefCounted
## The court's great trees (docs/lanes/court-planting-by-place.md, "Assets we do
## not have"): the trees the places need and the game lacked, each designed
## from what the book says of it. They are grown by the estate's tree-builder
## (tools/blender/estate_tree.py, COURT) and drawn with the estate trees'
## shaders, so they stand beside the manor's trees as family; the models are
## the court's own (assets/trees/great/tree_<species>_<a..>.glb).
##
## A model is one mesh with a surface per part (tree_bark, tree_leaves,
## tree_core), as EstateTrees' are.

const DIR := "res://world/spring_court/wider/assets/trees/great/"
const LETTERS := "abcdefgh"
## The long fronds' shader (the picture repeats down a strand), and how brightly blossom chains glow.
const FROND_SHADER := "res://world/spring_court/wider/court_frond.gdshader"
const BLOOM_GLOW := 2.2
const VALE_PUFF := "res://world/spring_court/manor_estate/flora/trees/puff_cherry_blossom.png"
const VALE_BARK := "res://world/spring_court/wider/assets/trees/ez/bark_oak.png"
const VALE_FROND := "res://world/spring_court/wider/assets/trees/great/frond_wisteria.png"
## species -> height (m, the builder's COURT table), leaf bands [shadow, mid,
## light], the leaf-clump picture, the bark picture with its tint and painted
## mean, and the trunk's radius at chest height (m) for colliders.
const TREES := {
	# book ch 14: a ring of white birches "tall and straight as pillars"
	&"pillar_birch": {"height": 18.0,
		"bands": [Color(0.36, 0.62, 0.42), Color(0.60, 0.84, 0.52), Color(0.86, 0.97, 0.66)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/puff_birch.png",
		"bark": "res://world/spring_court/wider/assets/trees/ez/bark_birch.png",
		"bark_col": Color(0.93, 0.91, 0.88), "bark_mean": 0.582, "trunk": 0.225},
	# The knolls' trees (the glen: one to a knoll, and you find your way by them).
	# Each is built its own way, so no two share an outline (owner, 2026-11-16).
	# the great oak: wider than tall, heavy level boughs
	&"great_oak": {"height": 22.0,
		"bands": [Color(0.30, 0.56, 0.44), Color(0.50, 0.79, 0.56), Color(0.78, 0.95, 0.72)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/puff_oak.png",
		"bark": "res://world/spring_court/wider/assets/trees/ez/bark_oak.png",
		"bark_col": Color(0.56, 0.42, 0.43), "bark_mean": 0.338, "trunk": 1.2},
	# book ch 6: a lone sycamore on a knoll. A tall grey bole, a tower of a few great billows, a yellower green
	&"great_sycamore": {"height": 28.0,
		"bands": [Color(0.34, 0.58, 0.36), Color(0.57, 0.81, 0.46), Color(0.85, 0.96, 0.60)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/puff_pear_tree.png",
		"bark": "res://world/spring_court/wider/assets/trees/ez/bark_birch.png",
		"bark_col": Color(0.74, 0.71, 0.74), "bark_mean": 0.582, "trunk": 1.04},
	# book ch 10: "an elm with a coarse trunk". A vase: limbs climbing out of a high bole, the leaves in plates
	# across the top; a deep cool green
	&"great_elm": {"height": 25.0,
		"bands": [Color(0.24, 0.50, 0.42), Color(0.42, 0.72, 0.54), Color(0.70, 0.91, 0.70)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/puff_oak.png",
		"bark": "res://world/spring_court/wider/assets/trees/ez/bark_oak.png",
		"bark_col": Color(0.46, 0.38, 0.42), "bark_mean": 0.338, "trunk": 1.0},
	# the aspen spire: a column, a pale stem, a silvered green
	&"aspen_spire": {"height": 27.0,
		"bands": [Color(0.40, 0.62, 0.52), Color(0.64, 0.84, 0.66), Color(0.88, 0.97, 0.82)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/puff_birch.png",
		"bark": "res://world/spring_court/wider/assets/trees/ez/bark_birch.png",
		"bark_col": Color(0.84, 0.86, 0.80), "bark_mean": 0.582, "trunk": 0.49},
	# the old thorn, wind-made and white with may, and the thorn bush that stands between the grass and the crowns
	&"old_thorn": {"height": 7.0, "blossom": true,
		"bands": [Color(0.86, 0.80, 0.80), Color(0.98, 0.95, 0.94), Color(1.0, 0.99, 0.98)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/puff_crab_apple.png",
		"bark": "res://world/spring_court/wider/assets/trees/ez/bark_oak.png",
		"bark_col": Color(0.50, 0.40, 0.42), "bark_mean": 0.338, "trunk": 0.41},
	# The Weeping Lady, Willow Mere's landmark: silver where every other tree is green, on a dark bole, three
	# times a willow's height; among her fronds hang chains of blossom, each ending in a drop of light
	# (the "bloom" surface: the woods' foliage shader, its own colours, and it glows).
	&"weeping_lady": {"height": 36.0,
		"bands": [Color(0.40, 0.48, 0.76), Color(0.68, 0.77, 0.95), Color(0.93, 0.96, 1.0)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/frond_willow.png",
		"bark": "res://world/spring_court/wider/assets/trees/ez/bark_oak.png",
		"bark_col": Color(0.27, 0.22, 0.36), "bark_mean": 0.338, "trunk": 1.8, "faces": &"willow_mere"},
	# the great cherry: the Blossom Knoll's, the one pink tree on the glen's main walk (CourtGlenPlaces)
	&"great_cherry": {"height": 15.0, "blossom": true,
		"bands": [Color(0.80, 0.50, 0.64), Color(0.96, 0.72, 0.83), Color(1.0, 0.90, 0.94)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/puff_cherry_blossom.png",
		"bark": "res://world/spring_court/wider/assets/trees/ez/bark_oak.png",
		"bark_col": Color(0.36, 0.26, 0.31), "bark_mean": 0.338, "trunk": 0.93},
	&"thorn_bush": {"height": 3.2, "blossom": true,
		"bands": [Color(0.86, 0.80, 0.80), Color(0.98, 0.95, 0.94), Color(1.0, 0.99, 0.98)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/puff_crab_apple.png",
		"bark": "res://world/spring_court/wider/assets/trees/ez/bark_oak.png",
		"bark_col": Color(0.50, 0.40, 0.42), "bark_mean": 0.338, "trunk": 0.17},
	# Blossom Vale's trees (docs/lanes/court-planting-by-place.md, "Blossom Vale"; owner, 2026-12-06: "the
	# color scheme of a cherry blossom forest", pink above and blue below, with "darkness and depth").
	# Their blossom is banded like a leaf (not "blossom": the painted puff keeps only its shape), so one
	# model is every pink: a deep shadow band under a pale light one is where the depth comes from.
	# "model": the species whose builds it wears. "near", "far": a wood tree is drawn in two steps, its
	# full self to "near" metres and its far form from there to "far", switched tree by tree in the
	# shader (three thousand of them: a chunk's worth at a time is too coarse, and too many draws).
	# the vale cherry, the wood's fabric, in the vale's pinks from palest to deepest
	&"vale_cherry": {"height": 11.0, "near": 80.0, "far": 520.0, "far_builds": [0, 1, 2, 0, 0, 0, 2, 1],
		"bands": [Color(0.57, 0.25, 0.41), Color(0.93, 0.55, 0.70), Color(1.0, 0.80, 0.87)],
		"puff": VALE_PUFF, "bark": VALE_BARK, "bark_col": Color(0.30, 0.21, 0.25), "bark_mean": 0.338, "trunk": 0.23},
	&"vale_cherry_blush": {"height": 11.0, "near": 80.0, "far": 520.0, "model": &"vale_cherry",
		"bands": [Color(0.70, 0.40, 0.52), Color(0.97, 0.71, 0.79), Color(1.0, 0.88, 0.90)],
		"puff": VALE_PUFF, "bark": VALE_BARK, "bark_col": Color(0.34, 0.25, 0.28), "bark_mean": 0.338, "trunk": 0.23},
	&"vale_cherry_rose": {"height": 11.0, "near": 80.0, "far": 520.0, "model": &"vale_cherry",
		"bands": [Color(0.45, 0.15, 0.32), Color(0.84, 0.38, 0.58), Color(0.97, 0.66, 0.78)],
		"puff": VALE_PUFF, "bark": VALE_BARK, "bark_col": Color(0.25, 0.17, 0.22), "bark_mean": 0.338, "trunk": 0.23},
	&"vale_cherry_raspberry": {"height": 11.0, "near": 80.0, "far": 520.0, "model": &"vale_cherry",
		"bands": [Color(0.36, 0.09, 0.24), Color(0.74, 0.24, 0.47), Color(0.95, 0.56, 0.71)],
		"puff": VALE_PUFF, "bark": VALE_BARK, "bark_col": Color(0.23, 0.15, 0.20), "bark_mean": 0.338, "trunk": 0.23},
	&"vale_cherry_lilac": {"height": 11.0, "near": 80.0, "far": 520.0, "model": &"vale_cherry",
		"bands": [Color(0.42, 0.32, 0.60), Color(0.78, 0.68, 0.93), Color(0.95, 0.90, 1.0)],
		"puff": VALE_PUFF, "bark": VALE_BARK, "bark_col": Color(0.27, 0.21, 0.29), "bark_mean": 0.338, "trunk": 0.23},
	# the white tree (a way divides here) and the blue tree (something is hidden near): the wood's two signs
	# (the sign trees, white where a way divides and blue where something is hidden, are what you
	# walk toward: they keep their whole crown to 170 m. The white one closes the nave's vista from
	# 80 m off and stood there in its far form, a stack of pads.)
	&"vale_cherry_white": {"height": 11.0, "near": 170.0, "far": 520.0, "model": &"vale_cherry",
		"bands": [Color(0.68, 0.63, 0.72), Color(0.97, 0.95, 0.96), Color(1.0, 1.0, 1.0)],
		"puff": VALE_PUFF, "bark": VALE_BARK, "bark_col": Color(0.30, 0.21, 0.25), "bark_mean": 0.338, "trunk": 0.23},
	&"vale_cherry_blue": {"height": 11.0, "near": 170.0, "far": 520.0, "model": &"vale_cherry",
		"bands": [Color(0.27, 0.40, 0.68), Color(0.60, 0.77, 0.95), Color(0.88, 0.95, 1.0)],
		"puff": VALE_PUFF, "bark": VALE_BARK, "bark_col": Color(0.27, 0.21, 0.29), "bark_mean": 0.338, "trunk": 0.23},
	# the Cider Mill's orchard apple: blossom white touched pink over young green leaf (its shadow band is
	# the leaf: an apple in flower is green and white together, which is how it differs from the white
	# sign tree and from every cherry). Low, in four shapes.
	&"vale_apple": {"height": 6.5, "near": 80.0, "far": 420.0,
		"bands": [Color(0.36, 0.52, 0.36), Color(0.96, 0.80, 0.84), Color(1.0, 0.96, 0.96)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/puff_crab_apple.png",
		"bark": VALE_BARK, "bark_col": Color(0.33, 0.27, 0.26), "bark_mean": 0.338, "trunk": 0.27},
	# the Petal Climb's one bent sapling: the old thorn's wind-made shape, in blush
	&"vale_thorn": {"height": 7.0, "model": &"old_thorn",
		"bands": [Color(0.70, 0.40, 0.52), Color(0.97, 0.71, 0.79), Color(1.0, 0.88, 0.90)],
		"puff": VALE_PUFF, "bark": VALE_BARK, "bark_col": Color(0.30, 0.22, 0.25), "bark_mean": 0.338, "trunk": 0.41},
	# the Blossom Cathedral's: a tall dark column, ribs of blossom meeting over the lane
	&"nave_cherry": {"height": 21.0, "near": 150.0, "far": 700.0,
		"bands": [Color(0.54, 0.23, 0.39), Color(0.92, 0.54, 0.69), Color(1.0, 0.79, 0.86)],
		"puff": VALE_PUFF, "bark": VALE_BARK, "bark_col": Color(0.22, 0.15, 0.19), "bark_mean": 0.338, "trunk": 0.63},
	# the holm: the vale's dark tree, one in eight, so the pinks have something to be pale against
	&"vale_holm": {"height": 14.0, "near": 80.0, "far": 520.0, "far_builds": [0, 1, 2],
		"bands": [Color(0.07, 0.19, 0.20), Color(0.15, 0.34, 0.30), Color(0.33, 0.53, 0.40)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/puff_oak.png",
		"bark": VALE_BARK, "bark_col": Color(0.24, 0.19, 0.20), "bark_mean": 0.338, "trunk": 0.36},
	# the wisteria: half an arch (it leans along +X: the planting turns each in over the walk), all hanging
	# racemes, lilac at the shoulder closing to violet buds, and its powder-blue sister
	&"wisteria": {"height": 9.5, "near": 100.0, "far": 420.0,
		"bands": [Color(0.30, 0.20, 0.57), Color(0.57, 0.47, 0.87), Color(0.82, 0.76, 0.98)],
		"puff": VALE_FROND, "bark": VALE_BARK, "bark_col": Color(0.27, 0.21, 0.23), "bark_mean": 0.338, "trunk": 0.29},
	&"wisteria_blue": {"height": 9.5, "near": 100.0, "far": 420.0, "model": &"wisteria",
		"bands": [Color(0.24, 0.32, 0.64), Color(0.50, 0.64, 0.92), Color(0.78, 0.88, 1.0)],
		"puff": VALE_FROND, "bark": VALE_BARK, "bark_col": Color(0.27, 0.21, 0.23), "bark_mean": 0.338, "trunk": 0.29},
	&"wisteria_pink": {"height": 9.5, "near": 100.0, "far": 420.0, "model": &"wisteria",
		"bands": [Color(0.56, 0.24, 0.47), Color(0.90, 0.56, 0.76), Color(1.0, 0.82, 0.91)],
		"puff": VALE_FROND, "bark": VALE_BARK, "bark_col": Color(0.27, 0.21, 0.23), "bark_mean": 0.338, "trunk": 0.29},
	# the vale's mounds, head high, between the flowers and the crowns: the thorn bush's model in rose and in
	# hydrangea blue (the blue the wood keeps below the pink)
	&"mound_rose": {"height": 3.2, "near": 60.0, "far": 150.0, "model": &"thorn_bush",
		"bands": [Color(0.62, 0.27, 0.44), Color(0.94, 0.58, 0.73), Color(1.0, 0.85, 0.91)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/puff_crab_apple.png",
		"bark": VALE_BARK, "bark_col": Color(0.30, 0.24, 0.24), "bark_mean": 0.338, "trunk": 0.17},
	&"mound_blue": {"height": 3.2, "near": 60.0, "far": 150.0, "model": &"thorn_bush",
		"bands": [Color(0.36, 0.48, 0.76), Color(0.65, 0.79, 0.97), Color(0.90, 0.96, 1.0)],
		"puff": "res://world/spring_court/manor_estate/flora/trees/puff_crab_apple.png",
		"bark": VALE_BARK, "bark_col": Color(0.30, 0.24, 0.24), "bark_mean": 0.338, "trunk": 0.17},
}

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}
static var _builds: Dictionary = {}


static func has(species: StringName) -> bool:
	return TREES.has(species) and builds(species) > 0


## How many builds the species has (tree_<species>_a.glb, _b, ...).
static func builds(species: StringName) -> int:
	if not _builds.has(species):
		var n := 0
		while n < LETTERS.length() and ResourceLoader.exists(path(species, n)):
			n += 1
		_builds[species] = n
	return _builds[species]


static func path(species: StringName, build: int) -> String:
	return "%stree_%s_%s.glb" % [DIR, model_of(species), LETTERS[build]]


## The species whose builds this one wears (itself, unless it is another's model in its own colours).
static func model_of(species: StringName) -> StringName:
	return (TREES.get(species, {}) as Dictionary).get("model", species)


## The turn (rotation.y) that sets a leaning tree's lean (its +X) toward the
## site it bows to, from where it stands; 0 for a tree that faces nowhere.
static func facing(species: StringName, from: Vector2) -> float:
	var t: Dictionary = TREES.get(species, {})
	if not t.has("faces"):
		return 0.0
	var to := CourtHeight.site(t["faces"]) - from
	return atan2(-to.y, to.x)


static func height_of(species: StringName) -> float:
	return float(TREES[species]["height"])


## Where a wood tree changes from its full self to its far form (m), and how far that is drawn;
## 0 for a tree drawn the knolls' way (by the chunk, its far form as the layer's impostor).
static func near_of(species: StringName) -> float:
	return float((TREES.get(species, {}) as Dictionary).get("near", 0.0))


static func far_of(species: StringName) -> float:
	return float((TREES.get(species, {}) as Dictionary).get("far", 0.0))


## Which build's far form stands for `build` far off. A wood tree's far forms are one layer for many
## builds (a draw a species a chunk, not a build): its model's "far_builds" names, build by build,
## the far form nearest its outline (a tall one's, a wide one's, a round one's); else the first.
static func far_build(species: StringName, build: int) -> int:
	var map: Array = (TREES.get(model_of(species), {}) as Dictionary).get("far_builds", [])
	return int(map[build]) if build < map.size() else 0


## The species' build (wrapped into range), standing on y = 0 at its height.
static func mesh(species: StringName, build: int = 0) -> Mesh:
	var n := builds(species)
	if n == 0:
		return null
	var file := path(species, posmod(build, n))
	var key := "%s|%s" % [species, file]
	if _meshes.has(key):
		return _meshes[key]
	var scene := (load(file) as PackedScene).instantiate()
	var found: Mesh = null
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		found = mi.mesh
		break
	scene.free()
	if found != null:
		if model_of(species) != species:
			found = found.duplicate()   # another species' model: its own copy, to wear its own materials
		for i in found.get_surface_count():
			var src := found.surface_get_material(i)
			var part := StringName(String(src.resource_name).trim_prefix("tree_")) if src != null else &"core"
			found.surface_set_material(i, material(species, part))
	_meshes[key] = found
	return found


## One material per species and part, shared by the species' builds: the
## estate trees' shaders (cut-out for the leaf clumps, solid for the rest).
static func material(species: StringName, part: StringName) -> ShaderMaterial:
	var key := "%s/%s" % [species, part]
	if _materials.has(key):
		return _materials[key]
	if part == &"bloom":
		# blossom chains: the woods' foliage in its own colours, lit a little from within
		var b := FloraLibrary.material(&"bloom").duplicate() as ShaderMaterial
		b.set_shader_parameter(&"sparkle", 0.0)
		b.set_shader_parameter(&"rim_strength", 0.1)
		b.set_shader_parameter(&"glow_energy", BLOOM_GLOW)
		b.resource_name = "tree_%s" % part
		_materials[key] = b
		return b
	var t: Dictionary = TREES[species]
	var number: int = EstateTrees.PARTS.get(part, 2)
	var m := ShaderMaterial.new()
	# (named as the model's own material is: a species that wears another's model reads its parts off
	# the mesh the first species has already dressed)
	m.resource_name = "tree_%s" % part
	m.shader = load(FROND_SHADER if part == &"fronds" else (EstateTrees.SHADER if number == 1 else EstateTrees.SHADER_SOLID)) as Shader
	m.set_shader_parameter(&"part", number)
	m.set_shader_parameter(&"tex", load(String(t["bark"]) if part == &"bark" else String(t["puff"])))
	# a blossom tree's clumps are painted in their own colours (as the estate's are)
	m.set_shader_parameter(&"own_colour", bool(t.get("blossom", false)) and part == &"leaves")
	m.set_shader_parameter(&"hanging", part == &"fronds")
	m.set_shader_parameter(&"bark_col", t["bark_col"])
	m.set_shader_parameter(&"bark_mean", t["bark_mean"])
	var bands: Array = t["bands"]
	m.set_shader_parameter(&"shadow_col", bands[0])
	m.set_shader_parameter(&"mid_col", bands[1])
	m.set_shader_parameter(&"light_col", bands[2])
	m.set_shader_parameter(&"model_height", float(t["height"]))
	if t.has("near"):
		m.set_shader_parameter(&"lod_end", float(t["near"]))
	_materials[key] = m
	return m
