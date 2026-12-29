extends Node

## Dispatches systemic noise events to Mom & Sheru and spawns cute expanding 3D visual sound rings.

signal noise_emitted(pos: Vector3, radius: float, kind: String, loudness: float)

var ring_parent: Node3D = null


func emit_noise(pos: Vector3, radius: float, kind: String = "generic", loudness: float = 0.6, show_ring: bool = true) -> void:
	GameState.current_noise = clampf(max(GameState.current_noise, loudness), 0.0, 1.0)
	if kind != "footstep_quiet":
		GameState.noises_made += 1
	noise_emitted.emit(pos, radius, kind, loudness)
	if show_ring and ring_parent != null and is_instance_valid(ring_parent):
		_spawn_ring(pos, radius, kind)


func _spawn_ring(pos: Vector3, radius: float, kind: String) -> void:
	var col := Color("#5FA8D3")
	match kind:
		"bark", "alarm", "cooker", "chappal":
			col = Color("#FF6B6B")
		"ball", "squeaky", "whistle":
			col = Color("#FFB347")
		"tv", "shower":
			col = Color("#4ECDC4")
		"footstep_loud":
			col = Color("#A29BFE")
	var torus := TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.0
	torus.rings = 24
	torus.ring_segments = 6

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, 0.72)

	var mesh := MeshInstance3D.new()
	mesh.mesh = torus
	mesh.material_override = mat
	mesh.position = Vector3(pos.x, max(0.08, pos.y + 0.08), pos.z)
	mesh.scale = Vector3(0.25, 0.25, 0.25)
	ring_parent.add_child(mesh)

	var target_s := clampf(radius * 0.35, 1.1, 4.5)
	var tw := mesh.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mesh, "scale", Vector3(target_s, 0.25, target_s), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.set_parallel(false)
	tw.tween_callback(mesh.queue_free)
