class_name SchoolSim
extends RefCounted
## school_sim.gd — Logika simulasi hari sekolah (07:00–15:00), JP, upacara Senin,
## kegiatan berlokasi, penalti XP, dan pemicu event. Semua fungsi static; state di G.

const MENIT_PER_DETIK := 2.5  # 1 menit game = 0.4 detik nyata (pada kecepatan x1)
const XP_JP := 20
const XP_JP_PRAKTIKUM := 30
const PENALTI_JP_XP := 30
const XP_UPACARA := 40
const PENALTI_UPACARA_XP := 50
const ENERGI_MENGAJAR_PER_MENIT := 0.16
const AMBANG_HADIR := 0.6
const DURASI_RPP := 30
const DURASI_ISTIRAHAT := 20
const PEMULIHAN_ISTIRAHAT := 25.0
const XP_RPP := 60
const BIAYA_RPP := 10.0
const PELUANG_EVENT_PER_MENIT := 0.0014
const MAKS_EVENT_HARI := 2
const TOLERANSI_LALAI := 1.5  # menit boleh keluar dari lokasi agenda

# ---------------------------------------------------------------- CUACA
## Deterministik per (minggu, hari) agar konsisten antar simpan/muat.
static func hujan_hari_ini() -> bool:
	var h := hash("%d-%d" % [G.minggu, G.hari_idx])
	return absi(h) % 100 < 22

# ---------------------------------------------------------------- LOOP WAKTU
## Majukan waktu dm menit game. `zona` = lokasi guru. Aman dipanggil dengan dm besar.
static func maju(dm_total: float) -> void:
	var sisa := dm_total
	while sisa > 0.0001 and G.menit < float(Data.MENIT_PULANG):
		var dm := minf(sisa, 1.0)
		sisa -= dm
		_langkah(dm)

static func _langkah(dm: float) -> void:
	var jp_lama := G.jp
	var fase_lama := G.fase()
	G.menit = minf(G.menit + dm, float(Data.MENIT_PULANG))
	G.jp = Data.jp_pada(G.hari_idx, G.menit)
	var zona := G.zona
	var ag: Dictionary = G.agenda
	var kedinasan := not ag.is_empty() and bool(ag.get("kedinasan", false))

	# --- Upacara bendera (Senin 07:00-08:00)
	if Data.is_upacara(G.hari_idx, G.menit):
		if zona == "lapangan" and ag.is_empty():
			_tambah_flag("hadir_upacara", dm)
		elif kedinasan:
			G.hari_flags["bebas_upacara"] = true
	if G.hari_idx == 0 and G.menit >= float(Data.UPACARA_SELESAI) and not G.hari_flags.has("upacara_dinilai"):
		_nilai_upacara()

	# --- Jam pelajaran berjalan
	if G.jp > 0:
		var e := G.jadwal_sekarang()
		if not e.is_empty():
			var kunci := str(G.jp)
			if zona == G.lokasi_entri(e) and ag.is_empty():
				_tambah_flag("hadir_" + kunci, dm)
				if G.energi > 0.0:
					G.energi = maxf(0.0, G.energi - ENERGI_MENGAJAR_PER_MENIT * dm)
			elif kedinasan:
				_tambah_flag("bebas_" + kunci, dm)
	# --- Evaluasi JP yang sudah selesai
	_nilai_jp_selesai()

	# --- Agenda
	if not G.agenda.is_empty():
		_proses_agenda(dm)
	else:
		# pemulihan kecil saat jeda
		var f := G.fase()
		if f == "istirahat" or f == "ishoma":
			G.energi = minf(100.0, G.energi + 0.15 * dm)

	_cek_pemicu()
	if G.jp != jp_lama or G.fase() != fase_lama:
		G.time_changed.emit()
		G.state_changed.emit()

static func _tambah_flag(kunci: String, nilai: float) -> void:
	G.hari_flags[kunci] = float(G.hari_flags.get(kunci, 0.0)) + nilai

# ---------------------------------------------------------------- PENILAIAN
static func _nilai_upacara() -> void:
	G.hari_flags["upacara_dinilai"] = true
	var hadir := float(G.hari_flags.get("hadir_upacara", 0.0))
	var durasi := float(Data.UPACARA_SELESAI - Data.UPACARA_MULAI)
	if hadir >= durasi * AMBANG_HADIR:
		G.tambah_xp(XP_UPACARA)
		G.tambah_rep("pimpinan", 2)
		G.rekap["upacara"] = "hadir (+%d XP)" % XP_UPACARA
		G.catat("Mengikuti upacara bendera.")
		G.toast("Upacara bendera selesai. +%d XP." % XP_UPACARA, "ok")
	elif G.hari_flags.has("bebas_upacara"):
		G.rekap["upacara"] = "dibebaskan (kegiatan kedinasan)"
		G.catat("Dibebaskan dari upacara karena kegiatan kedinasan.")
	else:
		var n := G.kurangi_xp(PENALTI_UPACARA_XP)
		G.tambah_rep("pimpinan", -4)
		G.tambah_rep("guru", -1)
		G.rekap["upacara"] = "TIDAK ikut (-%d XP)" % n
		G.catat("Tidak mengikuti upacara bendera. XP -%d." % n)
		G.toast("Anda tidak mengikuti upacara bendera. XP -%d, reputasi turun." % n, "error")

static func _nilai_jp_selesai() -> void:
	for e in G.jadwal_hari(G.hari_idx):
		var j := int(e.get("jp", 0))
		var kunci := "nilai_%d" % j
		if G.hari_flags.has(kunci):
			continue
		if G.menit < float(Data.jp_selesai(G.hari_idx, j)):
			continue
		G.hari_flags[kunci] = true
		_nilai_jp(e, j)

static func _nilai_jp(e: Dictionary, j: int) -> void:
	var durasi := float(Data.jp_selesai(G.hari_idx, j) - Data.jp_mulai(G.hari_idx, j))
	var hadir := float(G.hari_flags.get("hadir_%d" % j, 0.0))
	var bebas := float(G.hari_flags.get("bebas_%d" % j, 0.0))
	var kelas := str(e.get("kelas", "?"))
	var praktikum := str(e.get("jenis", "teori")) == "praktikum"
	if hadir >= durasi * AMBANG_HADIR:
		var xp_n := XP_JP_PRAKTIKUM if praktikum else XP_JP
		if G.energi <= 0.0:
			xp_n = int(xp_n * 0.5)
		G.tambah_xp(xp_n)
		G.tambah_rep("siswa", 1)
		G.beban_jp += 1
		G.rekap["jp_ok"] = int(G.rekap.get("jp_ok", 0)) + 1
		G.catat("Mengajar %s di %s (JP %d%s)." % [str(e.get("mapel", G.mapel)), kelas, j, ", praktikum" if praktikum else ""])
		G.toast("JP %d • %s selesai. +%d XP." % [j, kelas, xp_n], "ok")
	elif bebas + hadir >= durasi * AMBANG_HADIR:
		G.rekap["catatan"].append("JP %d (%s) dibebaskan: kegiatan kedinasan." % [j, kelas])
		G.catat("JP %d (%s) dibebaskan karena kegiatan kedinasan." % [j, kelas])
		G.toast("JP %d dibebaskan (kegiatan kedinasan)." % j, "info")
	else:
		var n := G.kurangi_xp(PENALTI_JP_XP)
		G.tambah_rep("pimpinan", -2)
		G.tambah_rep("siswa", -1)
		G.rekap["jp_lewat"] = int(G.rekap.get("jp_lewat", 0)) + 1
		G.rekap["catatan"].append("JP %d (%s) tidak diajar." % [j, kelas])
		G.catat("Tidak mengajar JP %d di %s. XP -%d." % [j, kelas, n])
		G.toast("JP %d (%s) terlewat: guru tidak mengajar. XP -%d." % [j, kelas, n], "error")

# ---------------------------------------------------------------- AGENDA
## Mulai agenda umum. def: id, nama, lokasi, durasi, energi, kedinasan, luar, jenis, efek(optional).
static func _mulai_agenda(def: Dictionary) -> bool:
	if not G.agenda.is_empty():
		G.toast("Selesaikan dulu: %s." % str(G.agenda.get("nama", "")), "warn")
		return false
	if G.fase() == "upacara":
		G.toast("Sedang upacara bendera. Ikuti upacara di lapangan.", "warn")
		G.tujuan = "lapangan"
		return false
	var durasi := int(def.get("durasi", 30))
	if G.menit + float(durasi) > float(Data.MENIT_PULANG):
		G.toast("Waktu tidak cukup sebelum jam pulang 15:00.", "warn")
		return false
	var batas := int(def.get("batas_mulai", 0))
	if batas > 0 and G.menit > float(batas):
		G.toast("%s hanya bisa dimulai sebelum %s." % [str(def["nama"]), Data.fmt_jam(batas)], "warn")
		return false
	var lokasi := str(def.get("lokasi", ""))
	if lokasi != "" and G.zona != lokasi:
		G.tujuan = lokasi
		G.toast("Pergi ke %s dulu (ikuti penanda biru), lalu tekan E." % Data.lokasi_nama(lokasi), "warn")
		return false
	var energi_biaya := float(def.get("energi", 0.0))
	if energi_biaya > 0.0 and not G.kurangi_energi(energi_biaya):
		return false
	var ag := def.duplicate(true)
	ag["mulai"] = G.menit
	ag["selesai"] = G.menit + float(durasi)
	ag["lalai"] = 0.0
	G.agenda = ag
	G.tujuan = ""
	# Peringatan bentrok dengan JP mengajar
	var bentrok := _jp_bentrok(G.menit, G.menit + float(durasi))
	if not bentrok.is_empty():
		var daftar := ", ".join(bentrok.map(func(x): return "JP %d" % x))
		if bool(def.get("kedinasan", false)):
			G.toast("Bentrok dengan %s: dibebaskan karena kegiatan kedinasan." % daftar, "info")
		else:
			G.toast("PERINGATAN: bentrok dengan %s. Tidak mengajar akan mengurangi XP!" % daftar, "warn")
	G.toast("Mulai: %s (selesai %s)." % [str(def["nama"]), Data.fmt_jam(G.menit + float(durasi))], "ok")
	G.catat("Mulai %s." % str(def["nama"]))
	G.state_changed.emit()
	return true

## Daftar JP milik guru yang bertabrakan dengan rentang waktu.
static func _jp_bentrok(mulai: float, selesai: float) -> Array:
	var hasil: Array = []
	for e in G.jadwal_hari(G.hari_idx):
		var j := int(e.get("jp", 0))
		if float(Data.jp_selesai(G.hari_idx, j)) > mulai and float(Data.jp_mulai(G.hari_idx, j)) < selesai:
			hasil.append(j)
	return hasil

static func _proses_agenda(dm: float) -> void:
	var ag: Dictionary = G.agenda
	if G.menit >= float(ag["selesai"]) - 0.0001:
		_selesaikan_agenda()
		return
	var lokasi := str(ag.get("lokasi", ""))
	if lokasi != "" and not bool(ag.get("luar", false)) and G.zona != lokasi:
		ag["lalai"] = float(ag.get("lalai", 0.0)) + dm
		if float(ag["lalai"]) > TOLERANSI_LALAI:
			batalkan_agenda("Anda meninggalkan %s." % Data.lokasi_nama(lokasi))
	else:
		ag["lalai"] = 0.0

static func batalkan_agenda(alasan: String = "") -> void:
	if G.agenda.is_empty():
		return
	var nama := str(G.agenda.get("nama", "Kegiatan"))
	G.agenda = {}
	G.catat("%s dibatalkan. %s" % [nama, alasan])
	G.toast("%s dibatalkan. %s" % [nama, alasan], "error")
	G.state_changed.emit()

static func _selesaikan_agenda() -> void:
	var ag: Dictionary = G.agenda
	G.agenda = {}
	var jenis := str(ag.get("jenis", "kegiatan"))
	var nama := str(ag.get("nama", "Kegiatan"))
	match jenis:
		"kegiatan":
			var info := Data.kegiatan_info(str(ag.get("id", "")))
			if not info.is_empty():
				G.tambah_xp(int(info["xp"]))
				if int(info.get("uang", 0)) != 0:
					G.tambah_uang(int(info["uang"]))
				var rep: Dictionary = info.get("rep", {})
				for k in rep.keys():
					G.tambah_rep(str(k), int(rep[k]))
				G.catat_kegiatan(str(ag["id"]))
				if str(ag["id"]) == "pelatihan":
					G.jumlah_pelatihan += 1
				G.toast("%s selesai (+%d XP)." % [nama, int(info["xp"])], "ok")
			G.rekap["kegiatan"].append(nama)
		"rpp":
			G.tambah_rpp(str(ag.get("topik", "")))
			G.tambah_xp(XP_RPP)
			G.tambah_rep("pimpinan", 1)
			G.toast("RPP \"%s\" selesai (+%d XP)." % [str(ag.get("topik", "")), XP_RPP], "ok")
		"istirahat":
			G.tambah_energi(PEMULIHAN_ISTIRAHAT)
			G.toast("Istirahat selesai (+%d Energi)." % int(PEMULIHAN_ISTIRAHAT), "ok")
		"tugas":
			var efek: Dictionary = ag.get("efek", {})
			G.terapkan_efek(efek)
			G.tambah_xp(int(ag.get("xp", 0)))
			if G.target_tugas_jp() > 0:
				G.tugas_jp += float(ag.get("durasi", 45)) / float(Data.MENIT_PER_JP_TUGAS)
			G.toast("%s selesai (+%d XP)." % [nama, int(ag.get("xp", 0))], "ok")
			G.rekap["kegiatan"].append(nama)
		_:
			pass
	G.catat("Selesai: %s." % nama)
	G.state_changed.emit()
	G.time_changed.emit()

# ---------------------------------------------------------------- AKSI PEMAIN
static func bisa_kegiatan(id: String) -> bool:
	if G.sudah_kegiatan_hari_ini(id):
		return false
	var info := Data.kegiatan_info(id)
	if info.is_empty():
		return false
	var batas := int(info.get("batas_mulai", 0))
	if batas > 0 and G.menit > float(batas):
		return false
	return true

static func alasan_kegiatan(id: String) -> String:
	if G.sudah_kegiatan_hari_ini(id):
		return "Sudah diikuti hari ini"
	var info := Data.kegiatan_info(id)
	var batas := int(info.get("batas_mulai", 0))
	if batas > 0 and G.menit > float(batas):
		return "Hanya sebelum %s" % Data.fmt_jam(batas)
	return "Tidak tersedia"

static func mulai_kegiatan(id: String) -> bool:
	var info := Data.kegiatan_info(id)
	if info.is_empty():
		return false
	if G.sudah_kegiatan_hari_ini(id):
		G.toast("%s sudah diikuti hari ini." % str(info["nama"]), "info")
		return false
	var def := {
		"id": id, "jenis": "kegiatan", "nama": str(info["nama"]),
		"lokasi": str(info["lokasi"]), "durasi": int(info["durasi"]),
		"energi": float(info["energi"]), "kedinasan": bool(info.get("kedinasan", true)),
		"luar": bool(info.get("luar", false)), "batas_mulai": int(info.get("batas_mulai", 0)),
	}
	if _mulai_agenda(def):
		G.tandai_kegiatan_hari_ini(id)
		return true
	return false

static func biaya_rpp() -> float:
	return maxf(5.0, BIAYA_RPP - G.upgrade_laptop * 1.5 - G.upgrade_buku * 0.75)

static func topik_belum_dibuat() -> Array:
	var hasil: Array = []
	for t in Data.rpp_topik.get(G.mapel, []):
		if not G.rpp_selesai.has(t):
			hasil.append(t)
	return hasil

static func buat_rpp() -> bool:
	var sisa := topik_belum_dibuat()
	if sisa.is_empty():
		G.toast("Semua RPP semester ini sudah selesai.", "info")
		return false
	var topik := str(sisa[0])
	return _mulai_agenda({
		"id": "rpp", "jenis": "rpp", "nama": "Menyusun RPP: %s" % topik, "topik": topik,
		"lokasi": "ruang_guru", "durasi": DURASI_RPP, "energi": biaya_rpp(), "kedinasan": false, "luar": false,
	})

static func istirahat() -> bool:
	if G.energi >= 99.0:
		G.toast("Energi masih penuh.", "info")
		return false
	return _mulai_agenda({
		"id": "istirahat", "jenis": "istirahat", "nama": "Istirahat", "lokasi": "ruang_guru",
		"durasi": DURASI_ISTIRAHAT, "energi": 0.0, "kedinasan": false, "luar": false,
	})

## Tugas jabatan (Wakasek/Kepsek) dikerjakan di Ruang Guru (meja jabatan); tugas kedinasan.
static func kerjakan_tugas(tugas: Dictionary) -> bool:
	var efek: Dictionary = tugas.get("efek", {})
	if efek.has("uang") and int(efek["uang"]) < 0 and G.uang < absi(int(efek["uang"])):
		G.toast("Dana tidak cukup untuk tugas ini.", "warn")
		return false
	var durasi := Data.MENIT_PER_JP_TUGAS if G.jabatan != "Kepala Sekolah" else 60
	return _mulai_agenda({
		"id": "tugas_" + str(tugas.get("id", "")), "jenis": "tugas", "nama": str(tugas.get("nama", "Tugas")),
		"lokasi": "ruang_guru", "durasi": durasi, "energi": float(tugas.get("energi", 10.0)) * 0.6,
		"kedinasan": true, "luar": false, "efek": efek, "xp": int(tugas.get("xp", 0)),
	})

static func promosi(tujuan: String) -> bool:
	return G.ajukan(tujuan)

# ---------------------------------------------------------------- TUJUAN / PETUNJUK
## Petunjuk tujuan saat ini: {"zona": String, "teks": String, "mendesak": bool} atau {}.
static func tujuan_saat_ini() -> Dictionary:
	var ag: Dictionary = G.agenda
	if not ag.is_empty():
		var lokasi := str(ag.get("lokasi", ""))
		if bool(ag.get("luar", false)):
			return {"zona": "", "teks": "%s — selesai %s" % [str(ag["nama"]), Data.fmt_jam(float(ag["selesai"]))], "mendesak": false}
		return {"zona": lokasi, "teks": "%s di %s — selesai %s" % [str(ag["nama"]), Data.lokasi_nama(lokasi), Data.fmt_jam(float(ag["selesai"]))], "mendesak": false}
	if G.hari_idx == 0 and G.menit < float(Data.UPACARA_SELESAI) and G.menit >= float(Data.MENIT_MULAI_HARI):
		var mendesak := G.menit >= float(Data.UPACARA_MULAI) and G.zona != "lapangan"
		return {"zona": "lapangan", "teks": "Upacara Bendera 07:00–08:00: menuju Lapangan", "mendesak": mendesak}
	var e := G.jadwal_sekarang()
	if not e.is_empty():
		var lok := G.lokasi_entri(e)
		var sedia := G.zona == lok
		var teks := "JP %d • %s • %s" % [G.jp, str(e["kelas"]), ("mengajar di " if sedia else "SEGERA ke ") + Data.lokasi_nama(lok)]
		return {"zona": lok, "teks": teks, "mendesak": not sedia}
	var nxt := G.jadwal_berikutnya()
	if not nxt.is_empty() and float(nxt["mulai"]) - G.menit <= 12.0 and float(nxt["mulai"]) > G.menit:
		var lok2 := G.lokasi_entri(nxt)
		return {"zona": lok2, "teks": "Bersiap JP %d (%s) %s: menuju %s" % [int(nxt["jp"]), str(nxt["kelas"]), Data.fmt_jam(float(nxt["mulai"])), Data.lokasi_nama(lok2)], "mendesak": false}
	if G.tujuan != "":
		return {"zona": G.tujuan, "teks": "Tujuan: %s" % Data.lokasi_nama(G.tujuan), "mendesak": false}
	return {}

# ---------------------------------------------------------------- PEMICU EVENT
static func _cek_pemicu() -> void:
	var f := G.fase()
	if f == "upacara" or f == "pra" or f == "pulang":
		return
	if not G.agenda.is_empty() and bool(G.agenda.get("luar", false)):
		return
	var hb := _hari_besar_aktif()
	if not hb.is_empty():
		G.flags[hb["kunci"]] = true
		var sk: Dictionary = (hb["data"]["skenario"] as Dictionary).duplicate(true)
		sk["judul"] = str(hb["data"]["nama"])
		G.skenario_diminta.emit(sk)
		return
	if int(G.hari_flags.get("event_n", 0)) >= MAKS_EVENT_HARI or Data.event_random.is_empty():
		return
	if randf() < PELUANG_EVENT_PER_MENIT:
		G.hari_flags["event_n"] = int(G.hari_flags.get("event_n", 0)) + 1
		var ev: Dictionary = Data.event_random[randi() % Data.event_random.size()]
		G.skenario_diminta.emit({"judul": "Kejadian di Sekolah", "teks": ev["teks"], "opsi": ev["opsi"]})

## Hari besar ke-i muncul Rabu setelah 10:00 pada minggu ke-(3 + 3i) tiap semester, sekali.
static func _hari_besar_aktif() -> Dictionary:
	if G.hari_idx != 2 or G.menit < 600.0:
		return {}
	var minggu_sem := ((G.minggu - 1) % G.MINGGU_PER_SEMESTER) + 1
	for i in range(Data.hari_besar.size()):
		if minggu_sem != 3 + 3 * i:
			continue
		var data: Dictionary = Data.hari_besar[i]
		var kunci := "hb_%s_%d" % [str(data["id"]), G.minggu]
		if G.flags.has(kunci):
			continue
		return {"kunci": kunci, "data": data}
	return {}

# ---------------------------------------------------------------- PULANG
static func waktunya_pulang() -> bool:
	return G.menit >= float(Data.MENIT_PULANG) - 0.0001

## Tampilkan rekap pulang 15:00; setelah ditutup hari berganti. Idempoten per hari.
static func rekap_pulang() -> void:
	if not waktunya_pulang() or G.hari_flags.has("rekap_pulang"):
		return
	G.hari_flags["rekap_pulang"] = true
	_nilai_jp_selesai()
	if not G.agenda.is_empty():
		G.agenda = {}
	var teks := G.rekap_teks()
	G.skenario_diminta.emit({
		"judul": "Waktu Pulang • 15:00",
		"teks": teks,
		"opsi": [{"label": "Pulang ke rumah", "efek": {}}],
		"setelah": SchoolSim.lanjut_hari_baru,
	})

static func lanjut_hari_baru() -> void:
	G.hari_baru()
	G.simpan(0, true)
