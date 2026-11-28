extends StaticBody3D
## v47 : une jarre, un pot ou une caisse qu'on casse d'un coup d'épée ou en lui
## lançant quelque chose (ballon, noix de coco, poulet en caoutchouc...).
## La première fois, il y a des coquillages dedans ; ensuite, parfois un seul.
## Elle se reforme toute seule un peu plus tard, quand on ne la regarde pas.
## (Elle fait partie du groupe « monster » : c'est ce que l'épée sait frapper.)

const Fx := preload("res://scripts/fx.gd")
const Save := preload("res://scripts/save.gd")
const Bells := preload("res://scripts/bells.gd")
const Toon := preload("res://scripts/toon.gd")

const RESPAWN := 75.0

var kind := "jarre"            # « jarre » (terre cuite) ou « caisse » (bois)
var radius := 0.28
var dead := false
var uid := ""                  # identifiant unique : la première casse rapporte plus
var color := Color(0.85, 0.5, 0.32)
var mesh: Node3D
var on_break: Callable         # optionnel : une surprise en plus
var _wait := 0.0


func _ready() -> void:
	add_to_group("monster")
	collision_layer = 1
	collision_mask = 0
	set_process(false)


func center() -> Vector3:
	return global_position + Vector3(0, radius, 0)


## Coup d'épée.
func hit(_dmg: int, _from: Vector3) -> void:
	smash()


## Objet lancé dessus (voir grabbable.gd).
func bonk(_from: Vector3) -> void:
	smash()


func smash() -> void:
	if dead:
		return
	dead = true
	if mesh:
		mesh.visible = false
	collision_layer = 0
	var w := get_parent()
	var p := center()
	Bells.play(w, "wood" if kind == "caisse" else "stone", 0.0, p, -1.0)
	Fx.puff(w, p, color.lightened(0.35))
	_shards(w, p)
	var gain := 0
	var key := "casse_" + uid
	if uid != "" and not Save.story.get(key, false):
		Save.story[key] = true
		gain = 2 + absi(uid.hash()) % 3
	elif randf() < 0.3:
		gain = 1
	if gain > 0:
		Save.shells += gain
		Save.save_game()
		Bells.play(w, "coin", 0.0, p, -6.0)
		Fx.text(w, p + Vector3(0, 0.55, 0), "+%d coquillage%s" % [gain, "s" if gain > 1 else ""], Color(1.0, 0.75, 0.85), 0.6, 1.1)
	else:
		Fx.text(w, p + Vector3(0, 0.45, 0), ["CRAC !", "BADABOUM !", "KRRSH !", "Oups."][randi() % 4], Color(1.0, 0.9, 0.5), 0.65, 0.8)
	if on_break.is_valid():
		on_break.call(self)
	_wait = RESPAWN
	set_process(true)


func _shards(w: Node, p: Vector3) -> void:
	var cp := CPUParticles3D.new()
	cp.one_shot = true
	cp.amount = 10
	cp.lifetime = 0.8
	cp.explosiveness = 1.0
	var m := BoxMesh.new()
	m.size = Vector3(0.08, 0.035, 0.06) if kind != "caisse" else Vector3(0.22, 0.03, 0.06)
	cp.mesh = m
	cp.material_override = Toon.flat(color)
	cp.direction = Vector3.UP
	cp.spread = 75.0
	cp.initial_velocity_min = 1.4
	cp.initial_velocity_max = 3.0
	cp.gravity = Vector3(0, -9.0, 0)
	cp.scale_amount_min = 0.6
	cp.scale_amount_max = 1.3
	w.add_child(cp)
	cp.global_position = p
	cp.emitting = true
	var tw := cp.create_tween()
	tw.tween_interval(1.4)
	tw.tween_callback(cp.queue_free)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	# on ne la refait apparaître que si personne ne regarde de près
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(global_position) < 12.0:
		_wait = 3.0
		return
	dead = false
	if mesh:
		mesh.visible = true
	collision_layer = 1
	set_process(false)
