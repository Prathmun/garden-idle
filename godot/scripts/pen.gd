# ═══════════════════════════════════════════════════════════════
# PEN — a small canvas-2D-style drawing helper over Godot's CanvasItem draw
# calls, so the art ports from the JS line by line: save/restore, translate,
# rotate, scale, global alpha, arcs, ellipses, quadratic curves, text, and a
# soft glow standing in for canvas shadowBlur.
#
# Godot's GL renderer has no 2D MSAA, so filled shapes get a thin antialiased
# outline in the same colour to smooth their edges.
# ═══════════════════════════════════════════════════════════════
class_name Pen
extends RefCounted

var ci: CanvasItem
var xf := Transform2D.IDENTITY
var alpha := 1.0
var _stack: Array = []

const AA_REACH := 1.0  # px an antialiased outline spreads past its centre
const AA_GROW := 1.3   # px an antialiased line comes out wider than asked

func _init(canvas_item: CanvasItem) -> void:
	ci = canvas_item

# ── state ──────────────────────────────────────────────────────
func save() -> void:
	_stack.push_back([xf, alpha])

func restore() -> void:
	var s: Array = _stack.pop_back()
	xf = s[0]
	alpha = s[1]

func translate(x: float, y: float) -> void:
	xf = xf * Transform2D(0.0, Vector2(x, y))

func rotate(a: float) -> void:
	xf = xf * Transform2D(a, Vector2.ZERO)

func scale(sx: float, sy: float) -> void:
	xf = xf * Transform2D(0.0, Vector2(sx, sy), 0.0, Vector2.ZERO)

func _apply() -> void:
	ci.draw_set_transform_matrix(xf)

func _c(col: Color) -> Color:
	return Color(col.r, col.g, col.b, col.a * alpha)

# Local width of one screen pixel, for feather outlines
func _px() -> float:
	var s := xf.get_scale()
	var m := maxf(absf(s.x), absf(s.y))
	return 1.0 / m if m > 0.0001 else 1.0

# ── geometry ───────────────────────────────────────────────────
static func ellipse_points(cx: float, cy: float, rx: float, ry: float, rot: float = 0.0,
		a0: float = 0.0, a1: float = TAU, segs: int = -1) -> PackedVector2Array:
	if segs < 0:
		segs = clampi(int(maxf(rx, ry) * 1.6), 16, 64)
	var pts := PackedVector2Array()
	var c := cos(rot)
	var s := sin(rot)
	for i in segs:
		var t := a0 + (a1 - a0) * float(i) / segs
		var ex := cos(t) * rx
		var ey := sin(t) * ry
		pts.push_back(Vector2(cx + ex * c - ey * s, cy + ex * s + ey * c))
	if a1 - a0 < TAU - 0.0001:
		var t := a1
		var ex := cos(t) * rx
		var ey := sin(t) * ry
		pts.push_back(Vector2(cx + ex * c - ey * s, cy + ex * s + ey * c))
	return pts

# Points along a quadratic curve, excluding the start point
static func quad_points(p0: Vector2, c: Vector2, p1: Vector2, segs: int = 14) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(1, segs + 1):
		var t := float(i) / segs
		var u := 1.0 - t
		pts.push_back(p0 * (u * u) + c * (2.0 * u * t) + p1 * (t * t))
	return pts

static func quad(p0: Vector2, c: Vector2, p1: Vector2, segs: int = 14) -> PackedVector2Array:
	var pts := PackedVector2Array([p0])
	pts.append_array(quad_points(p0, c, p1, segs))
	return pts

# ── fills ──────────────────────────────────────────────────────
func fill_poly(pts: PackedVector2Array, col: Color, feather: bool = true) -> void:
	if pts.size() < 3:
		return
	_apply()
	var c := _c(col)
	# Translucent fills skip the soft edge: its overlap would show as a rim
	if not feather or c.a < 0.95:
		ci.draw_colored_polygon(pts, c)
		return
	# Godot's antialiased outline reaches about a pixel past its centre line, so
	# shrink the shape by a pixel and outline that: the soft edge then lands on
	# the true edge, the way a canvas fill does.
	var px := _px()
	var inset := Geometry2D.offset_polygon(pts, -px * AA_REACH)
	if inset.size() != 1:
		ci.draw_colored_polygon(pts, c)
		return
	var inner: PackedVector2Array = inset[0]
	if Geometry2D.triangulate_polygon(inner).is_empty():
		ci.draw_colored_polygon(pts, c)
		return
	ci.draw_colored_polygon(inner, c)
	var loop := inner.duplicate()
	loop.push_back(inner[0])
	ci.draw_polyline(loop, c, px, true)

# Circles and ellipses come from one smooth disc texture, which stays round and
# soft-edged at any size (even a 1px eye).
static var _disc: ImageTexture

static func disc_texture() -> ImageTexture:
	if _disc == null:
		var n := 256
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var r := n / 2.0
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - r, y + 0.5 - r).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf(r - d, 0.0, 1.0)))
		img.generate_mipmaps()
		_disc = ImageTexture.create_from_image(img)
	return _disc

func fill_circle(x: float, y: float, r: float, col: Color) -> void:
	fill_ellipse(x, y, r, r, col)

func fill_ellipse(x: float, y: float, rx: float, ry: float, col: Color, rot: float = 0.0) -> void:
	if rx <= 0.0 or ry <= 0.0:
		return
	ci.draw_set_transform_matrix(xf * Transform2D(rot, Vector2(x, y)))
	ci.draw_texture_rect(disc_texture(), Rect2(-rx, -ry, rx * 2.0, ry * 2.0), false, _c(col))

func fill_rect(x: float, y: float, w: float, h: float, col: Color) -> void:
	_apply()
	ci.draw_rect(Rect2(x, y, w, h), _c(col))

func stroke_rect(x: float, y: float, w: float, h: float, col: Color, lw: float) -> void:
	_apply()
	ci.draw_rect(Rect2(x, y, w, h), _c(col), false, lw)

# Vertical linear gradient across a rect
func fill_rect_vgradient(x: float, y: float, w: float, h: float, top: Color, bottom: Color) -> void:
	_apply()
	var pts := PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])
	ci.draw_polygon(pts, PackedColorArray([_c(top), _c(top), _c(bottom), _c(bottom)]))

# ── strokes ────────────────────────────────────────────────────
# Godot's antialiased lines come out about 1.3px wider than asked, and lines
# under a pixel don't draw at all. Returns [width to ask for, alpha factor] so
# a stroke lays down the same amount of ink as the canvas one.
func _stroke(w: float) -> Array:
	var px := _px()
	var core := w - AA_GROW * px
	if core >= px:
		return [core, 1.0]
	# Thinner than that: draw the narrowest line and fade it to a similar weight
	var k := w / px
	return [px, 0.6 * k if k < 1.0 else lerpf(0.6, 1.0, (k - 1.0) / AA_GROW)]

func line(x1: float, y1: float, x2: float, y2: float, col: Color, w: float, round_cap: bool = false) -> void:
	_apply()
	var sw := _stroke(w)
	var c := _c(col)
	c.a *= sw[1]
	ci.draw_line(Vector2(x1, y1), Vector2(x2, y2), c, sw[0], true)
	if round_cap:
		_cap(Vector2(x1, y1), w, col)
		_cap(Vector2(x2, y2), w, col)

func polyline(pts: PackedVector2Array, col: Color, w: float, round_cap: bool = false) -> void:
	if pts.size() < 2:
		return
	_apply()
	var sw := _stroke(w)
	var c := _c(col)
	c.a *= sw[1]
	ci.draw_polyline(pts, c, sw[0], true)
	if round_cap:
		_cap(pts[0], w, col)
		_cap(pts[pts.size() - 1], w, col)

func stroke_poly(pts: PackedVector2Array, col: Color, w: float) -> void:
	if pts.size() < 2:
		return
	var loop := pts.duplicate()
	loop.push_back(pts[0])
	polyline(loop, col, w)

func stroke_circle(x: float, y: float, r: float, col: Color, w: float) -> void:
	if r <= 0.0:
		return
	stroke_poly(ellipse_points(x, y, r, r), col, w)

func stroke_ellipse(x: float, y: float, rx: float, ry: float, col: Color, w: float, rot: float = 0.0) -> void:
	if rx <= 0.0 or ry <= 0.0:
		return
	stroke_poly(ellipse_points(x, y, rx, ry, rot), col, w)

# Clockwise arc from a0 to a1, like ctx.arc
func stroke_arc(x: float, y: float, r: float, a0: float, a1: float, col: Color, w: float, round_cap: bool = false) -> void:
	if r <= 0.0:
		return
	var segs := clampi(int(r * (a1 - a0) * 0.6), 6, 64)
	polyline(ellipse_points(x, y, r, r, 0.0, a0, a1, segs), col, w, round_cap)

# Dashed stroke along a polyline (ctx.setLineDash with butt caps)
func dashed(pts: PackedVector2Array, col: Color, w: float, on: float, off: float) -> void:
	var drawing := true
	var left := on
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		var pos := 0.0
		while pos < seg:
			var step := minf(left, seg - pos)
			if drawing:
				var p := a.lerp(b, pos / seg)
				var q := a.lerp(b, (pos + step) / seg)
				var sw := _stroke(w)
				var c := _c(col)
				c.a *= sw[1]
				_apply()
				ci.draw_line(p, q, c, sw[0], true)
			pos += step
			left -= step
			if left <= 0.0001:
				drawing = not drawing
				left = on if drawing else off

func _cap(p: Vector2, w: float, col: Color) -> void:
	fill_circle(p.x, p.y, w * 0.5, col)
	_apply()

# ── text ───────────────────────────────────────────────────────
static var _fonts := {}

static func font(bold: bool = false, mono: bool = true) -> Font:
	var key := "%s%s" % [bold, mono]
	if not _fonts.has(key):
		var f := SystemFont.new()
		if mono:
			f.font_names = PackedStringArray(["Consolas", "DejaVu Sans Mono", "Menlo", "monospace"])
		else:
			f.font_names = PackedStringArray(["Segoe UI", "Inter", "DejaVu Sans", "sans-serif"])
		f.font_weight = 700 if bold else 400
		_fonts[key] = f
	return _fonts[key]

static func text_width(s: String, size: int, bold: bool = false) -> float:
	return font(bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

# Baseline-anchored like ctx.fillText; align is "left" or "center"
func text(s: String, x: float, y: float, size: int, col: Color, align: String = "left", bold: bool = false) -> void:
	_apply()
	var f := font(bold)
	if align == "center":
		x -= text_width(s, size, bold) * 0.5
	elif align == "right":
		x -= text_width(s, size, bold)
	ci.draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, _c(col))

func text_outline(s: String, x: float, y: float, size: int, col: Color, outline: int, bold: bool = false) -> void:
	_apply()
	ci.draw_string_outline(font(bold), Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, _c(col))

# ── glow (canvas shadowBlur stand-in) ──────────────────────────
# A shape of radius r with shadowBlur b casts a gaussian-blurred copy (sigma b/2).
# The blurred disk's radial profile is baked once per r:b ratio into a texture.
static var _glow_tex := {}

static func _glow_texture(ratio: float) -> Array:
	var key := snappedf(ratio, 0.1)
	if _glow_tex.has(key):
		return _glow_tex[key]
	var r := 1.0
	var sigma := maxf(0.05, key * 0.5)
	var half := r + 3.0 * sigma
	# Radial profile of a unit disk convolved with a gaussian, sampled numerically
	var steps := 48
	var profile := PackedFloat32Array()
	var samples: Array = []
	for i in 16:
		for j in 32:
			var rr := sqrt((i + 0.5) / 16.0) * r
			var th := TAU * (j + 0.5) / 32.0
			samples.push_back(Vector2(cos(th), sin(th)) * rr)
	for k in steps + 1:
		var d := half * k / steps
		var sum := 0.0
		for p in samples:
			var dd: float = (p as Vector2).distance_squared_to(Vector2(d, 0))
			sum += exp(-dd / (2.0 * sigma * sigma))
		sum *= (PI * r * r / samples.size()) / (TAU * sigma * sigma)
		profile.push_back(sum)
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for py in size:
		for px in size:
			var d := Vector2(px + 0.5 - size / 2.0, py + 0.5 - size / 2.0).length() / (size / 2.0) * half
			var fk := clampf(d / half * steps, 0.0, steps)
			var k0 := int(floor(fk))
			var k1 := mini(k0 + 1, steps)
			var v := lerpf(profile[k0], profile[k1], fk - k0)
			img.set_pixel(px, py, Color(1, 1, 1, clampf(v, 0.0, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	_glow_tex[key] = [tex, half]
	return _glow_tex[key]

func glow(x: float, y: float, r: float, blur: float, col: Color) -> void:
	if r <= 0.0 or blur <= 0.0:
		return
	var entry = _glow_texture(blur / r)
	var half: float = entry[1] * r
	_apply()
	ci.draw_texture_rect(entry[0], Rect2(x - half, y - half, half * 2.0, half * 2.0), false, _c(col))
