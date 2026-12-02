## The dev book's Creatures page: spawn any creature in front of Feyre, clear
## the ones near her, freeze them all where they stand.
class_name DevCreaturesPage
extends RefCounted

var book: DevBook
var count: Label
var freeze: Button


static func make(owner_book: DevBook) -> Control:
	var p := DevCreaturesPage.new()
	p.book = owner_book
	return p._build()


func _build() -> Control:
	var list := DevBook.page("Creatures")
	if DevPlaces.feyre_in(book.get_tree()) == null or book.dev == null:
		list.add_child(DevBook.label("Start a game, or jump to a scene, to bring creatures in.", &"SatchelBody", true))
		return list.get_parent().get_parent()
	count = DevBook.label("", &"SatchelSmall")
	list.add_child(count)
	var row := DevBook.grid(list, 2)
	row.add_child(DevBook.button("Clear creatures near her", &"ActDanger", _clear))
	freeze = DevBook.button("", &"ActSecondary", _toggle_freeze)
	row.add_child(freeze)
	var heading := ""
	var cells: GridContainer
	for s in DevCreatures.scenes():
		if s.heading != heading:
			heading = s.heading
			list.add_child(DevBook.label(heading, &"SatchelHeading"))
			cells = DevBook.grid(list, 4)
		var path: String = s.path
		var shown: String = s.name
		cells.add_child(DevBook.button(shown, &"ActQuiet", func() -> void: _spawn(path, shown)))
	_show()
	return list.get_parent().get_parent()


func _spawn(path: String, shown: String) -> void:
	var node := DevCreatures.spawn(book.get_tree(), path)
	_show()
	book.status.text = ("%s is in front of her. Close the book to see it." % shown) if node else "Couldn't spawn %s." % shown


func _clear() -> void:
	var n := DevCreatures.clear_near(book.get_tree())
	_show(n)
	book.status.text = "Cleared %d creature%s." % [n, "" if n == 1 else "s"]


func _toggle_freeze() -> void:
	var cheats := book.dev.cheats()
	cheats.set_frozen(not cheats.frozen)
	_show()


func _show(cleared: int = 0) -> void:
	var n := DevCreatures.near(book.get_tree()).size() - cleared
	count.text = "%d creature%s within %d m" % [n, "" if n == 1 else "s", int(DevCreatures.CLEAR_RADIUS)]
	var frozen := book.dev.has_cheats() and book.dev.cheats().frozen
	freeze.text = "Let them move again" if frozen else "Freeze every creature"
	book.status.text = ""
