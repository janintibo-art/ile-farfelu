extends RefCounted
## v41 : cinq nouvelles petites histoires sur l'île principale.
##  - « La maison numéro 8½ » : elle n'apparaît qu'à la demie (de :30 à :44, à l'heure réelle).
##  - « L'horloge allergique au matin » : elle éternue dès qu'on lui montre une heure du matin.
##  - « Le concours du meilleur banc » : tester quatre bancs pour Monsieur Fessier.
##  - « Les voisins d'en face » : vingt ans de pancartes aux fenêtres, jamais une rencontre.
##  - « La chanson sans dernière note » : trouver la note qui ramène la chanson « à la maison ».
## Toutes comptent comme petites histoires dans le Grand Registre.

const Toon := preload("res://scripts/toon.gd")
const Builder := preload("res://scripts/builder.gd")
const Island := preload("res://scripts/island.gd")
const Fx := preload("res://scripts/fx.gd")
const Save := preload("res://scripts/save.gd")
const Bells := preload("res://scripts/bells.gd")
const Talker := preload("res://scripts/talker.gd")
const Characters := preload("res://scripts/characters.gd")
const VB := preload("res://scripts/village_build.gd")

const HOUSES := Vector2(19.0, -38.0)
const CLOCK := Vector2(-20.0, -14.0)
const FESSIER_POS := Vector2(6.0, 22.0)
const BENCHES := [
	# [id, position (ou "pasm"), verdict]
	["mouille", Vector2(26.0, 16.0), "Tu t'assois. Ploc. Le banc est mouillé. Toujours. Même quand il fait beau."],
	["grince", Vector2(-14.0, 24.0), "Tu t'assois. CRIIIIC. Le banc grince une note, puis une autre. C'est presque une chanson, mais pas une bonne."],
	["dur", Vector2(-22.0, -24.0), "Tu t'assois. Aïe. C'est du bois de chêne de compétition. Tes os se souviennent de toi."],
	["pasm", Vector2.ZERO, "Tu t'assois. Tu regardes le pommier. Tu oublies que tu es assis. Tu te relèves trois minutes plus tard, surpris."],
]
const BENCH_NAMES := {"mouille": "le banc de la plage", "grince": "le banc qui grince", "dur": "le banc en chêne", "pasm": "le banc de Monsieur Pasmaintenant"}
const NEIGHBORS := Vector2(22.0, -18.0)
const SINGER := Vector2(-24.0, -34.0)
## La chanson : do ré mi fa sol mi ré ... (il manque la dernière)
const SONG := [261.63, 293.66, 329.63, 349.23, 392.0, 329.63, 293.66]
const ENDINGS := [["la", 440.0], ["do", 261.63], ["fa", 349.23], ["si", 493.88]]

static var force_half := false     # pour les tests : montre la maison 8½ à toute heure

var v
var _h85: Node3D
var _demi: Talker
var _clock: Node3D
var _hand_h: Node3D
var _clock_dir := 0                 # 0 = face à l'est (soleil du matin) ; 2 = ouest
var _fessier: Talker
var _gauche: Talker
var _droite: Talker
var _table: Node3D
var _mel: Talker
var _song_busy := false
var _t := 0.0


func build() -> void:
	_maison_8_5()
	_horloge()
	_bancs()
	_voisins()
	_chanson()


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


func _done(title: String, pos: Vector3, n: int) -> void:
	_gain(n, pos)
	_text(pos + Vector3(0, 0.6, 0), title + " : terminé", Color(0.8, 1.0, 0.8), 0.9, 4.0)


func _node(name: String, p: Vector2, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = name
	v.add_child(n)
	n.position = Vector3(p.x, Island.height(p.x, p.y), p.y)
	n.rotation.y = yaw
	return n


func _person(name: String, def: Dictionary, parent: Node3D, pos: Vector3, yaw: float) -> Talker:
	var t := Talker.new()
	t.name = name
	parent.add_child(t)
	t.position = pos
	t.setup(v, v.player, def)
	t.rest_yaw = yaw
	t.chibi.rotation.y = yaw
	return t


func _hs(parent: Node3D, pos: Vector3, text: String, cb: Callable, cond: Callable, width := 2.4, dist := 3.0) -> void:
	v.x.hotspot(parent, pos, text, cb, cond, width, dist)


func update(delta: float) -> void:
	_t += delta
	if _t < 1.0:
		return
	_t = 0.0
	if _h85:
		_h85.visible = _half_open() or _s("h85_ok")


# --- La maison numéro 8½ ------------------------------------------------------------------------

static func _half_open() -> bool:
	if force_half:
		return true
	var m: int = Time.get_time_dict_from_system()["minute"]
	return m >= 30 and m < 45


func _facade(b: Builder, x: float, col: Color, roof: Color) -> void:
	b.box(Vector3(2.6, 2.6, 0.3), Vector3(x, 1.3, 0), col, true)
	b.prism(Vector3(2.9, 1.0, 0.6), Vector3(x, 3.1, 0), roof)
	b.box(Vector3(0.8, 1.5, 0.06), Vector3(x, 0.75, 0.17), Color(0.45, 0.3, 0.22), false)
	b.box(Vector3(0.6, 0.5, 0.06), Vector3(x + 0.8, 1.8, 0.17), Color(0.6, 0.85, 1.0), false)


func _maison_8_5() -> void:
	var n := _node("RueDesNumeros", HOUSES, 0.0)
	var b := Builder.new()
	_facade(b, -3.2, Color(0.95, 0.85, 0.6), Color(0.75, 0.3, 0.3))
	_facade(b, 3.2, Color(0.75, 0.88, 0.7), Color(0.3, 0.45, 0.7))
	b.build(n, Toon.vertex_color(0.01), "Maisons")
	VB.label(n, "8", Vector3(-3.2, 2.0, 0.17), 0.01, Color(0.2, 0.15, 0.1), 64)
	VB.label(n, "9", Vector3(3.2, 2.0, 0.17), 0.01, Color(0.2, 0.15, 0.1), 64)
	VB.label(n, "Entre le 8 et le 9, il y a de la place.\nBeaucoup trop de place.", Vector3(0, 0.7, 0.3), 0.004, Color(0.2, 0.15, 0.1), 40)
	# la maison du milieu, qui n'existe qu'à la demie
	_h85 = Node3D.new()
	_h85.name = "Maison8etDemi"
	n.add_child(_h85)
	var hb := Builder.new()
	hb.box(Vector3(1.9, 2.2, 0.3), Vector3(0, 1.1, -0.2), Color(0.95, 0.75, 0.9), false)
	hb.prism(Vector3(2.1, 0.8, 0.6), Vector3(0, 2.6, -0.2), Color(0.55, 0.4, 0.8))
	hb.box(Vector3(0.6, 1.3, 0.06), Vector3(0, 0.65, -0.03), Color(0.5, 0.3, 0.5), false)
	hb.build(_h85, Toon.vertex_color(0.01), "Maison")
	VB.label(_h85, "8½", Vector3(0, 1.75, -0.02), 0.009, Color(0.3, 0.1, 0.3), 64)
	_demi = _person("demi", Characters.DEMI, _h85, Vector3(0.6, 0.03, 0.8), 0.0)
	_h85.visible = _half_open() or _s("h85_ok")
	_hs(n, Vector3(0, 1.4, 1.2), "Frapper entre le 8 et le 9", func():
		_text(n.global_position + Vector3(0, 2.0, 1.0), "Toc toc... sur du vide. Un petit mot flotte : « Ouvert à la demie. De :30 à :45. »", Color(1.0, 0.95, 0.75), 0.75, 5.0)
		v._pico("À la demie... de quoi ? De l'heure ? Reviens quand l'horloge du monde réel dit « et demie ». Oui, le VRAI monde. Je sais. Moi aussi ça me gêne."), func(): return not _h85.visible, 2.6)
	var k := [0]
	_hs(_demi, Vector3(0, 2.05, 0), "Parler à Madame Demi", func():
		if _s("h85_ok"):
			_demi.chibi.say(["Je suis là à plein temps, maintenant. Enfin, à mi-temps, mais tout le temps.", "Le facteur passe à la demie. Il ne s'est jamais senti aussi utile."][k[0] % 2], 5.0)
			k[0] += 1
			return
		var n2: int = k[0]
		k[0] += 1
		var lines := ["Oh, de la visite ! Personne ne vient jamais : je n'existe qu'à la demie. Les gens arrivent toujours à l'heure.", "Je suis la maison 8½. Personne ne m'a numérotée, alors je me suis numérotée toute seule. À moitié.", "Vous êtes venu exprès à la demie ? Pour moi ? Alors je suis un peu plus là, tout à coup. Merci."]
		_demi.chibi.say(lines[mini(n2, 2)], 6.0)
		if n2 >= 2:
			_flag("h85_ok")
			_later(3.0, func(): _done("La maison numéro 8½", _demi.global_position + Vector3(0, 2.6, 0), 15))
		, func(): return _h85.visible, 2.2)


# --- L'horloge allergique au matin -------------------------------------------------------------------

func _horloge() -> void:
	var n := _node("HorlogeAllergique", CLOCK)
	var b := Builder.new()
	b.box(Vector3(0.25, 2.2, 0.25), Vector3(0, 1.1, 0), Color(0.3, 0.3, 0.35), true)
	b.build(n, Toon.vertex_color(0.01), "Poteau")
	_clock = Node3D.new()
	_clock.name = "Cadran"
	n.add_child(_clock)
	_clock.position = Vector3(0, 2.6, 0)
	var cb := Builder.new()
	cb.cylinder(0.6, 0.6, 0.2, Vector3.ZERO, Color(0.95, 0.92, 0.8), Basis(Vector3.RIGHT, PI * 0.5), 16)
	cb.torus(0.05, 0.65, Vector3(0, 0, 0), Color(0.75, 0.55, 0.25), Basis(Vector3.RIGHT, PI * 0.5))
	cb.sphere(0.05, Vector3(-0.2, 0.15, 0.11), Color(0.1, 0.1, 0.1), Vector3.ONE, Basis(), 6)
	cb.sphere(0.05, Vector3(0.2, 0.15, 0.11), Color(0.1, 0.1, 0.1), Vector3.ONE, Basis(), 6)
	cb.sphere(0.07, Vector3(0, -0.02, 0.11), Color(0.95, 0.5, 0.5), Vector3.ONE, Basis(), 6)
	cb.build(_clock, Toon.vertex_color(0.01), "Visage")
	_hand_h = Node3D.new()
	_clock.add_child(_hand_h)
	_hand_h.position = Vector3(0, 0, 0.12)
	var hb := Builder.new()
	hb.box(Vector3(0.05, 0.4, 0.02), Vector3(0, 0.2, 0), Color(0.15, 0.15, 0.2), false)
	hb.build(_hand_h, Toon.vertex_color(0.0), "Aiguille")
	_clock_dir = 2 if _s("clock_ok") else 0
	_apply_clock()
	VB.label(n, "HORLOGE PUBLIQUE\n(ne fonctionne que l'après-midi)", Vector3(0, 1.3, 0.14), 0.0035, Color(0.95, 0.95, 1.0), 40)
	_hs(n, Vector3(0, 1.6, 0.8), "Mettre l'horloge à 8 h du matin", func():
		_hand_h.rotation.z = -TAU * 8.0 / 12.0
		if _clock_dir == 0:
			_sneeze(n)
		elif _clock_dir == 2:
			_hand_h.rotation.z = -TAU * 8.0 / 12.0
			Bells.play(v.world, "bell", 523.25, _clock.global_position, -2.0)
			_text(_clock.global_position + Vector3(0, 1.0, 0), "DONG ! 8 h. Pas un éternuement. L'horloge sourit, étonnée.", Color(0.8, 1.0, 0.8), 0.8, 4.0)
			if not _s("clock_ok"):
				_flag("clock_ok")
				_later(2.0, func():
					_done("L'horloge allergique au matin", _clock.global_position + Vector3(0, 1.6, 0), 15)
					v._pico("Elle n'était pas allergique au matin. Elle était allergique au SOLEIL du matin, en pleine face. Une horloge qui louche vers l'ouest, c'est très chic."))
		else:
			_text(_clock.global_position + Vector3(0, 1.0, 0), "Atch... non. Presque. Elle plisse les yeux, le soleil lui chatouille la joue.", Color(1.0, 0.9, 0.7), 0.75, 3.5)
			_apply_clock()
		, func(): return true, 2.8)
	_hs(n, Vector3(0, 1.25, 0.8), "Tourner l'horloge d'un quart de tour", func():
		_clock_dir = (_clock_dir + 1) % 4
		Bells.play(v.world, "wood", 0.0, _clock.global_position, -4.0)
		_apply_clock()
		var dirs := ["vers l'est (le lever du soleil)", "vers le nord", "vers l'ouest", "vers le sud"]
		_text(_clock.global_position + Vector3(0, 0.9, 0), "L'horloge regarde " + dirs[_clock_dir], Color(1.0, 0.95, 0.8), 0.7, 2.5)
		, func(): return not _s("clock_ok"), 2.8)


func _apply_clock() -> void:
	# 0 = face à l'est (+x), 1 = nord (+z ici), 2 = ouest (-x), 3 = sud
	_clock.rotation.y = PI * 0.5 - _clock_dir * PI * 0.5
	if _clock_dir != 0 or _s("clock_ok"):
		_hand_h.rotation.z = 0.0


func _sneeze(n: Node3D) -> void:
	Bells.play(v.world, "squeak", 0.0, _clock.global_position, 0.0).pitch_scale = 0.7
	Fx.puff(v.world, _clock.global_position + Vector3(0, 0, 0.4), Color(1, 1, 1))
	_text(_clock.global_position + Vector3(0, 1.0, 0), "ATCHOUM ! L'aiguille saute à midi.", Color(1.0, 0.8, 0.7), 0.85, 3.0)
	_later(0.4, func(): _hand_h.rotation.z = 0.0)
	var c := int(Save.story.get("clock_n", 0)) + 1
	Save.story["clock_n"] = c
	Save.story["clock_seen"] = true
	if c == 2:
		_later(3.2, func(): v._pico("Elle éternue quand on lui parle du matin... et le matin, le soleil se lève juste en face d'elle. Et si on la tournait ?"))


# --- Le concours du meilleur banc ----------------------------------------------------------------------

func _bancs() -> void:
	var fn := _node("MonsieurFessier", FESSIER_POS)
	_fessier = _person("fessier", Characters.FESSIER, fn, Vector3.ZERO, PI)
	var k := [0]
	_hs(_fessier, Vector3(0, 2.05, 0), "Parler à Monsieur Fessier", func():
		if _s("banc_ok"):
			_fessier.chibi.say(["Le banc de Pasmaintenant. Je m'y assois demain. Enfin... tout de suite. Il déteint.", "Un bon banc, c'est un banc qu'on oublie. Je vais l'oublier très régulièrement."][k[0] % 2], 5.0)
		else:
			_fessier.chibi.say(["Je suis juge au Concours du Meilleur Banc. Depuis quarante ans. Je n'ai jamais trouvé de gagnant.", "Testez les bancs de l'île pour moi. Mes genoux ont pris leur retraite. Le reste de moi, non.", "Un bon banc, jeune personne, c'est un banc sur lequel on OUBLIE qu'on est assis."][mini(k[0], 2)], 6.0)
			Save.story["banc_met"] = true
			Save.save_game()
		k[0] += 1, func(): return true, 2.2)
	for bn in BENCHES:
		var id: String = bn[0]
		var verdict: String = bn[2]
		var parent: Node3D
		var at := Vector3(0, 1.3, 0)
		if id == "pasm":
			if v.q == null or v.q._pasm == null:
				continue
			parent = v.q._pasm
			at = Vector3(0, 1.1, -0.4)
		else:
			parent = _node("Banc_" + id, bn[1], randf() * TAU)
			var b := Builder.new()
			var col := Color(0.6, 0.42, 0.28) if id != "dur" else Color(0.45, 0.32, 0.22)
			b.box(Vector3(1.6, 0.08, 0.5), Vector3(0, 0.45, 0), col, true)
			b.box(Vector3(1.6, 0.5, 0.06), Vector3(0, 0.75, -0.24), col, false)
			b.box(Vector3(0.08, 0.45, 0.4), Vector3(-0.7, 0.22, 0), col.darkened(0.2), false)
			b.box(Vector3(0.08, 0.45, 0.4), Vector3(0.7, 0.22, 0), col.darkened(0.2), false)
			if id == "mouille":
				b.box(Vector3(1.0, 0.01, 0.3), Vector3(0.1, 0.5, 0.05), Color(0.5, 0.7, 1.0), false)
			b.build(parent, Toon.vertex_color(0.01), "Banc")
		_hs(parent, at, "Tester ce banc", func():
			Save.story["banc_" + id] = true
			Save.save_game()
			_text(parent.global_position + Vector3(0, 1.8, 0), verdict, Color(1.0, 0.95, 0.8), 0.7, 5.0)
			Bells.play(v.world, "wood" if id != "grince" else "squeak", 0.0, parent.global_position + Vector3(0, 0.5, 0), -3.0)
			, func(): return _s("banc_met") and not _s("banc_ok"), 2.0)
		# le verdict, chez Monsieur Fessier
		var idx := BENCHES.find(bn)
		_hs(_fessier, Vector3(0, 2.4 + idx * 0.34, 0), "Le gagnant : " + BENCH_NAMES[id], func(): _judge(id), func(): return _s("banc_" + id) and not _s("banc_ok"), 3.2, 3.0)


func _judge(id: String) -> void:
	if id != "pasm":
		var why := {"mouille": "Mouillé ? Je n'oublierais jamais que je suis assis : je m'en souviendrais en me relevant.", "grince": "Un banc qui grince vous RAPPELLE que vous êtes assis. À chaque respiration. Non.", "dur": "Mes os ont une excellente mémoire. Ils s'en souviendraient pendant des semaines. Non."}
		_fessier.chibi.say(why[id], 6.0)
		return
	_fessier.chibi.say("Le banc de Pasmaintenant ? ... Je m'assois. ... ... Oh. OH. J'ai oublié que j'étais assis. Quarante ans de concours !", 7.0)
	_flag("banc_ok")
	_later(7.5, func():
		_done("Le concours du meilleur banc", _fessier.global_position + Vector3(0, 2.8, 0), 15)
		v._pico("Le meilleur banc de l'île appartient à l'homme qui remet tout à demain. Évidemment. Il a eu trente ans pour bien s'asseoir."))


# --- Les voisins d'en face -------------------------------------------------------------------------------------

func _voisins() -> void:
	var n := _node("VoisinsDenFace", NEIGHBORS)
	var b := Builder.new()
	for sx in [-1.0, 1.0]:
		var x: float = sx * 4.5
		b.box(Vector3(0.3, 3.0, 3.0), Vector3(x, 1.5, 0), Color(0.95, 0.9, 0.8) if sx < 0 else Color(0.85, 0.92, 0.95), true)
		b.prism(Vector3(3.4, 1.0, 1.0), Vector3(x + sx * 0.4, 3.4, 0), Color(0.75, 0.35, 0.3) if sx < 0 else Color(0.35, 0.5, 0.75), Basis(Vector3.UP, PI * 0.5))
		b.box(Vector3(0.06, 0.8, 1.0), Vector3(x - sx * 0.17, 1.9, 0), Color(0.6, 0.85, 1.0), false)
		b.box(Vector3(0.06, 1.4, 0.7), Vector3(x - sx * 0.17, 0.7, 1.0), Color(0.45, 0.3, 0.22), false)
	b.build(n, Toon.vertex_color(0.01), "Facades")
	_gauche = _person("gauche", Characters.GAUCHE, n, Vector3(-3.9, 0.03, 0.0), -PI * 0.5)
	_droite = _person("droite", Characters.DROITE, n, Vector3(3.9, 0.03, 0.0), PI * 0.5)
	var lg = VB.label(n, "« BONJOUR » (pancarte, an 1)\n« BONJOUR » (an 20)", Vector3(-4.3, 2.6, 0), 0.0035, Color(0.2, 0.15, 0.1), 40)
	var ld = VB.label(n, "« BONJOUR AUSSI »\n« IL FAIT BEAU » (an 3)", Vector3(4.3, 2.6, 0), 0.0035, Color(0.2, 0.15, 0.1), 40)
	if lg is Node3D:
		lg.rotation.y = PI * 0.5
	if ld is Node3D:
		ld.rotation.y = -PI * 0.5
	_table = Node3D.new()
	_table.name = "TableDuMilieu"
	n.add_child(_table)
	var tb := Builder.new()
	tb.cylinder(0.55, 0.55, 0.06, Vector3(0, 0.8, 0), Color(0.6, 0.42, 0.28), Basis(), 12)
	tb.box(Vector3(0.1, 0.8, 0.1), Vector3(0, 0.4, 0), Color(0.5, 0.35, 0.22), true)
	tb.sphere(0.08, Vector3(0.15, 0.9, 0.1), Color(0.95, 0.95, 1.0), Vector3(1, 0.8, 1), Basis(), 8)
	tb.sphere(0.08, Vector3(-0.15, 0.9, -0.1), Color(0.95, 0.95, 1.0), Vector3(1, 0.8, 1), Basis(), 8)
	tb.build(_table, Toon.vertex_color(0.01), "Table")
	_table.visible = _s("voisins_ok")
	if _s("voisins_ok"):
		_gauche.position = Vector3(-0.8, 0.03, 0)
		_droite.position = Vector3(0.8, 0.03, 0)
	var kg := [0]
	_hs(_gauche, Vector3(0, 2.05, 0), "Parler à Monsieur Gauche", func():
		if _s("voisins_ok"):
			_gauche.chibi.say(["Elle rit plus fort que sur ses pancartes.", "Vingt ans à écrire « bonjour ». Il suffisait de traverser."][kg[0] % 2], 5.0)
		else:
			_gauche.chibi.say(["Je communique avec ma voisine par pancartes. Depuis vingt ans. On n'a jamais été présentés.", "Traverser ? Mais... on ne traverse pas une conversation écrite. Ce serait impoli.", "Si seulement il y avait une raison de sortir. Une raison officielle. Avec du thé."][mini(kg[0], 2)], 6.0)
			Save.story["voisins_g"] = true
			Save.save_game()
		kg[0] += 1, func(): return true, 2.2)
	var kd := [0]
	_hs(_droite, Vector3(0, 2.05, 0), "Parler à Madame Droite", func():
		if _s("voisins_ok"):
			_droite.chibi.say(["Il est plus grand que sur ses pancartes. Enfin, ses pancartes ne sont pas très grandes.", "Demain, on essaie de se parler sans table. C'est très ambitieux."][kd[0] % 2], 5.0)
		else:
			_droite.chibi.say(["Monsieur Gauche est charmant. Il écrit très bien « bonjour ». Je ne connais pas sa voix.", "Sortir ? Seule ? Pour aller où ? Il n'y a rien, entre nos deux maisons. Juste de l'herbe.", "S'il y avait une table au milieu, je pourrais... non, il n'y a pas de table."][mini(kd[0], 2)], 6.0)
			Save.story["voisins_d"] = true
			Save.save_game()
		kd[0] += 1, func(): return true, 2.2)
	_hs(n, Vector3(0, 1.2, 0), "Installer une table et deux tasses au milieu", _neighbors_meet, func(): return _both_asked() and not _s("voisins_ok"), 3.6, 3.2)


func _both_asked() -> bool:
	return _s("voisins_g") and _s("voisins_d")


func _neighbors_meet() -> void:
	_table.visible = true
	Fx.puff(v.world, _table.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.95, 0.8))
	Bells.play(v.world, "ding", 0.0, _table.global_position + Vector3(0, 1.0, 0), -2.0)
	_text(_table.global_position + Vector3(0, 2.0, 0), "Une table. Deux tasses. Une raison officielle.", Color(1.0, 0.95, 0.75), 0.8, 3.5)
	var tw: Tween = v.create_tween().set_parallel(true)
	tw.tween_property(_gauche, "position", Vector3(-0.8, 0.03, 0), 3.0).set_delay(1.5)
	tw.tween_property(_droite, "position", Vector3(0.8, 0.03, 0), 3.0).set_delay(2.0)
	_later(5.5, func(): _gauche.chibi.say("Bonjour. ... C'est donc ça, votre voix.", 4.0))
	_later(10.0, func(): _droite.chibi.say("Bonjour aussi. Il fait beau. Je le dis, cette fois.", 4.0))
	_later(14.5, func():
		_flag("voisins_ok")
		_done("Les voisins d'en face", _table.global_position + Vector3(0, 2.6, 0), 15)
		v._pico("Vingt ans de pancartes, et il fallait juste une table. Je note : « les tables sont des ponts qui ne se donnent pas d'airs »."))


# --- La chanson sans dernière note --------------------------------------------------------------------------------

func _chanson() -> void:
	var n := _node("Melodie", SINGER)
	_mel = _person("melodie", Characters.MELODIE, n, Vector3.ZERO, 0.4)
	var k := [0]
	_hs(_mel, Vector3(0, 2.05, 0), "Parler à Mélodie", func():
		if _s("chanson_ok"):
			_mel.chibi.say(["Ma chanson est finie. Je peux enfin en commencer une autre. C'est terrifiant.", "Do. La note qui rentre à la maison. Je l'avais cherchée partout, sauf au début."][k[0] % 2], 5.0)
		else:
			_mel.chibi.say(["J'ai écrit une chanson il y a vingt ans. Il lui manque la dernière note. Elle reste suspendue, comme un pied en l'air.", "Une chanson, c'est un voyage. La dernière note doit ramener à la maison. À l'endroit d'où on est parti.", "Écoutez-la, puis essayez une note. Je n'ose plus : chaque mauvaise note me fait un trou dans le cœur. Un petit."][mini(k[0], 2)], 6.0)
		k[0] += 1, func(): return true, 2.2)
	_hs(_mel, Vector3(0, 2.4, 0), "Écouter la chanson", func(): _sing(-1), func(): return not _song_busy, 2.4)
	for i in ENDINGS.size():
		var ii := i
		_hs(_mel, Vector3(0, 2.75 + i * 0.32, 0), "Finir la chanson sur « %s »" % ENDINGS[i][0], func(): _sing(ii), func(): return not _song_busy and not _s("chanson_ok") and _s("chanson_heard"), 2.8)


func _sing(ending: int) -> void:
	_song_busy = true
	Save.story["chanson_heard"] = true
	var at := _mel.global_position + Vector3(0, 1.4, 0)
	for i in SONG.size():
		var f: float = SONG[i]
		_later(i * 0.45, func(): Bells.play(v.world, "marimba", f, at, -2.0))
	var t_end := SONG.size() * 0.45 + 0.3
	if ending < 0:
		_later(t_end, func():
			_text(at + Vector3(0, 1.0, 0), "... (la chanson reste en l'air)", Color(0.9, 0.9, 1.0), 0.7, 2.5)
			_song_busy = false)
		return
	var fr: float = ENDINGS[ending][1]
	_later(t_end, func(): Bells.play(v.world, "marimba", fr, at, 0.0))
	_later(t_end + 1.2, func():
		_song_busy = false
		if ending == 1:
			_mel.chibi.say("... Do. On est rentrés à la maison. Vingt ans de voyage, et la maison était au début de la chanson.", 6.0)
			if not _s("chanson_ok"):
				_flag("chanson_ok")
				_later(4.0, func():
					_done("La chanson sans dernière note", _mel.global_position + Vector3(0, 2.6, 0), 15)
					v._pico("La note manquante était la première. Je trouve ça très beau, et un peu vexant pour les autres notes."))
		else:
			_mel.chibi.say(["Non... ça reste en l'air. Comme une porte entrouverte.", "Celle-là part encore plus loin. Il faut rentrer, pas repartir.", "Presque. Mais « presque », en musique, ça s'entend de très loin."][ending % 3], 5.0))
