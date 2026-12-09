class_name Scene3D
extends RefCounted
## scene3d.gd — Bangunan sekolah: Ruang Kelas, Ruang Guru, Laboratorium, halaman,
## lapangan upacara, gerbang, aula. Menyediakan zona lokasi, titik interaksi, kursi siswa.
##
## bangun_sekolah() -> {"root","titik","npc","spawn","atap","kursi_kelas","kursi_lab",
##                       "barisan","tongkrongan","pusat"}

const TINGGI_DINDING := 3.4
const LEBAR_RUANG := 10.0
const DALAM_RUANG := 8.0
const Z_BELAKANG := -9.0

## Zona lokasi (bidang XZ: x, z, lebar, dalam). Urutan = prioritas.
const ZONA: Array = [
	["kelas", Rect2(-15, -9, 10, 8)],
	["ruang_guru", Rect2(-5, -9, 10, 8)],
	["lab", Rect2(5, -9, 10, 8)],
	["gerbang", Rect2(-3.5, 8, 7, 4.5)],
	["aula", Rect2(-22.5, 4, 9, 6)],
	["lapangan", Rect2(2, 3, 16, 8)],
]
const PUSAT: Dictionary = {
	"kelas": Vector3(-10, 0, -4.5), "ruang_guru": Vector3(0, 0, -4.5), "lab": Vector3(10, 0, -4.5),
	"gerbang": Vector3(0, 0, 9.8), "aula": Vector3(-18, 0, 7), "lapangan": Vector3(10, 0, 7),
}

static func zona_di(pos: Vector3) -> String:
	var p := Vector2(pos.x, pos.z)
	for z in ZONA:
		if (z[1] as Rect2).has_point(p):
			return str(z[0])
	return ""

## Area penyembunyi atap: zona ruangan diperluas ke depan agar pemain tak terhalang.
static func area_atap(id: String) -> Rect2:
	for z in ZONA:
		if str(z[0]) == id:
			var r: Rect2 = z[1]
			return Rect2(r.position.x - 0.6, r.position.y - 0.6, r.size.x + 1.2, r.size.y + 2.8)
	return Rect2()

static func bangun_sekolah() -> Dictionary:
	var root := Node3D.new()
	root.name = "Sekolah"
	var titik: Array = []
	var npc: Array = []
	var atap: Dictionary = {}

	_tanah(root)
	var kelas := MeshKit.grup(root, "RuangKelas", Vector3(-10, 0, -5))
	var guru := MeshKit.grup(root, "RuangGuru", Vector3(0, 0, -5))
	var lab := MeshKit.grup(root, "Laboratorium", Vector3(10, 0, -5))
	_ruang_dasar(kelas, "RUANG KELAS", Color(0.60, 0.74, 0.88))
	_ruang_dasar(guru, "RUANG GURU", Color(0.88, 0.80, 0.60))
	_ruang_dasar(lab, "LABORATORIUM", Color(0.62, 0.84, 0.72))
	var kursi_kelas := _isi_kelas(kelas)
	_isi_ruang_guru(guru)
	var kursi_lab := _isi_lab(lab)
	_dinding_luar(root)
	_jendela_dan_lampu(root)
	atap["kelas"] = _atap(root, Vector3(-10, 0, -5))
	atap["ruang_guru"] = _atap(root, Vector3(0, 0, -5))
	atap["lab"] = _atap(root, Vector3(10, 0, -5))
	_teras(root)
	_halaman(root)

	titik.append(_titik(root, "kelas", "Papan Tulis", Vector3(-10, 0, -7.2), "kelas"))
	titik.append(_titik(root, "tugas_jabatan", "Meja Jabatan", Vector3(-3.6, 0, -7.0), "ruang_guru"))
	titik.append(_titik(root, "meja_guru", "Meja Guru", Vector3(0, 0, -6.6), "ruang_guru"))
	titik.append(_titik(root, "kasur", "Sofa Istirahat", Vector3(3.6, 0, -7.0), "ruang_guru"))
	titik.append(_titik(root, "meja_rapat", "Meja Rapat", Vector3(0, 0, -3.3), "ruang_guru"))
	titik.append(_titik(root, "lab", "Meja Praktikum", Vector3(10, 0, -7.2), "lab"))
	titik.append(_titik(root, "gerbang", "Gerbang Sekolah", Vector3(0, 0, 9.5), "gerbang"))
	titik.append(_titik(root, "aula", "Aula Kegiatan", Vector3(-18, 0, 7.2), "aula"))

	npc.append({"id": "guru_rekan", "nama": "Bu Ratna", "pos": Vector3(-1.8, 0, -4.0), "peran": "guru"})
	npc.append({"id": "kepsek", "nama": "Kepala Sekolah", "pos": Vector3(6, 0, 1.5), "peran": "kepsek"})

	# Barisan upacara: 6 kolom x 6 baris menghadap tiang bendera (selatan tiang)
	var barisan: Array = []
	for r in range(6):
		for c in range(6):
			barisan.append(Vector3(5.6 + c * 1.1, 0, 6.2 + r * 0.9))
	var tongkrongan: Array = []
	for i in range(14):
		tongkrongan.append(Vector3(-8.0 + (i % 7) * 3.2, 0, 1.8 + float(i / 7) * 5.5 + (i % 3) * 0.7))

	return {"root": root, "titik": titik, "npc": npc, "spawn": Vector3(0, 0, 8.2), "atap": atap,
		"kursi_kelas": kursi_kelas, "kursi_lab": kursi_lab, "barisan": barisan, "tongkrongan": tongkrongan}

# ---------------------------------------------------------------- TANAH
static func _tanah(root: Node3D) -> void:
	MeshKit.bidang(Vector2(90, 70), Art.mat_rumput_nyata(), root, Vector3(0, 0, 4))
	MeshKit.lantai_fisik(root, Vector2(90, 70), Vector3(0, -0.2, 4))
	# Jalan paving menuju gerbang
	MeshKit.kotak(Vector3(4, 0.05, 11), Art.mat_paving(), root, Vector3(0, 0.025, 4.5))
	# Teras depan bangunan
	MeshKit.kotak(Vector3(31, 0.1, 3), Art.mat_paving(), root, Vector3(0, 0.05, 0.4))
	# Lapangan upacara + garis
	MeshKit.kotak(Vector3(16, 0.04, 8), Art.mat_aspal_lapangan(), root, Vector3(10, 0.02, 7))
	var garis := Mats.flat(Color(0.95, 0.95, 0.9), 0.8)
	MeshKit.kotak(Vector3(15.6, 0.01, 0.08), garis, root, Vector3(10, 0.045, 3.2))
	MeshKit.kotak(Vector3(15.6, 0.01, 0.08), garis, root, Vector3(10, 0.045, 10.8))
	MeshKit.kotak(Vector3(0.08, 0.01, 7.6), garis, root, Vector3(2.2, 0.045, 7))
	MeshKit.kotak(Vector3(0.08, 0.01, 7.6), garis, root, Vector3(17.8, 0.045, 7))
	# Jalan setapak ke aula
	MeshKit.kotak(Vector3(2.2, 0.05, 8), Art.mat_paving(), root, Vector3(-9, 0.025, 6.5))
	MeshKit.kotak(Vector3(9, 0.05, 2.2), Art.mat_paving(), root, Vector3(-14, 0.025, 7.5))

# ---------------------------------------------------------------- RUANG
static func _ruang_dasar(ruang: Node3D, nama: String, aksen: Color) -> void:
	MeshKit.kotak(Vector3(LEBAR_RUANG, 0.1, DALAM_RUANG), Art.mat_keramik_lantai(), ruang, Vector3(0, 0.05, 0))
	MeshKit.kotak(Vector3(LEBAR_RUANG - 0.4, 0.02, 0.25), Mats.flat(aksen, 0.8), ruang, Vector3(0, 0.11, DALAM_RUANG * 0.5 - 0.3))
	MeshKit.label3d(nama, ruang, Vector3(0, TINGGI_DINDING + 0.9, DALAM_RUANG * 0.5 + 0.3), 64, Color(1, 1, 1))
	# Plinth (lis bawah dinding) di dinding belakang
	MeshKit.kotak(Vector3(LEBAR_RUANG - 0.3, 0.18, 0.06), Mats.flat(Color(0.35, 0.33, 0.30), 0.8), ruang, Vector3(0, 0.19, -DALAM_RUANG * 0.5 + 0.18))

static func _dinding_luar(root: Node3D) -> void:
	var m := Art.mat_plester()
	var cat_bawah := Mats.flat(Color(0.30, 0.45, 0.58), 0.9)
	var z_tengah := Z_BELAKANG + 0.15
	MeshKit.kotak(Vector3(30.6, TINGGI_DINDING, 0.3), m, root, Vector3(0, TINGGI_DINDING * 0.5, z_tengah))
	MeshKit.collider_kotak(root, Vector3(30.6, TINGGI_DINDING, 0.3), Vector3(0, TINGGI_DINDING * 0.5, z_tengah))
	MeshKit.kotak(Vector3(30.7, 1.0, 0.32), cat_bawah, root, Vector3(0, 0.5, z_tengah))
	for x in [-15.0, -5.0, 5.0, 15.0]:
		var pos := Vector3(x, TINGGI_DINDING * 0.5, -5.0)
		if absf(x) == 5.0:
			for zc in [-8.0, -2.0]:
				var p_seg := Vector3(x, TINGGI_DINDING * 0.5, zc)
				MeshKit.kotak(Vector3(0.3, TINGGI_DINDING, 2.8), m, root, p_seg)
				MeshKit.collider_kotak(root, Vector3(0.3, TINGGI_DINDING, 2.8), p_seg)
			MeshKit.kotak(Vector3(0.3, 0.9, 3.2), m, root, Vector3(x, TINGGI_DINDING - 0.45, -5.0))
		else:
			MeshKit.kotak(Vector3(0.3, TINGGI_DINDING, DALAM_RUANG), m, root, pos)
			MeshKit.collider_kotak(root, Vector3(0.3, TINGGI_DINDING, DALAM_RUANG), pos)
	# Tiang kolom depan ruangan
	for x in [-15.0, -5.0, 5.0, 15.0]:
		MeshKit.kotak(Vector3(0.5, TINGGI_DINDING, 0.5), Mats.flat(Color(0.85, 0.84, 0.80), 0.9), root, Vector3(x, TINGGI_DINDING * 0.5, -1.0))
	# Dinding depan setengah tinggi (parapet) dengan celah pintu 2.4m di tengah tiap ruang
	for cx in [-10.0, 0.0, 10.0]:
		for sisi in [-1.0, 1.0]:
			var seg_x: float = cx + sisi * 3.7
			MeshKit.kotak(Vector3(2.6, 0.9, 0.2), m, root, Vector3(seg_x, 0.45, -1.0))
			MeshKit.collider_kotak(root, Vector3(2.6, 0.9, 0.2), Vector3(seg_x, 0.45, -1.0))
		MeshKit.kotak(Vector3(9.4, 0.45, 0.3), cat_bawah, root, Vector3(cx, TINGGI_DINDING - 0.22, -1.0))

static func _jendela_dan_lampu(root: Node3D) -> void:
	var kaca := Mats.glass(Color(0.65, 0.82, 0.95, 0.40))
	var kusen := Mats.flat(Color(0.93, 0.93, 0.92), 0.6)
	for cx in [-10.0, 0.0, 10.0]:
		for wx in [-3.0, 3.0]:
			var p := Vector3(cx + wx, 2.0, Z_BELAKANG + 0.32)
			MeshKit.kotak(Vector3(2.0, 1.3, 0.05), kaca, root, p)
			MeshKit.kotak(Vector3(2.1, 0.07, 0.08), kusen, root, p + Vector3(0, 0.67, 0))
			MeshKit.kotak(Vector3(2.1, 0.07, 0.08), kusen, root, p + Vector3(0, -0.67, 0))
			MeshKit.kotak(Vector3(0.07, 1.4, 0.08), kusen, root, p + Vector3(-1.02, 0, 0))
			MeshKit.kotak(Vector3(0.07, 1.4, 0.08), kusen, root, p + Vector3(1.02, 0, 0))
			MeshKit.kotak(Vector3(0.05, 1.3, 0.08), kusen, root, p)
		# Lampu panel langit-langit (emisif)
		for lz in [-7.0, -4.0]:
			for lx in [-2.5, 2.5]:
				MeshKit.kotak(Vector3(1.4, 0.05, 0.3), Mats.emissive(Color(1.0, 0.97, 0.88), 1.6), root, Vector3(cx + lx, TINGGI_DINDING - 0.05, lz))
		# Satu lampu titik per ruang
		var l := OmniLight3D.new()
		l.position = Vector3(cx, TINGGI_DINDING - 0.4, -5.0)
		l.omni_range = 8.5
		l.light_energy = 0.55
		l.light_color = Color(1.0, 0.95, 0.85)
		root.add_child(l)

static func _atap(root: Node3D, pos: Vector3) -> Node3D:
	var g := MeshKit.grup(root, "Atap", pos + Vector3(0, TINGGI_DINDING, 0))
	var merah := Art.mat_atap()
	var dasar := MeshKit.kotak(Vector3(LEBAR_RUANG, 0.25, DALAM_RUANG + 3.0), Mats.flat(Color(0.82, 0.80, 0.76), 0.9), g, Vector3(0, 0.12, 1.5))
	dasar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Lapisan genteng miring (dua sisi)
	var kiri := MeshKit.kotak(Vector3(LEBAR_RUANG * 0.55, 0.12, DALAM_RUANG + 3.3), merah, g, Vector3(-LEBAR_RUANG * 0.25, 0.7, 1.5))
	kiri.rotation_degrees.z = 14.0
	var kanan := MeshKit.kotak(Vector3(LEBAR_RUANG * 0.55, 0.12, DALAM_RUANG + 3.3), merah, g, Vector3(LEBAR_RUANG * 0.25, 0.7, 1.5))
	kanan.rotation_degrees.z = -14.0
	MeshKit.kotak(Vector3(0.3, 0.14, DALAM_RUANG + 3.4), merah, g, Vector3(0, 1.1, 1.5))
	return g

static func _teras(root: Node3D) -> void:
	# Kanopi teras di depan bangunan
	var m := Mats.flat(Color(0.55, 0.20, 0.18), 0.9)
	var kanopi := MeshKit.grup(root, "Kanopi", Vector3.ZERO)
	MeshKit.kotak(Vector3(31, 0.15, 2.2), m, kanopi, Vector3(0, TINGGI_DINDING + 0.05, 0.3))
	for x in range(-14, 15, 4):
		MeshKit.silinder(0.1, TINGGI_DINDING, Mats.flat(Color(0.88, 0.87, 0.82), 0.8), kanopi, Vector3(float(x), TINGGI_DINDING * 0.5, 1.2), 8)

# ---------------------------------------------------------------- ISI RUANG
static func _isi_kelas(ruang: Node3D) -> Array:
	var kursi: Array = []
	MeshKit.kotak(Vector3(4.6, 1.5, 0.08), Mats.papan_tulis(), ruang, Vector3(0, 1.9, -3.78))
	MeshKit.kotak(Vector3(4.8, 1.7, 0.05), Mats.flat(Color(0.85, 0.85, 0.83), 0.7), ruang, Vector3(0, 1.9, -3.82))
	MeshKit.kotak(Vector3(4.8, 0.08, 0.1), Mats.kayu(), ruang, Vector3(0, 1.1, -3.76))
	Art.tulisan_papan(ruang, "Selamat Datang", Vector3(0, 2.2, -3.72))
	# Foto presiden/garuda + jam dinding
	MeshKit.kotak(Vector3(0.6, 0.75, 0.04), Mats.flat(Color(0.55, 0.40, 0.22), 0.7), ruang, Vector3(-3.4, 2.4, -3.8))
	MeshKit.silinder(0.28, 0.05, Mats.flat(Color(0.97, 0.97, 0.95), 0.5), ruang, Vector3(3.4, 2.6, -3.78), 20).rotation_degrees.x = 90.0
	_meja(ruang, Vector3(0, 0, -2.8), 1.4)
	_kursi(ruang, Vector3(0, 0, -3.4), PI)
	# 12 bangku siswa (4 kolom x 3 baris) menghadap papan
	for ix in range(4):
		for iz in range(3):
			var p := Vector3(-3.3 + ix * 2.2, 0, -0.5 + iz * 1.55)
			_meja(ruang, p, 0.9)
			_kursi(ruang, p + Vector3(0, 0, 0.58))
			kursi.append(ruang.position + p + Vector3(0, 0, 0.62))
	# Lemari kelas
	MeshKit.kotak(Vector3(1.6, 1.8, 0.45), Art.mat_kayu_meja(), ruang, Vector3(-4.0, 0.9, -3.6))
	return kursi

static func _isi_ruang_guru(ruang: Node3D) -> void:
	for ix in [-3.0, -1.0, 1.0]:
		_meja(ruang, Vector3(ix, 0, -2.6), 1.2)
		_kursi(ruang, Vector3(ix, 0, -3.3), PI)
		MeshKit.kotak(Vector3(0.45, 0.3, 0.04), Mats.flat(Color(0.12, 0.12, 0.15), 0.3), ruang, Vector3(ix, 0.95, -2.75))
	var rak_m := Mats.kayu(Color(0.42, 0.30, 0.18))
	MeshKit.kotak(Vector3(3.0, 2.4, 0.4), rak_m, ruang, Vector3(0, 1.2, -3.75))
	for ty in [0.4, 1.0, 1.6, 2.2]:
		MeshKit.kotak(Vector3(3.0, 0.05, 0.42), Mats.kayu(), ruang, Vector3(0, ty, -3.74))
	var warna_buku := [Color(0.8, 0.25, 0.25), Color(0.25, 0.5, 0.8), Color(0.9, 0.75, 0.25), Color(0.3, 0.65, 0.4)]
	for i in range(10):
		MeshKit.kotak(Vector3(0.18, 0.4, 0.28), Mats.flat(warna_buku[i % warna_buku.size()]), ruang,
			Vector3(-1.3 + i * 0.28, 0.65 + (i % 3) * 0.6, -3.72))
	# Sofa istirahat
	MeshKit.kotak(Vector3(2.2, 0.35, 1.0), Mats.kain(Color(0.30, 0.42, 0.60)), ruang, Vector3(3.6, 0.28, -3.4))
	MeshKit.kotak(Vector3(2.2, 0.55, 0.2), Mats.kain(Color(0.26, 0.37, 0.55)), ruang, Vector3(3.6, 0.65, -3.8))
	# Meja jabatan
	_meja(ruang, Vector3(-3.6, 0, -3.4), 1.3)
	MeshKit.kotak(Vector3(0.5, 0.3, 0.35), Mats.flat(Color(0.2, 0.2, 0.25)), ruang, Vector3(-3.6, 0.9, -3.4))
	# Meja rapat bundar di tengah
	MeshKit.silinder(1.0, 0.07, Art.mat_kayu_meja(), ruang, Vector3(0, 0.78, 1.2), 20)
	MeshKit.silinder(0.12, 0.75, Mats.metal(), ruang, Vector3(0, 0.38, 1.2), 10)
	for i in range(6):
		var a := float(i) / 6.0 * TAU
		_kursi(ruang, Vector3(cos(a) * 1.35, 0, 1.2 + sin(a) * 1.35), a - PI * 0.5)

static func _isi_lab(ruang: Node3D) -> Array:
	var kursi: Array = []
	var meja_lab := Mats.flat(Color(0.20, 0.23, 0.25), 0.55)
	for iz in range(3):
		for ix in [-2.5, 2.5]:
			var p := Vector3(ix, 0.45, -1.8 + iz * 1.9)
			MeshKit.kotak(Vector3(3.2, 0.1, 1.0), meja_lab, ruang, p + Vector3(0, 0.45, 0))
			MeshKit.kotak(Vector3(3.0, 0.9, 0.8), Mats.flat(Color(0.35, 0.35, 0.38)), ruang, p)
			var palet: Array = [Color(0.9, 0.3, 0.3), Color(0.3, 0.8, 0.5), Color(0.3, 0.6, 0.95)]
			var warna: Color = palet[(iz + (0 if ix < 0 else 1)) % 3]
			MeshKit.silinder(0.12, 0.28, Mats.emissive(warna, 0.5), ruang, p + Vector3(-0.8, 1.1, 0), 10)
			MeshKit.silinder(0.1, 0.22, Mats.glass(), ruang, p + Vector3(0.7, 1.07, 0), 10)
			MeshKit.silinder(0.05, 0.4, Mats.metal(), ruang, p + Vector3(0, 1.2, -0.2), 8)
			kursi.append(ruang.position + Vector3(ix - 0.8, 0, p.z + 0.95))
			kursi.append(ruang.position + Vector3(ix + 0.8, 0, p.z + 0.95))
	MeshKit.kotak(Vector3(3.2, 2.2, 0.5), Mats.flat(Color(0.75, 0.78, 0.80), 0.4), ruang, Vector3(0, 1.1, -3.7))
	MeshKit.kotak(Vector3(3.0, 0.8, 0.04), Mats.flat(Color(0.65, 0.82, 0.9, 1.0), 0.2), ruang, Vector3(0, 1.4, -3.43))
	# Papan tulis lab
	MeshKit.kotak(Vector3(2.6, 1.2, 0.06), Mats.papan_tulis(), ruang, Vector3(-3.2, 1.9, -3.8))
	return kursi

# ---------------------------------------------------------------- PERABOT
static func _meja(induk: Node3D, pos: Vector3, skala: float) -> void:
	var m := Art.mat_kayu_meja()
	MeshKit.kotak(Vector3(skala, 0.05, 0.6), m, induk, pos + Vector3(0, 0.75, 0))
	# Dua panel kaki (hemat mesh)
	for sx in [-0.45, 0.45]:
		MeshKit.kotak(Vector3(0.04, 0.75, 0.46), Mats.metal(Color(0.5, 0.5, 0.55)), induk, pos + Vector3(sx * skala, 0.37, 0))

static func _kursi(induk: Node3D, pos: Vector3, rot_y: float = 0.0) -> void:
	var g := MeshKit.grup(induk, "Kursi", pos)
	g.rotation.y = rot_y
	var m := Mats.flat(Color(0.28, 0.34, 0.52), 0.8)
	MeshKit.kotak(Vector3(0.42, 0.06, 0.42), m, g, Vector3(0, 0.45, 0))
	MeshKit.kotak(Vector3(0.42, 0.4, 0.05), m, g, Vector3(0, 0.7, 0.2))
	MeshKit.kotak(Vector3(0.34, 0.44, 0.34), Mats.metal(), g, Vector3(0, 0.22, 0))

# ---------------------------------------------------------------- HALAMAN
static func _halaman(root: Node3D) -> void:
	var g := MeshKit.grup(root, "Gerbang", Vector3(0, 0, 11))
	for sx in [-3.0, 3.0]:
		MeshKit.kotak(Vector3(0.7, 2.8, 0.7), Art.mat_plester(Color(0.92, 0.90, 0.84), Color(0.8, 0.78, 0.70)), g, Vector3(sx, 1.4, 0))
		MeshKit.collider_kotak(g, Vector3(0.7, 2.8, 0.7), Vector3(sx, 1.4, 0))
		MeshKit.kotak(Vector3(0.9, 0.2, 0.9), Mats.flat(Color(0.55, 0.20, 0.18)), g, Vector3(sx, 2.9, 0))
	var atas := MeshKit.grup(g, "GerbangAtas", Vector3.ZERO)
	MeshKit.kotak(Vector3(6.7, 0.5, 0.5), Mats.flat(Color(0.55, 0.20, 0.18)), atas, Vector3(0, 2.8, 0))
	MeshKit.label3d("SMA NUSANTARA", atas, Vector3(0, 3.5, 0), 64, Color(1, 0.95, 0.7))
	# Pagar besi + tiang
	for sx in [-16.0, -9.0, 9.0, 16.0]:
		MeshKit.kotak(Vector3(6.4, 1.2, 0.1), Mats.metal(Color(0.2, 0.22, 0.25)), root, Vector3(sx, 0.7, 11))
		MeshKit.collider_kotak(root, Vector3(6.4, 1.2, 0.15), Vector3(sx, 0.6, 11))
		for k in range(-3, 4):
			MeshKit.kotak(Vector3(0.05, 1.3, 0.05), Mats.metal(Color(0.15, 0.16, 0.18)), root, Vector3(sx + k * 0.95, 0.65, 11.05))
	# Pagar samping/belakang (kolider agar pemain tidak keluar peta)
	for pos in [Vector3(-30, 1, 4), Vector3(30, 1, 4)]:
		MeshKit.collider_kotak(root, Vector3(0.5, 2, 70), pos)
	MeshKit.collider_kotak(root, Vector3(90, 2, 0.5), Vector3(0, 1, -14))
	MeshKit.collider_kotak(root, Vector3(90, 2, 0.5), Vector3(0, 1, 13))
	Art.tiang_bendera(root, Vector3(10, 0, 3.5))
	# Pot dan tanaman depan teras
	for x in range(-13, 14, 6):
		MeshKit.silinder(0.28, 0.5, Mats.flat(Color(0.6, 0.3, 0.2), 0.9), root, Vector3(float(x), 0.25, 1.9), 10)
		MeshKit.bola(0.35, Mats.flat(Color(0.2, 0.5, 0.25), 1.0), root, Vector3(float(x), 0.75, 1.9), 8, 6)
	var pos_pohon := [
		Vector3(-26, 0, -4), Vector3(26, 0, -4), Vector3(-26, 0, 10), Vector3(26, 0, 9),
		Vector3(-22, 0, 0), Vector3(22, 0, 0), Vector3(-6, 0, 4), Vector3(6, 0, 3.5),
		Vector3(-25, 0, 4), Vector3(25, 0, 4), Vector3(-12, 0, 11.5), Vector3(20, 0, 11.5),
	]
	for i in range(pos_pohon.size()):
		Art.pohon(root, pos_pohon[i], 0.9 + 0.15 * (i % 3))
	Art.bangku(root, Vector3(-6, 0, 8), PI)
	Art.bangku(root, Vector3(-12, 0, 2.5), PI)
	Art.bangku(root, Vector3(20, 0, 7), -PI * 0.5)
	_rumput_hias(root)
	_aula(root)
	_motor(root)

static func _aula(root: Node3D) -> void:
	var aula := MeshKit.grup(root, "Aula", Vector3(-18, 0, 7))
	MeshKit.kotak(Vector3(9, 0.25, 6), Art.mat_paving(), aula, Vector3(0, 0.12, 0))
	for sx in [-4.0, 4.0]:
		for sz in [-2.6, 2.6]:
			MeshKit.silinder(0.18, 3.2, Mats.flat(Color(0.82, 0.80, 0.74)), aula, Vector3(sx, 1.85, sz), 10)
	MeshKit.kotak(Vector3(9.6, 0.25, 6.6), Mats.flat(Color(0.55, 0.20, 0.18)), aula, Vector3(0, 3.5, 0))
	var kiri := MeshKit.kotak(Vector3(5.0, 0.12, 7.0), Art.mat_atap(), aula, Vector3(-2.3, 3.95, 0))
	kiri.rotation_degrees.z = 13.0
	var kanan := MeshKit.kotak(Vector3(5.0, 0.12, 7.0), Art.mat_atap(), aula, Vector3(2.3, 3.95, 0))
	kanan.rotation_degrees.z = -13.0
	MeshKit.kotak(Vector3(5, 0.35, 1.6), Mats.kayu(), aula, Vector3(0, 0.4, -2.0))
	# Kursi lipat (3 baris)
	for r in range(3):
		for c in range(-3, 4):
			if c == 0:
				continue
			MeshKit.kotak(Vector3(0.4, 0.5, 0.4), Mats.flat(Color(0.25, 0.30, 0.45), 0.8), aula, Vector3(c * 1.0, 0.3, -0.3 + r * 0.9))
	MeshKit.label3d("AULA", aula, Vector3(0, 4.9, 0), 64, Color(1, 1, 1))

static func _motor(root: Node3D) -> void:
	# Tempat parkir sepeda motor sederhana di dekat gerbang
	for i in range(5):
		var g := MeshKit.grup(root, "Motor", Vector3(-9.5 + i * 0.9, 0, 9.0))
		g.rotation.y = PI * 0.5
		MeshKit.kotak(Vector3(1.4, 0.18, 0.25), Mats.flat([Color(0.7, 0.1, 0.1), Color(0.1, 0.2, 0.6), Color(0.15, 0.15, 0.15)][i % 3], 0.4), g, Vector3(0, 0.55, 0))
		for wx in [-0.6, 0.6]:
			var r := MeshKit.silinder(0.28, 0.12, Mats.flat(Color(0.05, 0.05, 0.05), 0.9), g, Vector3(wx, 0.28, 0), 12)
			r.rotation_degrees.x = 90.0
		MeshKit.kotak(Vector3(0.4, 0.1, 0.3), Mats.flat(Color(0.1, 0.1, 0.1), 0.7), g, Vector3(-0.1, 0.72, 0))

static func _rumput_hias(root: Node3D) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.35, 0.05)
	mm.mesh = bm
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var daftar: Array = []
	while daftar.size() < 1400:
		var p := Vector3(rng.randf_range(-28, 28), 0, rng.randf_range(-12, 12.5))
		if p.z < 3.2 and p.z > -1.5:
			continue
		if p.z < -1.5 and absf(p.x) < 16:
			continue
		if Rect2(1.5, 2.5, 17, 9).has_point(Vector2(p.x, p.z)) or Rect2(-23, 3.5, 10, 7).has_point(Vector2(p.x, p.z)):
			continue
		if absf(p.x) < 2.4 and p.z > 0:
			continue
		daftar.append(p)
	mm.instance_count = daftar.size()
	for i in range(daftar.size()):
		var t := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))), daftar[i] + Vector3(0, 0.16, 0))
		mm.set_instance_transform(i, t)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Mats.flat(Color(0.28, 0.52, 0.22), 1.0)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)

# ---------------------------------------------------------------- TITIK INTERAKSI
static func _titik(root: Node3D, id: String, nama: String, pos: Vector3, zona: String) -> Dictionary:
	var g := MeshKit.grup(root, "Titik_" + id, pos)
	var cincin := MeshKit.torus(0.5, 0.62, Mats.emissive(Color(0.22, 0.74, 0.97), 1.4), g, Vector3(0, 0.14, 0))
	cincin.scale = Vector3(1.0, 0.25, 1.0)
	MeshKit.hilangkan_shadow(g)
	MeshKit.label3d(nama, g, Vector3(0, 1.6, 0), 36, Color(0.7, 0.92, 1.0))
	return {"id": id, "nama": nama, "pos": pos, "zona": zona}
