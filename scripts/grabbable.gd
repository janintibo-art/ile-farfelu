extends RigidBody3D
## Objet qu'on peut attraper avec la main (grip) et lancer.
## Flotte dans l'eau, et fait "BONK !" sur la tête des persos.
## v47 : bruit quand il cogne (bois, pierre, porcelaine...), coussins qui font POUF,
## cailloux qui font des ricochets sur la mer, boules de neige qui éclatent,
## clochettes qui sonnent quand on les secoue.

const Fx := preload("res://scripts/fx.gd")
const Save := preload("res://scripts/save.gd")
const Inv := preload("res://scripts/inventory_items.gd")
const Bells := preload("res://scripts/bells.gd")
const Island := preload("res://scripts/island.gd")

var kind := ""
var home := Vector3.ZERO
var radius := 0.12
var grab_text := ""          # onomatopée quand on l'attrape (le poulet fait COUIC)
var is_food := false
var story_id := ""           # objet de l'histoire : rangé dans le sac quand on le lâche
var no_reset := false
var impact := ""             # v47 : son quand il cogne ("wood", "stone", "tick"...)
var soft := false            # v47 : coussin (POUF, plumes)
var skips := false           # v47 : caillou plat (ricochets, puis coule)
var bursts := false          # v47 : boule de neige (éclate et se reforme sur son tas)
var rings := false           # v47 : clochette (sonne quand on la secoue)
var _reset := false
var _cooldown := 0.0
var _skip_n := 0
var _skip_v := Vector3.ZERO
var _do_skip := false
var _sunk := 0.0
var _last_pos := Vector3.ZERO
var _last_vel := Vector3.ZERO
var _ring_cd := 0.0
var _prev_speed := 0.0       # v47 : vitesse des deux dernières images (au moment du signal de choc,
var _prev_speed2 := 0.0      # la vitesse est déjà retombée : on garde celle d'avant)


func _ready() -> void:
	add_to_group("grab")
	collision_layer = 2
	collision_mask = 1 | 2 | 4
	contact_monitor = true
	max_contacts_reported = 2
	continuous_cd = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	body_entered.connect(_on_body_entered)


## Renvoie l'objet à sa place de départ (quand on le vend à Yuki).
func send_home() -> void:
	freeze = false
	_reset = true
	sleeping = false    # v47 : un objet endormi ne repassait jamais par _integrate_forces


## Appelé quand la main lâche l'objet.
func on_release() -> void:
	_skip_n = 0
	if story_id == "":
		return
	Save.add_item(story_id)
	Save.save_game()
	Fx.puff(get_parent(), global_position, Color(1.0, 0.95, 0.85))
	Fx.text(get_parent(), global_position + Vector3(0, 0.3, 0), "→ Sac : " + Inv.item_name(story_id), Color(1.0, 0.95, 0.7), 0.4, 1.0)
	queue_free()


func on_grab() -> void:
	if grab_text != "":
		Fx.text(get_parent(), global_position + Vector3(0, 0.35, 0), grab_text, Color(1.0, 0.95, 0.4), 0.6, 0.8)
	if rings:
		_ring(0.7)
	_last_pos = global_position
	_last_vel = Vector3.ZERO


func _on_body_entered(body: Node) -> void:
	if _cooldown > 0.0 or freeze:
		return
	var speed := maxf(linear_velocity.length(), maxf(_prev_speed, _prev_speed2))
	if bursts and speed > 1.6:
		_burst()
		if body.has_method("bonk"):
			body.bonk(global_position)
		return
	if speed > 2.2 and body.has_method("bonk"):
		_cooldown = 0.6
		body.bonk(global_position)
		if soft:
			Fx.text(get_parent(), global_position + Vector3(0, 0.4, 0), "POUF !", Color(1.0, 0.8, 0.9), 0.7, 0.7)
	elif kind == "ball" and speed > 3.5:
		_cooldown = 0.5
		Fx.text(get_parent(), global_position + Vector3(0, 0.5, 0), "BOING !", Color(1.0, 0.6, 0.9), 0.7, 0.7)
	elif soft and speed > 3.0:
		_cooldown = 0.5
		Fx.puff(get_parent(), global_position, Color(1.0, 0.92, 0.96))
		Fx.text(get_parent(), global_position + Vector3(0, 0.4, 0), "POUF !", Color(1.0, 0.8, 0.9), 0.6, 0.6)
	elif impact != "" and speed > 1.8:
		_cooldown = 0.25
		var p := Bells.play(get_parent(), impact, 0.0, global_position, clampf(-14.0 + speed * 1.5, -14.0, -3.0))
		p.pitch_scale = randf_range(0.9, 1.15)
	if rings and speed > 1.0:
		_ring(0.5)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_ring_cd = maxf(_ring_cd - delta, 0.0)
	_prev_speed2 = _prev_speed
	_prev_speed = 0.0 if freeze else linear_velocity.length()
	if freeze:
		# Tenue en main : une clochette sonne quand on la secoue
		if rings and delta > 0.0:
			var vel := (global_position - _last_pos) / delta
			if (vel - _last_vel).length() > 9.0 and vel.length() > 1.2:
				_ring(0.6)
			_last_vel = vel
		_last_pos = global_position
		return
	if skips:
		_skip_update(delta)
		if _reset or no_reset:
			return
	# Flotte dans la mer
	var depth := -global_position.y
	if depth > -radius and not skips:
		var k := clampf((depth + radius) / (radius * 2.0), 0.0, 1.0)
		apply_central_force(Vector3.UP * mass * 9.8 * 1.6 * k)
		linear_damp = 1.5
	elif depth > -radius:
		linear_damp = 2.5
	else:
		linear_damp = 0.05
	if no_reset:
		return
	if global_position.y < -8.0 or Vector2(global_position.x, global_position.z).length() > 110.0:
		_reset = true


## Ricochets : un caillou qui touche la mer vite et presque à plat rebondit.
## Après le dernier rebond, il coule... et revient sur la plage.
func _skip_update(delta: float) -> void:
	var y := global_position.y
	var v := linear_velocity
	var hv := Vector2(v.x, v.z)
	var over_sea := y < 0.08 and y > -0.35 and v.y < -0.2 and Island.height_fast(global_position.x, global_position.z) < -0.35
	if over_sea and _sunk == 0.0:
		if hv.length() > 3.0 and -v.y < hv.length() * 0.85 and _skip_n < 15:
			_skip_n += 1
			_skip_v = Vector3(hv.x * 0.8, absf(v.y) * 0.5 + 1.1, hv.y * 0.8)
			_do_skip = true
			var w := get_parent()
			Fx.text(w, global_position + Vector3(0, 0.35, 0), "%d !" % _skip_n, Color(0.75, 0.95, 1.0), 0.45 + 0.05 * _skip_n, 0.6)
			var pl := Bells.play(w, "drip", 0.0, global_position, -4.0)
			pl.pitch_scale = 0.9 + 0.08 * _skip_n
			_splash_ring()
		else:
			_sunk = 0.01
			Bells.play(get_parent(), "splash", 0.0, global_position, -6.0)
			if _skip_n > 0:
				_skip_result()
	if _sunk > 0.0:
		_sunk += delta
		if _sunk > 2.5:
			_sunk = 0.0
			_skip_n = 0
			_reset = true


func _splash_ring() -> void:
	var r := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.16
	tm.outer_radius = 0.2
	tm.rings = 16
	tm.ring_segments = 4
	r.mesh = tm
	r.material_override = preload("res://scripts/toon.gd").flat(Color(0.9, 0.97, 1.0))
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(r)
	r.global_position = Vector3(global_position.x, 0.02, global_position.z)
	r.scale = Vector3(0.5, 0.3, 0.5)
	var tw := r.create_tween()
	tw.tween_property(r, "scale", Vector3(3.0, 0.3, 3.0), 0.7)
	tw.tween_callback(r.queue_free)


func _skip_result() -> void:
	var n := _skip_n
	var best := int(Save.story.get("ricochet_best", 0))
	var w := get_parent()
	var txt := "%d ricochet%s !" % [n, "s" if n > 1 else ""]
	if n > best:
		Save.story["ricochet_best"] = n
		txt += "  RECORD !"
		var gain := 0
		for step in [[3, 3], [5, 5], [8, 10]]:
			if n >= step[0] and not Save.story.get("ricochet_%d" % step[0], false):
				Save.story["ricochet_%d" % step[0]] = true
				gain += int(step[1])
		if gain > 0:
			Save.shells += gain
			txt += "\n+%d coquillages" % gain
			Bells.play(w, "coin", 0.0, global_position, -4.0)
		Save.save_game()
	Fx.text(w, global_position + Vector3(0, 0.9, 0), txt, Color(0.7, 0.95, 1.0), 0.8, 2.0)


## Boule de neige : PLOF, et elle se reforme sur son tas.
func _burst() -> void:
	_cooldown = 0.5
	var w := get_parent()
	Fx.puff(w, global_position, Color(0.97, 0.98, 1.0))
	Fx.text(w, global_position + Vector3(0, 0.35, 0), "PLOF !", Color(0.85, 0.95, 1.0), 0.6, 0.6)
	send_home()


func _ring(vol: float) -> void:
	if _ring_cd > 0.0:
		return
	_ring_cd = 0.25
	var p := Bells.play(get_parent(), "ding", 0.0, global_position, -12.0 + vol * 8.0)
	p.pitch_scale = randf_range(0.85, 1.12)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _reset:
		_reset = false
		state.transform = Transform3D(Basis(), home)
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
	elif _do_skip:
		_do_skip = false
		state.linear_velocity = _skip_v
		state.angular_velocity = Vector3(0, 18.0, 0)
