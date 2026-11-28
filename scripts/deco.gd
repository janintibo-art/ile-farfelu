extends RefCounted
## v47 : le « kit déco ».
## Intérieurs : plancher en lattes, plinthes, lambris, poutres, fenêtres vues de
## l'intérieur avec rideaux, lampes, cadres, étagères garnies, fauteuils, sacs de
## farine... Tout est ajouté dans le maillage déjà fusionné du bâtiment : aucun
## dessin en plus pour le casque.
## Extérieurs : herbe qui ondule, fleurs, cailloux, buissons, rochers au bord des
## plateaux, et un horizon (mer de nuages, îlots flottants, montagnes) autour des
## villages du ciel, qui flottaient jusque-là dans le vide.

const Builder := preload("res://scripts/builder.gd")
const Toon := preload("res://scripts/toon.gd")
const Grass := preload("res://scripts/grass.gd")
const GRASS_SHADER := preload("res://shaders/grass.gdshader")

const INK := Color(0.13, 0.08, 0.17)
const WOOD := Color(0.72, 0.5, 0.32)
const DARK_WOOD := Color(0.45, 0.3, 0.2)
const GLASS := Color(0.78, 0.93, 1.0)
const T := 0.22      # épaisseur des murs (comme VB.WALL_T)
const FY := 0.03     # dessus du plancher des bâtiments
const BOOKS := [Color(0.85, 0.3, 0.3), Color(0.3, 0.5, 0.85), Color(0.95, 0.8, 0.3), Color(0.35, 0.7, 0.45),
	Color(0.6, 0.4, 0.75), Color(0.95, 0.55, 0.3), Color(0.25, 0.3, 0.4), Color(0.9, 0.88, 0.8)]
const FLOWERS := [Color(1.0, 0.45, 0.6), Color(1.0, 0.9, 0.3), Color(1, 1, 1), Color(0.6, 0.55, 1.0), Color(1.0, 0.6, 0.3), Color(0.55, 0.85, 1.0)]


# =================================================================================================
# Pièces (repère d'un bâtiment VB.shell : porte vers +Z, sol à y = 0)
# =================================================================================================

## Habille l'intérieur d'un bâtiment de w × d × h. Options :
##  floor (couleur du sol), floor_style ("planks", "tiles", "none"), wall, wains (lambris),
##  trim (plinthes), beams (bool), beam (couleur), curtain (couleur ou absent),
##  lamp (couleur de l'abat-jour), door_w, windows (bool)
static func room(b: Builder, w: float, d: float, h: float, o := {}) -> void:
	var floor_c: Color = o.get("floor", Color(0.78, 0.6, 0.42))
	var trim: Color = o.get("trim", DARK_WOOD)
	var door_w: float = o.get("door_w", 1.5)
	var ix := w * 0.5 - T
	var iz := d * 0.5 - T
	var wy := minf(1.6, h * 0.45)
	var style: String = o.get("floor_style", "planks")
	if style == "planks":
		_planks(b, ix, iz, floor_c)
	elif style == "tiles":
		_tiles(b, ix, iz, floor_c)
	if o.has("wains"):
		var wc: Color = o["wains"]
		var wh := minf(0.95, wy - 0.56)
		_band(b, ix, iz, door_w, FY + wh * 0.5, wh, 0.016, wc)
		_band(b, ix, iz, door_w, FY + wh, 0.05, 0.036, trim)
		_slats(b, ix, iz, door_w, FY + 0.12 + (wh - 0.17) * 0.5, wh - 0.17, wc.darkened(0.14))
	_band(b, ix, iz, door_w, FY + 0.06, 0.12, 0.03, trim)
	if o.get("beams", true):
		var bc: Color = o.get("beam", DARK_WOOD)
		var n := maxi(int(d / 1.6), 2)
		for j in n:
			var z := -iz + (j + 0.5) * (2.0 * iz) / float(n)
			b.box(Vector3(2.0 * ix, 0.14, 0.16), Vector3(0, h - 0.07, z), bc, false)
		b.box(Vector3(0.14, 0.1, 2.0 * iz), Vector3(0, h - 0.05, 0), bc.darkened(0.1), false)
	if o.get("windows", true):
		_inner_windows(b, w, d, h, door_w, o.get("curtain"))
	if o.has("lamp"):
		hanging_lamp(b, Vector3(0, h, 0), o["lamp"])


## Construit les détails intérieurs dans leur propre dessin, affiché seulement de près
## (de loin, on ne voit pas l'intérieur : inutile de le dessiner à chaque image).
static func finish(ib: Builder, parent: Node3D, outline := 0.008, range_end := 13.0) -> MeshInstance3D:
	if ib.empty:
		return null
	var mi := ib.build(parent, Toon.vertex_color(outline), "Interieur")
	mi.visibility_range_end = range_end
	mi.visibility_range_end_margin = 2.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _planks(b: Builder, ix: float, iz: float, floor_c: Color) -> void:
	var lc := floor_c.darkened(0.25)
	var n := maxi(int(2.0 * ix / 0.42), 2)
	var sw := 2.0 * ix / float(n)
	for k in range(1, n):
		b.box(Vector3(0.022, 0.006, 2.0 * iz), Vector3(-ix + k * sw, FY + 0.003, 0), lc, false)
	for k in n:
		var x := -ix + (k + 0.5) * sw
		if k % 3 == 1:
			b.box(Vector3(sw - 0.03, 0.004, 2.0 * iz), Vector3(x, FY + 0.002, 0), floor_c.lightened(0.07), false)
		for j in 2:
			var z := -iz + fposmod(float(k) * 0.37 + float(j) * 0.5, 1.0) * 2.0 * iz
			b.box(Vector3(sw, 0.006, 0.02), Vector3(x, FY + 0.003, z), lc, false)


static func _tiles(b: Builder, ix: float, iz: float, floor_c: Color) -> void:
	var lc := floor_c.darkened(0.18)
	var s := 0.6
	var nx := int(2.0 * ix / s)
	var nz := int(2.0 * iz / s)
	for k in range(1, nx + 1):
		var x := -ix + k * s
		if x < ix - 0.05:
			b.box(Vector3(0.025, 0.006, 2.0 * iz), Vector3(x, FY + 0.003, 0), lc, false)
	for k in range(1, nz + 1):
		var z := -iz + k * s
		if z < iz - 0.05:
			b.box(Vector3(2.0 * ix, 0.006, 0.025), Vector3(0, FY + 0.003, z), lc, false)


## Une bande le long des quatre murs (plinthe, lambris, cimaise), en laissant la porte.
static func _band(b: Builder, ix: float, iz: float, door_w: float, y: float, hh: float, th: float, col: Color) -> void:
	b.box(Vector3(2.0 * ix, hh, th), Vector3(0, y, -iz + th * 0.5), col, false)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(th, hh, 2.0 * iz), Vector3(sx * (ix - th * 0.5), y, 0), col, false)
	var x0 := door_w * 0.5 + 0.1
	var ln := ix - x0
	if ln > 0.05:
		for sx in [-1.0, 1.0]:
			b.box(Vector3(ln, hh, th), Vector3(sx * (x0 + ln * 0.5), y, iz - th * 0.5), col, false)


## Fines baguettes verticales du lambris.
static func _slats(b: Builder, ix: float, iz: float, door_w: float, y: float, hh: float, col: Color) -> void:
	var step := 0.55
	var x := -ix + step
	while x < ix - 0.1:
		b.box(Vector3(0.025, hh, 0.024), Vector3(x, y, -iz + 0.012), col, false)
		if absf(x) > door_w * 0.5 + 0.15:
			b.box(Vector3(0.025, hh, 0.024), Vector3(x, y, iz - 0.012), col, false)
		x += step
	var z := -iz + step
	while z < iz - 0.1:
		for sx in [-1.0, 1.0]:
			b.box(Vector3(0.024, hh, 0.025), Vector3(sx * (ix - 0.012), y, z), col, false)
		z += step


## Les fenêtres de VB.shell, vues de l'intérieur (avant : un mur plein).
static func _inner_windows(b: Builder, w: float, d: float, h: float, door_w: float, curtain) -> void:
	var wy := minf(1.6, h * 0.45)
	var ix := w * 0.5 - T
	var iz := d * 0.5 - T
	if (w - door_w) * 0.5 > 1.4:
		var fx := door_w * 0.5 + (w - door_w) * 0.25
		for sx in [-1.0, 1.0]:
			window_in(b, Vector3(sx * fx, wy, iz), Vector3(0, 0, -1), curtain)
	var k := maxi(int(d / 3.2), 1)
	for i in k:
		var z := -d * 0.5 + (i + 0.5) * d / float(k)
		for sx in [-1.0, 1.0]:
			window_in(b, Vector3(sx * ix, wy, z), Vector3(-sx, 0, 0), curtain)


## Une fenêtre posée sur la face intérieure d'un mur (inward = vers la pièce).
static func window_in(b: Builder, p: Vector3, inward: Vector3, curtain = null) -> void:
	var bs := Basis(Vector3.UP, atan2(inward.x, inward.z))
	b.box(Vector3(0.95, 0.95, 0.03), p + inward * 0.015, DARK_WOOD, false, bs)
	b.box(Vector3(0.78, 0.78, 0.04), p + inward * 0.02, GLASS, false, bs)
	b.box(Vector3(0.3, 0.3, 0.042), p + bs * Vector3(-0.2, 0.2, 0.021), GLASS.lightened(0.45), false, bs)
	b.box(Vector3(0.05, 0.78, 0.05), p + inward * 0.025, DARK_WOOD, false, bs)
	b.box(Vector3(0.78, 0.05, 0.05), p + inward * 0.025, DARK_WOOD, false, bs)
	b.box(Vector3(1.05, 0.05, 0.16), p + Vector3(0, -0.5, 0) + inward * 0.08, WOOD, false, bs)
	if curtain == null:
		return
	var cc: Color = curtain
	b.cylinder(0.016, 0.016, 1.6, p + Vector3(0, 0.62, 0) + inward * 0.1, DARK_WOOD, bs * Basis(Vector3.BACK, PI * 0.5), 6)
	for sx in [-1.0, 1.0]:
		b.sphere(0.035, p + bs * Vector3(sx * 0.82, 0.62, 0.1), DARK_WOOD, Vector3.ONE, bs, 6)
		for f in 3:
			var c := cc if f % 2 == 0 else cc.darkened(0.14)
			b.box(Vector3(0.1, 1.2, 0.03), p + bs * Vector3(sx * (0.47 + f * 0.09), 0.02, 0.08 + 0.022 * (f % 2)), c, false, bs)
		b.box(Vector3(0.32, 0.05, 0.08), p + bs * Vector3(sx * 0.56, -0.18, 0.1), cc.darkened(0.32), false, bs)


# =================================================================================================
# Petits meubles et objets (fusionnés)
# =================================================================================================

static func hanging_lamp(b: Builder, top: Vector3, shade: Color, cord := 0.55) -> void:
	b.cylinder(0.008, 0.008, cord, top + Vector3(0, -cord * 0.5, 0), INK, Basis(), 4)
	b.cylinder(0.07, 0.26, 0.22, top + Vector3(0, -cord - 0.11, 0), shade, Basis(), 12)
	b.torus(0.245, 0.27, top + Vector3(0, -cord - 0.22, 0), shade.darkened(0.25), Basis())
	b.sphere(0.07, top + Vector3(0, -cord - 0.23, 0), Color(1.0, 0.95, 0.7), Vector3.ONE, Basis(), 8)


## Tapis rectangulaire à motif (bordure, fond, losange) et franges.
static func rug(b: Builder, c: Vector3, size: Vector2, a: Color, c2: Color, yaw := 0.0) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var y := c.y + FY
	b.box(Vector3(size.x, 0.012, size.y), Vector3(c.x, y + 0.008, c.z), a, false, bs)
	b.box(Vector3(size.x - 0.18, 0.014, size.y - 0.18), Vector3(c.x, y + 0.009, c.z), c2, false, bs)
	b.box(Vector3(size.x - 0.34, 0.016, size.y - 0.34), Vector3(c.x, y + 0.01, c.z), a.lightened(0.08), false, bs)
	var m := minf(size.x, size.y) * 0.42
	b.box(Vector3(m, 0.018, m), Vector3(c.x, y + 0.011, c.z), c2, false, bs * Basis(Vector3.UP, PI * 0.25))
	b.box(Vector3(m * 0.45, 0.02, m * 0.45), Vector3(c.x, y + 0.012, c.z), a.darkened(0.15), false, bs * Basis(Vector3.UP, PI * 0.25))
	var k := 0.06
	while k < size.x - 0.03:
		for sz in [-1.0, 1.0]:
			b.box(Vector3(0.016, 0.006, 0.08), Vector3(c.x, y + 0.004, c.z) + bs * Vector3(-size.x * 0.5 + k, 0, sz * (size.y * 0.5 + 0.035)), a.lightened(0.35), false, bs)
		k += 0.11


static func round_rug(b: Builder, c: Vector3, r: float, a: Color, c2: Color) -> void:
	var y := c.y + FY
	b.cylinder(r, r, 0.012, Vector3(c.x, y + 0.008, c.z), a, Basis(), 24)
	b.cylinder(r - 0.12, r - 0.12, 0.014, Vector3(c.x, y + 0.009, c.z), c2, Basis(), 24)
	b.cylinder(r - 0.22, r - 0.22, 0.016, Vector3(c.x, y + 0.01, c.z), a.lightened(0.08), Basis(), 24)
	b.cylinder(r * 0.3, r * 0.3, 0.018, Vector3(c.x, y + 0.011, c.z), c2, Basis(), 16)


## Un tableau accroché au mur (p = centre, sur la face du mur ; inward = vers la pièce).
static func frame(b: Builder, p: Vector3, inward: Vector3, size: Vector2, motif: int, border := Color(0.85, 0.65, 0.3)) -> void:
	var bs := Basis(Vector3.UP, atan2(inward.x, inward.z))
	b.box(Vector3(size.x, size.y, 0.04), p + inward * 0.02, border, false, bs)
	var cw := size - Vector2(0.1, 0.1)
	var z1 := 0.0225
	var z2 := 0.05
	match motif % 5:
		0:   # paysage : ciel, colline, soleil
			b.box(Vector3(cw.x, cw.y, 0.045), p + inward * z1, Color(0.62, 0.84, 1.0), false, bs)
			b.box(Vector3(cw.x, cw.y * 0.38, 0.05), p + bs * Vector3(0, -cw.y * 0.31, 0.025), Color(0.45, 0.75, 0.4), false, bs)
			b.sphere(cw.x * 0.28, p + bs * Vector3(-cw.x * 0.15, -cw.y * 0.22, 0.02), Color(0.38, 0.68, 0.36), Vector3(1.4, 0.7, 0.12), bs, 10)
			b.sphere(cw.y * 0.11, p + bs * Vector3(cw.x * 0.26, cw.y * 0.24, z2), Color(1.0, 0.85, 0.3), Vector3(1, 1, 0.2), bs, 8)
		1:   # la mer et un bateau
			b.box(Vector3(cw.x, cw.y, 0.045), p + inward * z1, Color(0.98, 0.85, 0.65), false, bs)
			b.box(Vector3(cw.x, cw.y * 0.42, 0.05), p + bs * Vector3(0, -cw.y * 0.29, 0.025), Color(0.3, 0.55, 0.85), false, bs)
			b.box(Vector3(cw.x * 0.32, cw.y * 0.09, 0.055), p + bs * Vector3(0, -cw.y * 0.06, 0.0275), Color(0.6, 0.35, 0.25), false, bs)
			b.prism(Vector3(cw.x * 0.22, cw.y * 0.34, 0.057), p + bs * Vector3(0.02, cw.y * 0.17, 0.0285), Color(1, 1, 1), bs)
			b.sphere(cw.y * 0.09, p + bs * Vector3(-cw.x * 0.3, cw.y * 0.3, z2), Color(1.0, 0.5, 0.3), Vector3(1, 1, 0.2), bs, 8)
		2:   # portrait d'un ancêtre très sérieux
			b.box(Vector3(cw.x, cw.y, 0.045), p + inward * z1, Color(0.35, 0.45, 0.4), false, bs)
			b.sphere(cw.x * 0.36, p + bs * Vector3(0, -cw.y * 0.42, 0.02), Color(0.25, 0.22, 0.3), Vector3(1.0, 0.7, 0.12), bs, 10)
			b.sphere(cw.x * 0.2, p + bs * Vector3(0, cw.y * 0.06, 0.03), Color(1.0, 0.85, 0.72), Vector3(1.0, 1.15, 0.15), bs, 10)
			b.box(Vector3(cw.x * 0.22, 0.02, 0.06), p + bs * Vector3(0, -cw.y * 0.02, 0.03), Color(0.3, 0.2, 0.15), false, bs)
			for sx in [-1.0, 1.0]:
				b.sphere(0.012, p + bs * Vector3(sx * cw.x * 0.07, cw.y * 0.1, 0.06), INK, Vector3(1, 1, 0.3), bs, 6)
		3:   # un poisson qui sourit
			b.box(Vector3(cw.x, cw.y, 0.045), p + inward * z1, Color(0.75, 0.92, 0.95), false, bs)
			b.sphere(cw.x * 0.3, p + bs * Vector3(-0.02, 0, 0.03), Color(1.0, 0.6, 0.3), Vector3(1.0, 0.55, 0.15), bs, 10)
			b.prism(Vector3(cw.y * 0.4, cw.x * 0.2, 0.05), p + bs * Vector3(cw.x * 0.34, 0, 0.03), Color(1.0, 0.5, 0.25), bs * Basis(Vector3.BACK, -PI * 0.5))
			b.sphere(0.018, p + bs * Vector3(-cw.x * 0.18, cw.y * 0.05, 0.06), INK, Vector3(1, 1, 0.3), bs, 6)
		_:   # moderne : des formes et des couleurs
			b.box(Vector3(cw.x, cw.y, 0.045), p + inward * z1, Color(0.97, 0.95, 0.9), false, bs)
			b.box(Vector3(cw.x * 0.45, cw.y * 0.5, 0.05), p + bs * Vector3(-cw.x * 0.2, cw.y * 0.16, 0.025), Color(0.95, 0.35, 0.35), false, bs)
			b.box(Vector3(cw.x * 0.3, cw.y * 0.3, 0.052), p + bs * Vector3(cw.x * 0.25, -cw.y * 0.22, 0.026), Color(0.3, 0.45, 0.9), false, bs)
			b.sphere(cw.y * 0.14, p + bs * Vector3(cw.x * 0.2, cw.y * 0.25, z2), Color(1.0, 0.85, 0.25), Vector3(1, 1, 0.2), bs, 8)


## Une étagère murale garnie (p = milieu du bord collé au mur, inward = vers la pièce).
static func shelf(b: Builder, p: Vector3, inward: Vector3, length: float, kind: String, seed: int) -> void:
	var bs := Basis(Vector3.UP, atan2(inward.x, inward.z))
	var depth := 0.26
	b.box(Vector3(length, 0.04, depth), p + bs * Vector3(0, 0, depth * 0.5), WOOD.darkened(0.12), false, bs)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(0.04, 0.16, 0.18), p + bs * Vector3(sx * (length * 0.5 - 0.14), -0.1, 0.09), DARK_WOOD, false, bs)
	items(b, p + Vector3(0, 0.02, 0), bs, length - 0.08, depth, kind, seed)


## Une rangée d'objets posés (livres, bocaux, pots, boîtes, assiettes, bouteilles).
static func items(b: Builder, base: Vector3, bs: Basis, length: float, depth: float, kind: String, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var x := -length * 0.5
	var dz := depth * 0.5
	while x < length * 0.5 - 0.06:
		match kind:
			"books":
				var bw := rng.randf_range(0.03, 0.06)
				var bh := rng.randf_range(0.15, 0.25)
				var bd := rng.randf_range(0.14, 0.19)
				var col: Color = BOOKS[rng.randi() % BOOKS.size()]
				var lean := 0.0
				if rng.randf() < 0.1:
					lean = 0.28
					x += 0.05
				var q := bs * Basis(Vector3.BACK, -lean)
				b.box(Vector3(bw, bh, bd), base + bs * Vector3(x + bw * 0.5, bh * 0.5, dz), col, false, q)
				b.box(Vector3(bw + 0.004, 0.018, 0.01), base + bs * Vector3(x + bw * 0.5, bh * 0.72, dz + bd * 0.5), col.lightened(0.45), false, q)
				x += bw + 0.004
				if rng.randf() < 0.07:
					# une pile couchée
					for k in 3:
						b.box(Vector3(0.16, 0.035, 0.13), base + bs * Vector3(x + 0.1, 0.018 + k * 0.036, dz), BOOKS[rng.randi() % BOOKS.size()], false, bs * Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)))
					x += 0.22
			"jars":
				var r := rng.randf_range(0.04, 0.065)
				var hh := rng.randf_range(0.1, 0.19)
				var fill: Color = [Color(0.95, 0.6, 0.2), Color(0.85, 0.3, 0.35), Color(0.55, 0.8, 0.4), Color(0.95, 0.9, 0.7), Color(0.55, 0.35, 0.25)][rng.randi() % 5]
				b.cylinder(r, r, hh, base + bs * Vector3(x + r, hh * 0.5, dz), fill, bs, 8)
				b.cylinder(r * 1.08, r * 1.08, 0.025, base + bs * Vector3(x + r, hh + 0.012, dz), [Color(0.9, 0.3, 0.3), Color(0.95, 0.95, 0.9), Color(0.85, 0.7, 0.3)][rng.randi() % 3], bs, 8)
				x += r * 2.0 + 0.035
			"pots":
				var r2 := rng.randf_range(0.06, 0.09)
				b.cylinder(r2, r2 * 0.75, r2 * 1.5, base + bs * Vector3(x + r2, r2 * 0.75, dz), Color(0.85, 0.45, 0.32), bs, 8)
				b.sphere(r2 * 1.1, base + bs * Vector3(x + r2, r2 * 1.8, dz), Color(0.35, 0.7, 0.38).lightened(rng.randf() * 0.15), Vector3(1, 0.9, 1), bs, 6)
				x += r2 * 2.0 + 0.06
			"cans":
				var r3 := 0.04
				var hc := rng.randf_range(0.09, 0.13)
				b.cylinder(r3, r3, hc, base + bs * Vector3(x + r3, hc * 0.5, dz), Color(0.75, 0.77, 0.8), bs, 8)
				b.cylinder(r3 + 0.003, r3 + 0.003, hc * 0.5, base + bs * Vector3(x + r3, hc * 0.5, dz), BOOKS[rng.randi() % BOOKS.size()], bs, 8)
				x += r3 * 2.0 + 0.02
			"bottles":
				var c2: Color = [Color(0.35, 0.8, 0.5), Color(0.95, 0.6, 0.25), Color(0.5, 0.55, 0.95), Color(0.9, 0.35, 0.45)][rng.randi() % 4]
				b.cylinder(0.04, 0.045, 0.16, base + bs * Vector3(x + 0.045, 0.08, dz), c2, bs, 8)
				b.cylinder(0.016, 0.03, 0.08, base + bs * Vector3(x + 0.045, 0.2, dz), c2, bs, 8)
				x += 0.11
			"plates":
				var pr := rng.randf_range(0.08, 0.11)
				b.cylinder(pr, pr, 0.015, base + bs * Vector3(x + pr, pr, dz - 0.05), [Color(0.95, 0.95, 0.98), Color(0.6, 0.8, 0.95), Color(0.95, 0.8, 0.5)][rng.randi() % 3], bs * Basis(Vector3.RIGHT, PI * 0.5 - 0.2), 12)
				x += pr * 2.0 + 0.02
			_:
				x += 0.1


## Une bibliothèque contre un mur (p = au sol, collée au mur).
static func bookcase(b: Builder, p: Vector3, inward: Vector3, width: float, height: float, seed: int, col := WOOD.darkened(0.12)) -> void:
	var bs := Basis(Vector3.UP, atan2(inward.x, inward.z))
	var depth := 0.32
	b.box(Vector3(width, height, 0.03), p + bs * Vector3(0, height * 0.5, 0.015), col.darkened(0.2), false, bs)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(0.05, height, depth), p + bs * Vector3(sx * (width * 0.5 - 0.025), height * 0.5, depth * 0.5), col, false, bs)
	b.box(Vector3(width + 0.06, 0.05, depth + 0.04), p + bs * Vector3(0, height, depth * 0.5), col.darkened(0.1), false, bs)
	var n := maxi(int(height / 0.42), 2)
	for k in n:
		var y := 0.05 + k * (height - 0.1) / float(n)
		b.box(Vector3(width - 0.08, 0.03, depth - 0.02), p + bs * Vector3(0, y, depth * 0.5), col, false, bs)
		items(b, p + Vector3(0, y + 0.015, 0), bs, width - 0.16, depth, "books", seed + k * 7)
	b.collider(Vector3(width, height, depth), p + bs * Vector3(0, height * 0.5, depth * 0.5), bs)


## Fauteuil moelleux (face vers +Z local).
static func armchair(b: Builder, p: Vector3, yaw: float, col: Color) -> void:
	var bs := Basis(Vector3.UP, yaw)
	b.box(Vector3(0.9, 0.36, 0.8), p + bs * Vector3(0, 0.26, 0), col, false, bs)
	b.box(Vector3(0.66, 0.14, 0.66), p + bs * Vector3(0, 0.5, 0.05), col.lightened(0.12), false, bs)
	b.box(Vector3(0.9, 0.7, 0.2), p + bs * Vector3(0, 0.75, -0.3), col.darkened(0.06), false, bs)
	b.sphere(0.45, p + bs * Vector3(0, 1.08, -0.3), col.darkened(0.06), Vector3(1.0, 0.3, 0.24), bs, 10)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(0.14, 0.32, 0.78), p + bs * Vector3(sx * 0.4, 0.55, 0.0), col.darkened(0.1), false, bs)
		b.capsule(0.08, 0.8, p + bs * Vector3(sx * 0.4, 0.72, 0.0), col.darkened(0.04), bs * Basis(Vector3.RIGHT, PI * 0.5))
		for sz in [-1.0, 1.0]:
			b.cylinder(0.03, 0.025, 0.1, p + bs * Vector3(sx * 0.36, 0.04, sz * 0.32), DARK_WOOD, bs, 6)
	b.collider(Vector3(0.9, 0.62, 0.8), p + bs * Vector3(0, 0.31, 0), bs)


## Chaise toute simple (face vers +Z local). broken = renversée.
static func chair(b: Builder, p: Vector3, yaw: float, col := WOOD, broken := false) -> void:
	var bs := Basis(Vector3.UP, yaw)
	if broken:
		bs = bs * Basis(Vector3.RIGHT, -1.45)
		p += Vector3(0, 0.22, 0)
	b.box(Vector3(0.42, 0.05, 0.42), p + bs * Vector3(0, 0.45, 0), col, false, bs)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			if broken and sx > 0.0 and sz > 0.0:
				continue
			b.box(Vector3(0.04, 0.45, 0.04), p + bs * Vector3(sx * 0.18, 0.225, sz * 0.18), col.darkened(0.2), false, bs)
		b.box(Vector3(0.04, 0.5, 0.04), p + bs * Vector3(sx * 0.18, 0.72, -0.19), col.darkened(0.2), false, bs)
	b.box(Vector3(0.42, 0.12, 0.03), p + bs * Vector3(0, 0.88, -0.19), col, false, bs)
	b.box(Vector3(0.42, 0.06, 0.03), p + bs * Vector3(0, 0.68, -0.19), col, false, bs)


static func sack(b: Builder, p: Vector3, col := Color(0.92, 0.88, 0.78), band := Color(0.4, 0.55, 0.9), tilt := 0.0) -> void:
	var bs := Basis(Vector3.FORWARD, tilt)
	b.sphere(0.27, p + Vector3(0, 0.28, 0), col, Vector3(1.0, 1.15, 0.85), bs, 10)
	b.cylinder(0.09, 0.14, 0.14, p + bs * Vector3(0, 0.6, 0), col.darkened(0.05), bs, 8)
	b.torus(0.07, 0.1, p + bs * Vector3(0, 0.6, 0), Color(0.75, 0.6, 0.4), bs)
	b.cylinder(0.278, 0.278, 0.07, p + bs * Vector3(0, 0.3, 0), band, bs * Basis.from_scale(Vector3(1.0, 1.0, 0.87)), 12)


static func barrel(b: Builder, p: Vector3, col := Color(0.62, 0.42, 0.26)) -> void:
	b.cylinder(0.27, 0.3, 0.4, p + Vector3(0, 0.2, 0), col, Basis(), 12)
	b.cylinder(0.3, 0.27, 0.4, p + Vector3(0, 0.6, 0), col, Basis(), 12)
	for y in [0.12, 0.4, 0.68]:
		b.torus(0.27, 0.31, p + Vector3(0, y, 0), Color(0.4, 0.4, 0.45), Basis())
	b.cylinder(0.26, 0.26, 0.02, p + Vector3(0, 0.8, 0), col.lightened(0.1), Basis(), 12)
	b.collider(Vector3(0.56, 0.8, 0.56), p + Vector3(0, 0.4, 0))


## Panier en osier (content : "bread", "baguettes", "apples", "wool").
static func basket(b: Builder, p: Vector3, content: String, r := 0.2) -> void:
	var wick := Color(0.82, 0.62, 0.35)
	b.cylinder(r, r * 0.8, r * 0.8, p + Vector3(0, r * 0.4, 0), wick, Basis(), 12)
	b.torus(r * 0.9, r * 1.06, p + Vector3(0, r * 0.8, 0), wick.darkened(0.15), Basis())
	for k in 6:
		var a := k * TAU / 6.0
		b.box(Vector3(0.012, r * 0.8, 0.02), p + Vector3(cos(a) * r * 0.92, r * 0.4, sin(a) * r * 0.92), wick.darkened(0.2), false, Basis(Vector3.UP, -a))
	match content:
		"bread":
			for k in 3:
				b.sphere(r * 0.45, p + Vector3(cos(k * 2.1) * r * 0.4, r * 0.85, sin(k * 2.1) * r * 0.4), Color(0.85, 0.58, 0.28).lightened(0.05 * k), Vector3(1.3, 0.75, 0.9), Basis(Vector3.UP, k * 1.1), 8)
		"baguettes":
			for k in 4:
				b.capsule(0.035, r * 4.0, p + Vector3(-0.06 + k * 0.04, r * 1.6, 0.02 * (k % 2)), Color(0.88, 0.62, 0.3), Basis(Vector3.FORWARD, -0.25 + k * 0.15))
		"apples":
			for k in 5:
				b.sphere(0.055, p + Vector3(cos(k * 1.3) * r * 0.45, r * 0.82 + (k % 2) * 0.04, sin(k * 1.3) * r * 0.45), Color(0.9, 0.22, 0.2) if k % 3 != 0 else Color(0.55, 0.8, 0.3), Vector3.ONE, Basis(), 8)
		"wool":
			for k in 3:
				b.sphere(r * 0.42, p + Vector3(cos(k * 2.1) * r * 0.38, r * 0.85, sin(k * 2.1) * r * 0.38), [Color(0.95, 0.5, 0.6), Color(0.5, 0.7, 0.95), Color(0.95, 0.85, 0.4)][k], Vector3.ONE, Basis(), 8)


## Horloge murale (p = centre sur la face du mur).
static func wall_clock(b: Builder, p: Vector3, inward: Vector3, r := 0.24, face := Color(0.98, 0.96, 0.9), rim := DARK_WOOD, hour := 3.0) -> void:
	var bs := Basis(Vector3.UP, atan2(inward.x, inward.z))
	var rot := bs * Basis(Vector3.RIGHT, PI * 0.5)
	b.cylinder(r, r, 0.04, p + inward * 0.02, face, rot, 20)
	b.torus(r - 0.01, r + 0.035, p + inward * 0.03, rim, rot)
	for k in 12:
		var a := k * TAU / 12.0
		b.box(Vector3(0.012, 0.04 if k % 3 == 0 else 0.022, 0.01), p + bs * Vector3(sin(a) * r * 0.8, cos(a) * r * 0.8, 0.045), INK, false, bs * Basis(Vector3.BACK, -a))
	var ah := hour / 12.0 * TAU
	b.box(Vector3(0.02, r * 0.5, 0.01), p + bs * Vector3(sin(ah) * r * 0.22, cos(ah) * r * 0.22, 0.052), INK, false, bs * Basis(Vector3.BACK, -ah))
	b.box(Vector3(0.014, r * 0.75, 0.01), p + bs * Vector3(0, r * 0.33, 0.056), INK, false, bs)
	b.sphere(0.02, p + inward * 0.06, Color(0.85, 0.3, 0.3), Vector3(1, 1, 0.4), bs, 6)


## Panneau à outils (p = centre sur la face du mur).
static func tool_board(b: Builder, p: Vector3, inward: Vector3, w: float) -> void:
	var bs := Basis(Vector3.UP, atan2(inward.x, inward.z))
	b.box(Vector3(w, 0.8, 0.03), p + inward * 0.015, Color(0.78, 0.62, 0.42), false, bs)
	var x := -w * 0.5 + 0.12
	while x < w * 0.5 - 0.05:
		for k in 4:
			b.box(Vector3(0.015, 0.015, 0.032), p + bs * Vector3(x, -0.3 + k * 0.2, 0.016), Color(0.5, 0.38, 0.25), false, bs)
		x += 0.2
	var metal := Color(0.7, 0.72, 0.78)
	var handle := Color(0.85, 0.3, 0.25)
	# marteau
	b.box(Vector3(0.03, 0.34, 0.03), p + bs * Vector3(-w * 0.36, -0.05, 0.05), WOOD, false, bs)
	b.box(Vector3(0.14, 0.05, 0.05), p + bs * Vector3(-w * 0.36, 0.13, 0.05), metal.darkened(0.3), false, bs)
	# scie
	b.prism(Vector3(0.12, 0.42, 0.012), p + bs * Vector3(-w * 0.12, -0.02, 0.04), metal, bs * Basis(Vector3.BACK, PI))
	b.box(Vector3(0.1, 0.1, 0.03), p + bs * Vector3(-w * 0.12, 0.24, 0.045), handle, false, bs)
	# clé plate
	b.box(Vector3(0.03, 0.3, 0.015), p + bs * Vector3(w * 0.1, 0.0, 0.04), metal, false, bs * Basis(Vector3.BACK, 0.15))
	b.torus(0.02, 0.045, p + bs * Vector3(w * 0.1 + 0.02, 0.17, 0.04), metal, bs * Basis(Vector3.RIGHT, PI * 0.5))
	# tournevis
	b.cylinder(0.022, 0.022, 0.12, p + bs * Vector3(w * 0.3, 0.12, 0.05), Color(0.95, 0.8, 0.25), bs, 8)
	b.cylinder(0.007, 0.007, 0.18, p + bs * Vector3(w * 0.3, -0.03, 0.05), metal, bs, 6)
	# pince
	for s in [-1.0, 1.0]:
		b.box(Vector3(0.022, 0.26, 0.015), p + bs * Vector3(w * 0.42 + s * 0.02, -0.06, 0.045), handle if s < 0.0 else metal, false, bs * Basis(Vector3.BACK, s * 0.12))


## Toile d'araignée dans un coin du plafond (corner = le coin, dir = vers la pièce).
static func cobweb(b: Builder, corner: Vector3, dir: Vector2, size := 0.5) -> void:
	var yaw := atan2(dir.x, dir.y)
	var col := Color(0.74, 0.74, 0.8)
	var c := corner + Vector3(dir.x, 0, dir.y).normalized() * size * 0.35 + Vector3(0, -size * 0.3, 0)
	b.prism(Vector3(size, size * 0.6, 0.004), c, col, Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI))
	for k in 3:
		var a := -0.6 + k * 0.6
		var d3 := Basis(Vector3.UP, yaw) * Vector3(sin(a), 0, cos(a))
		b.box(Vector3(0.006, 0.006, size * 0.7), corner + d3 * size * 0.3 + Vector3(0, -0.04, 0), col.darkened(0.1), false, Basis(Vector3.UP, yaw + a) * Basis(Vector3.RIGHT, 0.35))


## Un meuble couvert d'un drap (maison abandonnée).
static func dust_sheet(b: Builder, p: Vector3, size: Vector3, yaw := 0.0) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var col := Color(0.9, 0.88, 0.82)
	b.box(Vector3(size.x, size.y * 0.8, size.z), p + bs * Vector3(0, size.y * 0.4, 0), col, false, bs)
	b.sphere(0.5, p + bs * Vector3(0, size.y * 0.8, 0), col.lightened(0.04), Vector3(size.x, size.y * 0.5, size.z), bs, 10)
	b.box(Vector3(size.x + 0.06, 0.12, size.z + 0.06), p + bs * Vector3(0, 0.06, 0), col.darkened(0.06), false, bs)
	for k in 3:
		b.box(Vector3(0.05, size.y * 0.7, 0.03), p + bs * Vector3(-size.x * 0.3 + k * size.x * 0.3, size.y * 0.38, size.z * 0.5 + 0.01), col.darkened(0.09), false, bs)
	b.collider(Vector3(size.x, size.y, size.z), p + bs * Vector3(0, size.y * 0.5, 0), bs)


static func candle(b: Builder, p: Vector3, h := 0.12) -> void:
	b.cylinder(0.035, 0.04, 0.02, p + Vector3(0, 0.01, 0), Color(0.85, 0.7, 0.3), Basis(), 8)
	b.cylinder(0.022, 0.022, h, p + Vector3(0, 0.02 + h * 0.5, 0), Color(0.97, 0.95, 0.85), Basis(), 8)
	b.sphere(0.018, p + Vector3(0, 0.04 + h, 0), Color(1.0, 0.75, 0.25), Vector3(1.0, 1.8, 1.0), Basis(), 6)


## Lunette d'astronome sur trépied (pointée selon yaw / pitch).
static func telescope(b: Builder, p: Vector3, yaw: float, pitch: float) -> void:
	for k in 3:
		var a := k * TAU / 3.0
		var foot := p + Vector3(cos(a) * 0.35, 0, sin(a) * 0.35)
		var top := p + Vector3(0, 1.1, 0)
		var mid := (foot + top) * 0.5
		var dirv := (top - foot).normalized()
		b.cylinder(0.018, 0.018, foot.distance_to(top), mid, DARK_WOOD, Basis(Quaternion(Vector3.UP, dirv)), 6)
	var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	b.cylinder(0.06, 0.08, 0.9, p + Vector3(0, 1.15, 0), Color(0.85, 0.65, 0.3), bs * Basis(Vector3.RIGHT, -PI * 0.5), 10)
	b.cylinder(0.085, 0.085, 0.06, p + Vector3(0, 1.15, 0) + bs * Vector3(0, 0, -0.45), Color(0.3, 0.3, 0.4), bs * Basis(Vector3.RIGHT, -PI * 0.5), 10)
	b.cylinder(0.025, 0.025, 0.12, p + Vector3(0, 1.15, 0) + bs * Vector3(0, 0, 0.5), INK, bs * Basis(Vector3.RIGHT, -PI * 0.5), 6)


## Petit pot de fleurs.
static func flower_pot(b: Builder, p: Vector3, col: Color) -> void:
	b.cylinder(0.09, 0.07, 0.13, p + Vector3(0, 0.065, 0), Color(0.85, 0.45, 0.32), Basis(), 8)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		b.cylinder(0.006, 0.006, 0.14, p + Vector3(cos(a) * 0.03, 0.18, sin(a) * 0.03), Color(0.3, 0.6, 0.3), Basis(), 4)
		b.sphere(0.035, p + Vector3(cos(a) * 0.04, 0.26 + (k % 2) * 0.03, sin(a) * 0.04), col, Vector3(1, 0.6, 1), Basis(), 6)


# =================================================================================================
# Extérieurs
# =================================================================================================

## Herbe qui ondule (comme sur l'île), en carrés de 16 m vus seulement de près.
## ok(x, z) dit si une touffe peut pousser là.
static func meadow(parent: Node3D, rect: Rect2, y: float, count: int, ok: Callable, seed: int, base: Color, tip: Color, size := 1.0, chunk := 16.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var cells := {}
	var n := 0
	var tries := 0
	while n < count and tries < count * 4:
		tries += 1
		var x := rng.randf_range(rect.position.x, rect.end.x)
		var z := rng.randf_range(rect.position.y, rect.end.y)
		if not ok.call(x, z):
			continue
		var s := rng.randf_range(0.7, 1.3) * size
		var key := Vector2i(int(floor(x / chunk)), int(floor(z / chunk)))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s)), Vector3(x, y - 0.03, z)))
		n += 1
	if cells.is_empty():
		return
	var tuft := Grass._tuft()
	var mat := ShaderMaterial.new()
	mat.shader = GRASS_SHADER
	mat.set_shader_parameter("base_color", base)
	mat.set_shader_parameter("tip_color", tip)
	var root := Node3D.new()
	root.name = "Herbe"
	parent.add_child(root)
	for key in cells:
		var xforms: Array = cells[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tuft
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Touffes"
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 45.0
		mmi.visibility_range_end_margin = 5.0
		root.add_child(mmi)


## Fleurs, cailloux et buissons semés au hasard, en 4 morceaux (un par quart) pour
## que le casque ne dessine que ceux qu'on regarde. kinds = {"flower": n, "rock": n,
## "bush": n, "mound": n (neige), "pine": n (petit sapin), "mushroom": n}
static func scatter(parent: Node3D, rect: Rect2, y: float, kinds: Dictionary, ok: Callable, seed: int, palette: Array = FLOWERS) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var c := rect.get_center()
	var bs: Array = [Builder.new(), Builder.new(), Builder.new(), Builder.new()]
	for kind in kinds:
		var want: int = kinds[kind]
		var n := 0
		var tries := 0
		while n < want and tries < want * 8:
			tries += 1
			var x := rng.randf_range(rect.position.x, rect.end.x)
			var z := rng.randf_range(rect.position.y, rect.end.y)
			if not ok.call(x, z):
				continue
			n += 1
			var b: Builder = bs[(1 if x > c.x else 0) + (2 if z > c.y else 0)]
			var p := Vector3(x, y, z)
			match kind:
				"flower":
					var col: Color = palette[rng.randi() % palette.size()]
					for j in rng.randi_range(1, 3):
						var q := p + Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25))
						var hh := rng.randf_range(0.18, 0.32)
						b.box(Vector3(0.018, hh, 0.018), q + Vector3(0, hh * 0.5, 0), Color(0.3, 0.6, 0.28), false)
						b.sphere(0.06, q + Vector3(0, hh, 0), col, Vector3(1, 0.55, 1), Basis(), 5)
						if j == 0:
							b.sphere(0.025, q + Vector3(0, hh + 0.025, 0), Color(1.0, 0.85, 0.2), Vector3.ONE, Basis(), 4)
				"rock":
					var sc := Vector3(rng.randf_range(0.25, 0.7), rng.randf_range(0.15, 0.4), rng.randf_range(0.25, 0.7))
					var g := Color(0.66, 0.62, 0.6).darkened(rng.randf_range(0.0, 0.2))
					b.sphere(1.0, p + Vector3(0, sc.y * 0.3, 0), g, sc, Basis(Vector3.UP, rng.randf() * TAU), 6)
					if rng.randf() < 0.5:
						b.sphere(1.0, p + Vector3(sc.x * 0.8, 0.0, sc.z * 0.4), g.lightened(0.06), sc * 0.5, Basis(Vector3.UP, rng.randf() * TAU), 5)
				"bush":
					var gc := Color(0.3, 0.62, 0.32).lightened(rng.randf_range(0.0, 0.12))
					for j in 3:
						b.sphere(rng.randf_range(0.35, 0.55), p + Vector3(j * 0.32 - 0.32, 0.25 + (j % 2) * 0.1, (j % 2) * 0.25), gc.lightened(j * 0.05), Vector3(1, 0.85, 1), Basis(), 7)
					if rng.randf() < 0.4:
						for j in 4:
							b.sphere(0.05, p + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.35, 0.65), rng.randf_range(0.0, 0.5)), palette[rng.randi() % palette.size()], Vector3.ONE, Basis(), 5)
				"mound":
					var r := rng.randf_range(0.6, 1.6)
					b.sphere(r, p + Vector3(0, -r * 0.55, 0), Color(0.97, 0.98, 1.0), Vector3(1.0, 0.7, 1.0), Basis(), 8)
				"pine":
					var s := rng.randf_range(0.5, 1.0)
					b.cylinder(0.06 * s, 0.08 * s, 0.5 * s, p + Vector3(0, 0.25 * s, 0), Color(0.45, 0.3, 0.2), Basis(), 5)
					for j in 3:
						b.cylinder(0.0, (0.55 - j * 0.14) * s, 0.6 * s, p + Vector3(0, (0.65 + j * 0.35) * s, 0), Color(0.2, 0.45, 0.35).lightened(j * 0.05), Basis(), 7)
						b.cylinder(0.0, (0.4 - j * 0.1) * s, 0.25 * s, p + Vector3(0, (0.82 + j * 0.35) * s, 0), Color(0.95, 0.97, 1.0), Basis(), 7)
				"mushroom":
					b.cylinder(0.03, 0.035, 0.12, p + Vector3(0, 0.06, 0), Color(0.96, 0.94, 0.88), Basis(), 6)
					b.sphere(0.08, p + Vector3(0, 0.13, 0), Color(0.9, 0.25, 0.25), Vector3(1, 0.55, 1), Basis(), 8)
					for j in 3:
						b.sphere(0.014, p + Vector3(cos(j * 2.1) * 0.045, 0.16, sin(j * 2.1) * 0.045), Color.WHITE, Vector3.ONE, Basis(), 4)
				"lily":
					var lr := rng.randf_range(0.28, 0.55)
					b.cylinder(lr, lr, 0.02, p, Color(0.3, 0.62, 0.32).lightened(rng.randf() * 0.1), Basis(Vector3.UP, rng.randf() * TAU), 10)
					if rng.randf() < 0.35:
						for j in 5:
							var a := j * TAU / 5.0
							b.sphere(0.06, p + Vector3(cos(a) * 0.06, 0.06, sin(a) * 0.06), Color(1.0, 0.7, 0.85), Vector3(1, 0.5, 0.6), Basis(Vector3.UP, -a), 6)
						b.sphere(0.035, p + Vector3(0, 0.08, 0), Color(1.0, 0.9, 0.4), Vector3.ONE, Basis(), 5)
	for k in 4:
		var b: Builder = bs[k]
		if not b.empty:
			var mi := b.build(parent, Toon.vertex_color(), "Semis")
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 80.0
			mi.visibility_range_end_margin = 8.0


## Gros rochers le long des bords d'un plateau rectangulaire (pour casser l'arête nette).
static func rim_rocks(parent: Node3D, rect: Rect2, y: float, seed: int, col := Color(0.6, 0.57, 0.55), cap := Color(0, 0, 0, 0)) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var b := Builder.new()
	var pts: Array = []
	var x := rect.position.x
	while x <= rect.end.x:
		pts.append(Vector2(x, rect.position.y))
		pts.append(Vector2(x, rect.end.y))
		x += rng.randf_range(2.2, 3.6)
	var z := rect.position.y + 2.0
	while z <= rect.end.y - 2.0:
		pts.append(Vector2(rect.position.x, z))
		pts.append(Vector2(rect.end.x, z))
		z += rng.randf_range(2.2, 3.6)
	for q in pts:
		var s := rng.randf_range(0.7, 1.6)
		var g := col.darkened(rng.randf_range(0.0, 0.18))
		var p := Vector3(q.x, y - 0.25, q.y)
		b.sphere(s, p, g, Vector3(1.0, rng.randf_range(0.55, 0.9), 1.0), Basis(Vector3.UP, rng.randf() * TAU), 7)
		if cap.a > 0.0:
			b.sphere(s * 0.82, p + Vector3(0, s * 0.35, 0), cap, Vector3(1.0, 0.4, 1.0), Basis(), 7)
	var mi := b.build(parent, Toon.vertex_color(), "Bordure")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Une couronne de nuages (vus de haut : le village flotte au-dessus d'une mer de nuages).
static func cloud_ring(parent: Node3D, r0: float, r1: float, y0: float, y1: float, count: int, seed: int, tint := Color(1, 1, 1), puff := Vector2(4.0, 8.0), center := Vector3.ZERO) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var b := Builder.new()
	for k in count:
		var a := (float(k) + rng.randf_range(-0.4, 0.4)) * TAU / float(count)
		var d := rng.randf_range(r0, r1)
		var c := center + Vector3(cos(a) * d, rng.randf_range(y0, y1), sin(a) * d)
		var s := rng.randf_range(puff.x, puff.y)
		for j in 5:
			var off := Vector3(rng.randf_range(-1.3, 1.3) * s, rng.randf_range(-0.15, 0.45) * s, rng.randf_range(-0.7, 0.7) * s)
			var cc := tint.darkened(0.1).lerp(Color(0.74, 0.8, 0.97), 0.25).lerp(tint, clampf(off.y / s * 2.0 + 0.3, 0.0, 1.0))
			b.sphere(s * rng.randf_range(0.55, 0.9), c + off, cc, Vector3(1.0, 0.6, 1.0), Basis(), 8)
	var mi := b.build(parent, Toon.vertex_color(), "Nuages")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Îlots flottants au loin : un cône de roche, un chapeau d'herbe, deux arbres, parfois une cascade.
static func islets(parent: Node3D, r0: float, r1: float, y0: float, y1: float, count: int, seed: int, top := Color(0.45, 0.78, 0.42), rock := Color(0.6, 0.52, 0.48)) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var b := Builder.new()
	for k in count:
		var a := (float(k) + rng.randf_range(-0.3, 0.3)) * TAU / float(count)
		var d := rng.randf_range(r0, r1)
		var c := Vector3(cos(a) * d, rng.randf_range(y0, y1), sin(a) * d)
		var s := rng.randf_range(4.0, 9.0)
		b.cylinder(s, s * 0.12, s * 1.7, c + Vector3(0, -s * 0.85, 0), rock, Basis(Vector3.UP, rng.randf()), 9)
		b.cylinder(s * 1.04, s, s * 0.22, c + Vector3(0, s * 0.11, 0), top, Basis(Vector3.UP, rng.randf()), 9)
		for t in rng.randi_range(1, 3):
			var tp := c + Vector3(rng.randf_range(-0.5, 0.5) * s, s * 0.22, rng.randf_range(-0.5, 0.5) * s)
			var ts := s * rng.randf_range(0.18, 0.3)
			b.cylinder(ts * 0.12, ts * 0.16, ts * 1.2, tp + Vector3(0, ts * 0.6, 0), Color(0.5, 0.34, 0.22), Basis(), 5)
			b.sphere(ts * 0.6, tp + Vector3(0, ts * 1.5, 0), top.darkened(0.25), Vector3(1, 1.1, 1), Basis(), 7)
		if rng.randf() < 0.4:
			var side := Vector3(cos(a + PI), 0, sin(a + PI)) * s * 0.95
			b.box(Vector3(s * 0.25, s * 2.2, 0.3), c + side + Vector3(0, -s * 1.0, 0), Color(0.75, 0.9, 1.0), false, Basis(Vector3.UP, -a))
	var mi := b.build(parent, Toon.vertex_color(), "Ilots")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Sommets enneigés qui sortent de la mer de nuages.
static func peaks(parent: Node3D, r0: float, r1: float, y: float, count: int, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var b := Builder.new()
	for k in count:
		var a := (float(k) + rng.randf_range(-0.35, 0.35)) * TAU / float(count)
		var d := rng.randf_range(r0, r1)
		var c := Vector3(cos(a) * d, y, sin(a) * d)
		var hh := rng.randf_range(40.0, 85.0)
		var rr := hh * rng.randf_range(0.45, 0.7)
		var rock := Color(0.55, 0.55, 0.62).darkened(rng.randf_range(0.0, 0.15))
		b.cylinder(0.0, rr, hh, c + Vector3(0, hh * 0.5, 0), rock, Basis(Vector3.UP, rng.randf()), 8)
		b.cylinder(0.0, rr * 0.42, hh * 0.42, c + Vector3(0, hh * 0.79 + 0.3, 0), Color(0.97, 0.98, 1.0), Basis(Vector3.UP, rng.randf()), 8)
		if rng.randf() < 0.6:
			var c2 := c + Vector3(rng.randf_range(-1, 1) * rr * 0.6, 0, rng.randf_range(-1, 1) * rr * 0.6)
			var h2 := hh * 0.6
			b.cylinder(0.0, rr * 0.6, h2, c2 + Vector3(0, h2 * 0.5, 0), rock.lightened(0.05), Basis(Vector3.UP, rng.randf()), 7)
			b.cylinder(0.0, rr * 0.25, h2 * 0.42, c2 + Vector3(0, h2 * 0.79 + 0.2, 0), Color(0.97, 0.98, 1.0), Basis(), 7)
	var mi := b.build(parent, Toon.vertex_color(), "Sommets")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
