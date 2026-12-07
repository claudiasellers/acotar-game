class_name CourtPlacePlanting
extends RefCounted
## A region planted by place (docs/lanes/court-planting-by-place.md): which
## planting its content names (CourtRegionContent.place_planting), and what
## that planting hands the region. The scatter, the planting report and the
## region ask here, so a new place's planting is one more line in each match.
##   &"glen"  CourtGlenPlanting: the Starlight Glen
##   &"vale"  CourtValePlanting: Blossom Vale


static func applies(content: CourtRegionContent) -> bool:
	return content.place_planting == CourtGlenPlanting.ID or content.place_planting == CourtValePlanting.ID


## The place's trees, flowers and bank plants as scatter layers.
static func layers(content: CourtRegionContent) -> Array[ScatterLayer]:
	match content.place_planting:
		CourtGlenPlanting.ID:
			return CourtGlenPlanting.layers(content)
		CourtValePlanting.ID:
			return CourtValePlanting.layers(content)
	return []


## Where every trunk stands, as last laid (the sward grows long at a trunk's foot).
static func trunks(region_id: StringName) -> PackedVector2Array:
	return CourtGlenPlanting.trunks(region_id)


## A composed place's own particles: [[fx id, Vector3(x, height over the ground, z)]].
static func effects(content: CourtRegionContent) -> Array:
	match content.place_planting:
		CourtGlenPlanting.ID:
			return CourtGlenPlaces.effects(content)
		CourtValePlanting.ID:
			return CourtValeWalk.effects(content)
	return []


## The material a lake's water wears when its place gives it its own ("" for the court's).
static func water_material(content: CourtRegionContent, lake: Dictionary) -> String:
	if content.place_planting == CourtValePlanting.ID:
		return CourtValePlanting.WATER.get(lake["id"], "")
	return ""


## Small falls a place adds: [{top: Vector3, foot: Vector3, width: float}], world space.
static func cascades(content: CourtRegionContent) -> Array[Dictionary]:
	if content.place_planting == CourtValePlanting.ID:
		return CourtValeWalk.cascades(content)
	return []
