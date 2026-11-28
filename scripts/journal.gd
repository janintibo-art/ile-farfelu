extends RefCounted
## Le carnet d'enquête : se remplit tout seul selon les drapeaux de l'histoire.
## Trois onglets : indices, personnes, objets. Chaque ligne tient sur un bouton.

const Save := preload("res://scripts/save.gd")

const TABS := ["clues", "people", "objects", "quests"]
const TAB_NAMES := {"clues": "INDICES", "people": "PERSONNES", "objects": "OBJETS", "quests": "QUÊTES"}


static func _f(k: String) -> bool:
	return Save.story.get(k, false)


static func lines(tab: String) -> Array:
	var out: Array = []
	match tab:
		"clues":
			out.append("Le MARDI a disparu. Personne ne s'en souvient.")
			var n := 0
			for k in ["c_baker", "c_fisher", "c_house", "c_inn", "c_petro", "c_light"]:
				if _f(k):
					n += 1
			out.append("Indices : %d / 6" % n)
			if _f("c_baker"):
				out.append("Boulangerie : 27 fournées notées mardi.")
				out.append("   ...jamais cuites. Qui les a écrites ?")
			if _f("c_fisher"):
				out.append("Ponton : planche neuve + papier bleu (« MARDI »).")
			if _f("c_house"):
				out.append("Maison bleue : traînée de peinture vers le phare.")
			if _f("c_inn"):
				out.append("Auberge : « E. Chardon » a loué la chambre 7.")
				out.append("   ...la chambre 7 « n'existe pas ».")
			if _f("c_petro"):
				out.append("Pétronille : « On n'a pas perdu mardi. On l'a rangé. »")
			if _f("c_light"):
				out.append("Phare : le papier bleu donne l'heure : 21 h.")
			if n >= 3:
				out.append("Conclusion : le mardi a été RANGÉ, pas oublié.")
			if n >= 6:
				out.append("Toutes les pistes mènent à l'horloge de la mairie.")
			if _f("mardi"):
				out.append("RÉSOLU : l'horloge repart. Mardi est revenu.")
			if _f("v2_started"):
				out.append("")
				out.append("VIREVOLTE : un pont, deux familles, deux actes.")
				if _f("doc_a"):
					out.append("Acte Aubépine (1203) : écriture penchée, encre violette.")
				if _f("doc_b"):
					out.append("Acte Ronceval (1204) : même écriture, même encre.")
				if _f("same_hand"):
					out.append("   ...les deux actes sont de la MÊME MAIN.")
				if _f("plaque"):
					out.append("Plaque sous le pont : « Bâti par tous, pour tous. »")
				if _f("greffe_blank"):
					out.append("Greffe : actes du pont vierges, déjà tamponnés.")
				if _f("pont_ok"):
					out.append("RÉSOLU : le pont est à tout le monde.")
				if _f("tr_key"):
					out.append("Maison de Travers : clé géante prise.")
				if _f("mot_juste"):
					out.append("Le Mot Juste : fragment du Registre obtenu.")
					out.append("Anselme : payé par « quelqu'un du Château » pour faire")
					out.append("   répéter que le Grand Cartographe n'existe pas.")
				if _f("ch2_done"):
					out.append("RÉSOLU : la forêt ne ment plus sur le père d'Éléonore.")
			if _f("v3_started"):
				out.append("")
				out.append("BRUMELUNE : des souvenirs ont changé de propriétaire.")
				if _f("b_g_mer"):
					out.append("Bulle bleue (voile, orage) : le boulanger la portait.")
				if _f("b_g_cap"):
					out.append("Bulle violette (étoiles, cap) : la chèvre la portait.")
				if _f("b_g_chev"):
					out.append("Bulle verte (trois chevreaux) : le marin la portait.")
				if _f("b_g_four"):
					out.append("Bulle chaude (levain, pâte) : oubliée dans un four.")
				if _f("b_g_vie"):
					out.append("Bulle dorée (Aristide, la tasse de plus) : Léo la portait.")
				if _f("b_voice_a"):
					out.append("Voix : « Garde-moi une place à table, Hortense. »")
				if _f("b_voice_b"):
					out.append("Voix : « Conserver. Tout conserver. » (Basile)")
				if _f("b_voice_c"):
					out.append("Voix : « Pico... ne leur dis rien. » (?)")
				if _f("b_tide"):
					out.append("Marée basse : la trappe de l'Archive est ouverte.")
				if _f("ar_key"):
					out.append("Archive : bulle-clé prise (ni trop bas, ni trop haut).")
				if _f("ch3_done"):
					out.append("Basile Plume : veut arrêter le phénomène « définitivement ».")
					out.append("   Il était ami avec le Grand Cartographe.")
				if _f("ch5_done"):
					out.append("Il y a 27 ans : Basile a voulu figer l'île. Armand Chardon")
					out.append("   a rattrapé les pages. Pico est la dernière page vivante.")
					out.append("   Le Registre n'écrit pas l'île : c'est elle qui existe tant qu'on la raconte.")
				if _f("ch6_done"):
					out.append("Lina Plume, fille de Basile, a existé : un « bal » l'a rangée")
					out.append("   dans les versions abandonnées. Basile garde son nom au chaud.")
				if _f("h_d0"):
					out.append("Hautes-Miettes : lettre « à Mlle L. Plume, poste restante ».")
				if _f("h_d1"):
					out.append("Pot de minutes : « CONSERVÉ, destination : Château ».")
				if _f("h_d2"):
					out.append("Badge : H. Sablier, Receveur des Minutes (Château).")
				if _f("ca_open"):
					out.append("Porte du Registre : « À ne jamais laisser chanter")
					out.append("   sans surveillance » (Pico).")
				if _f("k_jar"):
					out.append("Belloche : sons « conservés » en pots.")
					out.append("   (Château des Versions Officielles)")
				match str(Save.story.get("b_hortense", "")):
					"give":
						out.append("Hortense a récupéré toute sa mémoire d'Aristide.")
					"keep":
						out.append("Léo a gardé la mémoire d'Aristide. Hortense, la paix.")
					"share":
						out.append("Hortense et Léo se partagent la mémoire d'Aristide.")
		"people":
			var any := false
			var rows := [
				["malo_met", "Malo (auberge) : sait des choses sur la 7."],
				["mayor_met", "Théodore Patatras (maire) : cherche son registre."],
				["basile_met", "Basile (boulanger) : pétrit, ne regarde pas."],
				["gerard_met", "Gérard (pêcheur) : a trouvé une planche neuve."],
				["marguerite_met", "Marguerite : peint la maison en bleu."],
				["petro_met", "Pétronille : parle en énigmes, sert du thé."],
				["eleonore_met", "Éléonore Chardon : horlogère, cachée."],
				["odile_met", "Odile Aubépine : le pont est à elle (acte 1203)."],
				["gaspard_met", "Gaspard Ronceval : le pont est à lui (acte 1204)."],
				["mirette_met", "Mirette : a un lézard qui fut un dragon."],
				["anselme_met", "Maître Anselme : notaire des deux familles."],
				["honore_met", "Honoré Levain (Brumelune) : boulanger, se croit marin."],
				["ouessant_met", "Marin Ouessant : se croit éleveur de chèvres."],
				["hortense_met", "Hortense : met toujours deux tasses."],
				["leo_met", "Léo : pleure pour un monsieur qu'il n'a pas connu."],
				["tam_met", "Petit Tam (Belloche) : tambourineur sans voix."],
				["sifflot_met", "Maître Sifflot : luthier de flûtes, a perdu un oiseau."],
				["carillon_met", "Dame Carillon : gardienne des cloches."],
				["minuit_met", "Gaspard Minuit (Hautes-Miettes) : maire, déteste les réunions."],
				["quart_met", "Madame Quart : horlogère, quatre cadrans désaccordés."],
				["zephyr_met", "Petit Zéphyr : toujours en retard, donc épargné par la boucle."],
			]
			for r in rows:
				if _f(r[0]) or (r[0] == "malo_met" and _f("inn_met")):
					out.append(r[1])
					any = true
			if not any:
				out.append("(Personne pour l'instant.)")
		"quests":
			var any3 := false
			var qs := [
				["phare_done", "Le Phare de l'Envers : terminé. Page 1 obtenue."],
				["door_open", "La porte sans maison : ouverte (sur rien)."],
				["ch2_done", "L'auberge du Dernier Verre accueille ceux qu'on a aidés (ils arrivent chapitre après chapitre)."],
				["auberge_fete", "Tout le monde a trinqué à l'auberge."],
				["ch1_done", "Port-Biscornu : une guirlande de fanions par chapitre terminé, au-dessus de la place."],
				["public_wrote", "Tu as écrit dans le Registre public de Port-Biscornu."],
				["ghost_met", "Gustave croit hanter sa propre maison : lui prouver qu'il est vivant (3 preuves)."],
				["ghost_ok", "Le fantôme qui n'était pas mort : c'était le chat qui ronflait."],
				["keys_any", "Les sept clés inutiles : elles n'ouvrent rien... (à trouver sur toute l'île)."],
				["keys_ok", "Les sept clés inutiles : elles ouvrent le coffre des clés inutiles."],
				["clock_seen", "L'horloge allergique au matin éternue à chaque heure du matin."],
				["clock_ok", "L'horloge allergique : tournée vers l'ouest, elle ne craint plus le soleil."],
				["banc_met", "Monsieur Fessier cherche le meilleur banc de l'île depuis 40 ans."],
				["banc_ok", "Le concours du meilleur banc : le banc de Pasmaintenant gagne."],
				["voisins_g", "Les voisins d'en face se parlent par pancartes depuis 20 ans."],
				["voisins_ok", "Les voisins d'en face : enfin réunis autour d'une table."],
				["chanson_heard", "Mélodie cherche la dernière note de sa chanson."],
				["chanson_ok", "La chanson sans dernière note : c'était do."],
				["h85_ok", "La maison numéro 8½ : Madame Demi (ouverte à la demie)."],
				["lac_intro", "Le Lac Miroir : l'eau montre une maison et une tour qui n'existent pas."],
				["lac_refl_msg", "Lac Miroir : le reflet d'Anatole veut qu'il se regarde et se trouve beau."],
				["lac_reflet", "Lac Miroir : Anatole a retrouvé son reflet."],
				["lac_tour_ok", "Lac Miroir : la lanterne de la tour du reflet brille."],
				["lac_diff", "Lac Miroir : les trois différences sont trouvées."],
				["lac_ok", "LE LAC MIROIR : tous ses secrets !"],
				["lettre_found", "Une lettre de 40 ans au fond de la boîte : pour Brigitte."],
				["lettre_ok", "La lettre jamais envoyée : remise. Brigitte et le Capitaine se retrouvent."],
				["jardin_clue", "Le jardin abandonné : la terre est mouillée, traces carrées."],
				["jardin_ok", "Le jardinier invisible : c'était Édouard, la statue."],
				["pasm_asked", "Monsieur Pasmaintenant remet quelque chose à demain depuis 30 ans."],
				["pasm_ok", "Monsieur Pasmaintenant a mangé sa pomme. AUJOURD'HUI."],
				["tresor_taken", "Le Trésor de Personne porte malheur... à qui le garde pour soi ?"],
				["tresor_ok", "Le trésor de personne : partagé par le puits à vœux."],
				["phouse_0", "Pico construit sa maison avec un souvenir de chaque région."],
				["maison_pico", "Pico veut une maison : il en a une."],
				["door_seen", "La porte sans maison : trouver sa maison."],
				["fish_solved", "Le poisson rancunier : conflit résolu."],
				["fish_seen", "Le poisson rancunier : parler à Gérard."],
				["plank_given", "La planche : donnée à Gérard."],
				["plank_kept", "La planche : Pico la garde."],
				["key_asked", "La clé inconnue : Barnabé la veut. Pourquoi ?"],
				["photo2", "Chambre 7 : photo du héros devant le château."],
				["ch1_done", "CHAPITRE 1 TERMINÉ."],
				["v2_started", "Virevolte : démêler l'affaire du pont."],
				["pont_ok", "Le pont de Virevolte : réconcilié. Maison de Travers ouverte."],
				["mot_juste", "La Maison de Travers : Mot Juste obtenu."],
				["ch2_done", "CHAPITRE 2 TERMINÉ."],
				["v3_started", "Brumelune : rendre les bulles de souvenir à leurs propriétaires."],
				["b_cycle", "Brumelune : boulanger, marin et chèvre ont retrouvé leurs souvenirs."],
				["ch3_done", "CHAPITRE 3 TERMINÉ."],
				["b_done", "Brumelune : Hortense et Léo ont décidé. La trappe de l'Archive s'éveille."],
				["v4_started", "Belloche : rendre trois sons au village (rythme, oiseau, air)."],
				["k_drum", "Belloche : le rythme de Tam est retrouvé."],
				["k_bird", "Belloche : l'oiseau de Sifflot est retrouvé."],
				["k_bell", "Belloche : l'air de Dame Carillon est retrouvé."],
				["k_done", "Belloche : la Grosse Cloche sonne. Une porte vibre sous le clocher."],
				["ca_open", "Cathédrale des Échos : la Porte du Registre s'est ouverte sur une fausse note de Pico."],
				["page2", "Deuxième Page obtenue. Pico est inscrit au Grand Registre (voix de secours)."],
				["ch4_done", "CHAPITRE 4 TERMINÉ."],
				["v5_started", "Hautes-Miettes : trouver qui vole des minutes (boucle de 14h00)."],
				["h_sync", "Hautes-Miettes : les quatre cadrans sont accordés sur 3 heures."],
				["h_done", "Le Receveur des Minutes a parlé. Clé des Rouages obtenue."],
				["ob_room", "Observatoire Brisé : remonter le temps pièce par pièce."],
				["ch5_done", "CHAPITRE 5 TERMINÉ."],
				["m_intro", "Château des Versions Officielles : classer invités, portes et dates."],
				["m_classify_done", "Château : les six invités sont classés (vrais, souvenirs, versions)."],
				["m_book", "Château : le livre rouge est lu."],
				["m_time", "Château : la chronologie est remise dans l'ordre."],
				["ch6_done", "CHAPITRE 6 TERMINÉ."],
				["r_intro", "Grand Registre : recoudre trois déchirures, choisir sept histoires."],
				["r_tears", "Grand Registre : les trois déchirures sont recousues."],
				["r_sealed", "Grand Registre : sept histoires gardées."],
				["ch7_done", "CHAPITRE 7 TERMINÉ. Fin atteinte (on peut y retourner pour en voir une autre)."],
			]
			for q in qs:
				if _f(q[0]):
					if (q[0] == "door_seen" and _f("door_open")) or (q[0] == "fish_seen" and _f("fish_solved")):
						continue
					out.append(q[1])
					any3 = true
			if not any3:
				out.append("(Aucune quête secondaire pour l'instant.)")
		_:
			var any2 := false
			var objs := [
				["got_a", "Morceau de roue orange (boulangerie)."],
				["got_b", "Morceau de roue bleue (atelier)."],
				["c_petro", "Morceau de roue verte (Pétronille)."],
				["wheel_built", "Roue du mardi : assemblée à la mairie."],
				["got_axe", "Pièce centrale (Éléonore)."],
				["mot_juste", "Le Mot Juste (fragment du Registre)."],
				["ledger_seen", "Livre de comptes de l'auberge."],
			]
			for o in objs:
				if _f(o[0]):
					out.append(o[1])
					any2 = true
			if not any2:
				out.append("(Rien d'utile pour l'instant.)")
	return out
