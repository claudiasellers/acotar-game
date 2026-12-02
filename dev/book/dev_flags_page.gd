## The dev book's Flags page: every story flag as it stands, searchable, each
## one settable or clearable on its own. A change here is a dev edit (it can
## put the story where no player could stand); story jumps never use it.
## Writes go through WorldState the way play writes them, so PhaseManager
## reacts as it would (its ladder only climbs: clearing a deed never lowers it).
class_name DevFlagsPage
extends RefCounted

var book: DevBook
var rows: VBoxContainer
var search: LineEdit
var phase: Label
var new_flag: LineEdit


static func make(owner_book: DevBook) -> Control:
	var p := DevFlagsPage.new()
	p.book = owner_book
	return p._build()


func _build() -> Control:
	var list := DevBook.page("Flags")
	list.add_child(DevBook.label("Every story flag as it stands now. A change here is a dev edit: it can put the story "
		+ "where no player could be. Clearing a deed never takes the phase back.", &"SatchelSmall", true))
	phase = DevBook.label("", &"SatchelHeading")
	list.add_child(phase)
	var add := HBoxContainer.new()
	add.add_theme_constant_override(&"separation", 10)
	new_flag = LineEdit.new()
	new_flag.placeholder_text = "A flag, e.g. wolf_killed or fact.gallery_seen"
	new_flag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add.add_child(new_flag)
	add.add_child(DevBook.button("Raise as a deed", &"ActSecondary", func() -> void: _write(new_flag.text, true)))
	add.add_child(DevBook.button("Set as a fact", &"ActQuiet", func() -> void: _write(new_flag.text, false)))
	list.add_child(add)
	search = LineEdit.new()
	search.placeholder_text = "Search flags"
	search.text_changed.connect(func(_t: String) -> void: _fill())
	list.add_child(search)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 6)
	list.add_child(rows)
	_fill()
	return list.get_parent().get_parent()


func _fill() -> void:
	phase.text = "Phase: %s" % (String(PhaseManager.current_phase) if PhaseManager.current_phase != &"" else "none (no story started)")
	for child in rows.get_children():
		child.queue_free()
	var flags := WorldState.all_flags()
	var keys: Array = flags.keys()
	keys.sort()
	var want := search.text.strip_edges().to_lower()
	var shown := 0
	for key: String in keys:
		if want != "" and not key.to_lower().contains(want):
			continue
		shown += 1
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 10)
		var on := WorldState.truthy(flags[key])
		var name := DevBook.label("%s = %s" % [key, flags[key]], &"SatchelBody" if on else &"SatchelSmall")
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name)
		var flag := key
		if on:
			line.add_child(DevBook.button("Clear", &"ActDanger", func() -> void: _clear(flag)))
		else:
			line.add_child(DevBook.button("Set", &"ActSecondary", func() -> void: _write(flag, not flag.begins_with("fact.") and not flag.begins_with("dlg."))))
		rows.add_child(line)
	if shown == 0:
		rows.add_child(DevBook.label("No flags." if want == "" else "No flag matches.", &"SatchelSmall"))


func _write(flag: String, as_deed: bool) -> void:
	var key := flag.strip_edges()
	if key.is_empty():
		return
	if as_deed:
		WorldState.raise_deed(key)
	else:
		WorldState.set_flag(key, true)
	book.status.text = "Set %s (dev edit)." % key
	new_flag.text = ""
	_fill()


func _clear(flag: String) -> void:
	WorldState.set_flag(flag, false)
	book.status.text = "Cleared %s (dev edit)." % flag
	_fill()
