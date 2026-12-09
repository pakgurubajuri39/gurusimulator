extends Node
## g.gd — Global state permainan (autoload "G").
## Profil guru, waktu nyata-semu (menit sejak 00:00), statistik, jenjang karier,
## agenda kegiatan, progres, serta simpan/muat (berkas user:// + localStorage di web).

signal state_changed
signal time_changed
signal toast_requested(teks: String, jenis: String)
signal simpan_selesai(slot: int, berhasil: bool)
signal promosi_tersedia
signal akreditasi_berubah(nilai: int)
## Diminta school_sim saat ada event acak / hari besar / rekap hari; tampil sebagai kartu keputusan.
signal skenario_diminta(skenario: Dictionary)
## Diminta panel Pengaturan; main kembali ke layar judul.
signal minta_judul

const HARI: Array = ["Senin", "Selasa", "Rabu", "Kamis", "Jumat"]
const JP_PER_HARI := 8
const SLOT_MAKS := 3
const PATH_UTAMA := "user://save_guru.json"
const LS_PREFIX := "sgs_save_"
const MINGGU_PER_SEMESTER := 20

# ---- Profil ----
var nama := "Budi Santoso"
var gender := "pria"  # "pria" | "wanita"
var mapel := "Biologi"

# ---- Waktu ----
var minggu := 1
var semester := 1
var hari_idx := 0
var menit := 375.0  # menit sejak 00:00 (06:15 = guru tiba)
var jp := 0  # JP aktif saat ini (0 = bukan jam pelajaran); dihitung school_sim
var kecepatan := 1  # pengali waktu: 1, 2, 4

# ---- Statistik ----
var xp := 0
var energi := 100.0
var uang := 0
var rep_siswa := 50
var rep_guru := 50
var rep_pimpinan := 50

# ---- Karier ----
var jabatan := "Guru"  # "Guru" | "Wakasek Kurikulum" | "Wakasek Kesiswaan" | "Kepala Sekolah"
var pangkat_idx := 0  # indeks Data.jenjang (hanya berlaku utk jabatan "Guru")
var minggu_jabatan := 1  # minggu ketika jabatan sekarang dimulai
var jumlah_pelatihan := 0
var pengajuan: Dictionary = {}  # {"tujuan","nama","selesai"} atau kosong
var beban_jp := 0  # JP mengajar terlaksana minggu ini
var tugas_jp := 0.0  # JP-setara tugas Wakasek terlaksana minggu ini

# ---- Sekolah ----
var akreditasi := 60
var anggaran := 55000000

# ---- Progres ----
var rpp_selesai: Array = []
var rpp_target := 4
var kegiatan_log: Array = []  # id kegiatan, maks 40 entri
var panitia: Dictionary = {}
var flags: Dictionary = {}
var hari_flags: Dictionary = {}  # direset tiap hari
var riwayat: Array = []
var ending_tercapai := false
var endless := false
## Jadwal mingguan: {"0": [{"jp":1,"kelas":"X-1","mapel":"Biologi","jenis":"teori"}, ...], ...}
var jadwal: Dictionary = {}
## Agenda aktif: {"id","nama","lokasi","mulai","selesai","kedinasan","luar","jenis"} atau kosong.
var agenda: Dictionary = {}
## Rekap hari berjalan.
var rekap: Dictionary = {}
## Zona tempat guru berada sekarang (diisi SchoolView tiap frame): "kelas","lab","ruang_guru","aula","gerbang","lapangan","" (halaman).
var zona := ""
## Tujuan manual (penanda lokasi) yang dipasang pemain dari panel; tidak disimpan.
var tujuan := ""
## Jumlah siswa yang sedang duduk/berdiri di ruang tempat guru mengajar (diisi SiswaCrowd, tidak disimpan).
var siswa_hadir := 0

# ---- Perangkat/opsional ----
var upgrade_laptop := 0
var upgrade_buku := 0

# ================================================================ LIFECYCLE
func _ready() -> void:
	_setup_input()
	reset_state()

func _setup_input() -> void:
	var peta := {
		"gerak_depan": [KEY_W, KEY_UP],
		"gerak_belakang": [KEY_S, KEY_DOWN],
		"gerak_kiri": [KEY_A, KEY_LEFT],
		"gerak_kanan": [KEY_D, KEY_RIGHT],
		"interaksi": [KEY_E, KEY_ENTER],
		"menu": [KEY_ESCAPE],
		"lari": [KEY_SHIFT],
		"kamera_kiri": [KEY_Q],
		"kamera_kanan": [KEY_R],
	}
	for aksi in peta.keys():
		if not InputMap.has_action(aksi):
			InputMap.add_action(aksi)
		for kc in peta[aksi]:
			var ev := InputEventKey.new()
			ev.physical_keycode = kc
			if not InputMap.action_has_event(aksi, ev):
				InputMap.action_add_event(aksi, ev)

# ================================================================ STATE
func reset_state() -> void:
	minggu = 1
	semester = 1
	hari_idx = 0
	menit = float(Data.MENIT_MULAI_HARI)
	jp = 0
	kecepatan = 1

	xp = 0
	energi = 100.0
	uang = 0
	rep_siswa = 50
	rep_guru = 50
	rep_pimpinan = 50

	jabatan = "Guru"
	pangkat_idx = 0
	minggu_jabatan = 1
	jumlah_pelatihan = 0
	pengajuan = {}
	beban_jp = 0
	tugas_jp = 0.0

	akreditasi = 60
	anggaran = 55000000

	rpp_selesai = []
	rpp_target = 4
	kegiatan_log = []
	panitia = {}
	flags = {}
	hari_flags = {}
	riwayat = []
	ending_tercapai = false
	endless = false
	jadwal = {}
	agenda = {}
	_rekap_baru()
	upgrade_laptop = 0
	upgrade_buku = 0

	state_changed.emit()

func new_game(nama_guru: String = "Guru Baru", jenis_kelamin: String = "pria", mapel_pilihan: String = "Biologi") -> void:
	reset_state()
	var bersih := nama_guru.strip_edges()
	nama = bersih if bersih != "" else "Guru Baru"
	gender = jenis_kelamin if jenis_kelamin in ["pria", "wanita"] else "pria"
	mapel = mapel_pilihan if mapel_pilihan in Data.mapel_list else "Biologi"
	uang = 3500000
	buat_jadwal()
	catat("Memulai karier sebagai guru %s di SMA Nusantara." % mapel)
	state_changed.emit()
	time_changed.emit()

func panggilan() -> String:
	return ("Pak " if gender == "pria" else "Bu ") + nama

func panggilan_nama() -> String:
	return ("Pak " if gender == "pria" else "Bu ") + nama.split(" ")[0]

# ================================================================ JADWAL
func _kandidat_blok(hari: int) -> Array:
	# Blok JP berurutan yang tidak melewati jam istirahat.
	if hari == 0:
		return [[1, 2], [3, 4], [5], [6, 7]]
	return [[1, 2], [3], [4, 5], [6], [7, 8]]

## Jadwal mingguan mengikuti beban JP jabatan; stabil per semester (seperti jadwal sekolah nyata).
func buat_jadwal() -> void:
	jadwal = {}
	for d in range(HARI.size()):
		jadwal[str(d)] = []
	var total := max_jp()
	if total <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash("%s|%s|%d" % [nama, jabatan, semester]))
	var pool: Array = []
	for d in range(HARI.size()):
		for blk in _kandidat_blok(d):
			pool.append([d, (blk as Array).duplicate(), rng.randf()])
	var per_hari: Array = [0, 0, 0, 0, 0]
	var kelas_pool: Array = Data.kelas_list.duplicate()
	var terpakai := 0
	var ki := rng.randi() % kelas_pool.size()
	var berlab := Data.mapel_berlab(mapel)
	while terpakai < total and not pool.is_empty():
		pool.sort_custom(func(a, b):
			if per_hari[a[0]] != per_hari[b[0]]:
				return per_hari[a[0]] < per_hari[b[0]]
			return a[2] < b[2])
		var pilih: Array = pool.pop_front()
		var d: int = pilih[0]
		var blk: Array = pilih[1]
		while blk.size() > total - terpakai:
			blk.pop_back()
		if blk.is_empty():
			continue
		var kelas := str(kelas_pool[ki % kelas_pool.size()])
		ki += 1
		var jenis := "praktikum" if (berlab and blk.size() >= 2 and rng.randf() < 0.45) else "teori"
		for j in blk:
			(jadwal[str(d)] as Array).append({"jp": int(j), "kelas": kelas, "mapel": mapel, "jenis": jenis})
		per_hari[d] += blk.size()
		terpakai += blk.size()
	for d in range(HARI.size()):
		(jadwal[str(d)] as Array).sort_custom(func(a, b): return int(a["jp"]) < int(b["jp"]))

func jadwal_hari(idx: int) -> Array:
	var v: Variant = jadwal.get(str(idx), [])
	return v if v is Array else []

func jadwal_jp(hari: int, jp_index: int) -> Dictionary:
	for e in jadwal_hari(hari):
		if int(e.get("jp", 0)) == jp_index:
			return e
	return {}

## Entri mengajar pada JP aktif saat ini, atau {} bila tidak ada.
func jadwal_sekarang() -> Dictionary:
	if jp <= 0:
		return {}
	return jadwal_jp(hari_idx, jp)

## Lokasi (id zona) tempat sebuah entri jadwal harus dilaksanakan.
func lokasi_entri(e: Dictionary) -> String:
	return "lab" if str(e.get("jenis", "teori")) == "praktikum" else "kelas"

## JP mengajar berikutnya hari ini (setelah menit sekarang) atau {}.
func jadwal_berikutnya() -> Dictionary:
	for e in jadwal_hari(hari_idx):
		var j := int(e.get("jp", 0))
		if Data.jp_selesai(hari_idx, j) > menit:
			var salin: Dictionary = (e as Dictionary).duplicate()
			salin["mulai"] = Data.jp_mulai(hari_idx, j)
			salin["selesai"] = Data.jp_selesai(hari_idx, j)
			return salin
	return {}

# ================================================================ WAKTU
func hari_ini() -> String:
	return str(HARI[hari_idx])

func jam_sekarang() -> String:
	return Data.fmt_jam(menit)

func label_waktu() -> String:
	return "%s %s" % [hari_ini(), jam_sekarang()]

func label_waktu_lengkap() -> String:
	return "Semester %d • Minggu %d • %s" % [semester, minggu, label_waktu()]

func fase() -> String:
	return Data.fase_pada(hari_idx, menit)

func label_pangkat() -> String:
	return str(Data.jenjang[clampi(pangkat_idx, 0, Data.jenjang.size() - 1)]["nama"])

func label_jabatan() -> String:
	if jabatan == "Guru":
		return "%s (%s)" % [label_pangkat(), mapel]
	return jabatan

func _rekap_baru() -> void:
	rekap = {"jp_ok": 0, "jp_lewat": 0, "xp": 0, "upacara": "", "kegiatan": [], "catatan": []}

## Mulai hari baru: guru tiba di gerbang pukul 06:15.
func mulai_hari() -> void:
	menit = float(Data.MENIT_MULAI_HARI)
	jp = 0
	hari_flags = {}
	agenda = {}
	_rekap_baru()
	time_changed.emit()
	state_changed.emit()

## Dipanggil setelah rekap pulang 15:00 ditutup.
func hari_baru() -> void:
	energi = minf(100.0, energi + 50.0)
	hari_idx += 1
	if hari_idx >= HARI.size():
		hari_idx = 0
		minggu += 1
		_akhir_minggu()
	mulai_hari()
	cek_promosi()

func _akhir_minggu() -> void:
	# Gaji mingguan (1/4 gaji bulanan + tunjangan)
	var gaji := int((gaji_bulanan() + tunjangan_jabatan()) / 4)
	uang += gaji
	catat("Gaji mingguan diterima: %s." % UIKit.rupiah(gaji))

	# Audit kelengkapan RPP
	if rpp_selesai.size() < rpp_target:
		var kurang := rpp_target - rpp_selesai.size()
		tambah_rep("pimpinan", -3 * kurang)
		catat("Supervisi: %d RPP belum lengkap, Reputasi Pimpinan turun." % kurang)
	else:
		tambah_rep("pimpinan", 3)

	# Audit beban tugas Wakasek (setara 12 JP)
	var target := target_tugas_jp()
	if target > 0:
		if tugas_jp + 0.01 < float(target):
			tambah_rep("pimpinan", -3)
			catat("Tugas Wakasek minggu ini baru %.1f dari %d JP." % [tugas_jp, target])
		else:
			tambah_rep("pimpinan", 3)

	beban_jp = 0
	tugas_jp = 0.0

	# Semester berganti tiap 20 minggu
	if (minggu - 1) % MINGGU_PER_SEMESTER == 0 and minggu > 1:
		semester += 1
		rpp_selesai = []
		rpp_target = 4
		catat("Semester baru dimulai. Target RPP direset.")
		buat_jadwal()

	proses_pengajuan()

# ================================================================ STATISTIK
func kurangi_energi(jumlah: float) -> bool:
	if energi < jumlah:
		toast("Energi tidak cukup. Istirahat dulu di Ruang Guru.", "warn")
		return false
	energi = maxf(0.0, energi - jumlah)
	state_changed.emit()
	return true

func tambah_energi(jumlah: float) -> void:
	energi = clampf(energi + jumlah, 0.0, 100.0)
	state_changed.emit()

func tambah_xp(jumlah: int) -> void:
	var n := maxi(0, jumlah)
	xp += n
	rekap["xp"] = int(rekap.get("xp", 0)) + n
	state_changed.emit()

## Penalti XP (tidak mengajar, tidak ikut upacara, dst). XP tidak turun di bawah 0.
func kurangi_xp(jumlah: int) -> int:
	var n := mini(maxi(0, jumlah), xp)
	xp -= n
	rekap["xp"] = int(rekap.get("xp", 0)) - n
	state_changed.emit()
	return n

func tambah_uang(jumlah: int) -> void:
	uang = maxi(0, uang + jumlah)
	state_changed.emit()

func tambah_rep(kanal: String, jumlah: int) -> void:
	match kanal:
		"siswa":
			rep_siswa = clampi(rep_siswa + jumlah, 0, 100)
		"guru":
			rep_guru = clampi(rep_guru + jumlah, 0, 100)
		"pimpinan":
			rep_pimpinan = clampi(rep_pimpinan + jumlah, 0, 100)
		_:
			pass
	state_changed.emit()

func tambah_akreditasi(jumlah: int) -> void:
	akreditasi = clampi(akreditasi + jumlah, 0, 100)
	akreditasi_berubah.emit(akreditasi)
	state_changed.emit()
	cek_ending()

func rep_total() -> int:
	return int((rep_siswa + rep_guru + rep_pimpinan) / 3.0)

## Terapkan dictionary efek: uang, xp (boleh negatif), energi, akreditasi, rep_*.
func terapkan_efek(efek: Dictionary) -> void:
	for k in efek.keys():
		var v: int = int(efek[k])
		match str(k):
			"uang":
				tambah_uang(v)
			"xp":
				if v >= 0:
					tambah_xp(v)
				else:
					kurangi_xp(-v)
			"energi":
				tambah_energi(float(v))
			"akreditasi":
				tambah_akreditasi(v)
			"rep_siswa":
				tambah_rep("siswa", v)
			"rep_guru":
				tambah_rep("guru", v)
			"rep_pimpinan":
				tambah_rep("pimpinan", v)
			_:
				pass

# ================================================================ KARIER
func max_jp() -> int:
	match jabatan:
		"Kepala Sekolah":
			return 0
		"Wakasek Kurikulum", "Wakasek Kesiswaan":
			return 12  # separuh beban: 12 JP lainnya adalah tugas Wakasek
		_:
			return 24

func sisa_jp() -> int:
	return maxi(0, max_jp() - beban_jp)

## Target tugas Wakasek per minggu (setara JP).
func target_tugas_jp() -> int:
	if jabatan == "Wakasek Kurikulum" or jabatan == "Wakasek Kesiswaan":
		return Data.BEBAN_TUGAS_WAKASEK
	return 0

func total_beban_jp() -> int:
	return max_jp() + target_tugas_jp()

func gaji_bulanan() -> int:
	match jabatan:
		"Kepala Sekolah":
			return 12000000
		"Wakasek Kurikulum", "Wakasek Kesiswaan":
			return 8500000
		_:
			return 5000000 + pangkat_idx * 750000

func tunjangan_jabatan() -> int:
	match jabatan:
		"Kepala Sekolah":
			return 4500000
		"Wakasek Kurikulum", "Wakasek Kesiswaan":
			return 2500000
		_:
			return 0

func _syarat_item(teks: String, ok: bool) -> Dictionary:
	return {"teks": teks, "ok": ok}

## Evaluasi syarat kenaikan. tujuan: "pangkat" | "kurikulum" | "kesiswaan" | "kepsek".
## Hasil: {"ada": bool, "ok": bool, "nama": String, "proses": int, "daftar": Array[{teks, ok}]}
func syarat_tujuan(tujuan: String) -> Dictionary:
	var hasil := {"ada": false, "ok": false, "nama": "", "proses": 0, "daftar": []}
	var req: Dictionary = {}
	var daftar: Array = []
	match tujuan:
		"pangkat":
			if jabatan != "Guru" or pangkat_idx + 1 >= Data.jenjang.size():
				return hasil
			req = Data.jenjang[pangkat_idx + 1]
			hasil["nama"] = str(req["nama"])
		"kurikulum", "kesiswaan":
			if jabatan != "Guru":
				return hasil
			req = Data.syarat_wakasek
			hasil["nama"] = "Wakasek Kurikulum" if tujuan == "kurikulum" else "Wakasek Kesiswaan"
			var min_p := int(req.get("pangkat_min", 0))
			daftar.append(_syarat_item("Pangkat minimal %s" % str(Data.jenjang[min_p]["nama"]), pangkat_idx >= min_p))
		"kepsek":
			if jabatan != "Wakasek Kurikulum" and jabatan != "Wakasek Kesiswaan":
				return hasil
			req = Data.syarat_kepsek
			hasil["nama"] = "Kepala Sekolah"
			var lama := minggu - minggu_jabatan
			daftar.append(_syarat_item("Menjabat Wakasek %d minggu (sekarang %d)" % [int(req["minggu_menjabat"]), lama], lama >= int(req["minggu_menjabat"])))
		_:
			return hasil
	hasil["ada"] = true
	hasil["proses"] = int(req.get("proses", 1))
	daftar.append(_syarat_item("XP %d (sekarang %d)" % [int(req["xp"]), xp], xp >= int(req["xp"])))
	daftar.append(_syarat_item("Masa kerja minggu ke-%d (sekarang %d)" % [int(req["minggu"]), minggu], minggu >= int(req["minggu"])))
	daftar.append(_syarat_item("Reputasi Pimpinan %d (sekarang %d)" % [int(req["rep"]), rep_pimpinan], rep_pimpinan >= int(req["rep"])))
	daftar.append(_syarat_item("Pelatihan %d kali (sekarang %d)" % [int(req["pelatihan"]), jumlah_pelatihan], jumlah_pelatihan >= int(req["pelatihan"])))
	var semua := true
	for d in daftar:
		if not d["ok"]:
			semua = false
	hasil["daftar"] = daftar
	hasil["ok"] = semua
	return hasil

## Ajukan kenaikan: SK diproses beberapa minggu sebelum berlaku.
func ajukan(tujuan: String) -> bool:
	if not pengajuan.is_empty():
		toast("Pengajuan %s masih diproses." % str(pengajuan.get("nama", "")), "warn")
		return false
	var s := syarat_tujuan(tujuan)
	if not s["ada"] or not s["ok"]:
		toast("Syarat kenaikan belum terpenuhi.", "warn")
		return false
	pengajuan = {"tujuan": tujuan, "nama": s["nama"], "selesai": minggu + int(s["proses"])}
	catat("Mengajukan kenaikan ke %s. SK diproses sampai minggu %d." % [s["nama"], pengajuan["selesai"]])
	toast("Pengajuan %s dikirim. SK keluar minggu ke-%d." % [s["nama"], pengajuan["selesai"]], "ok")
	state_changed.emit()
	return true

## Dipanggil tiap akhir minggu: terbitkan SK bila waktunya tiba dan syarat masih terpenuhi.
func proses_pengajuan() -> void:
	if pengajuan.is_empty():
		return
	if minggu < int(pengajuan.get("selesai", 0)):
		return
	var tujuan := str(pengajuan.get("tujuan", ""))
	var s := syarat_tujuan(tujuan)
	var nama_t := str(pengajuan.get("nama", ""))
	pengajuan = {}
	if not s["ada"] or not s["ok"]:
		catat("Pengajuan %s ditolak: syarat tidak lagi terpenuhi." % nama_t)
		toast("Pengajuan %s ditolak (syarat tidak lagi terpenuhi)." % nama_t, "warn")
		return
	_terapkan_kenaikan(tujuan)

func _terapkan_kenaikan(tujuan: String) -> void:
	match tujuan:
		"pangkat":
			pangkat_idx = mini(pangkat_idx + 1, Data.jenjang.size() - 1)
			catat("SK Kenaikan Pangkat diterima: %s." % label_pangkat())
			toast("SK diterima! Anda kini %s." % label_pangkat(), "ok")
		"kurikulum":
			jabatan = "Wakasek Kurikulum"
		"kesiswaan":
			jabatan = "Wakasek Kesiswaan"
		"kepsek":
			jabatan = "Kepala Sekolah"
		_:
			return
	if tujuan != "pangkat":
		minggu_jabatan = minggu
		beban_jp = 0
		tugas_jp = 0.0
		riwayat.append({"jabatan": jabatan, "minggu": minggu, "xp": xp,
			"waktu": Time.get_datetime_string_from_system()})
		catat("SK Promosi Jabatan diterima: %s." % jabatan)
		toast("SK diterima! Anda kini %s." % jabatan, "ok")
		buat_jadwal()
	state_changed.emit()

## Langsung terapkan (dipakai tes / cheat); tidak melewati proses SK.
func promosikan(tujuan: String) -> void:
	_terapkan_kenaikan(tujuan)

func cek_promosi() -> void:
	if not pengajuan.is_empty():
		return
	for t in ["pangkat", "kurikulum", "kesiswaan", "kepsek"]:
		var s := syarat_tujuan(t)
		if s["ada"] and s["ok"]:
			var kunci := "info_syarat_%s_%s" % [t, jabatan]
			if not flags.has(kunci):
				flags[kunci] = true
				promosi_tersedia.emit()
			return

func cek_ending() -> void:
	if ending_tercapai or endless:
		return
	if jabatan == "Kepala Sekolah" and akreditasi >= 90:
		ending_tercapai = true
		catat("Sekolah meraih Akreditasi A (Unggul).")

# ================================================================ PROGRES
func catat(teks: String) -> void:
	riwayat.append({"minggu": minggu, "hari": hari_ini(), "jam": jam_sekarang(), "teks": teks})
	while riwayat.size() > 60:
		riwayat.pop_front()

func catat_kegiatan(id: String) -> void:
	kegiatan_log.append(id)
	while kegiatan_log.size() > 40:
		kegiatan_log.pop_front()

func sudah_kegiatan_hari_ini(id: String) -> bool:
	return hari_flags.has("kg_" + id)

func tandai_kegiatan_hari_ini(id: String) -> void:
	hari_flags["kg_" + id] = true

func tambah_rpp(judul: String) -> void:
	if not rpp_selesai.has(judul):
		rpp_selesai.append(judul)

func rpp_kurang() -> int:
	return maxi(0, rpp_target - rpp_selesai.size())

func toast(teks: String, jenis := "info") -> void:
	toast_requested.emit(teks, jenis)

## Ringkasan hari untuk kartu "Waktu Pulang".
func rekap_teks() -> String:
	var baris: Array = []
	baris.append("Hari %s, minggu %d. Jam pulang 15:00 telah tiba." % [hari_ini(), minggu])
	var up := str(rekap.get("upacara", ""))
	if up != "":
		baris.append("Upacara bendera: " + up)
	baris.append("JP terlaksana: %d  •  JP terlewat: %d" % [int(rekap.get("jp_ok", 0)), int(rekap.get("jp_lewat", 0))])
	var kg: Array = rekap.get("kegiatan", [])
	if not kg.is_empty():
		baris.append("Kegiatan: " + ", ".join(kg))
	baris.append("Perubahan XP hari ini: %+d  (total %d)" % [int(rekap.get("xp", 0)), xp])
	for c in rekap.get("catatan", []):
		baris.append("• " + str(c))
	return "\n".join(baris)

# ================================================================ SIMPAN/MUAT
func slot_path(slot: int) -> String:
	if slot <= 0:
		return PATH_UTAMA
	return "user://save_slot_%d.json" % slot

func to_dict() -> Dictionary:
	return {
		"versi": 2,
		"nama": nama, "gender": gender, "mapel": mapel,
		"minggu": minggu, "semester": semester, "hari_idx": hari_idx, "menit": menit,
		"kecepatan": kecepatan,
		"xp": xp, "energi": energi, "uang": uang,
		"rep_siswa": rep_siswa, "rep_guru": rep_guru, "rep_pimpinan": rep_pimpinan,
		"jabatan": jabatan, "pangkat_idx": pangkat_idx, "minggu_jabatan": minggu_jabatan,
		"jumlah_pelatihan": jumlah_pelatihan, "pengajuan": pengajuan,
		"beban_jp": beban_jp, "tugas_jp": tugas_jp,
		"akreditasi": akreditasi, "anggaran": anggaran,
		"rpp_selesai": rpp_selesai, "rpp_target": rpp_target,
		"kegiatan_log": kegiatan_log, "panitia": panitia, "flags": flags, "hari_flags": hari_flags,
		"riwayat": riwayat, "ending_tercapai": ending_tercapai, "endless": endless,
		"jadwal": jadwal, "rekap": rekap,
		"upgrade_laptop": upgrade_laptop, "upgrade_buku": upgrade_buku,
		"waktu_simpan": Time.get_datetime_string_from_system(),
	}

func from_dict(d: Dictionary) -> void:
	nama = str(d.get("nama", "Guru Baru"))
	gender = str(d.get("gender", "pria"))
	mapel = str(d.get("mapel", "Biologi"))
	minggu = int(d.get("minggu", 1))
	semester = int(d.get("semester", 1))
	hari_idx = clampi(int(d.get("hari_idx", 0)), 0, HARI.size() - 1)
	menit = clampf(float(d.get("menit", Data.MENIT_MULAI_HARI)), 300.0, float(Data.MENIT_PULANG))
	kecepatan = clampi(int(d.get("kecepatan", 1)), 1, 4)
	xp = int(d.get("xp", 0))
	energi = clampf(float(d.get("energi", 100.0)), 0.0, 100.0)
	uang = int(d.get("uang", 0))
	rep_siswa = int(d.get("rep_siswa", 50))
	rep_guru = int(d.get("rep_guru", 50))
	rep_pimpinan = int(d.get("rep_pimpinan", 50))
	jabatan = str(d.get("jabatan", "Guru"))
	pangkat_idx = clampi(int(d.get("pangkat_idx", 0)), 0, Data.jenjang.size() - 1)
	minggu_jabatan = int(d.get("minggu_jabatan", 1))
	jumlah_pelatihan = int(d.get("jumlah_pelatihan", 0))
	pengajuan = _as_dict(d.get("pengajuan", {}))
	beban_jp = int(d.get("beban_jp", 0))
	tugas_jp = float(d.get("tugas_jp", 0.0))
	akreditasi = int(d.get("akreditasi", 60))
	anggaran = int(d.get("anggaran", 55000000))
	rpp_selesai = _as_array(d.get("rpp_selesai", []))
	rpp_target = int(d.get("rpp_target", 4))
	kegiatan_log = _as_array(d.get("kegiatan_log", []))
	panitia = _as_dict(d.get("panitia", {}))
	flags = _as_dict(d.get("flags", {}))
	hari_flags = _as_dict(d.get("hari_flags", {}))
	riwayat = _as_array(d.get("riwayat", []))
	ending_tercapai = bool(d.get("ending_tercapai", false))
	endless = bool(d.get("endless", false))
	jadwal = _as_dict(d.get("jadwal", {}))
	if jadwal.is_empty():
		buat_jadwal()
	agenda = {}  # agenda tidak dilanjutkan setelah muat
	_rekap_baru()
	var rk := _as_dict(d.get("rekap", {}))
	for k in rk.keys():
		rekap[k] = rk[k]
	upgrade_laptop = int(d.get("upgrade_laptop", 0))
	upgrade_buku = int(d.get("upgrade_buku", 0))
	jp = Data.jp_pada(hari_idx, menit)
	state_changed.emit()
	time_changed.emit()

func _as_array(v: Variant) -> Array:
	if v is Array:
		return v
	return []

func _as_dict(v: Variant) -> Dictionary:
	if v is Dictionary:
		return v
	return {}

# ---- Penyimpanan: berkas user:// (+ localStorage pada versi web) ----
func _web() -> bool:
	return OS.has_feature("web")

func _ls() -> Variant:
	if not _web():
		return null
	return JavaScriptBridge.get_interface("localStorage")

func _tulis_data(slot: int, teks: String) -> bool:
	var ok := false
	var f := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if f != null:
		f.store_string(teks)
		f.close()
		ok = true
	var ls: Variant = _ls()
	if ls != null:
		ls.setItem(LS_PREFIX + str(slot), teks)
		ok = true
	return ok

func _baca_data(slot: int) -> String:
	var ls: Variant = _ls()
	if ls != null:
		var v: Variant = ls.getItem(LS_PREFIX + str(slot))
		if v != null and str(v) != "":
			return str(v)
	var path := slot_path(slot)
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var teks := f.get_as_text()
			f.close()
			return teks
	return ""

func _hapus_data(slot: int) -> void:
	var path := slot_path(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var ls: Variant = _ls()
	if ls != null:
		ls.removeItem(LS_PREFIX + str(slot))

func simpan(slot: int = 0, senyap: bool = false) -> bool:
	var ok := _tulis_data(slot, JSON.stringify(to_dict(), "\t"))
	simpan_selesai.emit(slot, ok)
	if not ok:
		toast("Gagal menyimpan permainan.", "error")
		return false
	if not senyap:
		toast("Permainan disimpan ke slot %d%s." % [slot, " (localStorage)" if _web() else ""], "ok")
	return true

func muat(slot: int = 0) -> bool:
	var teks := _baca_data(slot)
	if teks == "":
		toast("Slot %d belum memiliki data." % slot, "warn")
		return false
	var parsed: Variant = JSON.parse_string(teks)
	if not (parsed is Dictionary):
		toast("Data slot %d rusak." % slot, "error")
		return false
	from_dict(parsed)
	toast("Permainan dimuat dari slot %d." % slot, "ok")
	return true

func slot_terisi(slot: int) -> bool:
	return _baca_data(slot) != ""

func info_slot(slot: int) -> Dictionary:
	var teks := _baca_data(slot)
	if teks == "":
		return {}
	var parsed: Variant = JSON.parse_string(teks)
	if not (parsed is Dictionary):
		return {}
	var d: Dictionary = parsed
	return {
		"slot": slot,
		"nama": str(d.get("nama", "-")),
		"jabatan": str(d.get("jabatan", "-")),
		"mapel": str(d.get("mapel", "-")),
		"minggu": int(d.get("minggu", 1)),
		"xp": int(d.get("xp", 0)),
		"waktu": str(d.get("waktu_simpan", "-")),
	}

func hapus_slot(slot: int) -> void:
	if slot_terisi(slot):
		_hapus_data(slot)
		toast("Slot %d dihapus." % slot, "info")

func daftar_slot() -> Array:
	var hasil: Array = []
	for i in range(1, SLOT_MAKS + 1):
		hasil.append(info_slot(i))
	return hasil
