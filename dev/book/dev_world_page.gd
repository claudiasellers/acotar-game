## The dev book's World page: the hour and the day. Time only ever moves
## forward, through Clock.advance, so everything that watches the clock sees
## the hours pass as in play.
class_name DevWorldPage
extends RefCounted

const HOURS := [["Dawn", 0.27], ["Morning", 0.35], ["Noon", 0.5], ["Dusk", 0.78], ["Night", 0.92]]

var book: DevBook
var now: Label
var stop: Button


static func make(owner_book: DevBook) -> Control:
	var p := DevWorldPage.new()
	p.book = owner_book
	return p._build()


## Seconds of Clock time from `from` forward to `to` (both 0..1 of a day).
static func seconds_until(from: float, to: float) -> float:
	return fposmod(to - from, 1.0) * Clock.DAY_LENGTH_SECONDS


func _build() -> Control:
	var list := DevBook.page("World")
	now = DevBook.label("", &"SatchelHeading")
	list.add_child(now)
	list.add_child(DevBook.label("Go forward to", &"SatchelSmall"))
	var hours := DevBook.grid(list, 5)
	for h in HOURS:
		var at: float = h[1]
		hours.add_child(DevBook.button(h[0], &"ActSecondary", func() -> void: _go(at)))
	var days := DevBook.grid(list, 2)
	days.add_child(DevBook.button("Next morning", &"ActSecondary", func() -> void: _go(0.27, true)))
	stop = DevBook.button("", &"ActQuiet", _toggle_clock)
	days.add_child(stop)
	_show()
	return list.get_parent().get_parent()


func _go(at: float, next_day: bool = false) -> void:
	var s := seconds_until(Clock.time_of_day, at)
	if next_day and s < Clock.DAY_LENGTH_SECONDS * 0.5:
		s += Clock.DAY_LENGTH_SECONDS
	Clock.advance(s)
	_show()


func _toggle_clock() -> void:
	Clock.paused = not Clock.paused
	_show()


func _show() -> void:
	var h := Clock.hour()
	now.text = "Day %d, %02d:%02d" % [Clock.day, int(h), int(fmod(h, 1.0) * 60.0)]
	stop.text = "Let time run" if Clock.paused else "Stop the clock"
	book.status.text = ""
