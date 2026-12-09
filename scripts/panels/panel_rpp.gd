extends PanelBase
## Panel RPP: susun RPP di Ruang Guru (butuh waktu 30 menit game).

func _init() -> void:
	super("Perangkat Ajar (RPP)", Vector2(700, 560))

func _rebuild() -> void:
	_clear_body()
	var total: int = G.rpp_target
	var selesai: int = G.rpp_selesai.size()
	_header_info("RPP selesai: %d / %d (semester %d)" % [selesai, total, G.semester])
	_bar(float(selesai), float(total), UIKit.C_OK if selesai >= total else UIKit.C_WARN)
	_info("Komponen modul ajar: " + ", ".join(Data.rpp_komponen))
	_sep()
	for t in Data.rpp_topik.get(G.mapel, []):
		var ada: bool = G.rpp_selesai.has(t)
		var baris := UIKit.hbox(8)
		var l := UIKit.label(("[v]  " if ada else "[ ]  ") + str(t), 15, UIKit.C_OK if ada else UIKit.C_TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		baris.add_child(l)
		var st := UIKit.label1("selesai" if ada else "belum", 13, UIKit.C_MUTED)
		baris.add_child(st)
		_body.add_child(baris)
	_sep()
	var sisa := SchoolSim.topik_belum_dibuat()
	var biaya := int(SchoolSim.biaya_rpp())
	if sisa.is_empty():
		_info("Semua RPP mapel %s semester ini sudah selesai." % G.mapel)
	else:
		_button("Susun RPP: %s (%d mnt, -%d Energi, +%d XP)" % [str(sisa[0]), SchoolSim.DURASI_RPP, biaya, SchoolSim.XP_RPP],
			_susun, true, G.energi >= biaya and G.agenda.is_empty())
		_info("RPP dikerjakan di Ruang Guru. Jika Anda belum di sana, ikuti penanda biru lalu tekan E pada Meja Guru.")
	_info("Upgrade laptop & buku referensi (menu Karier) menurunkan biaya energi RPP.")

func _susun() -> void:
	SchoolSim.buat_rpp()
	close()
