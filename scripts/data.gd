extends Node
## data.gd — Database statis permainan (autoload "Data").
## Semua tabel di sini murni data, tanpa referensi node/state.

# ---------------------------------------------------------------- MATA PELAJARAN
var mapel_list: Array = [
	"Biologi", "Fisika", "Kimia", "Matematika",
	"Bahasa Indonesia", "Bahasa Inggris", "Sejarah", "Informatika",
]

var mapel_info: Dictionary = {
	"Biologi": {"kode": "BIO", "lab": true, "warna": Color(0.36, 0.72, 0.42)},
	"Fisika": {"kode": "FIS", "lab": true, "warna": Color(0.42, 0.55, 0.92)},
	"Kimia": {"kode": "KIM", "lab": true, "warna": Color(0.85, 0.55, 0.35)},
	"Matematika": {"kode": "MAT", "lab": false, "warna": Color(0.58, 0.48, 0.86)},
	"Bahasa Indonesia": {"kode": "BIN", "lab": false, "warna": Color(0.90, 0.46, 0.46)},
	"Bahasa Inggris": {"kode": "BIG", "lab": false, "warna": Color(0.36, 0.76, 0.80)},
	"Sejarah": {"kode": "SEJ", "lab": false, "warna": Color(0.76, 0.66, 0.40)},
	"Informatika": {"kode": "INF", "lab": true, "warna": Color(0.45, 0.72, 0.66)},
}

var kelas_list: Array = [
	"X-1", "X-2", "X-3", "XI-IPA-1", "XI-IPA-2", "XI-IPS-1", "XII-IPA-1", "XII-IPS-1",
]

func info_mapel(nama: String) -> Dictionary:
	if mapel_info.has(nama):
		return mapel_info[nama]
	return {"kode": "GR", "lab": false, "warna": Color(0.5, 0.5, 0.5)}

func mapel_berlab(nama: String) -> bool:
	return bool(info_mapel(nama).get("lab", false))

# ---------------------------------------------------------------- RPP / MODUL AJAR
var rpp_komponen: Array = [
	"Tujuan Pembelajaran", "Materi Ajar", "Metode & Media", "Asesmen", "Refleksi",
]

var rpp_topik: Dictionary = {
	"Biologi": ["Struktur & Fungsi Sel", "Ekologi dan Keanekaragaman", "Sistem Organ Manusia", "Genetika Dasar"],
	"Fisika": ["Kinematika Gerak", "Hukum Newton", "Suhu dan Kalor", "Listrik Dinamis"],
	"Kimia": ["Struktur Atom", "Ikatan Kimia", "Larutan dan Konsentrasi", "Reaksi Redoks"],
	"Matematika": ["Fungsi Kuadrat", "Trigonometri", "Statistika Data", "Limit Fungsi"],
	"Bahasa Indonesia": ["Teks Negosiasi", "Teks Eksposisi", "Puisi Modern", "Karya Ilmiah"],
	"Bahasa Inggris": ["Descriptive Text", "Narrative Text", "Argumentative Essay", "Listening Skill"],
	"Sejarah": ["Pergerakan Nasional", "Masa Pendudukan Jepang", "Revolusi Indonesia", "Sejarah Lokal"],
	"Informatika": ["Berpikir Komputasional", "Algoritma & Flowchart", "Struktur Data", "Literasi Digital"],
}

func topik_acak(nama_mapel: String) -> String:
	var arr: Array = rpp_topik.get(nama_mapel, ["Topik Umum"])
	return str(arr[randi() % arr.size()])

# ---------------------------------------------------------------- JAM SEKOLAH
## Waktu dalam menit sejak 00:00. Sekolah masuk 07:00, pulang 15:00.
const MENIT_MULAI_HARI := 375  # 06:15 guru tiba di gerbang
const MENIT_MASUK := 420  # 07:00
const MENIT_PULANG := 900  # 15:00
const HARI_MINGGU := ["Senin", "Selasa", "Rabu", "Kamis", "Jumat"]
const JP_PER_HARI := 8

## Slot JP [mulai, selesai] per hari. Senin: upacara 07:00-08:00 lalu 7 JP.
const SLOT_BIASA := [
	[420, 465], [465, 510], [510, 555],
	[575, 620], [620, 665], [665, 710],
	[760, 805], [805, 850],
]
const SLOT_SENIN := [
	[480, 525], [525, 570],
	[590, 635], [635, 680], [680, 725],
	[775, 820], [820, 865],
]
## Jeda tetap: [mulai, selesai, nama]
const JEDA_BIASA := [[555, 575, "Istirahat"], [710, 760, "Ishoma"], [850, 900, "Administrasi"]]
const JEDA_SENIN := [[420, 480, "Upacara Bendera"], [570, 590, "Istirahat"], [725, 775, "Ishoma"], [865, 900, "Administrasi"]]
const UPACARA_MULAI := 420
const UPACARA_SELESAI := 480

func slot_hari(hari_idx: int) -> Array:
	return SLOT_SENIN if hari_idx == 0 else SLOT_BIASA

func jumlah_jp(hari_idx: int) -> int:
	return slot_hari(hari_idx).size()

func jp_mulai(hari_idx: int, jp_index: int) -> int:
	return int(slot_hari(hari_idx)[jp_index - 1][0])

func jp_selesai(hari_idx: int, jp_index: int) -> int:
	return int(slot_hari(hari_idx)[jp_index - 1][1])

## Nomor JP aktif pada (hari, menit), 0 bila bukan jam pelajaran.
func jp_pada(hari_idx: int, menit: float) -> int:
	var slot := slot_hari(hari_idx)
	for i in range(slot.size()):
		if menit >= float(slot[i][0]) and menit < float(slot[i][1]):
			return i + 1
	return 0

func is_upacara(hari_idx: int, menit: float) -> bool:
	return hari_idx == 0 and menit >= UPACARA_MULAI and menit < UPACARA_SELESAI

## Fase hari: "pra", "upacara", "jp", "istirahat", "ishoma", "admin", "pulang".
func fase_pada(hari_idx: int, menit: float) -> String:
	if menit < MENIT_MASUK:
		return "pra"
	if menit >= MENIT_PULANG:
		return "pulang"
	if is_upacara(hari_idx, menit):
		return "upacara"
	if jp_pada(hari_idx, menit) > 0:
		return "jp"
	var jeda: Array = JEDA_SENIN if hari_idx == 0 else JEDA_BIASA
	for j in jeda:
		if menit >= float(j[0]) and menit < float(j[1]):
			return str(j[2]).to_lower().replace("administrasi", "admin")
	return "admin"

func fmt_jam(menit: float) -> String:
	var m := int(menit)
	return "%02d:%02d" % [int(m / 60), m % 60]

func jam_mulai(jp_index: int, hari_idx: int = 1) -> String:
	return fmt_jam(jp_mulai(hari_idx, jp_index))

func jam_selesai(jp_index: int, hari_idx: int = 1) -> String:
	return fmt_jam(jp_selesai(hari_idx, jp_index))

func label_jp(jp_index: int, hari_idx: int = 1) -> String:
	return "JP %d • %s–%s" % [jp_index, jam_mulai(jp_index, hari_idx), jam_selesai(jp_index, hari_idx)]

# ---------------------------------------------------------------- LOKASI
var nama_lokasi: Dictionary = {
	"kelas": "Ruang Kelas",
	"lab": "Laboratorium",
	"ruang_guru": "Ruang Guru",
	"aula": "Aula",
	"gerbang": "Gerbang Sekolah",
	"lapangan": "Lapangan Upacara",
}

func lokasi_nama(id: String) -> String:
	return str(nama_lokasi.get(id, id))

# ---------------------------------------------------------------- KEGIATAN
## durasi dalam menit game. luar=true: kegiatan di luar sekolah (guru berangkat dari gerbang).
## kedinasan=true: membebaskan dari penalti JP yang bentrok (rapat / kegiatan kedinasan).
var kegiatan: Dictionary = {
	"rapat_sekolah": {
		"nama": "Rapat Sekolah", "tempat": "Ruang Guru", "lokasi": "ruang_guru", "durasi": 60,
		"deskripsi": "Rapat koordinasi rutin bersama pimpinan dan rekan guru.",
		"energi": 8.0, "xp": 110, "uang": 0, "kedinasan": true, "luar": false,
		"rep": {"pimpinan": 4, "guru": 2, "siswa": 0},
	},
	"rapat_dinas": {
		"nama": "Rapat di Dinas Pendidikan", "tempat": "Luar Sekolah (berangkat dari Gerbang)", "lokasi": "gerbang", "durasi": 120,
		"deskripsi": "Undangan sosialisasi kebijakan kurikulum dari Dinas Pendidikan.",
		"energi": 14.0, "xp": 180, "uang": 150000, "kedinasan": true, "luar": true,
		"rep": {"pimpinan": 6, "guru": 0, "siswa": 0},
	},
	"mgmp": {
		"nama": "MGMP (Musyawarah Guru Mata Pelajaran)", "tempat": "Aula", "lokasi": "aula", "durasi": 90,
		"deskripsi": "Berbagi praktik baik dan menyusun instrumen asesmen bersama mapel serumpun.",
		"energi": 10.0, "xp": 150, "uang": 0, "kedinasan": true, "luar": false,
		"rep": {"pimpinan": 2, "guru": 6, "siswa": 0},
	},
	"pelatihan": {
		"nama": "Pelatihan Guru (PMM)", "tempat": "Aula", "lokasi": "aula", "durasi": 120,
		"deskripsi": "Pelatihan peningkatan kompetensi pedagogik dan digitalisasi pembelajaran.",
		"energi": 14.0, "xp": 220, "uang": 0, "kedinasan": true, "luar": false,
		"rep": {"pimpinan": 5, "guru": 3, "siswa": 0},
	},
	"piket": {
		"nama": "Guru Piket", "tempat": "Gerbang Sekolah", "lokasi": "gerbang", "durasi": 20, "batas_mulai": 400,
		"deskripsi": "Berjaga di gerbang pagi (sebelum 06:40), cek keterlambatan & kelengkapan seragam.",
		"energi": 5.0, "xp": 80, "uang": 0, "kedinasan": true, "luar": false,
		"rep": {"pimpinan": 3, "guru": 0, "siswa": 2},
	},
}

func kegiatan_info(id: String) -> Dictionary:
	if kegiatan.has(id):
		return kegiatan[id]
	return {}

# ---------------------------------------------------------------- HARI BESAR
var hari_besar: Array = [
	{
		"id": "kemerdekaan", "nama": "HUT Kemerdekaan RI (17 Agustus)", "jenis": "nasional",
		"deskripsi": "Upacara bendera dan lomba antar kelas. Sekolah butuh panitia inti.",
		"anggaran": 4500000,
		"skenario": {
			"teks": "Panitia kekurangan dana 1,5 juta dua hari sebelum acara. Apa keputusan Anda?",
			"opsi": [
				{"label": "Ajukan proposal sponsor ke alumni", "efek": {"uang": -200000, "rep_pimpinan": 4, "rep_siswa": 6, "xp": 90}},
				{"label": "Pangkas anggaran konsumsi peserta", "efek": {"uang": 0, "rep_pimpinan": -2, "rep_siswa": -5, "xp": 40}},
				{"label": "Pakai dana kas kelas XI", "efek": {"uang": 300000, "rep_pimpinan": -6, "rep_siswa": -3, "xp": 30}},
			],
		},
	},
	{
		"id": "sumpah_pemuda", "nama": "Hari Sumpah Pemuda (28 Oktober)", "jenis": "nasional",
		"deskripsi": "Pentas seni dan orasi kebangsaan antar OSIS.",
		"anggaran": 3000000,
		"skenario": {
			"teks": "Latihan pentas bentrok dengan jadwal try out kelas XII. Bagaimana Anda menyikapinya?",
			"opsi": [
				{"label": "Geser latihan ke akhir pekan", "efek": {"uang": -150000, "rep_pimpinan": 5, "rep_siswa": 5, "xp": 80}},
				{"label": "Tetapkan try out jadi prioritas", "efek": {"uang": 0, "rep_pimpinan": 6, "rep_siswa": -4, "xp": 60}},
				{"label": "Gabungkan acara dengan jam pelajaran", "efek": {"uang": 0, "rep_pimpinan": -4, "rep_siswa": 2, "xp": 35}},
			],
		},
	},
	{
		"id": "hari_guru", "nama": "Hari Guru Nasional (25 November)", "jenis": "nasional",
		"deskripsi": "Peringatan Hari Guru, pemberian penghargaan guru berdedikasi.",
		"anggaran": 2500000,
		"skenario": {
			"teks": "Siswa mengusulkan kejutan untuk semua guru, tetapi kas panitia tipis.",
			"opsi": [
				{"label": "Buat kejutan sederhana & bermakna", "efek": {"uang": -100000, "rep_pimpinan": 3, "rep_guru": 6, "rep_siswa": 6, "xp": 100}},
				{"label": "Fokuskan pada upacara resmi saja", "efek": {"uang": 0, "rep_pimpinan": 4, "rep_guru": 1, "rep_siswa": 0, "xp": 50}},
				{"label": "Cari sponsor katering lokal", "efek": {"uang": -250000, "rep_pimpinan": 2, "rep_guru": 4, "rep_siswa": 8, "xp": 85}},
			],
		},
	},
	{
		"id": "maulid", "nama": "Maulid Nabi Muhammad SAW", "jenis": "keagamaan",
		"deskripsi": "Ceramah keagamaan dan lomba tilawah antar kelas.",
		"anggaran": 2000000,
		"skenario": {
			"teks": "Penceramah yang dijadwalkan berhalangan hadir di hari-H.",
			"opsi": [
				{"label": "Hubungi penceramah pengganti dari Kemenag", "efek": {"uang": -300000, "rep_pimpinan": 5, "rep_siswa": 3, "xp": 75}},
				{"label": "Guru PAI sekolah mengisi ceramah", "efek": {"uang": 0, "rep_pimpinan": 3, "rep_guru": 4, "xp": 60}},
				{"label": "Batalkan ceramah, ganti lomba internal", "efek": {"uang": 0, "rep_pimpinan": -3, "rep_siswa": -2, "xp": 30}},
			],
		},
	},
	{
		"id": "pesantren_kilat", "nama": "Pesantren Kilat Ramadan", "jenis": "keagamaan",
		"deskripsi": "Kegiatan pembinaan rohani selama Ramadan di sekolah.",
		"anggaran": 1800000,
		"skenario": {
			"teks": "Sebagian siswa non-muslim perlu akomodasi kegiatan pengganti.",
			"opsi": [
				{"label": "Sediakan kelas pembinaan budi pekerti paralel", "efek": {"uang": -200000, "rep_pimpinan": 6, "rep_siswa": 6, "xp": 95}},
				{"label": "Minta siswa non-muslim belajar mandiri di perpustakaan", "efek": {"uang": 0, "rep_pimpinan": -2, "rep_siswa": -4, "xp": 35}},
				{"label": "Diskusikan bersama wali kelas", "efek": {"uang": 0, "rep_pimpinan": 3, "rep_guru": 3, "xp": 55}},
			],
		},
	},
	{
		"id": "natal", "nama": "Perayaan Natal Sekolah", "jenis": "keagamaan",
		"deskripsi": "Ibadah bersama dan pentas paduan suara siswa.",
		"anggaran": 1700000,
		"skenario": {
			"teks": "Paduan suara hanya sempat latihan dua kali menjelang acara.",
			"opsi": [
				{"label": "Tambah latihan sore bersama", "efek": {"uang": -100000, "rep_pimpinan": 4, "rep_siswa": 5, "xp": 70}},
				{"label": "Pakai rekaman paduan suara lama", "efek": {"uang": 0, "rep_pimpinan": -2, "rep_siswa": 0, "xp": 30}},
				{"label": "Libatkan guru seni untuk pembinaan", "efek": {"uang": 0, "rep_guru": 5, "rep_pimpinan": 3, "xp": 65}},
			],
		},
	},
]

func hari_besar_by_id(id: String) -> Dictionary:
	for hb in hari_besar:
		if hb["id"] == id:
			return hb
	return {}

# ---------------------------------------------------------------- TUGAS WAKASEK
var tugas_kurikulum: Array = [
	{"id": "susun_jadwal", "nama": "Menyusun Jadwal Pelajaran", "energi": 22.0, "xp": 180,
		"deskripsi": "Susun jadwal 24 JP tanpa bentrok antar guru dan kelas.",
		"efek": {"rep_pimpinan": 6, "rep_guru": 3}},
	{"id": "supervisi", "nama": "Supervisi Guru", "energi": 18.0, "xp": 160,
		"deskripsi": "Observasi kelas rekan guru dan berikan umpan balik konstruktif.",
		"efek": {"rep_pimpinan": 5, "rep_guru": 4}},
	{"id": "periksa_rpp", "nama": "Memeriksa Kelengkapan RPP", "energi": 14.0, "xp": 120,
		"deskripsi": "Verifikasi RPP seluruh guru mapel untuk semester berjalan.",
		"efek": {"rep_pimpinan": 4, "rep_guru": 2}},
	{"id": "kelola_ujian", "nama": "Mengelola PTS/PAS/US", "energi": 24.0, "xp": 200,
		"deskripsi": "Atur kisi-kisi, panitia ujian, dan jadwal ruang ujian.",
		"efek": {"rep_pimpinan": 7, "rep_guru": 1, "rep_siswa": 3}},
]

var tugas_kesiswaan: Array = [
	{"id": "tata_tertib", "nama": "Menegakkan Tata Tertib Siswa", "energi": 16.0, "xp": 140,
		"deskripsi": "Tindak lanjuti pelanggaran seragam, keterlambatan, dan atribut.",
		"efek": {"rep_pimpinan": 5, "rep_siswa": 2}},
	{"id": "osis", "nama": "Membina OSIS & Ekstrakurikuler", "energi": 18.0, "xp": 155,
		"deskripsi": "Pendampingan program kerja OSIS dan 12 ekskul sekolah.",
		"efek": {"rep_pimpinan": 4, "rep_siswa": 6}},
	{"id": "mpls", "nama": "Mengelola MPLS / PPDB", "energi": 22.0, "xp": 190,
		"deskripsi": "Rancang orientasi siswa baru yang edukatif dan bebas perpeloncoan.",
		"efek": {"rep_pimpinan": 6, "rep_guru": 2, "rep_siswa": 4}},
	{"id": "konseling", "nama": "Konseling Siswa Bermasalah", "energi": 14.0, "xp": 130,
		"deskripsi": "Panggil siswa, mediasi, dan libatkan wali kelas serta orang tua.",
		"efek": {"rep_pimpinan": 3, "rep_guru": 2, "rep_siswa": 5}},
	{"id": "delegasi", "nama": "Mengirim Delegasi Lomba", "energi": 20.0, "xp": 210,
		"deskripsi": "Seleksi, latih, dan kirim siswa ke lomba akademik/non-akademik.",
		"efek": {"rep_pimpinan": 5, "rep_siswa": 8}},
]

# ---------------------------------------------------------------- TUGAS KEPSEK
var tugas_kepsek: Array = [
	{"id": "anggaran", "nama": "Mengelola Anggaran BOS/Yayasan", "energi": 20.0, "xp": 200,
		"deskripsi": "Alokasikan dana operasional ke 8 komponen standar pengelolaan.",
		"efek": {"uang": 0, "akreditasi": 2, "rep_pimpinan": 4}},
	{"id": "akreditasi", "nama": "Persiapan Akreditasi", "energi": 24.0, "xp": 260,
		"deskripsi": "Lengkapi 4 komponen akreditasi dan bukti fisik kinerja sekolah.",
		"efek": {"akreditasi": 6, "rep_pimpinan": 5, "rep_guru": 2}},
	{"id": "rapat_dinas", "nama": "Rapat Koordinasi Dinas", "energi": 18.0, "xp": 190,
		"deskripsi": "Hadiri rakor pengawas dan sosialisasikan program sekolah.",
		"efek": {"akreditasi": 1, "rep_pimpinan": 7}},
	{"id": "proposal", "nama": "Menyetujui Proposal Wakasek", "energi": 12.0, "xp": 150,
		"deskripsi": "Kaji dan putuskan proposal program dari Wakasek Kurikulum & Kesiswaan.",
		"efek": {"uang": -500000, "akreditasi": 3, "rep_guru": 4}},
	{"id": "krisis", "nama": "Menangani Krisis Sekolah", "energi": 22.0, "xp": 230,
		"deskripsi": "Tangani keluhan orang tua dan fasilitas rusak secara responsif.",
		"efek": {"uang": -750000, "akreditasi": 4, "rep_pimpinan": 3, "rep_siswa": 4}},
]

var tugas_wakasek_kepsek: Dictionary = {
	"kurikulum": {"nama": "Proposal Wakasek Kurikulum", "deskripsi": "Program penguatan literasi & numerasi lintas mapel.", "biaya": 1200000, "akreditasi": 3},
	"kesiswaan": {"nama": "Proposal Wakasek Kesiswaan", "deskripsi": "Pembinaan karakter dan pencegahan perundungan.", "biaya": 900000, "akreditasi": 3},
}

# ---------------------------------------------------------------- EVENT RANDOM
var event_random: Array = [
	{"id": "kelas_kosong", "teks": "Guru mapel lain izin, kelas XI-IPA-1 kosong satu JP. Anda ditanya di ruang guru.",
		"opsi": [
			{"label": "Ambil alih kelas & beri latihan", "efek": {"energi": -8, "xp": 60, "rep_pimpinan": 4, "rep_siswa": 3}},
			{"label": "Laporkan ke Wakasek Kurikulum", "efek": {"xp": 25, "rep_pimpinan": 2}},
		]},
	{"id": "siswa_telat", "teks": "Tiga siswa kelas X-2 datang terlambat saat jam piket Anda.",
		"opsi": [
			{"label": "Catat & beri pembinaan edukatif", "efek": {"energi": -6, "xp": 50, "rep_siswa": 4, "rep_pimpinan": 3}},
			{"label": "Cukup tegur lisan", "efek": {"xp": 20, "rep_siswa": 1}},
		]},
	{"id": "fasilitas", "teks": "Proyektor ruang XI-IPS-1 mati saat Anda mengajar.",
		"opsi": [
			{"label": "Lapor sarpras & pakai papan tulis", "efek": {"energi": -5, "xp": 45, "rep_siswa": 2}},
			{"label": "Ajarkan dengan media manual kreatif", "efek": {"energi": -10, "xp": 70, "rep_siswa": 5}},
		]},
	{"id": "orang_tua", "teks": "Orang tua siswa menunggu di ruang tamu, menanyakan nilai anaknya.",
		"opsi": [
			{"label": "Layani dengan data rapor & rencana perbaikan", "efek": {"energi": -8, "xp": 65, "rep_pimpinan": 4, "rep_siswa": 3}},
			{"label": "Arahkan ke wali kelas", "efek": {"xp": 15}},
		]},
]

# ---------------------------------------------------------------- GUIDE / TIPS
var panduan: Array = [
	"Gerakkan guru dengan WASD / panah, atau joystick di layar sentuh. Tekan E (atau tombol E) untuk berinteraksi.",
	"Sekolah masuk 07:00 dan pulang 15:00. Setiap Senin 07:00–08:00 ada Upacara Bendera di lapangan: wajib ikut, kalau tidak XP berkurang.",
	"Saat jam pelajaran dimulai, guru harus berada di Ruang Kelas (atau Laboratorium untuk praktikum). Tidak mengajar = XP dan reputasi berkurang.",
	"Rapat dan kegiatan kedinasan membebaskan Anda dari penalti JP yang bentrok. Kegiatan tidak boleh berjalan bersamaan, tetapi boleh lebih dari satu dalam sehari.",
	"Setiap kegiatan punya lokasi: pergi ke lokasinya (ikuti penanda biru), lalu tekan E. Meninggalkan lokasi membatalkan kegiatan.",
	"Beban mengajar: 24 JP untuk Guru, 12 JP untuk Wakasek (ditambah 12 JP tugas Wakasek), dan 0 JP untuk Kepala Sekolah.",
	"Karier bertahap: Guru Pertama, Muda, Madya, Utama, lalu Wakasek dan Kepala Sekolah. Tiap jenjang butuh XP, masa kerja, reputasi, pelatihan, dan proses SK.",
	"Kepala Sekolah mengejar Akreditasi A (Unggul). Akreditasi >= 90 membuka layar Ending.",
	"Permainan tersimpan otomatis tiap hari, di berkas dan di localStorage browser (versi web).",
]

# ---------------------------------------------------------------- DIALOG NPC
var dialog_guru: Array = [
	"Pagi, {panggilan}! Sudah siap mengajar hari ini?",
	"RPP semester ini sudah lengkap, {panggilan}?",
	"Anak-anak kelas XI-IPA-2 ramai sekali, tapi antusias.",
	"Jangan lupa isi presensi sebelum JP pertama, ya.",
]

var dialog_siswa: Array = [
	"{panggilan}, boleh tanya soal latihan nomor lima?",
	"Terima kasih sudah menjelaskan ulang, {panggilan}.",
	"{panggilan}, besok kita praktikum di lab, kan?",
]

var dialog_kepsek: Array = [
	"{panggilan}, tolong siapkan laporan supervisi minggu ini.",
	"Reputasi sekolah kita di mata dinas cukup baik. Pertahankan.",
	"{panggilan}, akreditasi harus kita kejar tahun ini.",
]

# ---------------------------------------------------------------- KARIR
## Jenjang pangkat guru (bertahap). Tiap kenaikan butuh XP, masa kerja (minggu),
## Reputasi Pimpinan, jumlah pelatihan, dan proses SK beberapa minggu.
var jenjang: Array = [
	{"nama": "Guru Pertama", "xp": 0, "minggu": 0, "rep": 0, "pelatihan": 0, "proses": 0},
	{"nama": "Guru Muda", "xp": 1500, "minggu": 3, "rep": 55, "pelatihan": 1, "proses": 1},
	{"nama": "Guru Madya", "xp": 4000, "minggu": 7, "rep": 60, "pelatihan": 3, "proses": 2},
	{"nama": "Guru Utama", "xp": 7500, "minggu": 13, "rep": 65, "pelatihan": 5, "proses": 2},
]

## Syarat jabatan struktural. "pangkat_min" = indeks minimal pada jenjang.
var syarat_wakasek: Dictionary = {"xp": 6000, "minggu": 10, "rep": 65, "pelatihan": 4, "proses": 3, "pangkat_min": 2}
var syarat_kepsek: Dictionary = {"xp": 14000, "minggu": 24, "rep": 75, "pelatihan": 8, "proses": 4, "minggu_menjabat": 8}

## Beban tugas Wakasek per minggu (setara JP): 12 JP mengajar + 12 JP tugas = 24 JP.
const BEBAN_TUGAS_WAKASEK := 12
const MENIT_PER_JP_TUGAS := 45

var cabang_karier: Array = [
	{
		"id": "kurikulum", "nama": "Wakasek Bidang Kurikulum",
		"deskripsi": "Mengelola jadwal, supervisi guru, kelengkapan RPP, dan pelaksanaan ujian.",
		"tugas": "tugas_kurikulum",
	},
	{
		"id": "kesiswaan", "nama": "Wakasek Bidang Kesiswaan",
		"deskripsi": "Menegakkan tata tertib, membina OSIS & ekskul, MPLS/PPDB, konseling, delegasi lomba.",
		"tugas": "tugas_kesiswaan",
	},
]

func daftar_tugas(id_cabang: String) -> Array:
	if id_cabang == "kurikulum":
		return tugas_kurikulum
	if id_cabang == "kesiswaan":
		return tugas_kesiswaan
	return []

# ---------------------------------------------------------------- PANEL
var judul_panel: Dictionary = {
	"jadwal": "Jadwal Mengajar",
	"rpp": "Perangkat Ajar (RPP)",
	"kegiatan": "Kegiatan Sekolah",
	"karir": "Karier & Profil",
	"wakasek": "Tugas Wakasek",
	"kepsek": "Tugas Kepala Sekolah",
	"guide": "Panduan",
	"settings": "Pengaturan",
	"slots": "Simpan / Muat",
	"keuangan": "Keuangan",
	"arsip": "Arsip Karier",
}

func panel_title(id: String) -> String:
	return str(judul_panel.get(id, id.capitalize()))
