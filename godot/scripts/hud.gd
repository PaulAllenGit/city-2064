## The screen over the city: the milestone and its progress (top left), credits, people, jobs and happiness (top
## middle), the time of day (top right), the build bar (bottom middle), the arrows (bottom left), a card about whatever
## was tapped, and short messages. Built in code, in Sky Lanes' font and colours.
class_name Hud
extends CanvasLayer

signal tool_chosen(tool: String)
signal music_toggled(on: bool)
signal clock_tapped

const CYAN := Color("2de2ff")
const PINK := Color("ff4fb8")
const AMBER := Color("ffb347")
const PANEL := Color(0.06, 0.03, 0.13, 0.82)
const TOOLS := [
	["look", "Look", 0, Color("c8c0ff")],
	["road", "Road", 10, Color("2de2ff")],
	["home", "Home", 60, Color("ff4fb8")],
	["work", "Work", 100, Color("4fd8ff")],
	["park", "Park", 150, Color("5fe08a")],
	["remove", "Remove", 0, Color("ff6070")],
]

var font_b: Font
var font_m: Font
var root: Control
var ms_name: Label
var ms_bar: ProgressBar
var ms_next: Label
var credits: Label
var rate: Label
var people_l: Label
var jobs_l: Label
var happy_l: Label
var clock_l: Label
var tool_btns := {}
var tool := "look"
var bar: Control
var arrows: Control
var top: Control
var card: PanelContainer
var card_text: Label
var toast: Label
var music_btn: Button
var rig: CameraRig
var _card_until := 0.0
var _toast_tw: Tween


func _init(camera_rig: CameraRig) -> void:
	rig = camera_rig


func _ready() -> void:
	font_b = load("res://fonts/chakra-petch-latin-700-normal.woff2")
	font_m = load("res://fonts/chakra-petch-latin-500-normal.woff2")
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font = font_m
	th.default_font_size = 22
	root.theme = th
	add_child(root)
	_top()
	_bar()
	_arrows()
	_card()
	toast = _label("", 30, Color.WHITE, font_b)
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.position = Vector2(-400, 120)
	toast.size = Vector2(800, 50)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_constant_override("outline_size", 10)
	toast.add_theme_color_override("font_outline_color", Color(0.05, 0, 0.1, 0.9))
	toast.modulate.a = 0
	root.add_child(toast)
	choose("look")


## Pins a control to its parent by anchors (fractions of the parent) and offsets (pixels from those anchors).
static func pin(c: Control, a: Rect2, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = a.position.x
	c.anchor_top = a.position.y
	c.anchor_right = a.end.x
	c.anchor_bottom = a.end.y
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b


func _label(text: String, size: int, col: Color, f: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if f:
		l.add_theme_font_override("font", f)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _box(border: Color, radius := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _panel(border: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(border))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


func _top() -> void:
	top = Control.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 90
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	# milestone, top left
	var ms := _panel(PINK)
	ms.position = Vector2(16, 12)
	ms.custom_minimum_size = Vector2(250, 0)
	top.add_child(ms)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	ms.add_child(v)
	ms_name = _label("Outpost", 28, Color.WHITE, font_b)
	v.add_child(ms_name)
	ms_bar = ProgressBar.new()
	ms_bar.show_percentage = false
	ms_bar.custom_minimum_size = Vector2(220, 10)
	ms_bar.max_value = 1.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.12)
	bg.set_corner_radius_all(5)
	var fg := StyleBoxFlat.new()
	fg.bg_color = PINK
	fg.set_corner_radius_all(5)
	ms_bar.add_theme_stylebox_override("background", bg)
	ms_bar.add_theme_stylebox_override("fill", fg)
	ms_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ms_bar)
	ms_next = _label("", 17, Color(1, 1, 1, 0.7))
	v.add_child(ms_next)
	# stats, top middle
	var mid := CenterContainer.new()
	pin(mid, Rect2(0, 0, 1, 0), 280, 12, -280, 90)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(mid)
	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 10)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(stats)
	var c := _chip(stats, "CREDITS", AMBER)
	credits = c[0]
	rate = _label("", 16, AMBER)
	c[1].add_child(rate)
	people_l = _chip(stats, "PEOPLE", PINK)[0]
	jobs_l = _chip(stats, "JOBS", CYAN)[0]
	happy_l = _chip(stats, "HAPPY", Color("5fe08a"))[0]
	# clock and music, top right
	var right := HBoxContainer.new()
	pin(right, Rect2(1, 0, 0, 0), -260, 12, -16, 80)
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 8)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(right)
	var cb := _button("06:00", Color(1, 1, 1, 0.3), 26) # a tap jumps six hours ahead, to see the day turn
	cb.pressed.connect(func(): clock_tapped.emit())
	right.add_child(cb)
	clock_l = Label.new() # stands in for the button's own text, so refresh() can set it
	clock_l.visible = false
	cb.add_child(clock_l)
	clock_l.set_meta("btn", cb)
	music_btn = _button("Music", Color(1, 1, 1, 0.3), 18)
	music_btn.toggle_mode = true
	music_btn.button_pressed = true
	music_btn.toggled.connect(func(on): music_toggled.emit(on))
	right.add_child(music_btn)


## A stat chip: a small heading over a big number. Returns [the number's label, the box it sits in].
func _chip(parent: Control, title: String, col: Color) -> Array:
	var p := _panel(col.darkened(0.2))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(130, 0)
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	p.add_child(v)
	v.add_child(_label(title, 14, col))
	var n := _label("0", 28, Color.WHITE, font_b)
	v.add_child(n)
	return [n, v]


func _button(text: String, col: Color, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font_b)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _box(col))
	b.add_theme_stylebox_override("hover", _box(col))
	var pressed := _box(col)
	pressed.bg_color = col.darkened(0.55)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	return b


func _bar() -> void:
	var holder := CenterContainer.new()
	pin(holder, Rect2(0, 1, 1, 0), 0, -116, 0, -14)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bar)
	for t in TOOLS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(112, 92)
		b.toggle_mode = true
		var normal := _box(t[3].darkened(0.3), 16)
		var on := _box(t[3], 16)
		on.bg_color = t[3].darkened(0.6)
		on.set_border_width_all(4)
		b.add_theme_stylebox_override("normal", normal)
		b.add_theme_stylebox_override("hover", normal)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.add_theme_stylebox_override("disabled", normal)
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var sw := ColorRect.new() # a swatch in the piece's colour
		sw.color = t[3]
		sw.custom_minimum_size = Vector2(36, 8)
		sw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(sw)
		var name_l := _label(t[1], 22, Color.WHITE, font_b)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(name_l)
		var cost := _label(("%d cr" % t[2]) if t[2] > 0 else ("½ back" if t[0] == "remove" else "tap"), 16, Color(1, 1, 1, 0.65))
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(cost)
		b.pressed.connect(choose.bind(t[0]))
		bar.add_child(b)
		tool_btns[t[0]] = {"btn": b, "cost": t[2], "cost_l": cost}


func _arrows() -> void:
	arrows = Control.new()
	arrows.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	arrows.position = Vector2(20, -230)
	arrows.size = Vector2(210, 210)
	arrows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(arrows)
	for a in [[0.0, Vector2(70, 0), Vector2(0, 1)], [PI, Vector2(70, 140), Vector2(0, -1)],
			[-PI / 2, Vector2(0, 70), Vector2(-1, 0)], [PI / 2, Vector2(140, 70), Vector2(1, 0)]]:
		var b := _button("", Color(1, 1, 1, 0.35), 28)
		b.position = a[1]
		b.size = Vector2(70, 70)
		b.custom_minimum_size = Vector2(70, 70)
		var tri := Polygon2D.new() # drawn, as the font has no arrow shapes
		tri.polygon = PackedVector2Array([Vector2(0, -14), Vector2(13, 10), Vector2(-13, 10)])
		tri.color = Color(1, 1, 1, 0.9)
		tri.position = Vector2(35, 35)
		tri.rotation = a[0]
		b.add_child(tri)
		var dir: Vector2 = a[2]
		b.button_down.connect(func(): rig.move += dir)
		b.button_up.connect(func(): rig.move -= dir)
		arrows.add_child(b)


func _card() -> void:
	var holder := VBoxContainer.new()
	pin(holder, Rect2(0, 1, 1, 0), 0, -420, 0, -128)
	holder.alignment = BoxContainer.ALIGNMENT_END
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	card = _panel(CYAN)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.visible = false
	holder.add_child(card)
	card_text = _label("", 21, Color.WHITE)
	card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_text.custom_minimum_size = Vector2(490, 0)
	card.add_child(card_text)


func choose(t: String) -> void:
	tool = t
	for k in tool_btns:
		(tool_btns[k].btn as Button).set_pressed_no_signal(k == t)
	tool_chosen.emit(t)


## Whether a point on screen is over something that takes the touch itself.
func blocks(at: Vector2) -> bool:
	for c in [bar, arrows, card]:
		if (c as Control).is_visible_in_tree():
			for k in (c as Control).get_children():
				if k is Control and (k as Control).get_global_rect().has_point(at):
					return true
			if c == card and card.get_global_rect().has_point(at):
				return true
	for k in top.find_children("*", "Button", true, false):
		if (k as Control).get_global_rect().has_point(at):
			return true
	return false


func show_card(text: String, secs := 5.0) -> void:
	card_text.text = text
	card.visible = true
	_card_until = Time.get_ticks_msec() / 1000.0 + secs


func hide_card() -> void:
	card.visible = false


func say(text: String, col := Color.WHITE) -> void:
	toast.text = text
	toast.add_theme_color_override("font_color", col)
	if _toast_tw:
		_toast_tw.kill()
	toast.modulate.a = 1
	_toast_tw = toast.create_tween()
	_toast_tw.tween_interval(2.2)
	_toast_tw.tween_property(toast, "modulate:a", 0.0, 0.6)


func refresh(town: Town, clock_text: String) -> void:
	credits.text = _num(int(town.money))
	rate.text = "+%s / s" % _num(int(round(town.income))) if town.income >= 1 else ""
	people_l.text = _num(town.people)
	jobs_l.text = "%s / %s" % [_num(town.employed), _num(town.jobs)]
	happy_l.text = "%d%%" % town.happiness()
	ms_name.text = town.milestone_name()
	ms_bar.value = town.milestone_progress()
	if town.milestone + 1 < Town.MILESTONES.size():
		var nx: Array = Town.MILESTONES[town.milestone + 1]
		ms_next.text = "%s at %s people" % [nx[1], _num(nx[0])]
	else:
		ms_next.text = "The biggest city of all!"
	clock_l.text = clock_text
	(clock_l.get_meta("btn") as Button).text = clock_text
	for k in tool_btns:
		var c: int = tool_btns[k].cost
		(tool_btns[k].btn as Button).modulate = Color(1, 1, 1, 1.0 if town.money >= c else 0.45)
	if card.visible and Time.get_ticks_msec() / 1000.0 > _card_until:
		card.visible = false


static func _num(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
