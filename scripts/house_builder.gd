class_name HouseBuilder
extends Node3D

## Builds the entire sunlit 2-story cozy Indian home, courtyard, party street, furniture, drawers, doors, and props.

var ceiling_fan_blades: Node3D = null
var bathroom_door: Interactable = null
var main_door: Interactable = null
var back_door: Interactable = null
var front_gate: Interactable = null
var escape_window: Interactable = null
var shower_water: Node3D = null
var tv_unit: Interactable = null
var study_desk_node: Interactable = null
var dynamic_items_root: Node3D = null
var party_balloons: Array[Node3D] = []

var mom_ref: Node = null
var sheru_ref: Node = null

var _mats: Dictionary = {}
var _containers: Array[Interactable] = []
var _loot_spots: Array[Dictionary] = []


func _ready() -> void:
	_init_materials()
	dynamic_items_root = Node3D.new()
	dynamic_items_root.name = "DynamicItems"
	add_child(dynamic_items_root)

	_build_environment()
	_build_ground_and_yard()
	_build_ground_floor()
	_build_staircase()
	_build_upper_floor()
	_build_roof_and_balcony()
	_build_living_room_furniture()
	_build_kitchen_furniture()
	_build_bathroom_furniture()
	_build_rohan_bedroom()
	_build_parents_bedroom()
	_build_yard_props_and_party_street()
	populate_randomized_loot(GameState.run_seed)


func _process(delta: float) -> void:
	if ceiling_fan_blades != null:
		ceiling_fan_blades.rotate_y(delta * 4.2)
	var t := Time.get_ticks_msec() * 0.002
	for i in range(party_balloons.size()):
		var b := party_balloons[i]
		b.position.y += sin(t + i * 1.1) * 0.0022


const PBR_PAIRS := {
	"res://assets/textures/wall_cream.png": ["res://assets/textures/plaster_normal.png", "res://assets/textures/plaster_rough.png", 0.55, 0.0],
	"res://assets/textures/wall_mint.png": ["res://assets/textures/plaster_normal.png", "res://assets/textures/plaster_rough.png", 0.55, 0.0],
	"res://assets/textures/wall_peach.png": ["res://assets/textures/plaster_normal.png", "res://assets/textures/plaster_rough.png", 0.55, 0.0],
	"res://assets/textures/compound_wall.png": ["res://assets/textures/plaster_normal.png", "res://assets/textures/plaster_rough.png", 0.72, 0.0],
	"res://assets/textures/wood_teak.png": ["res://assets/textures/wood_normal.png", "res://assets/textures/wood_rough.png", 0.85, 0.25],
	"res://assets/textures/floor_living.png": ["res://assets/textures/terrazzo_normal.png", "res://assets/textures/terrazzo_rough.png", 0.65, 0.58],
	"res://assets/textures/tile_kitchen.png": ["res://assets/textures/tile_kitchen_normal.png", "res://assets/textures/tile_kitchen_rough.png", 0.85, 0.52],
	"res://assets/textures/tile_bath.png": ["res://assets/textures/tile_bath_normal.png", "res://assets/textures/tile_bath_rough.png", 1.0, 0.68],
	"res://assets/textures/roof_terracotta.png": ["res://assets/textures/roof_normal.png", "res://assets/textures/roof_rough.png", 1.15, 0.0],
	"res://assets/textures/rug_mandala.png": ["res://assets/textures/rug_normal.png", "res://assets/textures/rug_rough.png", 0.9, 0.0],
	"res://assets/textures/grass_sunny.png": ["res://assets/textures/grass_normal.png", "res://assets/textures/grass_rough.png", 1.05, 0.0],
	"res://assets/textures/pavers_yard.png": ["res://assets/textures/pavers_normal.png", "res://assets/textures/pavers_rough.png", 0.95, 0.0],
}

func _mat_tex(tex_path: String, uv_scale: Vector3 = Vector3(1, 1, 1), rough: float = 0.78, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [tex_path, str(uv_scale), str(rough)]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(tex_path)
	m.uv1_scale = uv_scale
	m.roughness = rough
	m.metallic = metallic
	if PBR_PAIRS.has(tex_path):
		var cfg: Array = PBR_PAIRS[tex_path]
		m.normal_enabled = true
		m.normal_texture = load(cfg[0])
		m.normal_scale = float(cfg[2])
		m.roughness_texture = load(cfg[1])
		m.roughness = 1.0
		var cc := float(cfg[3])
		if cc > 0.0:
			m.clearcoat_enabled = true
			m.clearcoat = cc
			m.clearcoat_roughness = 0.22
	_mats[key] = m
	return m


func _mat_fabric(col: Color) -> StandardMaterial3D:
	var key := "fab_%s" % col.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/fabric_normal.png")
	m.normal_scale = 0.75
	m.roughness_texture = load("res://assets/textures/fabric_rough.png")
	m.roughness = 1.0
	m.uv1_scale = Vector3(4, 4, 4)
	_mats[key] = m
	return m


func _mat_foliage(col: Color) -> StandardMaterial3D:
	var key := "fol_%s" % col.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/foliage_albedo.png")
	m.albedo_color = col
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/foliage_normal.png")
	m.normal_scale = 0.95
	m.roughness = 0.88
	m.uv1_scale = Vector3(2.5, 2.5, 2.5)
	_mats[key] = m
	return m


func _mat_col(col: Color, rough: float = 0.65, metallic: float = 0.0, emission_strength: float = 0.0, clearcoat: float = 0.0) -> StandardMaterial3D:
	var key := "col_%s_%s_%s_%s_%s" % [col.to_html(), str(rough), str(metallic), str(emission_strength), str(clearcoat)]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	if clearcoat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = clearcoat
		m.clearcoat_roughness = 0.16
	if emission_strength > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emission_strength
	_mats[key] = m
	return m


func _add_ao_blob(pos: Vector3, sx: float, sz: float, alpha: float = 0.55) -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(sx, sz)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/ao_blob.png")
	m.albedo_color = Color(1, 1, 1, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material_override = m
	q.position = Vector3(pos.x, pos.y + 0.018, pos.z)
	q.rotation_degrees = Vector3(-90, 0, 0)
	add_child(q)


func _init_materials() -> void:
	pass


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, with_collision: bool = true, node_name: String = "Box") -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.name = node_name
	if with_collision:
		var sb := StaticBody3D.new()
		sb.position = pos
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		sb.add_child(mi)
		parent.add_child(sb)
		return sb
	else:
		mi.position = pos
		parent.add_child(mi)
		return mi


func _cyl(parent: Node3D, radius_top: float, radius_bot: float, height: float, pos: Vector3, mat: Material, with_collision: bool = false) -> Node3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius_top
	cm.bottom_radius = radius_bot
	cm.height = height
	mi.mesh = cm
	mi.material_override = mat
	if with_collision:
		var sb := StaticBody3D.new()
		sb.position = pos
		var cs := CollisionShape3D.new()
		var cs_shape := CylinderShape3D.new()
		cs_shape.radius = max(radius_top, radius_bot)
		cs_shape.height = height
		cs.shape = cs_shape
		sb.add_child(cs)
		sb.add_child(mi)
		parent.add_child(sb)
		return sb
	mi.position = pos
	parent.add_child(mi)
	return mi


func _wall_seg_x(parent: Node3D, x0: float, x1: float, z: float, y0: float, y1: float, thick: float, mat: Material) -> void:
	var sx := absf(x1 - x0)
	var sy := absf(y1 - y0)
	if sx < 0.05 or sy < 0.05:
		return
	_box(parent, Vector3(sx, sy, thick), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z), mat, true, "WallX")


func _wall_seg_z(parent: Node3D, x: float, z0: float, z1: float, y0: float, y1: float, thick: float, mat: Material) -> void:
	var sz := absf(z1 - z0)
	var sy := absf(y1 - y0)
	if sz < 0.05 or sy < 0.05:
		return
	_box(parent, Vector3(thick, sy, sz), Vector3(x, (y0 + y1) * 0.5, (z0 + z1) * 0.5), mat, true, "WallZ")


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var smat := PanoramaSkyMaterial.new()
	smat.panorama = load("res://assets/textures/sky_golden_hdri.png")
	smat.energy_multiplier = 0.72
	sky.sky_material = smat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.34
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.68
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.10
	env.adjustment_brightness = 0.96
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.32
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = Color("#E8D6BE")
	env.fog_density = 0.0009
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Warm golden afternoon Indian sunlight with soft blurred shadows!
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#FFDCA8")
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	sun.shadow_blur = 2.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 55.0
	sun.rotation_degrees = Vector3(-36, -38, 0)
	add_child(sun)

	# Soft warm cozy indoor bounce lights
	var room_lights := [
		Vector3(-3.4, 2.75, 2.5), # Living Room
		Vector3(4.0, 2.75, 2.4),  # Kitchen
		Vector3(4.0, 2.65, -3.0), # Bathroom
		Vector3(-3.4, 2.75, -3.0),# Stair Hall
		Vector3(-3.6, 5.9, 2.4),  # Rohan Bedroom
		Vector3(4.0, 5.9, 2.4),   # Parents Bedroom
	]
	for pos in room_lights:
		var ol := OmniLight3D.new()
		ol.position = pos
		ol.light_color = Color("#FFE2B8")
		ol.light_energy = 0.36
		ol.omni_range = 8.6
		ol.omni_attenuation = 1.35
		ol.shadow_enabled = false
		add_child(ol)

	_spawn_atmospheric_particles()
	_spawn_sunbeams()


func _spawn_atmospheric_particles() -> void:
	# 1. Golden indoor sunlit dust motes (Living Room + Rohan's Bedroom)
	for center in [Vector3(-3.8, 1.8, 2.4), Vector3(-3.5, 4.9, 2.4)]:
		var motes := CPUParticles3D.new()
		motes.position = center
		motes.amount = 26
		motes.lifetime = 6.0
		motes.preprocess = 3.0
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		motes.emission_box_extents = Vector3(2.8, 1.1, 2.4)
		motes.gravity = Vector3(0.02, 0.015, 0.0)
		motes.initial_velocity_min = 0.04
		motes.initial_velocity_max = 0.12
		var qm := SphereMesh.new()
		qm.radius = 0.028
		qm.height = 0.056
		motes.mesh = qm
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(1.0, 0.94, 0.72, 0.72)
		mm.emission_enabled = true
		mm.emission = Color("#FFE599")
		mm.emission_energy_multiplier = 1.4
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		motes.material_override = mm
		add_child(motes)

	# 2. Gentle floating golden/green petals & festive sparkles in front courtyard
	var petals := CPUParticles3D.new()
	petals.position = Vector3(0.0, 5.2, 10.5)
	petals.amount = 34
	petals.lifetime = 7.0
	petals.preprocess = 3.0
	petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	petals.emission_box_extents = Vector3(11.0, 1.2, 5.5)
	petals.gravity = Vector3(0.28, -0.35, 0.08)
	petals.initial_velocity_min = 0.1
	petals.initial_velocity_max = 0.35
	var pm := BoxMesh.new()
	pm.size = Vector3(0.09, 0.02, 0.09)
	petals.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(1.0, 0.88, 0.56, 0.88)
	pmat.roughness = 0.5
	petals.material_override = pmat
	add_child(petals)


func _spawn_sunbeams() -> void:
	var sh := load("res://scripts/shaders/sunbeam.gdshader") as Shader
	var bmat := ShaderMaterial.new()
	bmat.shader = sh
	# Volumetric-style golden shafts slanting through Living Room window & Rohan's window
	for spec in [
		[Vector3(-4.5, 1.5, 4.1), Vector3(-52, 24, 0), Vector2(2.0, 3.6)],
		[Vector3(-3.3, 4.6, 3.9), Vector3(-52, 24, 0), Vector2(1.7, 3.2)],
	]:
		var beam := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = spec[2]
		beam.mesh = qm
		beam.material_override = bmat
		beam.position = spec[0]
		beam.rotation_degrees = spec[1]
		add_child(beam)


func _build_ground_and_yard() -> void:
	# Big grassy base extending to horizon
	_box(self, Vector3(90, 0.4, 90), Vector3(0, -0.22, 0), _mat_tex("res://assets/textures/grass_sunny.png", Vector3(24, 24, 1), 0.9), true, "GrassLawn")

	# Sandstone paved courtyard paths
	_box(self, Vector3(3.0, 0.06, 7.2), Vector3(-2.2, 0.01, 9.1), _mat_tex("res://assets/textures/pavers_yard.png", Vector3(2, 4, 1)), false, "FrontPath")
	_box(self, Vector3(9.4, 0.06, 2.2), Vector3(2.8, 0.01, 10.6), _mat_tex("res://assets/textures/pavers_yard.png", Vector3(5, 1, 1)), false, "FrontCrossPath")
	_box(self, Vector3(2.4, 0.06, 8.6), Vector3(8.8, 0.01, 6.4), _mat_tex("res://assets/textures/pavers_yard.png", Vector3(1.5, 4, 1)), false, "SidePath")
	# Street asphalt in front of compound gate
	_box(self, Vector3(44, 0.08, 4.6), Vector3(0, -0.02, 15.6), _mat_col(Color("#5C636A"), 0.85), false, "PartyStreet")
	# Cute yellow road dashes
	for i in range(-4, 5):
		_box(self, Vector3(1.8, 0.09, 0.22), Vector3(i * 4.2, -0.01, 15.6), _mat_col(Color("#FFD166"), 0.7), false, "Dash")

	# Compound walls + terracotta cap
	var cmat := _mat_tex("res://assets/textures/compound_wall.png", Vector3(6, 1, 1))
	var cap_mat := _mat_col(Color("#D96B43"), 0.72)
	# South compound wall with Gate gap (-1.6 to +1.6 at Z=12.6)
	_wall_seg_x(self, -12.6, -1.7, 12.6, 0.0, 2.1, 0.35, cmat)
	_wall_seg_x(self, 1.7, 12.6, 12.6, 0.0, 2.1, 0.35, cmat)
	_wall_seg_x(self, -12.7, -1.6, 12.6, 2.1, 2.3, 0.5, cap_mat)
	_wall_seg_x(self, 1.6, 12.7, 12.6, 2.1, 2.3, 0.5, cap_mat)
	# Pillars flanking gate
	_box(self, Vector3(0.65, 2.75, 0.65), Vector3(-1.7, 1.375, 12.6), cmat, true)
	_box(self, Vector3(0.65, 2.75, 0.65), Vector3(1.7, 1.375, 12.6), cmat, true)
	_box(self, Vector3(0.8, 0.22, 0.8), Vector3(-1.7, 2.85, 12.6), cap_mat, false)
	_box(self, Vector3(0.8, 0.22, 0.8), Vector3(1.7, 2.85, 12.6), cap_mat, false)
	# Glowing warm gate globes (catch soft bloom!)
	_cyl(self, 0.22, 0.22, 0.34, Vector3(-1.7, 3.12, 12.6), _mat_col(Color("#FFE89E"), 0.15, 0.0, 2.2), false)
	_cyl(self, 0.22, 0.22, 0.34, Vector3(1.7, 3.12, 12.6), _mat_col(Color("#FFE89E"), 0.15, 0.0, 2.2), false)
	# Festive fairy-light bulbs draped across the front yard & gate!
	var bulb_cols := [Color("#FFD166"), Color("#FF6B9D"), Color("#4ECDC4"), Color("#FFA94D")]
	for i in range(9):
		var t := float(i) / 8.0
		var bx := lerpf(-4.2, 4.2, t)
		var by := 3.6 - sin(t * PI) * 0.45
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09
		sm.height = 0.18
		sp.mesh = sm
		sp.material_override = _mat_col(bulb_cols[i % bulb_cols.size()], 0.2, 0.0, 2.6)
		sp.position = Vector3(bx, by, 12.65)
		add_child(sp)

	# North, West, East compound walls
	_wall_seg_x(self, -12.6, 12.6, -10.5, 0.0, 2.2, 0.35, cmat)
	_wall_seg_x(self, -12.6, 12.6, -10.5, 2.2, 2.4, 0.5, cap_mat)
	_wall_seg_z(self, -12.6, -10.5, 12.6, 0.0, 2.2, 0.35, cmat)
	_wall_seg_z(self, 12.6, -10.5, 12.6, 0.0, 2.2, 0.35, cmat)

	# Locked Front Gate (double teal-iron gate hinge at X=-1.45, Z=12.6)
	front_gate = _make_door(
		"Front Gate", Vector3(-1.38, 0.0, 12.6), 2.75, 2.05,
		_mat_col(Color("#2D9C95"), 0.35, 0.45, 0.0, 0.45), "key_gate", true, "gate",
		Interactable.Kind.GATE, -96.0
	)


func _build_ground_floor() -> void:
	# Floor slabs per room for rich distinct colors!
	_box(self, Vector3(8.0, 0.2, 11.0), Vector3(-3.5, -0.1, 0.0), _mat_tex("res://assets/textures/floor_living.png", Vector3(4, 5, 1), 0.55), true, "FloorLiving")
	_box(self, Vector3(7.0, 0.2, 6.0), Vector3(4.0, -0.1, 2.5), _mat_tex("res://assets/textures/tile_kitchen.png", Vector3(4, 3.5, 1), 0.45), true, "FloorKitchen")
	_box(self, Vector3(7.0, 0.2, 5.0), Vector3(4.0, -0.1, -3.0), _mat_tex("res://assets/textures/tile_bath.png", Vector3(4, 3, 1), 0.35), true, "FloorBath")

	var w_cream := _mat_tex("res://assets/textures/wall_cream.png", Vector3(3, 1.5, 1))
	var w_bath := _mat_tex("res://assets/textures/tile_bath.png", Vector3(3, 1.8, 1), 0.4)
	var trim_m := _mat_col(Color("#6E4427"), 0.55, 0.0, 0.0, 0.25)
	var glass_m := ShaderMaterial.new()
	glass_m.shader = load("res://scripts/shaders/glass_window.gdshader")
	# Grounded warm wood baseboards along living room seam walls (instant AO depth!)
	_box(self, Vector3(7.8, 0.16, 0.08), Vector3(-3.5, 0.08, -0.66), trim_m, false)
	_box(self, Vector3(0.08, 0.16, 6.2), Vector3(-7.35, 0.08, 2.3), trim_m, false)
	_box(self, Vector3(7.8, 0.16, 0.08), Vector3(4.0, 0.08, 5.35), trim_m, false)

	# Exterior South Wall (Z=5.5): Living Window (-6.2..-4.0), Main Door (-3.0..-1.4)
	_wall_seg_x(self, -7.5, -6.2, 5.5, 0.0, 3.2, 0.24, w_cream)
	_wall_seg_x(self, -6.2, -4.0, 5.5, 0.0, 1.0, 0.24, w_cream)
	_wall_seg_x(self, -6.2, -4.0, 5.5, 2.5, 3.2, 0.24, w_cream)
	_box(self, Vector3(2.2, 1.5, 0.06), Vector3(-5.1, 1.75, 5.5), glass_m, false)
	_box(self, Vector3(0.08, 1.5, 0.14), Vector3(-5.1, 1.75, 5.5), trim_m, false)
	_box(self, Vector3(2.2, 0.08, 0.14), Vector3(-5.1, 1.75, 5.5), trim_m, false)

	_wall_seg_x(self, -4.0, -3.0, 5.5, 0.0, 3.2, 0.24, w_cream)
	_wall_seg_x(self, -3.0, -1.4, 5.5, 2.35, 3.2, 0.24, w_cream)
	_wall_seg_x(self, -1.4, 7.5, 5.5, 0.0, 3.2, 0.24, w_cream)

	# Exterior North Wall (Z=-5.5)
	_wall_seg_x(self, -7.5, 7.5, -5.5, 0.0, 3.2, 0.24, w_cream)
	# Exterior West Wall (X=-7.5)
	_wall_seg_z(self, -7.5, -5.5, 5.5, 0.0, 3.2, 0.24, w_cream)
	# Exterior East Wall (X=7.5): Kitchen Back Door opening (Z=1.7..3.3, Y=0..2.35)
	_wall_seg_z(self, 7.5, -5.5, 1.7, 0.0, 3.2, 0.24, w_cream)
	_wall_seg_z(self, 7.5, 1.7, 3.3, 2.35, 3.2, 0.24, w_cream)
	_wall_seg_z(self, 7.5, 3.3, 5.5, 0.0, 3.2, 0.24, w_cream)

	# Interior Partition X=0.5 (Living/Kitchen doorway Z=1.8..3.6)
	_wall_seg_z(self, 0.5, -5.5, 1.8, 0.0, 3.2, 0.22, w_cream)
	_wall_seg_z(self, 0.5, 1.8, 3.6, 2.4, 3.2, 0.22, w_cream)
	_wall_seg_z(self, 0.5, 3.6, 5.5, 0.0, 3.2, 0.22, w_cream)

	# Interior Living <-> Stair Hall wall Z=-0.8 (wide open arch X=-3.2..-0.4)
	_wall_seg_x(self, -7.5, -3.2, -0.8, 0.0, 3.2, 0.22, w_cream)
	_wall_seg_x(self, -3.2, -0.4, -0.8, 2.45, 3.2, 0.22, w_cream)
	_wall_seg_x(self, -0.4, 0.5, -0.8, 0.0, 3.2, 0.22, w_cream)

	# Interior Kitchen <-> Bathroom wall Z=-0.5 (Bath Door X=2.4..3.8)
	_wall_seg_x(self, 0.5, 2.4, -0.5, 0.0, 3.2, 0.22, w_cream)
	_wall_seg_x(self, 2.4, 3.8, -0.5, 2.35, 3.2, 0.22, w_cream)
	_wall_seg_x(self, 3.8, 7.5, -0.5, 0.0, 3.2, 0.22, w_cream)
	# Inner bathroom tile facade liner
	_box(self, Vector3(6.8, 2.8, 0.06), Vector3(4.0, 1.4, -5.34), w_bath, false)
	_box(self, Vector3(0.06, 2.8, 4.7), Vector3(7.34, 1.4, -3.0), w_bath, false)
	_box(self, Vector3(0.06, 2.8, 4.7), Vector3(0.64, 1.4, -3.0), w_bath, false)

	# Ground Floor Doors
	main_door = _make_door(
		"Main Door", Vector3(-3.0, 0.0, 5.5), 1.58, 2.32,
		_mat_tex("res://assets/textures/wood_teak.png", Vector3(1, 2, 1)),
		"key_main", true, "main", Interactable.Kind.DOOR, -92.0
	)
	back_door = _make_door(
		"Kitchen Back Door", Vector3(7.5, 0.0, 1.72), 1.56, 2.32,
		_mat_tex("res://assets/textures/wood_teak.png", Vector3(1, 2, 1)),
		"key_back", true, "back", Interactable.Kind.DOOR, 92.0, true
	)
	bathroom_door = _make_door(
		"Bathroom Door", Vector3(2.42, 0.0, -0.5), 1.36, 2.30,
		_mat_col(Color("#5FA8D3"), 0.45),
		"", false, "bathroom", Interactable.Kind.DOOR, -92.0
	)

	# Outer Bolt Latch on Kitchen side of Bathroom Door!
	var latch := Interactable.new()
	latch.kind = Interactable.Kind.BATH_LATCH
	latch.display_name = "Bathroom Latch"
	latch.position = Vector3(2.25, 1.25, -0.32)
	latch._house_ref = self
	add_child(latch)
	_box(latch, Vector3(0.55, 0.14, 0.06), Vector3(0, 0, 0), _mat_col(Color("#636E72"), 0.35, 0.8), false)
	var bolt_bar := _box(latch, Vector3(0.32, 0.08, 0.08), Vector3(0, 0, 0.05), _mat_col(Color("#FF6B6B"), 0.35, 0.5), false)
	latch.visual_extra = bolt_bar
	_add_interact_hitbox(latch, Vector3(0.75, 0.75, 0.45), Vector3(0, 0, 0))


func _make_door(label: String, hinge_pos: Vector3, width: float, height: float, mat: Material, key_req: String, locked: bool, d_id: String, kind: Interactable.Kind, open_angle: float, along_z: bool = false) -> Interactable:
	var door := Interactable.new()
	door.kind = kind
	door.display_name = label
	door.required_key = key_req
	door.is_locked = locked
	door.door_id = d_id
	door.hinge_angle_deg = open_angle
	door.position = hinge_pos
	add_child(door)

	var pivot := Node3D.new()
	door.add_child(pivot)
	door.moving_part = pivot

	var size := Vector3(0.11, height, width) if along_z else Vector3(width, height, 0.11)
	var offset := Vector3(0, height * 0.5, width * 0.5) if along_z else Vector3(width * 0.5, height * 0.5, 0)
	_box(pivot, size, offset, mat, true, label)

	# Cute brass/gold doorknob + lock plate
	var knob_pos := Vector3(0.0, 1.05, width - 0.22) if along_z else Vector3(width - 0.22, 1.05, 0.0)
	_cyl(pivot, 0.06, 0.06, 0.22, knob_pos, _mat_col(Color("#FFD166"), 0.25, 0.85), false).rotation_degrees = Vector3(0, 0, 90) if along_z else Vector3(90, 0, 0)
	if locked:
		var lock_box := Vector3(0.15, 0.22, 0.14) if along_z else Vector3(0.14, 0.22, 0.15)
		_box(pivot, lock_box, knob_pos + Vector3(0, -0.22, 0), _mat_col(Color("#FF6B6B"), 0.4), false)

	door.setup_base_transform()
	return door


func _build_staircase() -> void:
	# Staircase runs from X=-0.4, Y=0.0 -> X=-5.2, Y=3.4 inside Z=-4.6..-2.4
	var wood_m := _mat_tex("res://assets/textures/wood_teak.png", Vector3(2, 1, 1))
	var steps := 14
	var x_start := -0.4
	var x_end := -5.2
	var dx := (x_end - x_start) / float(steps)
	var dy := 3.4 / float(steps)
	for i in range(steps):
		var step_x := x_start + (i + 0.5) * dx
		var step_h := dy * (i + 1)
		_box(self, Vector3(absf(dx) + 0.05, step_h, 2.15), Vector3(step_x, step_h * 0.5, -3.5), wood_m, false)
	# Actually place crisp floating risers from ground up cleanly
	# Invisible smooth collision ramp so walking up/down feels silky!
	var ramp := StaticBody3D.new()
	var ramp_len := Vector2(4.8, 3.4).length()
	var angle := atan2(3.4, 4.8)
	ramp.position = Vector3(-2.8, 1.7, -3.5)
	ramp.rotation.z = -angle
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(ramp_len, 0.18, 2.15)
	cs.shape = bs
	ramp.add_child(cs)
	add_child(ramp)

	# Stair handrail posts on South side (Z=-2.45)
	var rail_m := _mat_col(Color("#6E4528"), 0.55)
	for i in range(4):
		var t := float(i) / 3.0
		var rx := lerpf(-0.6, -5.0, t)
		var ry := lerpf(0.0, 3.4, t)
		_box(self, Vector3(0.09, 0.95, 0.09), Vector3(rx, ry + 0.47, -2.42), rail_m, false)
	var bar := _box(self, Vector3(ramp_len, 0.08, 0.08), Vector3(-2.8, 2.6, -2.42), rail_m, false)
	bar.rotation.z = -angle

	# Under-stair Storage Drawer Unit (on Stair Hall side Z=-4.6?) — place handy cabinet at X=-1.9, Z=-1.6
	_make_drawer_unit("Under-Stair Cabinet", Vector3(-1.4, 0.0, -5.05), 0.0, _mat_col(Color("#8D5B34"), 0.6))


func _build_upper_floor() -> void:
	# Floor slabs at Y=3.2..3.4 leaving stairwell opening X=-5.2..-0.4, Z=-4.6..-2.4!
	var slab_rohan := _mat_tex("res://assets/textures/wood_teak.png", Vector3(4, 3, 1), 0.55)
	var slab_mom := _mat_tex("res://assets/textures/floor_living.png", Vector3(4, 4, 1), 0.5)
	# South main slab covering both bedrooms (Z=-0.6..+5.5)
	_box(self, Vector3(8.0, 0.2, 6.1), Vector3(-3.5, 3.3, 2.45), slab_rohan, true, "UpperFloorRohan")
	_box(self, Vector3(7.0, 0.2, 6.1), Vector3(4.0, 3.3, 2.45), slab_mom, true, "UpperFloorMom")
	# North walkway strip (Z=-2.4..-0.6, full width)
	_box(self, Vector3(15.0, 0.2, 1.8), Vector3(0.0, 3.3, -1.5), slab_mom, true, "UpperHall")
	# West landing (X=-7.5..-5.2, Z=-5.5..-2.4)
	_box(self, Vector3(2.3, 0.2, 3.1), Vector3(-6.35, 3.3, -3.95), slab_mom, true, "UpperLanding")
	# North behind-stairs strip (X=-5.2..-0.4, Z=-5.5..-4.6)
	_box(self, Vector3(4.8, 0.2, 0.9), Vector3(-2.8, 3.3, -5.05), slab_mom, true)
	# East upper-north floor (X=-0.4..+7.5, Z=-5.5..-2.4)
	_box(self, Vector3(7.9, 0.2, 3.1), Vector3(3.55, 3.3, -3.95), slab_mom, true)

	# Upper Floor Safety Railing around stairwell opening
	var rail_m := _mat_col(Color("#8D5B34"), 0.55)
	_box(self, Vector3(4.9, 0.08, 0.08), Vector3(-2.8, 4.35, -2.35), rail_m, true)
	_box(self, Vector3(4.9, 0.85, 0.06), Vector3(-2.8, 3.85, -2.35), _mat_col(Color("#FFF3DC"), 0.7), false)
	_box(self, Vector3(0.08, 0.95, 2.2), Vector3(-0.35, 3.88, -3.5), rail_m, true)

	# Walls Y=3.4..6.4
	var w_mint := _mat_tex("res://assets/textures/wall_mint.png", Vector3(3, 1.5, 1))
	var w_peach := _mat_tex("res://assets/textures/wall_peach.png", Vector3(3, 1.5, 1))
	var w_ext := _mat_tex("res://assets/textures/wall_cream.png", Vector3(4, 1.5, 1))
	var trim_m := _mat_col(Color("#FFFFFF"), 0.55)

	# North & West & East Exterior Upper Walls
	_wall_seg_x(self, -7.5, 7.5, -5.5, 3.4, 6.4, 0.24, w_ext)
	_wall_seg_z(self, -7.5, -5.5, 5.5, 3.4, 6.4, 0.24, w_ext)
	_wall_seg_z(self, 7.5, -5.5, 5.5, 3.4, 6.4, 0.24, w_ext)

	# South Exterior Wall:
	# - Rohan's Escape Window at X=-4.6..-2.8, Y=4.2..5.8!
	# - Balcony Opening in Parents' Room at X=3.4..5.2, Y=3.4..5.6!
	_wall_seg_x(self, -7.5, -4.6, 5.5, 3.4, 6.4, 0.24, w_ext)
	_wall_seg_x(self, -4.6, -2.8, 5.5, 3.4, 4.2, 0.24, w_ext)
	_wall_seg_x(self, -4.6, -2.8, 5.5, 5.8, 6.4, 0.24, w_ext)
	_wall_seg_x(self, -2.8, 3.4, 5.5, 3.4, 6.4, 0.24, w_ext)
	_wall_seg_x(self, 3.4, 5.2, 5.5, 5.65, 6.4, 0.24, w_ext)
	_wall_seg_x(self, 5.2, 7.5, 5.5, 3.4, 6.4, 0.24, w_ext)

	# Cute painted window trim on Rohan's Escape Window
	_box(self, Vector3(1.96, 0.14, 0.34), Vector3(-3.7, 4.18, 5.5), trim_m, false)
	_box(self, Vector3(1.96, 0.12, 0.30), Vector3(-3.7, 5.82, 5.5), trim_m, false)
	_box(self, Vector3(0.12, 1.68, 0.30), Vector3(-4.62, 5.0, 5.5), trim_m, false)
	_box(self, Vector3(0.12, 1.68, 0.30), Vector3(-2.78, 5.0, 5.5), trim_m, false)

	# Interior Upper Walls (mint for Rohan's room, peach for Parents' room)
	_wall_seg_z(self, 0.5, -0.6, 5.5, 3.4, 6.4, 0.22, w_mint)
	# Bedroom entry wall Z=-0.6 with doorways: Rohan (-4.7..-3.1), Parents (+2.3..+3.9)
	_wall_seg_x(self, -7.5, -4.7, -0.6, 3.4, 6.4, 0.22, w_mint)
	_wall_seg_x(self, -4.7, -3.1, -0.6, 5.75, 6.4, 0.22, w_mint)
	_wall_seg_x(self, -3.1, 0.5, -0.6, 3.4, 6.4, 0.22, w_mint)
	_wall_seg_x(self, 0.5, 2.3, -0.6, 3.4, 6.4, 0.22, w_peach)
	_wall_seg_x(self, 2.3, 3.9, -0.6, 5.75, 6.4, 0.22, w_peach)
	_wall_seg_x(self, 3.9, 7.5, -0.6, 3.4, 6.4, 0.22, w_peach)


func _build_roof_and_balcony() -> void:
	var roof_m := _mat_tex("res://assets/textures/roof_terracotta.png", Vector3(6, 4, 1), 0.72)
	var trim_m := _mat_col(Color("#FFF3DC"), 0.75)

	# Clean white interior ceiling cap + charming pitched terracotta overhang slopes raised above ceiling!
	_box(self, Vector3(15.2, 0.14, 11.2), Vector3(0.0, 6.38, 0.0), _mat_col(Color("#FFF9F0"), 0.85), false, "InteriorCeiling")
	_box(self, Vector3(16.6, 0.24, 12.6), Vector3(0.0, 6.56, 0.0), roof_m, true, "RoofDeck")
	var front_slope := _box(self, Vector3(17.2, 0.24, 7.6), Vector3(0.0, 7.88, 3.25), roof_m, false)
	front_slope.rotation_degrees = Vector3(22, 0, 0)
	var back_slope := _box(self, Vector3(17.2, 0.24, 7.6), Vector3(0.0, 7.88, -3.25), roof_m, false)
	back_slope.rotation_degrees = Vector3(-22, 0, 0)
	# Ridge beam
	_box(self, Vector3(17.4, 0.35, 0.45), Vector3(0.0, 9.18, 0.0), _mat_col(Color("#B85032"), 0.65), false)
	# Cornice trim strip
	_box(self, Vector3(15.6, 0.25, 11.6), Vector3(0.0, 3.3, 0.0), trim_m, false)

	# Cute Upper Balcony overlooking front yard & party street!
	_box(self, Vector3(6.2, 0.22, 2.2), Vector3(4.2, 3.3, 6.55), _mat_tex("res://assets/textures/pavers_yard.png", Vector3(3, 1, 1)), true, "BalconySlab")
	var rail_m := _mat_col(Color("#4ECDC4"), 0.45)
	_box(self, Vector3(6.2, 0.1, 0.1), Vector3(4.2, 4.35, 7.55), rail_m, true)
	for i in range(9):
		_box(self, Vector3(0.07, 0.95, 0.07), Vector3(1.3 + i * 0.72, 3.88, 7.55), _mat_col(Color("#FFFFFF"), 0.6), false)
	_box(self, Vector3(0.1, 1.0, 2.1), Vector3(1.15, 3.88, 6.55), rail_m, true)
	_box(self, Vector3(0.1, 1.0, 2.1), Vector3(7.25, 3.88, 6.55), rail_m, true)
	# Balcony flower pots
	_add_potted_plant(Vector3(6.6, 3.4, 6.9), Color("#FF6B9D"))
	_add_potted_plant(Vector3(1.8, 3.4, 6.9), Color("#FFB347"))


func _build_living_room_furniture() -> void:
	# Cozy Mandala Indian Rug
	_box(self, Vector3(4.2, 0.03, 3.0), Vector3(-3.4, 0.02, 2.3), _mat_tex("res://assets/textures/rug_mandala.png", Vector3(1, 1, 1), 0.95), false)

	# Plush Teal Woven-Fabric Sofa + Contact AO
	var sofa_m := _mat_fabric(Color("#2D9894"))
	var cush_m := _mat_fabric(Color("#F09D38"))
	_add_ao_blob(Vector3(-6.05, 0.0, 2.3), 1.7, 3.1, 0.58)
	_add_ao_blob(Vector3(-4.2, 0.0, 2.3), 1.85, 2.45, 0.48)
	_add_ao_blob(Vector3(-0.15, 0.0, 2.3), 1.5, 2.8, 0.52)
	_add_ao_blob(Vector3(-0.6, 0.0, 5.15), 1.7, 0.95, 0.50)
	_box(self, Vector3(0.95, 0.46, 2.45), Vector3(-6.05, 0.23, 2.3), sofa_m, true)
	_box(self, Vector3(0.28, 0.88, 2.45), Vector3(-6.45, 0.56, 2.3), sofa_m, true)
	_box(self, Vector3(0.95, 0.62, 0.22), Vector3(-6.05, 0.45, 1.1), sofa_m, true)
	_box(self, Vector3(0.95, 0.62, 0.22), Vector3(-6.05, 0.45, 3.5), sofa_m, true)
	_box(self, Vector3(0.22, 0.36, 0.42), Vector3(-6.18, 0.64, 1.65), cush_m, false)
	_box(self, Vector3(0.22, 0.36, 0.42), Vector3(-6.18, 0.64, 2.95), _mat_fabric(Color("#E85D5D")), false)

	# Wooden Coffee Table
	var wood_m := _mat_tex("res://assets/textures/wood_teak.png", Vector3(1, 1, 1))
	_box(self, Vector3(1.15, 0.1, 1.75), Vector3(-4.2, 0.48, 2.3), wood_m, true)
	for lx in [-0.45, 0.45]:
		for lz in [-0.72, 0.72]:
			_box(self, Vector3(0.09, 0.45, 0.09), Vector3(-4.2 + lx, 0.225, 2.3 + lz), wood_m, false)

	# TV Unit + Interactive Cartoon TV!
	_box(self, Vector3(0.65, 0.68, 2.2), Vector3(-0.08, 0.34, 2.3), wood_m, true)
	_make_drawer_unit("TV Cabinet", Vector3(-0.48, 0.0, 2.3), -90.0, _mat_col(Color("#C98A54"), 0.6), true)
	tv_unit = Interactable.new()
	tv_unit.kind = Interactable.Kind.APPLIANCE_TV
	tv_unit.display_name = "Cartoon TV"
	tv_unit.position = Vector3(-0.18, 1.15, 2.3)
	add_child(tv_unit)
	_box(tv_unit, Vector3(0.14, 0.96, 1.56), Vector3(0, 0, 0), _mat_col(Color("#2D3436"), 0.35), false)
	var scr := MeshInstance3D.new()
	var sm := QuadMesh.new()
	sm.size = Vector2(1.42, 0.82)
	scr.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.14, 0.17, 0.22)
	smat.roughness = 0.2
	scr.material_override = smat
	scr.position = Vector3(-0.08, 0.0, 0.0)
	scr.rotation_degrees = Vector3(0, -90, 0)
	tv_unit.add_child(scr)
	tv_unit.screen_mesh = scr
	_add_interact_hitbox(tv_unit, Vector3(0.6, 1.2, 1.7), Vector3(-0.2, 0, 0))

	# Wall Art & Framed Report Card!
	var lotus := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(1.85, 1.15, 0.06)
	lotus.mesh = lm
	lotus.material_override = _mat_tex("res://assets/textures/painting_lotus.png")
	lotus.position = Vector3(-5.2, 1.95, -0.66)
	add_child(lotus)

	# Shoe Rack by Main Door with Mom's iconic pink Chappals!
	_box(self, Vector3(1.25, 0.42, 0.45), Vector3(-0.6, 0.21, 5.15), wood_m, true)
	_make_shoe_prop(Vector3(-0.82, 0.46, 5.15), Color("#FF6B9D"))
	_make_shoe_prop(Vector3(-0.42, 0.46, 5.15), Color("#FF6B9D"))

	# Living Room Hiding Wardrobe (corner X=-6.75, Z=4.45)
	_make_wardrobe("Living Cupboard", Vector3(-6.78, 0.0, 4.45), 90.0, Color("#FFB347"), Vector3(-5.5, 1.45, 4.45))

	# Spinning Ceiling Fan!
	var fan_root := Node3D.new()
	fan_root.position = Vector3(-3.4, 3.12, 2.3)
	add_child(fan_root)
	_cyl(fan_root, 0.04, 0.04, 0.35, Vector3(0, -0.15, 0), _mat_col(Color("#FFFFFF"), 0.4), false)
	ceiling_fan_blades = Node3D.new()
	ceiling_fan_blades.position = Vector3(0, -0.35, 0)
	fan_root.add_child(ceiling_fan_blades)
	_cyl(ceiling_fan_blades, 0.2, 0.2, 0.12, Vector3.ZERO, _mat_col(Color("#D98E4A"), 0.45), false)
	for k in range(3):
		var blade_piv := Node3D.new()
		blade_piv.rotation_degrees = Vector3(0, k * 120.0, 0)
		ceiling_fan_blades.add_child(blade_piv)
		_box(blade_piv, Vector3(1.35, 0.03, 0.22), Vector3(0.75, 0, 0), _mat_col(Color("#FFF5E4"), 0.4), false)

	_add_potted_plant(Vector3(-6.7, 0.0, 0.05), Color("#55EFC4"))
	_add_potted_plant(Vector3(-0.3, 0.0, 4.7), Color("#FF7675"))


func _build_kitchen_furniture() -> void:
	var wood_m := _mat_tex("res://assets/textures/wood_teak.png", Vector3(1, 1, 1))
	var counter_m := _mat_col(Color("#F7F1E3"), 0.35)
	var cab_m := _mat_col(Color("#78C2AD"), 0.55)

	# South Kitchen Counter + Drawers
	_box(self, Vector3(4.2, 0.88, 0.85), Vector3(4.6, 0.44, 4.92), cab_m, true)
	_box(self, Vector3(4.3, 0.08, 0.92), Vector3(4.6, 0.92, 4.92), counter_m, true)
	_make_drawer_unit("Kitchen Drawer", Vector3(4.5, 0.0, 4.46), 180.0, _mat_col(Color("#58A692"), 0.55), true)

	# Interactive Pressure Cooker on Stove!
	_box(self, Vector3(0.9, 0.06, 0.65), Vector3(3.4, 0.97, 4.92), _mat_col(Color("#2D3436"), 0.35, 0.6), false)
	var cooker := Interactable.new()
	cooker.kind = Interactable.Kind.APPLIANCE_COOKER
	cooker.display_name = "Pressure Cooker"
	cooker.position = Vector3(3.4, 1.15, 4.92)
	add_child(cooker)
	_cyl(cooker, 0.21, 0.22, 0.3, Vector3.ZERO, _mat_col(Color("#DFE6E9"), 0.22, 0.85), false)
	_cyl(cooker, 0.05, 0.05, 0.14, Vector3(0, 0.2, 0), _mat_col(Color("#FF6B6B"), 0.35), false)
	_add_interact_hitbox(cooker, Vector3(0.65, 0.65, 0.65), Vector3.ZERO)

	# Mint Retro Fridge (holds Biscuit Pack!)
	_add_ao_blob(Vector3(1.55, 0.0, 4.82), 1.45, 1.3, 0.55)
	_add_ao_blob(Vector3(4.0, 0.0, 1.75), 2.55, 2.0, 0.52)
	_add_ao_blob(Vector3(2.75, 0.0, 1.75), 0.9, 0.9, 0.45)
	_add_ao_blob(Vector3(5.25, 0.0, 1.75), 0.9, 0.9, 0.45)
	var fridge := _make_fridge(Vector3(1.55, 0.0, 4.82))
	_containers.append(fridge)

	# Dining Table + Chairs + Fruit Bowl
	_box(self, Vector3(1.85, 0.1, 1.35), Vector3(4.0, 0.82, 1.75), wood_m, true)
	for lx in [-0.75, 0.75]:
		for lz in [-0.52, 0.52]:
			_box(self, Vector3(0.09, 0.8, 0.09), Vector3(4.0 + lx, 0.4, 1.75 + lz), wood_m, false)
	# Bowls & apples
	_cyl(self, 0.22, 0.14, 0.1, Vector3(4.0, 0.91, 1.75), _mat_col(Color("#FFD166"), 0.4), false)
	# Chairs
	for cx in [2.75, 5.25]:
		_box(self, Vector3(0.5, 0.08, 0.5), Vector3(cx, 0.48, 1.75), _mat_col(Color("#FF9F43"), 0.6), true)
		_box(self, Vector3(0.08, 0.52, 0.5), Vector3(cx + (0.21 if cx > 4.0 else -0.21), 0.76, 1.75), _mat_col(Color("#FF9F43"), 0.6), false)


func _build_bathroom_furniture() -> void:
	var white_m := _mat_col(Color("#FFFFFF"), 0.25)
	var sky_m := _mat_col(Color("#74B9FF"), 0.35)

	# Cute glossy clearcoat Indian Bucket & Mug + contact AO!
	_add_ao_blob(Vector3(1.6, 0.0, -4.5), 0.9, 0.9, 0.52)
	_add_ao_blob(Vector3(1.8, 0.0, -1.65), 1.5, 1.0, 0.5)
	_cyl(self, 0.24, 0.19, 0.46, Vector3(1.6, 0.23, -4.5), _mat_col(Color("#FF5C8A"), 0.28, 0.0, 0.0, 0.82), true)
	_cyl(self, 0.09, 0.08, 0.18, Vector3(2.05, 0.09, -4.4), _mat_col(Color("#38C7BD"), 0.25, 0.0, 0.0, 0.82), false)

	# Sink & Glossy Sky Mirror
	_box(self, Vector3(1.1, 0.82, 0.6), Vector3(1.8, 0.41, -1.65), _mat_col(Color("#F7FAFC"), 0.18, 0.0, 0.0, 0.72), true)
	_box(self, Vector3(0.9, 1.05, 0.05), Vector3(1.8, 1.75, -1.05), _mat_col(Color("#A8E6FF"), 0.04, 0.82, 0.0, 1.0), false)

	# Interactive Shower Lure + Animated Wet Puddle Shader + Spray Particles!
	var shower := Interactable.new()
	shower.kind = Interactable.Kind.APPLIANCE_SHOWER
	shower.display_name = "Bathroom Shower"
	shower.position = Vector3(5.8, 1.8, -4.3)
	add_child(shower)
	_box(shower, Vector3(0.18, 0.12, 0.45), Vector3(0, 0.55, -0.55), _mat_col(Color("#DFE6E9"), 0.16, 0.88, 0.0, 0.5), false)
	_cyl(shower, 0.22, 0.12, 0.12, Vector3(0, 0.45, -0.35), _mat_col(Color("#DFE6E9"), 0.16, 0.88, 0.0, 0.5), false)

	var water := Node3D.new()
	water.visible = false
	# Falling spray droplets
	var spray := CPUParticles3D.new()
	spray.position = Vector3(0, 0.36, -0.35)
	spray.amount = 42
	spray.lifetime = 0.55
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(0.22, 0.04, 0.22)
	spray.gravity = Vector3(0, -11.0, 0)
	spray.initial_velocity_min = 0.2
	spray.initial_velocity_max = 0.6
	var dm := CylinderMesh.new()
	dm.top_radius = 0.012
	dm.bottom_radius = 0.018
	dm.height = 0.18
	spray.mesh = dm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.68, 0.90, 1.0, 0.78)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.roughness = 0.1
	spray.material_override = dmat
	water.add_child(spray)

	# Shimmering animated wet floor puddle shader!
	var puddle := MeshInstance3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(2.6, 2.4)
	puddle.mesh = pq
	var psh := ShaderMaterial.new()
	psh.shader = load("res://scripts/shaders/wet_puddle.gdshader")
	psh.set_shader_parameter("noise_tex", load("res://assets/textures/water_noise.png"))
	puddle.material_override = psh
	puddle.position = Vector3(0, -1.76, -0.15)
	puddle.rotation_degrees = Vector3(-90, 0, 0)
	water.add_child(puddle)

	# Gentle bathroom steam puffs
	var steam := CPUParticles3D.new()
	steam.position = Vector3(0, -1.0, -0.25)
	steam.amount = 14
	steam.lifetime = 2.4
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = 0.45
	steam.gravity = Vector3(0, 0.55, 0)
	var stm := SphereMesh.new()
	stm.radius = 0.24
	stm.height = 0.48
	steam.mesh = stm
	var stmat := StandardMaterial3D.new()
	stmat.albedo_color = Color(1.0, 1.0, 1.0, 0.24)
	stmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steam.material_override = stmat
	water.add_child(steam)

	shower.add_child(water)
	shower.visual_extra = water
	shower_water = water
	_add_interact_hitbox(shower, Vector3(1.2, 2.0, 1.2), Vector3(0, -0.4, -0.35))


func _build_rohan_bedroom() -> void:
	# Cute rug + grounded contact AO blobs
	_add_ao_blob(Vector3(-5.85, 3.4, 2.3), 2.35, 3.1, 0.55)
	_add_ao_blob(Vector3(-1.35, 3.4, 0.55), 2.55, 1.65, 0.52)
	_add_ao_blob(Vector3(-2.65, 3.4, 0.42), 1.65, 1.05, 0.50)
	_add_ao_blob(Vector3(-1.35, 3.4, 1.48), 0.95, 0.95, 0.48)
	_box(self, Vector3(2.8, 0.03, 2.2), Vector3(-3.6, 3.42, 2.5), _mat_fabric(Color("#E5B852")), false)

	# Rohan's Bed (West side) + Under-Bed Hiding Spot!
	var wood_m := _mat_tex("res://assets/textures/wood_teak.png", Vector3(1, 1, 1))
	_box(self, Vector3(1.65, 0.14, 2.35), Vector3(-5.85, 3.92, 2.3), wood_m, true)
	for lx in [-0.74, 0.74]:
		for lz in [-1.08, 1.08]:
			_box(self, Vector3(0.12, 0.52, 0.12), Vector3(-5.85 + lx, 3.66, 2.3 + lz), wood_m, false)
	_box(self, Vector3(1.65, 0.95, 0.16), Vector3(-5.85, 4.18, 1.15), wood_m, true)
	_box(self, Vector3(1.52, 0.24, 2.22), Vector3(-5.85, 4.10, 2.3), _mat_fabric(Color("#EFE8DA")), true)
	_box(self, Vector3(1.1, 0.18, 0.48), Vector3(-5.85, 4.30, 1.55), _mat_fabric(Color("#3BB9AF")), false)
	# Under-bed Hiding Spot trigger
	var hide_bed := Interactable.new()
	hide_bed.kind = Interactable.Kind.HIDE_SPOT
	hide_bed.display_name = "Under Bed"
	hide_bed.position = Vector3(-4.95, 3.7, 2.3)
	hide_bed.hide_camera_pos = Vector3(-5.7, 3.72, 2.3)
	hide_bed.hide_exit_pos = Vector3(-4.35, 3.55, 2.3)
	add_child(hide_bed)
	_add_interact_hitbox(hide_bed, Vector3(0.95, 0.8, 2.1), Vector3(-0.35, 0, 0))

	# Interactive Purple Bedsheet is spawned by populate_randomized_loot!

	# Study Desk + Readable 28/100 Report Card!
	_box(self, Vector3(1.85, 0.1, 0.95), Vector3(-1.35, 4.22, 0.55), wood_m, true)
	for lx in [-0.82, 0.82]:
		_box(self, Vector3(0.1, 0.8, 0.85), Vector3(-1.35 + lx, 3.8, 0.55), wood_m, false)
	_make_drawer_unit("Study Drawer", Vector3(-2.65, 3.4, 0.42), 0.0, _mat_col(Color("#74B9FF"), 0.55), true)
	# Chair
	_box(self, Vector3(0.54, 0.08, 0.54), Vector3(-1.35, 3.88, 1.48), _mat_col(Color("#FF6B6B"), 0.55), true)
	# Framed Report Card sitting on desk + interactive study action!
	var rc := MeshInstance3D.new()
	var rcm := QuadMesh.new()
	rcm.size = Vector2(0.75, 0.56)
	rc.mesh = rcm
	rc.material_override = _mat_tex("res://assets/textures/report_card.png")
	rc.position = Vector3(-1.35, 4.29, 0.55)
	rc.rotation_degrees = Vector3(-90, 0, 0)
	add_child(rc)
	# Big wall copy above desk so it's hilarious and 100% readable!
	_box(self, Vector3(1.82, 1.40, 0.05), Vector3(-1.35, 5.18, -0.44), _mat_col(Color("#8D5B34"), 0.55), false)
	var rc_wall := MeshInstance3D.new()
	var rcwm := QuadMesh.new()
	rcwm.size = Vector2(1.66, 1.24)
	rc_wall.mesh = rcwm
	rc_wall.material_override = _mat_tex("res://assets/textures/report_card.png")
	rc_wall.position = Vector3(-1.35, 5.18, -0.40)
	add_child(rc_wall)

	study_desk_node = Interactable.new()
	study_desk_node.kind = Interactable.Kind.STUDY_DESK
	study_desk_node.display_name = "Study Desk"
	study_desk_node.position = Vector3(-1.35, 4.35, 0.55)
	add_child(study_desk_node)
	_add_interact_hitbox(study_desk_node, Vector3(1.6, 0.9, 1.1), Vector3.ZERO)

	# Cricket Poster on West Wall!
	var poster := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.06, 1.65, 1.24)
	poster.mesh = pm
	poster.material_override = _mat_tex("res://assets/textures/poster_cricket.png")
	poster.position = Vector3(-7.34, 5.1, 2.3)
	add_child(poster)

	# Interactive Escape Window (Z=+5.5, X=-3.7, Y=4.2..5.8)
	escape_window = Interactable.new()
	escape_window.kind = Interactable.Kind.ESCAPE_WINDOW
	escape_window.display_name = "Escape Window"
	escape_window.position = Vector3(-3.7, 4.9, 5.45)
	add_child(escape_window)
	_add_interact_hitbox(escape_window, Vector3(1.9, 1.6, 0.8), Vector3(0, 0, -0.15))

	# Pre-built hidden Wooden Ladder visual outside window!
	var lad_vis := Node3D.new()
	lad_vis.visible = false
	lad_vis.position = Vector3(-3.7, 0.0, 6.25)
	lad_vis.rotation_degrees = Vector3(-16, 0, 0)
	add_child(lad_vis)
	var lm := _mat_col(Color("#C9833D"), 0.7)
	_box(lad_vis, Vector3(0.11, 5.1, 0.11), Vector3(-0.36, 2.55, 0), lm, false)
	_box(lad_vis, Vector3(0.11, 5.1, 0.11), Vector3(0.36, 2.55, 0), lm, false)
	for r in range(10):
		_box(lad_vis, Vector3(0.8, 0.07, 0.08), Vector3(0, 0.4 + r * 0.48, 0), lm, false)
	escape_window.ladder_visual = lad_vis

	# Pre-built hidden Bedsheet Rope visual hanging down from window!
	var rope_vis := Node3D.new()
	rope_vis.visible = false
	rope_vis.position = Vector3(-3.7, 4.2, 5.72)
	add_child(rope_vis)
	var rm := _mat_col(Color("#A29BFE"), 0.85)
	for k in range(8):
		_cyl(rope_vis, 0.07, 0.08, 0.55, Vector3(0, -0.25 - k * 0.5, 0), rm, false)
		_box(rope_vis, Vector3(0.24, 0.16, 0.24), Vector3(0, -0.45 - k * 0.5, 0), _mat_col(Color("#6C5CE7"), 0.8), false)
	escape_window.rope_visual = rope_vis


func _build_parents_bedroom() -> void:
	var wood_m := _mat_tex("res://assets/textures/wood_teak.png", Vector3(1, 1, 1))
	# Big double bed
	_box(self, Vector3(2.2, 0.52, 2.3), Vector3(5.6, 3.66, 2.2), wood_m, true)
	_box(self, Vector3(2.08, 0.24, 2.18), Vector3(5.6, 4.02, 2.2), _mat_col(Color("#FFF8EC"), 0.85), true)
	_box(self, Vector3(2.08, 0.12, 1.35), Vector3(5.6, 4.18, 2.65), _mat_col(Color("#FF7675"), 0.85), false)
	_box(self, Vector3(0.75, 0.18, 0.45), Vector3(5.1, 4.22, 1.4), _mat_col(Color("#FFD166"), 0.85), false)
	_box(self, Vector3(0.75, 0.18, 0.45), Vector3(6.1, 4.22, 1.4), _mat_col(Color("#FFD166"), 0.85), false)

	# Vanity / Dresser Drawers
	_make_drawer_unit("Mom's Vanity", Vector3(2.1, 3.4, 4.85), 180.0, _mat_col(Color("#E9A8A8"), 0.55), true)
	# Parents' Almirah (Hide spot!)
	_make_wardrobe("Parents' Almirah", Vector3(6.68, 3.4, 0.45), -90.0, Color("#74B9FF"), Vector3(5.5, 4.85, 0.45))


func _build_yard_props_and_party_street() -> void:
	# Soft Garden Landing Bushes right beneath Rohan's escape window (textured foliage + AO!)
	var bush_m := _mat_foliage(Color("#69B84A"))
	for bx in [-4.5, -3.7, -2.9]:
		_add_ao_blob(Vector3(bx, 0.0, 7.35), 1.65, 1.65, 0.55)
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.72
		sm.height = 1.15
		s.mesh = sm
		s.material_override = bush_m
		s.position = Vector3(bx, 0.52, 7.35)
		add_child(s)

	# Garden Shed (West Yard) holding Wooden Ladder!
	var shed_m := _mat_col(Color("#F0C892"), 0.86)
	_box(self, Vector3(3.2, 2.4, 2.6), Vector3(-9.4, 1.2, 4.8), shed_m, true)
	_box(self, Vector3(3.6, 0.25, 3.0), Vector3(-9.4, 2.52, 4.8), _mat_tex("res://assets/textures/roof_terracotta.png", Vector3(2, 2, 1)), false)
	_box(self, Vector3(0.12, 1.9, 1.15), Vector3(-7.75, 0.95, 4.8), _mat_col(Color("#3BB3AA"), 0.45, 0.0, 0.0, 0.3), false)
	# Wooden Ladder leaning against shed is spawned by populate_randomized_loot!

	# Rohan's Glossy Red Clearcoat Bicycle in Front Yard!
	_add_ao_blob(Vector3(3.6, 0.0, 9.6), 2.1, 1.0, 0.52)
	var bike := Interactable.new()
	bike.kind = Interactable.Kind.BICYCLE
	bike.display_name = "Rohan's Bicycle"
	bike.position = Vector3(3.6, 0.0, 9.6)
	bike.rotation_degrees = Vector3(0, -18, 0)
	add_child(bike)
	var tire_m := _mat_col(Color("#2D3436"), 0.88)
	var frame_m := _mat_col(Color("#EE4B47"), 0.22, 0.55, 0.0, 0.92)
	for wx in [-0.62, 0.62]:
		var wheel := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.28
		tm.outer_radius = 0.36
		wheel.mesh = tm
		wheel.material_override = tire_m
		wheel.position = Vector3(wx, 0.36, 0)
		wheel.rotation_degrees = Vector3(90, 0, 0)
		bike.add_child(wheel)
	_box(bike, Vector3(1.15, 0.09, 0.09), Vector3(0, 0.68, 0), frame_m, false)
	_box(bike, Vector3(0.1, 0.65, 0.09), Vector3(0.45, 0.72, 0), frame_m, false)
	_box(bike, Vector3(0.09, 0.09, 0.55), Vector3(0.45, 1.02, 0), _mat_col(Color("#DFE6E9"), 0.3, 0.8), false)
	_box(bike, Vector3(0.28, 0.08, 0.18), Vector3(-0.15, 0.85, 0), tire_m, false)
	_add_interact_hitbox(bike, Vector3(1.8, 1.3, 0.9), Vector3(0, 0.6, 0))

	# Lush Mango Trees around the courtyard
	_add_tree(Vector3(10.2, 0.0, 8.8), 1.15)
	_add_tree(Vector3(-10.2, 0.0, 10.0), 1.0)
	_add_tree(Vector3(10.4, 0.0, -7.2), 1.2)
	_add_tree(Vector3(-10.0, 0.0, -7.6), 0.95)

	# Party Street Banner & Festive Balloons right across the Front Gate!
	var banner_piv := Node3D.new()
	banner_piv.position = Vector3(0.0, 4.1, 17.2)
	add_child(banner_piv)
	_box(banner_piv, Vector3(0.18, 5.2, 0.18), Vector3(-4.2, -1.8, 0), _mat_col(Color("#8D5B34"), 0.6), false)
	_box(banner_piv, Vector3(0.18, 5.2, 0.18), Vector3(4.2, -1.8, 0), _mat_col(Color("#8D5B34"), 0.6), false)
	var bm := MeshInstance3D.new()
	var bmesh := QuadMesh.new()
	bmesh.size = Vector2(8.2, 2.05)
	bm.mesh = bmesh
	var bmat := StandardMaterial3D.new()
	bmat.albedo_texture = load("res://assets/textures/party_banner.png")
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.material_override = bmat
	bm.rotation_degrees = Vector3(0, 180, 0)
	banner_piv.add_child(bm)

	# Floating colorful balloons along the gate and party lane!
	var b_cols := [Color("#FF6B6B"), Color("#FFD166"), Color("#4ECDC4"), Color("#A29BFE"), Color("#FF9F43")]
	for i in range(10):
		var bp := Node3D.new()
		var side := -1.0 if i < 5 else 1.0
		var idx := i % 5
		bp.position = Vector3(side * (2.6 + idx * 1.15), 2.3 + (idx % 2) * 0.45, 14.0 + (idx % 3) * 1.3)
		add_child(bp)
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.34
		sm.height = 0.78
		sp.mesh = sm
		sp.material_override = _mat_col(b_cols[i % b_cols.size()], 0.25)
		bp.add_child(sp)
		_cyl(bp, 0.012, 0.012, 1.4, Vector3(0, -1.05, 0), _mat_col(Color("#FFFFFF"), 0.6), false)
		party_balloons.append(bp)

	# Neighbor's party house silhouette well behind banner!
	_box(self, Vector3(13.0, 5.2, 6.0), Vector3(0.0, 2.6, 24.5), _mat_col(Color("#FFE8D6"), 0.85), false)
	_box(self, Vector3(14.0, 0.5, 7.0), Vector3(0.0, 5.4, 24.5), _mat_col(Color("#FF7675"), 0.7), false)


func _make_drawer_unit(label: String, pos: Vector3, rot_y_deg: float, col_mat: Material, add_to_pool: bool = true) -> Interactable:
	var unit := Interactable.new()
	unit.kind = Interactable.Kind.CONTAINER
	unit.display_name = label
	unit.position = pos
	unit.rotation_degrees = Vector3(0, rot_y_deg, 0)
	add_child(unit)

	# Cabinet body
	_box(unit, Vector3(1.15, 0.82, 0.56), Vector3(0, 0.41, 0), col_mat, true)
	# Animated sliding drawer front
	var dr := Node3D.new()
	dr.position = Vector3(0, 0.52, 0.14)
	unit.add_child(dr)
	unit.moving_part = dr
	unit.slide_offset = Vector3(0, 0, 0.36)
	_box(dr, Vector3(1.02, 0.3, 0.36), Vector3(0, 0, 0), _mat_col(Color("#FFF3DC"), 0.55), false)
	_box(dr, Vector3(0.28, 0.05, 0.06), Vector3(0, 0, 0.21), _mat_col(Color("#FFD166"), 0.3, 0.8), false)
	# Cute placeholder glowing loot gem inside drawer when filled
	var gem := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.12
	gm.height = 0.24
	gem.mesh = gm
	gem.material_override = _mat_col(Color("#FFD166"), 0.2, 0.2, 0.8)
	gem.position = Vector3(0, 0.18, 0.02)
	gem.visible = false
	dr.add_child(gem)
	unit.visual_extra = gem
	unit.setup_base_transform()

	_add_interact_hitbox(unit, Vector3(1.25, 0.95, 0.78), Vector3(0, 0.48, 0.18))
	if add_to_pool:
		_containers.append(unit)
	return unit


func _make_fridge(pos: Vector3) -> Interactable:
	var f := Interactable.new()
	f.kind = Interactable.Kind.CONTAINER
	f.display_name = "Fridge"
	f.position = pos
	f.rotation_degrees = Vector3(0, 180, 0)
	add_child(f)
	var mint_m := _mat_col(Color("#76CCA3"), 0.20, 0.22, 0.0, 0.92)
	_box(f, Vector3(0.95, 1.92, 0.78), Vector3(0, 0.96, 0), mint_m, true)
	var door := Node3D.new()
	door.position = Vector3(0, 1.15, 0.40)
	f.add_child(door)
	f.moving_part = door
	f.slide_offset = Vector3(0.55, 0, 0.28)
	_box(door, Vector3(0.9, 1.02, 0.08), Vector3(0, 0, 0), _mat_col(Color("#8FD9B6"), 0.18, 0.22, 0.0, 0.92), false)
	_box(door, Vector3(0.06, 0.38, 0.08), Vector3(-0.32, 0, 0.06), _mat_col(Color("#FFFFFF"), 0.3), false)
	var gem := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.28, 0.28, 0.18)
	gem.mesh = gm
	gem.material_override = _mat_col(Color("#E9A85B"), 0.5, 0.0, 0.4)
	gem.position = Vector3(0, 0.0, -0.02)
	gem.visible = false
	door.add_child(gem)
	f.visual_extra = gem
	f.setup_base_transform()
	_add_interact_hitbox(f, Vector3(1.1, 1.9, 0.95), Vector3(0, 1.0, 0.25))
	return f


func _make_wardrobe(label: String, pos: Vector3, rot_y_deg: float, col: Color, exit_pos: Vector3) -> void:
	var w := Interactable.new()
	w.kind = Interactable.Kind.HIDE_SPOT
	w.display_name = label
	w.position = pos
	w.rotation_degrees = Vector3(0, rot_y_deg, 0)
	w.hide_camera_pos = pos + Vector3(0, 1.45, 0)
	w.hide_exit_pos = exit_pos
	add_child(w)
	_box(w, Vector3(1.3, 2.25, 0.72), Vector3(0, 1.125, 0), _mat_col(col, 0.55), true)
	_box(w, Vector3(0.04, 2.0, 0.04), Vector3(0, 1.12, 0.37), _mat_col(Color("#2D3436"), 0.6), false)
	_box(w, Vector3(0.06, 0.24, 0.06), Vector3(-0.14, 1.12, 0.39), _mat_col(Color("#FFD166"), 0.3, 0.8), false)
	_box(w, Vector3(0.06, 0.24, 0.06), Vector3(0.14, 1.12, 0.39), _mat_col(Color("#FFD166"), 0.3, 0.8), false)
	_add_interact_hitbox(w, Vector3(1.45, 2.25, 1.0), Vector3(0, 1.12, 0.25))


func _make_shoe_prop(pos: Vector3, col: Color) -> void:
	_box(self, Vector3(0.16, 0.06, 0.32), pos, _mat_col(col, 0.65), false)
	_box(self, Vector3(0.15, 0.04, 0.10), pos + Vector3(0, 0.04, 0.02), _mat_col(Color("#74B9FF"), 0.5), false)


func _add_potted_plant(pos: Vector3, flower_col: Color) -> void:
	_add_ao_blob(pos, 0.72, 0.72, 0.50)
	_cyl(self, 0.24, 0.17, 0.38, pos + Vector3(0, 0.19, 0), _mat_col(Color("#C85D38"), 0.88), false)
	var sp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.52
	sp.mesh = sm
	sp.material_override = _mat_foliage(Color("#54BA58"))
	sp.position = pos + Vector3(0, 0.56, 0)
	add_child(sp)
	var fl := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.1
	fm.height = 0.2
	fl.mesh = fm
	fl.material_override = _mat_col(flower_col, 0.38, 0.0, 0.15)
	fl.position = pos + Vector3(0.12, 0.78, 0.06)
	add_child(fl)


func _add_tree(pos: Vector3, s: float) -> void:
	_add_ao_blob(pos, 3.8 * s, 3.8 * s, 0.45)
	_cyl(self, 0.22 * s, 0.34 * s, 2.6 * s, pos + Vector3(0, 1.3 * s, 0), _mat_tex("res://assets/textures/wood_teak.png", Vector3(1, 2, 1)), true)
	var canopy_cols := [Color("#62AE4E"), Color("#78BE56"), Color("#4D9441"), Color("#70B850")]
	var offs := [Vector3(0, 3.1, 0), Vector3(0.95, 2.75, 0.4), Vector3(-0.9, 2.8, -0.35), Vector3(0.2, 2.85, -0.85)]
	for i in range(offs.size()):
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.35 * s
		sm.height = 2.4 * s
		sp.mesh = sm
		sp.material_override = _mat_foliage(canopy_cols[i])
		sp.position = pos + offs[i] * s
		add_child(sp)


func _add_interact_hitbox(parent: Interactable, size: Vector3, offset: Vector3) -> void:
	var area := Area3D.new()
	area.collision_layer = 2
	area.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	area.add_child(cs)
	area.position = offset
	area.set_meta("interactable", parent)
	parent.add_child(area)


func _spawn_item_pickup(item_id: String, pos: Vector3, parent: Node3D) -> Interactable:
	var p := Interactable.new()
	p.kind = Interactable.Kind.ITEM_PICKUP
	p.item_id = item_id
	p.display_name = GameState.ITEM_DEFS.get(item_id, {}).get("name", item_id)
	p.position = pos
	parent.add_child(p)

	var col: Color = GameState.ITEM_DEFS.get(item_id, {}).get("color", Color("#FFD166"))
	var mat := _mat_col(col, 0.35, 0.15, 0.25)

	match item_id:
		"bedsheet":
			_box(p, Vector3(0.75, 0.14, 0.65), Vector3.ZERO, mat, false)
		"ladder":
			_box(p, Vector3(0.09, 2.2, 0.09), Vector3(-0.28, 0, 0), mat, false)
			_box(p, Vector3(0.09, 2.2, 0.09), Vector3(0.28, 0, 0), mat, false)
			for r in range(5):
				_box(p, Vector3(0.6, 0.06, 0.07), Vector3(0, -0.8 + r * 0.4, 0), mat, false)
		"ball":
			var sp := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.16
			sm.height = 0.32
			sp.mesh = sm
			sp.material_override = mat
			p.add_child(sp)
		"biscuits":
			_box(p, Vector3(0.32, 0.14, 0.22), Vector3.ZERO, mat, false)
		"milk":
			_cyl(p, 0.1, 0.12, 0.32, Vector3.ZERO, _mat_col(Color("#FFFFFF"), 0.3), false)
		_:
			_box(p, Vector3(0.28, 0.14, 0.18), Vector3.ZERO, mat, false)

	_add_interact_hitbox(p, Vector3(0.9, 0.9, 0.9) if item_id != "ladder" else Vector3(1.1, 2.4, 0.8), Vector3.ZERO)
	return p


func populate_randomized_loot(seed_val: int) -> void:
	for c in dynamic_items_root.get_children():
		c.queue_free()
	# Always respawn Rohan's bedsheet & yard ladder!
	_spawn_item_pickup("bedsheet", Vector3(-5.85, 4.36, 2.75), dynamic_items_root)
	_spawn_item_pickup("ladder", Vector3(-8.4, 1.0, 6.45), dynamic_items_root)
	# Visible fun toys & snacks right around the house so players immediately find distractions!
	_spawn_item_pickup("ball", Vector3(-4.2, 0.65, 2.3), dynamic_items_root)      # Living coffee table
	_spawn_item_pickup("biscuits", Vector3(4.0, 1.02, 1.75), dynamic_items_root) # Kitchen dining table
	_spawn_item_pickup("squeaky", Vector3(-3.0, 3.65, 4.3), dynamic_items_root)  # Rohan's bedroom floor
	_spawn_item_pickup("milk", Vector3(5.6, 1.06, 4.88), dynamic_items_root)     # Kitchen counter

	# Shuffle key + bonus loot inside the 5 drawers/fridge!
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var pool_items := ["key_main", "key_gate", "key_back", "notes", "alarm"]
	for i in range(pool_items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: String = pool_items[i]
		pool_items[i] = pool_items[j]
		pool_items[j] = tmp

	for i in range(_containers.size()):
		var cont := _containers[i]
		cont.is_open = false
		cont._opened_once = false
		if i < pool_items.size():
			cont.contained_item = pool_items[i]
			if cont.visual_extra != null:
				cont.visual_extra.visible = true
		else:
			cont.contained_item = ""
			if cont.visual_extra != null:
				cont.visual_extra.visible = false
		cont._animate_open(false)


func close_bathroom_door() -> void:
	if bathroom_door != null:
		bathroom_door.force_close_door()


func on_mom_locked_bathroom() -> void:
	if mom_ref != null and mom_ref.has_method("trigger_locked_bathroom"):
		mom_ref.trigger_locked_bathroom()


func reset_world_interactables() -> void:
	if main_door != null:
		main_door.is_locked = true
		main_door.force_close_door()
	if back_door != null:
		back_door.is_locked = true
		back_door.force_close_door()
	if front_gate != null:
		front_gate.is_locked = true
		front_gate.force_close_door()
	if bathroom_door != null:
		bathroom_door.is_locked = false
		bathroom_door.force_close_door()
	if escape_window != null:
		if escape_window.ladder_visual != null:
			escape_window.ladder_visual.visible = false
		if escape_window.rope_visual != null:
			escape_window.rope_visual.visible = false
	if shower_water != null:
		shower_water.visible = false
	populate_randomized_loot(GameState.run_seed)
