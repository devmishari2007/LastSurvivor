extends CharacterBody3D
## One combatant (player or bot) using the Quaternius Toon Shooter soldier (CC0),
## which ships with built-in weapon models attached to the hand bone.

const WEAPON_NODES := ["Pistol", "SMG", "AK", "Sniper", "Shotgun", "GrenadeLauncher"]
const ALL_WEAPON_NODES := ["AK", "GrenadeLauncher", "Knife_1", "Knife_2", "Pistol",
	"Revolver", "Revolver_Small", "RocketLauncher", "ShortCannon", "Shotgun",
	"SMG", "Sniper", "Sniper_2", "Shovel"]

var main: Node = null
var is_player := false
var display_name := ""
var hp := 100.0
var armor := 0.0
var alive := true
var kills := 0
var slot_weapon := [0, -1]
var slot_mag := [12, 0]
var slot_reserve := [48, 0]
var cur_slot := 0
var medkits := 0
var bandages := 0
var aiming := false
var crouching := false
var firing_now := false
var fire_cd := 0.0
var reload_t := 0.0
var switch_t := 0.0
var heal_t := 0.0
var heal_amount := 0.0
var last_shot_at := -99.0
var last_shot_silenced := false
var slot_attach := [{}, {}]
var hit_flash := 0.0
var death_t := 0.0
var zone_tick := 0.0
var vy := 0.0
var face_yaw := 0.0
var speed_now := 0.0
var step_acc := 0.0
# AI
var ai_target: Node = null
var wp := Vector3.ZERO
var think_t := 0.0
var strafe_dir := 1.0
var strafe_t := 0.0
var burst_left := 0
var burst_pause := 0.0
var ai_heals := 3

var model: Node3D
var anim: AnimationPlayer
var weapon_nodes := {}
var capsule: CollisionShape3D
var name_label: Label3D
var hp_bar: MeshInstance3D
var hp_bar_bg: MeshInstance3D
var current_anim := ""
var outfit_tint := Color.WHITE

func setup(p_main: Node, p_is_player: bool, p_name: String, tint: Color, soldier_scene: PackedScene) -> void:
	main = p_main
	is_player = p_is_player
	display_name = p_name
	outfit_tint = tint
	collision_layer = 2
	collision_mask = 3
	floor_snap_length = 0.4
	capsule = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.78
	capsule.shape = shape
	capsule.position.y = 0.89
	add_child(capsule)
	model = soldier_scene.instantiate()
	# the GLB body sits ~0.59m behind its origin; centre it on the capsule
	model.position = Vector3(0.05, -0.05, 0.59)
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		for a_name in ["Idle", "Idle_Shoot", "Walk", "Walk_Shoot", "Run", "Run_Gun",
				"Run_Shoot", "Duck", "Jump_Idle"]:
			if anim.has_animation(a_name):
				anim.get_animation(a_name).loop_mode = Animation.LOOP_LINEAR
	for wn in ALL_WEAPON_NODES:
		var node := model.find_child(wn, true, false) as Node3D
		if node:
			weapon_nodes[wn] = node
			node.visible = false
	_apply_tint()
	_add_backpack()
	_add_gear()
	if not is_player:
		name_label = Label3D.new()
		name_label.text = display_name
		name_label.font_size = 64
		name_label.pixel_size = 0.004
		name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_label.no_depth_test = false
		name_label.modulate = Color(1, 1, 1, 0.92)
		name_label.outline_size = 10
		name_label.position.y = 2.18
		add_child(name_label)
		hp_bar_bg = _make_bar(Color(0.08, 0.1, 0.1, 0.75), 2.02)
		hp_bar = _make_bar(Color(0.35, 0.85, 0.35, 0.95), 2.02)
		hp_bar_bg.visible = false
		hp_bar.visible = false
	update_weapon_visibility()
	play_anim("Idle_Shoot", 0.1)

func _add_gear() -> void:
	# helmet + visor band + tactical vest so the soldier reads as a fighter
	var olive := StandardMaterial3D.new()
	olive.albedo_color = Color(0.30, 0.36, 0.22) * outfit_tint
	olive.roughness = 0.85
	var helmet := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.31
	hs.height = 0.44
	hs.radial_segments = 20
	hs.rings = 10
	helmet.mesh = hs
	helmet.material_override = olive
	helmet.position = Vector3(0, 1.72, 0)
	helmet.scale = Vector3(1.0, 0.82, 1.05)
	add_child(helmet)
	var brim := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.34
	bm.bottom_radius = 0.36
	bm.height = 0.05
	bm.radial_segments = 20
	brim.mesh = bm
	brim.material_override = olive
	brim.position = Vector3(0, 1.62, 0)
	add_child(brim)
	var visor := MeshInstance3D.new()
	var vb := BoxMesh.new()
	vb.size = Vector3(0.46, 0.11, 0.46)
	visor.mesh = vb
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.07, 0.08, 0.1)
	dark.roughness = 0.25
	dark.metallic = 0.4
	visor.material_override = dark
	visor.position = Vector3(0, 1.55, 0)
	add_child(visor)
	var vest := MeshInstance3D.new()
	var vest_box := BoxMesh.new()
	vest_box.size = Vector3(0.60, 0.58, 0.46)
	vest.mesh = vest_box
	var vest_mat := StandardMaterial3D.new()
	vest_mat.albedo_color = Color(0.24, 0.28, 0.19) * outfit_tint
	vest_mat.roughness = 0.95
	vest.material_override = vest_mat
	vest.position = Vector3(0, 1.20, 0)
	add_child(vest)
	for i in range(3):
		var pouch := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.15, 0.20, 0.50)
		pouch.mesh = pb
		pouch.material_override = olive
		pouch.position = Vector3(-0.19 + i * 0.19, 1.02, 0)
		add_child(pouch)

func set_far(far: bool) -> void:
	if anim:
		anim.active = not far
	if name_label:
		name_label.visible = not far

func _make_bar(color: Color, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.85, 0.11)
	mi.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.position.y = y
	add_child(mi)
	return mi

func _apply_tint() -> void:
	if outfit_tint == Color.WHITE:
		return
	var meshes: Array = []
	_collect_meshes(model, meshes)
	for mi in meshes:
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for s in range(mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(s)
			if mat is StandardMaterial3D:
				var sm := mat as StandardMaterial3D
				if sm.resource_name in ["Character_Main", "Pants"]:
					var dup := sm.duplicate() as StandardMaterial3D
					dup.albedo_color = sm.albedo_color * outfit_tint
					mi.set_surface_override_material(s, dup)

func _collect_meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for c in node.get_children():
		_collect_meshes(c, out)

func _add_backpack() -> void:
	var pack := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.40, 0.50, 0.20)
	pack.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.38, 0.24) * outfit_tint
	mat.roughness = 0.95
	pack.material_override = mat
	pack.position = Vector3(0, 1.28, 0.42)
	add_child(pack)
	var flap := MeshInstance3D.new()
	var flap_box := BoxMesh.new()
	flap_box.size = Vector3(0.34, 0.13, 0.22)
	flap.mesh = flap_box
	var flap_mat := StandardMaterial3D.new()
	flap_mat.albedo_color = Color(0.42, 0.48, 0.32) * outfit_tint
	flap_mat.roughness = 0.95
	flap.material_override = flap_mat
	flap.position = Vector3(0, 1.55, 0.42)
	add_child(flap)
	var stripe := MeshInstance3D.new()
	var stripe_box := BoxMesh.new()
	stripe_box.size = Vector3(0.42, 0.09, 0.21)
	stripe.mesh = stripe_box
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = outfit_tint
	stripe_mat.roughness = 0.8
	stripe.material_override = stripe_mat
	stripe.position = Vector3(0, 1.08, 0.42)
	add_child(stripe)

func weapon() -> int:
	return slot_weapon[cur_slot]

func update_weapon_visibility() -> void:
	for wn in weapon_nodes.keys():
		weapon_nodes[wn].visible = false
	var w := weapon()
	if w >= 0 and alive:
		var node_name: String = WEAPON_NODES[w]
		if weapon_nodes.has(node_name):
			weapon_nodes[node_name].visible = true

func muzzle_pos() -> Vector3:
	var w := weapon()
	if w >= 0:
		var node_name: String = WEAPON_NODES[w]
		if weapon_nodes.has(node_name):
			var n: Node3D = weapon_nodes[node_name]
			var fwd := -global_transform.basis.z
			return n.global_position + fwd * 0.55 + Vector3.UP * 0.06
	return global_position + Vector3.UP * 1.45

func play_anim(a_name: String, blend: float = 0.18) -> void:
	if anim == null or not anim.has_animation(a_name):
		return
	if current_anim == a_name and anim.is_playing():
		return
	current_anim = a_name
	anim.play(a_name, blend)

func set_first_person(enabled: bool) -> void:
	# Hide the head meshes so the camera can sit at eye level; arms/gun stay.
	var meshes: Array = []
	_collect_meshes(model, meshes)
	for mi in meshes:
		if mi.name.begins_with("Cube003"):
			mi.visible = not enabled

func move_fighter(delta: float, desired: Vector3, target_yaw: float, turn_speed: float) -> void:
	if not alive:
		velocity = Vector3.ZERO
		return
	face_yaw = lerp_angle(face_yaw, target_yaw, clamp(delta * turn_speed, 0.0, 1.0))
	rotation.y = face_yaw
	if is_on_floor():
		vy = -0.5
	else:
		vy -= 17.0 * delta
	velocity.x = desired.x
	velocity.z = desired.z
	velocity.y = vy
	move_and_slide()
	global_position.x = clamp(global_position.x, -148.0, 148.0)
	global_position.z = clamp(global_position.z, -148.0, 148.0)
	speed_now = Vector2(velocity.x, velocity.z).length()
	# timers
	if fire_cd > 0.0: fire_cd -= delta
	if switch_t > 0.0: switch_t -= delta
	if hit_flash > 0.0: hit_flash -= delta
	if reload_t > 0.0:
		reload_t -= delta
		if reload_t <= 0.0:
			main.finish_reload(self)
	if heal_t > 0.0:
		heal_t -= delta
		if heal_t <= 0.0 and alive:
			hp = min(100.0, hp + heal_amount)
			if is_player:
				main.on_player_healed()
	# footsteps
	if is_on_floor() and speed_now > 1.2:
		step_acc += speed_now * delta
		if step_acc > 2.4:
			step_acc = 0.0
			main.on_footstep(self)
	_update_animation(delta)
	_update_hp_bar()

func jump() -> void:
	if alive and is_on_floor():
		vy = 6.4
		play_anim("Jump", 0.08)
		if is_player:
			main.play_sound("jump")

func _update_animation(_delta: float) -> void:
	if not alive:
		return
	if not is_on_floor():
		play_anim("Jump_Idle", 0.15)
		anim.speed_scale = 1.0
		return
	if crouching and speed_now < 0.6:
		play_anim("Duck", 0.15)
		anim.speed_scale = 1.0
		return
	if speed_now > 5.6:
		play_anim("Run_Shoot" if (aiming or firing_now) else "Run_Gun", 0.16)
		anim.speed_scale = clamp(speed_now / 7.2, 0.8, 1.25)
	elif speed_now > 0.7:
		play_anim("Walk_Shoot" if (aiming or firing_now) else "Walk", 0.16)
		anim.speed_scale = clamp(speed_now / 3.4, 0.7, 1.5)
	else:
		play_anim("Idle_Shoot", 0.2)
		anim.speed_scale = 1.0

func _update_hp_bar() -> void:
	if is_player or hp_bar == null:
		return
	var show: bool = alive and hp < 99.0 and main != null and main.player != null \
		and global_position.distance_to(main.player.global_position) < 48.0 \
		and main.state == main.State.PLAYING
	hp_bar.visible = show
	hp_bar_bg.visible = show
	if name_label:
		name_label.visible = alive and main != null and main.player != null \
			and global_position.distance_to(main.player.global_position) < 60.0
	if show:
		var frac := clampf(hp / 100.0, 0.0, 1.0)
		hp_bar.scale.x = max(frac, 0.001)
		var mat := hp_bar.material_override as StandardMaterial3D
		mat.albedo_color = Color(0.35, 0.85, 0.35, 0.95) if frac > 0.45 else \
			(Color(1.0, 0.78, 0.3, 0.95) if frac > 0.22 else Color(1.0, 0.35, 0.3, 0.95))

func take_hit_flash() -> void:
	hit_flash = 0.18
	if alive and not aiming and randf() < 0.5:
		current_anim = ""
		play_anim("HitReact", 0.05)

func die() -> void:
	alive = false
	hp = 0.0
	death_t = 0.0
	collision_layer = 0
	collision_mask = 0
	if capsule:
		capsule.disabled = true
	for wn in weapon_nodes.keys():
		weapon_nodes[wn].visible = false
	if name_label: name_label.visible = false
	if hp_bar: hp_bar.visible = false
	if hp_bar_bg: hp_bar_bg.visible = false
	current_anim = ""
	play_anim("Death", 0.12)
	if anim:
		anim.speed_scale = 1.0

func _process(delta: float) -> void:
	if not alive:
		death_t += delta
		if death_t > 9.0:
			global_position.y -= delta * 0.25
			if death_t > 12.0:
				queue_free()
