## The dev book's Feyre page: refill her, give her items and arrows, dress her
## in any piece, whistle for the mare. Everything goes through the systems'
## own public calls (vitals, Gameplay.inventory, Gameplay.wardrobe, MountDirector).
class_name DevFeyrePage
extends RefCounted

const ITEM_DIRS: Array[String] = ["res://data/items", "res://data/ingredients"]
const ARROWS := &"arrow_wood"

var book: DevBook
var items: GridContainer
var search: LineEdit


static func make(owner_book: DevBook) -> Control:
	var p := DevFeyrePage.new()
	p.book = owner_book
	return p._build()


## {id, name} for every item and ingredient, by name.
static func item_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for dir in ITEM_DIRS:
		for file in DirAccess.get_files_at(dir):
			var f := file.trim_suffix(".remap")
			if not f.ends_with(".tres"):
				continue
			var r := load("%s/%s" % [dir, f])
			if r and "id" in r and StringName(r.get(&"id")) != &"":
				var shown := String(r.get(&"display_name")) if "display_name" in r else ""
				out.append({"id": StringName(r.get(&"id")), "name": shown if shown != "" else DevBook.pretty(r.get(&"id"))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.name) < String(b.name))
	return out


func _build() -> Control:
	var list := DevBook.page("Feyre")
	var feyre := DevPlaces.feyre_in(book.get_tree())
	if feyre == null:
		list.add_child(DevBook.label("Start a game, or jump to a scene, to change Feyre.", &"SatchelBody", true))
		return list.get_parent().get_parent()
	list.add_child(DevBook.label("Her", &"SatchelHeading"))
	var her := DevBook.grid(list)
	her.add_child(DevBook.button("Refill health, stamina, nerve", &"ActSecondary", func() -> void: _refill(feyre)))
	her.add_child(DevBook.button("Fill her quiver", &"ActSecondary", func() -> void: _give(ARROWS, 99)))
	her.add_child(DevBook.button("Whistle for the mare", &"ActSecondary", _whistle))

	list.add_child(DevBook.label("Give an item", &"SatchelHeading"))
	search = LineEdit.new()
	search.placeholder_text = "Search items and ingredients"
	search.text_changed.connect(func(_t: String) -> void: _fill_items())
	list.add_child(search)
	items = DevBook.grid(list)
	_fill_items()

	list.add_child(DevBook.label("Wear", &"SatchelHeading"))
	var wear := DevBook.grid(list)
	for piece in WardrobeCatalog.all_pieces():
		var id := piece.id
		wear.add_child(DevBook.button(piece.display_name if piece.display_name != "" else DevBook.pretty(id), &"ActSecondary",
			func() -> void: _wear(id)))
	return list.get_parent().get_parent()


func _fill_items() -> void:
	for child in items.get_children():
		child.queue_free()
	var want := search.text.strip_edges().to_lower()
	for row in item_rows():
		if want != "" and not String(row.name).to_lower().contains(want) and not String(row.id).contains(want):
			continue
		var id: StringName = row.id
		items.add_child(DevBook.button(row.name, &"ActQuiet", func() -> void: _give(id, 1)))


func _refill(feyre: Node) -> void:
	var vitals: Node = feyre.get(&"vitals")
	if vitals:
		vitals.call(&"rest", true)
		vitals.set(&"dread", 0.0)
		vitals.set(&"dread_target", 0.0)
	if "stamina" in feyre and "max_stamina" in feyre:
		feyre.set(&"stamina", feyre.get(&"max_stamina"))
	book.status.text = "Feyre refilled."


func _give(id: StringName, count: int) -> void:
	Gameplay.inventory.add(id, count)
	book.status.text = "%s: %d in her bag." % [id, Gameplay.inventory.count(id)]


func _wear(id: StringName) -> void:
	Gameplay.wardrobe.grant(id, true)
	var ok := Gameplay.wardrobe.equip(id)
	book.status.text = ("Wearing %s." if ok else "Couldn't put on %s.") % id


func _whistle() -> void:
	var mount := _mount()
	if mount == null:
		book.status.text = "No mare in this game."
		return
	var ok := mount.whistle()
	book.status.text = "The mare comes." if ok else "The mare can't come (%s)." % mount.last_block


func _mount() -> MountDirector:
	var scene := book.get_tree().current_scene
	if scene == null:
		return null
	for child in scene.get_children():
		if child is MountDirector:
			return child
	return null
