extends Node
## v47 : tout ce avec quoi on peut jouer en plus.
##  - objets « interactifs » (on les vise + gâchette, ou clic au PC) : lampes,
##    tiroirs, frigo, télé, armoire, livres, clochettes de comptoir, horloge à coucou,
##    boîte à musique, chat qui ronronne, lunette d'Éléonore, caisse enregistreuse,
##    distributeur de tickets, fontaine à vœux, heurtoirs de porte...
##  - objets « cassables » : jarres, pots et caisses (épée ou objet lancé)
##  - nouveaux objets à attraper : pommes, croissants et petits pains (qui repoussent,
##    et redonnent un cœur), tasses, théière, coussins, cailloux à ricochets, quilles et
##    boule de bowling, boules de neige, clochettes.
## Un seul nœud, qui se réveille 5 fois par seconde (pas de travail à chaque image).

const Interactif := preload("res://scripts/interactif.gd")
const Cassable := preload("res://scripts/cassable.gd")
const Props := preload("res://scripts/props.gd")
const Builder := preload("res://scripts/builder.gd")
const Toon := preload("res://scripts/toon.gd")
const Fx := preload("res://scripts/fx.gd")
const Save := preload("res://scripts/save.gd")
const Bells := preload("res://scripts/bells.gd")
const Island := preload("res://scripts/island.gd")
const VB := preload("res://scripts/village_build.gd")

const TICK := 0.2
const INK := Color(0.13, 0.08, 0.17)
const FL := 0.03
const LAMP_ON := Color(1.0, 0.93, 0.62)
const LAMP_OFF := Color(0.5, 0.5, 0.48)
const C5 := 523.25

# --- Les textes -------------------------------------------------------------------------------------

const KNOCK := {
	"AUBÉPINE": ["« Si c'est pour le pont, il est à NOUS. »", "« On n'achète rien. Sauf des ponts. »", "« Revenez avec un acte notarié. »"],
	"RONCEVAL": ["« Si c'est pour le pont, il est à NOUS. »", "« Les Aubépine vous envoient ? Dites-leur que non. »", "« Toc toc toi-même. »"],
	"GREFFE": ["« Remplissez d'abord le formulaire de frappe. En trois exemplaires. »", "« Le greffe est fermé. Il était ouvert hier. Il le sera avant-hier. »"],
	"BOULANGERIE DU LEVAIN": ["« La pâte lève. Revenez quand elle sera debout. »", "« On ne frappe pas une boulangerie. On la renifle. »"],
	"LE PETIT NAVIRE": ["« Ohé ! ... Non, rien. Juste ohé. »", "« Le navire est à quai. Le capitaine aussi. Tout le monde est à quai. »"],
	"CHEZ HORTENSE": ["« Entrez ! ... Ah non, c'est fermé. Mais l'intention y était. »", "« Il y a deux tasses de thé. Une pour vous, si vous trouvez la porte. »"],
	"L'ABRI DE LÉO": ["(un très long soupir)", "« Je suis triste pour quelqu'un d'autre. Revenez plus tard. »"],
	"MAIRIE": ["« Revenez à 9 h 00. Pile. »", "« Il est 9 h 00 et une seconde. C'est fermé. »"],
	"HORLOGERIE DU QUART": ["« Tic. Tac. Toc ? Ah, c'est vous. »", "« Vous avez trois secondes de retard. On vous pardonne. Cette fois. »"],
	"PÂTISSERIE DE 16H": ["« Il est 16 h 01. C'est fermé pour goûter. »", "« Chut, on mange. »"],
	"SALLE DES RÉUNIONS": ["« Chut ! On est en réunion depuis 1987. »", "« Point 4 de l'ordre du jour : qui frappe à la porte ? »"],
	"MAISON BLEUE": ["« Je suis dehors ! Juste à côté de vous ! »", "« Frappez moins fort, la peinture est fraîche. »"],
}
const KNOCK_ANY := ["« Y'a personne ! »", "« Revenez mardi. »", "« Qui est là ? ... Ah non, pas vous. »"]
const TV := ["ÉPISODE 1043\nLe cocotier\nse repose", "MÉTÉO\nDemain : hier,\navec des averses", "DOCUMENTAIRE\nLa vie secrète\ndes coquillages",
	"TÉLÉ-ACHAT\nUn mardi neuf !\n(livré mercredi)", "DESSIN ANIMÉ\nPico et le\ncanard géant", "INFOS\nRien ne s'est passé.\nEn direct."]
const MANGA := ["Tome 12 : le héros oublie son prénom. Il le retrouve page 200, dans sa poche.",
	"Tome 3 : « Cette fois, c'est ma VRAIE forme finale. » (c'est la sixième)",
	"Tome 7 : un chapitre entier où ils mangent des ramen. Le meilleur.", "Tome 1 : il manque la dernière page. Évidemment."]
const ARMOIRE := ["Des chaussettes. Que des chaussettes.", "Un costume de héros. Taille : petit héros.",
	"Un monstre ! ... Ah non, c'est un manteau.", "Un écho. « ...cho ...cho »"]
const BASILE := ["J'arrive ! ... Ah, j'étais déjà là.", "Une baguette ? Elle sera prête hier.",
	"Les croissants sont gratuits pour les gens qui sonnent. Donc pour vous.", "Ding ! Pardon, je réponds toujours aux cloches."]
const FLOUR := ["Hé ! C'est de la farine de mardi, ça !", "Doucement ! La farine a des sentiments.", "Vous allez finir en baguette, à force."]
const DRAWER := ["Des vis. Elles ont l'air de s'ennuyer.", "Un mètre ruban qui mesure 99 cm. Personne n'a rien dit.",
	"Une clé à molette, une clé de douze, et une clé de sol."]
const VISE := ["L'étau serre... rien. Il a l'air très satisfait.", "CRRRRR. Voilà. C'est serré.", "« Ne pas toucher à l'étau » — c'était écrit en tout petit."]
const COUCOU := ["COUCOU ! Il est... peut-être.", "COUCOU ! (avec un peu de retard)", "COUCOU ! ... Hier ?", "COU... Non, rien. Fausse alerte."]
const PETRO_BOX := ["Cette mélodie... je l'ai entendue mardi. Ou je l'entendrai.", "Ma boîte à musique ne joue que pour les gens patients.", "Encore ? Bon. Mais c'est la dernière. Jusqu'à la prochaine."]
const CAT := ["Rrrrrr...", "Le chat ouvre un œil. Il le referme. Message reçu.", "Mrrrou ?", "Le chat s'étire. Il a l'air de savoir quelque chose."]
const BOOKS := ["« Comment perdre un mardi en dix leçons »", "« Le thé, ce héros méconnu »", "« Tricoter avec des souvenirs (niveau 2) »",
	"« Mémoires d'une théière » — préface de la théière", "« Hier, demain et autres pays lointains »"]
const SKY := ["On voit le phare. Sa lumière tourne... dans le bon sens. Pour l'instant.", "Une étoile fait coucou. Non, c'est un goéland.",
	"Il y a une petite note collée sur la lunette : « Le mardi, c'est par là. »", "Le ciel est rangé par ordre alphabétique. Très bien tenu."]
const BARNABE := ["Un client ! ... Ah, c'est encore toi.", "On sonne, on achète. C'est la règle.", "La clochette est à vendre aussi. 40 coquillages."]
const REGISTER := ["CHING ! Elle affiche 0,00. Elle a l'air fière.", "CHING ! Vide. Comme promis.", "CHING ! La caisse vous rend... un bouton."]
const BIN := ["Une moitié de parapluie (la moitié sèche).", "Un écho d'occasion. Un peu usé.", "Un mode d'emploi pour un objet qui n'existe pas.",
	"Une chaussette orpheline. Elle a l'air triste.", "Une boîte vide, avec marqué « RIEN ». Contenu conforme."]
const FIRE := ["Ahhh... C'est chaud. Le feu a l'air de bien vous aimer.", "Le feu crépite. On dirait qu'il raconte une histoire.", "Vous vous réchauffez. Vos chaussettes vous remercient."]
const WISHES := ["PLOUF ! Vœu enregistré. Délai de traitement : mardi.", "PLOUF ! La fontaine fait « hmm ». C'est bon signe.",
	"PLOUF ! Vœu reçu. Il est en tête de la file d'attente. Enfin, presque.", "PLOUF ! Un poisson invisible a l'air intéressé.",
	"PLOUF ! « Votre vœu est important pour nous. »", "PLOUF ! La fontaine vous fait un clin d'œil."]
const FROG := ["CROA !", "« Je suis un prince. ... Non, je blague. »", "La grenouille vous regarde avec beaucoup de respect.", "CROA CROA ! (traduction : bonjour)"]

static var inst: Node

var world: Node3D
var player
var house
var v
var _t := 0.0
var _regrow: Array = []        # [{kind, pos, node, wait, t}]
var pins: Array = []
var _bowl_t := -1.0
var _bowl_label: Label3D
var _bowl_ball: RigidBody3D
var _rico_label: Label3D
var _rico_shown := -1
var _fridge_t := -9999.0
var _rng := RandomNumberGenerator.new()


func setup(p_world: Node3D, p_player, p_house, p_village) -> void:
	inst = self
	world = p_world
	player = p_player
	house = p_house
	v = p_village
	_rng.randomize()
	if house:
		_house_things()
	if v:
		_bakery()
		_workshop()
		_petronille()
		_ruin()
		_barnabe()
		_town()
		_sky()
	_island()


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = TICK
	if player == null or not is_instance_valid(player) or player.camera == null:
		return
	var cam: Vector3 = player.camera.global_position
	Interactif.update_near(cam)
	_update_regrow(cam)
	_update_bowling()
	var best := int(Save.story.get("ricochet_best", 0))
	if _rico_label and best != _rico_shown:
		_rico_shown = best
		_rico_label.text = "RICOCHETS\nRecord : %d" % best


# =====================================================================================================
# Outils
# =====================================================================================================

## Crée un objet interactif sous parent, à la position locale pos.
func make(parent: Node3D, pos: Vector3, size: Vector3, hint: String, cb: Callable, hint_y := 0.25) -> Interactif:
	var it := Interactif.new()
	it.name = "Objet"
	parent.add_child(it)
	it.position = pos
	it.setup(size, hint, cb, hint_y)
	return it


func _node(parent: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	n.rotation.y = yaw
	return n


func _say_at(pos: Vector3, text: String, col := Color(1.0, 0.95, 0.75), size := 0.5, life := 2.6) -> void:
	Fx.text(world, pos, text, col, size, life)


func _npc_say(id: String, text: String) -> void:
	for sp in v.speakers:
		if sp["id"] == id and is_instance_valid(sp["node"]):
			v._say(sp["node"], text)
			return


static func _cycle(list: Array, n: int) -> String:
	return list[posmod(n - 1, list.size())]


func _once(key: String) -> bool:
	if Save.story.get(key, false):
		return false
	Save.story[key] = true
	Save.save_game()
	return true


func _give(pos: Vector3, n: int) -> void:
	Save.shells += n
	Save.save_game()
	Bells.play(world, "coin", 0.0, pos, -4.0)
	Fx.text(world, pos + Vector3(0, 0.3, 0), "+%d coquillage%s" % [n, "s" if n > 1 else ""], Color(1.0, 0.75, 0.85), 0.6, 1.4)


func _later(t: float, c: Callable) -> void:
	get_tree().create_timer(t).timeout.connect(c)


## Plateau invisible sur lequel on peut poser des objets (tables sans collision).
func _top(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.name = "Plateau"
	parent.add_child(sb)
	sb.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)


## Un objet à attraper qui repousse (un peu plus tard) quand on l'a mangé ou rangé.
func grow(kind: String, pos: Vector3, wait := 45.0) -> void:
	var rb := Props.make(world, kind, pos)
	_regrow.append({"kind": kind, "pos": pos, "node": rb, "wait": wait, "t": 0.0})


func _update_regrow(cam: Vector3) -> void:
	for r in _regrow:
		if is_instance_valid(r["node"]):
			continue
		r["t"] = float(r["t"]) + TICK
		var p: Vector3 = r["pos"]
		if float(r["t"]) < float(r["wait"]) or cam.distance_to(p) < 6.0:
			continue
		r["node"] = Props.make(world, r["kind"], p)
		r["t"] = 0.0


## Lampe : une ampoule qu'on allume et qu'on éteint (et la vraie lumière, s'il y en a une).
func lamp_bulb(parent: Node3D, bulb_pos: Vector3, r: float, it_pos: Vector3, it_size: Vector3, light: Light3D = null, visual: Node3D = null) -> Interactif:
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	bulb.mesh = sm
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(bulb)
	bulb.position = bulb_pos
	var it := make(parent, it_pos, it_size, "Éteindre la lampe", func(o):
		o.state = not o.state
		Bells.play(world, "click", 0.0, o.global_position, -2.0)
		_lamp_look(o, bulb, light), 0.12)
	it.state = true
	it.reach = 3.8
	it.visual = visual
	_lamp_look(it, bulb, light)
	return it


func _lamp_look(o, bulb: MeshInstance3D, light: Light3D) -> void:
	bulb.material_override = Toon.unlit(LAMP_ON) if o.state else Toon.flat(LAMP_OFF)
	o.set_hint("Éteindre la lampe" if o.state else "Allumer la lampe")
	if light:
		light.visible = o.state


## Lampe suspendue (fil, abat-jour, ampoule) : top = point d'accroche.
func hanging_lamp(parent: Node3D, top: Vector3, shade: Color, cord := 0.5, light: Light3D = null) -> Interactif:
	var n := _node(parent, top)
	var b := Builder.new()
	b.cylinder(0.008, 0.008, cord, Vector3(0, -cord * 0.5, 0), INK, Basis(), 4)
	b.cylinder(0.07, 0.24, 0.2, Vector3(0, -cord - 0.1, 0), shade, Basis(), 12)
	b.torus(0.225, 0.25, Vector3(0, -cord - 0.2, 0), shade.darkened(0.25), Basis())
	b.build(n, Toon.vertex_color(0.006), "Lampe")
	return lamp_bulb(parent, top + Vector3(0, -cord - 0.21, 0), 0.065, top + Vector3(0, -cord - 0.13, 0), Vector3(0.55, 0.4, 0.55), light, n)


## Tiroir qui coulisse (dir = sens de sortie, dans le repère du parent).
func drawer(parent: Node3D, pos: Vector3, yaw: float, front: Vector3, col: Color, out := 0.28, fill := Callable()) -> Node3D:
	var n := _node(parent, pos, yaw)
	var b := Builder.new()
	b.box(Vector3(front.x, front.y, 0.03), Vector3(0, 0, 0), col, false)
	b.box(Vector3(0.14, 0.025, 0.03), Vector3(0, 0, 0.025), Color(0.85, 0.8, 0.6), false)
	b.box(Vector3(front.x - 0.04, 0.02, out + 0.05), Vector3(0, -front.y * 0.4, -(out + 0.05) * 0.5), col.darkened(0.3), false)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(0.015, front.y * 0.6, out + 0.05), Vector3(sx * (front.x * 0.5 - 0.03), -front.y * 0.15, -(out + 0.05) * 0.5), col.darkened(0.2), false)
	if fill.is_valid():
		fill.call(b, out)
	b.build(n, Toon.vertex_color(0.005), "Tiroir")
	n.set_meta("closed", pos)
	n.set_meta("out", out)
	return n


func _slide(dr: Node3D, open: bool) -> void:
	var p0: Vector3 = dr.get_meta("closed")
	var out: float = dr.get_meta("out")
	var dirv := Basis(Vector3.UP, dr.rotation.y) * Vector3(0, 0, 1)
	var tw := dr.create_tween()
	tw.tween_property(dr, "position", p0 + dirv * (out if open else 0.0), 0.25).set_trans(Tween.TRANS_CUBIC)


## Jarre / pot / caisse cassable (posée au sol, pos = point au sol dans le repère du parent).
func breakable(parent: Node3D, pos: Vector3, uid: String, kind := "jarre", col := Color(0.85, 0.5, 0.32)) -> Cassable:
	var c := Cassable.new()
	c.name = "Cassable"
	c.kind = kind
	c.uid = uid
	c.color = col
	parent.add_child(c)
	c.position = pos
	var vis := Node3D.new()
	c.add_child(vis)
	var b := Builder.new()
	var cs := CollisionShape3D.new()
	if kind == "caisse":
		var s := 0.5
		b.box(Vector3(s, s, s), Vector3(0, s * 0.5, 0), col, false)
		for k in 3:
			b.box(Vector3(s + 0.02, 0.05, s + 0.02), Vector3(0, 0.05 + k * 0.2, 0), col.darkened(0.25), false)
		b.box(Vector3(0.06, s * 1.2, 0.04), Vector3(0, s * 0.5, s * 0.5 + 0.01), col.darkened(0.2), false, Basis(Vector3.BACK, 0.85))
		b.box(Vector3(0.06, s * 1.2, 0.04), Vector3(0, s * 0.5, -s * 0.5 - 0.01), col.darkened(0.2), false, Basis(Vector3.BACK, -0.85))
		var bx := BoxShape3D.new()
		bx.size = Vector3(s, s, s)
		cs.shape = bx
		cs.position = Vector3(0, s * 0.5, 0)
		c.radius = 0.3
	else:
		b.cylinder(0.1, 0.12, 0.06, Vector3(0, 0.03, 0), col.darkened(0.15), Basis(), 10)
		b.sphere(0.2, Vector3(0, 0.25, 0), col, Vector3(1.0, 1.15, 1.0), Basis(), 12)
		b.cylinder(0.075, 0.1, 0.12, Vector3(0, 0.48, 0), col, Basis(), 10)
		b.torus(0.07, 0.1, Vector3(0, 0.54, 0), col.darkened(0.12), Basis())
		b.cylinder(0.205, 0.205, 0.05, Vector3(0, 0.27, 0), col.lightened(0.25), Basis(), 12)
		for k in 5:
			var a := k * TAU / 5.0
			b.sphere(0.025, Vector3(cos(a) * 0.205, 0.32, sin(a) * 0.205), col.darkened(0.3), Vector3(1, 1, 1), Basis(), 5)
		var cy := CylinderShape3D.new()
		cy.radius = 0.2
		cy.height = 0.56
		cs.shape = cy
		cs.position = Vector3(0, 0.28, 0)
		c.radius = 0.27
	b.build(vis, Toon.vertex_color(0.008), "Mesh")
	c.mesh = vis
	c.add_child(cs)
	return c


## Heurtoir doré sur une porte fermée : on frappe, quelqu'un répond de l'intérieur.
func knocker(parent: Node3D, pos: Vector3, lines: Array) -> void:
	var n := _node(parent, pos)
	var b := Builder.new()
	var gold := Color(0.95, 0.78, 0.3)
	b.cylinder(0.04, 0.04, 0.02, Vector3(0, 0.07, -0.01), gold.darkened(0.2), Basis(Vector3.RIGHT, PI * 0.5), 10)
	b.torus(0.012, 0.055, Vector3(0, 0.0, 0.01), gold, Basis(Vector3.RIGHT, PI * 0.5))
	b.build(n, Toon.vertex_color(0.004), "Heurtoir")
	var it := make(parent, pos + Vector3(0, -0.15, 0.06), Vector3(0.9, 1.3, 0.12), "Frapper à la porte", func(o):
		var p: Vector3 = o.global_position
		Bells.play(world, "wood", 0.0, p, 0.0)
		_later(0.2, func(): Bells.play(world, "wood", 0.0, p, 0.0))
		Fx.text(world, p + Vector3(0, 0.9, 0), "TOC TOC !", Color(1.0, 0.9, 0.6), 0.6, 0.9)
		var line := _cycle(lines, o.uses)
		_later(1.1, func(): _say_at(p + Vector3(0, 1.5, 0), line, Color(0.9, 0.95, 1.0), 0.45, 3.2)), 0.1)
	it.visual = n


# =====================================================================================================
# La maison
# =====================================================================================================

func _house_things() -> void:
	# Lampe du salon (la vraie lumière) et lampe de bureau de la chambre
	hanging_lamp(house, Vector3(-2.2, FL + 3.0, 0.0), Color(1.0, 0.72, 0.4), 0.35, house.light_main)
	lamp_bulb(house, Vector3(2.7, FL + 1.12, 3.6), 0.045, Vector3(2.7, FL + 1.12, 3.6), Vector3(0.4, 0.4, 0.4), house.light_bed)
	# La télé : on zappe
	make(house, Vector3(0.66, FL + 0.95, 1.8), Vector3(0.14, 0.8, 1.3), "Changer de chaîne", func(o):
		if house.tv_label:
			house.tv_label.text = _cycle(TV, o.uses)
		Bells.play(world, "blip", 0.0, o.global_position, -4.0))
	# Le frigo : la porte s'ouvre, et parfois il y a un petit quelque chose
	var hinge := _node(house, Vector3(-1.5, FL, -3.14))
	var fb := Builder.new()
	fb.box(Vector3(0.8, 1.86, 0.05), Vector3(0.4, 0.95, 0.025), Color(0.64, 0.88, 1.0), false)
	fb.box(Vector3(0.05, 0.5, 0.05), Vector3(0.7, 1.3, 0.075), Color(0.96, 0.96, 0.98), false)
	var mag := [Color(1, 0.4, 0.4), Color(1, 0.9, 0.3), Color(0.5, 0.9, 0.5), Color(0.9, 0.5, 1)]
	for k in 4:
		fb.box(Vector3(0.1, 0.1, 0.02), Vector3(0.2 + (k % 2) * 0.2, 1.1 + (k / 2) * 0.3, 0.06), mag[k], false)
	fb.build(hinge, Toon.vertex_color(0.006), "PorteFrigo")
	var ib := Builder.new()
	ib.box(Vector3(0.72, 1.72, 0.012), Vector3(-1.1, FL + 0.95, -3.143), Color(0.95, 0.97, 1.0), false)
	for y in [0.55, 1.05, 1.5]:
		ib.box(Vector3(0.7, 0.02, 0.07), Vector3(-1.1, FL + y, -3.11), Color(0.82, 0.9, 1.0), false)
	ib.cylinder(0.035, 0.035, 0.16, Vector3(-1.32, FL + 0.64, -3.11), Color(0.98, 0.98, 1.0), Basis(), 8)
	ib.cylinder(0.08, 0.08, 0.06, Vector3(-0.95, FL + 1.09, -3.1), Color(1.0, 0.75, 0.85), Basis(), 10)
	ib.sphere(0.04, Vector3(-0.9, FL + 1.55, -3.1), Color(0.5, 0.85, 0.3), Vector3(1, 1, 0.6), Basis(), 6)
	ib.sphere(0.045, Vector3(-1.2, FL + 1.56, -3.1), Color(1.0, 0.6, 0.2), Vector3(1, 1, 0.6), Basis(), 6)
	ib.build(house, Toon.vertex_color(0.004), "DedansFrigo")
	make(house, Vector3(-1.1, FL + 1.0, -3.07), Vector3(0.8, 1.6, 0.1), "Ouvrir le frigo", func(o):
		o.state = not o.state
		var tw := hinge.create_tween()
		tw.tween_property(hinge, "rotation:y", -1.9 if o.state else 0.0, 0.35).set_trans(Tween.TRANS_BACK)
		Bells.play(world, "wood", 0.0, o.global_position, -8.0)
		o.set_hint("Fermer le frigo" if o.state else "Ouvrir le frigo")
		if not o.state:
			return
		var now := Time.get_ticks_msec() / 1000.0
		var top: Vector3 = o.global_position + Vector3(0, 1.0, 0.3)
		if now - _fridge_t > 90.0:
			_fridge_t = now
			var kind: String = ["pomme", "pomme", "croissant", "glace"][_rng.randi() % 4]
			Props.make(world, kind, house.to_global(Vector3(-1.1, FL + 1.15, -2.75)))
			_say_at(top, {"pomme": "Une pomme ! Elle avait l'air de vous attendre.", "croissant": "Un croissant ! (Basile passe en douce, la nuit)", "glace": "Une glace ! Elle était là depuis l'été dernier."}[kind])
		else:
			_say_at(top, ["Un yaourt de l'an dernier. Il a l'air content.", "Rien. Le frigo se remplit tout seul, mais pas tout de suite.", "De la lumière. C'est déjà ça."][_rng.randi() % 3]))
	# L'armoire, le chat-patate, le lit, les mangas
	make(house, Vector3(4.27, FL + 1.0, 2.5), Vector3(0.08, 1.8, 1.3), "Ouvrir l'armoire", func(o):
		Bells.play(world, "wood", 0.0, o.global_position, -6.0)
		_say_at(o.global_position + Vector3(0, 0.9, 0), _cycle(ARMOIRE, o.uses)))
	make(house, Vector3(2.0, FL + 0.7, -3.3), Vector3(0.85, 1.3, 0.85), "Câliner le chat-patate", func(o):
		Bells.play(world, "meow", 0.0, o.global_position, -4.0)
		Fx.puff(world, o.global_position + Vector3(0, 0.6, 0), Color(1.0, 0.75, 0.8))
		_say_at(o.global_position + Vector3(0, 1.0, 0), ["Mrrrou ?", "Le chat-patate ronronne. Enfin, il fait « prrt ».", "Il est tout doux. Et un peu patate."][posmod(o.uses - 1, 3)]))
	make(house, Vector3(4.05, FL + 0.66, -2.35), Vector3(1.5, 0.3, 1.5), "Faire une petite sieste", func(o):
		var p: Vector3 = o.global_position + Vector3(0, 0.8, 0)
		_say_at(p, "Zzz...", Color(0.75, 0.85, 1.0), 0.6, 1.5)
		_later(1.6, func(): _say_at(p + Vector3(0, 0.2, 0), "Zzzzz... (on rêve d'un mardi)", Color(0.75, 0.85, 1.0), 0.55, 1.8))
		_later(3.6, func():
			player.hearts = 5
			Bells.play(world, "sparkle", 0.0, p, -4.0)
			_say_at(p, "Quelle sieste ! Tu te sens tout neuf.", Color(1.0, 0.9, 0.5), 0.55, 2.5)))
	make(house, Vector3(-3.05, FL + 0.56, 1.45), Vector3(0.36, 0.22, 0.4), "Lire un manga", func(o):
		_say_at(o.global_position + Vector3(0, 0.7, 0), _cycle(MANGA, o.uses), Color(1.0, 0.95, 0.8), 0.45, 4.0))
	# Deux coussins pour une bataille de polochons
	Props.make(world, "coussin", house.to_global(Vector3(3.65, FL + 0.85, -3.25)))
	Props.make(world, "coussin", house.to_global(Vector3(4.45, FL + 0.85, -3.2)))


# =====================================================================================================
# Port-Biscornu : les intérieurs
# =====================================================================================================

func _bakery() -> void:
	var n: Node3D = v.nodes["boulangerie"]
	var bell := _node(n, Vector3(-0.55, 1.067, 0.55))
	var bb := Builder.new()
	bb.cylinder(0.07, 0.08, 0.015, Vector3(0, 0.008, 0), Color(0.3, 0.25, 0.25), Basis(), 12)
	bb.sphere(0.06, Vector3(0, 0.03, 0), Color(0.95, 0.78, 0.3), Vector3(1, 0.85, 1), Basis(), 10)
	bb.sphere(0.014, Vector3(0, 0.085, 0), Color(0.95, 0.78, 0.3), Vector3.ONE, Basis(), 6)
	bb.build(bell, Toon.vertex_color(0.005), "Clochette")
	var plate := Builder.new()
	plate.cylinder(0.2, 0.2, 0.012, Vector3(0.52, 1.073, 0.52), Color(0.97, 0.97, 1.0), Basis(), 14)
	plate.build(n, Toon.vertex_color(0.004), "Assiette")
	_top(n, Vector3(0, 1.033, 0.4), Vector3(3.4, 0.07, 0.8))
	var it := make(n, Vector3(-0.55, 1.15, 0.55), Vector3(0.22, 0.2, 0.22), "Sonner la clochette", func(o):
		Bells.play(world, "ding", 0.0, o.global_position, -2.0)
		_npc_say("basile", _cycle(BASILE, o.uses)), 0.12)
	it.visual = bell
	for k in 3:
		grow("croissant", n.to_global(Vector3(0.36 + k * 0.17, 1.13, 0.5 + (k % 2) * 0.06)), 40.0)
	make(n, Vector3(-1.62, 0.55, 1.68), Vector3(1.0, 1.05, 0.9), "Taper dans le sac de farine", func(o):
		var p: Vector3 = o.global_position + Vector3(0, 0.45, 0)
		Fx.puff(world, p, Color(1, 1, 1))
		Fx.text(world, p + Vector3(0, 0.3, 0), "POUF !", Color(1, 1, 1), 0.7, 0.8)
		if o.uses == 1 or o.uses % 4 == 0:
			_npc_say("basile", FLOUR[(o.uses / 4) % FLOUR.size()]))


func _workshop() -> void:
	var n: Node3D = v.nodes["atelier"]
	var ix := 2.28
	var dr := drawer(n, Vector3(-ix + 0.565, 0.66, 0.75), PI * 0.5, Vector3(0.42, 0.2, 0), Color(0.75, 0.22, 0.2), 0.3, func(b: Builder, out: float):
		for k in 6:
			b.cylinder(0.01, 0.01, 0.045, Vector3(-0.12 + (k % 3) * 0.08, -0.06, -0.1 - (k / 3) * 0.12), Color(0.75, 0.75, 0.8), Basis(Vector3.RIGHT, PI * 0.5), 6)
		b.box(Vector3(0.05, 0.025, 0.16), Vector3(0.1, -0.065, -0.2), Color(0.95, 0.8, 0.25), false))
	make(n, Vector3(-ix + 0.62, 0.66, 0.75), Vector3(0.12, 0.24, 0.46), "Ouvrir le tiroir", func(o):
		o.state = not o.state
		_slide(dr, o.state)
		Bells.play(world, "wood", 0.0, o.global_position, -6.0)
		o.set_hint("Fermer le tiroir" if o.state else "Ouvrir le tiroir")
		if not o.state:
			return
		var p: Vector3 = o.global_position + Vector3(0, 0.55, 0)
		if _once("obj_tiroir_atelier"):
			_say_at(p, "Un tournevis pour des vis pas encore inventées... et des coquillages !")
			_give(p, 3)
		else:
			_say_at(p, _cycle(DRAWER, o.uses / 2)))
	make(n, Vector3(-1.45, 1.06, -0.95), Vector3(0.32, 0.26, 0.3), "Tourner l'étau", func(o):
		Bells.play(world, "wood", 0.0, o.global_position, -8.0)
		Fx.text(world, o.global_position + Vector3(0, 0.35, 0), "CRRRRR", Color(0.85, 0.85, 0.95), 0.5, 0.7)
		_later(0.6, func(): _say_at(o.global_position + Vector3(0, 0.7, 0), _cycle(VISE, o.uses))), 0.12)
	hanging_lamp(n, Vector3(0, 2.86, -0.89), Color(0.35, 0.58, 0.5), 0.5)


func _petronille() -> void:
	var n: Node3D = v.nodes["petronille"]
	var ix := 2.28
	_top(n, Vector3(0, 0.815, -0.2), Vector3(0.86, 0.04, 0.86))
	Props.make(world, "theiere", n.to_global(Vector3(-0.18, 0.93, -0.02)))
	Props.make(world, "tasse", n.to_global(Vector3(0.14, 0.9, 0.12)))
	Props.make(world, "tasse", n.to_global(Vector3(-0.32, 0.9, -0.42)))
	# L'horloge à coucou (sur le mur de gauche)
	var ck := _node(n, Vector3(-ix + 0.07, 2.0, 1.3), PI * 0.5)
	var b := Builder.new()
	var wood := Color(0.55, 0.35, 0.22)
	b.box(Vector3(0.36, 0.42, 0.13), Vector3(0, 0, 0), wood, false)
	b.prism(Vector3(0.48, 0.2, 0.17), Vector3(0, 0.31, 0), wood.darkened(0.2))
	b.sphere(0.03, Vector3(0, 0.42, 0.04), Color(0.4, 0.6, 0.3), Vector3(2, 1, 1), Basis(), 6)
	b.cylinder(0.11, 0.11, 0.02, Vector3(0, -0.04, 0.07), Color(0.98, 0.95, 0.85), Basis(Vector3.RIGHT, PI * 0.5), 14)
	for k in 12:
		var a := k * TAU / 12.0
		b.box(Vector3(0.01, 0.018, 0.01), Vector3(sin(a) * 0.085, -0.04 + cos(a) * 0.085, 0.082), INK, false, Basis(Vector3.BACK, -a))
	b.box(Vector3(0.012, 0.07, 0.01), Vector3(0.0, -0.01, 0.086), INK, false)
	b.box(Vector3(0.05, 0.012, 0.01), Vector3(0.02, -0.04, 0.088), INK, false)
	b.box(Vector3(0.09, 0.08, 0.02), Vector3(0, 0.14, 0.06), Color(0.2, 0.12, 0.1), false)
	b.box(Vector3(0.012, 0.3, 0.01), Vector3(0, -0.36, 0.04), Color(0.85, 0.7, 0.3), false)
	b.cylinder(0.05, 0.05, 0.015, Vector3(0, -0.52, 0.045), Color(0.85, 0.7, 0.3), Basis(Vector3.RIGHT, PI * 0.5), 10)
	for sx in [-0.09, 0.09]:
		b.box(Vector3(0.006, 0.45, 0.006), Vector3(sx, -0.43, 0.02), Color(0.5, 0.5, 0.55), false)
		b.sphere(0.035, Vector3(sx, -0.68, 0.02), Color(0.45, 0.3, 0.18), Vector3(1, 1.8, 1), Basis(), 8)
	b.build(ck, Toon.vertex_color(0.005), "Coucou")
	var bird := _node(ck, Vector3(0, 0.15, 0.0))
	var bb := Builder.new()
	bb.sphere(0.035, Vector3(0, 0, 0.04), Color(1.0, 0.85, 0.3), Vector3(1, 1, 1.3), Basis(), 8)
	bb.sphere(0.022, Vector3(0, 0.03, 0.07), Color(1.0, 0.85, 0.3), Vector3.ONE, Basis(), 6)
	bb.cylinder(0.0, 0.01, 0.025, Vector3(0, 0.03, 0.095), Color(1.0, 0.5, 0.15), Basis(Vector3.RIGHT, PI * 0.5), 5)
	bb.build(bird, Toon.vertex_color(0.004), "Oiseau")
	var cit := make(n, Vector3(-ix + 0.14, 1.85, 1.3), Vector3(0.16, 0.75, 0.48), "Réveiller le coucou", func(o):
		var tw := bird.create_tween()
		tw.tween_property(bird, "position:z", 0.16, 0.12)
		tw.tween_interval(0.7)
		tw.tween_property(bird, "position:z", 0.0, 0.2)
		var p: Vector3 = o.global_position + Vector3(0, 0.3, 0)
		Bells.play(world, "flute", 784.0, p, -3.0)
		_later(0.32, func(): Bells.play(world, "flute", 659.25, p, -3.0))
		Fx.text(world, p + Vector3(0, 0.35, 0), _cycle(COUCOU, o.uses), Color(1.0, 0.9, 0.5), 0.5, 1.8))
	cit.visual = ck
	# La boîte à musique (sur le guéridon) : le couvercle s'ouvre, une danseuse tourne
	var mb := _node(n, Vector3(-0.5, 0.635, -1.75), 0.6)
	var mbb := Builder.new()
	mbb.box(Vector3(0.22, 0.1, 0.15), Vector3(0, 0.05, 0), Color(0.6, 0.35, 0.45), false)
	mbb.box(Vector3(0.23, 0.02, 0.16), Vector3(0, 0.03, 0), Color(0.95, 0.8, 0.35), false)
	mbb.cylinder(0.008, 0.008, 0.06, Vector3(0.12, 0.05, 0), Color(0.95, 0.8, 0.35), Basis(Vector3.FORWARD, PI * 0.5), 6)
	mbb.build(mb, Toon.vertex_color(0.004), "BoiteMusique")
	var lid := _node(mb, Vector3(0, 0.1, -0.075))
	var lb := Builder.new()
	lb.box(Vector3(0.22, 0.02, 0.15), Vector3(0, 0.01, 0.075), Color(0.65, 0.4, 0.5), false)
	lb.box(Vector3(0.2, 0.004, 0.13), Vector3(0, -0.002, 0.075), Color(0.75, 0.85, 0.95), false)
	lb.build(lid, Toon.vertex_color(0.004), "Couvercle")
	var dancer := _node(mb, Vector3(0, 0.1, 0))
	var db := Builder.new()
	db.cylinder(0.0, 0.03, 0.05, Vector3(0, 0.03, 0), Color(1.0, 0.7, 0.85), Basis(), 8)
	db.sphere(0.015, Vector3(0, 0.07, 0), Color(1.0, 0.88, 0.78), Vector3.ONE, Basis(), 6)
	db.build(dancer, Toon.vertex_color(0.0), "Danseuse")
	dancer.visible = false
	var mit := make(n, Vector3(-0.5, 0.71, -1.75), Vector3(0.3, 0.2, 0.26), "Ouvrir la boîte à musique", func(o):
		if o.state:
			return
		o.state = true
		dancer.visible = true
		lid.create_tween().tween_property(lid, "rotation:x", -1.25, 0.3)
		var spin := dancer.create_tween()
		spin.tween_property(dancer, "rotation:y", TAU * 4.0, 4.2).from(0.0)
		var p: Vector3 = o.global_position
		var notes := [[0, C5], [1, C5], [2, C5], [3, 587.33], [4, 659.25], [6, 587.33], [8, C5], [9, 659.25], [10, 587.33], [11, 587.33], [12, C5]]
		for nt in notes:
			var at: float = float(nt[0]) * 0.3
			var fr: float = nt[1]
			_later(at + 0.05, func():
				var pl := Bells.play(world, "marimba", C5, p, -5.0)
				pl.pitch_scale = fr / C5)
		_later(4.3, func():
			lid.create_tween().tween_property(lid, "rotation:x", 0.0, 0.3)
			dancer.visible = false
			o.state = false
			if o.uses == 1 or o.uses % 3 == 0:
				_npc_say("petronille", _cycle(PETRO_BOX, (o.uses + 2) / 3))), 0.1)
	mit.visual = mb
	# Le chat dans son panier, la bibliothèque
	make(n, Vector3(1.25, 0.36, 1.35), Vector3(0.62, 0.42, 0.62), "Caresser le chat", func(o):
		Bells.play(world, "meow", 0.0, o.global_position, -6.0)
		_say_at(o.global_position + Vector3(0, 0.5, 0), _cycle(CAT, o.uses), Color(1.0, 0.85, 0.7), 0.45, 2.2), 0.1)
	make(n, Vector3(ix - 0.17, 1.05, 1.28), Vector3(0.36, 1.9, 1.0), "Lire un livre", func(o):
		_say_at(o.global_position + Vector3(0, 1.1, 0), _cycle(BOOKS, o.uses), Color(1.0, 0.95, 0.8), 0.45, 3.5), 0.05)


func _ruin() -> void:
	var n: Node3D = v.nodes["abandonnee"]
	breakable(n, Vector3(2.0, 0.03, -0.85), "ruine_1", "jarre", Color(0.62, 0.55, 0.5))
	breakable(n, Vector3(-0.5, 0.03, 1.65), "ruine_2", "jarre", Color(0.7, 0.5, 0.4))
	breakable(n, Vector3(2.05, 0.03, 1.75), "ruine_3", "jarre", Color(0.55, 0.6, 0.62))
	make(n, Vector3(1.62, 1.22, 0.05), Vector3(0.6, 0.45, 0.45), "Regarder dans la lunette", func(o):
		_say_at(o.global_position + Vector3(0, 0.6, 0), _cycle(SKY, o.uses), Color(0.85, 0.92, 1.0), 0.45, 3.5))
	var dr := drawer(n, Vector3(-0.4, 0.6, -1.1), 0.0, Vector3(0.5, 0.14, 0), Color(0.42, 0.3, 0.22), 0.3, func(b: Builder, out: float):
		b.box(Vector3(0.16, 0.006, 0.11), Vector3(0.05, -0.045, -0.15), Color(0.97, 0.95, 0.85), false, Basis(Vector3.UP, 0.3)))
	make(n, Vector3(-0.4, 0.6, -1.03), Vector3(0.55, 0.18, 0.12), "Ouvrir le tiroir", func(o):
		o.state = not o.state
		_slide(dr, o.state)
		Bells.play(world, "wood", 0.0, o.global_position, -7.0)
		o.set_hint("Fermer le tiroir" if o.state else "Ouvrir le tiroir")
		if not o.state:
			return
		var p: Vector3 = o.global_position + Vector3(0, 0.7, 0)
		if _once("obj_tiroir_eleonore"):
			_say_at(p, "Un petit mot : « Note pour moi-même : ne pas oublier mardi. » Raté.", Color(0.95, 0.9, 0.8), 0.45, 4.0)
			_give(p + Vector3(0, -0.3, 0), 2)
		else:
			_say_at(p, ["Le tiroir sent le vieux papier et la pluie.", "Une gomme. Elle a effacé quelque chose d'important, on dirait.", "Vide. Mais un vide bien rangé."][posmod(o.uses / 2, 3)], Color(0.95, 0.9, 0.8), 0.45, 3.0))


func _barnabe() -> void:
	var n: Node3D = v.nodes["barnabe"]
	make(n, Vector3(-1.2, 1.17, -0.05), Vector3(0.26, 0.2, 0.26), "Sonner", func(o):
		Bells.play(world, "ding", 0.0, o.global_position, -2.0)
		_npc_say("barnabe", _cycle(BARNABE, o.uses)), 0.12)
	make(n, Vector3(1.2, 1.27, -0.2), Vector3(0.56, 0.42, 0.46), "Taper sur la caisse", func(o):
		Bells.play(world, "coin", 0.0, o.global_position, -3.0)
		_say_at(o.global_position + Vector3(0, 0.5, 0), _cycle(REGISTER, o.uses), Color(1.0, 0.95, 0.6), 0.45, 2.5))
	make(n, Vector3(2.0, 0.5, 1.5), Vector3(0.9, 0.45, 0.66), "Fouiller le bac", func(o):
		Bells.play(world, "wood", 0.0, o.global_position, -9.0)
		var p: Vector3 = o.global_position + Vector3(0, 0.7, 0)
		if _once("obj_bac_barnabe"):
			_say_at(p, "Tout au fond : deux coquillages ! Barnabé fait semblant de ne rien voir.")
			_give(p + Vector3(0, -0.3, 0), 2)
		else:
			_say_at(p, _cycle(BIN, o.uses - 1), Color(1.0, 0.95, 0.8), 0.45, 3.0))


# =====================================================================================================
# Port-Biscornu : mairie, auberge, place, port
# =====================================================================================================

func _town() -> void:
	var H := Island.VILLAGE_H
	# Le distributeur de tickets de la mairie
	var m: Node3D = v.nodes["mairie"]
	_ticket_text()
	make(m, Vector3(-5.9, 1.05, 3.02), Vector3(0.5, 0.5, 0.16), "Prendre un ticket", func(o):
		var k := int(Save.story.get("ticket_n", 63)) + 1
		Save.story["ticket_n"] = k
		Save.save_game()
		_ticket_text()
		Bells.play(world, "tick", 0.0, o.global_position, -2.0)
		var p: Vector3 = o.global_position + Vector3(0, 0.6, 0)
		if (k - 63) % 10 == 0:
			_say_at(p, "Ticket n°%d. Ding ! Le numéro en cours avance. Plus que %d personnes !" % [k, k - _ticket_now(k)], Color(1.0, 0.9, 0.5))
		else:
			_say_at(p, "Ticket n°%d. Merci de patienter." % k, Color(0.95, 0.95, 1.0), 0.45, 1.8))
	# L'auberge : deux tasses sur les tables, le coin du feu
	var inn: Node3D = v.nodes["auberge"]
	for tp in [Vector3(1.2, 0, 2.2), Vector3(3.2, 0, 0.4), Vector3(-0.8, 0, 0.6)]:
		_top(inn, tp + Vector3(0, 0.795, 0), Vector3(0.76, 0.04, 0.76))
	Props.make(world, "tasse", inn.to_global(Vector3(1.42, 0.86, 1.95)))
	Props.make(world, "tasse", inn.to_global(Vector3(2.95, 0.86, 0.62)))
	make(inn, Vector3(4.15, 0.6, -1.2), Vector3(0.3, 0.9, 1.4), "Se réchauffer au coin du feu", func(o):
		_say_at(o.global_position + Vector3(0, 0.9, 0), _cycle(FIRE, o.uses), Color(1.0, 0.8, 0.5), 0.45, 3.0)
		if o.uses == 2:
			_npc_say("malo", "Pas trop près du feu ! Il mord. Enfin, il chauffe. Pareil."))
	# La fontaine à vœux
	var sq := Vector3(0.0, H, -49.5)
	var fw := make(v, sq + Vector3(0, 0.6, 0), Vector3(4.2, 1.4, 4.2), "Faire un vœu (1 coquillage)", func(o):
		var p: Vector3 = o.global_position + Vector3(0, 1.3, 0)
		if Save.shells < 1:
			_say_at(p, "Un vœu coûte un coquillage. La fontaine ne fait pas crédit.")
			return
		Save.shells -= 1
		var k := int(Save.story.get("voeux", 0)) + 1
		Save.story["voeux"] = k
		Save.save_game()
		Bells.play(world, "coin", 0.0, p, -6.0)
		_later(0.35, func(): Bells.play(world, "splash", 0.0, p, -6.0))
		if k % 7 == 0:
			_later(0.8, func():
				_say_at(p, "Vœu n°%d exaucé ! La fontaine vous rend la monnaie : 10 coquillages !" % k, Color(1.0, 0.85, 0.4), 0.55, 3.5)
				_give(p + Vector3(0, -0.4, 0), 10))
		else:
			_later(0.5, func(): _say_at(p, _cycle(WISHES, k), Color(0.75, 0.92, 1.0), 0.5, 3.0)), 0.3)
	fw.reach = 4.2
	# La maison bleue de Marguerite (fermée) : on peut frapper
	var mb: Node3D = v.nodes.get("maison_bleue")
	if mb:
		knocker(mb, Vector3(0, 1.45, 2.5 - 0.13), KNOCK["MAISON BLEUE"])
	# Caisses sur les pontons du port (cassables)
	for c in [[Vector3(-6.95, 0.57, -68.0), "port_1"], [Vector3(-6.95, 0.57, -68.6), "port_2"], [Vector3(8.55, 0.57, -68.4), "port_3"]]:
		breakable(world, c[0], c[1], "caisse", Color(0.78, 0.58, 0.36))


func _ticket_now(k: int) -> int:
	return 12 + (k - 63) / 10


func _ticket_text() -> void:
	var k := int(Save.story.get("ticket_n", 63))
	if v.ticket_label:
		v.ticket_label.text = "Votre numéro : %d\nNuméro en cours : %d" % [k, _ticket_now(k)]


# =====================================================================================================
# L'île : bowling, ricochets, pots
# =====================================================================================================

func _island() -> void:
	# Pots de part et d'autre de la porte de la maison, et devant la boutique de Yuki
	for p in [[Vector2(-1.75, -7.35), "maison_1"], [Vector2(1.75, -7.35), "maison_2"]]:
		var q: Vector2 = p[0]
		breakable(world, Vector3(q.x, Island.height(q.x, q.y), q.y), p[1], "jarre", Color(0.88, 0.5, 0.38))
	var perp := Vector2(-Island.shop_dir().y, Island.shop_dir().x)
	for s in [-1.0, 1.0]:
		var q2: Vector2 = Island.SHOP_POS + Island.shop_dir() * 3.4 + perp * s * 2.4
		breakable(world, Vector3(q2.x, Island.height(q2.x, q2.y), q2.y), "boutique_%d" % (1 if s < 0.0 else 2), "jarre", Color(1.0, 0.6, 0.75) if s < 0.0 else Color(0.6, 0.8, 1.0))
	_bowling()
	_ricochets()


## Le bowling de l'île : une piste en bois, six quilles, une boule.
func _bowling() -> void:
	var y := 0.0
	for k in 9:
		for w in [-0.75, 0.0, 0.75]:
			y = maxf(y, Island.height(5.8 + k * 0.93, 15.5 + w))
	var n := _node(world, Vector3(9.5, y + 0.06, 15.5))
	n.name = "Bowling"
	var b := Builder.new()
	var wood := Color(0.86, 0.66, 0.42)
	b.box(Vector3(7.6, 0.6, 1.5), Vector3(0, -0.3, 0), wood, true)
	for k in 6:
		b.box(Vector3(7.6, 0.006, 0.014), Vector3(0, 0.003, -0.62 + k * 0.25), wood.darkened(0.2), false)
	for sz in [-1.0, 1.0]:
		b.box(Vector3(7.6, 0.14, 0.08), Vector3(0, 0.07, sz * 0.79), wood.darkened(0.3), true)
	b.box(Vector3(0.14, 0.7, 1.66), Vector3(3.87, 0.35, 0), wood.darkened(0.3), true)
	b.box(Vector3(0.05, 0.007, 1.5), Vector3(-2.7, 0.004, 0), Color(0.95, 0.3, 0.3), false)
	for k in 3:
		b.prism(Vector3(0.12, 0.007, 0.16), Vector3(-1.2, 0.004, -0.4 + k * 0.4), Color(0.95, 0.3, 0.3), Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5))
	b.box(Vector3(0.3, 0.35, 0.3), Vector3(-3.4, 0.175 - 0.1, 1.05), wood.darkened(0.15), true)
	b.torus(0.08, 0.12, Vector3(-3.4, 0.26, 1.05), Color(0.4, 0.4, 0.45), Basis())
	for sx in [-1.0, 1.0]:
		b.cylinder(0.05, 0.05, 1.8, Vector3(-3.9 + sx * 0.6, 0.6, -1.15), VB.DARK_WOOD, Basis(), 6)
	b.box(Vector3(1.5, 0.75, 0.06), Vector3(-3.9, 1.25, -1.15), Color(0.98, 0.95, 0.85), false)
	b.build(n, Toon.vertex_color(0.008), "Piste")
	VB.label(n, "BOWLING DES MOUETTES", Vector3(-3.9, 1.48, -1.11), 0.0028, Color(0.25, 0.35, 0.6), 40, 0.0, 0)
	_bowl_label = VB.label(n, "", Vector3(-3.9, 1.12, -1.11), 0.0024, Color(0.3, 0.25, 0.25), 36, 0.0, 0)
	_bowl_text()
	var rows := [[0.0], [-0.17, 0.17], [-0.34, 0.0, 0.34]]
	for r in 3:
		for zz in rows[r]:
			pins.append(Props.make(world, "quille", n.to_global(Vector3(2.65 + r * 0.3, 0.17, zz))))
	_bowl_ball = Props.make(world, "boule", n.to_global(Vector3(-3.4, 0.45, 1.05)))


func _bowl_text() -> void:
	if _bowl_label:
		_bowl_label.text = "Record : %d quilles  ·  Strikes : %d" % [int(Save.story.get("bowling_best", 0)), int(Save.story.get("strikes", 0))]


func _update_bowling() -> void:
	if pins.is_empty():
		return
	var down := 0
	for q in pins:
		if not is_instance_valid(q) or q.freeze:
			continue
		var up: Vector3 = q.global_basis.y
		if up.dot(Vector3.UP) < 0.8 or q.global_position.distance_to(q.home) > 0.25:
			down += 1
	if down > 0 and _bowl_t == -1.0:
		_bowl_t = 0.0
	if _bowl_t < 0.0:
		return
	_bowl_t += TICK
	if _bowl_t < 4.0:
		return
	_bowl_t = -2.0    # en attente de la remise en place des quilles
	var p: Vector3 = pins[0].home + Vector3(0, 1.2, 0)
	var best := int(Save.story.get("bowling_best", 0))
	if down > best:
		Save.story["bowling_best"] = down
	if down >= pins.size():
		Save.story["strikes"] = int(Save.story.get("strikes", 0)) + 1
		Fx.text(world, p, "STRIKE !", Color(1.0, 0.85, 0.25), 1.2, 2.2)
		var pl := Bells.play(world, "marimba", C5, p, -2.0)
		_later(0.15, func(): Bells.play(world, "marimba", C5, p, -2.0).pitch_scale = 1.26)
		_later(0.3, func(): Bells.play(world, "marimba", C5, p, -2.0).pitch_scale = 1.5)
		pl.pitch_scale = 1.0
		if _once("strike_1"):
			_give(p + Vector3(0, -0.4, 0), 5)
	else:
		Fx.text(world, p, "%d quille%s !" % [down, "s" if down > 1 else ""], Color(1.0, 0.95, 0.7), 0.8, 1.8)
	Save.save_game()
	_bowl_text()
	_later(1.5, _reset_pins)


func _reset_pins() -> void:
	for q in pins:
		if is_instance_valid(q) and not q.freeze:
			q.send_home()
	if is_instance_valid(_bowl_ball) and not _bowl_ball.freeze:
		_bowl_ball.send_home()
	_later(0.6, func(): _bowl_t = -1.0)


## Les cailloux plats de la plage, pour faire des ricochets.
func _ricochets() -> void:
	var c := Vector2(6.2, 48.6)
	for k in 6:
		var q := c + Vector2((k % 3) * 0.3 - 0.3, (k / 3) * 0.3)
		Props.make(world, "caillou", Vector3(q.x, Island.height(q.x, q.y) + 0.12 + (k % 2) * 0.05, q.y))
	var sp := Vector2(7.4, 47.6)
	var n := _node(world, Vector3(sp.x, Island.height(sp.x, sp.y), sp.y), PI + 0.4)
	var b := Builder.new()
	b.cylinder(0.05, 0.06, 1.5, Vector3(0, 0.75, 0), VB.DARK_WOOD, Basis(), 6)
	b.box(Vector3(0.9, 0.5, 0.05), Vector3(0, 1.35, 0.04), Color(0.98, 0.95, 0.85), false)
	b.build(n, Toon.vertex_color(0.008), "Panneau")
	_rico_label = VB.label(n, "", Vector3(0, 1.35, 0.075), 0.003, Color(0.2, 0.35, 0.6), 40, 0.0, 0)


# =====================================================================================================
# Les villages du ciel
# =====================================================================================================

func _sky() -> void:
	for vil in [v.z, v.b, v.hau]:
		if vil == null:
			continue
		for hh in vil.houses:
			var t: String = hh["title"]
			knocker(hh["node"], Vector3(0, 1.3, float(hh["d"]) * 0.5 + 0.09), KNOCK.get(t, KNOCK_ANY))
	_virevolte()
	_brumelune()
	_belloche()
	_hautes()


## Virevolte : deux pommiers près de la place, et leurs pommes (qui repoussent).
func _virevolte() -> void:
	var z = v.z
	if z == null or z.root == null:
		return
	var P: Vector3 = z.root.position
	var b := Builder.new()
	for tp in [Vector3(-23.0, 0, 33.0), Vector3(23.0, 0, 33.0)]:
		b.cylinder(0.22, 0.3, 2.4, tp + Vector3(0, 1.2, 0), Color(0.5, 0.34, 0.22), Basis(), 7)
		b.sphere(1.7, tp + Vector3(0, 3.1, 0), Color(0.33, 0.65, 0.32), Vector3(1.0, 0.85, 1.0), Basis(), 10)
		b.sphere(1.1, tp + Vector3(0.9, 3.7, 0.3), Color(0.4, 0.72, 0.35), Vector3.ONE, Basis(), 8)
		for k in 9:
			var a := k * TAU / 9.0
			b.sphere(0.12, tp + Vector3(cos(a) * 1.45, 2.8 + (k % 3) * 0.35, sin(a) * 1.45), Color(0.92, 0.2, 0.2), Vector3.ONE, Basis(), 6)
		b.collider(Vector3(0.6, 2.4, 0.6), tp + Vector3(0, 1.2, 0))
		for k in 3:
			var a2 := k * 2.1 + 0.4
			grow("pomme", P + tp + Vector3(cos(a2) * 1.1, 0.15, sin(a2) * 1.1), 50.0)
	b.build(z.root, Toon.vertex_color(0.01), "Pommiers")


## Brumelune : des grenouilles sur des nénuphars, au bord des pontons.
func _brumelune() -> void:
	var bm = v.b
	if bm == null or bm.root == null:
		return
	for fp in [Vector3(3.2, -0.27, 16.0), Vector3(-3.0, -0.27, -12.0), Vector3(7.4, -0.27, -3.0)]:
		var pad := Builder.new()
		pad.cylinder(0.45, 0.45, 0.02, fp, Color(0.3, 0.62, 0.32), Basis(), 12)
		pad.build(bm.root, Toon.vertex_color(0.0), "Nenuphar")
		var frog := _node(bm.root, fp + Vector3(0, 0.02, 0), randf() * TAU)
		var fb := Builder.new()
		var g := Color(0.4, 0.75, 0.35)
		fb.sphere(0.13, Vector3(0, 0.09, 0), g, Vector3(1.0, 0.7, 1.2), Basis(), 10)
		for sx in [-1.0, 1.0]:
			fb.sphere(0.045, Vector3(sx * 0.06, 0.17, 0.08), g.lightened(0.1), Vector3.ONE, Basis(), 6)
			fb.sphere(0.022, Vector3(sx * 0.06, 0.19, 0.115), INK, Vector3.ONE, Basis(), 5)
			fb.sphere(0.05, Vector3(sx * 0.1, 0.03, -0.06), g.darkened(0.1), Vector3(1, 0.5, 1.6), Basis(), 6)
		fb.box(Vector3(0.1, 0.01, 0.02), Vector3(0, 0.1, 0.15), Color(0.8, 0.3, 0.35), false)
		fb.build(frog, Toon.vertex_color(0.005), "Grenouille")
		var it := make(bm.root, fp + Vector3(0, 0.15, 0), Vector3(0.5, 0.4, 0.5), "Caresser la grenouille", func(o):
			Bells.play(world, "croak", 0.0, o.global_position, -3.0)
			var base: Vector3 = frog.position
			var tw := frog.create_tween()
			tw.tween_property(frog, "position", base + Vector3(0, 0.35, 0), 0.15).set_ease(Tween.EASE_OUT)
			tw.tween_property(frog, "position", base, 0.18).set_ease(Tween.EASE_IN)
			_say_at(o.global_position + Vector3(0, 0.5, 0), _cycle(FROG, o.uses), Color(0.75, 1.0, 0.7), 0.45, 2.2), 0.1)
		it.reach = 3.5


## Belloche : trois clochettes à secouer sur une petite table, près de l'entrée.
func _belloche() -> void:
	var k = v.bel
	if k == null or k.root == null:
		return
	var tp := Vector3(4.5, 0, 31.0)
	var b := Builder.new()
	b.cylinder(0.42, 0.42, 0.05, tp + Vector3(0, 0.78, 0), Color(0.75, 0.55, 0.35), Basis(), 12)
	b.cylinder(0.05, 0.07, 0.78, tp + Vector3(0, 0.39, 0), Color(0.5, 0.35, 0.25), Basis(), 6)
	b.cylinder(0.25, 0.25, 0.04, tp + Vector3(0, 0.02, 0), Color(0.5, 0.35, 0.25), Basis(), 10)
	b.collider(Vector3(0.6, 0.05, 0.6), tp + Vector3(0, 0.78, 0))
	b.build(k.root, Toon.vertex_color(0.008), "TableClochettes")
	VB.label(k.root, "Clochettes à secouer\n(doucement, c'est fragile)", tp + Vector3(0, 1.45, 0.0), 0.0026, Color(1, 0.95, 0.8), 40, PI, 8)
	var P: Vector3 = k.root.position
	for i in 3:
		Props.make(world, "clochette", P + tp + Vector3(-0.2 + i * 0.2, 0.93, (i % 2) * 0.1))


## Hautes-Miettes : un tas de boules de neige (elles éclatent, et reviennent sur le tas).
func _hautes() -> void:
	var h = v.hau
	if h == null or h.root == null:
		return
	var tp := Vector3(4.6, 0, 29.0)
	var b := Builder.new()
	b.sphere(0.7, tp + Vector3(0, -0.25, 0), Color(0.97, 0.98, 1.0), Vector3(1.0, 0.6, 1.0), Basis(), 10)
	for i in 5:
		var a := i * TAU / 5.0
		b.sphere(0.12, tp + Vector3(cos(a) * 0.3, 0.2, sin(a) * 0.3), Color(0.95, 0.97, 1.0), Vector3.ONE, Basis(), 6)
	b.collider(Vector3(1.0, 0.3, 1.0), tp + Vector3(0, 0.05, 0))
	b.build(h.root, Toon.vertex_color(0.006), "TasDeNeige")
	VB.label(h.root, "BATAILLE DE BOULES DE NEIGE\nautorisée de 16 h 00 à 16 h 01", tp + Vector3(0, 1.4, -0.9), 0.0026, Color(0.2, 0.25, 0.4), 40, PI, 8)
	var P: Vector3 = h.root.position
	for i in 6:
		var a2 := i * TAU / 6.0 + 0.3
		Props.make(world, "boule_neige", P + tp + Vector3(cos(a2) * 0.85, 0.12, sin(a2) * 0.85))
