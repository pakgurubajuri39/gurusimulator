extends PanelBase
## Panel Keuangan: saldo, gaji, tunjangan, anggaran sekolah.

func _init() -> void:
	super("Keuangan", Vector2(600, 480))

func _rebuild() -> void:
	_clear_body()
	_row("Saldo pribadi", UIKit.rupiah(G.uang), UIKit.C_OK)
	_row("Jabatan", G.label_jabatan(), UIKit.C_AMBER)
	_row("Gaji pokok / bulan", UIKit.rupiah(G.gaji_bulanan()))
	_row("Tunjangan jabatan / bulan", UIKit.rupiah(G.tunjangan_jabatan()))
	_row("Gaji mingguan diterima", UIKit.rupiah(int(G.gaji_bulanan() / 4)), UIKit.C_AMBER)
	_row("Minggu menuju gajian", "Akhir Jumat minggu ini", UIKit.C_MUTED)
	_sep()
	_row("Anggaran sekolah (BOS/Yayasan)", UIKit.rupiah(G.anggaran), UIKit.C_TEXT)
	_row("Upgrade laptop / buku", "Lv %d / Lv %d" % [G.upgrade_laptop, G.upgrade_buku], UIKit.C_TEXT)
	_sep()
	_info("Uang bertambah tiap akhir minggu dan dari kegiatan tertentu. Gunakan untuk upgrade perangkat di menu Karier.")
