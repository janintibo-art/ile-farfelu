extends StaticBody3D
## v47 : un objet qu'on utilise en le visant (rayon de la main + gâchette, ou clic au
## PC) : tiroir, lampe, livre, cloche, horloge à coucou, heurtoir de porte...
## Il n'est « visable » que de près (voir update_near, appelé par objets.gd), pour
## ne pas allumer le rayon de visée à travers les murs ni à l'autre bout du village.

const Sfx := preload("res://scripts/sfx.gd")

static var all: Array = []

var hint := ""
var action: Callable         # appelée avec l'objet lui-même : action.call(self)
var visual: Node3D           # ce qui fait « boing » quand on appuie (optionnel)
var reach := 3.0
var cond: Callable           # optionnel : visable seulement si cond.call() est vrai
var uses := 0
var state := false           # pour les objets à deux états (lampe allumée, tiroir ouvert...)
var _label: Label3D
var _hover := false
var _last := -10000
var _vscale := Vector3.ZERO


func setup(size: Vector3, p_hint: String, cb: Callable, hint_y := 0.25) -> void:
	hint = p_hint
	action = cb
	collision_layer = 0
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	add_child(cs)
	_label = Label3D.new()
	_label.text = hint
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 6
	_label.outline_render_priority = 5
	_label.font_size = 48
	_label.outline_size = 14
	_label.pixel_size = 0.0026
	_label.modulate = Color(1.0, 0.95, 0.7)
	_label.outline_modulate = Color(0.13, 0.08, 0.17)
	_label.position = Vector3(0, size.y * 0.5 + hint_y, 0)
	_label.visible = false
	add_child(_label)
	all.append(self)


func set_hint(t: String) -> void:
	hint = t
	if _label:
		_label.text = t


func set_hover(on: bool) -> void:
	if on == _hover:
		return
	_hover = on
	if _label:
		_label.visible = on
	if on:
		Sfx.ui("hover")


func press() -> void:
	var now := Time.get_ticks_msec()
	if now - _last < 350:
		return
	_last = now
	uses += 1
	_bump()
	if action.is_valid():
		action.call(self)


func _bump() -> void:
	if visual == null or not is_instance_valid(visual):
		return
	if _vscale == Vector3.ZERO:
		_vscale = visual.scale
	var tw := visual.create_tween()
	tw.tween_property(visual, "scale", _vscale * Vector3(1.08, 0.9, 1.08), 0.07)
	tw.tween_property(visual, "scale", _vscale, 0.14)


## Allume (couche 16) les objets proches et visibles, éteint les autres.
static func update_near(cam: Vector3) -> void:
	var i := all.size() - 1
	while i >= 0:
		var it = all[i]
		if not is_instance_valid(it):
			all.remove_at(i)
			i -= 1
			continue
		i -= 1
		var on: bool = it.is_inside_tree() and it.is_visible_in_tree() and it.global_position.distance_squared_to(cam) < it.reach * it.reach
		if on and it.cond.is_valid():
			on = it.cond.call()
		var layer := 16 if on else 0
		if it.collision_layer != layer:
			it.collision_layer = layer
			if not on and it._hover:
				it.set_hover(false)
