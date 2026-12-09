extends PanelBase
## Panel Pengaturan: simpan cepat, buka slot, panduan, mode tak terbatas, kembali ke judul.

func _init() -> void:
	super("Pengaturan", Vector2(520, 520))

func _rebuild() -> void:
	_clear_body()
	_button("Simpan Cepat (slot utama)", func(): G.simpan(0), true)
	_button("Simpan / Muat (3 slot)", func(): _buka("slots"))
	_button("Panduan Bermain", func(): _buka("guide"))
	_button("Arsip Karier", func(): _buka("arsip"))
	_button("Keuangan", func(): _buka("keuangan"))
	_sep()
	_button("Kecepatan waktu: x%d (ketuk untuk ganti)" % G.kecepatan, _ganti_kec)
	_info("1 menit game = 0,4 detik pada x1. Waktu berhenti saat menu/panel terbuka.")
	var teks := "Mode Tak Terbatas: %s" % ("AKTIF" if G.endless else "mati")
	_button(teks, _toggle_endless)
	_info("Mode tak terbatas melanjutkan permainan setelah Ending tercapai.")
	_sep()
	_body.add_child(UIKit.danger_button("Kembali ke Menu Utama", _ke_judul))

func _buka(id: String) -> void:
	close()
	var induk := get_parent()
	if induk == null:
		return
	var p := PanelBase.buat(id)
	if p != null:
		induk.add_child(p)

func _toggle_endless() -> void:
	G.endless = not G.endless
	G.state_changed.emit()

func _ke_judul() -> void:
	G.simpan(0, true)
	G.minta_judul.emit()

func _ganti_kec() -> void:
	G.kecepatan = 2 if G.kecepatan == 1 else (4 if G.kecepatan == 2 else 1)
	G.state_changed.emit()
