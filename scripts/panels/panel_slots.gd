extends PanelBase
## Panel Slot: 3 slot simpan/muat/hapus.

func _init() -> void:
	super("Simpan / Muat", Vector2(680, 520))

func _rebuild() -> void:
	_clear_body()
	for s in range(1, G.SLOT_MAKS + 1):
		var info := G.info_slot(s)
		var kartu := UIKit.card()
		var kol := UIKit.vbox(6)
		kartu.add_child(kol)
		if info.is_empty():
			kol.add_child(UIKit.label("Slot %d — kosong" % s, 16, UIKit.C_MUTED))
		else:
			kol.add_child(UIKit.label("Slot %d — %s (%s)" % [s, str(info["nama"]), str(info["jabatan"])], 16, UIKit.C_AMBER))
			kol.add_child(UIKit.muted("%s • Minggu %d • XP %d • %s" % [
				str(info["mapel"]), int(info["minggu"]), int(info["xp"]), str(info["waktu"])]))
		var baris := UIKit.hbox(8)
		var b_simpan := UIKit.button("Simpan di sini", _simpan.bind(s), true)
		b_simpan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		baris.add_child(b_simpan)
		var b_muat := UIKit.button("Muat", _muat.bind(s))
		b_muat.disabled = info.is_empty()
		b_muat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		baris.add_child(b_muat)
		var b_hapus := UIKit.danger_button("Hapus", _hapus.bind(s))
		b_hapus.disabled = info.is_empty()
		baris.add_child(b_hapus)
		kol.add_child(baris)
		_body.add_child(kartu)

func _simpan(s: int) -> void:
	G.simpan(s)
	_rebuild()

func _muat(s: int) -> void:
	if G.muat(s):
		close()

func _hapus(s: int) -> void:
	G.hapus_slot(s)
	_rebuild()
