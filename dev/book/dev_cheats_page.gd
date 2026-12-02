## The dev book's Cheats page: can't be hurt, fly, her speed, game speed and
## the perf overlay. Each switch lives in DevCheats and nothing in the game
## reads it.
class_name DevCheatsPage
extends RefCounted

var book: DevBook
var unhurt: Button
var fly: Button
var overlay: Button
var speeds: Array[Button] = []
var game_speeds: Array[Button] = []


static func make(owner_book: DevBook) -> Control:
	var p := DevCheatsPage.new()
	p.book = owner_book
	return p._build()


func _build() -> Control:
	var list := DevBook.page("Cheats")
	if book.dev == null:
		list.add_child(DevBook.label("Cheats need dev mode.", &"SatchelBody", true))
		return list.get_parent().get_parent()
	var has_her := DevPlaces.feyre_in(book.get_tree()) != null
	list.add_child(DevBook.label("Her", &"SatchelHeading"))
	var her := DevBook.grid(list, 2)
	unhurt = DevBook.button("", &"ActSecondary", func() -> void: _cheats().set_unhurt(not _cheats().unhurt); _show())
	her.add_child(unhurt)
	fly = DevBook.button("", &"ActSecondary", func() -> void: _cheats().set_flying(not _cheats().flying); _show())
	fly.disabled = not has_her
	her.add_child(fly)
	list.add_child(DevBook.label("Fly: move keys, jump to rise, crouch to sink, sprint for x4. She passes through walls.", &"SatchelSmall", true))

	list.add_child(DevBook.label("Her speed", &"SatchelHeading"))
	var sp := DevBook.grid(list, DevCheats.SPEEDS.size())
	for s in DevCheats.SPEEDS:
		var scale: float = s
		var b := DevBook.button("x%s" % _num(scale), &"ActQuiet", func() -> void: _cheats().set_her_speed(scale); _show())
		speeds.append(b)
		sp.add_child(b)

	list.add_child(DevBook.label("Slow motion", &"SatchelHeading"))
	var gs := DevBook.grid(list, DevCheats.GAME_SPEEDS.size())
	for s in DevCheats.GAME_SPEEDS:
		var scale: float = s
		var b := DevBook.button("x%s" % _num(scale), &"ActQuiet", func() -> void: DevCheats.set_game_speed(scale); _show())
		game_speeds.append(b)
		gs.add_child(b)

	list.add_child(DevBook.label("Performance", &"SatchelHeading"))
	overlay = DevBook.button("", &"ActSecondary", func() -> void: _cheats().set_overlay(not _cheats().has_overlay()); _show())
	DevBook.grid(list, 2).add_child(overlay)
	_show()
	return list.get_parent().get_parent()


func _cheats() -> DevCheats:
	return book.dev.cheats()


func _show() -> void:
	var on := book.dev.has_cheats()
	var c := book.dev.cheats() if on else null
	unhurt.text = "She can be hurt again" if on and c.unhurt else "She can't be hurt"
	fly.text = "Walk again" if on and c.flying else "Fly"
	overlay.text = "Hide frame stats" if on and c.has_overlay() else "Show frame stats"
	var her := c.her_speed if on else 1.0
	for i in speeds.size():
		speeds[i].theme_type_variation = &"ActPrimary" if is_equal_approx(DevCheats.SPEEDS[i], her) else &"ActQuiet"
	for i in game_speeds.size():
		game_speeds[i].theme_type_variation = &"ActPrimary" if is_equal_approx(DevCheats.GAME_SPEEDS[i], Engine.time_scale) else &"ActQuiet"
	book.status.text = ""


static func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else str(v)
