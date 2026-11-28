extends RefCounted
## Herbe : des milliers de petites touffes dessinées en une seule fois
## (MultiMesh), qui ondulent dans le vent. Réservé au Quest 3.

const Island := preload("res://scripts/island.gd")
const GRASS_SHADER := preload("res://shaders/grass.gdshader")

const COUNT := 12000


static func _tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var a := k * TAU / 5.0 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * 0.035
		var lean := d * (0.08 + 0.04 * (k % 2))
		var h := 0.3 + 0.1 * float(k % 3)
		st.add_vertex(-side)
		st.add_vertex(side)
		st.add_vertex(lean + Vector3(0, h, 0))
	st.generate_normals()
	return st.commit()


## v46 : l'herbe est découpée en carrés de 16 m, chacun dessiné seulement s'il est
## dans le champ de vision et à moins de ~45 m (avant : 11 000 touffes à chaque image).
const CHUNK := 16.0
const RANGE := 45.0


static func build(world: Node3D, avoid: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var cells := {}
	var count := 0
	var tries := 0
	while count < COUNT and tries < COUNT * 6:
		tries += 1
		var x := rng.randf_range(-55.0, 55.0)
		var z := rng.randf_range(-78.0, 55.0)
		var h := Island.height_fast(x, z)
		if h < 1.25 or h > 10.5 or Island.rockiness(x, z, h) > 0.3:
			continue
		var p := Vector2(x, z)
		var skip := false
		for a in avoid:
			if p.distance_to(a[0]) < a[1]:
				skip = true
				break
		if skip or Island.is_path(x, z) or Island.in_village(x, z, 4.0):
			continue
		var s := rng.randf_range(0.7, 1.4)
		var key := Vector2i(int(floor(x / CHUNK)), int(floor(z / CHUNK)))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s)), Vector3(x, h - 0.03, z)))
		count += 1
	var tuft := _tuft()
	var mat := ShaderMaterial.new()
	mat.shader = GRASS_SHADER
	var root := Node3D.new()
	root.name = "Grass"
	world.add_child(root)
	for key in cells:
		var xforms: Array = cells[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tuft
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Touffes"
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = RANGE
		mmi.visibility_range_end_margin = 5.0
		root.add_child(mmi)
