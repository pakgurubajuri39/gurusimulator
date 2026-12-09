extends PanelBase
## Panel Karier: jenjang bertahap (Guru Pertama > Muda > Madya > Utama > Wakasek > Kepsek),
## syarat berupa checklist, pengajuan SK yang butuh waktu, dan upgrade perangkat.

func _init() -> void:
	super("Karier & Profil", Vector2(720, 660))

func _rebuild() -> void:
	_clear_body()
	_row("Nama", G.panggilan())
	_row("Jabatan", G.label_jabatan(), UIKit.C_AMBER)
	_row("Waktu", "Minggu %d, %s %s" % [G.minggu, G.hari_ini(), Data.fmt_jam(G.menit)], UIKit.C_MUTED)
	_row("XP", str(G.xp))
	_row("Reputasi Siswa / Guru / Pimpinan", "%d / %d / %d" % [G.rep_siswa, G.rep_guru, G.rep_pimpinan])
	_row("Pelatihan diikuti", str(G.jumlah_pelatihan))
	_row("Akreditasi sekolah", "%d / 100" % G.akreditasi, UIKit.C_OK if G.akreditasi >= 90 else UIKit.C_WARN)
	_row("Gaji bulanan + tunjangan", UIKit.rupiah(G.gaji_bulanan() + G.tunjangan_jabatan()))
	_sep()
	_header_info("Beban Kerja")
	if G.jabatan == "Guru":
		_row("Mengajar", "%d / %d JP" % [G.beban_jp, G.max_jp()])
	elif G.jabatan == "Kepala Sekolah":
		_info("Kepala Sekolah tidak mengajar.")
	else:
		_row("Mengajar", "%d / %d JP" % [G.beban_jp, G.max_jp()])
		_row("Tugas Wakasek (setara JP)", "%.1f / %d JP" % [G.tugas_jp, G.target_tugas_jp()])
		_info("Wakasek mengajar 12 JP; 12 JP lainnya dipenuhi lewat tugas jabatan (total setara 24 JP).")
	_sep()
	_header_info("Jalur Karier")
	if not G.pengajuan.is_empty():
		_info("Pengajuan %s sedang diproses. SK keluar pada minggu ke-%d (sekarang minggu %d)." % [
			str(G.pengajuan["nama"]), int(G.pengajuan["selesai"]), G.minggu])
		_bar(float(G.minggu), float(G.pengajuan["selesai"]), UIKit.C_ACCENT)
	var ada := false
	for tujuan in _tujuan_tersedia():
		var s := G.syarat_tujuan(tujuan)
		if not s["ada"]:
			continue
		ada = true
		var kartu := UIKit.card()
		var kol := UIKit.vbox(4)
		kartu.add_child(kol)
		kol.add_child(UIKit.label("Target: %s  (proses SK %d minggu)" % [str(s["nama"]), int(s["proses"])], 16, UIKit.C_TEXT))
		for d in s["daftar"]:
			kol.add_child(UIKit.label(("[v] " if d["ok"] else "[ ] ") + str(d["teks"]), 13, UIKit.C_OK if d["ok"] else UIKit.C_MUTED))
		var b := UIKit.button("Ajukan SK", _ajukan.bind(tujuan), true)
		b.disabled = not bool(s["ok"]) or not G.pengajuan.is_empty()
		kol.add_child(b)
		_body.add_child(kartu)
	if not ada:
		_info("Anda sudah di puncak karier. Capai Akreditasi A (>= 90) untuk menamatkan permainan.")
	_sep()
	_header_info("Upgrade Perangkat")
	_upgrade("Laptop (RPP lebih hemat energi)", G.upgrade_laptop, 1500000, "laptop")
	_upgrade("Buku referensi", G.upgrade_buku, 800000, "buku")

func _tujuan_tersedia() -> Array:
	match G.jabatan:
		"Guru":
			var l: Array = ["pangkat"]
			for cb in Data.cabang_karier:
				l.append(str(cb["id"]))
			return l
		"Wakasek Kurikulum", "Wakasek Kesiswaan":
			return ["kepsek"]
	return []

func _ajukan(tujuan: String) -> void:
	SchoolSim.promosi(tujuan)

func _upgrade(nama: String, level: int, dasar: int, jenis: String) -> void:
	var biaya := dasar * (level + 1)
	if level >= 3:
		_row(nama, "Level MAKS (3)", UIKit.C_OK)
		return
	_button("%s — Lv %d > %d (%s)" % [nama, level, level + 1, UIKit.rupiah(biaya)], _beli.bind(jenis, biaya), false, G.uang >= biaya)

func _beli(jenis: String, biaya: int) -> void:
	if G.uang < biaya:
		G.toast("Uang tidak cukup.", "warn")
		return
	G.tambah_uang(-biaya)
	if jenis == "laptop":
		G.upgrade_laptop += 1
	else:
		G.upgrade_buku += 1
	G.catat("Membeli upgrade %s." % jenis)
	G.toast("Upgrade berhasil dibeli.", "ok")
