extends Node3D
## Un perso chibi (grosse tête, petit corps) construit en formes simples,
## avec contour noir, grands yeux anime, clignements, marche et bulle de
## dialogue. Regarde vers -Z.

const Toon := preload("res://scripts/toon.gd")
const Builder := preload("res://scripts/builder.gd")
const Hats := preload("res://scripts/hats.gd")
const Save := preload("res://scripts/save.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Fx := preload("res://scripts/fx.gd")
const Lod := preload("res://scripts/lod.gd")

const HEAD_C := Vector3(0.0, 0.29, 0.0)   # centre de la tête, relatif au cou
const OUTLINE := 0.011

var def: Dictionary = {}
var walk := 0.0      # 0 = immobile, 1 = marche franche (réglé par le propriétaire)
var panic := false   # affiche la goutte de sueur

var body_root: Node3D
var head: Node3D
var eyes: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var sweat: Node3D
var ring: MeshInstance3D
var bubble: Label3D
var hat_node: Node3D
var big_head := false
var body_scale := 1.0     # Nina est plus petite que les autres
var arm_r_offset := 0.0   # pour faire des gestes (guitare, check...)

## v46 : niveau de détail (réglé par lod.gd) : 0 = proche (animé, contour),
## 1 = moyen (un seul maillage fusionné, sans contour), 2 = loin (caché).
var lod := 0
var lod_mesh: MeshInstance3D
var _blob: MeshInstance3D

var _phase := 0.0
var _t := 0.0
var _blink := 2.0
var _bubble_left := 0.0


func _ready() -> void:
	Lod.add_chibi(self)


func setup(d: Dictionary) -> void:
	def = d
	for c in get_children():
		remove_child(c)
		c.queue_free()
	hat_node = null
	lod_mesh = null
	_blob = null
	lod = 0
	_build()


func say(txt: String, duration := 3.5) -> void:
	if bubble == null:
		return
	bubble.text = txt
	bubble.visible = true
	_bubble_left = duration
	set_process(true)
	Sfx.talk(self, txt)


func set_bubble_style(pixel: float, width: float, height: float) -> void:
	bubble.pixel_size = pixel
	bubble.width = width
	bubble.position.y = height


## Reconstruit le chapeau (lu dans la sauvegarde, lié au nom du perso).
func refresh_hat() -> void:
	_drop_lod_mesh()
	if hat_node:
		head.remove_child(hat_node)
		hat_node.queue_free()
		hat_node = null
	var id: String = Save.hats.get(def.get("name", ""), "")
	if id == "":
		return
	hat_node = Node3D.new()
	hat_node.name = "Hat"
	head.add_child(hat_node)
	var hb := Builder.new()
	var top_y := 0.36 if def["hair_style"] == "spiky" else 0.33
	Hats.add(hb, id, HEAD_C + Vector3(0, top_y, 0.02))
	hb.build(hat_node, Toon.vertex_color(OUTLINE), "HatMesh")
	if lod == 1:
		_make_lod_mesh()
		lod_mesh.visible = true


func set_targeted(on: bool) -> void:
	if ring:
		ring.visible = on


func pop() -> void:
	scale = Vector3(1.3, 0.7, 1.3)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------------------

func _build() -> void:
	var mat := Toon.vertex_color(OUTLINE)
	body_root = Node3D.new()
	body_root.name = "Body"
	add_child(body_root)
	body_scale = float(def.get("scale", 1.0))
	body_root.scale = Vector3.ONE * body_scale
	_blob = Fx.blob(self, 0.85 * body_scale)

	# Jambes
	leg_l = _leg(-0.09, mat)
	leg_r = _leg(0.09, mat)

	# Torse (+ jupe, queue ou poche selon le perso)
	var tb := Builder.new()
	tb.capsule(0.17, 0.44, Vector3(0, 0.56, 0), def["shirt"], Basis(), Vector3(1.0, 1.0, 0.85))
	tb.cylinder(0.05, 0.06, 0.08, Vector3(0, 0.74, 0), def["skin"])
	match def["hair_style"]:
		"buns":
			tb.cylinder(0.15, 0.27, 0.22, Vector3(0, 0.44, 0), def["shirt"].darkened(0.08))
			tb.capsule(0.035, 0.28, Vector3(0, 0.46, 0.2), def["hair"], Basis(Vector3.RIGHT, 0.9))
			tb.capsule(0.035, 0.22, Vector3(0, 0.62, 0.3), def["hair"], Basis(Vector3.RIGHT, -0.3))
			tb.sphere(0.045, Vector3(0, 0.74, 0.3), def["accent"])
		"wet":
			if def.get("towel", false):
				tb.cylinder(0.2, 0.26, 0.26, Vector3(0, 0.44, 0), Color.WHITE)
				for k in 3:
					tb.cylinder(0.205 + k * 0.015, 0.215 + k * 0.015, 0.035, Vector3(0, 0.36 + k * 0.08, 0), def["accent"])
				tb.sphere(0.06, Vector3(0.12, 0.54, -0.15), Color.WHITE)
			else:
				tb.cylinder(0.185, 0.19, 0.12, Vector3(0, 0.4, 0), Color(0.95, 0.25, 0.3))
				tb.cylinder(0.19, 0.19, 0.03, Vector3(0, 0.47, 0), Color.WHITE)
				for k in 4:
					var a := k * TAU / 4.0 + 0.4
					tb.sphere(0.022, Vector3(cos(a) * 0.19, 0.4, sin(a) * 0.19), Color(1.0, 0.85, 0.9), Vector3(1, 1, 0.5))
			tb.sphere(0.025, Vector3(-0.07, 0.65, -0.16), def["skin"].darkened(0.3), Vector3(1, 0.6, 0.4))
			tb.sphere(0.025, Vector3(0.07, 0.65, -0.16), def["skin"].darkened(0.3), Vector3(1, 0.6, 0.4))
		"fisher":
			# Gilet de pêche plein de poches
			tb.capsule(0.175, 0.3, Vector3(0, 0.6, 0), def["accent"], Basis(), Vector3(1.03, 1.0, 0.9))
			for sx in [-1.0, 1.0]:
				tb.box(Vector3(0.08, 0.07, 0.03), Vector3(sx * 0.08, 0.55, -0.155), def["accent"].darkened(0.2), false)
			tb.box(Vector3(0.1, 0.34, 0.02), Vector3(0, 0.58, -0.15), def["shirt"], false)
		"mohawk":
			for sx in [-1.0, 1.0]:
				for k in 3:
					tb.spike(0.025, 0.07, Vector3(sx * (0.12 + k * 0.03), 0.72 - k * 0.02, 0.02), Vector3(sx * 0.6, 1.0, 0.0), def["accent"])
			for k in 5:
				tb.torus(0.012, 0.02, Vector3(-0.1 + k * 0.045, 0.45 + absf(k - 2) * 0.012, -0.15), def["accent"], Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.FORWARD, k * 0.9))
			tb.box(Vector3(0.1, 0.1, 0.02), Vector3(0.06, 0.6, -0.155), Color(0.95, 0.2, 0.7), false, Basis(Vector3.FORWARD, 0.3))
			tb.cylinder(0.175, 0.175, 0.05, Vector3(0, 0.42, 0), Color(0.1, 0.1, 0.1))
		"ponytail":
			tb.cylinder(0.15, 0.26, 0.22, Vector3(0, 0.44, 0), def["shirt"].darkened(0.1))
			tb.box(Vector3(0.22, 0.3, 0.02), Vector3(0, 0.5, -0.158), Color.WHITE, false)
			tb.box(Vector3(0.1, 0.06, 0.012), Vector3(0, 0.46, -0.17), def["accent"], false)
			tb.box(Vector3(0.3, 0.025, 0.2), Vector3(0, 0.66, -0.06), Color.WHITE, false)
		"innkeeper":
			# Tablier d'aubergiste
			tb.box(Vector3(0.26, 0.34, 0.02), Vector3(0, 0.5, -0.155), Color.WHITE, false)
			tb.box(Vector3(0.05, 0.3, 0.02), Vector3(-0.07, 0.72, -0.14), Color.WHITE, false)
			tb.box(Vector3(0.05, 0.3, 0.02), Vector3(0.07, 0.72, -0.14), Color.WHITE, false)
			tb.box(Vector3(0.2, 0.05, 0.02), Vector3(0, 0.42, -0.165), def["accent"], false)
			tb.cylinder(0.175, 0.175, 0.05, Vector3(0, 0.38, 0), def["accent"].darkened(0.3))
		"merchant":
			# Gros sac à dos plein de trucs + écharpe
			tb.box(Vector3(0.3, 0.34, 0.16), Vector3(0, 0.56, 0.2), def["accent"], false)
			tb.sphere(0.08, Vector3(0.12, 0.76, 0.22), Color(0.9, 0.5, 0.3))
			tb.box(Vector3(0.08, 0.2, 0.08), Vector3(-0.1, 0.8, 0.2), Color(0.5, 0.7, 0.9), false, Basis(Vector3.FORWARD, 0.3))
			tb.cylinder(0.16, 0.18, 0.09, Vector3(0, 0.72, 0), Color(0.95, 0.4, 0.25))
			tb.box(Vector3(0.07, 0.25, 0.025), Vector3(0.1, 0.58, -0.16), Color(0.95, 0.4, 0.25), false)
			tb.cylinder(0.175, 0.175, 0.05, Vector3(0, 0.42, 0), Color(0.3, 0.22, 0.2))
		"kid":
			# Petite robe à bretelles
			tb.cylinder(0.16, 0.3, 0.26, Vector3(0, 0.42, 0), def["accent"])
			tb.cylinder(0.3, 0.3, 0.025, Vector3(0, 0.3, 0), def["accent"].lightened(0.3))
			tb.box(Vector3(0.1, 0.12, 0.02), Vector3(0, 0.52, -0.16), Color.WHITE, false)
		"mayor":
			# Gilet et grande écharpe tricolore de maire
			tb.box(Vector3(0.1, 0.4, 0.02), Vector3(0, 0.55, -0.155), def["accent"].darkened(0.1), false)
			tb.box(Vector3(0.07, 0.5, 0.03), Vector3(0.05, 0.6, -0.16), Color(0.3, 0.45, 0.95), false, Basis(Vector3.FORWARD, -0.7))
			tb.box(Vector3(0.07, 0.5, 0.03), Vector3(0.0, 0.6, -0.162), Color.WHITE, false, Basis(Vector3.FORWARD, -0.7))
			tb.box(Vector3(0.07, 0.5, 0.03), Vector3(-0.05, 0.6, -0.164), Color(0.95, 0.3, 0.3), false, Basis(Vector3.FORWARD, -0.7))
			tb.cylinder(0.175, 0.19, 0.06, Vector3(0, 0.4, 0), Color(0.22, 0.2, 0.28))
		"messy":
			tb.box(Vector3(0.2, 0.09, 0.03), Vector3(0, 0.5, -0.155), def["shirt"].darkened(0.15), false)
			tb.sphere(0.13, Vector3(0, 0.73, 0.12), def["shirt"].darkened(0.1), Vector3(1.2, 0.7, 0.8))
		_:
			tb.cylinder(0.175, 0.175, 0.05, Vector3(0, 0.42, 0), Color(0.35, 0.22, 0.12))
			tb.box(Vector3(0.06, 0.05, 0.02), Vector3(0, 0.42, -0.155), Color(1.0, 0.85, 0.2), false)
	tb.build(body_root, mat, "Torso")

	# Bras
	arm_l = _arm(-1.0, mat)
	arm_r = _arm(1.0, mat)

	# Tête
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.72, 0)
	body_root.add_child(head)
	var hb := Builder.new()
	hb.sphere(0.3, HEAD_C, def["skin"], Vector3(1.05, 1.0, 1.0), Basis(), 18)
	_face(hb)
	_hair(hb)
	hb.build(head, mat, "HeadMesh")

	# Yeux (à part, pour pouvoir cligner)
	eyes = Node3D.new()
	eyes.name = "Eyes"
	eyes.position = HEAD_C
	head.add_child(eyes)
	var eb := Builder.new()
	for sx in [-1.0, 1.0]:
		var c := Vector3(sx * 0.105, -0.02, 0.0)
		var tilt := Basis(Vector3.UP, -sx * 0.33)
		eb.sphere(1.0, c + Vector3(0, 0, -0.272), def["eye"], Vector3(0.078, 0.105, 0.035), tilt)
		eb.sphere(1.0, c + Vector3(0, -0.01, -0.288), Color(0.08, 0.05, 0.12), Vector3(0.042, 0.064, 0.022), tilt)
		eb.sphere(1.0, c + Vector3(sx * -0.022, 0.038, -0.302), Color.WHITE, Vector3(0.026, 0.03, 0.012), tilt, 8)
		eb.sphere(1.0, c + Vector3(sx * 0.024, -0.04, -0.3), Color.WHITE, Vector3(0.013, 0.015, 0.01), tilt, 8)
		eb.box(Vector3(0.16, 0.022, 0.03), c + Vector3(0, 0.098, -0.268), Color(0.13, 0.08, 0.17), false, Basis(Vector3.FORWARD, sx * 0.12) * tilt)
	eb.build(eyes, Toon.vertex_color(), "EyesMesh")

	refresh_hat()

	# Goutte de sueur (panique dans l'eau)
	sweat = Node3D.new()
	sweat.position = HEAD_C + Vector3(0.31, 0.12, -0.08)
	sweat.visible = false
	head.add_child(sweat)
	var sb := Builder.new()
	sb.sphere(0.045, Vector3.ZERO, Color(0.6, 0.85, 1.0))
	sb.spike(0.042, 0.08, Vector3(0, 0.055, 0), Vector3.UP, Color(0.6, 0.85, 1.0))
	sb.build(sweat, Toon.vertex_color(0.006), "Sweat")

	# Anneau de sélection sous les pieds
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.38
	tm.outer_radius = 0.46
	tm.rings = 32
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = Toon.unlit(Color(1.0, 0.9, 0.25))
	ring.position = Vector3(0, 0.03, 0)
	ring.scale = Vector3(1, 0.3, 1)
	ring.visible = false
	add_child(ring)

	# Bulle de dialogue
	bubble = Label3D.new()
	bubble.position = Vector3(0, 1.62, 0)
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.font_size = 64
	bubble.outline_size = 20
	bubble.outline_modulate = Color(0.13, 0.08, 0.17)
	bubble.pixel_size = 0.0032
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.width = 520.0
	bubble.visible = false
	add_child(bubble)


func _leg(x: float, mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, 0.38, 0)
	body_root.add_child(pivot)
	var b := Builder.new()
	b.capsule(0.075, 0.34, Vector3(0, -0.16, 0), def["pants"])
	b.sphere(0.08, Vector3(0, -0.33, -0.03), def["shoes"], Vector3(1.0, 0.72, 1.4))
	b.build(pivot, mat, "Leg")
	return pivot


func _arm(sx: float, mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(sx * 0.2, 0.68, 0)
	pivot.rotation.z = sx * 0.28
	body_root.add_child(pivot)
	var b := Builder.new()
	b.capsule(0.055, 0.28, Vector3(0, -0.12, 0), def["shirt"])
	b.sphere(0.065, Vector3(0, -0.29, 0), def["skin"])
	b.build(pivot, mat, "Arm")
	return pivot


func _face(b: Builder) -> void:
	var c := HEAD_C
	var ink := Color(0.13, 0.08, 0.17)
	# Joues roses
	for sx in [-1.0, 1.0]:
		b.sphere(1.0, c + Vector3(sx * 0.17, -0.085, -0.228), Color(1.0, 0.58, 0.62), Vector3(0.055, 0.028, 0.02), Basis(Vector3.UP, -sx * 0.6), 8)
	# Grande bouche ouverte qui rigole
	b.sphere(1.0, c + Vector3(0, -0.145, -0.262), Color(0.55, 0.12, 0.18), Vector3(0.07, 0.042, 0.02), Basis(), 10)
	b.sphere(1.0, c + Vector3(0, -0.16, -0.27), Color(1.0, 0.5, 0.55), Vector3(0.04, 0.02, 0.012), Basis(), 8)
	# Sourcils
	for sx in [-1.0, 1.0]:
		b.box(Vector3(0.09, 0.018, 0.02), c + Vector3(sx * 0.105, 0.13, -0.262), def["hair"].darkened(0.35), false, Basis(Vector3.FORWARD, -sx * 0.18) * Basis(Vector3.UP, -sx * 0.33))
	if def["hair_style"] == "messy" or def["hair_style"] == "mayor":
		# Grosses lunettes rondes
		for sx in [-1.0, 1.0]:
			b.torus(0.07, 0.086, c + Vector3(sx * 0.105, -0.02, -0.318), ink, Basis(Vector3.UP, -sx * 0.33) * Basis(Vector3.RIGHT, PI / 2.0))
			b.box(Vector3(0.012, 0.012, 0.2), c + Vector3(sx * 0.2, 0.0, -0.21), ink, false)
		b.box(Vector3(0.06, 0.012, 0.012), c + Vector3(0, -0.005, -0.325), ink, false)
	elif def["hair_style"] == "spiky":
		# Bandeau de ninja du dimanche
		b.torus(0.285, 0.325, c + Vector3(0, 0.13, 0.0), def["accent"], Basis(Vector3.RIGHT, -0.12) * Basis.from_scale(Vector3(1.05, 1.0, 1.0)))
		b.box(Vector3(0.05, 0.05, 0.05), c + Vector3(0, 0.12, 0.31), def["accent"].darkened(0.1), false)
		b.box(Vector3(0.045, 0.2, 0.012), c + Vector3(-0.05, 0.03, 0.34), def["accent"], false, Basis(Vector3.FORWARD, 0.4) * Basis(Vector3.RIGHT, 0.5))
		b.box(Vector3(0.045, 0.22, 0.012), c + Vector3(0.06, 0.02, 0.35), def["accent"], false, Basis(Vector3.FORWARD, -0.3) * Basis(Vector3.RIGHT, 0.6))


func _hair(b: Builder) -> void:
	var c := HEAD_C
	var col: Color = def["hair"]
	if def["hair_style"] == "wet":
		# Cheveux mouillés plaqués + gouttes, et une mèche qui pendouille
		b.sphere(0.312, c + Vector3(0, 0.07, 0.04), col, Vector3(1.05, 0.95, 1.0), Basis(), 16)
		for x in [-0.14, -0.04, 0.06, 0.15]:
			b.capsule(0.035, 0.2, c + Vector3(x, 0.14, -0.25), col, Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.FORWARD, x))
		for k in 3:
			b.sphere(0.028, c + Vector3(-0.2 + k * 0.2, 0.36 - absf(k - 1) * 0.06, -0.05), Color(0.6, 0.85, 1.0), Vector3(1, 1.4, 1))
		return
	if def["hair_style"] == "fisher":
		# Bob de pêcheur, cheveux blancs sur les côtés, grosse moustache
		var hat := Color(0.9, 0.85, 0.6)
		b.cylinder(0.25, 0.3, 0.2, c + Vector3(0, 0.24, 0.02), hat, Basis(), 16)
		b.cylinder(0.43, 0.45, 0.03, c + Vector3(0, 0.15, 0.02), hat.darkened(0.08), Basis(Vector3.RIGHT, 0.08), 18)
		b.cylinder(0.255, 0.3, 0.05, c + Vector3(0, 0.17, 0.02), Color(0.3, 0.5, 0.35), Basis(), 16)
		# Petit hameçon planté dans le bob
		b.torus(0.012, 0.02, c + Vector3(0.18, 0.28, -0.18), Color(0.8, 0.8, 0.85), Basis(Vector3.UP, 0.8))
		b.sphere(0.03, c + Vector3(0.18, 0.31, -0.2), Color(1.0, 0.4, 0.3))
		for sx in [-1.0, 1.0]:
			b.sphere(0.1, c + Vector3(sx * 0.26, 0.02, 0.06), col, Vector3(0.7, 1.0, 1.0))
			b.sphere(0.06, c + Vector3(sx * 0.055, -0.1, -0.29), col, Vector3(1.4, 0.7, 0.8))
		b.sphere(0.045, c + Vector3(0, -0.06, -0.31), def["skin"].darkened(0.1))
		return
	if def["hair_style"] == "innkeeper":
		# Crâne dégarni, touffes grises sur les côtés, énorme moustache
		b.sphere(0.305, c + Vector3(0, 0.03, 0.04), def["skin"], Vector3(1.05, 1.0, 1.0), Basis(), 16)
		for sx in [-1.0, 1.0]:
			b.sphere(0.12, c + Vector3(sx * 0.25, 0.0, 0.08), col, Vector3(0.7, 1.1, 1.0))
			b.sphere(0.07, c + Vector3(sx * 0.1, -0.1, -0.29), col, Vector3(1.6, 0.6, 0.8))
			b.spike(0.04, 0.12, c + Vector3(sx * 0.22, -0.13, -0.24), Vector3(sx, -0.4, -0.3), col)
		b.sphere(0.04, c + Vector3(0, 0.3, 0.0), col, Vector3(1.0, 0.6, 1.0))
		return
	if def["hair_style"] == "merchant":
		# Chapeau haut de forme bancal, plume, mèches folles
		var hat := Color(0.35, 0.28, 0.45)
		b.sphere(0.31, c + Vector3(0, 0.06, 0.06), col, Vector3(1.06, 0.95, 1.0), Basis(), 14)
		b.cylinder(0.4, 0.42, 0.03, c + Vector3(0.02, 0.27, 0.0), hat, Basis(Vector3.FORWARD, 0.12), 18)
		b.cylinder(0.22, 0.25, 0.3, c + Vector3(0.04, 0.42, 0.0), hat, Basis(Vector3.FORWARD, 0.12), 16)
		b.cylinder(0.225, 0.255, 0.05, c + Vector3(0.035, 0.31, 0.0), Color(0.95, 0.75, 0.2), Basis(Vector3.FORWARD, 0.12), 16)
		b.spike(0.03, 0.3, c + Vector3(0.2, 0.52, -0.05), Vector3(0.5, 1.0, 0.1), Color(0.3, 0.85, 0.7))
		for x in [-0.12, 0.0, 0.12]:
			b.sphere(1.0, c + Vector3(x, 0.14, -0.235), col, Vector3(0.07, 0.09, 0.04), Basis(Vector3.FORWARD, x * 2.0) * Basis(Vector3.RIGHT, -0.5), 8)
		b.box(Vector3(0.1, 0.02, 0.02), c + Vector3(0, -0.08, -0.31), col, false)
		return
	if def["hair_style"] == "kid":
		# Deux couettes en hauteur avec rubans
		b.sphere(0.315, c + Vector3(0, 0.06, 0.05), col, Vector3(1.06, 1.0, 1.0), Basis(), 16)
		for x in [-0.17, -0.06, 0.05, 0.15]:
			b.sphere(1.0, c + Vector3(x, 0.19, -0.228), col, Vector3(0.075, 0.1, 0.045), Basis(Vector3.FORWARD, x * 1.5) * Basis(Vector3.RIGHT, -0.5), 8)
		for sx in [-1.0, 1.0]:
			b.sphere(0.07, c + Vector3(sx * 0.22, 0.25, 0.08), def["accent"], Vector3(1.0, 0.7, 1.0), Basis(), 8)
			b.capsule(0.07, 0.36, c + Vector3(sx * 0.3, 0.0, 0.1), col, Basis(Vector3.FORWARD, sx * 0.25))
			b.sphere(0.06, c + Vector3(sx * 0.37, -0.2, 0.1), col)
		return
	if def["hair_style"] == "mayor":
		# Cheveux gris bien peignés, moustache fine, petit chapeau officiel
		b.sphere(0.312, c + Vector3(0, 0.05, 0.05), col, Vector3(1.05, 0.95, 1.0), Basis(), 16)
		b.box(Vector3(0.3, 0.025, 0.04), c + Vector3(0, 0.2, -0.24), col.darkened(0.1), false, Basis(Vector3.FORWARD, 0.18))
		b.box(Vector3(0.14, 0.025, 0.025), c + Vector3(0, -0.075, -0.305), col.darkened(0.3), false)
		b.cylinder(0.18, 0.2, 0.12, c + Vector3(0, 0.33, 0.04), Color(0.22, 0.2, 0.3), Basis(), 14)
		b.cylinder(0.26, 0.26, 0.02, c + Vector3(0, 0.27, 0.04), Color(0.22, 0.2, 0.3), Basis(), 14)
		b.cylinder(0.185, 0.205, 0.03, c + Vector3(0, 0.29, 0.04), Color(0.95, 0.75, 0.2), Basis(), 14)
		return
	if def["hair_style"] == "mohawk":
		# Côtés rasés, grande crête au milieu
		b.sphere(0.305, c + Vector3(0, 0.03, 0.03), def["skin"].darkened(0.12), Vector3(1.04, 1.0, 1.0), Basis(), 16)
		for k in 7:
			var a := -0.9 + k * 0.33
			var dir := Vector3(0, cos(a), sin(a))
			b.spike(0.065, 0.3 + (0.08 if k in [2, 3, 4] else 0.0), c + dir * 0.3, dir + Vector3(0, 0.4, 0.2), col)
		# Lunettes de soleil relevées sur le front
		for sx in [-1.0, 1.0]:
			b.box(Vector3(0.12, 0.06, 0.02), c + Vector3(sx * 0.08, 0.19, -0.25), Color(0.08, 0.08, 0.1), false, Basis(Vector3.RIGHT, -0.6))
		b.torus(0.02, 0.03, c + Vector3(-0.31, -0.02, 0.0), def["accent"], Basis(Vector3.FORWARD, PI / 2.0))
		return
	# Calotte qui couvre le haut et l'arrière du crâne
	b.sphere(0.315, c + Vector3(0, 0.06, 0.05), col, Vector3(1.06, 1.0, 1.0), Basis(), 16)
	# Mèches sur le front
	for x in [-0.16, -0.06, 0.05, 0.15]:
		b.sphere(1.0, c + Vector3(x, 0.19, -0.228), col, Vector3(0.075, 0.1, 0.045), Basis(Vector3.FORWARD, x * 1.5) * Basis(Vector3.RIGHT, -0.5), 8)
	match def["hair_style"]:
		"spiky":
			var dirs := [
				Vector3(0, 1, 0.25), Vector3(0.5, 0.9, 0.35), Vector3(-0.5, 0.9, 0.35),
				Vector3(0.85, 0.5, 0.45), Vector3(-0.85, 0.5, 0.45), Vector3(0.35, 0.55, 0.95),
				Vector3(-0.35, 0.55, 0.95), Vector3(0, 0.3, 1.0), Vector3(0.25, 1.0, -0.25),
				Vector3(-0.3, 0.95, -0.15), Vector3(0.6, 0.2, 0.8), Vector3(-0.6, 0.2, 0.8),
			]
			for d in dirs:
				var n: Vector3 = d.normalized()
				b.spike(0.1, 0.28, c + Vector3(0, 0.05, 0.05) + n * 0.29, n, col)
		"buns":
			for sx in [-1.0, 1.0]:
				b.sphere(0.12, c + Vector3(sx * 0.2, 0.28, 0.06), col)
				b.capsule(0.06, 0.36, c + Vector3(sx * 0.27, -0.1, 0.03), col, Basis(Vector3.FORWARD, sx * 0.12))
				# Oreilles de chat
				var ear := Basis(Vector3.FORWARD, -sx * 0.4)
				b.prism(Vector3(0.17, 0.2, 0.07), c + Vector3(sx * 0.14, 0.36, 0.0), col, ear)
				b.prism(Vector3(0.09, 0.11, 0.02), c + Vector3(sx * 0.14, 0.345, -0.035), Color(1.0, 0.75, 0.82), ear)
			b.sphere(0.05, c + Vector3(0.12, 0.3, -0.14), def["accent"])
		"ponytail":
			b.sphere(0.07, c + Vector3(0, 0.12, 0.33), def["accent"])
			for k in 5:
				var t := float(k)
				b.sphere(0.1 - t * 0.012, c + Vector3(sin(t * 0.9) * 0.03, 0.08 - t * 0.1, 0.4 + t * 0.03), col, Vector3.ONE, Basis(), 10)
			for sx in [-1.0, 1.0]:
				b.capsule(0.05, 0.28, c + Vector3(sx * 0.27, -0.06, -0.03), col, Basis(Vector3.FORWARD, sx * 0.1))
			# Fleur dans les cheveux
			for k in 5:
				var a := k * TAU / 5.0
				b.sphere(0.028, c + Vector3(-0.2 + cos(a) * 0.035, 0.25 + sin(a) * 0.035, -0.16), Color(1.0, 0.55, 0.7), Vector3.ONE, Basis(), 6)
			b.sphere(0.022, c + Vector3(-0.2, 0.25, -0.175), Color(1.0, 0.9, 0.3), Vector3.ONE, Basis(), 6)
		"messy":
			var bumps := [
				Vector3(0.18, 0.25, 0.1), Vector3(-0.2, 0.22, 0.12), Vector3(0.05, 0.33, 0.05),
				Vector3(-0.08, 0.3, -0.1), Vector3(0.25, 0.08, 0.15), Vector3(-0.26, 0.05, 0.14),
				Vector3(0.1, 0.18, 0.28), Vector3(-0.12, 0.15, 0.28), Vector3(0.0, 0.0, 0.33),
			]
			for p in bumps:
				b.sphere(0.11, c + p, col, Vector3.ONE, Basis(), 10)
			# Épi rebelle ("ahoge")
			b.spike(0.03, 0.2, c + Vector3(0.02, 0.44, 0.0), Vector3(0.3, 1.0, -0.2), col)
			b.spike(0.022, 0.14, c + Vector3(0.07, 0.55, -0.03), Vector3(1.0, 0.4, -0.1), col)


# ---------------------------------------------------------------------------

## Change de niveau de détail (appelé par lod.gd).
func set_lod(level: int) -> void:
	if level == lod or body_root == null:
		return
	if level == 1 and lod_mesh == null:
		_make_lod_mesh()
	lod = level
	body_root.visible = level == 0
	if lod_mesh:
		lod_mesh.visible = level == 1
	if _blob:
		_blob.visible = level < 2
	set_process(level == 0 or _bubble_left > 0.0)


func _drop_lod_mesh() -> void:
	if lod_mesh:
		lod_mesh.queue_free()
		lod_mesh = null


## Fusionne tous les morceaux du perso (dans leur pose actuelle) en un seul maillage.
func _make_lod_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inv := global_transform.affine_inverse() if is_inside_tree() else Transform3D()
	var any := false
	var stack: Array = body_root.get_children()
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and not n.visible:
			continue
		if n is MeshInstance3D and n.mesh:
			var xf: Transform3D = inv * n.global_transform if is_inside_tree() else n.transform
			for s in n.mesh.get_surface_count():
				st.append_from(n.mesh, s, xf)
				any = true
		for c in n.get_children():
			stack.append(c)
	lod_mesh = MeshInstance3D.new()
	lod_mesh.name = "LodMesh"
	if any:
		lod_mesh.mesh = st.commit()
	lod_mesh.material_override = Toon.vertex_color()
	lod_mesh.visible = false
	add_child(lod_mesh)


func _process(delta: float) -> void:
	if body_root == null:
		return
	if _bubble_left > 0.0:
		_bubble_left -= delta
		if _bubble_left <= 0.0:
			bubble.visible = false
	if lod != 0:
		# loin : pas d'animation (seule la bulle compte)
		if _bubble_left <= 0.0:
			set_process(false)
		return
	_t += delta
	_phase += delta * (3.0 + 9.0 * walk)
	var s := sin(_phase)
	leg_l.rotation.x = s * 0.75 * walk
	leg_r.rotation.x = -s * 0.75 * walk
	arm_l.rotation.x = -s * 0.9 * walk
	arm_r.rotation.x = s * 0.9 * walk + arm_r_offset
	body_root.position.y = absf(s) * 0.06 * walk
	body_root.scale = Vector3(body_scale, body_scale * (1.0 + sin(_t * 2.3) * 0.018 * (1.0 - walk)), body_scale)
	head.rotation.z = sin(_t * 1.3) * 0.07 * (1.0 - walk)
	head.rotation.x = sin(_t * 0.9) * 0.04
	var hs := 1.9 if big_head else 1.0
	head.scale = head.scale.lerp(Vector3.ONE * hs, clampf(delta * 5.0, 0.0, 1.0))

	# Clignement
	_blink -= delta
	if _blink < 0.0:
		eyes.scale.y = 0.1
		if _blink < -0.12:
			eyes.scale.y = 1.0
			_blink = randf_range(1.5, 4.5)

	sweat.visible = panic
	if panic:
		sweat.position.y = HEAD_C.y + 0.12 + absf(sin(_t * 6.0)) * 0.04

	if ring.visible:
		ring.rotation.y += delta * 2.5
