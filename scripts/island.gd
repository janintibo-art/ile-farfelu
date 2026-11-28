extends Node3D
## L'île : relief généré (plage, prairie, colline), mer animée et collisions.
## La fonction height() sert aussi à poser les objets au sol.

const Toon := preload("res://scripts/toon.gd")
const WATER_SHADER := preload("res://shaders/water.gdshader")

const R := 52.0                            # rayon moyen de l'île
const HOUSE_POS := Vector2(0.0, -12.0)     # (x, z) de la maison
const HOUSE_H := 2.6                       # hauteur du terrain aplani sous la maison
const SPAWN := Vector2(0.0, 12.0)          # point de départ
const HILL := Vector2(-26.0, 4.0)          # la colline
const SHOP_POS := Vector2(20.0, 1.0)       # la Boutique Kawaii
const SHOP_H := 2.5
const PATH_FORK := Vector2(0.0, 6.0)       # le chemin de la boutique part d'ici
const GATE_POS := Vector2(-17.0, 19.0)     # l'entrée du Donjon des Boulettes
const GATE_H := 3.0
const PIER_ANGLE := 0.55                   # direction du ponton de pêche (radians)
const BEACH := Vector2(0.0, 44.0)          # Plage des Bagages Perdus (prologue)
const BRIDGE_X := 0.0                      # le pont cassé sur le ruisseau
const VILLAGE := Vector2(0.0, -52.0)       # Port-Biscornu : centre de la place
const VILLAGE_H := 2.3                     # hauteur du terrain aplani sous le village
const VILLAGE_RX := 27.0                   # demi-largeur (x) de la plate-forme du village
const VILLAGE_RZ := 15.0                   # demi-profondeur (z)

static var _pier_base := Vector2.INF

const SIZE := 200.0
const RES := 300

static var _noise: FastNoiseLite
static var _grid := PackedFloat32Array()   # v46 : hauteurs du maillage (lecture rapide)
static var _gn := 0
static var _gstep := 1.0
static var _shore_bytes := PackedByteArray()

const UNDER := -0.6          # en dessous : invisible sous l'eau opaque
const BLOCK := 4             # taille des gros carreaux sous l'eau (en petits carreaux)
const CACHE_PATH := "user://cache/relief.bin"
const CACHE_VERSION := 2     # à augmenter si on change la façon de construire le maillage (v47 : colline verte)
const SHORE_N := 192


static func noise() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 1234
		_noise.frequency = 0.02
	return _noise


static func height(x: float, z: float) -> float:
	var n := noise()
	var p := Vector2(x, z)
	var r := p.length()
	var ang := atan2(z, x)
	var edge := R + n.get_noise_2d(cos(ang) * 60.0, sin(ang) * 60.0) * 12.0
	# La plage du sud est plus large (Plage des Bagages Perdus)
	var da := wrapf(ang - PI * 0.5, -PI, PI)
	edge += 10.0 * exp(-da * da / 0.25)
	# Le nord s'allonge : une presqu'île pour Port-Biscornu
	var dn := wrapf(ang + PI * 0.5, -PI, PI)
	edge += 26.0 * exp(-dn * dn / 0.30)
	var t := r / edge
	var h := 3.0 * (1.0 - smoothstep(0.45, 1.0, t)) - 1.4 * smoothstep(0.85, 1.3, t) - 4.0 * smoothstep(1.2, 1.8, t) - 0.3
	var inland := 1.0 - smoothstep(0.5, 0.8, t)
	h += n.get_noise_2d(x * 2.0, z * 2.0) * 0.8 * inland
	h += 7.0 * exp(-p.distance_squared_to(HILL) / 160.0)
	var w := 1.0 - smoothstep(9.0, 15.0, p.distance_to(HOUSE_POS))
	h = lerpf(h, HOUSE_H, w)
	var ws := 1.0 - smoothstep(6.5, 11.0, p.distance_to(SHOP_POS))
	h = lerpf(h, SHOP_H, ws)
	var wg := 1.0 - smoothstep(5.5, 10.0, p.distance_to(GATE_POS))
	h = lerpf(h, GATE_H, wg)
	var wv := 1.0 - smoothstep(0.7, 1.15, village_d(x, z))
	h = lerpf(h, VILLAGE_H, wv)
	# Le ruisseau qui coupe la route de la plage
	var dc := absf(z - creek_z(x))
	if dc < 4.2:
		h = minf(h, lerpf(-0.9, h, smoothstep(1.0, 4.0, dc)))
	return h


## v46 : hauteur lue dans le maillage déjà calculé (10 fois plus rapide, et pile sur
## le sol dessiné). Sert aux choses qui bougent (animaux, sons...). Les placements
## au chargement gardent height() pour ne pas déplacer le décor.
static func height_fast(x: float, z: float) -> float:
	if _grid.is_empty():
		return height(x, z)
	var fx := (x + SIZE * 0.5) / _gstep
	var fz := (z + SIZE * 0.5) / _gstep
	if fx < 0.0 or fz < 0.0 or fx >= RES or fz >= RES:
		return height(x, z)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var w := fz - j
	var a := j * _gn + i
	var ha: float = _grid[a]
	var hb: float = _grid[a + 1]
	var hc: float = _grid[a + _gn]
	var hd: float = _grid[a + _gn + 1]
	if u + w <= 1.0:
		return ha + (hb - ha) * u + (hc - ha) * w
	return hd + (hc - hd) * (1.0 - u) + (hb - hd) * (1.0 - w)


## Distance "elliptique" au centre du village (1.0 = bord de la plate-forme).
static func village_d(x: float, z: float) -> float:
	return sqrt(pow((x - VILLAGE.x) / VILLAGE_RX, 2.0) + pow((z - VILLAGE.y) / VILLAGE_RZ, 2.0))


## Vrai si le point est dans le village (rien d'autre n'y pousse).
static func in_village(x: float, z: float, margin := 0.0) -> bool:
	return village_d(x, z) < 1.2 + margin / 20.0


## Le ruisseau (en z) à la position x.
static func creek_z(x: float) -> float:
	return 30.0 + sin(x * 0.07) * 2.5


## Les chemins de terre (couleur + pas d'herbe dessus).
static func is_path(x: float, z: float) -> bool:
	if absf(x) < 1.6 and z > HOUSE_POS.y + 3.5 and z < BEACH.y - 2.0:
		return true
	if _seg_dist(Vector2(x, z), PATH_FORK, shop_front()) < 1.3:
		return true
	if _seg_dist(Vector2(x, z), SPAWN + Vector2(-1.5, 0.0), gate_front()) < 1.3:
		return true
	# La route du village : de la maison jusqu'à l'entrée de Port-Biscornu
	var road := [Vector2(3.0, -4.0), Vector2(8.5, -12.0), Vector2(7.0, -26.0), Vector2(1.0, -36.0), Vector2(0.0, -40.0)]
	for k in road.size() - 1:
		if _seg_dist(Vector2(x, z), road[k], road[k + 1]) < 1.5:
			return true
	if village_d(x, z) < 0.95:
		return true
	return false


## Direction vers laquelle l'entrée du donjon regarde (vers le départ).
static func gate_dir() -> Vector2:
	return (SPAWN - GATE_POS).normalized()


static func gate_front() -> Vector2:
	return GATE_POS + gate_dir() * 3.5


## Direction vers laquelle la boutique regarde (vers le chemin principal).
static func shop_dir() -> Vector2:
	return (PATH_FORK - SHOP_POS).normalized()


static func shop_front() -> Vector2:
	return SHOP_POS + shop_dir() * 4.0


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Direction du ponton (vers le large).
static func pier_dir() -> Vector2:
	return Vector2(cos(PIER_ANGLE), sin(PIER_ANGLE))


## Point de la plage où commence le ponton (là où le sable touche l'eau).
static func pier_base() -> Vector2:
	if _pier_base != Vector2.INF:
		return _pier_base
	var d := pier_dir()
	_pier_base = d * 50.0
	for r in range(25, 80):
		var p := d * float(r)
		if height(p.x, p.y) < 0.45:
			_pier_base = p
			break
	return _pier_base


## Carte du relief (pour la mer : écume et couleur selon la profondeur).
static func shore_texture() -> ImageTexture:
	var n := 192
	var img := Image.create(n, n, false, Image.FORMAT_R8)
	for j in n:
		for k in n:
			var x := (float(k) / float(n - 1) - 0.5) * SIZE
			var z := (float(j) / float(n - 1) - 0.5) * SIZE
			var v := clampf(height(x, z) / 6.0 + 0.5, 0.0, 1.0)
			img.set_pixel(k, j, Color(v, v, v))
	return ImageTexture.create_from_image(img)


static func ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)


static func _color(h: float, x: float, z: float) -> Color:
	var sand := Color(1.0, 0.92, 0.72)
	var wet := Color(0.88, 0.74, 0.5)
	var grass_a := Color(0.42, 0.7, 0.38)
	var grass_b := Color(0.56, 0.78, 0.42)
	var rock := Color(0.62, 0.56, 0.52)
	var path := Color(0.93, 0.8, 0.6)
	if h < -0.15:
		return wet.darkened(clampf(-h * 0.08, 0.0, 0.45))
	var g := grass_a.lerp(grass_b, (noise().get_noise_2d(x * 5.0, z * 5.0) + 1.0) * 0.5)
	var c := sand.lerp(g, smoothstep(0.7, 1.2, h))
	# v47 : la colline reste verte, avec des affleurements de roche (avant : un gros
	# chapeau de terre brune uni au-dessus de 6 m)
	c = c.lerp(rock, rockiness(x, z, h))
	c = c.lerp(Color(0.5, 0.74, 0.4), smoothstep(6.0, 9.0, h) * 0.35 * (1.0 - rockiness(x, z, h)))
	if is_path(x, z) and h > 0.0:
		c = path
	# Pavés du village (damier discret) avec bord d'herbe
	var vd := village_d(x, z)
	if vd < 1.0 and h > 0.5:
		var pave := Color(0.86, 0.82, 0.8) if (int(floor(x * 0.8)) + int(floor(z * 0.8))) % 2 == 0 else Color(0.8, 0.76, 0.75)
		c = c.lerp(pave, 1.0 - smoothstep(0.78, 1.0, vd))
	# Petites variations dans le sable (rides laissées par le vent)
	if h < 1.0:
		c = c.darkened(0.04 * (sin(x * 1.3 + z * 0.4) * 0.5 + 0.5))
	# Berges du ruisseau plus sombres et humides
	var dc := absf(z - creek_z(x))
	if dc < 3.0:
		c = c.lerp(Color(0.55, 0.5, 0.35), (1.0 - dc / 3.0) * 0.5)
	return c


## v47 : roche apparente sur le haut de la colline (0 = herbe, 1 = roche), par taches.
static func rockiness(x: float, z: float, h: float) -> float:
	var hill := smoothstep(5.0, 8.0, h)
	if hill <= 0.0:
		return 0.0
	var nz := noise().get_noise_2d(x * 6.0 + 300.0, z * 6.0 - 120.0)
	return hill * smoothstep(0.0, 0.25, nz) * 0.92


## v46 : le relief est calculé une seule fois, puis gardé dans un fichier cache
## (user://cache/relief.bin). Les parties sous la mer (invisibles, l'eau est opaque)
## sont dessinées en gros carreaux au lieu de petits : 3 fois moins de triangles.
func build() -> void:
	var data := _load_cache()
	if data.is_empty():
		data = _generate()
		_save_cache(data)
	_grid = data["heights"]
	_gn = RES + 1
	_gstep = SIZE / RES
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = data["verts"]
	arrays[Mesh.ARRAY_NORMAL] = data["normals"]
	arrays[Mesh.ARRAY_COLOR] = data["colors"]
	arrays[Mesh.ARRAY_INDEX] = data["index"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = mesh
	mi.material_override = Toon.terrain()
	add_child(mi)

	var body := StaticBody3D.new()
	body.name = "TerrainCollision"
	add_child(body)
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	_shore_bytes = data["shore"]

	# La mer
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	pm.subdivide_width = 90
	pm.subdivide_depth = 90
	sea.mesh = pm
	var wm := ShaderMaterial.new()
	wm.shader = WATER_SHADER
	wm.set_shader_parameter("shore_map", _shore_tex())
	wm.set_shader_parameter("map_size", SIZE)
	sea.material_override = wm
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)



# --- v46 : fabrication du relief (une seule fois) et cache ---------------------------------------

## Empreinte du relief : si height() ou _color() changent un jour, le cache est refait.
static func _cache_key() -> String:
	var arr := [CACHE_VERSION, RES, SIZE, SHORE_N]
	for k in 48:
		var x := -95.0 + fmod(k * 37.3, 190.0)
		var z := -95.0 + fmod(k * 53.7, 190.0)
		var h := height(x, z)
		arr.append(snappedf(h, 0.0001))
		arr.append(_color(h, x, z).to_html())
	return str(arr.hash())


func _load_cache() -> Dictionary:
	if not FileAccess.file_exists(CACHE_PATH):
		return {}
	var f := FileAccess.open(CACHE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var d = f.get_var()
	f.close()
	if not (d is Dictionary) or d.get("key", "") != _cache_key():
		return {}
	for k in ["verts", "normals", "colors", "index", "heights", "shore"]:
		if not d.has(k):
			return {}
	if d["heights"].size() != (RES + 1) * (RES + 1):
		return {}
	return d


func _save_cache(d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute("user://cache")
	var f := FileAccess.open(CACHE_PATH, FileAccess.WRITE)
	if f == null:
		return
	d["key"] = _cache_key()
	f.store_var(d)
	f.close()


func _generate() -> Dictionary:
	var n := RES + 1
	var step := SIZE / RES
	var half := SIZE * 0.5
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	var colors := PackedColorArray()
	colors.resize(n * n)
	for j in n:
		var z := -half + j * step
		for i in n:
			var x := -half + i * step
			var h := height(x, z)
			heights[j * n + i] = h
			colors[j * n + i] = _color(h, x, z)
	# normales par différences (comme generate_normals, en bien plus rapide)
	var normals := PackedVector3Array()
	normals.resize(n * n)
	for j in n:
		for i in n:
			var hl: float = heights[j * n + maxi(i - 1, 0)]
			var hr: float = heights[j * n + mini(i + 1, n - 1)]
			var hu: float = heights[maxi(j - 1, 0) * n + i]
			var hd: float = heights[mini(j + 1, n - 1) * n + i]
			normals[j * n + i] = Vector3(hl - hr, 2.0 * step, hu - hd).normalized()
	# Les gros carreaux : ceux dont tout le sol est bien sous l'eau
	var nb := RES / BLOCK
	var under := PackedByteArray()
	under.resize(nb * nb)
	for bj in nb:
		for bi in nb:
			var all_under := 1
			for j in range(bj * BLOCK, bj * BLOCK + BLOCK + 1):
				for i in range(bi * BLOCK, bi * BLOCK + BLOCK + 1):
					if heights[j * n + i] >= UNDER:
						all_under = 0
						break
				if all_under == 0:
					break
			under[bj * nb + bi] = all_under
	var idx := PackedInt32Array()
	for bj in nb:
		for bi in nb:
			var i0 := bi * BLOCK
			var j0 := bj * BLOCK
			if under[bj * nb + bi] == 0:
				for j in range(j0, j0 + BLOCK):
					for i in range(i0, i0 + BLOCK):
						var a := j * n + i
						idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
				continue
			# éventail autour du centre ; on garde les sommets intermédiaires des bords
			# voisins d'un carreau fin (pas de fente entre les deux)
			var c := (j0 + BLOCK / 2) * n + (i0 + BLOCK / 2)
			var ring := PackedInt32Array()
			var fine_n := bj == 0 or under[(bj - 1) * nb + bi] == 0
			var fine_e := bi == nb - 1 or under[bj * nb + bi + 1] == 0
			var fine_s := bj == nb - 1 or under[(bj + 1) * nb + bi] == 0
			var fine_w := bi == 0 or under[bj * nb + bi - 1] == 0
			for k in BLOCK:
				if k == 0 or fine_n:
					ring.append(j0 * n + i0 + k)
			for k in BLOCK:
				if k == 0 or fine_e:
					ring.append((j0 + k) * n + i0 + BLOCK)
			for k in BLOCK:
				if k == 0 or fine_s:
					ring.append((j0 + BLOCK) * n + i0 + BLOCK - k)
			for k in BLOCK:
				if k == 0 or fine_w:
					ring.append((j0 + BLOCK - k) * n + i0)
			for k in ring.size():
				idx.append_array([c, ring[k], ring[(k + 1) % ring.size()]])
	# On ne garde que les sommets utilisés
	var remap := PackedInt32Array()
	remap.resize(n * n)
	remap.fill(-1)
	var verts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	for k in idx.size():
		var vtx: int = idx[k]
		if remap[vtx] < 0:
			remap[vtx] = verts.size()
			verts.append(Vector3(-half + (vtx % n) * step, heights[vtx], -half + (vtx / n) * step))
			nrm.append(normals[vtx])
			col.append(colors[vtx])
		idx[k] = remap[vtx]
	# Carte du relief pour la mer (lue dans la grille)
	_grid = heights
	_gn = n
	_gstep = step
	var shore := PackedByteArray()
	shore.resize(SHORE_N * SHORE_N)
	for j in SHORE_N:
		for k in SHORE_N:
			var x := (float(k) / float(SHORE_N - 1) - 0.5) * SIZE
			var z := (float(j) / float(SHORE_N - 1) - 0.5) * SIZE
			var v := clampf(height_fast(x, z) / 6.0 + 0.5, 0.0, 1.0)
			shore[j * SHORE_N + k] = int(round(v * 255.0))
	return {"verts": verts, "normals": nrm, "colors": col, "index": idx, "heights": heights, "shore": shore}


static func _shore_tex() -> ImageTexture:
	if _shore_bytes.size() != SHORE_N * SHORE_N:
		return shore_texture()
	var img := Image.create_from_data(SHORE_N, SHORE_N, false, Image.FORMAT_R8, _shore_bytes)
	return ImageTexture.create_from_image(img)
