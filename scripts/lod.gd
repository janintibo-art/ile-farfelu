extends Node
## v46 : le chef d'orchestre des performances (« niveaux de détail »).
## Cinq fois par seconde, il regarde ce qui est près du joueur et :
##  - les persos (chibis) : animés et détaillés de près (< 12 m), fusionnés en un
##    seul dessin plus loin (12–45 m), cachés au-delà (> 45 m) ou s'ils sont dans
##    une zone invisible. Un perso qui parle garde sa bulle.
##  - les habitants qui tournent la tête (Talker) : seulement à moins de 10 m ;
##  - les animaux et les promeneurs : seulement à moins de 40 m ;
##  - les petits objets et les textes : une distance d'affichage selon leur taille
##    (un caillou de 30 cm n'est plus dessiné à 60 m). Les objets ajoutés plus tard
##    (zones construites à la demande, quêtes...) sont réglés automatiquement.

const NEAR_IN := 12.0
const NEAR_OUT := 14.0
const FAR_IN := 45.0
const FAR_OUT := 50.0
const TALK_ON := 10.0
const ANIMAL_ON := 40.0
const NPC_ON := 45.0
const TICK := 0.2

static var chibis: Array = []
static var talkers: Array = []
static var animals: Array = []
static var walkers: Array = []
static var inst: Node

var player
var _t := 0.0
var _pending: Array = []
var _skip_roots: Array = []
var stats := {"near": 0, "mid": 0, "far": 0}


static func add_chibi(c: Node) -> void:
	chibis.append(c)


static func add_talker(t: Node) -> void:
	talkers.append(t)


static func add_animal(a: Node) -> void:
	animals.append(a)


static func add_walker(n: Node) -> void:
	walkers.append(n)


func setup(p_player) -> void:
	player = p_player
	inst = self
	_skip_roots = [player]
	if player.get("origin"):
		_skip_roots.append(player.origin)
	_scan(get_tree().root)
	# tout ce qui existe au chargement est réglé tout de suite (pendant l'écran de chargement)
	while not _pending.is_empty():
		_flush_pending(Vector3.ZERO)
	get_tree().node_added.connect(_on_node_added)
	_update()


func _exit_tree() -> void:
	if inst == self:
		inst = null


func _on_node_added(n: Node) -> void:
	if n is GeometryInstance3D:
		_pending.append(n)


func _scan(root: Node) -> void:
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is GeometryInstance3D:
			_pending.append(n)
		for c in n.get_children():
			stack.append(c)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = TICK
	_update()


func _update() -> void:
	if player == null or not is_instance_valid(player) or player.camera == null:
		return
	var cam: Vector3 = player.camera.global_position
	_update_chibis(cam)
	_update_talkers(cam)
	_update_simple(animals, cam, ANIMAL_ON, false)
	_update_simple(walkers, cam, NPC_ON, true)
	_flush_pending(cam)


# --- Persos ------------------------------------------------------------------------------------

func _update_chibis(cam: Vector3) -> void:
	var near := 0
	var mid := 0
	var far := 0
	var builds := 0
	var i := chibis.size() - 1
	while i >= 0:
		var c = chibis[i]
		if not is_instance_valid(c):
			chibis.remove_at(i)
			i -= 1
			continue
		i -= 1
		if not c.is_inside_tree() or c.body_root == null:
			continue
		if c.get_parent() == player:
			# l'avatar du joueur reste détaillé ; caché (vue 1re personne) = pas d'animation
			if c.lod != 0:
				c.set_lod(0)
			var want: bool = c.is_visible_in_tree() or c._bubble_left > 0.0
			if want != c.is_processing():
				c.set_process(want)
			continue
		var level := 2
		if c.is_visible_in_tree():
			var sc: float = maxf(c.global_basis.get_scale().x, 0.05)
			var d: float = cam.distance_to(c.global_position) / sc
			var cur: int = c.lod
			if d < NEAR_IN or (cur == 0 and d < NEAR_OUT):
				level = 0
			elif d < FAR_IN or (cur == 1 and d < FAR_OUT):
				level = 1
		# fabriquer le maillage fusionné coûte un peu : 2 par passage au maximum
		# (en attendant, le perso reste en pleine forme, sans « pop »)
		if level == 1 and c.lod_mesh == null:
			if builds >= 2:
				level = 0
			else:
				builds += 1
		c.set_lod(level)
		match level:
			0:
				near += 1
			1:
				mid += 1
			_:
				far += 1
	stats = {"near": near, "mid": mid, "far": far}


func _update_talkers(cam: Vector3) -> void:
	var i := talkers.size() - 1
	while i >= 0:
		var t = talkers[i]
		if not is_instance_valid(t):
			talkers.remove_at(i)
			i -= 1
			continue
		i -= 1
		if not t.is_inside_tree():
			continue
		var on: bool = t.is_visible_in_tree() and cam.distance_to(t.global_position) < TALK_ON
		if on != t.is_physics_processing():
			t.set_physics_process(on)
			if not on and not t.moving and t.chibi:
				t.chibi.rotation.y = t.rest_yaw


func _update_simple(list: Array, cam: Vector3, dist: float, physics: bool) -> void:
	var i := list.size() - 1
	while i >= 0:
		var n = list[i]
		if not is_instance_valid(n):
			list.remove_at(i)
			i -= 1
			continue
		i -= 1
		if not n.is_inside_tree():
			continue
		var on: bool = n.is_visible_in_tree() and cam.distance_to(n.global_position) < dist
		if physics:
			if on != n.is_physics_processing():
				n.set_physics_process(on)
		elif on != n.is_processing():
			n.set_process(on)


# --- Distances d'affichage des petits objets ----------------------------------------------------

func _flush_pending(_cam: Vector3) -> void:
	var n := 0
	while not _pending.is_empty() and n < 400:
		var g = _pending.pop_back()
		n += 1
		if is_instance_valid(g) and g.is_inside_tree():
			_apply_range(g)


func _skipped(g: Node) -> bool:
	var p: Node = g
	var depth := 0
	while p != null and depth < 12:
		if p in _skip_roots:
			return true
		if p.has_method("set_lod"):
			return true   # morceau de perso : géré par le niveau de détail
		if p is Camera3D:
			return true
		p = p.get_parent()
		depth += 1
	return false


func _apply_range(g: GeometryInstance3D) -> void:
	if g.visibility_range_end > 0.0 or g.visibility_range_begin > 0.0:
		return
	if g is GPUParticles3D or g is CPUParticles3D:
		return
	var range_end := 0.0
	if g is Label3D:
		var l: Label3D = g
		if l.billboard != BaseMaterial3D.BILLBOARD_DISABLED or l.no_depth_test or l.text == "":
			return
		if _skipped(g):
			return
		var box := l.get_aabb()
		var sc := l.global_basis.get_scale()
		var s: float = maxf(box.size.x * sc.x, box.size.y * sc.y)
		range_end = clampf(s * 30.0, 12.0, 70.0)
	elif g is MeshInstance3D or g is MultiMeshInstance3D:
		if _skipped(g) or g.has_meta("lod_twin"):
			return
		var box2 := g.get_aabb()
		if box2.size == Vector3.ZERO:
			return
		var sc2 := g.global_basis.get_scale()
		var s2: float = maxf(box2.size.x * sc2.x, maxf(box2.size.y * sc2.y, box2.size.z * sc2.z))
		if s2 < 0.5:
			range_end = 30.0
		elif s2 < 1.5:
			range_end = 45.0
		elif s2 < 4.0:
			range_end = 80.0
		elif s2 < 10.0:
			range_end = 140.0
		# Contour noir : au-delà de quelques mètres il fait moins d'un pixel ; on
		# dessine alors une copie sans contour (une passe de dessin au lieu de deux).
		var out_end := _outline_range(g, s2)
		if out_end > 0.0 and (range_end == 0.0 or range_end > out_end + 5.0):
			_make_twin(g, out_end, range_end)
			g.visibility_range_end = out_end
			g.visibility_range_end_margin = 0.0
			return
		if range_end == 0.0:
			return
	else:
		return
	g.visibility_range_end = range_end
	g.visibility_range_end_margin = range_end * 0.1


var _plain_cache := {}


## Distance à partir de laquelle le contour fait moins d'un pixel (0 = pas de contour).
func _outline_range(g: GeometryInstance3D, size: float) -> float:
	var mat = g.material_override
	if not (mat is ShaderMaterial) or not (mat.next_pass is ShaderMaterial):
		return 0.0
	var th = mat.next_pass.get_shader_parameter("thickness")
	if not (th is float) or th <= 0.0:
		return 0.0
	var r := clampf(th * 2000.0, 15.0, 120.0)
	if size > r * 0.5:
		return 0.0   # très grand objet : on garde le contour partout
	return r


func _plain(mat: ShaderMaterial) -> ShaderMaterial:
	if _plain_cache.has(mat):
		return _plain_cache[mat]
	var m2: ShaderMaterial = mat.duplicate()
	m2.next_pass = null
	_plain_cache[mat] = m2
	return m2


func _make_twin(g: GeometryInstance3D, begin: float, end: float) -> void:
	var t: GeometryInstance3D
	if g is MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = g.mesh
		t = mi
	else:
		var mm := MultiMeshInstance3D.new()
		mm.multimesh = g.multimesh
		t = mm
	t.name = "SansContour"
	t.set_meta("lod_twin", true)
	t.material_override = _plain(g.material_override)
	t.cast_shadow = g.cast_shadow
	t.visibility_range_begin = begin
	t.visibility_range_begin_margin = 0.0
	if end > 0.0:
		t.visibility_range_end = end
		t.visibility_range_end_margin = end * 0.1
	g.add_child(t)
