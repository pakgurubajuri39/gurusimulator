extends PanelBase
## Panel Tugas Wakasek (Kurikulum / Kesiswaan).

func _init() -> void:
	super("Tugas Wakasek", Vector2(740, 600))

func _cabang() -> String:
	return "kurikulum" if G.jabatan == "Wakasek Kurikulum" else "kesiswaan"

func _rebuild() -> void:
	_clear_body()
	if G.jabatan != "Wakasek Kurikulum" and G.jabatan != "Wakasek Kesiswaan":
		_info("Panel ini hanya untuk Wakasek. Capai syarat promosi di menu Karier.")
		return
	_header_info("%s • Energi %d" % [G.jabatan, int(G.energi)])
	_row("Beban tugas jabatan minggu ini", "%.1f / %d JP-setara" % [G.tugas_jp, G.target_tugas_jp()], UIKit.C_AMBER)
	_info("Tugas dikerjakan di Ruang Guru dan memakan waktu %d menit. Mengajar Anda 12 JP, sisanya 12 JP dari tugas ini." % Data.MENIT_PER_JP_TUGAS)
	for t in Data.daftar_tugas(_cabang()):
		var kartu := UIKit.card()
		var kol := UIKit.vbox(4)
		kartu.add_child(kol)
		kol.add_child(UIKit.label(str(t["nama"]), 16, UIKit.C_TEXT))
		kol.add_child(UIKit.muted(str(t["deskripsi"])))
		kol.add_child(UIKit.label("-%d Energi • +%d XP" % [int(t["energi"]), int(t["xp"])], 13, UIKit.C_ACCENT))
		kol.add_child(UIKit.button("Kerjakan", _kerjakan.bind(t), false))
		_body.add_child(kartu)
	_sep()
	_header_info("Proposal ke Kepala Sekolah")
	var p: Dictionary = Data.tugas_wakasek_kepsek.get(_cabang(), {})
	if not p.is_empty():
		_info("%s — %s" % [str(p["nama"]), str(p["deskripsi"])])
		_row("Biaya dari anggaran sekolah", UIKit.rupiah(int(p["biaya"])), UIKit.C_WARN)
		_button("Ajukan Proposal (+%d Akreditasi)" % int(p["akreditasi"]), _ajukan, true, G.anggaran >= int(p["biaya"]))
		_row("Anggaran sekolah", UIKit.rupiah(G.anggaran), UIKit.C_TEXT)

func _ajukan() -> void:
	var p: Dictionary = Data.tugas_wakasek_kepsek.get(_cabang(), {})
	if p.is_empty() or G.anggaran < int(p["biaya"]):
		G.toast("Anggaran tidak cukup.", "warn")
		return
	G.anggaran -= int(p["biaya"])
	G.tambah_akreditasi(int(p["akreditasi"]))
	G.tambah_rep("pimpinan", 3)
	G.tambah_xp(100)
	G.catat("Proposal disetujui: %s." % str(p["nama"]))
	G.toast("Proposal diajukan dan disetujui.", "ok")

func _kerjakan(t: Dictionary) -> void:
	SchoolSim.kerjakan_tugas(t)
	close()
