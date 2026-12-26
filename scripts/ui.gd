class_name Panel3D
extends Node3D
# A flat screen in the world made of ordinary buttons, worked with a laser or a fingertip.
var vp: SubViewport
var root: Control
var quad: MeshInstance3D
var size_px := Vector2i(1280, 800)
var size_m := Vector2(1.28, 0.80)
var last := Vector2(-1, -1)
var down := false
var poke := {}
static var font: Font
static var font_b: Font
const BG := Color(0.030, 0.045, 0.075)
const CARD := Color(0.065, 0.090, 0.140)
const LINE := Color(0.16, 0.22, 0.32)
const BLUE := Color(0.20, 0.52, 1.0)
const TXT := Color(0.93, 0.96, 1.0)
const DIM := Color(0.60, 0.68, 0.80)
const GOLD := Color(1.0, 0.78, 0.30)
const RED := Color(1.0, 0.33, 0.28)
const GREEN := Color(0.35, 0.88, 0.52)
func setup(px: Vector2i, m: Vector2) -> Panel3D:
	size_px = px
	size_m = m
	vp = SubViewport.new()
	vp.size = px
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vp.gui_embed_subwindows = true
	vp.handle_input_locally = true
	add_child(vp)
	root = Control.new()
	root.size = Vector2(px)
	vp.add_child(root)
	root.theme = theme()
	quad = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = m
	quad.mesh = q
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_texture = vp.get_texture()
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	quad.material_override = mt
	add_child(quad)
	return self
static func box(c: Color, r := 12, b := 0, bc := LINE, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_border_width_all(b)
	s.border_color = bc
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s
static func theme() -> Theme:
	if font == null:
		font = load("res://font/ui.ttf")
		font_b = load("res://font/ui_bold.ttf")
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 26
	t.set_stylebox("normal", "Button", box(CARD, 12, 2))
	t.set_stylebox("hover", "Button", box(Color(0.10, 0.17, 0.30), 12, 3, BLUE))
	t.set_stylebox("pressed", "Button", box(Color(0.12, 0.34, 0.72), 12, 3, BLUE))
	t.set_stylebox("disabled", "Button", box(Color(0.045, 0.06, 0.09), 12, 2, Color(0.10, 0.13, 0.19)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TXT)
	t.set_color("font_hover_color", "Button", TXT)
	t.set_color("font_pressed_color", "Button", TXT)
	t.set_color("font_disabled_color", "Button", Color(0.38, 0.45, 0.55))
	t.set_color("font_color", "Label", TXT)
	t.set_font("font", "Button", font_b)
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	var g := box(Color(0.30, 0.42, 0.62), 10, 0, LINE, 11)
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(k, "VScrollBar", g)
	t.set_stylebox("scroll", "VScrollBar", box(Color(0.05, 0.07, 0.11), 10, 0, LINE, 11))
	return t
static func label(tx: String, sz := 26, c := TXT, bold := false) -> Label:
	var l := Label.new()
	l.text = tx
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	if bold:
		l.add_theme_font_override("font", font_b)
	return l
static func button(tx: String, f: Callable, sz := 28, w := 0, h := 72) -> Button:
	var b := Button.new()
	b.text = tx
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", sz)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): G.ui("ui_ok", 0.6); f.call())
	b.mouse_entered.connect(func(): G.ui("ui_move", 0.35))
	return b
# laser hit: pixel position, distance; empty when it misses
func aim(o: Vector3, d: Vector3) -> Array:
	var t := global_transform
	var n := t.basis.z.normalized()
	var k := d.dot(n)
	if k > -0.05:
		return []
	var s := (t.origin - o).dot(n) / k
	if s < 0 or s > 6.0:
		return []
	var l := t.affine_inverse() * (o + d * s)
	var u := Vector2(l.x / size_m.x + 0.5, 0.5 - l.y / size_m.y)
	if u.x < 0 or u.y < 0 or u.x > 1 or u.y > 1:
		return []
	return [u * Vector2(size_px), s]
func move(p: Vector2, press: bool) -> void:
	if p.distance_to(last) > 1.5:
		var e := InputEventMouseMotion.new()
		e.position = p
		e.global_position = p
		e.relative = p - last
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		vp.push_input(e, true)
		last = p
	if press != down:
		down = press
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = press
		e.position = p
		e.global_position = p
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if press else 0
		vp.push_input(e, true)
func scroll(p: Vector2, up: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
	e.pressed = true
	e.factor = 0.6
	e.position = p
	e.global_position = p
	vp.push_input(e, true)
func off() -> void:
	if down:
		move(last, false)
	if last.x >= 0:
		move(Vector2(-50, -50), false)
