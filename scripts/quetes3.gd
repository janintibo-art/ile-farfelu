extends RefCounted
## v42 : les deux dernières quêtes secondaires du scénario.
##  - « Le fantôme qui n'était pas mort » : Gustave croit hanter sa propre maison.
##    Il faut lui prouver qu'il est vivant (reflet, chatouilles, appétit).
##  - « Les sept clés inutiles » : sept clés cachées sur l'île. Elles n'ouvrent rien...
##    sauf le coffre aux sept serrures de Madame Serrure.

const Toon := preload("res://scripts/toon.gd")
const Builder := preload("res://scripts/builder.gd")
const Island := preload("res://scripts/island.gd")
const Fx := preload("res://scripts/fx.gd")
const Save := preload("res://scripts/save.gd")
const Bells := preload("res://scripts/bells.gd")
const Talker := preload("res://scripts/talker.gd")
const Characters := preload("res://scripts/characters.gd")
const VB := preload("res://scripts/village_build.gd")

const GHOST := Vector2(18.0, 24.0)
const SERRURE_POS := Vector2(-2.5, -19.5)
## Les sept clés : [position, où on la trouve]
const KEYS := [
	[Vector2(6.0, -17.0), "dans l'herbe, près du bouton rouge"],
	[Vector2(28.0, -8.0), "sur la falaise est"],
	[Vector2(-18.0, -40.0), "derrière la boulangerie"],
	[Vector2(-30.0, -20.0), "sur la plage ouest"],
	[Vector2(0.0, 18.0), "au milieu des champs du nord"],
	[Vector2(-26.0, -6.0), "tout en haut de la colline"],
	[Vector2(-8.0, 40.0), "sur la plage du nord"],
]

var v
var _gus: Talker
var _sheet: Node3D
var _keys: Array = []
var _chest: Node3D
var _lid: Node3D
var _t := 0.0


func build() -> void:
	_ghost()
	_seven_keys()


func _s(k: String) -> bool:
	return Save.story.get(k, false)


func _flag(k: String) -> void:
	Save.story[k] = true
	Save.save_game()


func _later(t: float, c: Callable) -> void:
	v.get_tree().create_timer(t).timeout.connect(c)


func _text(pos: Vector3, txt: String, col := Color(1.0, 0.95, 0.75), size := 0.8, life := 4.0) -> void:
	Fx.text(v.world, pos, txt, col, size, life)


func _gain(n: int, pos: Vector3) -> void:
	Save.shells += n
	Save.save_game()
	_text(pos, "+%d coquillages" % n, Color(1.0, 0.85, 0.3), 1.0, 2.5)


func _hs(parent: Node3D, pos: Vector3, text: String, cb: Callable, cond: Callable, width := 2.4, dist := 3.0) -> void:
	v.x.hotspot(parent, pos, text, cb, cond, width, dist)


func update(delta: float) -> void:
	_t += delta
	for k in _keys.size():
		var n: Node3D = _keys[k]
		if n.visible:
			n.rotation.y = _t * 1.5 + k
			n.get_child(0).position.y = 0.6 + sin(_t * 2.0 + k) * 0.08


# --- Le fantôme qui n'était pas mort ----------------------------------------------------------------

func _ghost() -> void:
	var y := Island.height(GHOST.x, GHOST.y)
	var n := Node3D.new()
	n.name = "MaisonDuFantome"
	v.add_child(n)
	n.position = Vector3(GHOST.x, y, GHOST.y)
	n.rotation.y = atan2(-0.6, -0.8)
	var b := Builder.new()
	var wall := Color(0.78, 0.76, 0.85)
	b.box(Vector3(4.0, 2.8, 0.25), Vector3(0, 1.4, -2.0), wall, true)
	b.box(Vector3(0.25, 2.8, 4.0), Vector3(-2.0, 1.4, 0), wall, true)
	b.box(Vector3(0.25, 2.8, 4.0), Vector3(2.0, 1.4, 0), wall, true)
	b.box(Vector3(1.4, 2.8, 0.25), Vector3(-1.3, 1.4, 2.0), wall, true)
	b.box(Vector3(1.4, 2.8, 0.25), Vector3(1.3, 1.4, 2.0), wall, true)
	b.box(Vector3(1.2, 0.8, 0.25), Vector3(0, 2.4, 2.0), wall, false)
	b.prism(Vector3(4.6, 1.4, 4.6), Vector3(0, 3.5, 0), Color(0.35, 0.3, 0.45))
	b.box(Vector3(3.8, 0.05, 3.8), Vector3(0, 0.03, 0), Color(0.55, 0.45, 0.35), false)
	# toiles d'araignée (décoratives) et un lit
	b.box(Vector3(1.0, 0.4, 1.8), Vector3(-1.3, 0.2, -1.0), Color(0.55, 0.4, 0.3), true)
	b.box(Vector3(0.95, 0.1, 1.7), Vector3(-1.3, 0.45, -1.0), Color(0.9, 0.9, 0.95), false)
	b.box(Vector3(0.6, 0.6, 0.02), Vector3(1.7, 2.2, -1.85), Color(0.92, 0.92, 0.95), false, Basis(Vector3.BACK, 0.6))
	b.build(n, Toon.vertex_color(0.01), "Maison")
	VB.label(n, "ICI VIT UN FANTÔME\n(c'est lui qui l'a écrit)", Vector3(0, 1.9, 2.15), 0.004, Color(0.25, 0.2, 0.3), 40)
	_gus = Talker.new()
	_gus.name = "gustave"
	n.add_child(_gus)
	_gus.position = Vector3(0.5, 0.05, 0.3)
	_gus.setup(v, v.player, Characters.GUSTAVE)
	_gus.rest_yaw = PI
	# le drap
	_sheet = Node3D.new()
	_sheet.name = "Drap"
	_gus.chibi.add_child(_sheet)
	var sb := Builder.new()
	sb.sphere(0.5, Vector3(0, 1.0, 0), Color(0.97, 0.97, 1.0), Vector3(1.05, 1.35, 1.0), Basis(), 12)
	sb.cylinder(0.5, 0.62, 0.55, Vector3(0, 0.35, 0), Color(0.97, 0.97, 1.0), Basis(), 12)
	sb.sphere(0.07, Vector3(-0.15, 1.15, -0.47), Color(0.05, 0.05, 0.08), Vector3(1, 1.4, 0.5), Basis(), 6)
	sb.sphere(0.07, Vector3(0.15, 1.15, -0.47), Color(0.05, 0.05, 0.08), Vector3(1, 1.4, 0.5), Basis(), 6)
	sb.build(_sheet, Toon.vertex_color(0.01), "Drap")
	_sheet.visible = not _s("ghost_ok")
	var k := [0]
	_hs(_gus, Vector3(0, 2.2, 0), "Parler au fantôme", func():
		if _s("ghost_ok"):
			_gus.chibi.say(["Je suis vivant. Je le répète, ça me fait du bien. VIVANT.", "Le chat dort dans le grenier. Il fait « bouh » en ronflant. Comme moi, en fait.", "J'ai rangé le drap. Je m'en sers comme nappe. C'est plus gai."][k[0] % 3], 5.0)
		else:
			_gus.chibi.say(["BOUUUH. Je suis le fantôme de cette maison. Enfin, je crois. Depuis trois ans. Il y a des bruits la nuit, alors...", "Si j'entends des bruits, c'est que je hante. Logique. Et si je hante, c'est que je suis mort. C'est triste, mais c'est logique.", "Prouvez-moi que je suis vivant, tiens. Je vous mets au défi. Fantômement."][mini(k[0], 2)], 6.0)
			_flag("ghost_met")
		k[0] += 1, func(): return true, 2.2)
	_hs(_gus, Vector3(0, 2.55, 0), "Lui tendre un miroir", func():
		if Save.count("miroir") <= 0:
			v._pico("Il nous faudrait un miroir. Barnabé en vend un, fêlé. Un miroir fêlé reste un miroir, et un fantôme ne s'y voit pas.")
			return
		_flag("ghost_mirror")
		_gus.chibi.say("Un miroir ? Les fantômes n'ont pas de... OH. Il y a quelqu'un en drap, là-dedans. C'est moi ? Je suis plutôt bien drapé.", 6.0)
		_ghost_check(), func(): return _s("ghost_met") and not _s("ghost_mirror") and not _s("ghost_ok"), 2.4)
	_hs(_gus, Vector3(0, 2.9, 0), "Le chatouiller", func():
		_flag("ghost_tickle")
		_gus.chibi.say("Hi... hi hi... HAHAHA ! Arrêtez ! Un fantôme n'est PAS chatouilleux ! ... Je suis chatouilleux.", 6.0)
		_gus.chibi.pop()
		_ghost_check(), func(): return _s("ghost_met") and not _s("ghost_tickle") and not _s("ghost_ok"), 2.4)
	_hs(_gus, Vector3(0, 3.25, 0), "Lui proposer une crêpe", func():
		_flag("ghost_eat")
		_gus.chibi.say("Une crêpe ? Les fantômes ne mangent pas... *miam*... ne mangent pas... *miam*. Elle ne m'a pas traversé. Elle est restée. Dans mon ventre.", 6.0)
		_ghost_check(), func(): return _s("ghost_met") and not _s("ghost_eat") and not _s("ghost_ok"), 2.4)


func _ghost_check() -> void:
	if not (_s("ghost_mirror") and _s("ghost_tickle") and _s("ghost_eat")) or _s("ghost_ok"):
		var n := int(_s("ghost_mirror")) + int(_s("ghost_tickle")) + int(_s("ghost_eat"))
		_later(6.5, func(): v._pico("Preuve n° %d sur 3. Il commence à douter. De sa mort, pas de lui." % n))
		return
	_later(6.5, func():
		_gus.chibi.say("Un reflet. Des chatouilles. Une crêpe. Je suis... VIVANT !", 4.0)
		_sheet.visible = false
		Fx.puff(v.world, _gus.global_position + Vector3(0, 1.0, 0), Color(1, 1, 1))
		Bells.play(v.world, "poof", 0.0, _gus.global_position + Vector3(0, 1.0, 0), -2.0))
	_later(11.0, func(): _gus.chibi.say("Mais alors... qui fait « bouh » la nuit dans le grenier ?", 4.0))
	_later(15.5, func():
		Bells.play(v.world, "meow", 0.0, _gus.global_position + Vector3(0, 3.0, 0), 0.0)
		_text(_gus.global_position + Vector3(0, 3.2, 0), "Du grenier : « Miaou. » (un ronflement de chat, très fantomatique)", Color(1.0, 0.95, 0.8), 0.75, 4.0))
	_later(20.0, func():
		_flag("ghost_ok")
		_gain(15, _gus.global_position + Vector3(0, 2.6, 0))
		_text(_gus.global_position + Vector3(0, 3.2, 0), "Le fantôme qui n'était pas mort : terminé", Color(0.8, 1.0, 0.8), 0.9, 4.0)
		v._pico("Trois ans à hanter sa propre maison à cause d'un chat qui ronfle. Je ne juge pas. J'ai cru être une page pendant des siècles."))


# --- Les sept clés inutiles ------------------------------------------------------------------------

func _seven_keys() -> void:
	for i in KEYS.size():
		var p: Vector2 = KEYS[i][0]
		var n := Node3D.new()
		n.name = "CleInutile%d" % (i + 1)
		v.add_child(n)
		n.position = Vector3(p.x, Island.height(p.x, p.y), p.y)
		var holder := Node3D.new()
		n.add_child(holder)
		holder.position.y = 0.6
		var b := Builder.new()
		var gold := Color(1.0, 0.82, 0.3)
		b.torus(0.04, 0.12, Vector3(0, 0.18, 0), gold, Basis(Vector3.RIGHT, PI * 0.5))
		b.box(Vector3(0.05, 0.3, 0.05), Vector3(0, -0.05, 0), gold, false)
		b.box(Vector3(0.1, 0.04, 0.05), Vector3(0.06, -0.15, 0), gold, false)
		b.box(Vector3(0.07, 0.04, 0.05), Vector3(0.05, -0.06, 0), gold, false)
		b.build(holder, Toon.vertex_color(0.01), "Cle")
		n.visible = not _s("key_%d" % i)
		_keys.append(n)
		var ii := i
		_hs(n, Vector3(0, 1.3, 0), "Ramasser la clé", func(): _take_key(ii), func(): return not _s("key_%d" % ii), 1.8, 2.6)
	# Madame Serrure et son coffre aux sept serrures
	var y := Island.height(SERRURE_POS.x, SERRURE_POS.y)
	var sn := Node3D.new()
	sn.name = "MadameSerrure"
	v.add_child(sn)
	sn.position = Vector3(SERRURE_POS.x, y, SERRURE_POS.y)
	var ser := Talker.new()
	ser.name = "serrure"
	sn.add_child(ser)
	ser.setup(v, v.player, Characters.SERRURE)
	ser.rest_yaw = PI
	_chest = Node3D.new()
	_chest.name = "CoffreSeptSerrures"
	sn.add_child(_chest)
	_chest.position = Vector3(1.4, 0, 0.3)
	var cb := Builder.new()
	cb.box(Vector3(1.2, 0.6, 0.8), Vector3(0, 0.3, 0), Color(0.45, 0.3, 0.2), true)
	for k in 7:
		cb.box(Vector3(0.1, 0.12, 0.04), Vector3(-0.45 + k * 0.15, 0.32, 0.42), Color(0.85, 0.75, 0.4), false)
	cb.build(_chest, Toon.vertex_color(0.01), "Coffre")
	_lid = Node3D.new()
	_chest.add_child(_lid)
	_lid.position = Vector3(0, 0.6, -0.4)
	var lb := Builder.new()
	lb.box(Vector3(1.24, 0.14, 0.84), Vector3(0, 0.07, 0.4), Color(0.55, 0.36, 0.22), false)
	lb.build(_lid, Toon.vertex_color(0.01), "Couvercle")
	if _s("keys_ok"):
		_lid.rotation.x = -1.2
	VB.label(sn, "SERRURERIE\n« Toutes les clés ont une serrure. Presque. »", Vector3(0, 2.6, 0), 0.004, Color(1.0, 0.95, 0.8), 40)
	var k2 := [0]
	_hs(ser, Vector3(0, 2.05, 0), "Parler à Madame Serrure", func():
		if _s("keys_ok"):
			ser.chibi.say(["Sept clés inutiles qui ouvrent le coffre des clés inutiles. C'est la chose la plus utile que j'aie jamais fabriquée.", "J'en ai refait sept. Je les ai recachées. Quelqu'un d'autre aura besoin de chercher quelque chose."][k2[0] % 2], 5.0)
		else:
			ser.chibi.say(["J'ai fabriqué sept clés. Aucune n'ouvre rien. Ça me rend folle. Une clé sans serrure, c'est une question sans réponse.", "Je les ai jetées un peu partout sur l'île, par dépit. Une sur la colline, une sur les plages, une dans les champs...", "Ce coffre a sept serrures. Je l'ai fait en dernier. Je n'ai jamais pensé à essayer. On ne pense jamais à essayer."][mini(k2[0], 2)], 6.0)
			_flag("keys_met")
		k2[0] += 1, func(): return true, 2.2)
	_hs(_chest, Vector3(0, 1.3, 0.4), "Essayer les sept clés dans le coffre", _open_chest, func(): return _count() >= 7 and not _s("keys_ok"), 3.0, 3.0)


func _count() -> int:
	var n := 0
	for i in KEYS.size():
		if _s("key_%d" % i):
			n += 1
	return n


func _take_key(i: int) -> void:
	Save.story["key_%d" % i] = true
	Save.story["keys_any"] = true
	Save.save_game()
	var n: Node3D = _keys[i]
	n.visible = false
	Bells.play(v.world, "pickup", 0.0, n.global_position + Vector3(0, 0.6, 0), -2.0)
	var c := _count()
	_text(n.global_position + Vector3(0, 1.6, 0), "Clé inutile n° %d / 7 (trouvée %s)" % [c, KEYS[i][1]], Color(1.0, 0.9, 0.5), 0.8, 3.5)
	if c == 1:
		_later(2.0, func(): v._pico("Une clé qui n'ouvre rien. Il paraît qu'une serrurière en a semé partout. Elle vit près de la grande maison, au sud."))
	elif c == 7:
		_later(2.0, func(): v._pico("Les sept ! Sept clés qui n'ouvrent rien... Madame Serrure a un coffre à sept serrures. Je dis ça, je dis tout."))


func _open_chest() -> void:
	_flag("keys_ok")
	var at := _chest.global_position + Vector3(0, 1.0, 0)
	for k in 7:
		_later(k * 0.35, func(): Bells.play(v.world, "click", 0.0, at, -3.0).pitch_scale = 0.9 + k * 0.08)
	_later(2.8, func():
		var tw: Tween = v.create_tween()
		tw.tween_property(_lid, "rotation:x", -1.2, 0.8)
		Bells.play(v.world, "sparkle", 0.0, at, 0.0)
		Fx.puff(v.world, at, Color(1.0, 0.9, 0.5))
		_text(at + Vector3(0, 0.8, 0), "Clic, clic, clic, clic, clic, clic, CLIC ! Le coffre s'ouvre.", Color(1.0, 0.95, 0.7), 0.8, 3.5))
	_later(5.5, func():
		_text(at + Vector3(0, 1.4, 0), "Dedans, un mot : « Bravo ! Vous avez trouvé l'utilité des clés inutiles : ouvrir le coffre des clés inutiles. » Et un tas de coquillages.", Color(1.0, 0.95, 0.85), 0.7, 6.0)
		_gain(30, at + Vector3(0, 0.6, 0)))
	_later(9.0, func():
		_text(at + Vector3(0, 2.0, 0), "Les sept clés inutiles : terminé", Color(0.8, 1.0, 0.8), 0.9, 4.0)
		v._pico("Elles n'étaient pas inutiles. Elles attendaient qu'on essaie. C'est souvent ça, les choses inutiles."))
