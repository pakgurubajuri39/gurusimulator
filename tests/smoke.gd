extends Node
## Tes logika inti & aturan permainan (tanpa 3D). Jalankan:
## godot --headless res://tests/smoke.tscn --quit-after 5

var gagal := 0
var _rekap_muncul := 0

func _cek(kondisi: bool, pesan: String) -> void:
	if not kondisi:
		gagal += 1
		push_error("GAGAL: " + pesan)

## Simulasikan hari berjalan. mode: "rajin" (hadir upacara & semua JP), "bolos" (diam di gerbang).
func _hari(mode: String) -> void:
	G.mulai_hari()
	G.zona = "gerbang"
	var langkah := 0
	while G.menit < float(Data.MENIT_PULANG) and langkah < 5000:
		langkah += 1
		if mode == "rajin" and G.agenda.is_empty():
			if Data.is_upacara(G.hari_idx, G.menit):
				G.zona = "lapangan"
			else:
				var e := G.jadwal_sekarang()
				if G.jp > 0 and not e.is_empty():
					G.zona = G.lokasi_entri(e)
				else:
					G.zona = "ruang_guru"
		SchoolSim.maju(0.5)
	_cek(langkah < 5000, "hari selesai tanpa macet (%s)" % mode)
	_cek(G.menit >= float(Data.MENIT_PULANG), "jam mencapai 15:00")

func _on_skenario(sk: Dictionary) -> void:
	if str(sk.get("judul", "")).begins_with("Waktu Pulang"):
		_rekap_muncul += 1
		var cb: Variant = sk.get("setelah", null)
		if cb is Callable:
			(cb as Callable).call()

func _ready() -> void:
	G.skenario_diminta.connect(_on_skenario)

	# ---- Data: jam sekolah
	_cek(Data.MENIT_MASUK == 420 and Data.MENIT_PULANG == 900, "masuk 07:00, pulang 15:00")
	_cek(Data.jumlah_jp(0) == 7 and Data.jumlah_jp(1) == 8, "Senin 7 JP (ada upacara), hari lain 8 JP")
	_cek(Data.jp_mulai(0, 1) == 480, "Senin JP1 mulai 08:00 setelah upacara")
	_cek(Data.jp_mulai(1, 1) == 420, "Selasa JP1 mulai 07:00")
	_cek(Data.is_upacara(0, 430.0) and not Data.is_upacara(1, 430.0), "upacara hanya Senin 07:00-08:00")
	_cek(Data.fase_pada(0, 440.0) == "upacara", "fase upacara Senin 07:20")
	_cek(UIKit.rupiah(1234567) == "Rp 1.234.567", "format rupiah")

	# ---- Permainan baru
	G.new_game("Tes Guru", "wanita", "Fisika")
	var total := 0
	for h in range(G.HARI.size()):
		total += G.jadwal_hari(h).size()
		for e in G.jadwal_hari(h):
			_cek(int(e["jp"]) <= Data.jumlah_jp(h), "JP valid hari %d" % h)
	_cek(total == 24, "jadwal 24 JP (dapat %d)" % total)
	_cek(G.panggilan().begins_with("Bu "), "panggilan wanita")
	_cek(G.menit == 375.0, "guru tiba 06:15")

	# ---- Hari Senin rajin: upacara hadir + semua JP terlaksana
	var xp0 := G.xp
	G.beban_jp = 0
	_hari("rajin")
	_cek(G.rekap["jp_lewat"] == 0, "rajin: tidak ada JP terlewat")
	_cek(int(G.rekap["jp_ok"]) == G.jadwal_hari(0).size(), "rajin: semua JP Senin terlaksana")
	_cek(G.xp > xp0, "rajin: XP naik")
	_cek(str(G.rekap["upacara"]).begins_with("hadir"), "rajin: hadir upacara")
	SchoolSim.rekap_pulang()
	_cek(_rekap_muncul == 1, "rekap pulang muncul sekali")
	_cek(G.hari_idx == 1, "hari berganti ke Selasa setelah rekap")
	SchoolSim.rekap_pulang()
	_cek(_rekap_muncul == 1, "rekap tidak ganda")

	# ---- Hari Senin bolos: penalti upacara + JP, XP tidak negatif
	G.hari_idx = 0
	G.xp = 500
	_hari("bolos")
	_cek(str(G.rekap["upacara"]).begins_with("TIDAK"), "bolos: penalti upacara")
	_cek(int(G.rekap["jp_lewat"]) == G.jadwal_hari(0).size(), "bolos: semua JP terlewat")
	_cek(G.xp >= 0 and G.xp < 500, "bolos: XP turun tapi tidak negatif (%d)" % G.xp)
	G.xp = 20
	G.hari_flags = {}
	G.hari_idx = 1
	_hari("bolos")
	_cek(G.xp == 0, "XP tidak bisa di bawah 0")

	# ---- Kegiatan berlokasi, tanpa tumpang tindih, sekali per hari
	G.hari_idx = 1
	G.mulai_hari()
	G.energi = 100.0
	G.zona = "gerbang"
	SchoolSim.maju(60.0)  # 07:15
	_cek(not SchoolSim.mulai_kegiatan("rapat_sekolah"), "rapat sekolah gagal bila bukan di ruang guru")
	_cek(G.tujuan == "ruang_guru", "tujuan otomatis ruang guru")
	G.zona = "ruang_guru"
	_cek(SchoolSim.mulai_kegiatan("rapat_sekolah"), "rapat sekolah mulai di ruang guru")
	_cek(not SchoolSim.mulai_kegiatan("mgmp"), "tidak boleh dua kegiatan bersamaan")
	# Rapat kedinasan membebaskan JP yang bentrok
	var xp_s := G.xp
	var jp_lewat0 := int(G.rekap["jp_lewat"])
	SchoolSim.maju(61.0)
	_cek(G.agenda.is_empty(), "rapat selesai setelah 60 menit")
	_cek(int(G.rekap["jp_lewat"]) == jp_lewat0, "JP bentrok rapat dibebaskan (tanpa penalti)")
	_cek(G.xp >= xp_s, "XP tidak berkurang karena rapat kedinasan")
	_cek(not SchoolSim.mulai_kegiatan("rapat_sekolah"), "rapat tidak bisa diulang di hari yang sama")
	# Pindah lokasi membatalkan kegiatan
	G.zona = "aula"
	G.energi = 100.0
	_cek(SchoolSim.mulai_kegiatan("mgmp"), "MGMP mulai di aula")
	G.zona = "lapangan"
	SchoolSim.maju(5.0)
	_cek(G.agenda.is_empty(), "meninggalkan lokasi membatalkan kegiatan")
	# Rapat dinas (luar sekolah)
	G.zona = "gerbang"
	G.energi = 100.0
	_cek(SchoolSim.mulai_kegiatan("rapat_dinas"), "rapat dinas mulai dari gerbang")
	G.zona = ""  # di luar
	SchoolSim.maju(30.0)
	_cek(not G.agenda.is_empty(), "rapat dinas tidak batal saat di luar")
	SchoolSim.maju(100.0)
	_cek(G.agenda.is_empty(), "rapat dinas selesai")

	# ---- Beban Wakasek 12 + 12
	G.new_game("Tes Waka", "pria", "Biologi")
	_cek(G.max_jp() == 24, "guru 24 JP")
	G.promosikan("kurikulum")
	_cek(G.max_jp() == 12, "wakasek mengajar 12 JP")
	_cek(G.target_tugas_jp() == 12, "wakasek tugas setara 12 JP")
	var jt := 0
	for h in range(G.HARI.size()):
		jt += G.jadwal_hari(h).size()
	_cek(jt == 12, "jadwal wakasek 12 JP (dapat %d)" % jt)

	# ---- Karier bertahap
	G.new_game("Tes Karier", "pria", "Biologi")
	G.xp = 99999
	G.rep_pimpinan = 100
	G.minggu = 1
	_cek(not G.syarat_tujuan("kurikulum")["ok"], "wakasek belum bisa: pangkat/masa kerja/pelatihan kurang")
	_cek(not G.ajukan("kurikulum"), "ajukan wakasek ditolak")
	_cek(G.syarat_tujuan("pangkat")["ada"], "ada jenjang pangkat berikutnya")
	G.minggu = 50
	G.jumlah_pelatihan = 20
	_cek(G.ajukan("pangkat"), "ajukan pangkat diterima")
	var pangkat_lama := G.pangkat_idx
	_cek(G.pangkat_idx == pangkat_lama and not G.pengajuan.is_empty(), "SK belum langsung berlaku")
	for i in range(8):
		G.minggu += 1
		G.proses_pengajuan()
	_cek(G.pangkat_idx == pangkat_lama + 1, "SK pangkat berlaku setelah beberapa minggu")

	# ---- Simpan/muat
	G.uang = 12345
	_cek(G.simpan(9, true), "simpan slot 9")
	G.uang = 1
	_cek(G.muat(9), "muat slot 9")
	_cek(G.uang == 12345, "uang kembali setelah muat")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.slot_path(9)))

	# ---- RPP sebagai agenda
	G.new_game("Tes RPP", "pria", "Biologi")
	G.hari_idx = 1
	G.mulai_hari()
	G.energi = 100.0
	G.zona = "ruang_guru"
	_cek(SchoolSim.buat_rpp(), "RPP mulai di ruang guru")
	SchoolSim.maju(31.0)
	_cek(G.rpp_selesai.size() == 1, "RPP selesai setelah 30 menit")

	# ---- Akhir
	G.new_game("Tes End", "pria", "Biologi")
	G.promosikan("kurikulum")
	G.promosikan("kepsek")
	G.tambah_akreditasi(40)
	_cek(G.ending_tercapai, "ending tercapai pada akreditasi >= 90")

	print("SMOKE TEST: %s" % ("SEMUA LOLOS" if gagal == 0 else "%d GAGAL" % gagal))
	get_tree().quit(1 if gagal > 0 else 0)
