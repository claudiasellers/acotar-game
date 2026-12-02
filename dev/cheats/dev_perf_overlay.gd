## Dev perf overlay: frame time, draw calls, VRAM and regions in the corner,
## against the budgets in the engineering rules (R9: 60 fps, 1,500 draw calls,
## 3 GB VRAM per loaded region). Exists only while switched on.
class_name DevPerfOverlay
extends CanvasLayer

const DRAW_BUDGET := 1500
const VRAM_BUDGET := 3 * 1024 * 1024 * 1024
const FRAME_BUDGET_MS := 1000.0 / 60.0
const REFRESH := 0.25
const OK_COLOR := Color(0.55, 0.95, 0.6)
const OVER_COLOR := Color(1.0, 0.45, 0.45)

var text: RichTextLabel
var _left: float = 0.0
var _worst_ms: float = 0.0
var _last_usec: int = 0


func _ready() -> void:
	name = "DevPerfOverlay"
	# Above every game layer, loading screen included, so stats show through it.
	layer = UiLayers.LOADING + 1
	process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(12, 12)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.04, 0.08, 0.72)
	bg.set_corner_radius_all(8)
	bg.set_content_margin_all(10)
	panel.add_theme_stylebox_override(&"panel", bg)
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.autowrap_mode = TextServer.AUTOWRAP_OFF
	text.custom_minimum_size = Vector2(300, 0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_font_size_override(&"normal_font_size", 15)
	panel.add_child(text)
	add_child(panel)
	_last_usec = Time.get_ticks_usec()
	refresh()


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	_worst_ms = maxf(_worst_ms, (now - _last_usec) / 1000.0)
	_last_usec = now
	_left -= delta
	if _left <= 0.0:
		refresh()


func refresh() -> void:
	_left = REFRESH
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var vram := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	var fps := Engine.get_frames_per_second()
	var regions := WorldStreamer.loaded_ids()
	var budget := DRAW_BUDGET * maxi(regions.size(), 1)
	var lines := PackedStringArray([
		_row("FPS", "%d" % fps, fps >= 58.0),
		_row("Worst frame", "%.1f ms" % _worst_ms, _worst_ms <= FRAME_BUDGET_MS * 1.5),
		_row("Draw calls", "%d / %d" % [draws, budget], draws <= budget),
		_row("VRAM", "%.2f GB" % (vram / 1073741824.0), vram <= VRAM_BUDGET),
		"Objects  %d" % RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		"Regions  %s" % (", ".join(regions) if regions.size() > 0 else "none"),
	])
	if Engine.time_scale != 1.0:
		lines.append(_row("Game speed", "x%s" % Engine.time_scale, false))
	text.text = "\n".join(lines)
	_worst_ms = 0.0


static func _row(label: String, value: String, ok: bool) -> String:
	return "%s  [color=#%s]%s[/color]" % [label, (OK_COLOR if ok else OVER_COLOR).to_html(false), value]
