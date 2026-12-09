class_name SchoolView
extends Node3D
## school_view.gd — Dunia 3D yang berjalan real-time: gerak pemain, jam sekolah,
## deteksi zona, interaksi titik/NPC, kegiatan di luar sekolah, dan rekap pulang 15:00.

signal panel_diminta(id: String)

const RADIUS_INTERAKSI := 2.4
const KECEPATAN_JALAN := 4.5
const KECEPATAN_LARI := 7.5
const PENGALI_LUAR := 3.0  # waktu dipercepat saat guru sedang di luar sekolah

var world: World
var pemain: CharacterBody3D
var model: Human
var crowd: SiswaCrowd
var lapisan_ui: CanvasLayer
var prompt: Label

var _npc: Array = []
var _dekat: Dictionary = {}
var _antrian_skenario: Array = []
var _modal_skenario: Node
var _hujan_terakhir := false
var _hari_kunci := -1
var _marker_t := 0.0
var _cahaya_t := 0.0
var _luar_aktif := false
var _tunggu_pulang := 0.0
var jeda_manual := false

func _ready() -> void:
	world = World.new()
	add_child(world)
	_buat_pemain()
	_buat_npc()
	crowd = SiswaCrowd.new()
	add_child(crowd)
	crowd.siapkan(world.sekolah)
	world.ikuti(pemain)

	lapisan_ui = CanvasLayer.new()
	lapisan_ui.layer = 20
	add_child(lapisan_ui)

	prompt = UIKit.label1("", 16, UIKit.C_TEXT)
	prompt.name = "Prompt"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -240
	prompt.offset_right = 240
	prompt.offset_top = -170
	prompt.offset_bottom = -134
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt.visible = false
	lapisan_ui.add_child(prompt)

	G.state_changed.connect(_on_state)
	G.skenario_diminta.connect(_on_skenario)
	G.toast_requested.connect(_on_toast)
	G.promosi_tersedia.connect(_on_promosi)

	_hari_kunci = G.minggu * 10 + G.hari_idx
	_hujan_terakhir = SchoolSim.hujan_hari_ini()
	world.set_hujan(_hujan_terakhir)
	# Posisi awal: gerbang. Bila game dimuat di tengah hari, taruh di zona sesuai catatan.
	pemain.position = world.spawn()
	if G.zona != "" and Scene3D.PUSAT.has(G.zona) and G.menit > float(Data.MENIT_MULAI_HARI) + 1.0:
		pemain.position = Scene3D.PUSAT[G.zona] + Vector3(0, 0, 0.5)
	world.atur_waktu(false)

# ---------------------------------------------------------------- PEMBUATAN
func _buat_pemain() -> void:
	pemain = CharacterBody3D.new()
	pemain.name = "Pemain"
	var cs := CollisionShape3D.new()
	var kapsul := CapsuleShape3D.new()
	kapsul.radius = 0.35
	kapsul.height = 1.7
	cs.shape = kapsul
	cs.position = Vector3(0, 0.85, 0)
	pemain.add_child(cs)
	var wanita := G.gender == "wanita"
	# Seragam guru: batik/korpri sederhana
	model = Human.buat(Color(0.86, 0.69, 0.56), Color(0.45, 0.30, 0.16) if not wanita else Color(0.75, 0.28, 0.42),
		Color(0.12, 0.12, 0.16), wanita, Color(0.10, 0.08, 0.06), {"dasi": Color(0.7, 0.1, 0.1) if not wanita else Color(0.9, 0.8, 0.3)})
	pemain.add_child(model)
	add_child(pemain)

func _buat_npc() -> void:
	for d in world.daftar_npc():
		var h: Human
		match str(d["peran"]):
			"kepsek":
				h = Human.buat(Color(0.80, 0.63, 0.50), Color(0.20, 0.30, 0.22), Color(0.10, 0.10, 0.12), false, Color(0.55, 0.55, 0.58), {"dasi": Color(0.8, 0.7, 0.2)})
			_:
				h = Human.buat(Color(0.88, 0.72, 0.60), Color(0.62, 0.34, 0.60), Color(0.15, 0.13, 0.18), true, Color(0.1, 0.07, 0.06), {"jilbab": true, "jilbab_warna": Color(0.35, 0.2, 0.45)})
		h.position = d["pos"]
		add_child(h)
		MeshKit.label3d(str(d["nama"]), h, Vector3(0, 2.15, 0), 36, Color(1.0, 0.95, 0.7))
		_npc.append({"data": d, "node": h})

# ---------------------------------------------------------------- STATUS UI
func _ui_terbuka() -> bool:
	if PanelBase.terbuka > 0 or jeda_manual:
		return true
	for c in lapisan_ui.get_children():
		if c is Control and c.name != "Prompt" and c.name != "ToastHost":
			return true
	return false

# ---------------------------------------------------------------- LOOP
func _physics_process(delta: float) -> void:
	if pemain == null:
		return
	var ui := _ui_terbuka()
	var luar := not G.agenda.is_empty() and bool(G.agenda.get("luar", false))
	_atur_luar(luar)

	var arah := Vector3.ZERO
	if not ui and not luar:
		var v := Input.get_vector("gerak_kiri", "gerak_kanan", "gerak_depan", "gerak_belakang")
		arah = world.arah_kamera(Vector3(v.x, 0, v.y))
		var kam := Input.get_axis("kamera_kiri", "kamera_kanan")
		if kam != 0.0:
			world.putar_kamera(kam * delta * 1.8)
	var lari := Input.is_action_pressed("lari")
	var kecepatan := KECEPATAN_LARI if lari else KECEPATAN_JALAN
	pemain.velocity.x = arah.x * kecepatan
	pemain.velocity.z = arah.z * kecepatan
	if pemain.is_on_floor():
		pemain.velocity.y = -0.5
	else:
		pemain.velocity.y -= 18.0 * delta
	if not luar:
		pemain.move_and_slide()
	model.berjalan = arah.length_squared() > 0.01
	model.atur_lari(lari)
	model.hadap(arah, delta)

	# Zona & waktu
	G.zona = Scene3D.zona_di(pemain.global_position)
	_cek_hari_baru()
	if not ui and not G.hari_flags.has("rekap_pulang"):
		var laju := SchoolSim.MENIT_PER_DETIK * float(G.kecepatan) * (PENGALI_LUAR if luar else 1.0)
		SchoolSim.maju(delta * laju)
		if SchoolSim.waktunya_pulang():
			SchoolSim.rekap_pulang()
	_jaga_macet(delta)

	_perbarui_dekat()
	_marker_t += delta
	if _marker_t > 0.1:
		_marker_t = 0.0
		var info := SchoolSim.tujuan_saat_ini()
		world.tampilkan_marker(str(info.get("zona", "")) if G.zona != str(info.get("zona", "")) else "")
		_cahaya_t += 0.1
		if _cahaya_t >= 2.0:
			_cahaya_t = 0.0
			world.atur_waktu(true)

func _atur_luar(luar: bool) -> void:
	if luar == _luar_aktif:
		return
	_luar_aktif = luar
	model.visible = not luar
	if luar:
		G.toast("Anda berangkat ke luar sekolah. Waktu berjalan lebih cepat.", "info")
	else:
		pemain.global_position = Scene3D.PUSAT["gerbang"] + Vector3(0, 0.1, -0.6)
		pemain.velocity = Vector3.ZERO
		G.toast("Anda kembali ke sekolah.", "info")

## Pengaman anti-macet: rekap pulang selalu berujung hari baru.
func _jaga_macet(delta: float) -> void:
	if G.hari_flags.has("rekap_pulang") and _antrian_skenario.is_empty() and not is_instance_valid(_modal_skenario):
		_tunggu_pulang += delta
		if _tunggu_pulang > 1.5:
			_tunggu_pulang = 0.0
			SchoolSim.lanjut_hari_baru()
	else:
		_tunggu_pulang = 0.0

func _cek_hari_baru() -> void:
	var kunci := G.minggu * 10 + G.hari_idx
	if kunci == _hari_kunci:
		return
	_hari_kunci = kunci
	pemain.global_position = world.spawn()
	pemain.velocity = Vector3.ZERO
	var hujan := SchoolSim.hujan_hari_ini()
	_hujan_terakhir = hujan
	world.set_hujan(hujan)
	world.atur_waktu(false)
	G.toast("Hari baru: %s. Anda tiba di gerbang pukul %s." % [G.hari_ini(), Data.fmt_jam(G.menit)], "info")
	if hujan:
		G.toast("Hari ini turun hujan.", "info")

func _perbarui_dekat() -> void:
	var pos := pemain.global_position
	var terbaik := {}
	var jarak_min := RADIUS_INTERAKSI
	for t in world.titik_interaksi():
		var j := pos.distance_to(t["pos"])
		if j < jarak_min:
			jarak_min = j
			terbaik = {"jenis": "titik", "data": t}
	for n in _npc:
		var node: Human = n["node"]
		var j2 := pos.distance_to(node.global_position)
		if j2 < jarak_min + 0.4 and j2 < RADIUS_INTERAKSI:
			jarak_min = j2
			terbaik = {"jenis": "npc", "data": n["data"]}
		if j2 < RADIUS_INTERAKSI * 1.5:
			node.hadap(pos - node.global_position, 0.05)
	_dekat = terbaik
	if _dekat.is_empty() or _ui_terbuka() or _luar_aktif:
		prompt.visible = false
	else:
		prompt.text = "[E] %s" % str(_dekat["data"]["nama"])
		prompt.visible = true

func tekan_interaksi() -> void:
	if _ui_terbuka() or _dekat.is_empty() or _luar_aktif:
		return
	if _dekat["jenis"] == "titik":
		_interaksi_titik(str(_dekat["data"]["id"]))
	else:
		_interaksi_npc(_dekat["data"])

func _unhandled_input(event: InputEvent) -> void:
	if _ui_terbuka():
		return
	if event.is_action_pressed("interaksi") and not _dekat.is_empty():
		tekan_interaksi()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("menu"):
		panel_diminta.emit("settings")
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- INTERAKSI TITIK
func _menu(judul: String, aksi: Array) -> void:
	ActionMenu.buka(lapisan_ui, judul, aksi)

func _a(label: String, fn: Callable) -> Dictionary:
	return {"label": label, "fn": fn}

func _keg(id: String) -> Dictionary:
	var info := Data.kegiatan_info(id)
	var label := "%s (%d mnt, -%d Energi)" % [str(info["nama"]), int(info["durasi"]), int(info["energi"])]
	if not SchoolSim.bisa_kegiatan(id):
		label = "%s — %s" % [str(info["nama"]), SchoolSim.alasan_kegiatan(id)]
	return _a(label, func(): SchoolSim.mulai_kegiatan(id))

func _interaksi_titik(id: String) -> void:
	match id:
		"kelas":
			var e := G.jadwal_sekarang()
			var judul := "Ruang Kelas"
			var aksi: Array = []
			if not e.is_empty():
				judul = "Kelas %s • %s" % [str(e.get("kelas", "?")), str(e.get("mapel", G.mapel))]
				if G.lokasi_entri(e) == "kelas":
					aksi.append(_a("Mengajar berjalan otomatis (siswa hadir: %d)" % G.siswa_hadir, func(): G.toast("Tetap di ruang kelas selama JP berlangsung.", "info")))
				else:
					aksi.append(_a("JP ini praktikum: pergi ke Laboratorium", func(): G.tujuan = "lab"))
			aksi.append(_a("Lihat Jadwal", func(): panel_diminta.emit("jadwal")))
			_menu(judul, aksi)
		"meja_guru":
			_menu("Meja Guru", [
				_a("Susun RPP (-%d Energi)" % int(SchoolSim.biaya_rpp()), SchoolSim.buat_rpp),
				_a("Buka Panel RPP", func(): panel_diminta.emit("rpp")),
				_a("Keuangan", func(): panel_diminta.emit("keuangan")),
				_a("Arsip Karier", func(): panel_diminta.emit("arsip")),
				_a("Simpan / Muat", func(): panel_diminta.emit("slots")),
			])
		"tugas_jabatan":
			var aksi2: Array = []
			match G.jabatan:
				"Wakasek Kurikulum", "Wakasek Kesiswaan":
					aksi2.append(_a("Tugas Wakasek", func(): panel_diminta.emit("wakasek")))
				"Kepala Sekolah":
					aksi2.append(_a("Tugas Kepala Sekolah", func(): panel_diminta.emit("kepsek")))
				_:
					pass
			aksi2.append(_a("Karier & Promosi", func(): panel_diminta.emit("karir")))
			_menu("Meja Jabatan • %s" % G.label_jabatan(), aksi2)
		"kasur":
			_menu("Sofa Istirahat", [
				_a("Istirahat %d menit (+%d Energi)" % [SchoolSim.DURASI_ISTIRAHAT, int(SchoolSim.PEMULIHAN_ISTIRAHAT)], SchoolSim.istirahat),
			])
		"meja_rapat":
			_menu("Meja Rapat", [_keg("rapat_sekolah")])
		"lab":
			var e2 := G.jadwal_sekarang()
			var aksi3: Array = []
			if not e2.is_empty() and G.lokasi_entri(e2) == "lab":
				aksi3.append(_a("Praktikum berjalan otomatis (siswa hadir: %d)" % G.siswa_hadir, func(): G.toast("Tetap di laboratorium selama praktikum.", "info")))
			elif Data.mapel_berlab(G.mapel):
				aksi3.append(_a("Lihat jadwal praktikum", func(): panel_diminta.emit("jadwal")))
			else:
				aksi3.append(_a("Mapel %s tidak memakai laboratorium" % G.mapel, func(): G.toast("Mapel %s tidak memakai laboratorium." % G.mapel, "info")))
			_menu("Laboratorium", aksi3)
		"gerbang":
			_menu("Gerbang Sekolah", [_keg("piket"), _keg("rapat_dinas")])
		"aula":
			_menu("Aula Kegiatan", [
				_keg("mgmp"), _keg("pelatihan"),
				_a("Daftar Kegiatan", func(): panel_diminta.emit("kegiatan")),
			])
		_:
			pass

# ---------------------------------------------------------------- NPC
func _interaksi_npc(d: Dictionary) -> void:
	var sumber: Array = Data.dialog_guru
	match str(d["peran"]):
		"kepsek":
			sumber = Data.dialog_kepsek
		_:
			sumber = Data.dialog_guru
	var kalimat: String = str(sumber[randi() % sumber.size()]).replace("{panggilan}", G.panggilan_nama())
	var kunci := "ngobrol_%s_%d_%d" % [str(d["id"]), G.minggu, G.hari_idx]
	ChatUI.say(lapisan_ui, str(d["nama"]), [kalimat], func():
		if G.flags.has(kunci):
			return
		G.flags[kunci] = true
		if str(d["peran"]) == "kepsek":
			G.tambah_rep("pimpinan", 1)
		else:
			G.tambah_rep("guru", 1)
	)

# ---------------------------------------------------------------- SINYAL
func _on_state() -> void:
	pass

func _on_toast(teks: String, jenis: String) -> void:
	UIKit.toast(lapisan_ui, teks, jenis)

func _on_promosi() -> void:
	var kunci := "info_promosi_" + G.jabatan
	if G.flags.has(kunci):
		return
	G.flags[kunci] = true
	G.toast("SK Promosi tersedia! Buka Meja Jabatan > Karier.", "ok")

func _on_skenario(sk: Dictionary) -> void:
	_antrian_skenario.append(sk)
	_tampilkan_berikut()

func _tampilkan_berikut() -> void:
	if _antrian_skenario.is_empty():
		return
	if is_instance_valid(_modal_skenario):
		return
	var sk: Dictionary = _antrian_skenario.pop_front()
	_modal_skenario = DecisionModal.tampilkan(lapisan_ui, sk, func():
		await get_tree().process_frame
		_tampilkan_berikut()
	)
