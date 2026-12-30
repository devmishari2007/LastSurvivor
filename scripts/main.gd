extends Node3D
## «الصامد الأخير» v2.4 — offline third/first-person battle royale on Godot 4.
## Real CC0 assets: Quaternius soldier, Kenney city/nature/car kits,
## ambientCG PBR textures, Free Firearm Sound Library recordings.

enum State { MENU, HELP, SETTINGS, PLAYING, PAUSED, RESULT }

const FighterScript := preload("res://scripts/fighter.gd")
const HudScript := preload("res://scripts/hud.gd")
const SOLDIER := preload("res://assets/characters/Character_Soldier.glb")
const MAP_HALF := 148.0
const TOTAL := 20

const WEAPONS := [
	{"ar": "مسدس الرمال", "en": "Sand Pistol", "dmg": 15.0, "interval": 0.24, "mag": 12,
		"reload": 1.3, "range": 90.0, "spread": 0.016, "recoil": 0.010, "auto": true,
		"zoom": 0.0, "sound": "pistol", "pellets": 1},
	{"ar": "رشاش الواحة", "en": "Oasis SMG", "dmg": 11.0, "interval": 0.085, "mag": 32,
		"reload": 1.8, "range": 80.0, "spread": 0.030, "recoil": 0.006, "auto": true,
		"zoom": 0.0, "sound": "smg", "pellets": 1},
	{"ar": "بندقية الصقر", "en": "Falcon Rifle", "dmg": 23.0, "interval": 0.135, "mag": 30,
		"reload": 2.1, "range": 170.0, "spread": 0.014, "recoil": 0.012, "auto": true,
		"zoom": 0.0, "sound": "ak", "pellets": 1},
	{"ar": "قناص الكثبان", "en": "Dune Sniper", "dmg": 74.0, "interval": 1.45, "mag": 5,
		"reload": 2.8, "range": 340.0, "spread": 0.0015, "recoil": 0.045, "auto": true,
		"zoom": 24.0, "sound": "sniper", "pellets": 1},
	{"ar": "شوزن الحصى", "en": "Gravel Shotgun", "dmg": 9.0, "interval": 0.95, "mag": 6,
		"reload": 2.4, "range": 45.0, "spread": 0.055, "recoil": 0.035, "auto": true,
		"zoom": 0.0, "sound": "shotgun", "pellets": 7},
	{"ar": "قاذف القنابل الصحراوي", "en": "Desert Grenade Launcher", "dmg": 55.0, "interval": 1.1,
		"mag": 4, "reload": 2.6, "range": 120.0, "spread": 0.004, "recoil": 0.03, "auto": true,
		"zoom": 0.0, "sound": "shotgun", "pellets": 1},
]
const ATTACHMENTS := [
	{"ar": "سكوب ×2", "en": "2x Scope", "icon": "◎"},
	{"ar": "سكوب ×4", "en": "4x Scope", "icon": "⊙"},
	{"ar": "كاتم صوت", "en": "Silencer", "icon": "◌"},
	{"ar": "مخزن موسّع", "en": "Extended Mag", "icon": "▭"},
	{"ar": "قبضة ثابتة", "en": "Steady Grip", "icon": "✋"},
]
const BOT_NAMES := ["سالم", "ناصر", "فارس", "راكان", "زياد", "عمر", "خالد", "طارق", "يوسف",
	"حمزة", "بلال", "أنس", "كريم", "ماجد", "رامي", "سامي", "وليد", "هشام", "عمار"]
const TINTS := [Color(1, 1, 1), Color(0.75, 0.85, 1.1), Color(1.1, 0.8, 0.7),
	Color(0.8, 1.05, 0.8), Color(1.05, 0.9, 1.1), Color(0.9, 0.9, 0.75),
	Color(1.1, 1.0, 0.8), Color(0.8, 0.95, 1.05)]

var state: int = State.MENU
var rng := RandomNumberGenerator.new()
var camera: Camera3D
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var fighters_root: Node3D
var loot_root: Node3D
var fx_root: Node3D
var hud: CanvasLayer
var player: CharacterBody3D = null
var fighters: Array = []
var loots: Array = []
var building_rects: Array = []
var time := 0.0
var match_time := 0.0
var placement := 0
var match_over := false
var result_delay := 0.0
var feed: Array = []
var vehicles: Array = []
var in_vehicle: Dictionary = {}
var vehicle_speed := 0.0
var hud_layout := {}
var dropping := false
var parachute: Node3D = null
var prone_toggle := false
var lean := 0.0
var frags := 1
var smokes := 1
var airdrops: Array = []
var airdrop_timer := 75.0
var sense_t := 0.0
var nearest_enemy_dist := 999.0
var nearest_enemy_angle := 0.0
var heartbeat_t := 0.0
var smoke_puffs: Array = []
var engine_player: AudioStreamPlayer
var banner := ""
var banner_t := 0.0
var hitmarker_t := 0.0
var hitmarker_kill := 0.0
var damage_dir_t := 0.0
var damage_dir_angle := 0.0
var shake := 0.0
var spread_ui := 0.0

var cam_yaw := PI
var cam_pitch := 0.30
var first_person := false
var move_input := Vector2.ZERO
var firing := false
var aiming := false
var sprinting := false
var crouch_toggle := false
var fire_was_down := false

var zone_center := Vector2.ZERO
var zone_r := 215.0
var zone_from := Vector2.ZERO
var zone_from_r := 165.0
var zone_to := Vector2.ZERO
var zone_to_r := 165.0
var zone_phase := 0
var zone_timer := 40.0
var zone_shrink_t := 0.0
var zone_shrink_dur := 30.0
var zone_shrinking := false
var zone_warned := false
var zone_mesh: MeshInstance3D
const ZONE_WAIT := [40.0, 32.0, 28.0, 24.0, 20.0, 9999.0]
const ZONE_SHRINK := [30.0, 26.0, 22.0, 18.0, 14.0, 1.0]
const ZONE_RADIUS := [118.0, 74.0, 42.0, 22.0, 9.0, 9.0]
const ZONE_DPS := [2.0, 3.5, 6.0, 9.0, 13.0, 16.0]

var arabic := true
var sensitivity := 1.0
var quality := 1
var sound_on := true
var invert_y := false
var best_placement := 0
var best_kills := 0
var matches_played := 0

var model_cache := {}
var loot_gun_cache := {}
var material_cache := {}
var sound_cache := {}
var audio_pool: Array = []
var audio3d_pool: Array = []
var tracer_pool: Array = []
var particle_pool: Array = []
var casing_pool: Array = []
var projectiles: Array = []
var muzzle_light: OmniLight3D
var explosion_light: OmniLight3D
var autotest := false
var autotest_t := 0.0
var screenshot_mode := false
var screenshot_t := 0.0

func t(ar: String, en: String) -> String:
	return ar if arabic else en

func _ready() -> void:
	rng.randomize()
	var args := OS.get_cmdline_user_args()
	autotest = args.has("--autotest")
	screenshot_mode = args.has("--screenshot")
	load_settings()
	_build_environment()
	_build_world()
	fighters_root = Node3D.new()
	add_child(fighters_root)
	loot_root = Node3D.new()
	add_child(loot_root)
	fx_root = Node3D.new()
	add_child(fx_root)
	camera = Camera3D.new()
	camera.fov = 68.0
	camera.far = 520.0
	add_child(camera)
	_build_fx_pools()
	_build_audio()
	hud = HudScript.new()
	hud.main = self
	add_child(hud)
	_reset_menu_preview()
	apply_quality()
	if autotest or screenshot_mode:
		start_match()
		if screenshot_mode:
			player.global_position = Vector3(0, 0.1, 34)
			player.slot_weapon[0] = 2
			player.slot_weapon[1] = 3
			player.slot_mag[1] = 5
			player.slot_reserve[1] = 30
			player.slot_attach[0]["scope"] = 0
			player.update_weapon_visibility()
			cam_yaw = PI
			cam_pitch = 0.22
			aiming = true
			aiming = true

# ------------------------------------------------------------------ assets
func load_model(kit: String, model_name: String) -> PackedScene:
	var path := "res://assets/models/%s/%s.glb" % [kit, model_name]
	if not model_cache.has(path):
		model_cache[path] = load(path)
	return model_cache[path]

func spawn_model(kit: String, model_name: String, pos: Vector3, yaw: float,
		scale_v: float, collide: Vector3 = Vector3.ZERO, parent: Node = null) -> Node3D:
	var scene := load_model(kit, model_name)
	if scene == null:
		return null
	var node: Node3D = scene.instantiate()
	node.position = pos
	node.rotation.y = yaw
	node.scale = Vector3.ONE * scale_v
	(parent if parent else self).add_child(node)
	if collide != Vector3.ZERO:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = pos + Vector3(0, collide.y * 0.5, 0)
		body.rotation.y = yaw
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = collide
		cs.shape = box
		body.add_child(cs)
		add_child(body)
	return node

func tex_material(tex_name: String, uv_scale: float, tint: Color = Color.WHITE,
		roughness: float = 0.92) -> StandardMaterial3D:
	var key := tex_name + "|" + str(uv_scale) + "|" + str(tint)
	if material_cache.has(key):
		return material_cache[key]
	var mat := StandardMaterial3D.new()
	var color_path := "res://assets/textures/%s_color.jpg" % tex_name
	var normal_path := "res://assets/textures/%s_normalgl.jpg" % tex_name
	if ResourceLoader.exists(color_path):
		mat.albedo_texture = load(color_path)
	if ResourceLoader.exists(normal_path):
		mat.normal_enabled = true
		mat.normal_texture = load(normal_path)
		mat.normal_scale = 0.7
	mat.albedo_color = tint
	mat.roughness = roughness
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material_cache[key] = mat
	return mat

func color_material(color: Color, roughness: float = 0.85, emission: float = 0.0) -> StandardMaterial3D:
	var key := "c|" + str(color) + "|" + str(emission)
	if material_cache.has(key):
		return material_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	material_cache[key] = mat
	return mat

func add_box(parent: Node, pos: Vector3, size: Vector3, mat: Material,
		yaw: float = 0.0, collide: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = yaw
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = pos
		body.rotation.y = yaw
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		parent.add_child(body)
	return mi

# ------------------------------------------------------------------ world
func _build_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = load("res://assets/sky/kloppenheim_06_1k.hdr")
	sky_mat.energy_multiplier = 1.15
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_AUTOMATIC
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.82, 0.92)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.35
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	world_env.environment = env
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 190.0
	sun.shadow_bias = 0.06
	add_child(sun)

func _ground_plane(pos: Vector3, size: Vector2, mat: Material, y: float = 0.0) -> void:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(pos.x, y, pos.z)
	add_child(mi)

func _build_world() -> void:
	# terrain
	_ground_plane(Vector3.ZERO, Vector2(420, 420), tex_material("grass004", 120.0, Color(0.92, 1.0, 0.9)), 0.0)
	var ground_body := StaticBody3D.new()
	ground_body.collision_layer = 1
	ground_body.collision_mask = 0
	var gcs := CollisionShape3D.new()
	var gshape := BoxShape3D.new()
	gshape.size = Vector3(440, 1, 440)
	gcs.shape = gshape
	gcs.position.y = -0.5
	ground_body.add_child(gcs)
	add_child(ground_body)
	# dirt patches
	for i in range(22):
		var p := Vector3(rng.randf_range(-140, 140), 0, rng.randf_range(-140, 140))
		var s := rng.randf_range(10, 26)
		_ground_plane(p, Vector2(s, s * rng.randf_range(0.6, 1.0)),
			tex_material("ground111", s * 0.45, Color(0.95, 0.9, 0.85)), 0.015)
	# roads (cross through town + ring segments)
	var road_mat := tex_material("asphalt012", 26.0)
	_ground_plane(Vector3(0, 0, 0), Vector2(9, 300), road_mat, 0.03)
	_ground_plane(Vector3(0, 0, 0), Vector2(300, 9), road_mat, 0.03)
	_ground_plane(Vector3(-58, 0, 0), Vector2(7, 190), road_mat, 0.03)
	_ground_plane(Vector3(58, 0, 0), Vector2(7, 190), road_mat, 0.03)
	_ground_plane(Vector3(0, 0, -58), Vector2(190, 7), road_mat, 0.03)
	_ground_plane(Vector3(0, 0, 58), Vector2(190, 7), road_mat, 0.03)
	_ground_plane(Vector3(-112, 0, 0), Vector2(7, 240), road_mat, 0.03)
	_ground_plane(Vector3(112, 0, 0), Vector2(7, 240), road_mat, 0.03)
	_ground_plane(Vector3(0, 0, -112), Vector2(240, 7), road_mat, 0.03)
	_ground_plane(Vector3(0, 0, 112), Vector2(240, 7), road_mat, 0.03)
	# plaza
	_ground_plane(Vector3(0, 0, 0), Vector2(30, 30), tex_material("concrete034", 9.0), 0.045)
	# pond
	var pond := MeshInstance3D.new()
	var pond_mesh := CylinderMesh.new()
	pond_mesh.top_radius = 13.0
	pond_mesh.bottom_radius = 13.0
	pond_mesh.height = 0.12
	pond.mesh = pond_mesh
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.15, 0.45, 0.65, 0.82)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.metallic = 0.65
	water.roughness = 0.12
	pond.material_override = water
	pond.position = Vector3(-82, 0.06, 78)
	add_child(pond)
	# enterable textured buildings (custom) — town centre
	_enterable_building(Vector3(-17, 0, -17), 0.0, "bricks097", Color(1, 0.95, 0.9))
	_enterable_building(Vector3(17, 0, -17), PI * 0.5, "concrete034", Color(0.95, 0.9, 0.82))
	_enterable_building(Vector3(-17, 0, 17), PI, "bricks097", Color(0.9, 0.85, 0.8))
	_enterable_building(Vector3(17, 0, 17), -PI * 0.5, "planks037a", Color(1, 0.95, 0.88))
	_enterable_building(Vector3(-58, 0, -34), 0.0, "bricks097", Color(0.92, 0.88, 0.84))
	_enterable_building(Vector3(58, 0, 34), PI, "concrete034", Color(0.9, 0.92, 0.95))
	_enterable_building(Vector3(34, 0, -58), PI * 0.5, "planks037a", Color(0.95, 0.9, 0.85))
	_enterable_building(Vector3(-34, 0, 58), -PI * 0.5, "bricks097", Color(1, 0.92, 0.86))
	# Kenney commercial buildings around plaza
	var commercial := ["building-a", "building-b", "building-c", "building-d", "building-e",
		"building-f", "building-g", "building-h", "building-i", "building-j", "building-k",
		"building-l", "building-m", "building-n"]
	var town_spots := [Vector3(-30, 0, -8), Vector3(30, 0, 8), Vector3(-8, 0, -30),
		Vector3(8, 0, 30), Vector3(-30, 0, 26), Vector3(30, 0, -26), Vector3(-42, 0, -30),
		Vector3(42, 0, 30), Vector3(-26, 0, 42), Vector3(26, 0, -42)]
	for i in range(town_spots.size()):
		var p: Vector3 = town_spots[i]
		var yaw := atan2(-p.x, -p.z)
		var sc := rng.randf_range(8.5, 11.0)
		spawn_model("commercial", commercial[i % commercial.size()], p, yaw, sc,
			Vector3(0.88 * sc, 1.29 * sc, 0.94 * sc))
		building_rects.append({"x": p.x, "z": p.z, "w": 0.9 * sc, "d": 0.95 * sc})
	# suburban houses in villages
	var house_types := []
	for c in "abcdefghijklmnopqrstu":
		house_types.append("building-type-" + c)
	var villages := [Vector2(-78, -70), Vector2(80, -64), Vector2(-72, 34), Vector2(76, 78),
		Vector2(-20, -88), Vector2(24, 90), Vector2(-92, -16), Vector2(94, 18),
		Vector2(-128, 44), Vector2(130, -48), Vector2(-44, 132), Vector2(52, -132),
		Vector2(128, 96), Vector2(-130, -96)]
	for v in villages:
		for i in range(4):
			var p := Vector3(v.x + rng.randf_range(-13, 13), 0, v.y + rng.randf_range(-13, 13))
			if abs(p.x) < 8 or abs(p.z) < 8:
				continue
			var sc := rng.randf_range(7.5, 9.5)
			var yaw := rng.randf_range(0, TAU)
			spawn_model("suburban", house_types[rng.randi() % house_types.size()], p, yaw, sc,
				Vector3(1.25 * sc, 0.85 * sc, 1.0 * sc))
			building_rects.append({"x": p.x, "z": p.z, "w": 1.25 * sc, "d": 1.0 * sc})
	# cars as cover along roads
	var cars := ["sedan", "suv", "police", "taxi", "delivery", "hatchback-sports",
		"sedan-sports", "suv-luxury", "ambulance", "firetruck", "truck-flat", "garbage-truck"]
	for i in range(20):
		var along := rng.randf_range(-135, 135)
		var vertical := rng.randf() < 0.5
		var lane := rng.randf_range(-2.6, 2.6)
		var p := Vector3(lane, 0.42, along) if vertical else Vector3(along, 0.42, lane)
		if p.length() < 16:
			continue
		var yaw := (0.0 if rng.randf() < 0.5 else PI) + (0.0 if vertical else PI * 0.5)
		yaw += rng.randf_range(-0.16, 0.16)
		if i < 12:
			_spawn_vehicle(cars[i % cars.size()], Vector3(p.x, 0, p.z), yaw)
		else:
			spawn_model("car", cars[i % cars.size()], p, yaw, 1.55, Vector3(2.3, 1.5, 3.9))
	for i in range(6):
		var p := Vector3(rng.randf_range(-130, 130), 0.42, rng.randf_range(-130, 130))
		spawn_model("car", cars[rng.randi() % cars.size()], p, rng.randf_range(0, TAU), 1.55,
			Vector3(2.3, 1.5, 3.9))
	# trees / rocks / bushes / grass / flowers
	var trees := ["tree_blocks", "tree_blocks_dark", "tree_blocks_fall", "tree_cone",
		"tree_cone_dark", "tree_default", "tree_detailed", "tree_fat", "tree_oak",
		"tree_palm", "tree_palmBend"]
	for i in range(210):
		var p := _scatter_pos(9.0)
		if p == Vector3.INF:
			continue
		var sc := rng.randf_range(3.6, 6.2)
		var node := spawn_model("nature", trees[rng.randi() % trees.size()], p,
			rng.randf_range(0, TAU), sc, Vector3(0.55, 3.2, 0.55))
		if node:
			_set_visibility_range(node, 130.0)
	var rocks := ["rock_largeA", "rock_largeB", "rock_largeC", "rock_largeD",
		"rock_tallA", "rock_tallB"]
	for i in range(64):
		var p := _scatter_pos(8.0)
		if p == Vector3.INF:
			continue
		var sc := rng.randf_range(2.2, 4.6)
		spawn_model("nature", rocks[rng.randi() % rocks.size()], p, rng.randf_range(0, TAU),
			sc, Vector3(1.5, 1.6, 1.5))
	var bushes := ["plant_bush", "plant_bushDetailed", "plant_bushLarge", "plant_bushSmall"]
	for i in range(130):
		var p := _scatter_pos(6.0)
		if p == Vector3.INF:
			continue
		var node := spawn_model("nature", bushes[rng.randi() % bushes.size()], p,
			rng.randf_range(0, TAU), rng.randf_range(1.6, 2.8))
		if node:
			_set_visibility_range(node, 80.0)
	for i in range(220):
		var p := _scatter_pos(5.0)
		if p == Vector3.INF:
			continue
		var gname: String = ["grass", "grass_large", "grass_leafs"][rng.randi() % 3]
		var node := spawn_model("nature", gname, p, rng.randf_range(0, TAU),
			rng.randf_range(1.4, 2.4))
		if node:
			_set_visibility_range(node, 45.0)
	for i in range(36):
		var p := _scatter_pos(5.0)
		if p == Vector3.INF:
			continue
		var fname: String = ["flower_redA", "flower_yellowA", "flower_purpleA"][rng.randi() % 3]
		var node := spawn_model("nature", fname, p, rng.randf_range(0, TAU), 1.6)
		if node:
			_set_visibility_range(node, 40.0)
	# crates / barrels / fences / tents
	for i in range(34):
		var p := _scatter_pos(7.0)
		if p == Vector3.INF:
			continue
		var big := rng.randf() < 0.4
		spawn_model("survival", "box-large" if big else "box", p, rng.randf_range(0, TAU),
			4.4 if big else 4.0, Vector3(1.5 if big else 1.0, 1.5 if big else 1.0, 1.5 if big else 1.0))
	for i in range(26):
		var p := _scatter_pos(7.0)
		if p == Vector3.INF:
			continue
		spawn_model("survival", "barrel", p, rng.randf_range(0, TAU), 3.4, Vector3(0.85, 1.15, 0.85))
	for i in range(10):
		var p := _scatter_pos(10.0)
		if p == Vector3.INF:
			continue
		spawn_model("survival", "tent", p, rng.randf_range(0, TAU), 3.2, Vector3(2.6, 1.8, 2.6))
	for i in range(14):
		var p := _scatter_pos(9.0)
		if p == Vector3.INF:
			continue
		spawn_model("survival", "fence-fortified", p, rng.randf_range(0, TAU), 3.0,
			Vector3(2.6, 1.5, 0.4))
	_build_places()
	# mountain ring
	var rock_mat := tex_material("rock063", 7.0, Color(0.9, 0.92, 0.95))
	for i in range(30):
		var a := TAU * float(i) / 30.0
		var dist := rng.randf_range(205, 245)
		var h := rng.randf_range(26, 52)
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = rng.randf_range(2, 7)
		cm.bottom_radius = rng.randf_range(24, 40)
		cm.height = h
		cm.radial_segments = 7
		cone.mesh = cm
		cone.material_override = rock_mat
		cone.position = Vector3(cos(a) * dist, h * 0.5 - 2.0, sin(a) * dist)
		cone.rotation.y = rng.randf_range(0, TAU)
		add_child(cone)
		var cap := MeshInstance3D.new()
		var cap_mesh := CylinderMesh.new()
		cap_mesh.top_radius = cm.top_radius * 0.55
		cap_mesh.bottom_radius = cm.top_radius + (cm.bottom_radius - cm.top_radius) * 0.24
		cap_mesh.height = h * 0.24
		cap_mesh.radial_segments = 7
		cap.mesh = cap_mesh
		cap.material_override = color_material(Color(0.96, 0.98, 1.0), 0.6)
		cap.position = cone.position + Vector3(0, h * 0.5 - h * 0.12, 0)
		cap.rotation.y = cone.rotation.y
		add_child(cap)
	# zone wall
	zone_mesh = MeshInstance3D.new()
	var zm := CylinderMesh.new()
	zm.top_radius = 1.0
	zm.bottom_radius = 1.0
	zm.height = 60.0
	zm.radial_segments = 72
	zone_mesh.mesh = zm
	var zmat := StandardMaterial3D.new()
	zmat.albedo_color = Color(0.35, 0.65, 1.0, 0.20)
	zmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	zmat.no_depth_test = false
	zone_mesh.material_override = zmat
	zone_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone_mesh.position.y = 30.0
	add_child(zone_mesh)

func _build_places() -> void:
	# military camp NW
	var camp := Vector3(-118, 0, -118)
	for i in range(5):
		spawn_model("survival", "tent", camp + Vector3(-12 + i * 6, 0, -8), 0.4, 3.4, Vector3(2.8, 1.9, 2.8))
	for i in range(6):
		spawn_model("survival", "fence-fortified", camp + Vector3(-15 + i * 6, 0, 12), 0.0, 3.2, Vector3(2.8, 1.6, 0.4))
		spawn_model("survival", "box-large", camp + Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-2, 8)),
			rng.randf_range(0, TAU), 4.4, Vector3(1.5, 1.5, 1.5))
	_watchtower(camp + Vector3(14, 0, -12))
	building_rects.append({"x": camp.x, "z": camp.z, "w": 34.0, "d": 26.0})
	# farm SE: barn + hay bales + fences
	var farm := Vector3(118, 0, 112)
	_enterable_building(farm, -0.6, "planks037a", Color(1.05, 0.8, 0.7))
	for i in range(7):
		var hay := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.85
		hm.bottom_radius = 0.85
		hm.height = 1.3
		hay.mesh = hm
		hay.material_override = tex_material("ground111", 1.2, Color(1.15, 1.0, 0.6))
		hay.position = farm + Vector3(rng.randf_range(-16, 16), 0.85, rng.randf_range(-14, 14))
		hay.rotation.z = PI * 0.5
		hay.rotation.y = rng.randf_range(0, TAU)
		add_child(hay)
	for i in range(5):
		spawn_model("suburban", "fence", farm + Vector3(-14 + i * 7, 0, 16), 0.0, 3.4, Vector3(3.4, 1.2, 0.3))
	# gas station E on ring road
	var gas := Vector3(104, 0, -24)
	var canopy_mat := color_material(Color(0.92, 0.5, 0.14), 0.5)
	add_box(self, gas + Vector3(0, 4.6, 0), Vector3(14, 0.5, 10), canopy_mat, 0, true)
	add_box(self, gas + Vector3(0, 5.05, 0), Vector3(14.4, 0.45, 10.4),
		color_material(Color(0.95, 0.95, 0.95), 0.5))
	for dx in [-6.0, 6.0]:
		for dz in [-4.0, 4.0]:
			add_box(self, gas + Vector3(dx, 2.3, dz), Vector3(0.45, 4.6, 0.45),
				color_material(Color(0.75, 0.78, 0.82), 0.4, 0.0), 0, true)
	for i in range(3):
		add_box(self, gas + Vector3(-4 + i * 4, 0.8, 0), Vector3(0.9, 1.6, 0.6),
			color_material(Color(0.85, 0.2, 0.18), 0.45), 0, true)
		add_box(self, gas + Vector3(-4 + i * 4, 1.25, 0.32), Vector3(0.6, 0.5, 0.05),
			color_material(Color(0.15, 0.2, 0.28), 0.3, 0.6))
	add_box(self, gas + Vector3(10, 3.4, -6), Vector3(0.4, 6.8, 0.4),
		color_material(Color(0.7, 0.72, 0.75), 0.4), 0, true)
	add_box(self, gas + Vector3(10, 7.0, -6), Vector3(3.4, 1.8, 0.3), canopy_mat, 0, true)
	_enterable_building(gas + Vector3(-14, 0, 4), PI * 0.5, "concrete034", Color(0.95, 0.95, 0.9))
	building_rects.append({"x": gas.x, "z": gas.z, "w": 15.0, "d": 11.0})
	# school block W + hospital block S (commercial clusters)
	for i in range(3):
		var p := Vector3(-104 + i * 13, 0, 28)
		var sc := rng.randf_range(9.5, 11.5)
		spawn_model("commercial", "building-" + "abc"[i], p, PI, sc, Vector3(0.88 * sc, 1.29 * sc, 0.94 * sc))
		building_rects.append({"x": p.x, "z": p.z, "w": 0.9 * sc, "d": 0.95 * sc})
	for i in range(3):
		var p := Vector3(30 + i * 13, 0, 104)
		var sc := rng.randf_range(9.5, 11.5)
		spawn_model("commercial", "building-" + "klm"[i], p, 0.0, sc, Vector3(0.88 * sc, 1.29 * sc, 0.94 * sc))
		building_rects.append({"x": p.x, "z": p.z, "w": 0.9 * sc, "d": 0.95 * sc})

func _watchtower(pos: Vector3) -> void:
	var wood := tex_material("planks037a", 1.4)
	for dx in [-1.6, 1.6]:
		for dz in [-1.6, 1.6]:
			add_box(self, pos + Vector3(dx, 2.6, dz), Vector3(0.35, 5.2, 0.35), wood, 0, true)
	add_box(self, pos + Vector3(0, 5.3, 0), Vector3(4.4, 0.3, 4.4), wood, 0, true)
	add_box(self, pos + Vector3(0, 6.0, 2.1), Vector3(4.4, 1.1, 0.25), wood, 0, true)
	add_box(self, pos + Vector3(0, 6.0, -2.1), Vector3(4.4, 1.1, 0.25), wood, 0, true)
	add_box(self, pos + Vector3(2.1, 6.0, 0), Vector3(0.25, 1.1, 4.4), wood, 0, true)
	add_box(self, pos + Vector3(-2.1, 6.0, 0), Vector3(0.25, 1.1, 4.4), wood, 0, true)
	add_box(self, pos + Vector3(0, 7.6, 0), Vector3(5.2, 0.25, 5.2),
		tex_material("roofingtiles013a", 2.4), 0, true)

func _spawn_vehicle(model_name: String, pos: Vector3, yaw: float) -> void:
	var body := CharacterBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 1
	body.floor_snap_length = 0.5
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.2, 1.5, 3.9)
	cs.shape = shape
	cs.position.y = 0.85
	body.add_child(cs)
	body.position = pos
	body.rotation.y = yaw
	add_child(body)
	var model := spawn_model("car", model_name, Vector3(0, 0.42, 0), 0.0, 1.55, Vector3.ZERO, body)
	var wheels: Array = []
	if model:
		for wname in ["wheel-front-left", "wheel-front-right", "wheel-back-left", "wheel-back-right"]:
			var w := model.find_child(wname, true, false) as Node3D
			if w:
				wheels.append(w)
	vehicles.append({"body": body, "model": model, "wheels": wheels, "yaw": yaw, "hp": 220.0})

func _set_visibility_range(node: Node, dist: float) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).visibility_range_end = dist
	for c in node.get_children():
		_set_visibility_range(c, dist)

func _scatter_pos(min_road_dist: float) -> Vector3:
	for attempt in range(8):
		var p := Vector3(rng.randf_range(-142, 142), 0, rng.randf_range(-142, 142))
		if abs(p.x) < min_road_dist or abs(p.z) < min_road_dist:
			continue
		if Vector2(p.x, p.z).distance_to(Vector2(-82, 78)) < 15.0:
			continue
		var inside := false
		for b in building_rects:
			if abs(p.x - b.x) < b.w * 0.5 + 2.5 and abs(p.z - b.z) < b.d * 0.5 + 2.5:
				inside = true
				break
		if inside:
			continue
		return p
	return Vector3.INF

func _enterable_building(center: Vector3, yaw: float, tex: String, tint: Color) -> void:
	var root := Node3D.new()
	root.position = center
	root.rotation.y = yaw
	add_child(root)
	var wall_mat := tex_material(tex, 2.2, tint)
	var trim_mat := tex_material("concrete034", 1.6, Color(0.9, 0.9, 0.9))
	var roof_mat := tex_material("roofingtiles013a", 3.0, Color(0.95, 0.9, 0.88))
	var W := 11.0
	var D := 9.0
	var H := 3.4
	var T := 0.35
	# floor + roof slab + parapet
	add_box(root, Vector3(0, 0.09, 0), Vector3(W, 0.18, D), tex_material("planks037a", 3.0), 0, true)
	add_box(root, Vector3(0, H + 0.15, 0), Vector3(W + 0.7, 0.3, D + 0.7), roof_mat, 0, true)
	add_box(root, Vector3(0, H + 0.55, D * 0.5 + 0.2), Vector3(W + 0.7, 0.55, 0.3), wall_mat)
	add_box(root, Vector3(0, H + 0.55, -D * 0.5 - 0.2), Vector3(W + 0.7, 0.55, 0.3), wall_mat)
	add_box(root, Vector3(W * 0.5 + 0.2, H + 0.55, 0), Vector3(0.3, 0.55, D + 0.7), wall_mat)
	add_box(root, Vector3(-W * 0.5 - 0.2, H + 0.55, 0), Vector3(0.3, 0.55, D + 0.7), wall_mat)
	# front wall with door gap (z = +D/2), windows as dark insets
	var seg := (W - 1.5) * 0.5
	add_box(root, Vector3(-(0.75 + seg * 0.5), H * 0.5, D * 0.5), Vector3(seg, H, T), wall_mat, 0, true)
	add_box(root, Vector3(0.75 + seg * 0.5, H * 0.5, D * 0.5), Vector3(seg, H, T), wall_mat, 0, true)
	add_box(root, Vector3(0, 2.55 + (H - 2.55) * 0.5, D * 0.5), Vector3(1.5, H - 2.55, T), wall_mat, 0, true)
	# back + side walls
	add_box(root, Vector3(0, H * 0.5, -D * 0.5), Vector3(W, H, T), wall_mat, 0, true)
	add_box(root, Vector3(-W * 0.5, H * 0.5, 0), Vector3(T, H, D), wall_mat, 0, true)
	add_box(root, Vector3(W * 0.5, H * 0.5, 0), Vector3(T, H, D), wall_mat, 0, true)
	# window glass insets + frames
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.35, 0.55, 0.7, 0.55)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.7
	glass.roughness = 0.15
	for wx in [-3.4, 3.4]:
		add_box(root, Vector3(wx, 1.9, D * 0.5 + 0.05), Vector3(1.7, 1.3, 0.1), glass)
		add_box(root, Vector3(wx, 2.62, D * 0.5 + 0.06), Vector3(1.9, 0.14, 0.12), trim_mat)
		add_box(root, Vector3(wx, 1.18, D * 0.5 + 0.06), Vector3(1.9, 0.14, 0.12), trim_mat)
	for wx in [-2.6, 2.6]:
		add_box(root, Vector3(wx, 1.9, -D * 0.5 - 0.05), Vector3(1.7, 1.3, 0.1), glass)
	# interior: counter, crates, shelf
	add_box(root, Vector3(-3.2, 0.55, -2.6), Vector3(3.4, 1.1, 0.9), tex_material("planks037a", 1.4), 0, true)
	add_box(root, Vector3(3.6, 0.5, -3.2), Vector3(1.0, 1.0, 1.0), tex_material("planks037a", 0.8), 0.4, true)
	add_box(root, Vector3(3.6, 1.45, -3.2), Vector3(0.8, 0.8, 0.8), tex_material("metal063", 0.8), 0.15, true)
	add_box(root, Vector3(-4.4, 0.9, 2.8), Vector3(0.5, 1.8, 2.6), tex_material("metal063", 1.2), 0, true)
	# awning over door + step
	var awning := add_box(root, Vector3(0, 2.85, D * 0.5 + 0.85), Vector3(3.2, 0.1, 1.8),
		color_material(Color(0.72, 0.25, 0.2), 0.8))
	awning.rotation.x = 0.32
	add_box(root, Vector3(0, 0.09, D * 0.5 + 0.8), Vector3(2.6, 0.18, 1.6), trim_mat, 0, true)
	building_rects.append({"x": center.x, "z": center.z, "w": W, "d": D})

# ------------------------------------------------------------------ fx/audio
func _build_fx_pools() -> void:
	muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color(1.0, 0.72, 0.35)
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 7.0
	add_child(muzzle_light)
	explosion_light = OmniLight3D.new()
	explosion_light.light_color = Color(1.0, 0.55, 0.25)
	explosion_light.light_energy = 0.0
	explosion_light.omni_range = 18.0
	add_child(explosion_light)
	for i in range(28):
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.022, 0.022, 1.0)
		mi.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.85, 0.45, 0.9)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.8, 0.4)
		mat.emission_energy_multiplier = 2.2
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		fx_root.add_child(mi)
		tracer_pool.append({"node": mi, "t": 0.0})
	for i in range(14):
		var particles := GPUParticles3D.new()
		particles.amount = 22
		particles.lifetime = 0.55
		particles.one_shot = true
		particles.explosiveness = 0.92
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 55.0
		pm.initial_velocity_min = 1.6
		pm.initial_velocity_max = 4.2
		pm.gravity = Vector3(0, -7, 0)
		pm.scale_min = 0.5
		pm.scale_max = 1.1
		particles.process_material = pm
		var quad := QuadMesh.new()
		quad.size = Vector2(0.09, 0.09)
		var qmat := StandardMaterial3D.new()
		qmat.albedo_color = Color(0.85, 0.78, 0.62)
		qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		quad.material = qmat
		particles.draw_pass_1 = quad
		particles.emitting = false
		fx_root.add_child(particles)
		particle_pool.append(particles)
	for i in range(24):
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.012
		cyl.bottom_radius = 0.012
		cyl.height = 0.045
		mi.mesh = cyl
		mi.material_override = color_material(Color(0.85, 0.65, 0.25), 0.35)
		mi.visible = false
		fx_root.add_child(mi)
		casing_pool.append({"node": mi, "t": 0.0, "vel": Vector3.ZERO, "spin": Vector3.ZERO})

func spawn_tracer(from_pos: Vector3, to_pos: Vector3) -> void:
	for entry in tracer_pool:
		if entry.t <= 0.0:
			var node: MeshInstance3D = entry.node
			var mid := (from_pos + to_pos) * 0.5
			node.global_position = mid
			node.look_at(to_pos, Vector3.UP)
			node.scale = Vector3(1, 1, max(from_pos.distance_to(to_pos), 0.1))
			node.visible = true
			entry.t = 0.07
			return

func spawn_impact(pos: Vector3, color: Color) -> void:
	for particles in particle_pool:
		if not particles.emitting:
			particles.global_position = pos
			var quad := particles.draw_pass_1 as QuadMesh
			(quad.material as StandardMaterial3D).albedo_color = color
			particles.restart()
			return

func spawn_casing(pos: Vector3, right: Vector3) -> void:
	for entry in casing_pool:
		if entry.t <= 0.0:
			var node: MeshInstance3D = entry.node
			node.global_position = pos
			node.visible = true
			entry.t = 0.85
			entry.vel = right * rng.randf_range(1.2, 1.9) + Vector3.UP * rng.randf_range(1.6, 2.4)
			entry.spin = Vector3(rng.randf_range(-14, 14), rng.randf_range(-14, 14), 0)
			return

func _build_audio() -> void:
	for i in range(10):
		var p := AudioStreamPlayer.new()
		add_child(p)
		audio_pool.append(p)
	for i in range(14):
		var p := AudioStreamPlayer3D.new()
		p.max_distance = 130.0
		p.unit_size = 3.2
		add_child(p)
		audio3d_pool.append(p)
	engine_player = AudioStreamPlayer.new()
	var engine_stream := _load_sound("engine") as AudioStreamWAV
	if engine_stream:
		engine_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		engine_stream.loop_end = engine_stream.data.size() / 2
	engine_player.stream = engine_stream
	engine_player.volume_db = -16.0
	add_child(engine_player)
	var wind := AudioStreamPlayer.new()
	wind.stream = _load_sound("wind")
	wind.volume_db = -26.0
	add_child(wind)
	if sound_on:
		wind.play()

func _load_sound(sound_name: String) -> AudioStream:
	if not sound_cache.has(sound_name):
		sound_cache[sound_name] = load("res://assets/sounds/%s.wav" % sound_name)
	return sound_cache[sound_name]

func play_sound(sound_name: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if not sound_on:
		return
	for p in audio_pool:
		if not p.playing:
			p.stream = _load_sound(sound_name)
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return

func play_sound_3d(sound_name: String, pos: Vector3, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if not sound_on:
		return
	for p in audio3d_pool:
		if not p.playing:
			p.global_position = pos
			p.stream = _load_sound(sound_name)
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return

func on_footstep(fighter: CharacterBody3D) -> void:
	if fighter.is_player:
		play_sound("step", -19.0, rng.randf_range(0.9, 1.12))
	elif player and fighter.global_position.distance_to(player.global_position) < 26.0:
		play_sound_3d("step", fighter.global_position, -13.0, rng.randf_range(0.9, 1.12))

func on_player_healed() -> void:
	play_sound("heal", -6.0)
	show_banner(t("تم العلاج", "Healed"), 1.4)

func show_banner(text: String, dur: float = 2.4) -> void:
	banner = text
	banner_t = dur

func add_feed(text: String) -> void:
	feed.push_front({"text": text, "t": 5.0})
	if feed.size() > 5:
		feed.pop_back()

# ------------------------------------------------------------------ match
func _clear_match() -> void:
	for f in fighters:
		if is_instance_valid(f):
			f.queue_free()
	fighters.clear()
	player = null
	for l in loots:
		if is_instance_valid(l.node):
			l.node.queue_free()
	loots.clear()
	for pr in projectiles:
		if is_instance_valid(pr.node):
			pr.node.queue_free()
	projectiles.clear()
	feed.clear()

func _reset_menu_preview() -> void:
	_clear_match()
	state = State.MENU
	player = _spawn_fighter(true, t("أنت", "You"), Vector3(0, 0.1, 20), PI, TINTS[0])
	player.aiming = true
	player.slot_weapon[0] = 2
	player.update_weapon_visibility()
	player.play_anim("Idle_Shoot", 0.1)
	zone_r = 0.0
	zone_mesh.visible = false

func _spawn_fighter(is_player_f: bool, fighter_name: String, pos: Vector3,
		yaw: float, tint: Color) -> CharacterBody3D:
	var f: CharacterBody3D = FighterScript.new()
	fighters_root.add_child(f)
	f.global_position = pos
	f.face_yaw = yaw
	f.rotation.y = yaw
	f.setup(self, is_player_f, fighter_name, tint, SOLDIER)
	f.wp = pos
	fighters.append(f)
	return f

func start_match() -> void:
	_clear_match()
	state = State.PLAYING
	match_time = 0.0
	match_over = false
	placement = 0
	result_delay = 0.0
	firing = false
	aiming = false
	crouch_toggle = false
	prone_toggle = false
	lean = 0.0
	frags = 1
	smokes = 1
	airdrop_timer = 75.0
	for ad in airdrops:
		if is_instance_valid(ad.node):
			ad.node.queue_free()
	airdrops.clear()
	first_person = false
	zone_center = Vector2.ZERO
	zone_r = 215.0
	zone_phase = 0
	zone_timer = ZONE_WAIT[0]
	zone_shrinking = false
	zone_warned = false
	zone_mesh.visible = true
	_update_zone_mesh()
	var spawn := Vector3(0, 0.1, 52)
	player = _spawn_fighter(true, t("أنت", "You"), Vector3(0, 85, 95), PI, TINTS[0])
	player.medkits = 1
	player.bandages = 2
	cam_yaw = PI
	cam_pitch = 0.42
	dropping = true
	_make_parachute()
	if autotest:
		dropping = false
		player.global_position = spawn
		if parachute:
			parachute.visible = false
	for i in range(TOTAL - 1):
		var pos := _bot_spawn(spawn)
		var bot := _spawn_fighter(false, BOT_NAMES[i], pos, rng.randf_range(0, TAU),
			TINTS[(i + 1) % TINTS.size()])
		var roll := rng.randf()
		bot.slot_weapon[0] = 2 if roll < 0.45 else (1 if roll < 0.75 else (4 if roll < 0.9 else 0))
		bot.slot_mag[0] = int(WEAPONS[bot.slot_weapon[0]].mag)
		bot.slot_reserve[0] = 240
		bot.armor = rng.randf_range(0, 45)
		bot.update_weapon_visibility()
	_spawn_loot()
	matches_played += 1
	save_settings()
	play_sound("start", -4.0)
	show_banner(t("انزل بالمظلة ووجّه بالعصا!", "Parachute in — steer with the stick!"), 3.2)
	if hud:
		hud.refresh()

func _bot_spawn(player_spawn: Vector3) -> Vector3:
	for attempt in range(24):
		var p := Vector3(rng.randf_range(-135, 135), 0.1, rng.randf_range(-135, 135))
		if p.distance_to(player_spawn) < 34.0:
			continue
		var inside := false
		for b in building_rects:
			if abs(p.x - b.x) < b.w * 0.5 + 1.5 and abs(p.z - b.z) < b.d * 0.5 + 1.5:
				inside = true
				break
		if not inside:
			return p
	return Vector3(80, 0.1, -80)

func alive_count() -> int:
	var n := 0
	for f in fighters:
		if f.alive:
			n += 1
	return n

func mag_capacity(fighter: CharacterBody3D, slot: int) -> int:
	var w: int = fighter.slot_weapon[slot]
	if w < 0:
		return 0
	var cap := int(WEAPONS[w].mag)
	if fighter.slot_attach[slot].has("extmag"):
		cap = int(round(cap * 1.6))
	return cap

func attach_name(idx: int) -> String:
	return ATTACHMENTS[idx].ar if arabic else ATTACHMENTS[idx].en

func player_attach_text() -> String:
	if player == null:
		return ""
	var parts: Array = []
	for key in player.slot_attach[player.cur_slot].keys():
		var idx: int = player.slot_attach[player.cur_slot][key]
		parts.append(ATTACHMENTS[idx].icon + " " + attach_name(idx))
	return "   ".join(parts)

func _spawn_loot() -> void:
	_add_loot("weapon", 2, Vector3(2.5, 0, 47))
	_add_loot("armor", 0, Vector3(-2.5, 0, 48))
	_add_loot("medkit", 0, Vector3(0, 0, 44))
	_add_loot("attach", 0, Vector3(4.5, 0, 50))
	_add_loot("attach", 3, Vector3(-4.5, 0, 50))
	_add_loot("weapon", 3, Vector3(-118, 0, -104))
	_add_loot("attach", 1, Vector3(-112, 0, -112))
	_add_loot("armor", 0, Vector3(118, 0, 104))
	_add_loot("attach", 2, Vector3(104, 0, -18))
	var spots: Array = []
	for b in building_rects:
		spots.append(Vector3(b.x + rng.randf_range(-3, 3), 0, b.z + rng.randf_range(-3, 3)))
	for i in range(70):
		var p := _scatter_pos(4.5)
		if p != Vector3.INF:
			spots.append(p)
	spots.shuffle()
	var kinds := ["weapon", "weapon", "attach", "medkit", "bandage", "armor", "ammo", "attach", "ammo", "weapon"]
	for i in range(min(spots.size(), 92)):
		var kind: String = kinds[i % kinds.size()]
		var w: int = [1, 2, 2, 4, 3, 5, 0][rng.randi() % 7] if kind == "weapon" else (rng.randi() % 5 if kind == "attach" else 0)
		_add_loot(kind, w, spots[i])

func _add_loot(kind: String, weapon_idx: int, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos + Vector3(0, 0.55, 0)
	loot_root.add_child(root)
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.42
	ring_mesh.outer_radius = 0.52
	ring.mesh = ring_mesh
	ring.material_override = color_material(Color(1.0, 0.8, 0.3), 0.4, 1.4)
	ring.rotation.x = PI * 0.5
	ring.position.y = -0.42
	root.add_child(ring)
	var label := Label3D.new()
	label.font_size = 72
	label.pixel_size = 0.0035
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 12
	label.position.y = 0.62
	root.add_child(label)
	match kind:
		"weapon":
			label.text = WEAPONS[weapon_idx].ar if arabic else WEAPONS[weapon_idx].en
			label.modulate = Color(1.0, 0.85, 0.4)
			var gun := _make_loot_gun(weapon_idx)
			root.add_child(gun)
		"medkit":
			label.text = t("حقيبة علاج", "Medkit")
			label.modulate = Color(0.5, 1.0, 0.6)
			add_box(root, Vector3.ZERO, Vector3(0.55, 0.4, 0.55), color_material(Color(0.95, 0.95, 0.95), 0.6))
			add_box(root, Vector3(0, 0.02, 0.29), Vector3(0.34, 0.11, 0.03), color_material(Color(0.85, 0.15, 0.15), 0.6, 0.4))
			add_box(root, Vector3(0, 0.02, 0.29), Vector3(0.11, 0.34, 0.03), color_material(Color(0.85, 0.15, 0.15), 0.6, 0.4))
		"bandage":
			label.text = t("ضمادة", "Bandage")
			label.modulate = Color(0.8, 1.0, 0.85)
			var cyl := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.2
			cm.bottom_radius = 0.2
			cm.height = 0.3
			cyl.mesh = cm
			cyl.material_override = color_material(Color(0.92, 0.88, 0.8), 0.8)
			root.add_child(cyl)
		"armor":
			label.text = t("درع", "Armor")
			label.modulate = Color(0.5, 0.85, 1.0)
			add_box(root, Vector3.ZERO, Vector3(0.55, 0.68, 0.3), tex_material("metal063", 0.7, Color(0.55, 0.75, 0.9)))
			add_box(root, Vector3(0, 0.1, 0.17), Vector3(0.4, 0.4, 0.05), color_material(Color(0.2, 0.45, 0.65), 0.5, 0.3))
		"attach":
			label.text = attach_name(weapon_idx)
			label.modulate = Color(0.75, 0.65, 1.0)
			var tube := MeshInstance3D.new()
			var tm := CylinderMesh.new()
			tm.top_radius = 0.11
			tm.bottom_radius = 0.13
			tm.height = 0.55
			tube.mesh = tm
			tube.material_override = color_material(Color(0.16, 0.17, 0.2), 0.35, 0.5)
			tube.rotation.z = PI * 0.5
			root.add_child(tube)
			add_box(root, Vector3(0, 0.16, 0), Vector3(0.16, 0.14, 0.16),
				color_material(Color(0.45, 0.35, 0.85), 0.4, 0.8))
		"ammo":
			label.text = t("ذخيرة", "Ammo")
			label.modulate = Color(1.0, 0.9, 0.55)
			add_box(root, Vector3.ZERO, Vector3(0.5, 0.32, 0.36), color_material(Color(0.32, 0.4, 0.22), 0.7))
			add_box(root, Vector3(0, 0.2, 0), Vector3(0.54, 0.08, 0.4), color_material(Color(0.22, 0.28, 0.16), 0.7))
	loots.append({"node": root, "kind": kind, "weapon": weapon_idx, "taken": false,
		"phase": rng.randf_range(0, TAU), "base_y": root.position.y})

func _make_loot_gun(weapon_idx: int) -> Node3D:
	# duplicate the soldier's built-in weapon model as the loot visual (cached
	# template: instantiating a full soldier per loot caused a start hitch)
	if not loot_gun_cache.has(weapon_idx):
		var template: Node3D = SOLDIER.instantiate()
		var node_name: String = FighterScript.WEAPON_NODES[weapon_idx]
		var src := template.find_child(node_name, true, false) as Node3D
		var cached: Node3D = null
		if src:
			cached = src.duplicate(true) as Node3D
			cached.transform = Transform3D.IDENTITY
			cached.visible = true
		template.queue_free()
		loot_gun_cache[weapon_idx] = cached
	var template_gun: Node3D = loot_gun_cache[weapon_idx]
	if template_gun == null:
		return Node3D.new()
	var gun := template_gun.duplicate(true) as Node3D
	gun.scale = Vector3.ONE * 1.5
	gun.rotation.y = 0.6
	return gun

func nearest_loot() -> Dictionary:
	if player == null or not player.alive:
		return {}
	var best := {}
	var best_d := 3.0
	for l in loots:
		if l.taken:
			continue
		var d: float = player.global_position.distance_to(l.node.global_position)
		if d < best_d:
			best_d = d
			best = l
	return best

func loot_label(l: Dictionary) -> String:
	match l.kind:
		"weapon":
			return WEAPONS[l.weapon].ar if arabic else WEAPONS[l.weapon].en
		"medkit":
			return t("حقيبة علاج", "Medkit")
		"bandage":
			return t("ضمادة", "Bandage")
		"armor":
			return t("درع", "Armor")
		"ammo":
			return t("ذخيرة", "Ammo")
		"attach":
			return attach_name(l.weapon)
	return ""

func pickup_nearest() -> void:
	var l := nearest_loot()
	if l.is_empty() or state != State.PLAYING:
		return
	l.taken = true
	l.node.queue_free()
	play_sound("pickup", -5.0)
	match l.kind:
		"weapon":
			var w: int = l.weapon
			var slot: int = 1 if player.slot_weapon[1] == -1 else player.cur_slot
			if player.slot_weapon[0] == w or player.slot_weapon[1] == w:
				slot = 0 if player.slot_weapon[0] == w else 1
			player.slot_weapon[slot] = w
			player.slot_mag[slot] = int(WEAPONS[w].mag)
			player.slot_reserve[slot] += int(WEAPONS[w].mag) * 3
			player.cur_slot = slot
			player.switch_t = 0.35
			player.update_weapon_visibility()
			show_banner(loot_label(l), 1.6)
		"medkit":
			player.medkits += 1
			show_banner(t("حقيبة علاج +1", "Medkit +1"), 1.4)
		"bandage":
			player.bandages += 2
			show_banner(t("ضمادات +2", "Bandages +2"), 1.4)
		"armor":
			player.armor = 100.0
			show_banner(t("درع كامل!", "Full armor!"), 1.4)
		"attach":
			var idx: int = l.weapon
			var keys := ["scope", "scope", "silencer", "extmag", "grip"]
			player.slot_attach[player.cur_slot][keys[idx]] = idx
			if keys[idx] == "extmag":
				player.slot_mag[player.cur_slot] = mag_capacity(player, player.cur_slot)
			show_banner(t("ركّبت ", "Attached ") + attach_name(idx) + t(" على سلاحك", " to your weapon"), 1.8)
		"ammo":
			for s in range(2):
				if player.slot_weapon[s] >= 0:
					player.slot_reserve[s] += int(WEAPONS[player.slot_weapon[s]].mag) * 2
			show_banner(t("ذخيرة إضافية", "Extra ammo"), 1.4)

# ------------------------------------------------------------------ combat
func camera_forward() -> Vector3:
	return -camera.global_transform.basis.z

func try_fire(fighter: CharacterBody3D, origin: Vector3, dir: Vector3, dmg_scale: float) -> void:
	var w: int = fighter.weapon()
	if w < 0 or not fighter.alive:
		return
	var def: Dictionary = WEAPONS[w]
	if fighter.fire_cd > 0.0 or fighter.reload_t > 0.0 or fighter.switch_t > 0.0 or fighter.heal_t > 0.0:
		return
	if fighter.slot_mag[fighter.cur_slot] <= 0:
		if fighter.is_player:
			play_sound("empty", -8.0)
			start_reload(fighter)
		else:
			start_reload(fighter)
		fighter.fire_cd = 0.35
		return
	fighter.slot_mag[fighter.cur_slot] -= 1
	fighter.fire_cd = float(def.interval)
	fighter.firing_now = true
	fighter.last_shot_at = match_time
	var attach: Dictionary = fighter.slot_attach[fighter.cur_slot]
	fighter.last_shot_silenced = attach.has("silencer")
	var muzzle: Vector3 = fighter.muzzle_pos()
	var grip_factor := 0.55 if attach.has("grip") else 1.0
	if fighter.is_player:
		play_sound(def.sound, -17.0 if attach.has("silencer") else -3.0,
			rng.randf_range(0.96, 1.04) * (0.82 if attach.has("silencer") else 1.0))
		shake = min(shake + float(def.recoil) * 14.0 * grip_factor, 0.55)
		cam_pitch = clamp(cam_pitch + float(def.recoil) * grip_factor * (0.55 if aiming else 1.0), -0.55, 1.05)
		cam_yaw += rng.randf_range(-1, 1) * float(def.recoil) * 0.35
	else:
		play_sound_3d(def.sound, muzzle, -16.0 if attach.has("silencer") else -2.0,
			rng.randf_range(0.94, 1.05) * (0.82 if attach.has("silencer") else 1.0))
	muzzle_light.global_position = muzzle
	muzzle_light.light_energy = 0.7 if attach.has("silencer") else 2.6
	spawn_impact(muzzle, Color(1.0, 0.75, 0.35))
	var right := fighter.global_transform.basis.x
	spawn_casing(muzzle - right * 0.05, right)
	if w == 5:
		_launch_grenade(fighter, muzzle, dir)
		return
	for pellet in range(int(def.pellets)):
		var spread := float(def.spread) * grip_factor
		if fighter.is_player:
			spread *= 0.35 if aiming else (1.5 if fighter.speed_now > 4.0 else 1.0)
			if crouch_toggle:
				spread *= 0.7
		var d := dir
		d = d.rotated(Vector3.UP, rng.randf_range(-spread, spread))
		var side := d.cross(Vector3.UP).normalized()
		if side.length() > 0.01:
			d = d.rotated(side, rng.randf_range(-spread, spread))
		_resolve_shot(fighter, origin, d.normalized(), def, dmg_scale, muzzle)

func _raycast(from_pos: Vector3, to_pos: Vector3, exclude: Array) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from_pos, to_pos, 3, exclude)
	query.collide_with_areas = false
	return get_world_3d().direct_space_state.intersect_ray(query)

func _resolve_shot(shooter: CharacterBody3D, origin: Vector3, dir: Vector3,
		def: Dictionary, dmg_scale: float, muzzle: Vector3) -> void:
	var end := origin + dir * float(def.range)
	var hit := _raycast(origin, end, [shooter.get_rid()])
	var hit_pos := end
	if not hit.is_empty():
		hit_pos = hit.position
	spawn_tracer(muzzle, hit_pos)
	if hit.is_empty():
		return
	var collider: Object = hit.collider
	if collider is CharacterBody3D and collider != shooter and collider.get_script() != null and collider.alive:
		var dist := origin.distance_to(hit_pos)
		var falloff := clampf(1.15 - dist / float(def.range) * 0.75, 0.35, 1.0)
		var headshot: bool = hit_pos.y > collider.global_position.y + 1.42
		var dmg := float(def.dmg) * falloff * dmg_scale * (1.9 if headshot else 1.0)
		spawn_impact(hit_pos, Color(0.85, 0.25, 0.2))
		damage_fighter(collider, dmg, shooter, headshot)
	else:
		spawn_impact(hit_pos, Color(0.85, 0.78, 0.62))

func _launch_grenade(shooter: CharacterBody3D, muzzle: Vector3, dir: Vector3) -> void:
	var node := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.18
	node.mesh = sphere
	node.material_override = color_material(Color(0.25, 0.3, 0.2), 0.5, 0.3)
	node.global_position = muzzle
	fx_root.add_child(node)
	projectiles.append({"node": node, "vel": dir * 34.0 + Vector3.UP * 3.5,
		"shooter": shooter, "t": 3.2})

func explode(pos: Vector3, shooter: CharacterBody3D) -> void:
	play_sound_3d("explosion", pos, 2.0)
	spawn_impact(pos + Vector3.UP * 0.4, Color(1.0, 0.55, 0.2))
	spawn_impact(pos + Vector3.UP * 0.9, Color(0.35, 0.33, 0.3))
	explosion_light.global_position = pos + Vector3.UP * 1.0
	explosion_light.light_energy = 5.0
	if player and player.alive:
		var d := player.global_position.distance_to(pos)
		if d < 26.0:
			shake = min(shake + (26.0 - d) / 26.0 * 0.8, 0.9)
	for f in fighters:
		if not f.alive:
			continue
		var d: float = f.global_position.distance_to(pos)
		if d < 6.5:
			var dmg := lerpf(85.0, 18.0, d / 6.5)
			damage_fighter(f, dmg, shooter, false)

func damage_fighter(victim: CharacterBody3D, dmg: float, attacker: CharacterBody3D,
		headshot: bool) -> void:
	if not victim.alive or match_over and victim == player:
		pass
	if not victim.alive:
		return
	var remaining := dmg
	if victim.armor > 0.0:
		var absorbed := minf(victim.armor, dmg * 0.55)
		victim.armor -= absorbed
		remaining -= absorbed
	victim.hp -= remaining
	victim.take_hit_flash()
	if attacker != null and attacker.is_player and victim != player:
		hitmarker_t = 0.22
		play_sound("headshot" if headshot else "hit", -9.0)
	if victim.is_player:
		play_sound("hurt", -7.0)
		shake = min(shake + 0.22, 0.7)
		if attacker != null and attacker != player:
			var to_attacker: Vector3 = attacker.global_position - player.global_position
			damage_dir_angle = wrapf(atan2(to_attacker.x, to_attacker.z) - cam_yaw + PI, -PI, PI)
			damage_dir_t = 1.1
	if victim.hp <= 0.0:
		kill_fighter(victim, attacker, headshot)

func kill_fighter(victim: CharacterBody3D, attacker: CharacterBody3D, headshot: bool) -> void:
	victim.die()
	if attacker != null and attacker != victim:
		attacker.kills += 1
		var weapon_name := ""
		if attacker.weapon() >= 0:
			weapon_name = WEAPONS[attacker.weapon()].ar if arabic else WEAPONS[attacker.weapon()].en
		var hs := t(" (رأس!)", " (headshot!)") if headshot else ""
		add_feed("%s ✕ %s  •  %s%s" % [attacker.display_name, victim.display_name, weapon_name, hs])
		if attacker.is_player:
			hitmarker_kill = 0.4
			play_sound("kill", -6.0)
	else:
		add_feed(t("%s خرج من المعركة", "%s is out") % victim.display_name)
	# drop loot where they fell
	_add_loot("bandage", 0, victim.global_position + Vector3(0.7, 0, 0.4))
	if victim.weapon() > 0:
		_add_loot("weapon", victim.weapon(), victim.global_position + Vector3(-0.7, 0, -0.4))
	if victim.is_player:
		placement = alive_count() + 1
		_finish_match(false)
	elif alive_count() == 1 and player != null and player.alive:
		placement = 1
		_finish_match(true)

func _finish_match(won: bool) -> void:
	if match_over:
		return
	match_over = true
	result_delay = 2.2 if won else 1.8
	if placement > 0 and (best_placement == 0 or placement < best_placement):
		best_placement = placement
	if player:
		best_kills = max(best_kills, player.kills)
	save_settings()
	play_sound("win" if won else "lose", -4.0)
	if won and player:
		player.play_anim("Victory" if player.anim and player.anim.has_animation("Victory") else "Wave", 0.2)

func start_reload(fighter: CharacterBody3D) -> void:
	var w: int = fighter.weapon()
	if w < 0 or fighter.reload_t > 0.0:
		return
	if fighter.slot_mag[fighter.cur_slot] >= mag_capacity(fighter, fighter.cur_slot):
		return
	if fighter.slot_reserve[fighter.cur_slot] <= 0:
		if fighter.is_player:
			show_banner(t("لا ذخيرة احتياطية!", "No reserve ammo!"), 1.4)
		return
	fighter.reload_t = float(WEAPONS[w].reload)
	if fighter.is_player:
		play_sound("reload", -8.0)

func finish_reload(fighter: CharacterBody3D) -> void:
	var w: int = fighter.weapon()
	if w < 0:
		return
	var need: int = mag_capacity(fighter, fighter.cur_slot) - fighter.slot_mag[fighter.cur_slot]
	var take: int = min(need, fighter.slot_reserve[fighter.cur_slot])
	fighter.slot_mag[fighter.cur_slot] += take
	fighter.slot_reserve[fighter.cur_slot] -= take
	if fighter.is_player:
		play_sound("reload_done", -8.0)

func switch_weapon() -> void:
	if player == null or not player.alive or state != State.PLAYING:
		return
	if player.slot_weapon[1] == -1:
		return
	player.cur_slot = 1 - player.cur_slot
	player.switch_t = 0.4
	player.reload_t = 0.0
	player.update_weapon_visibility()
	play_sound("switch", -8.0)

func use_heal() -> void:
	if player == null or not player.alive or state != State.PLAYING:
		return
	if player.heal_t > 0.0 or player.hp >= 99.0:
		return
	if player.medkits > 0 and player.hp < 65.0:
		player.medkits -= 1
		player.heal_t = 4.0
		player.heal_amount = 100.0
		show_banner(t("جارٍ استخدام حقيبة العلاج…", "Using medkit…"), 2.0)
	elif player.bandages > 0:
		player.bandages -= 1
		player.heal_t = 2.2
		player.heal_amount = 28.0
		show_banner(t("جارٍ التضميد…", "Bandaging…"), 1.6)
	elif player.medkits > 0:
		player.medkits -= 1
		player.heal_t = 4.0
		player.heal_amount = 100.0
	else:
		show_banner(t("لا علاج معك!", "No healing items!"), 1.4)

func toggle_camera() -> void:
	first_person = not first_person
	if player:
		player.set_first_person(first_person)
	play_sound("click", -10.0)
	show_banner(t("منظور الشخص الأول", "First person") if first_person
		else t("منظور الشخص الثالث", "Third person"), 1.2)

# ------------------------------------------------------------------ zone
func _update_zone(delta: float) -> void:
	if state != State.PLAYING:
		return
	if zone_shrinking:
		zone_shrink_t += delta
		var k := clampf(zone_shrink_t / zone_shrink_dur, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		zone_center = zone_from.lerp(zone_to, k)
		zone_r = lerpf(zone_from_r, zone_to_r, k)
		if k >= 1.0:
			zone_shrinking = false
			zone_phase = min(zone_phase + 1, ZONE_WAIT.size() - 1)
			zone_timer = ZONE_WAIT[zone_phase]
			zone_warned = false
	else:
		zone_timer -= delta
		if zone_timer <= 6.0 and not zone_warned and zone_phase < ZONE_RADIUS.size():
			zone_warned = true
			show_banner(t("المنطقة الآمنة ستتقلص!", "Safe zone shrinking soon!"), 2.6)
			play_sound("zone", -7.0)
		if zone_timer <= 0.0 and zone_phase < ZONE_RADIUS.size():
			zone_from = zone_center
			zone_from_r = zone_r
			zone_to_r = ZONE_RADIUS[zone_phase]
			var max_offset := maxf(zone_r - zone_to_r, 0.0) * 0.55
			var a := rng.randf_range(0, TAU)
			var off := rng.randf_range(0, max_offset)
			zone_to = zone_center + Vector2(cos(a), sin(a)) * off
			zone_to.x = clamp(zone_to.x, -80, 80)
			zone_to.y = clamp(zone_to.y, -80, 80)
			zone_shrink_dur = ZONE_SHRINK[zone_phase]
			zone_shrink_t = 0.0
			zone_shrinking = true
	_update_zone_mesh()
	# damage outside
	for f in fighters:
		if not f.alive:
			continue
		var d := Vector2(f.global_position.x, f.global_position.z).distance_to(zone_center)
		if d > zone_r:
			f.zone_tick += delta
			if f.zone_tick >= 0.5:
				f.zone_tick = 0.0
				var dps: float = ZONE_DPS[min(zone_phase, ZONE_DPS.size() - 1)]
				f.hp -= dps * 0.5
				if f.is_player:
					shake = min(shake + 0.08, 0.4)
				if f.hp <= 0.0:
					kill_fighter(f, null, false)
		else:
			f.zone_tick = 0.0

func _update_zone_mesh() -> void:
	if zone_mesh == null:
		return
	zone_mesh.visible = zone_r > 0.0
	zone_mesh.position = Vector3(zone_center.x, 30.0, zone_center.y)
	zone_mesh.scale = Vector3(zone_r, 1.0, zone_r)

func zone_status_text() -> String:
	if zone_shrinking:
		return t("الزون يتقلص!", "Zone shrinking!")
	if zone_phase >= ZONE_RADIUS.size():
		return t("الزون النهائي", "Final zone")
	var secs := int(ceil(max(zone_timer, 0.0)))
	return "%d:%02d" % [secs / 60, secs % 60]

func _make_parachute() -> void:
	if parachute and is_instance_valid(parachute):
		parachute.queue_free()
	parachute = Node3D.new()
	var canopy := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 3.4
	cm.height = 2.0
	cm.radial_segments = 24
	cm.rings = 8
	canopy.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.48, 0.14)
	mat.roughness = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	canopy.material_override = mat
	canopy.scale = Vector3(1.25, 0.55, 1.25)
	canopy.position.y = 3.6
	parachute.add_child(canopy)
	var stripe := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 3.42
	sm.height = 2.0
	sm.radial_segments = 24
	sm.rings = 8
	stripe.mesh = sm
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.95, 0.95, 0.95)
	stripe_mat.roughness = 0.8
	stripe_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	stripe.material_override = stripe_mat
	stripe.scale = Vector3(0.55, 0.56, 1.26)
	stripe.position.y = 3.62
	parachute.add_child(stripe)
	for a in [0.6, 2.2, 3.8, 5.4]:
		var line := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.015
		lm.bottom_radius = 0.015
		lm.height = 3.6
		line.mesh = lm
		line.material_override = color_material(Color(0.15, 0.15, 0.15), 0.9)
		line.position = Vector3(cos(a) * 1.9, 1.8, sin(a) * 1.9)
		line.rotation.z = cos(a) * 0.5
		line.rotation.x = -sin(a) * 0.5
		parachute.add_child(line)
	add_child(parachute)

func _update_drop(delta: float) -> void:
	var fwd := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	var right := Vector3(-cos(cam_yaw), 0, sin(cam_yaw))
	var wish := right * move_input.x + fwd * move_input.y
	if wish.length() > 1.0:
		wish = wish.normalized()
	var glide := wish * 13.0 + fwd * 4.0
	player.velocity = glide + Vector3.DOWN * 6.5
	player.move_and_slide()
	player.face_yaw = cam_yaw
	player.rotation.y = cam_yaw
	player.play_anim("Jump_Idle", 0.2)
	if parachute:
		parachute.global_position = player.global_position
		parachute.rotation.y = cam_yaw
		parachute.rotation.z = lerpf(parachute.rotation.z, -move_input.x * 0.35, delta * 4.0)
	if player.global_position.y <= 0.15 or player.is_on_floor():
		player.global_position.y = 0.1
		dropping = false
		if parachute:
			parachute.visible = false
		play_sound("land", -5.0)
		show_banner(t("هبطت! ابحث عن سلاح وكن آخر صامد", "Landed! Loot up and survive"), 2.6)

func throw_grenade(smoke: bool) -> void:
	if player == null or not player.alive or state != State.PLAYING or dropping:
		return
	if smoke and smokes <= 0:
		show_banner(t("لا قنابل دخان!", "No smoke grenades!"), 1.3)
		return
	if not smoke and frags <= 0:
		show_banner(t("لا قنابل متفجرة!", "No frag grenades!"), 1.3)
		return
	if smoke:
		smokes -= 1
	else:
		frags -= 1
	var node := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.11
	sphere.height = 0.22
	node.mesh = sphere
	node.material_override = color_material(
		Color(0.75, 0.78, 0.8) if smoke else Color(0.28, 0.36, 0.2), 0.5, 0.3)
	node.global_position = player.global_position + Vector3.UP * 1.6
	fx_root.add_child(node)
	var dir := camera_forward()
	projectiles.append({"node": node, "vel": dir * 21.0 + Vector3.UP * 6.5,
		"shooter": player, "t": 2.6, "smoke": smoke, "frag": not smoke})
	play_sound("switch", -6.0, 0.8)

func _make_smoke_cloud(pos: Vector3) -> void:
	play_sound_3d("zone", pos, -8.0, 0.6)
	for i in range(16):
		var puff := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rng.randf_range(1.2, 2.4)
		sm.height = sm.radius * 2.0
		puff.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.82, 0.84, 0.86, 0.42)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff.material_override = mat
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.position = pos + Vector3(rng.randf_range(-2.4, 2.4),
			rng.randf_range(0.4, 2.6), rng.randf_range(-2.4, 2.4))
		fx_root.add_child(puff)
		smoke_puffs.append({"node": puff, "t": rng.randf_range(9.0, 13.0)})

func _update_airdrops(delta: float) -> void:
	if state != State.PLAYING or match_over:
		return
	airdrop_timer -= delta
	if airdrop_timer <= 0.0:
		airdrop_timer = 170.0
		_spawn_airdrop()
	for ad in airdrops:
		if ad.landed or not is_instance_valid(ad.node):
			continue
		ad.node.global_position.y -= delta * 5.5
		ad.node.rotation.y += delta * 0.4
		if rng.randf() < 0.5:
			spawn_impact(ad.node.global_position + Vector3.UP * 0.6, Color(0.9, 0.25, 0.2))
		if ad.node.global_position.y <= 0.55:
			ad.node.global_position.y = 0.55
			ad.landed = true
			_add_loot("weapon", 3, ad.node.global_position + Vector3(1.6, 0, 0))
			_add_loot("attach", 1, ad.node.global_position + Vector3(-1.6, 0, 0))
			_add_loot("medkit", 0, ad.node.global_position + Vector3(0, 0, 1.6))
			_add_loot("armor", 0, ad.node.global_position + Vector3(0, 0, -1.6))
			show_banner(t("وصل الإسقاط الجوي! علامته بالخريطة", "Airdrop landed — marked on map"), 3.0)
			play_sound("pickup", -4.0, 0.7)

func _spawn_airdrop() -> void:
	var a := rng.randf_range(0, TAU)
	var dist := rng.randf_range(10, 55)
	var pos := Vector3(zone_center.x + cos(a) * dist, 70, zone_center.y + sin(a) * dist)
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	add_box(root, Vector3.ZERO, Vector3(1.5, 1.1, 1.5),
		tex_material("metal063", 0.8, Color(0.55, 0.62, 0.7)), 0, true)
	add_box(root, Vector3(0, 0.62, 0), Vector3(1.6, 0.16, 1.6),
		color_material(Color(0.85, 0.25, 0.2), 0.5, 0.7))
	var canopy := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 2.6
	cm.height = 1.6
	canopy.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.25, 0.2)
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	canopy.material_override = mat
	canopy.scale = Vector3(1.25, 0.55, 1.25)
	canopy.position.y = 3.4
	root.add_child(canopy)
	airdrops.append({"node": root, "landed": false})
	show_banner(t("إسقاط جوي قادم! شوف علامته بالخريطة", "Airdrop incoming — check the map"), 3.0)
	play_sound("zone", -5.0, 0.8)

func _update_sense(delta: float) -> void:
	sense_t -= delta
	if sense_t > 0.0 or player == null or not player.alive:
		return
	sense_t = 0.18
	nearest_enemy_dist = 999.0
	for f in fighters:
		if f.is_player or not f.alive:
			continue
		var d: float = player.global_position.distance_to(f.global_position)
		if d < nearest_enemy_dist:
			nearest_enemy_dist = d
			var to_enemy: Vector3 = f.global_position - player.global_position
			nearest_enemy_angle = wrapf(atan2(to_enemy.x, to_enemy.z) - cam_yaw, -PI, PI)
	if nearest_enemy_dist < 16.0 and state == State.PLAYING:
		heartbeat_t -= 0.18
		if heartbeat_t <= 0.0:
			heartbeat_t = clampf(nearest_enemy_dist / 16.0, 0.35, 1.0)
			play_sound("hit", -20.0 + (16.0 - nearest_enemy_dist), 0.45)

# ------------------------------------------------------------------ update
func apply_look(dx: float, dy: float) -> void:
	if state != State.PLAYING:
		return
	var k := 0.0042 * sensitivity * (0.55 if aiming else 1.0)
	cam_yaw -= dx * k
	cam_pitch += (dy * k) * (-1.0 if invert_y else 1.0)
	cam_pitch = clamp(cam_pitch, -0.55, 1.05)

func _physics_process(delta: float) -> void:
	if state == State.PLAYING:
		match_time += delta
		_update_player(delta)
		_update_bots(delta)
		_update_airdrops(delta)
		_update_sense(delta)
		_update_zone(delta)
		_update_projectiles(delta)
		if match_over:
			result_delay -= delta
			if result_delay <= 0.0:
				state = State.RESULT
				if hud:
					hud.refresh()
	elif state == State.MENU and player != null and is_instance_valid(player):
		player.face_yaw += delta * 0.25
		player.rotation.y = player.face_yaw
		player.play_anim("Idle_Shoot", 0.2)

func _update_player(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if not player.alive:
		if not in_vehicle.is_empty():
			exit_vehicle()
		player.move_fighter(delta, Vector3.ZERO, cam_yaw, 8.0)
		return
	if dropping:
		_update_drop(delta)
		return
	if not in_vehicle.is_empty():
		_drive_vehicle(delta)
		return
	player.aiming = aiming
	player.crouching = crouch_toggle or prone_toggle
	var speed := 7.4
	if prone_toggle:
		speed = 1.7
	elif aiming:
		speed = 3.4
	elif crouch_toggle:
		speed = 3.0
	elif sprinting and move_input.y > 0.3:
		speed = 9.6
	var fwd := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	var right := Vector3(-cos(cam_yaw), 0, sin(cam_yaw))
	var wish := (right * move_input.x + fwd * move_input.y)
	if wish.length() > 1.0:
		wish = wish.normalized()
	var desired: Vector3 = wish * speed * clampf(move_input.length(), 0.0, 1.0)
	var face := cam_yaw
	if wish.length() > 0.1 and not aiming and not firing:
		face = atan2(wish.x, wish.z)
	player.move_fighter(delta, desired, face, 14.0)
	if player.model:
		var target_tilt := -1.25 if prone_toggle else 0.0
		player.model.rotation.x = lerpf(player.model.rotation.x, target_tilt, delta * 7.0)
		player.model.position.y = lerpf(player.model.position.y,
			-0.62 if prone_toggle else -0.05, delta * 7.0)
		player.rotation.z = lerpf(player.rotation.z, lean * 0.32, delta * 8.0)
	player.firing_now = false
	var def: Dictionary = WEAPONS[player.weapon()]
	var want_fire := firing and (bool(def.auto) or not fire_was_down)
	if want_fire:
		var origin := camera.global_position
		var dir := camera_forward()
		try_fire(player, origin, dir, 1.0)
	fire_was_down = firing
	spread_ui = lerpf(spread_ui, float(def.spread) * (0.35 if aiming else 1.0) * 900.0, delta * 10.0)

func nearest_vehicle() -> Dictionary:
	if player == null or not player.alive:
		return {}
	var best := {}
	var best_d := 4.2
	for v in vehicles:
		var d: float = player.global_position.distance_to(v.body.global_position)
		if d < best_d:
			best_d = d
			best = v
	return best

func toggle_vehicle() -> void:
	if state != State.PLAYING or player == null or not player.alive:
		return
	if in_vehicle.is_empty():
		var v := nearest_vehicle()
		if v.is_empty():
			return
		in_vehicle = v
		vehicle_speed = 0.0
		player.visible = false
		player.capsule.disabled = true
		player.global_position = v.body.global_position
		cam_yaw = v.yaw
		firing = false
		aiming = false
		play_sound("switch", -6.0)
		if sound_on and engine_player:
			engine_player.pitch_scale = 0.8
			engine_player.play()
		show_banner(t("العصا: قيادة وتوجيه — انزل بالزر نفسه", "Stick drives & steers — same button to exit"), 2.2)
	else:
		exit_vehicle()

func exit_vehicle() -> void:
	if in_vehicle.is_empty():
		return
	var body: CharacterBody3D = in_vehicle.body
	var side := Vector3(-cos(in_vehicle.yaw), 0, sin(in_vehicle.yaw))
	player.global_position = body.global_position + side * 2.2 + Vector3.UP * 0.2
	player.visible = true
	player.capsule.disabled = false
	in_vehicle = {}
	vehicle_speed = 0.0
	if engine_player:
		engine_player.stop()
	play_sound("switch", -8.0)

func _drive_vehicle(delta: float) -> void:
	var body: CharacterBody3D = in_vehicle.body
	var throttle := move_input.y
	var steer := -move_input.x
	var max_fwd := 27.0
	if throttle > 0.05:
		vehicle_speed = minf(vehicle_speed + 15.0 * delta * throttle, max_fwd)
	elif throttle < -0.05:
		if vehicle_speed > 1.0:
			vehicle_speed = maxf(vehicle_speed - 30.0 * delta, 0.0)
		else:
			vehicle_speed = maxf(vehicle_speed + 10.0 * delta * throttle, -9.0)
	else:
		vehicle_speed = move_toward(vehicle_speed, 0.0, 7.0 * delta)
	if abs(vehicle_speed) > 0.4:
		var turn := steer * clampf(abs(vehicle_speed) / 9.0, 0.0, 1.0) * 1.55 * delta
		in_vehicle.yaw += turn * (1.0 if vehicle_speed > 0.0 else -1.0)
	body.rotation.y = in_vehicle.yaw
	var fwd := Vector3(sin(in_vehicle.yaw), 0, cos(in_vehicle.yaw))
	# car model nose faces +Z local in Kenney kit; drive along facing
	body.velocity = fwd * vehicle_speed + Vector3.DOWN * (2.0 if body.is_on_floor() else 18.0)
	body.move_and_slide()
	body.global_position.y = maxf(body.global_position.y, -0.1)
	body.global_position.x = clampf(body.global_position.x, -MAP_HALF, MAP_HALF)
	body.global_position.z = clampf(body.global_position.z, -MAP_HALF, MAP_HALF)
	if body.get_slide_collision_count() > 0 and abs(vehicle_speed) > 12.0:
		shake = min(shake + 0.35, 0.8)
		play_sound("hit", -6.0, 0.6)
		vehicle_speed *= 0.35
	for w in in_vehicle.wheels:
		if is_instance_valid(w):
			w.rotation.x += vehicle_speed * delta * 2.4
	player.global_position = body.global_position + Vector3.UP * 0.4
	cam_yaw = lerp_angle(cam_yaw, in_vehicle.yaw, clampf(delta * 2.2, 0.0, 1.0)) \
		if abs(vehicle_speed) > 3.0 else cam_yaw
	if engine_player and engine_player.playing:
		engine_player.pitch_scale = 0.8 + abs(vehicle_speed) / max_fwd * 1.1
	# run over bots
	if abs(vehicle_speed) > 6.0:
		for f in fighters:
			if f.is_player or not f.alive:
				continue
			if f.global_position.distance_to(body.global_position) < 2.6:
				damage_fighter(f, 65.0, player, false)
				shake = min(shake + 0.3, 0.8)
				vehicle_speed *= 0.82

func _update_bots(delta: float) -> void:
	for bot in fighters:
		if bot.is_player or not bot.alive:
			continue
		bot.firing_now = false
		bot.think_t -= delta
		if bot.think_t <= 0.0:
			bot.think_t = rng.randf_range(0.22, 0.4)
			_bot_think(bot)
		var desired := Vector3.ZERO
		var face: float = bot.face_yaw
		var target: CharacterBody3D = bot.ai_target
		var to_zone := Vector2(zone_center.x - bot.global_position.x,
			zone_center.y - bot.global_position.z)
		var dist_zone := Vector2(bot.global_position.x, bot.global_position.z).distance_to(zone_center)
		var must_move_zone := dist_zone > zone_r - 4.0
		if target != null and is_instance_valid(target) and target.alive and not must_move_zone:
			var to_target: Vector3 = target.global_position - bot.global_position
			to_target.y = 0
			var dist := to_target.length()
			face = atan2(to_target.x, to_target.z)
			bot.aiming = true
			var preferred := 16.0
			match bot.weapon():
				1: preferred = 10.0
				2: preferred = 18.0
				3: preferred = 34.0
				4: preferred = 7.0
			bot.strafe_t -= delta
			if bot.strafe_t <= 0.0:
				bot.strafe_t = rng.randf_range(0.7, 1.6)
				bot.strafe_dir = 1.0 if rng.randf() < 0.5 else -1.0
			var dir_to := to_target.normalized() if dist > 0.01 else Vector3.FORWARD
			var side: Vector3 = Vector3(-dir_to.z, 0, dir_to.x) * bot.strafe_dir
			var radial := 0.0
			if dist > preferred + 4.0:
				radial = 1.0
			elif dist < preferred - 4.0:
				radial = -0.7
			desired = (dir_to * radial + side * 0.75).normalized() * 4.4
			bot.crouching = dist > 26.0 and rng.randf() < 0.02
			# fire bursts
			if bot.burst_pause > 0.0:
				bot.burst_pause -= delta
			elif dist < 58.0 and _has_los(bot, target):
				if bot.burst_left <= 0:
					bot.burst_left = rng.randi_range(2, 5)
				var aim_pos: Vector3 = target.global_position + Vector3.UP * 1.25
				var origin: Vector3 = bot.muzzle_pos()
				var dir := (aim_pos - origin).normalized()
				var err := 0.034 + dist * 0.00105
				if target.is_player and target.speed_now > 5.0:
					err += 0.02
				dir = dir.rotated(Vector3.UP, rng.randf_range(-err, err))
				var side2 := dir.cross(Vector3.UP).normalized()
				if side2.length() > 0.01:
					dir = dir.rotated(side2, rng.randf_range(-err, err) * 0.7)
				var before_cd: float = bot.fire_cd
				try_fire(bot, origin, dir.normalized(), 0.55 if target.is_player else 0.34)
				if bot.fire_cd > before_cd:
					bot.burst_left -= 1
					if bot.burst_left <= 0:
						bot.burst_pause = rng.randf_range(1.1, 2.2)
			if bot.slot_mag[bot.cur_slot] <= 3:
				start_reload(bot)
		else:
			bot.aiming = false
			bot.crouching = false
			var goal: Vector3 = bot.wp
			if must_move_zone:
				goal = Vector3(zone_center.x, 0, zone_center.y)
			elif Vector2(bot.global_position.x, bot.global_position.z).distance_to(
					Vector2(goal.x, goal.z)) < 3.0:
				var a := rng.randf_range(0, TAU)
				var rr := rng.randf_range(14, 40)
				var bias := 0.08 if match_time < 40.0 else 0.30
				goal = bot.global_position + Vector3(cos(a) * rr, 0, sin(a) * rr)
				goal.x = lerpf(goal.x, zone_center.x, bias)
				goal.z = lerpf(goal.z, zone_center.y, bias)
				goal.x = clamp(goal.x, -140, 140)
				goal.z = clamp(goal.z, -140, 140)
				bot.wp = goal
			var to_goal: Vector3 = goal - bot.global_position
			to_goal.y = 0
			if to_goal.length() > 1.0:
				face = atan2(to_goal.x, to_goal.z)
				desired = to_goal.normalized() * (6.4 if must_move_zone else 5.0)
			# heal when safe
			if bot.hp < 52.0 and bot.ai_heals > 0 and bot.heal_t <= 0.0 and target == null:
				bot.ai_heals -= 1
				bot.heal_t = 3.0
				bot.heal_amount = 55.0
		desired = _avoid_obstacles(bot, desired)
		bot.move_fighter(delta, desired, face, 7.0)

func _bot_think(bot: CharacterBody3D) -> void:
	if player:
		bot.set_far(bot.global_position.distance_to(player.global_position) > 78.0)
	var best: CharacterBody3D = null
	var best_d := 46.0
	for f in fighters:
		if f == bot or not f.alive:
			continue
		var d: float = bot.global_position.distance_to(f.global_position)
		var heard: bool = match_time - f.last_shot_at < 1.6 and d < (11.0 if f.last_shot_silenced else 40.0)
		if d < best_d and (heard or _has_los(bot, f)):
			best = f
			best_d = d
	if best != bot.ai_target:
		bot.ai_target = best
		if best != null:
			bot.burst_pause = max(bot.burst_pause, rng.randf_range(0.35, 0.8))

func _has_los(a: CharacterBody3D, b: CharacterBody3D) -> bool:
	var from_pos: Vector3 = a.global_position + Vector3.UP * 1.5
	var to_pos: Vector3 = b.global_position + Vector3.UP * 1.25
	var hit := _raycast(from_pos, to_pos, [a.get_rid()])
	if hit.is_empty():
		return true
	return hit.collider == b

func _avoid_obstacles(bot: CharacterBody3D, desired: Vector3) -> Vector3:
	if desired.length() < 0.5:
		return desired
	var from_pos: Vector3 = bot.global_position + Vector3.UP * 0.9
	var ahead := from_pos + desired.normalized() * 2.6
	var hit := _raycast(from_pos, ahead, [bot.get_rid()])
	if hit.is_empty() or hit.collider is CharacterBody3D:
		return desired
	var side := Vector3(-desired.z, 0, desired.x).normalized()
	if rng.randf() < 0.5:
		side = -side
	return (desired.normalized() * 0.35 + side).normalized() * desired.length()

func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr.t -= delta
		pr.vel += Vector3.DOWN * 13.0 * delta
		var from_pos: Vector3 = pr.node.global_position
		var to_pos: Vector3 = from_pos + pr.vel * delta
		var exclude: Array = []
		if is_instance_valid(pr.shooter):
			exclude.append(pr.shooter.get_rid())
		var hit := _raycast(from_pos, to_pos, exclude)
		if not hit.is_empty() or pr.t <= 0.0 or to_pos.y <= 0.05:
			var pos: Vector3 = hit.position if not hit.is_empty() else to_pos
			if pr.get("smoke", false):
				_make_smoke_cloud(pos)
			else:
				explode(pos, pr.shooter if is_instance_valid(pr.shooter) else null)
			pr.node.queue_free()
			projectiles.remove_at(i)
		else:
			pr.node.global_position = to_pos
			if rng.randf() < 0.6:
				spawn_impact(to_pos, Color(0.9, 0.7, 0.4))

func _process(delta: float) -> void:
	time += delta
	if banner_t > 0.0:
		banner_t -= delta
	if hitmarker_t > 0.0:
		hitmarker_t -= delta
	if hitmarker_kill > 0.0:
		hitmarker_kill -= delta
	if damage_dir_t > 0.0:
		damage_dir_t -= delta
	shake = max(shake - delta * 2.6, 0.0)
	muzzle_light.light_energy = max(muzzle_light.light_energy - delta * 26.0, 0.0)
	explosion_light.light_energy = max(explosion_light.light_energy - delta * 9.0, 0.0)
	for i in range(feed.size() - 1, -1, -1):
		feed[i].t -= delta
		if feed[i].t <= 0.0:
			feed.remove_at(i)
	for entry in tracer_pool:
		if entry.t > 0.0:
			entry.t -= delta
			if entry.t <= 0.0:
				entry.node.visible = false
	for entry in casing_pool:
		if entry.t > 0.0:
			entry.t -= delta
			entry.vel += Vector3.DOWN * 9.8 * delta
			entry.node.global_position += entry.vel * delta
			entry.node.rotation += entry.spin * delta
			if entry.node.global_position.y < 0.03:
				entry.node.global_position.y = 0.03
				entry.vel = Vector3.ZERO
				entry.spin = Vector3.ZERO
			if entry.t <= 0.0:
				entry.node.visible = false
	for i in range(smoke_puffs.size() - 1, -1, -1):
		var puff: Dictionary = smoke_puffs[i]
		puff.t -= delta
		if puff.t <= 0.0 or not is_instance_valid(puff.node):
			if is_instance_valid(puff.node):
				puff.node.queue_free()
			smoke_puffs.remove_at(i)
		elif puff.t < 2.5:
			var m := puff.node.material_override as StandardMaterial3D
			if m:
				m.albedo_color.a = 0.42 * puff.t / 2.5
	for l in loots:
		if not l.taken and is_instance_valid(l.node):
			l.node.position.y = l.base_y + sin(time * 2.4 + l.phase) * 0.12
			l.node.rotation.y += delta * 1.1
	_update_camera(delta)
	if autotest:
		autotest_t += delta
		move_input = Vector2(0.25, 1.0)
		firing = int(autotest_t * 2.0) % 2 == 0
		aiming = true
		if autotest_t > 3.0 and in_vehicle.is_empty() and not vehicles.is_empty():
			player.global_position = vehicles[0].body.global_position + Vector3(2.5, 0.2, 0)
			toggle_vehicle()
			player.slot_attach[player.cur_slot]["scope"] = 1
			player.slot_attach[player.cur_slot]["extmag"] = 3
			print("AUTOTEST vehicle entered=", not in_vehicle.is_empty(),
				" cap=", mag_capacity(player, player.cur_slot))
		if autotest_t > 14.0:
			print("AUTOTEST alive=", alive_count(), " player_hp=", player.hp if player else -1,
				" zone_r=", zone_r, " match_time=", match_time, " feed=", feed.size(),
				" vehicles=", vehicles.size(), " veh_speed=", vehicle_speed,
				" veh_pos=", in_vehicle.body.global_position if not in_vehicle.is_empty() else Vector3.ZERO,
				" loots=", loots.size())
			get_tree().quit()
	if screenshot_mode:
		screenshot_t += delta
		if screenshot_t > 2.5:
			var img := get_viewport().get_texture().get_image()
			img.save_png("/tmp/last-survivor-shot.png")
			print("SCREENSHOT saved ", img.get_size())
			get_tree().quit()

func _update_camera(delta: float) -> void:
	if camera == null:
		return
	var shake_offset := Vector3(
		rng.randf_range(-shake, shake), rng.randf_range(-shake, shake), 0) * 0.05
	if state in [State.MENU, State.HELP, State.SETTINGS] or player == null or not is_instance_valid(player):
		var a := time * 0.16
		var target := Vector3(0, 1.35, 20)
		camera.global_position = target + Vector3(sin(a) * 6.4, 1.5, cos(a) * 6.4)
		camera.look_at(target, Vector3.UP)
		camera.fov = lerpf(camera.fov, 58.0, delta * 4.0)
		return
	if not in_vehicle.is_empty():
		var car_pos: Vector3 = in_vehicle.body.global_position + Vector3.UP * 1.7
		var cfwd := Vector3(sin(cam_yaw) * cos(cam_pitch), -sin(cam_pitch),
			cos(cam_yaw) * cos(cam_pitch)).normalized()
		var cdesired := car_pos - cfwd * 9.5 + Vector3.UP * 1.6
		var chit := _raycast(car_pos, cdesired, [player.get_rid(), in_vehicle.body.get_rid()])
		if not chit.is_empty():
			var hd: float = car_pos.distance_to(chit.position)
			cdesired = car_pos + (cdesired - car_pos).normalized() * max(hd - 0.4, 1.2)
		camera.global_position = camera.global_position.lerp(cdesired, clamp(delta * 8.0, 0.0, 1.0)) \
			if camera.global_position.distance_to(cdesired) < 16.0 else cdesired
		camera.global_position += shake_offset
		camera.look_at(car_pos + cfwd * 10.0, Vector3.UP)
		camera.fov = lerpf(camera.fov, 70.0 + abs(vehicle_speed) * 0.35, clamp(delta * 5.0, 0.0, 1.0))
		return
	var head: Vector3 = player.global_position + Vector3.UP * (0.62 if prone_toggle else (1.18 if crouch_toggle else 1.62))
	var fwd := Vector3(sin(cam_yaw) * cos(cam_pitch), -sin(cam_pitch),
		cos(cam_yaw) * cos(cam_pitch)).normalized()
	var target_fov := 68.0
	if aiming:
		var zoom: float = WEAPONS[player.weapon()].zoom
		target_fov = zoom if zoom > 0.0 else 52.0
		var scope_idx: int = player.slot_attach[player.cur_slot].get("scope", -1)
		if scope_idx == 0:
			target_fov = minf(target_fov, 38.0)
		elif scope_idx == 1:
			target_fov = minf(target_fov, 25.0)
	camera.fov = lerpf(camera.fov, target_fov, clamp(delta * 11.0, 0.0, 1.0))
	if first_person:
		camera.global_position = head + fwd * 0.12 + shake_offset
		camera.look_at(camera.global_position + fwd, Vector3.UP)
		return
	var dist := 8.5 if dropping else (4.7 if aiming else 5.9)
	var right := Vector3(-cos(cam_yaw), 0, sin(cam_yaw))
	var shoulder := right * ((1.0 if aiming else 0.6) + lean * 0.85)
	var desired := head + shoulder - fwd * dist + Vector3.UP * 0.25
	var hit := _raycast(head, desired, [player.get_rid()])
	if not hit.is_empty():
		var hit_dist: float = head.distance_to(hit.position)
		desired = head + (desired - head).normalized() * max(hit_dist - 0.35, 0.4)
	camera.global_position = camera.global_position.lerp(desired, clamp(delta * 22.0, 0.0, 1.0)) \
		if camera.global_position.distance_to(desired) < 9.0 else desired
	camera.global_position += shake_offset
	camera.look_at(head + fwd * 12.0 + shoulder * 0.4, Vector3.UP)

# ------------------------------------------------------------------ settings
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		arabic = bool(cfg.get_value("settings", "arabic", true))
		sensitivity = float(cfg.get_value("settings", "sensitivity", 1.0))
		quality = int(cfg.get_value("settings", "quality", 1))
		sound_on = bool(cfg.get_value("settings", "sound", true))
		invert_y = bool(cfg.get_value("settings", "invert_y", false))
		best_placement = int(cfg.get_value("stats", "best_placement", 0))
		best_kills = int(cfg.get_value("stats", "best_kills", 0))
		matches_played = int(cfg.get_value("stats", "matches", 0))
		var layout_json := str(cfg.get_value("settings", "hud_layout", "{}"))
		var parsed: Variant = JSON.parse_string(layout_json)
		if parsed is Dictionary:
			hud_layout = parsed

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "arabic", arabic)
	cfg.set_value("settings", "sensitivity", sensitivity)
	cfg.set_value("settings", "quality", quality)
	cfg.set_value("settings", "sound", sound_on)
	cfg.set_value("settings", "invert_y", invert_y)
	cfg.set_value("stats", "best_placement", best_placement)
	cfg.set_value("stats", "best_kills", best_kills)
	cfg.set_value("stats", "matches", matches_played)
	cfg.set_value("settings", "hud_layout", JSON.stringify(hud_layout))
	cfg.save("user://settings.cfg")

func apply_quality() -> void:
	match quality:
		0:
			sun.shadow_enabled = false
			get_viewport().scaling_3d_scale = 0.65
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		1:
			sun.shadow_enabled = true
			sun.directional_shadow_max_distance = 115.0
			get_viewport().scaling_3d_scale = 0.82
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		2:
			sun.shadow_enabled = true
			sun.directional_shadow_max_distance = 170.0
			get_viewport().scaling_3d_scale = 0.95
			get_viewport().msaa_3d = Viewport.MSAA_2X

func go_menu() -> void:
	if not in_vehicle.is_empty():
		exit_vehicle()
	firing = false
	aiming = false
	_reset_menu_preview()
	if hud:
		hud.refresh()
