class_name RainFX
extends GPUParticles3D
## rain_fx.gd — Efek hujan prosedural (GPUParticles3D, kompatibel GL Compatibility).
## Pasang sebagai anak World; ikuti posisi pemain lewat ikuti().

func _init() -> void:
	name = "Hujan"
	amount = 700
	lifetime = 0.7
	preprocess = 0.7
	visibility_aabb = AABB(Vector3(-30, -14, -30), Vector3(60, 28, 60))
	local_coords = false
	position = Vector3(0, 12, 0)

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 0.1, 16)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 3.0
	pm.initial_velocity_min = 22.0
	pm.initial_velocity_max = 28.0
	pm.gravity = Vector3(0, -10, 0)
	process_material = pm

	var butir := BoxMesh.new()
	butir.size = Vector3(0.03, 0.55, 0.03)
	butir.material = Mats.unlit(Color(0.65, 0.78, 1.0, 0.45))
	draw_pass_1 = butir
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	emitting = false

func mulai() -> void:
	emitting = true

func berhenti() -> void:
	emitting = false

func ikuti(target_pos: Vector3) -> void:
	global_position = Vector3(target_pos.x, 12.0, target_pos.z)
