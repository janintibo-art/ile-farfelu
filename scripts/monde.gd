extends RefCounted
## v43 : « L'île qui change » (chapitre 7). Port-Biscornu montre ce qu'on a fait :
##  - une guirlande de fanions de plus au-dessus de la place pour chaque chapitre terminé ;
##  - le Journal de Port-Biscornu, dont les gros titres suivent l'aventure ;
##  - après la fin du Grand Registre, la place change selon la fin choisie :
##      Conserver : une cloche de verre sur la fontaine, l'eau ne coule plus ;
##      Libérer   : des pages devenues oiseaux tournent au-dessus de la place ;
##      Continuer : les sept histoires gardées pendent aux guirlandes, et un Registre public
##                  attend sur un lutrin que chacun y écrive une ligne.

const Toon := preload("res://scripts/toon.gd")
const Builder := preload("res://scripts/builder.gd")
const Island := preload("res://scripts/island.gd")
const Fx := preload("res://scripts/fx.gd")
const Save := preload("res://scripts/save.gd")
const Bells := preload("res://scripts/bells.gd")
const VB := preload("res://scripts/village_build.gd")

const H := Island.VILLAGE_H
const SQ := Vector2(0.0, -49.5)
const TOP := 3.05
## Les guirlandes : [drapeau, point A, point B, couleurs]
const GARLANDS := [
	["ch1_done", Vector2(-3.5, -44.5), Vector2(3.5, -44.5), [Color(0.95, 0.35, 0.35), Color(1.0, 0.95, 0.9)]],
	["ch2_done", Vector2(-3.5, -44.5), Vector2(-9.0, -56.0), [Color(0.45, 0.8, 0.4), Color(0.95, 0.85, 0.35)]],
	["ch3_done", Vector2(3.5, -44.5), Vector2(9.0, -56.0), [Color(0.55, 0.75, 0.95), Color(0.75, 0.6, 0.9)]],
	["ch4_done", Vector2(0.0, -42.0), Vector2(-3.5, -44.5), [Color(1.0, 0.75, 0.3), Color(0.95, 0.5, 0.25)]],
	["ch5_done", Vector2(0.0, -42.0), Vector2(3.5, -44.5), [Color(0.85, 0.85, 0.95), Color(0.4, 0.45, 0.7)]],
	["ch6_done", Vector2(-9.0, -56.0), Vector2(9.0, -56.0), [Color(0.95, 0.6, 0.8), Color(1.0, 0.85, 0.4)]],
	["ch7_done", Vector2(-8.0, -47.0), Vector2(8.0, -47.0), [Color(1.0, 0.9, 0.4), Color(1.0, 1.0, 1.0), Color(0.5, 0.75, 1.0)]],
]
## Gros titres du journal, du plus ancien au plus récent : [drapeau, titre]
const NEWS := [
	["woke", "UN NAUFRAGÉ SUR LA PLAGE DES BAGAGES PERDUS. « Il a l'air perdu », dit un bagage."],
	["ch1_done", "LE MARDI EST REVENU ! La mairie ouvre un bureau des jours retrouvés."],
	["phare_done", "LE PHARE DE L'ENVERS VISITÉ. Il indique toujours la terre, mais avec plus de conviction."],
	["ch2_done", "VIREVOLTE : LE PONT APPARTIENT AUX DEUX FAMILLES. Elles se disputent désormais la peinture."],
	["ch3_done", "BRUMELUNE : LES SOUVENIRS RENTRENT CHEZ EUX. Certains ont préféré rester en vacances."],
	["ch4_done", "BELLOCHE RETROUVE SA VOIX. Plaintes pour tapage : 47. Plaintes pour silence : 0."],
	["ch5_done", "HAUTES-MIETTES : LES MINUTES VOLÉES RESTITUÉES. La réunion municipale reste trop longue."],
	["ch6_done", "BAL AU CHÂTEAU : LES INVITÉS ÉTAIENT-ILS VRAIS ? Notre envoyé spécial n'est pas sûr d'avoir existé."],
	["lac_ok", "LAC MIROIR : UN PÊCHEUR RETROUVE SON REFLET. « On est beaux », déclarent-ils."],
	["auberge_fete", "TOUT LE MONDE À L'AUBERGE ! Malo manque de verres, pas d'amis."],
	["ch7_done", "LE GRAND REGISTRE A ÉTÉ OUVERT. La suite au prochain numéro. Ou pas. Ça dépend de vous."],
]
const ROUTE := [Vector2(4.0, -36.0), Vector2(-1.0, -27.0), Vector2(-10.0, -18.0), Vector2(-16.0, -10.0), Vector2(-22.0, -3.0), Vector2(-26.0, 4.0)]
const NEW_BRIDGE_X := -16.0
const SIGNATURES := [
	"« Merci pour le pont. On le traverse dans les deux sens. » — Odile et Gaspard",
	"« Je suis venue à la demie. La vue était là aussi. » — Madame Demi",
	"« Un banc ici ? Non. Mais la vue fait oublier qu'on est debout. » — M. Fessier",
	"« BOUM. » — Petit Tam",
	"« J'ai dessiné le belvédère de profil. » — Lina",
	"« Arrivé à l'heure. Personne d'autre. » — Gaspard Minuit",
	"« Signé demain. » — M. Pasmaintenant",
]
const PUBLIC_LINES := [
	"« Aujourd'hui, la mer était à l'heure. » — un habitant",
	"« J'ai perdu mon parapluie. Il pleuvait vers le haut. » — anonyme",
	"« Gaspard a encore pris le dernier biscuit. » — O.",
	"« Le chat de Gustave a été élu maire pour la matinée. » — la mairie",
	"« Pico a chanté. Les mouettes ont applaudi par politesse. » — un témoin",
	"« Rien de spécial. Et c'est très bien. » — Madame Demi, à la demie",
	"« J'ai écrit cette ligne demain. » — M. Pasmaintenant",
	"« La fontaine fait un bruit de fontaine. Rassurant. » — Mélodie",
]

var v
var _garl: Array = []           # [drapeau, Node3D]
var _news_lbl: Label3D
var _news_n := -1
var _ending := "?"
var _end_node: Node3D
var _birds: Array = []
var _public_lbl: Label3D
var _t := 0.0
var _t2 := 2.0


func build() -> void:
	_extra_poles()
	for g in GARLANDS:
		var n := _garland(g[1], g[2], g[3])
		n.visible = _s(g[0])
		_garl.append([g[0], n])
	_newspaper()


func _s(k: String) -> bool:
	return Save.story.get(k, false)


func _later(t: float, c: Callable) -> void:
	v.get_tree().create_timer(t).timeout.connect(c)


func _p(x: Vector2, y := 0.0) -> Vector3:
	return Vector3(x.x, H + y, x.y)


# --- Guirlandes ------------------------------------------------------------------------------------

func _extra_poles() -> void:
	var b := Builder.new()
	for x in [-8.0, 8.0]:
		b.cylinder(0.05, 0.07, 3.1, Vector3(x, H + 1.55, -47.0), VB.DARK_WOOD, Basis(), 6)
		b.sphere(0.09, Vector3(x, H + 3.15, -47.0), Color(1.0, 0.85, 0.4), Vector3.ONE, Basis(), 6)
	b.build(v, Toon.vertex_color(0.01), "PoteauxGuirlande")


func _garland(a: Vector2, b2: Vector2, cols: Array) -> Node3D:
	var n := Node3D.new()
	n.name = "Guirlande"
	v.add_child(n)
	var b := Builder.new()
	var pa := _p(a, TOP)
	var pb := _p(b2, TOP)
	var ln := pa.distance_to(pb)
	var count := int(ln / 0.55)
	var sag := 0.25 + ln * 0.03
	var prev := pa
	for i in range(1, count + 1):
		var u := float(i) / count
		var q := pa.lerp(pb, u)
		q.y -= sin(u * PI) * sag
		# la ficelle
		var mid := (prev + q) * 0.5
		var d := q - prev
		var bas := Basis.looking_at(d.normalized(), Vector3.UP) if d.length() > 0.01 else Basis()
		b.box(Vector3(0.02, 0.02, d.length()), mid, Color(0.95, 0.95, 0.9), false, bas)
		# le fanion (un losange qui pend)
		if i < count:
			var col: Color = cols[i % cols.size()]
			var yaw := atan2(d.x, d.z)
			b.box(Vector3(0.24, 0.24, 0.02), q + Vector3(0, -0.17, 0), col, false, Basis(Vector3.UP, yaw + PI * 0.5) * Basis(Vector3.BACK, PI * 0.25))
		prev = q
	b.build(n, Toon.vertex_color(0.0), "Fanions")
	return n


# --- Le Journal de Port-Biscornu --------------------------------------------------------------------

func _newspaper() -> void:
	var n := Node3D.new()
	n.name = "JournalDePortBiscornu"
	v.add_child(n)
	n.position = Vector3(2.4, H, -45.5)
	var b := Builder.new()
	b.cylinder(0.06, 0.06, 2.4, Vector3(-0.7, 1.2, 0), VB.DARK_WOOD, Basis(), 6)
	b.cylinder(0.06, 0.06, 2.4, Vector3(0.7, 1.2, 0), VB.DARK_WOOD, Basis(), 6)
	b.box(Vector3(1.6, 1.1, 0.05), Vector3(0, 1.8, 0), Color(0.97, 0.95, 0.88), false)
	b.box(Vector3(1.7, 0.12, 0.12), Vector3(0, 2.42, 0), VB.DARK_WOOD, false)
	b.build(n, Toon.vertex_color(0.01), "Kiosque")
	VB.label(n, "LE JOURNAL DE PORT-BISCORNU", Vector3(0, 2.25, 0.04), 0.0028, Color(0.15, 0.12, 0.1), 40, 0.0, 0)
	_news_lbl = VB.label(n, "", Vector3(0, 1.75, 0.04), 0.0022, Color(0.2, 0.15, 0.12), 32, 0.0, 0)
	_news_lbl.width = 620.0
	_news_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.x.hotspot(n, Vector3(0, 1.0, 0.5), "Lire les anciens numéros", func():
		var items := []
		for e in NEWS:
			if _s(e[0]):
				items.append(e[1])
		if items.is_empty():
			return
		var pick: String = items[randi() % items.size()]
		Fx.text(v.world, n.global_position + Vector3(0, 2.9, 0.3), "Ancien numéro : " + pick, Color(1.0, 0.95, 0.8), 0.7, 5.0)
		Bells.play(v.world, "click", 0.0, n.global_position + Vector3(0, 1.6, 0), -6.0)
		, func(): return true, 2.4, 3.0)


func _update_news() -> void:
	var items := []
	for e in NEWS:
		if _s(e[0]):
			items.append(e[1])
	if items.size() == _news_n:
		return
	_news_n = items.size()
	var last := items.slice(maxi(0, items.size() - 2))
	last.reverse()
	_news_lbl.text = "\n\n".join(last) if not last.is_empty() else "Rien à signaler. Comme d'habitude."


# --- La place après la fin --------------------------------------------------------------------------

func _build_ending(kind: String) -> void:
	if _end_node and is_instance_valid(_end_node):
		v.x.hot = v.x.hot.filter(func(h): return not _end_node.is_ancestor_of(h["btn"]))
		_end_node.queue_free()
	_end_node = null
	_birds.clear()
	_public_lbl = null
	if kind == "":
		return
	var n := Node3D.new()
	n.name = "PlaceApresLaFin"
	v.add_child(n)
	_end_node = n
	var fp := _p(SQ)
	_routes(n, kind)
	match kind:
		"conserver":
			# cloche de verre sur la fontaine
			var dome := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 2.4
			sm.height = 4.8
			sm.is_hemisphere = true
			dome.mesh = sm
			var mat := StandardMaterial3D.new()
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(0.85, 0.92, 1.0, 0.22)
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			dome.material_override = mat
			dome.position = fp
			n.add_child(dome)
			var b := Builder.new()
			b.torus(0.06, 2.4, fp + Vector3(0, 0.02, 0), Color(0.8, 0.7, 0.4), Basis())
			b.build(n, Toon.vertex_color(0.0), "Socle")
			VB.label(n, "RIEN NE BOUGE. MERCI.\n— B. Plume, Conservateur", fp + Vector3(0, 0.6, 2.45), 0.0035, Color(0.3, 0.25, 0.35), 40, 0.0, 0)
		"liberer":
			for k in 10:
				var bird := Node3D.new()
				n.add_child(bird)
				var bb := Builder.new()
				bb.box(Vector3(0.36, 0.02, 0.26), Vector3(-0.17, 0, 0), Color(1.0, 0.99, 0.95), false, Basis(Vector3.FORWARD, 0.35))
				bb.box(Vector3(0.36, 0.02, 0.26), Vector3(0.17, 0, 0), Color(1.0, 0.99, 0.95), false, Basis(Vector3.FORWARD, -0.35))
				bb.build(bird, Toon.vertex_color(0.0), "Page")
				_birds.append(bird)
			VB.label(n, "Les pages se sont envolées.\nCertaines reviendront. D'autres non.", fp + Vector3(0, 0.75, 2.1), 0.0035, Color(0.25, 0.25, 0.35), 40, 0.0, 0)
		"continuer":
			# les sept histoires gardées pendent à la guirlande du chapitre 7
			var chosen: Array = Save.story.get("r_chosen", [])
			var titles := {}
			if v.reg:
				for s in v.reg.STORIES:
					titles[s[0]] = s[1]
			var pa := _p(Vector2(-8.0, -47.0), TOP)
			var pb := _p(Vector2(8.0, -47.0), TOP)
			var b := Builder.new()
			for i in chosen.size():
				var u := (i + 1.0) / (chosen.size() + 1.0)
				var q := pa.lerp(pb, u)
				q.y -= sin(u * PI) * (0.25 + 16.0 * 0.03) + 0.55
				b.box(Vector3(0.7, 0.5, 0.02), q, Color(1.0, 0.98, 0.9), false)
				var t := VB.label(n, String(titles.get(chosen[i], "?")), q + Vector3(0, 0, 0.02), 0.0018, Color(0.2, 0.15, 0.1), 32, 0.0, 0)
				t.width = 300.0
				t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			# le lutrin du Registre public
			var lp := Vector3(2.9, H, -52.4)
			b.box(Vector3(0.12, 1.0, 0.12), lp + Vector3(0, 0.5, 0), VB.DARK_WOOD, true)
			b.box(Vector3(0.8, 0.06, 0.6), lp + Vector3(0, 1.05, 0), VB.DARK_WOOD, false, Basis(Vector3.RIGHT, -0.4))
			b.box(Vector3(0.7, 0.03, 0.5), lp + Vector3(0, 1.09, 0.02), Color(1.0, 0.97, 0.88), false, Basis(Vector3.RIGHT, -0.4))
			b.build(n, Toon.vertex_color(0.01), "HistoiresEtLutrin")
			VB.label(n, "REGISTRE PUBLIC\nchacun peut y écrire", lp + Vector3(0, 1.55, 0.0), 0.003, Color(1.0, 0.95, 0.75), 40)
			_public_lbl = VB.label(n, "", lp + Vector3(0, 1.25, 0.25), 0.0022, Color(0.2, 0.15, 0.1), 32, 0.0, 0)
			_public_lbl.width = 380.0
			_public_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_public_lbl.rotation.x = -0.4
			_show_public()
			var holder := Node3D.new()
			n.add_child(holder)
			holder.position = lp
			v.x.hotspot(holder, Vector3(0, 1.7, 0.5), "Écrire une ligne dans le Registre public", _write_public, func(): return true, 3.4, 3.0)


func _show_public() -> void:
	if _public_lbl == null:
		return
	var n := int(Save.story.get("public_n", 0))
	_public_lbl.text = "(page blanche)" if n == 0 else PUBLIC_LINES[(n - 1) % PUBLIC_LINES.size()]


func _write_public() -> void:
	var n := int(Save.story.get("public_n", 0)) + 1
	Save.story["public_n"] = n
	Save.story["public_wrote"] = true
	Save.save_game()
	_show_public()
	Bells.play(v.world, "click", 0.0, v.player.global_position + Vector3(0, 1.2, 0), -4.0)
	Fx.text(v.world, Vector3(2.9, H + 2.3, -52.4), "Ligne ajoutée. Quelqu'un, demain, la corrigera. C'est le principe.", Color(1.0, 0.95, 0.8), 0.7, 3.5)
	if n == 1:
		Save.shells += 5
		Save.save_game()
		_later(1.5, func(): v._pico("Tu viens d'écrire l'histoire de l'île. Une ligne. Ce sont les plus importantes, les lignes."))


# --- Mise à jour --------------------------------------------------------------------------------------

func refresh() -> void:
	for g in _garl:
		var on := _s(g[0])
		if on and not g[1].visible:
			g[1].visible = true
		elif not on:
			g[1].visible = false
	_update_news()
	var kind := String(Save.story.get("ending", "")) if _s("ch7_done") else ""
	if kind != _ending:
		_ending = kind
		_build_ending(kind)


func update(delta: float) -> void:
	_t += delta
	_t2 += delta
	if _t2 > 2.0:
		_t2 = 0.0
		refresh()
	for k in _birds.size():
		var bird: Node3D = _birds[k]
		var a := _t * (0.35 + k * 0.03) + k * TAU / _birds.size()
		var r := 3.2 + (k % 3) * 1.1
		bird.global_position = Vector3(SQ.x + cos(a) * r, H + 4.2 + sin(_t * 1.3 + k) * 0.5 + (k % 2) * 0.8, SQ.y + sin(a) * r)
		bird.rotation.y = -a
		bird.rotation.z = sin(_t * 9.0 + k) * 0.5



# --- Les routes qui changent (v45) ------------------------------------------------------------------

func _route_points(step: float) -> Array:
	var out := []
	for i in ROUTE.size() - 1:
		var a: Vector2 = ROUTE[i]
		var b: Vector2 = ROUTE[i + 1]
		var n := int(a.distance_to(b) / step)
		for k in n:
			out.append(a.lerp(b, float(k) / n))
	out.append(ROUTE.back())
	return out


func _gy(p: Vector2) -> float:
	return Island.height(p.x, p.y)


func _routes(n: Node3D, kind: String) -> void:
	var top: Vector2 = ROUTE.back()
	var tp := Vector3(top.x, _gy(top), top.y)
	match kind:
		"continuer":
			# le Chemin des Histoires : des pavés qui brillent jusqu'au belvédère
			var b := Builder.new()
			var pts := _route_points(1.6)
			for i in pts.size():
				var q: Vector2 = pts[i]
				b.cylinder(0.42, 0.45, 0.08, Vector3(q.x, _gy(q) + 0.04, q.y), Color(1.0, 0.92, 0.65) if i % 2 == 0 else Color(0.95, 0.85, 0.75), Basis(), 8)
			b.build(n, Toon.unlit(Color(1.0, 0.93, 0.7)), "CheminDesHistoires")
			# le belvédère
			var g := Builder.new()
			for k in 6:
				var a := k * TAU / 6.0
				g.cylinder(0.08, 0.08, 2.6, tp + Vector3(cos(a) * 2.2, 1.3, sin(a) * 2.2), VB.DARK_WOOD, Basis(), 6)
			g.cylinder(0.05, 2.7, 1.2, tp + Vector3(0, 3.1, 0), Color(0.95, 0.5, 0.4), Basis(), 6)
			g.cylinder(2.4, 2.4, 0.15, tp + Vector3(0, 0.08, 0), Color(0.85, 0.75, 0.6), Basis(), 12)
			g.box(Vector3(1.4, 0.08, 0.45), tp + Vector3(0, 0.45, -1.2), VB.WOOD, true)
			g.box(Vector3(0.5, 1.0, 0.35), tp + Vector3(1.2, 0.5, 0.6), VB.DARK_WOOD, true)
			g.box(Vector3(0.6, 0.08, 0.45), tp + Vector3(1.2, 1.05, 0.6), Color(0.95, 0.9, 0.75), false)
			g.build(n, Toon.vertex_color(0.01), "Belvedere")
			VB.label(n, "BELVÉDÈRE DES HABITANTS\n(construit par tout le monde)", tp + Vector3(0, 2.6, -2.3), 0.004, Color(0.3, 0.2, 0.15), 40, PI)
			var lv := Node3D.new()
			n.add_child(lv)
			lv.global_position = tp + Vector3(1.2, 0, 0.6)
			var k2 := [0]
			v.x.hotspot(lv, Vector3(0, 1.5, 0.4), "Lire le livre d'or", func():
				Fx.text(v.world, lv.global_position + Vector3(0, 2.0, 0), SIGNATURES[k2[0] % SIGNATURES.size()], Color(1.0, 0.95, 0.8), 0.7, 5.0)
				k2[0] += 1
				if not _s("belvedere_seen"):
					Save.story["belvedere_seen"] = true
					Save.shells += 5
					Save.save_game()
					_later(1.0, func(): v._pico("Un chemin qui n'existait pas. Construit par des gens qui n'avaient jamais rien construit ensemble. Il penche un peu. C'est sa signature.")), func(): return true, 2.4, 3.0)
			# le Pont des habitants, au-dessus du ruisseau
			var cz := Island.creek_z(NEW_BRIDGE_X)
			var za := cz - 4.0
			var zb := cz + 4.0
			var ya := _gy(Vector2(NEW_BRIDGE_X, za))
			var yb := _gy(Vector2(NEW_BRIDGE_X, zb))
			var pb := Builder.new()
			var cols := [Color(0.95, 0.4, 0.4), Color(0.4, 0.7, 0.95), Color(0.98, 0.8, 0.3), Color(0.5, 0.8, 0.45), Color(0.8, 0.55, 0.9)]
			var steps := 16
			for i in steps:
				var u := (i + 0.5) / steps
				var z := lerpf(za, zb, u)
				var y := lerpf(ya, yb, u) + sin(u * PI) * 0.6
				pb.box(Vector3(1.8, 0.1, 0.46), Vector3(NEW_BRIDGE_X + randf_range(-0.05, 0.05), y, z), cols[i % cols.size()], false, Basis(Vector3.UP, randf_range(-0.06, 0.06)))
			for sx in [-0.95, 0.95]:
				for i in 5:
					var u := i / 4.0
					pb.box(Vector3(0.08, 0.8, 0.08), Vector3(NEW_BRIDGE_X + sx, lerpf(ya, yb, u) + sin(u * PI) * 0.6 + 0.4, lerpf(za, zb, u)), VB.DARK_WOOD, false)
			# collisions : deux rampes
			var mid := Vector3(NEW_BRIDGE_X, (ya + yb) * 0.5 + 0.6, cz)
			var pa3 := Vector3(NEW_BRIDGE_X, ya, za)
			var pb3 := Vector3(NEW_BRIDGE_X, yb, zb)
			for seg in [[pa3, mid], [mid, pb3]]:
				var s0: Vector3 = seg[0]
				var s1: Vector3 = seg[1]
				var d := s1 - s0
				var bas := Basis(Vector3.RIGHT, -atan2(d.y, d.z))
				pb.box(Vector3(1.8, 0.1, Vector2(d.z, d.y).length() + 0.2), (s0 + s1) * 0.5, VB.WOOD, true, bas)
			pb.build(n, Toon.vertex_color(0.01), "PontDesHabitants")
			VB.label(n, "PONT DES HABITANTS\n« Construit mal, mais ensemble »", Vector3(NEW_BRIDGE_X + 1.3, ya + 1.4, za - 0.3), 0.004, Color(0.25, 0.18, 0.12), 40)
		"liberer":
			# un sentier de fleurs sauvages, et le dessin de Lina en haut de la colline
			var b := Builder.new()
			var cols := [Color(1.0, 0.45, 0.55), Color(1.0, 0.85, 0.3), Color(0.6, 0.5, 1.0), Color(1.0, 1.0, 1.0)]
			var pts := _route_points(0.9)
			for i in pts.size():
				var q: Vector2 = pts[i] + Vector2(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6))
				var y := _gy(q)
				b.cylinder(0.02, 0.02, 0.35, Vector3(q.x, y + 0.17, q.y), Color(0.3, 0.6, 0.3), Basis(), 4)
				b.sphere(0.1, Vector3(q.x, y + 0.38, q.y), cols[i % cols.size()], Vector3.ONE, Basis(), 6)
			# le chevalet
			b.box(Vector3(0.06, 1.6, 0.06), tp + Vector3(-0.4, 0.8, 0.0), VB.DARK_WOOD, false, Basis(Vector3.BACK, 0.12))
			b.box(Vector3(0.06, 1.6, 0.06), tp + Vector3(0.4, 0.8, 0.0), VB.DARK_WOOD, false, Basis(Vector3.BACK, -0.12))
			b.box(Vector3(1.1, 0.8, 0.04), tp + Vector3(0, 1.3, -0.05), Color(1.0, 0.99, 0.95), false)
			# le phare du dessin, qui regarde « ailleurs »
			b.box(Vector3(0.14, 0.45, 0.02), tp + Vector3(0.2, 1.22, -0.08), Color(0.95, 0.35, 0.35), false)
			b.box(Vector3(0.2, 0.06, 0.02), tp + Vector3(0.2, 1.48, -0.08), Color(0.3, 0.3, 0.35), false)
			b.box(Vector3(0.5, 0.05, 0.02), tp + Vector3(-0.15, 1.56, -0.08), Color(1.0, 0.9, 0.4), false, Basis(Vector3.BACK, -0.5))
			b.build(n, Toon.vertex_color(0.01), "SentierFleuri")
			VB.label(n, "« Le phare regarde ailleurs. Je vais voir où. » — Lina", tp + Vector3(0, 0.75, -0.1), 0.0032, Color(0.3, 0.25, 0.3), 40, PI)
		"conserver":
			# le chemin du belvédère n'apparaîtra jamais : une vitre le barre
			var base: Vector2 = ROUTE[3]
			var bp := Vector3(base.x, _gy(base), base.y)
			var glass := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(5.0, 2.4, 0.08)
			glass.mesh = bm
			var mat := StandardMaterial3D.new()
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(0.8, 0.9, 1.0, 0.25)
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glass.material_override = mat
			n.add_child(glass)
			glass.global_position = bp + Vector3(0, 1.2, 0)
			var d: Vector2 = ROUTE[4] - ROUTE[2]
			glass.rotation.y = atan2(d.x, d.y) + PI * 0.5
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(5.0, 2.4, 0.3)
			cs.shape = bs
			body.add_child(cs)
			glass.add_child(body)
			VB.label(n, "CHEMIN NON PRÉVU PAR LA VERSION OFFICIELLE.\nMerci de rester sur les chemins définitifs.", bp + Vector3(0, 2.6, 0), 0.0035, Color(0.85, 0.9, 1.0), 40)
