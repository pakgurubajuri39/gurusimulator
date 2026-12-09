class_name CoverBackdrop
extends Node3D
## cover_backdrop.gd — Latar 3D sinematik untuk halaman sampul: sekolah saat pagi,
## kamera mengorbit pelan, siswa berbaris upacara, tiang bendera.

var _kamera: Camera3D
var _t := 0.0

func _ready() -> void:
	var s := Scene3D.bangun_sekolah()
	add_child(s["root"])
	for id in s["atap"].keys():
		pass
	# Siswa berbaris
	var brs: Array = s["barisan"]
	for i in range(24):
		var putri := i % 2 == 1
		var h := Human.buat(Color(0.84, 0.66, 0.52), Color(0.96, 0.96, 0.96),
			Color(0.46, 0.48, 0.54) if putri else Color(0.50, 0.52, 0.58), putri, Color(0.1, 0.07, 0.05),
			{"ringan": true, "rok": putri, "jilbab": putri and i % 4 == 1})
		h.position = brs[i]
		h.rotation.y = PI
		add_child(h)
	var guru := Human.buat(Color(0.86, 0.69, 0.56), Color(0.45, 0.30, 0.16), Color(0.12, 0.12, 0.16), false, Color(0.1, 0.08, 0.06), {"dasi": Color(0.7, 0.1, 0.1)})
	guru.position = Vector3(2.8, 0, 5.0)
	guru.rotation.y = -PI * 0.3
	add_child(guru)

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.30, 0.52, 0.88)
	sky_mat.sky_horizon_color = Color(0.98, 0.80, 0.62)
	sky_mat.ground_horizon_color = Color(0.62, 0.70, 0.45)
	sky_mat.ground_bottom_color = Color(0.40, 0.52, 0.32)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = 0.008
	env.fog_light_color = Color(0.98, 0.84, 0.70)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var matahari := DirectionalLight3D.new()
	matahari.rotation_degrees = Vector3(-22, -55, 0)
	matahari.light_color = Color(1.0, 0.82, 0.60)
	matahari.light_energy = 1.25
	matahari.shadow_enabled = true
	matahari.directional_shadow_max_distance = 60.0
	add_child(matahari)

	_kamera = Camera3D.new()
	_kamera.fov = 48.0
	_kamera.far = 200.0
	_kamera.current = true
	add_child(_kamera)
	_atur_kamera()

func _atur_kamera() -> void:
	var sudut := -0.35 + sin(_t * 0.08) * 0.35
	var pusat := Vector3(2.0, 5.5, 1.0)
	var jarak := 34.0
	_kamera.position = pusat + Vector3(sin(sudut) * jarak, 7.0 + sin(_t * 0.11) * 0.8, cos(sudut) * jarak)
	_kamera.look_at(pusat, Vector3.UP)

func _process(delta: float) -> void:
	_t += delta
	_atur_kamera()
