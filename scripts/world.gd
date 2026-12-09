class_name World
extends Node3D
## world.gd — Dunia 3D: sekolah, langit prosedural, pencahayaan mengikuti jam (G.menit),
## kamera ikut pemain (bisa diputar), hujan, dan penanda tujuan.

var camera: Camera3D
var matahari: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var hujan: RainFX
var sekolah: Dictionary = {}
var target: Node3D
var yaw := 0.0  # putaran kamera (radian)
var _jarak := Vector3(0, 11.0, 9.5)
var _marker: Node3D
var _hujan_aktif := false

func _ready() -> void:
	sekolah = Scene3D.bangun_sekolah()
	add_child(sekolah["root"])

	sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_density = 0.006
	env.fog_light_color = Color(0.75, 0.82, 0.90)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	matahari = DirectionalLight3D.new()
	matahari.shadow_enabled = true
	matahari.directional_shadow_max_distance = 40.0
	matahari.shadow_bias = 0.05
	add_child(matahari)

	camera = Camera3D.new()
	camera.fov = 52.0
	camera.current = true
	camera.far = 160.0
	add_child(camera)
	camera.position = _jarak
	camera.look_at(Vector3.ZERO, Vector3.UP)

	hujan = RainFX.new()
	add_child(hujan)

	_buat_marker()
	atur_waktu(false)

func _buat_marker() -> void:
	_marker = Node3D.new()
	_marker.visible = false
	add_child(_marker)
	var warna := Color(0.25, 0.85, 1.0, 0.35)
	var m := Mats.unlit(warna)
	m.no_depth_test = false
	var tiang := MeshKit.silinder(0.5, 5.0, m, _marker, Vector3(0, 2.5, 0), 16)
	tiang.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cincin := MeshKit.torus(1.1, 1.3, Mats.emissive(Color(0.3, 0.9, 1.0), 2.0), _marker, Vector3(0, 0.1, 0))
	cincin.scale = Vector3(1, 0.2, 1)
	cincin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func titik_interaksi() -> Array:
	return sekolah.get("titik", [])

func daftar_npc() -> Array:
	return sekolah.get("npc", [])

func spawn() -> Vector3:
	return sekolah.get("spawn", Vector3.ZERO)

func ikuti(node: Node3D) -> void:
	target = node

func putar_kamera(delta_rad: float) -> void:
	yaw = wrapf(yaw + delta_rad, -PI, PI)

## Ubah vektor input (x,z) agar searah kamera.
func arah_kamera(v: Vector3) -> Vector3:
	return v.rotated(Vector3.UP, yaw)

func tampilkan_marker(zona: String) -> void:
	if zona == "" or not Scene3D.PUSAT.has(zona):
		_marker.visible = false
		return
	_marker.visible = true
	_marker.position = Scene3D.PUSAT[zona]
	var s := 1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.005)
	_marker.scale = Vector3(s, 1, s)

func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var off := _jarak.rotated(Vector3.UP, yaw)
	var tujuan := target.global_position + off
	camera.global_position = camera.global_position.lerp(tujuan, clampf(delta * 6.0, 0.0, 1.0))
	camera.look_at(target.global_position + Vector3(0, 0.9, 0), Vector3.UP)
	if hujan.emitting:
		hujan.ikuti(target.global_position)
	var atas_gerbang: Node = sekolah["root"].find_child("GerbangAtas", true, false)
	if atas_gerbang != null:
		(atas_gerbang as Node3D).visible = target.global_position.z < 7.0
	var kanopi: Node = sekolah["root"].find_child("Kanopi", true, false)
	if kanopi != null:
		(kanopi as Node3D).visible = target.global_position.z > 3.5
	# Atap ruangan disembunyikan bila guru di dalam atau mendekat
	var p := Vector2(target.global_position.x, target.global_position.z)
	var atap: Dictionary = sekolah.get("atap", {})
	for id in atap.keys():
		(atap[id] as Node3D).visible = not Scene3D.area_atap(str(id)).has_point(p)

## Pencahayaan dari jam: pagi hangat > siang terang > sore jingga.
func atur_waktu(animasi: bool = true) -> void:
	var t := clampf((G.menit - 360.0) / (930.0 - 360.0), 0.0, 1.0)
	var elevasi := 14.0 + 56.0 * sin(t * PI)
	var azimut := lerpf(-75.0, 75.0, t)
	var pagi := Color(1.0, 0.84, 0.66)
	var siang := Color(1.0, 0.98, 0.94)
	var sore := Color(1.0, 0.68, 0.42)
	var warna: Color = pagi.lerp(siang, t * 2.0) if t < 0.5 else siang.lerp(sore, (t - 0.5) * 2.0)
	var energi := lerpf(0.7, 1.35, sin(t * PI))
	var langit_atas := Color(0.28, 0.50, 0.85).lerp(Color(0.40, 0.45, 0.70), maxf(0.0, t - 0.7) * 3.0)
	var langit_ufuk := Color(0.75, 0.84, 0.94).lerp(Color(0.95, 0.70, 0.55), maxf(0.0, t - 0.65) * 2.8)
	if _hujan_aktif:
		energi *= 0.5
		warna = warna.lerp(Color(0.7, 0.75, 0.82), 0.6)
		langit_atas = Color(0.42, 0.46, 0.52)
		langit_ufuk = Color(0.58, 0.61, 0.65)
	var rot := Vector3(-elevasi, azimut, 0)
	if animasi and matahari.is_inside_tree():
		var tw := create_tween().set_parallel(true)
		tw.tween_property(matahari, "rotation_degrees", rot, 0.6)
		tw.tween_property(matahari, "light_color", warna, 0.6)
		tw.tween_property(matahari, "light_energy", energi, 0.6)
	else:
		matahari.rotation_degrees = rot
		matahari.light_color = warna
		matahari.light_energy = energi
	sky_mat.sky_top_color = langit_atas
	sky_mat.sky_horizon_color = langit_ufuk
	sky_mat.ground_horizon_color = Color(0.55, 0.66, 0.42)
	sky_mat.ground_bottom_color = Color(0.36, 0.48, 0.30)
	env.fog_light_color = langit_ufuk

func set_hujan(aktif: bool) -> void:
	_hujan_aktif = aktif
	if aktif:
		hujan.mulai()
	else:
		hujan.berhenti()
	atur_waktu(false)
