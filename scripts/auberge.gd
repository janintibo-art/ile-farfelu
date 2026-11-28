extends RefCounted
## v40 : « L'auberge des retrouvailles ». Les gens qu'on a aidés viennent s'installer
## à l'auberge du Dernier Verre, une fois leur chapitre terminé. On peut leur parler,
## écouter leurs conversations (qui dépendent parfois des choix faits), et trinquer
## avec tout le monde quand l'auberge est pleine.

const Fx := preload("res://scripts/fx.gd")
const Save := preload("res://scripts/save.gd")
const Bells := preload("res://scripts/bells.gd")
const Talker := preload("res://scripts/talker.gd")
const Characters := preload("res://scripts/characters.gd")

## [id, définition, drapeau requis, position dans l'auberge, point regardé]
const GUESTS := [
	["odile", Characters.ODILE, "ch2_done", Vector2(0.35, 2.85), Vector2(1.2, 2.2)],
	["gaspard", Characters.GASPARD, "ch2_done", Vector2(2.1, 2.85), Vector2(1.2, 2.2)],
	["hortense", Characters.HORTENSE, "ch3_done", Vector2(2.3, -0.2), Vector2(3.2, 0.4)],
	["leo", Characters.LEO, "ch3_done", Vector2(4.0, -0.1), Vector2(3.2, 0.4)],
	["tam", Characters.TAM, "ch4_done", Vector2(-1.7, 1.3), Vector2(-0.8, 0.6)],
	["carillon", Characters.CARILLON, "ch4_done", Vector2(-0.1, -0.3), Vector2(-0.8, 0.6)],
	["minuit", Characters.MINUIT, "ch5_done", Vector2(2.9, -2.5), Vector2(4.4, -1.2)],
	["jules", Characters.JULES, "ch6_done", Vector2(-1.9, -1.7), Vector2(-3.5, -1.7)],
	["anatole", Characters.ANATOLE, "lac_reflet", Vector2(0.9, -3.3), Vector2(0.9, -1.0)],
]

const PAIRS := [
	["odile", "gaspard", ["Tu as pris le dernier biscuit.", "C'était MON biscuit. J'ai un document.", "Tu as signé ce document avec ma main.", "...Alors c'est notre biscuit."]],
	["tam", "carillon", ["Dame Carillon, je peux taper sur votre cloche ?", "Seulement si tu frappes en mesure.", "BOUM BOUM... BOUM.", "Il y avait un temps en trop, mais il était sincère."]],
	["minuit", "jules", ["Vous êtes en retard, Monsieur Pivoine.", "Je suis majordome. Je suis en avance sur le retard.", "C'est une excuse très ponctuelle.", "Je l'avais préparée la semaine dernière."]],
	["hortense", "leo", ["Raconte-moi encore le thé trop chaud.", "Il soufflait dessus trois fois, puis il le buvait froid.", "Ça, c'est bien lui.", "Je ne l'ai jamais connu, et je l'aime bien."]],
	["anatole", "minuit", ["Monsieur Minuit, vous vous regardez dans le miroir, le matin ?", "À 7 h 02. Pendant onze secondes.", "Et vous vous trouvez beau ?", "Je me trouve à l'heure. C'est mieux."]],
	["gaspard", "tam", ["Petit, tu fais du bruit.", "Je fais de la MUSIQUE.", "Dans la forêt, on appelle ça un mensonge qui tape fort.", "Alors c'est un mensonge en rythme !"]],
	["carillon", "hortense", ["Vous aussi, vous avez retrouvé quelque chose ?", "J'ai retrouvé une place à table. Il y en a toujours deux.", "Chez moi, il y a toujours une cloche de plus.", "On garde de la place pour ceux qui reviennent."]],
]

var v
var guests := {}
var _t := 0.0
var _toast_cd := 0.0


func build() -> void:
	refresh()
	var inn: Node3D = v.nodes["auberge"]
	v.x.hotspot(inn, Vector3(1.6, 2.0, 1.0), "Écouter les conversations de l'auberge", _chat, func(): return _pairs().size() > 0, 3.4, 4.0)
	v.x.hotspot(inn, Vector3(1.6, 2.4, 1.0), "Lever son verre avec tout le monde", _toast, func(): return guests.size() >= 5 and _toast_cd <= 0.0, 3.2, 4.0)


func _s(k: String) -> bool:
	return Save.story.get(k, false)


func _later(t: float, c: Callable) -> void:
	v.get_tree().create_timer(t).timeout.connect(c)


func update(delta: float) -> void:
	_toast_cd -= delta
	_t += delta
	if _t > 2.0:
		_t = 0.0
		refresh()


## Fait entrer les invités dont le chapitre est terminé.
func refresh() -> void:
	var inn: Node3D = v.nodes.get("auberge")
	if inn == null:
		return
	for g in GUESTS:
		var id: String = g[0]
		if guests.has(id) or not _s(g[2]):
			continue
		var t := Talker.new()
		t.name = "Invite_" + id
		inn.add_child(t)
		var p: Vector2 = g[3]
		var look: Vector2 = g[4]
		t.position = Vector3(p.x, 0.03, p.y)
		t.setup(v, v.player, g[1])
		var d := look - p
		t.rest_yaw = atan2(-d.x, -d.y)
		t.chibi.rotation.y = t.rest_yaw
		guests[id] = t
		var k := [0]
		v.x.hotspot(t, Vector3(0, 2.05, 0), "Parler à " + String(g[1]["name"]), func():
			var lines := _lines(id)
			t.chibi.say(lines[k[0] % lines.size()], 6.0)
			k[0] += 1, func(): return true, 2.2, 2.6)


func _lines(id: String) -> Array:
	match id:
		"odile":
			return ["Gaspard et moi, on partage le pont. Le lundi, il le traverse dans un sens, moi dans l'autre.", "On s'est disputés quarante ans pour un pont. Maintenant on se dispute l'addition. C'est un progrès.", "Il a signé les deux documents de la même main. La sienne. Enfin, la mienne. Bref, la même."]
		"gaspard":
			return ["Odile prend toujours le dernier biscuit. Je le note. Dans un document officiel.", "Le pont tient. Nous aussi. C'est fou ce qu'un pont peut porter.", "Je suis venu boire un verre de l'autre côté de l'île. Pour une fois, c'est moi qui traverse."]
		"hortense":
			match String(Save.story.get("b_hortense", "")):
				"give":
					return ["Je me souviens de lui, maintenant. Ça fait mal, et c'est à moi.", "Il soufflait trois fois sur son thé. Je le revois. Je souffle trois fois, moi aussi, maintenant.", "Merci de me l'avoir rendu. Même le chagrin. Surtout le chagrin."]
				"keep":
					return ["Léo me raconte parfois un homme qui aimait le thé trop chaud. Je ne le connais pas. Il a l'air gentil.", "Je suis tranquille. Il paraît que c'est un choix. Je crois que c'était le bon, pour moi.", "Deux tasses, toujours. Je ne sais plus pourquoi, mais c'est joli."]
				_:
					return ["J'ai un morceau du souvenir, Léo a le reste. On se le raconte à tour de rôle.", "Deux tasses, toujours. Une pour moi, une pour l'histoire.", "Un souvenir partagé, ça pèse moitié moins. Et ça tient deux fois plus chaud."]
		"leo":
			return ["Je me souviens d'un mariage auquel je n'étais pas. C'était une belle fête.", "Hortense me prête ses souvenirs, je lui prête mes jambes. On fait une bonne équipe.", "À Brumelune, les bulles flottent moins haut, maintenant. Elles restent près des gens."]
		"tam":
			return ["BOUM ! Pardon. L'auberge a une acoustique formidable.", "Malo m'a demandé de taper moins fort. J'ai tapé moins vite. Il n'a pas vu la différence.", "Quand j'étais muet, je parlais avec les mains. Maintenant, je parle avec les mains ET la bouche. C'est fatigant."]
		"carillon":
			return ["Je suis venue écouter le silence de Port-Biscornu. Il est très bavard.", "Votre phare ne sonne pas. Je trouve ça triste, pour un phare.", "Quarante ans de cloches, et le plus beau son de ma vie, c'est ma voix qui revient."]
		"minuit":
			return ["J'ai pris trois minutes de vacances. Je les rends lundi.", "Quelqu'un volait des minutes. Moi, je les perds tout seul, au comptoir. C'est plus honnête.", "La réunion municipale a commencé à l'heure. Personne n'est venu. On a gagné quatre heures."]
		"jules":
			var lines := ["Je suis majordome en congé. Je range quand même les verres. Par réflexe. Et par jugement.", "Mon jeune moi m'a écrit. Il dit que je suis ennuyeux. Je lui ai répondu, en trois exemplaires."]
			match String(Save.story.get("ending", "")):
				"conserver":
					lines.append("Au château, rien ne bouge. J'ai pris des vacances pour voir des choses changer. Ce verre, par exemple : il se vide.")
				"liberer":
					lines.append("Monsieur Basile pleure le matin et sourit le soir. Je sers le thé aux deux heures.")
				"continuer":
					lines.append("Mademoiselle Lina m'a dessiné. Je suis de profil, avec un plateau. C'est ressemblant, hélas.")
				_:
					lines.append("Le bal est fini. Je ne m'habitue pas au silence des grandes salles.")
			return lines
		"anatole":
			return ["Je me regarde dans les verres, maintenant. Je suis beau sous tous les angles. Surtout celui du fond.", "Mon reflet voulait venir. Je l'ai laissé garder la maison. Celle qui n'existe pas.", "Au lac, les poissons me regardent différemment depuis que je me regarde."]
	return ["..."]


func _pairs() -> Array:
	var out := []
	for p in PAIRS:
		if guests.has(p[0]) and guests.has(p[1]):
			out.append(p)
	return out


func _chat() -> void:
	var ps := _pairs()
	if ps.is_empty():
		return
	var p: Array = ps[randi() % ps.size()]
	var lines: Array = p[2]
	for i in lines.size():
		var who: Talker = guests[p[i % 2]]
		var line: String = lines[i]
		_later(i * 3.2, func():
			if is_instance_valid(who):
				who.chibi.say(line, 3.0))


func _toast() -> void:
	_toast_cd = 20.0
	var inn: Node3D = v.nodes["auberge"]
	var shouts := ["Santé !", "À l'île !", "Tchin !", "À nous !", "À Pico !", "Au pont !", "BOUM !", "À l'heure !", "À mon reflet !"]
	var i := 0
	for id in guests:
		var t: Talker = guests[id]
		var s: String = shouts[i % shouts.size()]
		_later(0.3 + i * 0.35, func():
			if is_instance_valid(t):
				t.chibi.say(s, 2.5)
				t.chibi.pop())
		i += 1
	Bells.play(v.world, "ding", 0.0, inn.global_position + Vector3(0, 1.5, 0), -3.0)
	_later(0.6, func(): Bells.play(v.world, "ding", 0.0, inn.global_position + Vector3(0, 1.5, 0), -5.0).pitch_scale = 1.25)
	_later(3.5, func():
		v._pico("Tout le monde est là. C'est la première fois que l'île tient dans une seule pièce.")
		if not _s("auberge_fete"):
			Save.story["auberge_fete"] = true
			Save.shells += 15
			Save.save_game()
			Fx.text(v.world, v.player.global_position + Vector3(0, 2.2, 0), "+15 coquillages", Color(1.0, 0.85, 0.3), 1.0, 2.5))
