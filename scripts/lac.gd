extends Node3D
## v39 : le Lac Miroir (zone facultative, accessible dès la fin du chapitre 1).
## La surface du lac montre le « reflet » : une version de la rive où certaines choses
## n'existent pas (le pêcheur Anatole) et d'autres existent seulement là (une maison, une tour).
## La pierre aux ricochets permet d'ENTRER dans le reflet : on passe dans l'autre rive,
## et c'est la rive réelle qu'on voit alors dans l'eau.
## Trois énigmes :
##   1. Le reflet parti : le reflet d'Anatole s'est installé dans la maison du reflet.
##   2. La tour sous l'eau : allumer la lanterne de la tour du reflet.
##   3. Les trois différences : repérer, dans le reflet, ce qui n'est pas comme sur la vraie rive.

const Toon := preload("res://scripts/toon.gd")
const Builder := preload("res://scripts/builder.gd")
const Fx := preload("res://scripts/fx.gd")
const Save := preload("res://scripts/save.gd")
const Island := preload("res://scripts/island.gd")
const Characters := preload("res://scripts/characters.gd")
const Talker := preload("res://scripts/talker.gd")
const Chibi := preload("res://scripts/chibi.gd")
const Bells := preload("res://scripts/bells.gd")

const Y := 1500.0
const Y2 := 1560.0           # la rive du reflet (un monde à part, plus haut)
const LAKE := 8.0            # demi-côté du lac
const GRASS := Color(0.45, 0.75, 0.4)
const STONE := Color(0.72, 0.72, 0.78)
const WOOD := Color(0.55, 0.38, 0.25)

var v
var player
var built := false
var active := false
var busy := false
var world := 0               # 0 = vraie rive, 1 = rive du reflet
var _ret := Vector3.ZERO
var _real: Node3D
var _mirror: Node3D
var _refl_in_real: Node3D    # le reflet visible dans le lac de la vraie rive
var _refl_in_mirror: Node3D  # la vraie rive vue dans le lac du reflet
var _anatole: Talker
var _anatole_refl: Node3D    # le reflet d'Anatole (dans le lac de la vraie rive)
var _ana2: Talker            # le reflet d'Anatole, en personne, dans la maison du reflet
var _lantern_refl: Node3D
var _lantern_m: Node3D
var _chest: Node3D
var _found := {}
var _t := 0.0


func setup(p_village, p_player) -> void:
	v = p_village
	player = p_player
	visible = false


func _s(k: String) -> bool:
	return Save.story.get(k, false)


func _flag(k: String) -> void:
	Save.story[k] = true
	Save.save_game()


func _later(t: float, c: Callable) -> void:
	v.get_tree().create_timer(t).timeout.connect(c)


func _pico(t: String) -> void:
	v._pico(t)


func _text(pos: Vector3, txt: String, col := Color(1.0, 0.95, 0.75), size := 0.8, life := 4.0) -> void:
	Fx.text(v.world, pos, txt, col, size, life)


func _gain(n: int, pos: Vector3) -> void:
	Save.shells += n
	Save.save_game()
	_text(pos, "+%d coquillages" % n, Color(1.0, 0.85, 0.3), 1.0, 2.5)


func _hot(parent: Node3D, pos: Vector3, text: String, cb: Callable, cond: Callable, width := 2.2, dist := 3.2) -> void:
	v.x.hotspot(parent, pos, text, cb, func(): return active and not busy and cond.call(), width, dist)


func _label(parent: Node3D, text: String, pos: Vector3, yaw := 0.0, px := 0.006, col := Color(0.2, 0.15, 0.1)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 48
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = col
	l.rotation.y = yaw
	l.position = pos
	parent.add_child(l)
	return l


# --- Construction ------------------------------------------------------------------------------

func _build_scene() -> void:
	built = true
	_real = Node3D.new()
	_real.name = "RiveReelle"
	add_child(_real)
	_real.position = Vector3(0, Y, 0)
	_mirror = Node3D.new()
	_mirror.name = "RiveDuReflet"
	add_child(_mirror)
	_mirror.position = Vector3(0, Y2, 0)
	_ground(_real, Color(0.45, 0.75, 0.4))
	_ground(_mirror, Color(0.5, 0.72, 0.55))
	_world(_real, false, true)
	_world(_mirror, true, true)
	# les reflets : le monde « d'en face », retourné sous la surface (sans collisions)
	_refl_in_real = _reflection(_real, true)
	_refl_in_mirror = _reflection(_mirror, false)
	_puzzles()


func _ground(p: Node3D, gc: Color) -> void:
	var b := Builder.new()
	var e := 26.0
	var half := (e - LAKE) * 0.5
	b.box(Vector3(e * 2, 0.2, e - LAKE), Vector3(0, -0.1, -LAKE - half), gc, true)
	b.box(Vector3(e * 2, 0.2, e - LAKE), Vector3(0, -0.1, LAKE + half), gc, true)
	b.box(Vector3(e - LAKE, 0.2, LAKE * 2), Vector3(-LAKE - half, -0.1, 0), gc, true)
	b.box(Vector3(e - LAKE, 0.2, LAKE * 2), Vector3(LAKE + half, -0.1, 0), gc, true)
	# margelle de pierres autour du lac
	for k in 4:
		var s := -1.0 if k % 2 == 0 else 1.0
		if k < 2:
			b.box(Vector3(LAKE * 2 + 0.6, 0.14, 0.3), Vector3(0, 0.07, s * (LAKE + 0.15)), STONE, false)
		else:
			b.box(Vector3(0.3, 0.14, LAKE * 2), Vector3(s * (LAKE + 0.15), 0.07, 0), STONE, false)
	# barrières au bord du monde
	for k in 4:
		var s := -1.0 if k % 2 == 0 else 1.0
		if k < 2:
			b.box(Vector3(e * 2, 0.9, 0.2), Vector3(0, 0.45, s * e), WOOD, true)
		else:
			b.box(Vector3(0.2, 0.9, e * 2), Vector3(s * e, 0.45, 0), WOOD, true)
	b.build(p, Toon.vertex_color(0.01), "Sol")
	# l'eau : on peut marcher dessus tant elle est calme
	var w := MeshInstance3D.new()
	w.name = "Eau"
	var pm := PlaneMesh.new()
	pm.size = Vector2(LAKE * 2, LAKE * 2)
	w.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.5, 0.72, 0.95, 0.25)
	w.material_override = mat
	w.position = Vector3(0, -0.01, 0)
	p.add_child(w)
	var body := StaticBody3D.new()
	body.name = "SurfaceDure"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(LAKE * 2, 0.4, LAKE * 2)
	cs.shape = bs
	cs.position = Vector3(0, -0.2, 0)
	body.add_child(cs)
	p.add_child(body)


## Le décor d'une rive. mirror = rive du reflet. solid = avec collisions (faux dans les reflets).
func _world(p: Node3D, mirror: bool, solid: bool) -> void:
	var b := Builder.new()
	# arbres tout autour
	var trees := [Vector2(-14, -14), Vector2(-17, 4), Vector2(15, -15), Vector2(18, 2), Vector2(-15, 16), Vector2(16, 16), Vector2(-4, -17), Vector2(6, -18)]
	for t in trees:
		b.cylinder(0.22, 0.3, 2.4, Vector3(t.x, 1.2, t.y), WOOD, Basis(), 7)
		b.sphere(1.5, Vector3(t.x, 3.2, t.y), Color(0.35, 0.68, 0.38) if not mirror else Color(0.38, 0.66, 0.48), Vector3(1, 0.9, 1), Basis(), 9)
		if solid:
			b.box(Vector3(0.5, 2.4, 0.5), Vector3(t.x, 1.2, t.y), WOOD, true)
	# panneau
	b.box(Vector3(0.1, 1.4, 0.1), Vector3(-10, 0.7, 11), WOOD, false)
	b.box(Vector3(1.8, 0.7, 0.08), Vector3(-10, 1.4, 11), Color(0.92, 0.85, 0.7), false)
	# banc (identique des deux côtés)
	b.box(Vector3(1.6, 0.08, 0.5), Vector3(-11, 0.45, 3), WOOD, solid)
	b.box(Vector3(0.08, 0.45, 0.4), Vector3(-11.7, 0.22, 3), WOOD, false)
	b.box(Vector3(0.08, 0.45, 0.4), Vector3(-10.3, 0.22, 3), WOOD, false)
	# réverbère (identique)
	b.box(Vector3(0.1, 2.6, 0.1), Vector3(11, 1.3, 10), Color(0.25, 0.25, 0.3), false)
	b.sphere(0.25, Vector3(11, 2.7, 10), Color(1.0, 0.92, 0.6), Vector3.ONE, Basis(), 8)
	# gros rocher (identique)
	b.sphere(0.9, Vector3(6, 0.4, -10.5), STONE, Vector3(1.3, 0.8, 1.0), Basis(), 8)
	# statue du poisson : regarde le lac d'un côté, la forêt de l'autre
	b.box(Vector3(0.9, 0.8, 0.9), Vector3(10.5, 0.4, -4), STONE, solid)
	var fyaw := 0.0 if not mirror else PI
	var fb := Basis(Vector3.UP, fyaw + PI * 0.5)
	b.sphere(0.45, Vector3(10.5, 1.3, -4), Color(0.75, 0.75, 0.82), Vector3(1.4, 0.8, 0.6), fb, 8)
	b.box(Vector3(0.1, 0.5, 0.4), Vector3(10.5, 1.3, -4) + fb * Vector3(0.65, 0, 0), Color(0.7, 0.7, 0.78), false, fb)
	b.sphere(0.07, Vector3(10.5, 1.4, -4) + fb * Vector3(-0.42, 0, 0.18), Color(0.1, 0.1, 0.15), Vector3.ONE, Basis(), 6)
	# parterre de fleurs : rouges / bleues
	var fc := Color(0.95, 0.25, 0.3) if not mirror else Color(0.3, 0.45, 1.0)
	for k in 6:
		var fx := 8.4 + (k % 3) * 0.6
		var fz := 6.0 + (k / 3) * 0.6
		b.cylinder(0.02, 0.02, 0.4, Vector3(fx, 0.2, fz), Color(0.3, 0.6, 0.3), Basis(), 5)
		b.sphere(0.13, Vector3(fx, 0.45, fz), fc, Vector3.ONE, Basis(), 6)
	b.box(Vector3(2.0, 0.1, 1.4), Vector3(9.0, 0.05, 6.3), Color(0.45, 0.32, 0.22), false)
	# pierre aux ricochets
	b.sphere(0.6, Vector3(4, 0.25, 9.6), Color(0.6, 0.65, 0.75), Vector3(1.4, 0.5, 1.0), Basis(), 9)
	if not mirror:
		# la souche (là où, dans le reflet, il y a une tour)
		b.cylinder(0.7, 0.8, 0.6, Vector3(0, 0.3, -11.5), WOOD, Basis(), 10)
	else:
		# la maison qui n'existe que dans le reflet
		b.box(Vector3(4.0, 2.6, 3.6), Vector3(-12, 1.3, -6), Color(0.95, 0.88, 0.95), false)
		b.prism(Vector3(4.6, 1.4, 4.2), Vector3(-12, 3.3, -6), Color(0.45, 0.55, 0.95))
		b.box(Vector3(0.9, 1.6, 0.08), Vector3(-10.2, 0.8, -6) , Color(0.5, 0.3, 0.45), false, Basis(Vector3.UP, PI * 0.5))
		if solid:
			b.box(Vector3(4.0, 2.6, 0.2), Vector3(-12, 1.3, -7.8), Color(0.95, 0.88, 0.95), true)
			b.box(Vector3(4.0, 2.6, 0.2), Vector3(-12, 1.3, -4.2), Color(0.95, 0.88, 0.95), true)
			b.box(Vector3(0.2, 2.6, 3.6), Vector3(-14, 1.3, -6), Color(0.95, 0.88, 0.95), true)
		# la tour
		b.cylinder(1.1, 1.3, 9.0, Vector3(0, 4.5, -11.5), Color(0.82, 0.8, 0.9), Basis(), 12)
		b.cylinder(1.5, 1.5, 0.3, Vector3(0, 9.1, -11.5), Color(0.6, 0.58, 0.7), Basis(), 12)
		b.box(Vector3(0.8, 1.4, 0.1), Vector3(0, 0.7, -10.25), Color(0.4, 0.3, 0.45), false)
		if solid:
			b.box(Vector3(2.0, 9.0, 2.0), Vector3(0, 4.5, -11.5), STONE, true)
	b.build(p, Toon.vertex_color(0.01), "Decor")
	_label(p, "LAC MIROIR" if not mirror else "RIORIM CAL", Vector3(-10, 1.45, 11.05), 0.0, 0.0075)
	_label(p, "\n« Ne pas déranger le reflet »" if not mirror else "\n« Ne pas déranger le vrai »", Vector3(-10, 1.25, 11.05), 0.0, 0.0034)
	# la lanterne en haut de la tour (éteinte tant qu'on ne l'a pas allumée)
	if mirror:
		var ln := Node3D.new()
		ln.name = "Lanterne"
		p.add_child(ln)
		ln.position = Vector3(0, 9.7, -11.5)
		var lb := Builder.new()
		lb.sphere(0.45, Vector3.ZERO, Color(1.0, 0.85, 0.35), Vector3.ONE, Basis(), 10)
		lb.build(ln, Toon.unlit(Color(1.0, 0.9, 0.45)), "Flamme")
		var ol := OmniLight3D.new()
		ol.light_color = Color(1.0, 0.85, 0.5)
		ol.light_energy = 2.0
		ol.omni_range = 9.0
		ln.add_child(ol)
		ln.visible = _s("lac_tour")
		if solid:
			_lantern_m = ln
		else:
			_lantern_refl = ln


## Le reflet d'une rive, posé sous l'eau de l'autre rive (retourné, sans collisions).
func _reflection(p: Node3D, show_mirror: bool) -> Node3D:
	var r := Node3D.new()
	r.name = "Reflet"
	p.add_child(r)
	r.position = Vector3(0, -0.04, 0)
	r.scale = Vector3(1, -1, 1)
	_world(r, show_mirror, false)
	# un ciel sous l'eau
	var sk := Builder.new()
	sk.box(Vector3(140, 0.2, 140), Vector3(0, 45, 0), Color(0.62, 0.8, 1.0), false)
	sk.build(r, Toon.unlit(Color(0.62, 0.8, 1.0) if show_mirror else Color(0.7, 0.82, 1.0)), "CielReflet")
	return r


# --- Personnages et énigmes ---------------------------------------------------------------------

func _puzzles() -> void:
	# Exits / passages
	_hot(_real, Vector3(0, 1.2, 15.5), "Rentrer à Port-Biscornu", exit, func(): return world == 0, 2.4)
	_hot(_real, Vector3(4, 1.3, 9.6), "Toucher la pierre aux ricochets (entrer dans le reflet)", func(): _cross(1), func(): return world == 0, 3.6)
	_hot(_mirror, Vector3(4, 1.3, 9.6), "Toucher la pierre aux ricochets (revenir sur la vraie rive)", func(): _cross(0), func(): return world == 1, 3.6)
	_label(_real, "Bienvenue au Lac Miroir.\nRegardez bien l'eau : elle ne montre pas tout à fait ce qu'il y a.", Vector3(0, 2.4, 15.6), PI, 0.0045, Color(0.95, 0.95, 1.0))

	# 1. Le reflet parti --------------------------------------------------------
	_anatole = Talker.new()
	_anatole.name = "Anatole"
	_real.add_child(_anatole)
	_anatole.position = Vector3(-5.5, 0.02, 8.9)
	_anatole.setup(v, player, Characters.ANATOLE)
	_anatole.rest_yaw = 0.0
	var rb := Builder.new()
	rb.box(Vector3(0.04, 0.04, 2.4), Vector3(0.3, 1.0, -1.1), WOOD, false, Basis(Vector3.RIGHT, 0.5))
	rb.build(_anatole, Toon.vertex_color(0.0), "Canne")
	# son reflet (dans le lac de la vraie rive), visible quand il est revenu
	_anatole_refl = Node3D.new()
	_anatole_refl.name = "RefletAnatole"
	_refl_in_real.add_child(_anatole_refl)
	_anatole_refl.position = Vector3(-5.5, 0.0, 8.9)
	var ch := Chibi.new()
	_anatole_refl.add_child(ch)
	ch.setup(Characters.ANATOLE)
	ch.rotation.y = PI
	_anatole_refl.visible = _s("lac_reflet")
	var lines := [
		"Mon reflet est parti. Un matin, je me suis penché sur l'eau : personne. Remarquez, je ne me regardais jamais.",
		"Les poissons me voient, eux. Mais ils ne disent rien. Ce sont des poissons.",
		"On dit qu'il y a une maison dans le lac. Pas au bord. DANS. Je n'y suis jamais allé : je n'ai pas de reflet pour m'accompagner.",
	]
	var k := [0]
	_hot(_anatole, Vector3(0, 2.05, 0), "Parler à Anatole", func():
		if _s("lac_reflet"):
			_anatole.chibi.say(["Je me regarde tous les matins, maintenant. Je me trouve beau. Mon reflet aussi. On est d'accord.", "Mon reflet pêche de l'autre côté. Il attrape les poissons à l'envers. Ils sont ravis."][k[0] % 2], 5.0)
		else:
			_anatole.chibi.say(lines[k[0] % 3], 6.0)
			if k[0] == 1:
				_later(6.5, func(): _pico("Dans l'eau, près de la rive gauche... je vois une maison. Ici, il n'y en a pas. Cette pierre aux ricochets a l'air louche."))
		k[0] += 1, func(): return world == 0, 2.0)
	_hot(_anatole, Vector3(0, 2.45, 0), "Lui dire de se regarder dans l'eau, et de se trouver beau", _anatole_look, func(): return world == 0 and _s("lac_refl_msg") and not _s("lac_reflet"), 3.8)

	_ana2 = Talker.new()
	_ana2.name = "RefletDAnatole"
	_mirror.add_child(_ana2)
	_ana2.position = Vector3(-12.5, 0.02, -6)
	_ana2.setup(v, player, Characters.ANATOLE)
	_ana2.rest_yaw = -PI * 0.5
	var k2 := [0]
	_hot(_ana2, Vector3(0, 2.05, 0), "Parler au reflet d'Anatole", func():
		if _s("lac_reflet"):
			_ana2.chibi.say("Je suis reparti vivre sous lui. Enfin, en face. Bref, on se voit tous les matins.", 5.0)
			return
		var n: int = k2[0]
		k2[0] += 1
		_ana2.chibi.say(["Je suis le reflet d'Anatole. Il ne me regardait jamais, alors j'ai déménagé ici. Il y a une maison. Lui n'en a pas.", "Je reviendrai s'il me regarde. Une fois. Et qu'il dise que je suis beau. Parce que je le suis. Donc lui aussi."][mini(n, 1)], 6.0)
		if n >= 1 and not _s("lac_refl_msg"):
			_flag("lac_refl_msg")
			_later(6.5, func(): _pico("Message à transmettre : « regarde-toi, et trouve-toi beau ». C'est un métier, facteur de reflets."))
		, func(): return world == 1, 2.0)

	# 2. La tour sous l'eau -------------------------------------------------------
	_hot(_mirror, Vector3(0, 1.4, -10.0), "Allumer la lanterne de la tour", _light_tower, func(): return world == 1 and not _s("lac_tour"), 2.6)
	_hot(_real, Vector3(0, 1.3, -10.6), "Examiner la souche", func():
		if _s("lac_tour"):
			_text(_real.global_position + Vector3(0, 2.0, -11.5), "La souche est tiède. Dans l'eau, la tour brille.", Color(1.0, 0.95, 0.75), 0.75, 3.0)
		else:
			_text(_real.global_position + Vector3(0, 2.0, -11.5), "Une vieille souche, toute ronde. Dans l'eau, juste au-dessus d'elle... une tour éteinte.", Color(1.0, 0.95, 0.75), 0.75, 4.0)
		, func(): return world == 0, 2.2)
	_chest = Node3D.new()
	_chest.name = "CoffreSouche"
	_real.add_child(_chest)
	_chest.position = Vector3(1.6, 0.0, -11.0)
	var cb := Builder.new()
	cb.box(Vector3(0.8, 0.45, 0.5), Vector3(0, 0.22, 0), Color(0.55, 0.35, 0.2), false)
	cb.box(Vector3(0.84, 0.08, 0.54), Vector3(0, 0.36, 0), Color(0.85, 0.7, 0.3), false)
	cb.build(_chest, Toon.vertex_color(0.01), "Coffre")
	_chest.visible = _s("lac_tour") and not _s("lac_tour_ok")
	_hot(_chest, Vector3(0, 1.0, 0.3), "Ouvrir le coffre tombé de la tour", func():
		_flag("lac_tour_ok")
		_chest.visible = false
		Bells.play(v.world, "sparkle", 0.0, _chest.global_position + Vector3(0, 0.5, 0), -2.0)
		_gain(15, _chest.global_position + Vector3(0, 1.6, 0))
		_text(_chest.global_position + Vector3(0, 2.2, 0), "La tour sous l'eau : terminée", Color(0.8, 1.0, 0.8), 0.9, 4.0)
		_check_all(), func(): return world == 0 and _s("lac_tour") and not _s("lac_tour_ok"), 2.4)

	# 3. Les trois différences -------------------------------------------------------
	var diffs := [
		["poisson", Vector3(10.5, 2.0, -4), "La statue du poisson regarde la forêt, pas le lac !"],
		["fleurs", Vector3(9.0, 1.0, 6.3), "Les fleurs sont bleues ! Sur la vraie rive, elles sont rouges."],
		["panneau", Vector3(-10, 2.2, 11.3), "Le panneau est écrit à l'envers : RIORIM CAL."],
	]
	for d in diffs:
		var id: String = d[0]
		var at: Vector3 = d[1]
		var msg: String = d[2]
		_hot(_mirror, at, "Signaler une différence", func(): _diff(id, at, msg), func(): return world == 1 and not _found.has(id) and not _s("lac_diff"), 2.4)
	var same := [Vector3(-11, 1.2, 3), Vector3(11, 1.4, 10), Vector3(6, 1.5, -10.5)]
	for at in same:
		var a: Vector3 = at
		_hot(_mirror, a, "Signaler une différence", func():
			Bells.play(v.world, "boing", 0.0, _mirror.global_position + a, -4.0)
			_pico("Non, ça c'est pareil des deux côtés. Regarde bien la vraie rive, puis reviens."), func(): return world == 1 and not _s("lac_diff"), 2.4)


func _cross(to: int) -> void:
	if busy:
		return
	busy = true
	Bells.play(v.world, "splash", 0.0, player.global_position, -2.0)
	var tw: Tween = v.maquette._fade_to(0.0, 1.0, 0.8)
	tw.tween_callback(func():
		world = to
		var base := Y2 if to == 1 else Y
		player.global_position = Vector3(4.0, base + 0.2, 11.6)
		player._vy = 0.0
		player._face_yaw(0.0)
		player._place_origin(true, 0.0)
		var tw2: Tween = v.maquette._fade_to(1.0, 0.0, 1.0)
		tw2.tween_callback(func(): busy = false)
		if to == 1:
			_text(Vector3(0, Y2 + 3.0, 6.0), "DANS LE REFLET", Color(0.75, 0.85, 1.0), 1.2, 3.0)
			if not _s("lac_mirror_seen"):
				_flag("lac_mirror_seen")
				_later(2.0, func(): _pico("On est dans le reflet. Tout a l'air pareil... presque. Et regarde dans l'eau : c'est la vraie rive, avec Anatole."))
		else:
			_text(Vector3(0, Y + 3.0, 6.0), "SUR LA VRAIE RIVE", Color(1.0, 0.95, 0.75), 1.0, 2.5))


func _anatole_look() -> void:
	busy = true
	_anatole.chibi.say("Me regarder ? Bon... Je me penche. Je vois... de l'eau. Et... TIENS.", 5.0)
	_later(5.5, func():
		_anatole_refl.visible = true
		Fx.puff(v.world, _real.global_position + Vector3(-5.5, 0.2, 8.0), Color(0.7, 0.85, 1.0))
		Bells.play(v.world, "sparkle", 0.0, _anatole.global_position, -2.0)
		_anatole.chibi.say("Je suis beau. Non, vraiment. Je ne m'étais jamais regardé de face. On est beaux, tous les deux.", 6.0))
	_later(12.0, func():
		busy = false
		_flag("lac_reflet")
		_gain(15, _anatole.global_position + Vector3(0, 2.6, 0))
		_text(_anatole.global_position + Vector3(0, 3.2, 0), "Le reflet parti : terminé", Color(0.8, 1.0, 0.8), 0.9, 4.0)
		_check_all())


func _light_tower() -> void:
	_flag("lac_tour")
	if _lantern_m:
		_lantern_m.visible = true
	if _lantern_refl:
		_lantern_refl.visible = true
	_chest.visible = not _s("lac_tour_ok")
	Bells.play(v.world, "bell", 523.25, _mirror.global_position + Vector3(0, 2.0, -10.5), 0.0)
	Fx.puff(v.world, _mirror.global_position + Vector3(0, 9.7, -11.5), Color(1.0, 0.9, 0.5))
	_text(_mirror.global_position + Vector3(0, 3.0, -9.5), "La lanterne s'allume tout en haut de la tour.", Color(1.0, 0.92, 0.6), 0.85, 3.5)
	_later(2.5, func(): _pico("Quelque chose est tombé de la tour... mais pas ici. Sur la vraie rive, près de la souche, je parie."))


func _diff(id: String, at: Vector3, msg: String) -> void:
	_found[id] = true
	Bells.play(v.world, "ding", 0.0, _mirror.global_position + at, -2.0)
	_text(_mirror.global_position + at + Vector3(0, 0.7, 0), msg, Color(0.8, 1.0, 0.85), 0.75, 3.5)
	if _found.size() >= 3:
		_later(1.5, func():
			_flag("lac_diff")
			_gain(10, _mirror.global_position + Vector3(0, 2.5, 6.0))
			_text(_mirror.global_position + Vector3(0, 3.2, 6.0), "Les trois différences : terminé", Color(0.8, 1.0, 0.8), 0.9, 4.0)
			_pico("Trois différences. Le reflet est vexé : il croyait être parfait.")
			_check_all())


func _check_all() -> void:
	if _s("lac_reflet") and _s("lac_tour_ok") and _s("lac_diff") and not _s("lac_ok"):
		_later(4.5, func():
			_flag("lac_ok")
			_gain(20, player.global_position + Vector3(0, 2.6, 0))
			_text(player.global_position + Vector3(0, 3.2, 0), "LE LAC MIROIR : tous ses secrets !", Color(1.0, 0.95, 0.5), 1.1, 5.0)
			_pico("Le lac n'a plus de secrets. Enfin, il en a sûrement d'autres. Mais il les garde poliment."))


# --- Entrée et sortie ---------------------------------------------------------------------------

func event(ev: String, _node) -> void:
	if ev == "l_go":
		enter()


func enter() -> void:
	if busy:
		return
	busy = true
	if player.global_position.y < 100.0:
		_ret = player.global_position
	else:
		_ret = Vector3(4.2, Island.height(4.2, -39.5) + 0.2, -39.5)
	var tw: Tween = v.maquette._fade_to(0.0, 1.0, 1.0)
	tw.tween_callback(_enter_now)


func _enter_now() -> void:
	if not built:
		_build_scene()
	visible = true
	active = true
	world = 0
	player.global_position = Vector3(0, Y + 0.2, 14.0)
	player._vy = 0.0
	player._face_yaw(0.0)
	player._place_origin(true, 0.0)
	var tw: Tween = v.maquette._fade_to(1.0, 0.0, 1.2)
	tw.tween_callback(func(): busy = false)
	_text(Vector3(0, Y + 3.2, 10.0), "LE LAC MIROIR", Color(0.8, 0.9, 1.0), 1.3, 3.5)
	if not _s("lac_intro"):
		_flag("lac_intro")
		_later(2.5, func(): _pico("Un lac si calme qu'on peut marcher dessus. Regarde bien dedans : il y a une maison dans l'eau, mais pas sur la rive."))


func exit() -> void:
	if busy:
		return
	busy = true
	var tw: Tween = v.maquette._fade_to(0.0, 1.0, 1.0)
	tw.tween_callback(_exit_now)


func _exit_now() -> void:
	active = false
	visible = false
	world = 0
	v.y.place_eleonore()
	player.global_position = _ret
	player._vy = 0.0
	player._face_yaw(PI)
	player._place_origin(true, 0.0)
	var tw2: Tween = v.maquette._fade_to(1.0, 0.0, 1.2)
	tw2.tween_callback(func(): busy = false)


func _physics_process(delta: float) -> void:
	if not active or player == null:
		return
	_t += delta
	# la lanterne palpite
	for ln in [_lantern_m, _lantern_refl]:
		if ln and ln.visible:
			var s := 1.0 + sin(_t * 3.0) * 0.08
			ln.scale = Vector3(s, s, s)
	if busy:
		return
	var base := Y2 if world == 1 else Y
	if player.global_position.y < base - 6.0:
		player.global_position = Vector3(0, base + 0.2, 14.0)
		player._vy = 0.0
