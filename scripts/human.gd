class_name Human
extends Node3D
## human.gd — Karakter 3D low-poly detail + animasi prosedural (jalan, duduk, melambai).
## Pivot tungkai di pinggul, lengan di bahu. Seragam sekolah dan wajah sederhana.

var bagian: Dictionary = {}
var berjalan := false
var duduk := false
var _waktu := 0.0
var _kecepatan_ayun := 9.0
var _y_dasar := 0.0

## Fabrik: Human.buat(kulit, baju, celana, wanita, rambut, opsi)
## opsi: {"rok": bool, "dasi": Color, "jilbab": bool, "sepatu": Color, "tinggi": float}
static func buat(kulit: Color = Color(0.85, 0.68, 0.55), baju: Color = Color(0.2, 0.4, 0.8),
		celana: Color = Color(0.12, 0.12, 0.16), wanita: bool = false,
		rambut: Color = Color(0.12, 0.09, 0.07), opsi: Dictionary = {}) -> Human:
	var h := Human.new()
	h._bangun(kulit, baju, celana, wanita, rambut, opsi)
	return h

func _bangun(kulit: Color, baju: Color, celana: Color, wanita: bool, rambut: Color, opsi: Dictionary) -> void:
	var m_kulit := Mats.kulit(kulit)
	var m_baju := Mats.kain(baju)
	var m_celana := Mats.kain(celana)
	var m_rambut := Mats.flat(rambut, 0.7)
	var m_sepatu := Mats.flat(opsi.get("sepatu", Color(0.10, 0.10, 0.12)), 0.5)
	var rok: bool = bool(opsi.get("rok", false))
	var tinggi: float = float(opsi.get("tinggi", 1.0))
	scale = Vector3(1, tinggi, 1)
	var ringan: bool = bool(opsi.get("ringan", false))

	# Torso (badan + bahu membulat)
	bagian["torso"] = MeshKit.kotak(Vector3(0.46, 0.62, 0.26), m_baju, self, Vector3(0, 1.12, 0))
	if not ringan:
		MeshKit.bola(0.14, m_baju, self, Vector3(-0.26, 1.38, 0), 8, 6)
		MeshKit.bola(0.14, m_baju, self, Vector3(0.26, 1.38, 0), 8, 6)
	if opsi.has("dasi"):
		MeshKit.kotak(Vector3(0.07, 0.34, 0.02), Mats.flat(opsi["dasi"], 0.7), self, Vector3(0, 1.2, 0.14))
	# Ikat pinggang / sabuk
	if not ringan:
		MeshKit.kotak(Vector3(0.48, 0.05, 0.28), Mats.flat(Color(0.12, 0.10, 0.09), 0.6), self, Vector3(0, 0.82, 0))
	if rok:
		var r := MeshKit.kerucut(0.25, 0.20, 0.40, m_celana, self, Vector3(0, 0.62, 0), 10)
		bagian["rok"] = r
	# Leher + kepala
	if not ringan:
		MeshKit.silinder(0.06, 0.1, m_kulit, self, Vector3(0, 1.48, 0), 8)
	var kepala := MeshKit.bola(0.17, m_kulit, self, Vector3(0, 1.67, 0), 8 if ringan else 14, 6 if ringan else 10)
	bagian["kepala"] = kepala
	kepala.scale = Vector3(0.95, 1.05, 1.0)
	# Wajah
	var m_mata := Mats.flat(Color(0.05, 0.04, 0.04), 0.4)
	if not ringan:
		MeshKit.bola(0.02, m_mata, kepala, Vector3(-0.065, 0.02, 0.15), 6, 4)
		MeshKit.bola(0.02, m_mata, kepala, Vector3(0.065, 0.02, 0.15), 6, 4)
		MeshKit.kotak(Vector3(0.06, 0.012, 0.01), Mats.flat(Color(0.55, 0.25, 0.22), 0.6), kepala, Vector3(0, -0.07, 0.155))
		MeshKit.kotak(Vector3(0.025, 0.04, 0.025), m_kulit, kepala, Vector3(0, -0.02, 0.17))
	else:
		MeshKit.kotak(Vector3(0.12, 0.03, 0.02), m_mata, kepala, Vector3(0, 0.02, 0.165))
	# Rambut / jilbab
	if bool(opsi.get("jilbab", false)):
		var j := MeshKit.bola(0.205, Mats.flat(opsi.get("jilbab_warna", Color(0.95, 0.95, 0.95)), 0.9), kepala, Vector3(0, 0.0, -0.025), 14, 8)
		j.scale = Vector3(1.0, 1.05, 1.0)
		MeshKit.bola(0.14, m_kulit, kepala, Vector3(0, -0.01, 0.075), 8, 5).scale = Vector3(1.0, 1.15, 0.7)
	else:
		var topi := MeshKit.bola(0.19, m_rambut, kepala, Vector3(0, 0.04, -0.03), 12, 6)
		topi.scale = Vector3(1.0, 0.78, 1.02)
		if wanita:
			MeshKit.kotak(Vector3(0.32, 0.30, 0.09), m_rambut, kepala, Vector3(0, -0.12, -0.12))

	bagian["lengan_kiri"] = _anggota(Vector3(-0.31, 1.38, 0), Vector3(0.12, 0.56, 0.12), m_baju, m_kulit)
	bagian["lengan_kanan"] = _anggota(Vector3(0.31, 1.38, 0), Vector3(0.12, 0.56, 0.12), m_baju, m_kulit)
	bagian["kaki_kiri"] = _anggota(Vector3(-0.12, 0.80, 0), Vector3(0.16, 0.78, 0.16), m_kulit if rok else m_celana, m_sepatu, true)
	bagian["kaki_kanan"] = _anggota(Vector3(0.12, 0.80, 0), Vector3(0.16, 0.78, 0.16), m_kulit if rok else m_celana, m_sepatu, true)

func _anggota(pivot_pos: Vector3, ukuran: Vector3, mat: Material, mat_ujung: Material, sepatu: bool = false) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	add_child(pivot)
	MeshKit.kotak(ukuran, mat, pivot, Vector3(0, -ukuran.y * 0.5, 0))
	if sepatu:
		MeshKit.kotak(Vector3(ukuran.x + 0.02, 0.09, ukuran.z + 0.14), mat_ujung, pivot, Vector3(0, -ukuran.y + 0.0, 0.05))
	else:
		MeshKit.kotak(Vector3(ukuran.x, 0.1, ukuran.z), mat_ujung, pivot, Vector3(0, -ukuran.y - 0.0, 0))
	return pivot

func hadap(arah: Vector3, delta: float = 1.0) -> void:
	if arah.length_squared() < 0.0001:
		return
	var target := atan2(arah.x, arah.z)
	rotation.y = lerp_angle(rotation.y, target, clampf(delta * 12.0, 0.0, 1.0))

func atur_lari(lari: bool) -> void:
	_kecepatan_ayun = 13.0 if lari else 9.0

## Duduk: badan turun, paha mendatar.
func atur_duduk(nilai: bool) -> void:
	duduk = nilai
	position.y = 0.0 if not nilai else 0.0
	if bagian.has("torso"):
		_y_dasar = -0.40 if nilai else 0.0
		# geser seluruh anak (kecuali pivot kaki) lewat offset badan
		for c in get_children():
			if c is Node3D and c != bagian["kaki_kiri"] and c != bagian["kaki_kanan"]:
				if not c.has_meta("y0"):
					c.set_meta("y0", c.position.y)
				c.position.y = float(c.get_meta("y0")) + _y_dasar
		for k in [bagian["kaki_kiri"], bagian["kaki_kanan"]]:
			if not k.has_meta("y0"):
				k.set_meta("y0", k.position.y)
			k.position.y = float(k.get_meta("y0")) + _y_dasar
			k.rotation.x = -1.45 if nilai else 0.0
		for l in [bagian["lengan_kiri"], bagian["lengan_kanan"]]:
			if not l.has_meta("y0"):
				l.set_meta("y0", l.position.y)
			l.position.y = float(l.get_meta("y0")) + _y_dasar
			l.rotation.x = -0.9 if nilai else 0.0

func _process(delta: float) -> void:
	_animasi(delta)

func _animasi(delta: float) -> void:
	if bagian.is_empty() or duduk:
		return
	var lk: Node3D = bagian["lengan_kiri"]
	var lr: Node3D = bagian["lengan_kanan"]
	var kk: Node3D = bagian["kaki_kiri"]
	var kr: Node3D = bagian["kaki_kanan"]
	if berjalan:
		_waktu += delta * _kecepatan_ayun
		var ayun := sin(_waktu) * 0.6
		lk.rotation.x = ayun
		lr.rotation.x = -ayun
		kk.rotation.x = -ayun
		kr.rotation.x = ayun
		position.y = absf(sin(_waktu)) * 0.03
	else:
		var t := clampf(delta * 8.0, 0.0, 1.0)
		for n in [lk, lr, kk, kr]:
			n.rotation.x = lerpf(n.rotation.x, 0.0, t)
		position.y = lerpf(position.y, 0.0, t)
