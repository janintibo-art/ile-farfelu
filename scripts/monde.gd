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
