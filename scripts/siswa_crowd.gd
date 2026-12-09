class_name SiswaCrowd
extends Node3D
## siswa_crowd.gd — Siswa 3D yang mengikuti jadwal sekolah: berbaris saat upacara,
## duduk di kelas/lab saat JP, berkeliaran saat istirahat, pulang setelah jam sekolah.

const JUMLAH := 24
const KECEPATAN := 3.4
const SNAP_SETELAH_MENIT := 2.0  # siswa dipastikan sudah di tempat X menit setelah fase berganti

var _siswa: Array = []  # [{"node": Human, "tujuan": Vector3, "duduk": bool, "tampil": bool, "tiba": bool}]
var _data: Dictionary
var _fase_lama := ""
var _kunci_lama := ""
var _t_ubah := -999.0
var _tongkrong: Array = []

func siapkan(data: Dictionary) -> void:
	_data = data
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var kulit := [Color(0.85, 0.67, 0.53), Color(0.78, 0.60, 0.46), Color(0.90, 0.74, 0.60), Color(0.70, 0.52, 0.40)]
	var rambut := [Color(0.08, 0.06, 0.05), Color(0.15, 0.10, 0.07), Color(0.22, 0.14, 0.08)]
	var jml := JUMLAH
	for i in range(jml):
		var putri := i % 2 == 1
		var opsi := {"ringan": true, "rok": putri, "sepatu": Color(0.1, 0.1, 0.12), "tinggi": rng.randf_range(0.93, 1.03)}
		if putri and i % 4 == 1:
			opsi["jilbab"] = true
			opsi["jilbab_warna"] = Color(0.95, 0.95, 0.95)
		var h := Human.buat(kulit[i % 4], Color(0.96, 0.96, 0.96), Color(0.46, 0.48, 0.54) if putri else Color(0.50, 0.52, 0.58),
			putri, rambut[i % 3], opsi)
		h.visible = false
		_matikan_bayangan(h)
		add_child(h)
		_siswa.append({"node": h, "tujuan": Vector3.ZERO, "duduk": false, "tampil": false, "tiba": false})
	for i in range(JUMLAH):
		_tongkrong.append(Vector3(rng.randf_range(-12.0, 16.0), 0, rng.randf_range(2.8, 10.0)))
	_t_ubah = -999.0

func _matikan_bayangan(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_matikan_bayangan(c)

## Menentukan tempat tiap siswa menurut fase.
func _atur_target() -> String:
	var f := G.fase()
	var kunci := f
	var e := G.jadwal_sekarang()
	var lab_aktif := f == "jp" and not e.is_empty() and G.lokasi_entri(e) == "lab"
	if f == "jp":
		kunci = "jp_lab" if lab_aktif else "jp_kelas"
	if kunci == _kunci_lama:
		return kunci
	_kunci_lama = kunci
	_t_ubah = G.menit
	var kk: Array = _data["kursi_kelas"]
	var kl: Array = _data["kursi_lab"]
	var brs: Array = _data["barisan"]
	for i in range(_siswa.size()):
		var s: Dictionary = _siswa[i]
		s["duduk"] = false
		s["tiba"] = false
		match f:
			"upacara":
				s["tujuan"] = brs[i % brs.size()]
				s["tampil"] = true
			"jp":
				if i < 12:
					s["tujuan"] = kk[i % kk.size()]
					s["duduk"] = true
					s["tampil"] = true
				elif i < 24 and lab_aktif:
					s["tujuan"] = kl[(i - 12) % kl.size()]
					s["tampil"] = true
				else:
					s["tampil"] = false  # sedang belajar di kelas lain
			"istirahat", "ishoma", "pra":
				s["tujuan"] = _tongkrong[i]
				s["tampil"] = true
			_:
				s["tampil"] = false
	return kunci

func _process(delta: float) -> void:
	if _siswa.is_empty():
		return
	_atur_target()
	var snap := (G.menit - _t_ubah) >= SNAP_SETELAH_MENIT
	var hadir := 0
	var zona_ajar := ""
	var e := G.jadwal_sekarang()
	if G.fase() == "jp" and not e.is_empty():
		zona_ajar = G.lokasi_entri(e)
	for s in _siswa:
		var h: Human = s["node"]
		if not s["tampil"]:
			h.visible = false
			continue
		if not h.visible:
			h.visible = true
			# muncul dekat gerbang/lapangan bila baru tampil dan terlalu jauh
			if snap or _t_ubah < -100.0:
				h.position = s["tujuan"]
			else:
				h.position = Vector3(randf_range(-3, 3), 0, 10.0)
		var tujuan: Vector3 = s["tujuan"]
		var d := tujuan - h.position
		d.y = 0
		if snap and not s["tiba"]:
			h.position = tujuan
			d = Vector3.ZERO
		if d.length() > 0.12:
			h.berjalan = true
			h.hadap(d, delta)
			h.position += d.normalized() * minf(KECEPATAN * delta, d.length())
			if s["duduk"] and h.duduk:
				h.atur_duduk(false)
		else:
			s["tiba"] = true
			h.berjalan = false
			h.rotation.y = lerp_angle(h.rotation.y, PI, clampf(delta * 8.0, 0.0, 1.0))
			if s["duduk"] and not h.duduk:
				h.atur_duduk(true)
			elif not s["duduk"] and h.duduk:
				h.atur_duduk(false)
			if zona_ajar != "" and Scene3D.zona_di(h.position) == zona_ajar:
				hadir += 1
	G.siswa_hadir = hadir
