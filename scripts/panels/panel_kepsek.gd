extends PanelBase
## Panel Tugas Kepala Sekolah: kejar Akreditasi A (>= 90).

func _init() -> void:
	super("Tugas Kepala Sekolah", Vector2(740, 600))

func _rebuild() -> void:
	_clear_body()
	if G.jabatan != "Kepala Sekolah":
		_info("Panel ini hanya untuk Kepala Sekolah.")
		return
	_header_info("Akreditasi sekolah: %d / 100 (target >= 90)" % G.akreditasi)
	_bar(float(G.akreditasi), 100.0, UIKit.C_OK if G.akreditasi >= 90 else UIKit.C_WARN)
	_row("Anggaran sekolah", UIKit.rupiah(G.anggaran), UIKit.C_TEXT)
	_row("Uang pribadi", UIKit.rupiah(G.uang))
	_sep()
	for t in Data.tugas_kepsek:
		var kartu := UIKit.card()
		var kol := UIKit.vbox(4)
		kartu.add_child(kol)
		kol.add_child(UIKit.label(str(t["nama"]), 16, UIKit.C_TEXT))
		kol.add_child(UIKit.muted(str(t["deskripsi"])))
		kol.add_child(UIKit.label("-%d Energi • +%d XP" % [int(t["energi"]), int(t["xp"])], 13, UIKit.C_ACCENT))
		kol.add_child(UIKit.button("Kerjakan", _kerjakan.bind(t), false))
		_body.add_child(kartu)

func _kerjakan(t: Dictionary) -> void:
	SchoolSim.kerjakan_tugas(t)
	close()
