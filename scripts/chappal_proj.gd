class_name ChappalProjectile
extends Node3D

## Iconic spinning 3D Hawai Chappal projectile thrown by Mom!

var velocity: Vector3 = Vector3.ZERO
var target: Node3D = null
var life: float = 3.2
var active: bool = true
var trail_timer: float = 0.0
var _spin_node: Node3D = null


func _ready() -> void:
	_spin_node = Node3D.new()
	add_child(_spin_node)

	# Bright pink sole + sky-blue V-strap so it's hilariously unmistakable!
	var sole := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.18, 0.055, 0.40)
	sole.mesh = sm
	var sole_mat := StandardMaterial3D.new()
	sole_mat.albedo_color = Color("#FF6B9D")
	sole_mat.roughness = 0.28
	sole_mat.clearcoat_enabled = true
	sole_mat.clearcoat = 0.78
	sole_mat.clearcoat_roughness = 0.18
	sole_mat.emission_enabled = true
	sole_mat.emission = Color("#FF6B9D")
	sole_mat.emission_energy_multiplier = 1.15
	sole.material_override = sole_mat
	_spin_node.add_child(sole)

	var strap_mat := StandardMaterial3D.new()
	strap_mat.albedo_color = Color("#4ECDC4")
	strap_mat.roughness = 0.22
	strap_mat.clearcoat_enabled = true
	strap_mat.clearcoat = 0.65
	for side in [-1.0, 1.0]:
		var st := MeshInstance3D.new()
		var stm := BoxMesh.new()
		stm.size = Vector3(0.035, 0.06, 0.22)
		st.mesh = stm
		st.material_override = strap_mat
		st.position = Vector3(side * 0.045, 0.045, -0.02)
		st.rotation_degrees = Vector3(0, side * 22.0, 0)
		_spin_node.add_child(st)

	GameState.chappals_thrown += 1


func _process(delta: float) -> void:
	if not active:
		return
	life -= delta
	if life <= 0.0:
		GameState.chappals_dodged += 1
		queue_free()
		return

	# Gentle comic homing arc so it looks cinematic and dodgeable!
	if target != null and is_instance_valid(target) and not GameState.player_hiding:
		var aim_pos := target.global_position + Vector3(0, 1.35, 0)
		var to_target := (aim_pos - global_position).normalized()
		velocity = velocity.lerp(to_target * 10.5, delta * 2.2)

	global_position += velocity * delta
	_spin_node.rotation.x += delta * 22.0
	_spin_node.rotation.z += delta * 9.0

	# Spawn comic pink puff trail
	trail_timer -= delta
	if trail_timer <= 0.0:
		trail_timer = 0.055
		_spawn_trail_puff()

	# Check hit on player!
	if target != null and is_instance_valid(target) and not GameState.player_hiding:
		var dist := global_position.distance_to(target.global_position + Vector3(0, 1.25, 0))
		if dist < 0.72:
			active = false
			AudioMgr.play_sfx("chappal_bonk", -1.0)
			if target.has_method("trigger_bonk"):
				target.trigger_bonk("chappal")
			NoiseMgr.emit_noise(global_position, 14.0, "chappal", 0.9, true)
			GameState.damage_heart("BONK! Flying Chappal Hit!", "flying_chappal")
			queue_free()


func _spawn_trail_puff() -> void:
	var sp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.075
	sm.height = 0.15
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.75, 0.85, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sp.mesh = sm
	sp.material_override = mat
	sp.position = global_position
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_parent()
	host.add_child(sp)
	var tw := sp.create_tween()
	tw.set_parallel(true)
	tw.tween_property(sp, "scale", Vector3(2.0, 2.0, 2.0), 0.28)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.28)
	tw.set_parallel(false)
	tw.tween_callback(sp.queue_free)
