extends Node
## Tes fitur 3D: dunia, siswa hadir, HUD, panel, kontrol sentuh, satu hari penuh via SchoolView.
## godot --headless res://tests/features.tscn --quit-after 1000

var gagal := 0

func _cek(kondisi: bool, pesan: String) -> void:
	if not kondisi:
		gagal += 1
		push_error("GAGAL: " + pesan)

func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame

func _ready() -> void:
	G.new_game("Tes Fitur", "pria", "Biologi")
	G.hari_idx = 1  # Selasa: JP mulai 07:00
	G.mulai_hari()
	var dunia := SchoolView.new()
	add_child(dunia)
	var hud := HUD.new()
	add_child(hud)
	var sentuh := TouchControls.new()
	add_child(sentuh)
	await _frames(3)
	_cek(dunia.pemain != null, "pemain dibuat")
	_cek(dunia.world.titik_interaksi().size() == 8, "8 titik interaksi")
	_cek(Scene3D.zona_di(Vector3(-10, 0, -5)) == "kelas", "zona kelas")
	_cek(Scene3D.zona_di(Vector3(10, 0, -5)) == "lab", "zona lab")
	_cek(Scene3D.zona_di(Vector3(10, 0, 7)) == "lapangan", "zona lapangan")
	_cek(Scene3D.zona_di(Vector3(0, 0, 9)) == "gerbang", "zona gerbang")
	_cek(dunia.world.sekolah["kursi_kelas"].size() == 12, "12 kursi kelas")
	_cek(dunia.world.sekolah["kursi_lab"].size() == 12, "12 kursi lab")
	_cek(dunia.crowd != null and dunia.crowd.get_child_count() == SiswaCrowd.JUMLAH, "siswa dibuat")

	# Panel
	for id in PanelBase.REGISTRY.keys():
		var p := PanelBase.buat(str(id))
		_cek(p != null, "panel %s dibuat" % id)
		if p != null:
			add_child(p)
			await _frames(2)
			p.queue_free()
			await _frames(2)
	PanelBase.terbuka = 0

	# Siswa hadir saat JP di ruang yang benar: pindahkan guru ke ruang JP sekarang
	G.hari_flags = {}
	var e: Dictionary = {}
	for entri in G.jadwal_hari(G.hari_idx):
		G.menit = float(Data.jp_mulai(G.hari_idx, int(entri["jp"]))) + 5.0
		G.jp = Data.jp_pada(G.hari_idx, G.menit)
		e = G.jadwal_sekarang()
		break
	_cek(not e.is_empty(), "ada JP aktif untuk diuji")
	var lok := G.lokasi_entri(e)
	dunia.pemain.global_position = Scene3D.PUSAT[lok]
	dunia.pemain.velocity = Vector3.ZERO
	await _frames(10)
	G.menit += 3.0
	G.jp = Data.jp_pada(G.hari_idx, G.menit)
	await _frames(10)
	_cek(G.zona == lok, "zona guru terdeteksi: %s (dapat %s)" % [lok, G.zona])
	_cek(G.siswa_hadir >= 12, "siswa hadir di ruang saat mengajar (%d)" % G.siswa_hadir)

	# Satu hari penuh lewat SchoolView dengan percepatan: guru diam di gerbang => hari harus tetap berganti
	G.kecepatan = 4
	dunia.pemain.global_position = Vector3(0, 0.1, 9.0)
	G.menit = 880.0
	G.hari_flags = {}
	var hari0 := G.hari_idx
	var batas := 0
	var saw_rekap := false
	while G.hari_idx == hari0 and batas < 1500:
		await get_tree().physics_frame
		batas += 1
		var modal := dunia.lapisan_ui.get_node_or_null("DecisionModal")
		if modal != null and modal is DecisionModal:
			var dm: DecisionModal = modal
			_cek(str(dm.skenario.get("judul", "")) != "" , "modal punya judul")
			if str(dm.skenario.get("judul", "")).begins_with("Waktu Pulang"):
				saw_rekap = true
			dm._putuskan((dm.skenario["opsi"] as Array)[0])
			dm._tutup()
	_cek(G.hari_idx != hari0 or G.minggu > 1, "hari berganti otomatis setelah 15:00 (tidak macet)")
	_cek(saw_rekap, "rekap pulang tampil sebagai modal")
	_cek(G.menit < 400.0, "jam kembali pagi di hari baru")
	await _frames(3)

	hud.queue_free()
	print("FEATURES TEST: %s" % ("SEMUA LOLOS" if gagal == 0 else "%d GAGAL" % gagal))
	get_tree().quit(1 if gagal > 0 else 0)
