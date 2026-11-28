extends RefCounted
## v37 : deux petites quêtes d'habitants sur l'île principale, et l'épilogue qui change selon la fin
## choisie dans le Grand Registre (Basile et Lina reviennent sur la place du village).
##  - « La lettre jamais envoyée » : une lettre vieille de 40 ans au fond de la boîte aux lettres.
##  - « Le jardinier invisible » : qui arrose ce jardin abandonné ?
## Les deux comptent comme « petites histoires » pour la troisième fin.

const Toon := preload("res://scripts/toon.gd")
const Builder := preload("res://scripts/builder.gd")
const Island := preload("res://scripts/island.gd")
const Fx := preload("res://scripts/fx.gd")
const Save := preload("res://scripts/save.gd")
const Bells := preload("res://scripts/bells.gd")
const Talker := preload("res://scripts/talker.gd")
const Characters := preload("res://scripts/characters.gd")
const VB := preload("res://scripts/village_build.gd")

const MAILBOX := Vector2(3.6, -7.4)
const GARDEN := Vector2(10.5, -24.0)
const PASM := Vector2(-10.0, -31.0)
const APPLE := Vector2(-13.5, -33.5)
const CHEST := Vector2(35.0, 10.0)
const PHOUSE := Vector2(12.0, 12.0)
## Les étages de la maison de Pico : [drapeau requis, souvenir, réplique de Pico]
const HOUSE_STEPS := [
	["ch1_done", "Une porte du Phare de l'Envers", "Une porte qui s'ouvre vers l'intérieur ET vers l'extérieur. Pratique pour les indécis."],
	["pont_ok", "Une planche du pont de Virevolte", "Un plancher qui appartient à deux familles. Je marcherai au milieu."],
	["b_done", "Une bulle de Brumelune pour fenêtre", "Une fenêtre qui se souvient de ce qu'elle a vu. Je ferai attention à ce que je fais."],
	["k_done", "Une clochette de Belloche", "Une sonnette ! Je pourrai enfin ignorer les visiteurs, comme un vrai propriétaire."],
	["h_done", "Une aiguille des Hautes-Miettes", "Une girouette-aiguille. Elle indique le vent ET l'heure. Les deux sont faux, c'est charmant."],
]

var v
var _epi: Array = []
var _garden: Node3D
var _wait_on := false
var _pasm: Talker
var _apple: Node3D
var _chest: Node3D
var _house: Node3D


func build() -> void:
	_letter()
	_garden_build()
	_place_lovers()
	_pasmaintenant()
	_treasure()
	_pico_house()
	epilogue()


func _s(k: String) -> bool:
	return Save.story.get(k, false)


func _later(t: float, c: Callable) -> void:
	v.get_tree().create_timer(t).timeout.connect(c)


func _text(pos: Vector3, txt: String, col := Color(1.0, 0.95, 0.75), size := 0.8, life := 4.0) -> void:
	Fx.text(v.world, pos, txt, col, size, life)


func _gain(n: int, pos: Vector3) -> void:
	Save.shells += n
	Save.save_game()
	_text(pos, "+%d coquillages" % n, Color(1.0, 0.85, 0.3), 1.0, 2.5)


func _folk_named(id: String) -> Talker:
	for t in v.fr.folk:
		if t.name == id:
			return t
	return null


# --- La lettre jamais envoyée -------------------------------------------------------------------

func _letter() -> void:
	var at := Vector3(MAILBOX.x, Island.height(MAILBOX.x, MAILBOX.y), MAILBOX.y)
	var mb: Node3D = v.get_node_or_null("BoiteAuxLettres")
	if mb == null:
		return
	v.x.hotspot(mb, Vector3(0, 1.5, 0.3), "Fouiller le fond de la boîte", func():
		Save.story["lettre_found"] = true
		Save.save_game()
		Bells.play(v.world, "pickup", 0.0, at + Vector3(0, 1.2, 0), -2.0)
		_text(at + Vector3(0, 2.4, 0), "Une enveloppe jaunie, au fond : « Pour Brigitte. En main propre. — Capt. M. »  Elle a quarante ans.", Color(1.0, 0.95, 0.7), 0.75, 6.0)
		v._pico("Une lettre jamais envoyée. Quarante ans de retard. Pour une fois, ce n'est pas moi qui me trompe de jour."), func(): return not _s("lettre_found"), 2.4)
	var br := _folk_named("brigitte")
	if br:
		v.x.hotspot(br, Vector3(0, 2.6, 0), "Lui remettre la lettre", _deliver, func(): return _s("lettre_found") and not _s("lettre_ok"), 2.0, 3.2)


func _deliver() -> void:
	var br := _folk_named("brigitte")
	var cap := _folk_named("moustache")
	if br == null or cap == null:
		return
	br.chibi.say("Une lettre ? Pour moi ? ... Capt. M. ... CAPITAINE MOUSTACHE ?!", 5.0)
	_later(5.5, func(): br.chibi.say("Quarante ans ! Il m'écrivait ! Je croyais qu'il m'avait oubliée pour un bateau !", 5.0))
	_later(11.0, func():
		cap.global_position = br.global_position + Vector3(1.8, 0.0, 0.4)
		Fx.puff(v.world, cap.global_position + Vector3(0, 1.0, 0), Color(1, 1, 1))
		cap.chibi.say("Brigitte ?! Mon bateau, c'était vous ! Enfin... vous étiez sur le quai. Il était à côté.", 6.0))
	_later(17.5, func():
		br.chibi.say("Capitaine. Vous avez encore votre moustache.", 4.0)
		Save.story["lettre_ok"] = true
		Save.save_game()
		_gain(15, br.global_position + Vector3(0, 2.8, 0))
		_text(br.global_position + Vector3(0, 3.4, 0), "La lettre jamais envoyée : terminée", Color(0.8, 1.0, 0.8), 0.9, 4.0)
		v._pico("Ils sont côte à côte. Moi, je prends des notes. Elles disent : « bien »."))


func _place_lovers() -> void:
	if not _s("lettre_ok"):
		return
	var br := _folk_named("brigitte")
	var cap := _folk_named("moustache")
	if br and cap:
		cap.global_position = br.global_position + Vector3(1.8, 0.0, 0.4)


# --- Le jardinier invisible -----------------------------------------------------------------------

func _garden_build() -> void:
	var y := Island.height(GARDEN.x, GARDEN.y)
	_garden = Node3D.new()
	_garden.name = "JardinAbandonne"
	v.add_child(_garden)
	_garden.position = Vector3(GARDEN.x, y, GARDEN.y)
	var b := Builder.new()
	b.box(Vector3(4.0, 0.12, 3.0), Vector3(0, 0.06, 0), Color(0.42, 0.3, 0.2), false)
	for sx in [-2.0, 2.0]:
		b.box(Vector3(0.08, 0.5, 3.0), Vector3(sx, 0.25, 0), Color(0.6, 0.45, 0.3), true)
	for sz in [-1.5, 1.5]:
		b.box(Vector3(4.0, 0.5, 0.08), Vector3(0, 0.25, sz), Color(0.6, 0.45, 0.3), true)
	# trois fleurs sèches
	for k in 3:
		b.box(Vector3(0.04, 0.4, 0.04), Vector3(-1.2 + k * 1.2, 0.3, 0), Color(0.5, 0.45, 0.25), false)
	b.build(_garden, Toon.vertex_color(0.01), "Parterre")
	VB.label(_garden, "JARDIN\n« Ne pas arroser »", Vector3(0, 0.9, 1.58), 0.004, Color(0.2, 0.15, 0.1), 48)
	# empreintes rondes (un socle)
	if _s("jardin_ok"):
		_bloom()
	v.x.hotspot(_garden, Vector3(0, 1.4, 1.2), "Examiner la terre", func():
		Save.story["jardin_clue"] = true
		Save.save_game()
		_text(_garden.global_position + Vector3(0, 2.0, 0), "La terre est mouillée. Des traces carrées, comme un socle. Et un fil de peinture grise.", Color(1.0, 0.95, 0.7), 0.75, 5.0)
		v._pico("Quelqu'un arrose ici, et pas avec des chaussures. Je ne dis pas un nom. Je pense à une statue."), func(): return not _s("jardin_ok"), 2.8)
	v.x.hotspot(_garden, Vector3(0, 1.7, 1.2), "Tourner le dos et compter jusqu'à dix", _wait_back, func(): return _s("jardin_clue") and not _s("jardin_ok") and not _wait_on, 3.2, 3.2)


func _wait_back() -> void:
	_wait_on = true
	var p = v.player
	var to: Vector3 = _garden.global_position - p.global_position
	p._face_yaw(atan2(to.x, to.z) + PI)
	for k in 10:
		var n := k + 1
		_later(float(n), func(): _text(p.global_position + Vector3(0, 2.2, 0), str(n) + "...", Color(1.0, 0.95, 0.8), 0.8, 0.9))
	_later(10.5, _reveal)


func _reveal() -> void:
	_wait_on = false
	var st: Talker = v.fr._statue
	if st == null:
		return
	var gp := _garden.global_position
	st.global_position = gp + Vector3(0, 0.0, 0.0)
	st.global_position.y = gp.y + 0.2
	Fx.puff(v.world, gp + Vector3(0, 1.0, 0), Color(0.6, 0.8, 1.0))
	Bells.play(v.world, "splash", 0.0, gp + Vector3(0, 0.5, 0), -2.0)
	st.chibi.say("... Je peux tout expliquer. Je ne bougeais pas. Je ME DÉPLAÇAIS.", 5.0)
	_later(5.5, func():
		st.chibi.say("Ces fleurs étaient tristes. Quand personne ne regarde, j'arrose. Je suis un jardinier... à temps partiel.", 6.0))
	_later(12.0, func():
		Save.story["jardin_ok"] = true
		Save.save_game()
		_bloom()
		_gain(12, gp + Vector3(0, 2.8, 0))
		_text(gp + Vector3(0, 3.4, 0), "Le jardinier invisible : terminé", Color(0.8, 1.0, 0.8), 0.9, 4.0)
		v._pico("Le jardinier invisible est une statue. Je ne vais pas dire que j'avais deviné. Je vais dire que j'avais des soupçons carrés."))


func _bloom() -> void:
	var b := Builder.new()
	var cols := [Color(1.0, 0.4, 0.55), Color(1.0, 0.85, 0.3), Color(0.6, 0.5, 1.0), Color(1.0, 0.6, 0.3)]
	for k in 12:
		var x := -1.7 + (k % 4) * 1.15
		var z := -1.0 + (k / 4) * 1.0
		b.cylinder(0.02, 0.02, 0.45, Vector3(x, 0.35, z), Color(0.3, 0.65, 0.3), Basis(), 5)
		b.sphere(0.13, Vector3(x, 0.62, z), cols[k % 4], Vector3.ONE, Basis(), 6)
	b.build(_garden, Toon.vertex_color(0.01), "Fleurs")


# --- Épilogue : après la fin choisie dans le Registre -------------------------------------------------

func epilogue() -> void:
	for n in _epi:
		if is_instance_valid(n):
			v.x.hot = v.x.hot.filter(func(h): return not n.is_ancestor_of(h["btn"]))
			n.queue_free()
	_epi.clear()
	if not _s("ch7_done"):
		return
	var kind := String(Save.story.get("ending", ""))
	var sq := Vector2(0.0, -49.5)
	match kind:
		"conserver":
			_npc("basile", Characters.BASILE_PLUME, sq + Vector2(5.5, 3.5), -0.8, [
				"Rien ne change. Je venais respirer l'air de l'île, mais il ne bouge pas non plus.",
				"Lina est en sécurité. Elle dit la même phrase. Je l'écoute encore. Je suis le seul à écouter.",
				"Merci. Je le répète, parce que tout se répète.",
			], "Parler à Basile")
		"liberer":
			_npc("basile", Characters.BASILE_PLUME, sq + Vector2(5.5, 3.5), -0.8, [
				"Je viens m'asseoir ici, le matin. Le phare regarde un peu ailleurs. Elle a dû le décider.",
				"On oublie moins que je le craignais. On oublie plus que je le voulais. C'est peut-être ça, être libre.",
				"Je lui parle encore. Elle ne répond plus. Mais je recommence à entendre les mouettes.",
			], "Parler à Basile")
		"continuer":
			_npc("basile", Characters.BASILE_PLUME, sq + Vector2(5.5, 3.5), -0.8, [
				"Les habitants ont voulu corriger mon calendrier. Je les ai laissés. Ça m'a coûté trois jours de sourire.",
				"Odile et Gaspard se disputent encore le pont. Mais ils s'asseyent dessus, maintenant. Ensemble.",
				"Je ne garde plus rien. Je regarde. C'est une autre façon de tenir à quelqu'un.",
			], "Parler à Basile")
			_npc("lina", Characters.LINA, sq + Vector2(7.2, 3.2), 0.8, [
				"J'ai dessiné un autre phare ! Il regarde les bateaux. Et il a des fenêtres... deux.",
				"Papa dit que je ne répète plus. Moi je dis que j'avais des choses à dire.",
				"Demain je dessine Pico. Il sera de profil. Il chante faux, mais il chante bien de profil.",
			], "Parler à Lina")


func _npc(id: String, def: Dictionary, pos: Vector2, yaw: float, lines: Array, ask: String) -> void:
	var t := Talker.new()
	t.name = "Epilogue_" + id
	v.add_child(t)
	t.position = Vector3(pos.x, Island.height(pos.x, pos.y) + 0.02, pos.y)
	t.setup(v, v.player, def)
	t.rest_yaw = yaw
	_epi.append(t)
	var k := [0]
	v.x.hotspot(t, Vector3(0, 2.05, 0), ask, func():
		t.chibi.say(lines[k[0] % lines.size()], 6.0)
		k[0] += 1, func(): return true, 2.0, 3.0)



# --- Monsieur Pasmaintenant -------------------------------------------------------------------------
## Il remet une tâche au lendemain depuis trente ans. Laquelle ? Manger la première pomme de
## l'arbre qu'il a planté le jour où il a décidé de « s'y mettre demain ».

func _pasmaintenant() -> void:
	var y := Island.height(PASM.x, PASM.y)
	_pasm = Talker.new()
	_pasm.name = "pasmaintenant"
	v.add_child(_pasm)
	_pasm.position = Vector3(PASM.x, y + 0.02, PASM.y)
	_pasm.setup(v, v.player, Characters.PASMAINTENANT)
	_pasm.rest_yaw = 0.6
	# un petit banc
	var b := Builder.new()
	b.box(Vector3(1.6, 0.08, 0.5), Vector3(0, 0.45, -0.6), Color(0.6, 0.42, 0.28), true)
	b.box(Vector3(0.08, 0.45, 0.4), Vector3(-0.7, 0.22, -0.6), Color(0.5, 0.35, 0.22), false)
	b.box(Vector3(0.08, 0.45, 0.4), Vector3(0.7, 0.22, -0.6), Color(0.5, 0.35, 0.22), false)
	b.build(_pasm, Toon.vertex_color(0.01), "Banc")
	# le pommier, chargé d'une seule pomme
	var ay := Island.height(APPLE.x, APPLE.y)
	var tn := Node3D.new()
	tn.name = "Pommier"
	v.add_child(tn)
	tn.position = Vector3(APPLE.x, ay, APPLE.y)
	var tb := Builder.new()
	tb.cylinder(0.18, 0.25, 2.0, Vector3(0, 1.0, 0), Color(0.5, 0.35, 0.22), Basis(), 8)
	tb.box(Vector3(0.5, 2.0, 0.5), Vector3(0, 1.0, 0), Color(0.5, 0.35, 0.22), true)
	tb.sphere(1.3, Vector3(0, 2.6, 0), Color(0.4, 0.72, 0.35), Vector3(1, 0.85, 1), Basis(), 10)
	tb.build(tn, Toon.vertex_color(0.01), "Arbre")
	_apple = Node3D.new()
	_apple.name = "Pomme"
	tn.add_child(_apple)
	_apple.position = Vector3(0.6, 2.0, 0.9)
	var ab := Builder.new()
	ab.sphere(0.16, Vector3.ZERO, Color(0.95, 0.2, 0.2), Vector3.ONE, Basis(), 8)
	ab.box(Vector3(0.03, 0.1, 0.03), Vector3(0, 0.18, 0), Color(0.4, 0.25, 0.1), false)
	ab.build(_apple, Toon.vertex_color(0.01), "Fruit")
	_apple.visible = not _s("pasm_ok") and not _s("pasm_apple")
	var lines := [
		"Bonjour ! Je ferai ça demain. Quoi ? Je ne sais plus. Mais demain, c'est sûr.",
		"Ça fait trente ans que je remets un truc à demain. C'est rond. C'est rouge. C'est en haut.",
		"Le jour où j'ai planté cet arbre, j'ai dit : « La première pomme, je la mange demain. » Et voilà.",
	]
	v.x.hotspot(_pasm, Vector3(0, 2.05, 0), "Demander ce qu'il remet à demain", func():
		var n := int(Save.story.get("pasm_n", 0))
		Save.story["pasm_n"] = n + 1
		Save.story["pasm_asked"] = true
		Save.save_game()
		_pasm.chibi.say(lines[mini(n, 2)], 6.0)
		if n == 1:
			_later(6.5, func(): v._pico("Rond, rouge, en haut... Le pommier, là-bas. Je dis ça, je dis rien. Enfin si, je le dis."))
		, func(): return not _s("pasm_ok") and not _s("pasm_apple"), 2.0, 3.0)
	v.x.hotspot(tn, Vector3(0, 1.4, 0.7), "Secouer le pommier", func():
		Save.story["pasm_apple"] = true
		Save.save_game()
		Bells.play(v.world, "wood", 0.0, tn.global_position + Vector3(0, 1.2, 0), -2.0)
		Fx.puff(v.world, tn.global_position + Vector3(0, 2.6, 0), Color(0.5, 0.8, 0.4))
		_apple.visible = false
		_text(tn.global_position + Vector3(0, 3.6, 0), "Une pomme tombe. Tu la rattrapes. Elle a trente ans et elle est parfaite.", Color(1.0, 0.9, 0.8), 0.75, 4.0)
		, func(): return int(Save.story.get("pasm_n", 0)) >= 2 and not _s("pasm_apple") and not _s("pasm_ok"), 2.0, 3.0)
	v.x.hotspot(_pasm, Vector3(0, 2.4, 0), "Lui donner la pomme MAINTENANT", _pasm_eat, func(): return _s("pasm_apple") and not _s("pasm_ok"), 2.6, 3.0)
	if _s("pasm_ok"):
		v.x.hotspot(_pasm, Vector3(0, 2.05, 0), "Parler à Monsieur Pasmaintenant", func():
			_pasm.chibi.say(["J'ai mangé une pomme aujourd'hui. AUJOURD'HUI. Je suis devenu dangereux.", "Demain, je... non. Tout de suite : je fais une sieste.", "On m'appelle désormais Monsieur Toutdesuite. Enfin, pas encore. Bientôt."][randi() % 3], 5.0), func(): return true, 2.0, 3.0)


func _pasm_eat() -> void:
	_pasm.chibi.say("Maintenant ? Là ? Tout de suite ? ... Bon. CRONCH.", 4.0)
	Bells.play(v.world, "poof", 0.0, _pasm.global_position + Vector3(0, 1.5, 0), -3.0)
	_later(4.5, func(): _pasm.chibi.say("Elle est délicieuse. J'aurais dû faire ça il y a trente ans. Je le note pour demain.", 5.0))
	_later(10.0, func():
		Save.story["pasm_ok"] = true
		Save.save_game()
		_gain(15, _pasm.global_position + Vector3(0, 2.8, 0))
		_text(_pasm.global_position + Vector3(0, 3.4, 0), "Monsieur Pasmaintenant : terminé", Color(0.8, 1.0, 0.8), 0.9, 4.0)
		v._pico("Il a fait un truc aujourd'hui. Je crois qu'on vient d'assister à un miracle très lent."))


# --- Le trésor de personne ----------------------------------------------------------------------------------
## Un coffre sur la plage. Tout le monde refuse le trésor : il « porte malheur ». En réalité il
## porte seulement la poisse à ceux qui le gardent pour eux. Le jeter dans le puits à vœux le partage.

func _treasure() -> void:
	var y := Island.height(CHEST.x, CHEST.y)
	_chest = Node3D.new()
	_chest.name = "TresorDePersonne"
	v.add_child(_chest)
	_chest.position = Vector3(CHEST.x, y, CHEST.y)
	_chest.rotation.y = -PI * 0.5
	var b := Builder.new()
	b.box(Vector3(1.1, 0.6, 0.7), Vector3(0, 0.3, 0), Color(0.55, 0.35, 0.2), true)
	b.box(Vector3(1.14, 0.1, 0.74), Vector3(0, 0.45, 0), Color(0.85, 0.7, 0.3), false)
	b.cylinder(0.35, 0.35, 1.1, Vector3(0, 0.62, 0), Color(0.6, 0.38, 0.22), Basis(Vector3.FORWARD, PI * 0.5), 10)
	b.box(Vector3(0.14, 0.18, 0.06), Vector3(0, 0.45, 0.38), Color(0.95, 0.8, 0.3), false)
	b.build(_chest, Toon.vertex_color(0.01), "Coffre")
	VB.label(_chest, "À PERSONNE\n(ne pas prendre)", Vector3(0, 1.2, 0.0), 0.004, Color(0.2, 0.12, 0.1), 48)
	v.x.hotspot(_chest, Vector3(0, 1.6, 0.5), "Ouvrir le coffre", func():
		Save.story["tresor_taken"] = true
		Save.save_game()
		Bells.play(v.world, "sparkle", 0.0, _chest.global_position + Vector3(0, 0.8, 0), -2.0)
		_text(_chest.global_position + Vector3(0, 2.2, 0), "Une statuette d'or en forme de... personne. Littéralement : un socle vide, très brillant.", Color(1.0, 0.9, 0.5), 0.8, 5.0)
		_later(5.0, func():
			v.player.apply_effect("big_head")
			v._pico("Il paraît qu'il porte malheur. Ta tête vient de doubler. Je ne dis pas que c'est lié. Je le pense très fort."))
		, func(): return not _s("tresor_taken"), 2.4, 3.0)
	# Le puits accepte le trésor (le puits est créé par friends.gd)
	var well: Node3D = v.get_node_or_null("PuitsAVoeux")
	if well:
		v.x.hotspot(well, Vector3(0, 2.0, 0.9), "Jeter le Trésor de Personne dans le puits", _treasure_well, func(): return _s("tresor_taken") and not _s("tresor_ok"), 3.4, 3.0)


func _treasure_well() -> void:
	var well: Node3D = v.get_node_or_null("PuitsAVoeux")
	var at := well.global_position + Vector3(0, 2.2, 0)
	Bells.play(v.world, "splash", 0.0, well.global_position + Vector3(0, 0.8, 0), 0.0)
	_text(at, "PLOUF.", Color(0.7, 0.85, 1.0), 1.0, 2.0)
	_later(2.0, func(): _text(at, "Le puits, ému : « Personne ne m'avait jamais rien donné. Je le partage avec tout le monde. »", Color(1.0, 0.95, 0.75), 0.75, 5.0))
	_later(7.0, func():
		Save.story["tresor_ok"] = true
		Save.save_game()
		_gain(25, at + Vector3(0, 0.6, 0))
		_text(at + Vector3(0, 1.2, 0), "Le trésor de personne : terminé", Color(0.8, 1.0, 0.8), 0.9, 4.0)
		v._pico("Le trésor portait malheur parce que personne ne voulait le partager. Maintenant il est à tout le monde. Ma tête a dégonflé, aussi."))


# --- Pico veut une maison ----------------------------------------------------------------------------------------
## Un petit terrain à côté de la boutique : à chaque chapitre terminé, on ajoute un souvenir de la région.

func _pico_house() -> void:
	var y := Island.height(PHOUSE.x, PHOUSE.y)
	_house = Node3D.new()
	_house.name = "MaisonDePico"
	v.add_child(_house)
	_house.position = Vector3(PHOUSE.x, y, PHOUSE.y)
	var b := Builder.new()
	b.box(Vector3(2.2, 0.1, 2.2), Vector3(0, 0.05, 0), Color(0.75, 0.62, 0.45), false)
	b.box(Vector3(0.06, 0.7, 0.06), Vector3(1.2, 0.35, 1.2), Color(0.55, 0.38, 0.25), false)
	b.box(Vector3(0.7, 0.4, 0.04), Vector3(1.2, 0.8, 1.22), Color(0.95, 0.9, 0.75), false)
	b.build(_house, Toon.vertex_color(0.01), "Terrain")
	VB.label(_house, "TERRAIN\nRÉSERVÉ À PICO", Vector3(1.2, 0.8, 1.25), 0.0025, Color(0.25, 0.15, 0.1), 40)
	for i in HOUSE_STEPS.size():
		if _s("phouse_%d" % i):
			_house_piece(i)
	v.x.hotspot(_house, Vector3(0, 1.4, 1.3), "Ajouter un souvenir à la maison de Pico", _house_add, func(): return _house_next() >= 0, 3.4, 3.2)
	v.x.hotspot(_house, Vector3(0, 1.4, 1.3), "Le terrain de Pico (il manque des souvenirs)", func():
		v._pico("Il me faut un souvenir de chaque région où on a fini quelque chose. Je ne suis pas difficile. Je suis exigeant. Ce n'est pas pareil."), func(): return _house_next() < 0 and not _s("maison_pico"), 3.4, 3.2)
	v.x.hotspot(_house, Vector3(0, 1.4, 1.3), "Sonner chez Pico", func():
		Bells.play(v.world, "ding", 0.0, _house.global_position + Vector3(0, 1.2, 0), -2.0)
		v._pico(["C'est pour quoi ? Ah, c'est toi. Entre, mais essuie tes pieds. Enfin, tes mains. Enfin, tout.", "Je ne suis pas là. Je suis dedans. C'est différent.", "Ma maison est petite, mais elle a cinq souvenirs. Les châteaux n'en ont qu'un : celui d'avoir été grands."][randi() % 3]), func(): return _s("maison_pico"), 2.0, 3.2)


func _house_next() -> int:
	for i in HOUSE_STEPS.size():
		if not _s("phouse_%d" % i):
			return i if _s(HOUSE_STEPS[i][0]) else -1
	return -1


func _house_add() -> void:
	var i := _house_next()
	if i < 0:
		return
	Save.story["phouse_%d" % i] = true
	Save.save_game()
	_house_piece(i)
	Fx.puff(v.world, _house.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.95, 0.7))
	Bells.play(v.world, "marimba", 261.63 * pow(1.1225, i * 2), _house.global_position + Vector3(0, 1.0, 0), -2.0)
	_text(_house.global_position + Vector3(0, 2.6, 0), HOUSE_STEPS[i][1], Color(1.0, 0.95, 0.7), 0.85, 3.5)
	_later(1.5, func(): v._pico(HOUSE_STEPS[i][2]))
	var done := true
	for k in HOUSE_STEPS.size():
		if not _s("phouse_%d" % k):
			done = false
	if done and not _s("maison_pico"):
		_later(6.0, func():
			Save.story["maison_pico"] = true
			Save.save_game()
			_gain(20, _house.global_position + Vector3(0, 3.0, 0))
			_text(_house.global_position + Vector3(0, 3.6, 0), "Pico veut une maison : terminé", Color(0.8, 1.0, 0.8), 0.9, 4.0)
			v._pico("J'ai une maison. Moi. Une page qui a une adresse. Je vais recevoir du courrier ! Des factures ! Je suis tellement content."))


func _house_piece(i: int) -> void:
	var b := Builder.new()
	match i:
		0:
			# murs + porte du phare (rayée rouge et blanc)
			b.box(Vector3(1.4, 1.1, 1.2), Vector3(0, 0.65, 0), Color(0.96, 0.94, 0.88), true)
			for k in 3:
				b.box(Vector3(0.42, 0.12, 0.04), Vector3(0, 0.3 + k * 0.24, 0.62), Color(0.9, 0.25, 0.25), false)
		1:
			# terrasse en planche de pont
			b.box(Vector3(1.8, 0.08, 0.5), Vector3(0, 0.14, 0.9), Color(0.62, 0.45, 0.28), false)
			b.box(Vector3(0.06, 0.3, 0.06), Vector3(-0.85, 0.3, 1.12), Color(0.5, 0.35, 0.22), false)
			b.box(Vector3(0.06, 0.3, 0.06), Vector3(0.85, 0.3, 1.12), Color(0.5, 0.35, 0.22), false)
		2:
			# fenêtre-bulle
			b.sphere(0.24, Vector3(0.48, 0.85, 0.6), Color(0.6, 0.85, 1.0), Vector3(1, 1, 0.3), Basis(), 10)
		3:
			# toit et clochette
			b.prism(Vector3(1.7, 0.6, 1.5), Vector3(0, 1.5, 0), Color(0.85, 0.35, 0.4))
			b.sphere(0.1, Vector3(-0.5, 1.05, 0.65), Color(0.95, 0.78, 0.3), Vector3(1, 1.1, 1), Basis(), 8)
		4:
			# girouette-aiguille
			b.box(Vector3(0.04, 0.6, 0.04), Vector3(0, 2.1, 0), Color(0.3, 0.3, 0.35), false)
			b.box(Vector3(0.5, 0.05, 0.03), Vector3(0.12, 2.3, 0), Color(0.9, 0.75, 0.3), false, Basis(Vector3.BACK, 0.4))
	b.build(_house, Toon.vertex_color(0.01), "Piece%d" % i)
