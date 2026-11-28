extends Node3D
## Point d'entrée : démarre la VR (ou le mode PC si pas de casque),
## construit le ciel, l'île, la maison, le décor, les objets et les persos.

const Island := preload("res://scripts/island.gd")
const House := preload("res://scripts/house.gd")
const Decor := preload("res://scripts/decor.gd")
const Props := preload("res://scripts/props.gd")
const Player := preload("res://scripts/player.gd")
const Npc := preload("res://scripts/npc.gd")
const Fx := preload("res://scripts/fx.gd")
const Save := preload("res://scripts/save.gd")
const Shop := preload("res://scripts/shop.gd")
const Shells := preload("res://scripts/shells.gd")
const Gate := preload("res://scripts/gate.gd")
const Dungeon := preload("res://scripts/dungeon.gd")
const Shore := preload("res://scripts/shore.gd")
const Fishing := preload("res://scripts/fishing.gd")
const InventoryPanel := preload("res://scripts/inventory_panel.gd")
const Prologue := preload("res://scripts/prologue.gd")
const Pico := preload("res://scripts/pico.gd")
const Castle := preload("res://scripts/castle.gd")
const Grass := preload("res://scripts/grass.gd")
const Objets := preload("res://scripts/objets.gd")
const Ambience := preload("res://scripts/ambience.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Music := preload("res://scripts/music.gd")
const Visuals := preload("res://scripts/visuals.gd")
const Title := preload("res://scripts/title.gd")
const Village := preload("res://scripts/village.gd")
const Lod := preload("res://scripts/lod.gd")
const SKY_SHADER := preload("res://shaders/sky.gdshader")

var vr := false
var xr_interface: XRInterface
var player
var env: Environment
var sun: DirectionalLight3D


func _ready() -> void:
	randomize()
	vr = _start_xr()
	_environment()
	var title := Title.new()
	title.name = "Title"
	add_child(title)
	title.build(vr)
	Save.slot = await title.chosen
	title.queue_free()
	await get_tree().process_frame
	Save.load_game()
	get_tree().paused = true
	_load_screen()
	await _stage("Chargement : l'île…")

	var island := Island.new()
	island.name = "Island"
	add_child(island)
	island.build()

	await _stage("Chargement : la maison…")
	var house := House.new()
	house.name = "House"
	add_child(house)
	house.build()

	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = Island.ground(Island.SPAWN.x, Island.SPAWN.y) + Vector3(0, 0.1, 0)
	player.setup(self, vr)
	house.player = player
	_load_follow_player()
	await _stage("Chargement : le décor…")

	var palms: Array = Decor.build(self, player)
	Props.spawn_all(self, house, palms)

	await _stage("Chargement : les habitants…")
	var spots := [Vector2(-3.5, 6.0), Vector2(4.0, 4.0)]
	for i in 2:
		var npc := Npc.new()
		npc.name = "Npc%d" % (i + 1)
		add_child(npc)
		npc.global_position = Island.ground(spots[i].x, spots[i].y) + Vector3(0, 0.2, 0)
		npc.setup(player, i + 1)
		player.npcs.append(npc)

	var shop := Shop.new()
	shop.name = "Shop"
	add_child(shop)
	shop.build(self, player)
	player.shop = shop

	var shells := Shells.new()
	shells.name = "Shells"
	add_child(shells)
	shells.build(player)

	await _stage("Chargement : le donjon…")
	var gate := Gate.new()
	gate.name = "DungeonGate"
	add_child(gate)
	gate.build(self, player)
	var dungeon := Dungeon.new()
	dungeon.name = "Dungeon"
	add_child(dungeon)
	dungeon.build(self, player)
	dungeon.visible = false   # v46 : on ne dessine le donjon (et ses 23 torches) que quand on y est
	player.gate = gate
	player.dungeon = dungeon
	player.main = self

	var shore := Shore.new()
	shore.name = "Shore"
	add_child(shore)
	shore.build(self, player)
	player.shore = shore
	var fishing := Fishing.new()
	fishing.name = "Fishing"
	add_child(fishing)
	fishing.setup(player, shore)
	player.fishing = fishing
	var bag := InventoryPanel.new()
	bag.name = "Inventory"
	add_child(bag)
	bag.setup(player)
	player.inventory = bag

	# --- L'histoire : le Château au loin, Pico, la Plage des Bagages Perdus ---
	await _stage("Chargement : le château…")
	var castle := Castle.new()
	castle.name = "Castle"
	add_child(castle)
	castle.build()
	var pico := Pico.new()
	pico.name = "Pico"
	add_child(pico)
	pico.build(player)
	player.pico = pico
	var prologue := Prologue.new()
	prologue.name = "Prologue"
	add_child(prologue)
	prologue.build(self, player, pico)
	if not Save.story.get("bridge", false):
		player.global_position = Prologue.start_position()
		player._place_origin(true, 0.0)
	await _stage("Chargement : Port-Biscornu…")
	var village := Village.new()
	village.name = "Village"
	add_child(village)
	village.build(self, player)
	player.village = village
	await _stage("Chargement : l'herbe…")
	Grass.build(self, [
		[Island.HOUSE_POS, 8.0], [Island.SHOP_POS, 7.0], [Island.GATE_POS, 6.0],
		[Island.SPAWN, 3.5], [Island.pier_base(), 6.0],
		[Vector2(7.6, 15.5), 2.2], [Vector2(11.4, 15.5), 2.2],   # v47 : la piste de bowling
	])
	# v47 : les objets avec lesquels on joue (tiroirs, lampes, jarres, quilles, ricochets...)
	await _stage("Chargement : les objets…")
	var objets := Objets.new()
	objets.name = "Objets"
	add_child(objets)
	objets.setup(self, player, house, village)
	var sfx := Sfx.new()
	sfx.name = "Sfx"
	add_child(sfx)
	sfx.setup(player)
	var amb := Ambience.new()
	amb.name = "Ambience"
	add_child(amb)
	amb.setup(player)
	var mus := Music.new()
	mus.name = "Music"
	add_child(mus)
	mus.setup(player)
	var vis := Visuals.new()
	vis.name = "Visuals"
	add_child(vis)
	vis.setup(env, player)
	# v46 : niveaux de détail (persos, animaux, distances d'affichage)
	var lod := Lod.new()
	lod.name = "Lod"
	add_child(lod)
	lod.setup(player)
	player.refresh_sword()
	await _stage("C'est prêt !")
	_load_done()
	if not Save.story.get("woke", false):
		prologue.wake_up()
		return

	# Petit message de bienvenue devant soi
	await get_tree().create_timer(1.0).timeout
	Fx.text(self, player.global_position + Vector3(0, 1.8, -2.5), "Bienvenue sur l'Île Farfelue !", Color(1.0, 0.85, 0.25), 0.8, 4.0)


var _load_rig: Node3D
var _load_label: Label3D


## Écran de chargement visible dans le casque (sinon le Quest reste noir pendant la construction).
func _load_screen() -> void:
	if vr:
		_load_rig = XROrigin3D.new()
		var cam := XRCamera3D.new()
		_load_rig.add_child(cam)
		add_child(_load_rig)
		_load_label = Label3D.new()
		cam.add_child(_load_label)
	else:
		_load_label = Label3D.new()
		var cam3 := Camera3D.new()
		add_child(cam3)
		cam3.current = true
		_load_rig = cam3
		cam3.add_child(_load_label)
	_load_label.position = Vector3(0, 0, -1.5)
	_load_label.font_size = 64
	_load_label.pixel_size = 0.0015
	_load_label.shaded = false
	_load_label.no_depth_test = true
	_load_label.render_priority = 120
	_load_label.modulate = Color(1, 0.9, 0.5)
	_load_label.outline_size = 16
	_load_label.text = "Île Farfelue"


func _load_follow_player() -> void:
	if _load_label == null or player == null:
		return
	_load_label.get_parent().remove_child(_load_label)
	player.camera.add_child(_load_label)
	_load_label.position = Vector3(0, 0, -1.5)
	if _load_rig:
		_load_rig.queue_free()
		_load_rig = null


func _stage(txt: String) -> void:
	if _load_label:
		_load_label.text = txt
	await get_tree().process_frame
	await get_tree().process_frame


func _load_done() -> void:
	if _load_label:
		_load_label.queue_free()
		_load_label = null
	if _load_rig:
		_load_rig.queue_free()
		_load_rig = null
	get_tree().paused = false
	print("Île Farfelue : chargé")


func _start_xr() -> bool:
	xr_interface = XRServer.find_interface("OpenXR")
	if xr_interface and xr_interface.is_initialized():
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		if xr_interface.has_signal("session_begun"):
			xr_interface.connect("session_begun", _on_session_begun)
		print("Île Farfelue : casque VR détecté")
		return true
	print("Île Farfelue : pas de casque, mode PC")
	# v46 : hors casque (PC, téléphone), on cale l'image sur l'écran : pas de calcul inutile
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	return false


func _on_session_begun() -> void:
	# Quest 3 : on demande l'affichage en 90 Hz (plus fluide)
	if xr_interface.has_method("get_available_display_refresh_rates"):
		var rates: Array = xr_interface.call("get_available_display_refresh_rates")
		if 90.0 in rates:
			xr_interface.set("display_refresh_rate", 90.0)
	var rate := 0.0
	if xr_interface.has_method("get_display_refresh_rate"):
		rate = xr_interface.call("get_display_refresh_rate")
	if rate <= 0.0:
		rate = 72.0 if OS.has_feature("android") else 90.0
	Engine.physics_ticks_per_second = int(round(rate))


func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = SKY_SHADER
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.84, 1.0)
	env.ambient_light_energy = 0.7
	# v33 : exposition un peu plus basse (les verts ne « brûlent » plus) + réglages d'image
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 0.85
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.02
	env.adjustment_contrast = 1.06
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.88, 1.0)
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 0.55
	# Quest 3 : ombres temps réel, nettes et douces
	sun.shadow_enabled = not OS.has_feature("android")
	sun.shadow_opacity = 0.85
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.5
	add_child(sun)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Save.save_game()
		Save.flush()


## Ambiance sombre et violette dans le donjon, soleil éteint.
func set_dungeon_mood(on: bool) -> void:
	sun.visible = not on
	if on:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.08, 0.05, 0.12)
		env.ambient_light_color = Color(0.75, 0.68, 1.0)
		env.ambient_light_energy = 0.95
		env.fog_light_color = Color(0.16, 0.1, 0.24)
		env.fog_density = 0.018
	else:
		env.background_mode = Environment.BG_SKY
		env.ambient_light_color = Color(0.82, 0.84, 1.0)
		env.ambient_light_energy = 0.7
		env.fog_light_color = Color(0.75, 0.88, 1.0)
		env.fog_density = 0.0035
