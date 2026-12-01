# gate: when:ui/*,systems/fast_travel/whorl_travel_card.gd
## One set of button ranks (owner, 2026-12-01: "a color scheme hierarchy for
## like primary secondary etc etc button colors"): every pressable pill is
## built by BookKit.act or BookKit.chip in a rank of JournalTheme.RANKS, the
## main one is a gold fill, and no screen styles a button of its own.
extends GutTest

const UI_DIRS := ["res://ui", "res://systems", "res://story", "res://world", "res://core"]
## The one file that may name a rank as a button's variation.
const BUILDER := "res://ui/menu/book_kit.gd"
## Styles this change removed. None may come back beside the ranks.
const GONE := ["SatchelTab", "\"MenuTab\"", "TinAct", "TIN_ACT", "LoosePage.button(", "OpenTin.button("]


func _themes() -> Array[Theme]:
	return [JournalTheme.build(JournalTheme.Act.HUMAN), JournalTheme.build(JournalTheme.Act.SPRING)]


func _scripts(dir: String, into: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			into.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_scripts(dir.path_join(d), into)


func test_the_builder_gives_each_rank_and_the_pad_can_reach_it() -> void:
	for rank: StringName in [JournalTheme.ACT_PRIMARY, JournalTheme.ACT_SECONDARY, JournalTheme.ACT_QUIET, JournalTheme.ACT_DANGER, JournalTheme.ACT_SURE]:
		var b := BookKit.act("Brew", rank)
		assert_eq(b.theme_type_variation, rank)
		assert_eq(b.focus_mode, Control.FOCUS_ALL)
		assert_false(b.toggle_mode, "an action is not a setting")
		b.free()
	var plain := BookKit.act("Take it off")
	assert_eq(plain.theme_type_variation, JournalTheme.ACT_SECONDARY, "unranked, a button is an ordinary one")
	plain.free()
	var chip := BookKit.chip("WASD")
	assert_eq(chip.theme_type_variation, JournalTheme.CHOICE)
	assert_true(chip.toggle_mode, "a setting stays pressed while it is the chosen one")
	chip.free()


func test_the_main_button_is_a_gold_fill_that_reads_in_both_acts() -> void:
	for theme in _themes():
		var main := theme.get_stylebox(&"normal", JournalTheme.ACT_PRIMARY) as StyleBoxFlat
		var words := theme.get_color(&"font_color", JournalTheme.ACT_PRIMARY)
		assert_eq(main.bg_color.a, 1.0, "a fill, not a ring")
		assert_gt(JournalTheme.contrast(words, main.bg_color), 7.0, "its words on the gold")
		var other := theme.get_stylebox(&"normal", JournalTheme.ACT_SECONDARY) as StyleBoxFlat
		assert_ne(main.bg_color, other.bg_color, "and no ordinary button is gold")
		for rank: StringName in [JournalTheme.ACT_SECONDARY, JournalTheme.ACT_QUIET, JournalTheme.ACT_DANGER, JournalTheme.CHOICE]:
			assert_ne((theme.get_stylebox(&"normal", rank) as StyleBoxFlat).bg_color, main.bg_color, "%s is not gold" % rank)


func test_danger_is_red_and_its_sure_press_is_filled() -> void:
	for theme in _themes():
		var ask := theme.get_stylebox(&"normal", JournalTheme.ACT_DANGER) as StyleBoxFlat
		var sure := theme.get_stylebox(&"normal", JournalTheme.ACT_SURE) as StyleBoxFlat
		assert_eq(ask.border_color, sure.bg_color, "the rim of the first press is the fill of the second")
		assert_gt(JournalTheme.contrast(theme.get_color(&"font_color", JournalTheme.ACT_DANGER), ask.bg_color), 4.5)
		assert_gt(JournalTheme.contrast(theme.get_color(&"font_color", JournalTheme.ACT_SURE), sure.bg_color), 4.5)


func test_a_button_that_cant_be_pressed_looks_the_same_in_every_rank_and_still_reads() -> void:
	for theme in _themes():
		var first := theme.get_stylebox(&"disabled", JournalTheme.ACT_PRIMARY) as StyleBoxFlat
		for rank: StringName in JournalTheme.RANKS:
			var wont := theme.get_stylebox(&"disabled", rank) as StyleBoxFlat
			assert_eq(wont.bg_color, first.bg_color, "%s: one can't-press look" % rank)
			assert_eq(wont.bg_color.a, 1.0, "its pill is whole, so its words read on the ink tray")
			assert_eq(wont.border_width_top, 0, "no rim, so it is never taken for one that works")
			var faint := theme.get_color(&"font_disabled_color", rank)
			var ink := Color(wont.bg_color.lerp(Color(faint, 1.0), faint.a), 1.0)
			assert_gt(JournalTheme.contrast(ink, wont.bg_color), 3.0, "faint words still read (UX review G32)")
			assert_not_null(theme.get_stylebox(&"focus", rank), "%s shows the pad's focus" % rank)


func test_no_screen_styles_a_button_of_its_own() -> void:
	var files := PackedStringArray()
	for dir: String in UI_DIRS:
		_scripts(dir, files)
	var names_rank := RegEx.create_from_string("theme_type_variation\\s*=\\s*(JournalTheme\\.(ACT_\\w+|CHOICE)|&\"(Act\\w+|Choice)\")")
	var by_hand: Array[String] = []
	var old: Array[String] = []
	for path in files:
		if path == "res://ui/theme/journal_theme.gd":
			continue
		var src := FileAccess.get_file_as_string(path)
		if path != BUILDER and names_rank.search(src) != null:
			by_hand.append(path)
		for word: String in GONE:
			if src.contains(word):
				old.append("%s: %s" % [path, word])
	assert_eq(by_hand, [] as Array[String], "a rank is set by hand. Fix: build the button with BookKit.act(text, rank) or BookKit.chip(text)")
	assert_eq(old, [] as Array[String], "a button style the ranks replaced is back. Fix: use BookKit.act or BookKit.chip")
