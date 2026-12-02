## The dev book (F1): Story, Places and Checkpoints pages, over whatever is running.
## A screen on ScreenStack (pauses, shows the mouse, Esc closes it), worn in
## the journal theme's own variations and button ranks (docs/contracts/ui-theme.md,
## menu_shell.md); it adds no look of its own.
class_name DevBook
extends CanvasLayer

const SIZE := Vector2(1180, 860)

var dev: DevMode
var pages: Array[Control] = []
var tab_buttons: Array[Button] = []
var status: Label
var _name_edit: LineEdit
var _checkpoint_list: VBoxContainer
var _sure_delete: String = ""


func _init(owner_mode: DevMode = null) -> void:
	dev = owner_mode
	name = "DevBook"


func _ready() -> void:
	_build()
	ScreenStack.push(self, ScreenStack.Flag.PAUSES | ScreenStack.Flag.MOUSE)


func show_page(i: int) -> void:
	for j in pages.size():
		pages[j].visible = j == i
		tab_buttons[j].set_pressed_no_signal(j == i)


func screen_cancel() -> void:
	close()


func close() -> void:
	ScreenStack.pop(self)
	if dev and dev.book == self:
		dev.book = null
	queue_free()


# --- building -----------------------------------------------------------------

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(JournalTheme.color(&"ink"), 0.55)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var paper := PanelContainer.new()
	paper.theme_type_variation = &"LoosePage"
	paper.custom_minimum_size = SIZE
	center.add_child(paper)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 14)
	paper.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	head.add_child(label("Dev book", &"MenuTitle"))
	var now := label(dev.describe_current() if dev else "", &"SatchelSmall")
	now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	now.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(now)
	var restart := button("Restart this scene", &"ActPrimary", func() -> void: dev.restart())
	restart.disabled = dev == null or dev.current == ""
	restart.tooltip_text = "Opens what this run was started as again, from a fresh program."
	head.add_child(restart)
	head.add_child(button("Close  (F1)", &"ActQuiet", close))

	status = label("", &"SatchelSmall")   # pages write to it while they build
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override(&"separation", 6)
	col.add_child(strip)
	var holder := MarginContainer.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(holder)
	var group := ButtonGroup.new()
	for tab_page: Control in [_story_page(), _places_page(), _checkpoints_page(),
			DevFlagsPage.make(self), DevFeyrePage.make(self), DevWorldPage.make(self),
			DevCheatsPage.make(self), DevCreaturesPage.make(self)]:
		var i := pages.size()
		pages.append(tab_page)
		holder.add_child(tab_page)
		var tab := button(tab_page.name, &"BookTab", func() -> void: show_page(i))
		tab.toggle_mode = true
		tab.button_group = group
		tab_buttons.append(tab)
		strip.add_child(tab)
	show_page(0)

	col.add_child(status)


func _story_page() -> Control:
	var list := page("Story")
	list.add_child(label("Opens the real game at the scene, with every deed before it done the way play does it. "
		+ "Each jump starts a fresh program, so nothing from the last scene carries over.", &"SatchelSmall", true))
	var chapter := ""
	for row in StoryJumper.table().jumps:
		if row.chapter != chapter:
			chapter = row.chapter
			list.add_child(label(chapter, &"SatchelHeading"))
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 12)
		var title := label(row.title, &"SatchelBody")
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(title)
		line.add_child(label(String(row.phase), &"SatchelSmall"))
		var id := row.id
		line.add_child(button("Just before", &"ActSecondary", func() -> void: _jump(id, false)))
		line.add_child(button("Just after", &"ActQuiet", func() -> void: _jump(id, true)))
		list.add_child(line)
	return list.get_parent().get_parent()


func _places_page() -> Control:
	var list := page("Places")
	if DevPlaces.feyre_in(get_tree()) == null:
		list.add_child(label("Start a game, or jump to a scene, to travel. Travelling never changes the story.", &"SatchelBody", true))
		return list.get_parent().get_parent()
	list.add_child(label("Moves Feyre there and leaves the story exactly as it is.", &"SatchelSmall", true))
	list.add_child(label("Story spots", &"SatchelHeading"))
	var cells := grid(list)
	for spot in DevPlaces.spots():
		var region: StringName = spot.region
		var anchor: StringName = spot.anchor
		cells.add_child(button(pretty(anchor), &"ActSecondary", func() -> void: _travel(func(p: DevPlaces) -> bool: return p.go_to_anchor(region, anchor))))
	list.add_child(label("Regions", &"SatchelHeading"))
	cells = grid(list)
	for r in DevPlaces.regions():
		var def := r
		cells.add_child(button(pretty(r.id), &"ActSecondary", func() -> void: _travel(func(p: DevPlaces) -> bool: return p.go_to_region(def))))
	list.add_child(label("Whorl stones", &"SatchelHeading"))
	cells = grid(list)
	for s in DevPlaces.stones():
		var def := s
		cells.add_child(button(pretty(s.id), &"ActSecondary", func() -> void: _travel(func(p: DevPlaces) -> bool: return p.go_to_stone(def))))
	return list.get_parent().get_parent()


func _checkpoints_page() -> Control:
	var list := page("Checkpoints")
	var in_game := DevPlaces.feyre_in(get_tree()) != null
	list.add_child(label("Saves the whole game as it stands, in a folder of its own: never in your three save slots. "
		+ "Best taken in free play, not mid-scene.", &"SatchelSmall", true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Name it, e.g. before the naga, full quiver"
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.editable = in_game
	row.add_child(_name_edit)
	var save := button("Save checkpoint", &"ActPrimary", _save_checkpoint)
	save.disabled = not in_game
	row.add_child(save)
	list.add_child(row)
	_checkpoint_list = VBoxContainer.new()
	_checkpoint_list.add_theme_constant_override(&"separation", 8)
	list.add_child(_checkpoint_list)
	_fill_checkpoints()
	return list.get_parent().get_parent()


func _fill_checkpoints() -> void:
	for child in _checkpoint_list.get_children():
		child.queue_free()
	var all := DevCheckpoints.list()
	if all.is_empty():
		_checkpoint_list.add_child(label("No checkpoints yet.", &"SatchelSmall"))
	for c in all:
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 12)
		var name_label := label(c.name, &"SatchelBody")
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_label)
		line.add_child(label("%s · %s" % [c.phase, Time.get_datetime_string_from_unix_time(c.saved_at, true)], &"SatchelSmall"))
		var checkpoint: String = c.name
		line.add_child(button("Load", &"ActSecondary", func() -> void: dev.load_checkpoint(checkpoint)))
		var sure := _sure_delete == checkpoint
		line.add_child(button("Delete it" if sure else "Delete", &"ActDangerSure" if sure else &"ActDanger",
			func() -> void: _delete(checkpoint)))
		_checkpoint_list.add_child(line)


# --- doing ----------------------------------------------------------------------

func _jump(id: StringName, after: bool) -> void:
	status.text = "Opening %s…" % id
	dev.jump_to(id, after)


func _travel(go: Callable) -> void:
	var places := dev.get_node_or_null(^"DevPlaces") as DevPlaces
	if places == null:
		places = DevPlaces.new()
		places.name = "DevPlaces"
		dev.add_child(places)
	close()
	go.call(places)


func _save_checkpoint() -> void:
	var name := DevCheckpoints.clean(_name_edit.text)
	if name.is_empty():
		status.text = "Give the checkpoint a name first."
		return
	var err := DevCheckpoints.save(name, dev.current)
	status.text = "Saved \"%s\"." % name if err == OK else "Couldn't save: %s" % error_string(err)
	_name_edit.text = ""
	_fill_checkpoints()


func _delete(checkpoint: String) -> void:
	if _sure_delete != checkpoint:
		_sure_delete = checkpoint
	else:
		DevCheckpoints.remove(checkpoint)
		_sure_delete = ""
		status.text = "Deleted \"%s\"." % checkpoint
	_fill_checkpoints()


# --- parts ------------------------------------------------------------------------

## A scrolling page for a tab; returns the list to fill.
static func page(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override(&"margin_right", 18)
	scroll.add_child(margin)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 8)
	margin.add_child(list)
	return list


static func grid(list: VBoxContainer, columns: int = 3) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override(&"h_separation", 10)
	g.add_theme_constant_override(&"v_separation", 8)
	list.add_child(g)
	return g


static func label(text: String, variation: StringName, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, variation: StringName, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.pressed.connect(pressed)
	return b


static func pretty(id: StringName) -> String:
	return String(id).replace("_", " ").capitalize()
