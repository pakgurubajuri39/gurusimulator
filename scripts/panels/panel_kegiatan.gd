extends PanelBase
## Panel Kegiatan: tiap kegiatan punya lokasi & durasi. Guru harus pindah ke lokasinya.

func _init() -> void:
	super("Kegiatan Sekolah", Vector2(780, 600))

func _rebuild() -> void:
	_clear_body()
	_header_info("Kegiatan Rutin (tidak boleh bersamaan dengan kegiatan/JP lain)")
	_info("Kegiatan kedinasan membebaskan Anda dari penalti JP/upacara yang bentrok. Pergi ke lokasi (penanda biru) lalu tekan E.")
	for id in Data.kegiatan.keys():
		var k: Dictionary = Data.kegiatan[id]
		var kartu := UIKit.card()
		var kol := UIKit.vbox(4)
		kartu.add_child(kol)
		kol.add_child(UIKit.label("%s  •  %s" % [str(k["nama"]), str(k["tempat"])], 16, UIKit.C_TEXT))
		kol.add_child(UIKit.muted(str(k["deskripsi"])))
		var ringkas := "%d mnt • -%d Energi • +%d XP" % [int(k["durasi"]), int(k["energi"]), int(k["xp"])]
		if int(k.get("uang", 0)) > 0:
			ringkas += " • +" + UIKit.rupiah(int(k["uang"]))
		kol.add_child(UIKit.label(ringkas, 13, UIKit.C_ACCENT))
		var ok := SchoolSim.bisa_kegiatan(str(id))
		var di_lokasi := G.zona == str(k["lokasi"])
		var teks := "Ikuti sekarang" if di_lokasi else "Pergi ke %s" % Data.lokasi_nama(str(k["lokasi"]))
		if not ok:
			teks = SchoolSim.alasan_kegiatan(str(id))
		var b := UIKit.button(teks, _ikuti.bind(str(id)), ok and di_lokasi)
		b.disabled = not ok
		kol.add_child(b)
		_body.add_child(kartu)
	_sep()
	_header_info("Hari Besar (muncul sebagai kartu keputusan)")
	for i in range(Data.hari_besar.size()):
		var hb: Dictionary = Data.hari_besar[i]
		var kartu2 := UIKit.card()
		var kol2 := UIKit.vbox(4)
		kartu2.add_child(kol2)
		var baris := UIKit.hbox(8)
		var nama := UIKit.label(str(hb["nama"]), 15, UIKit.C_AMBER)
		nama.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		baris.add_child(nama)
		baris.add_child(UIKit.badge(str(hb["jenis"]).capitalize(), UIKit.C_ACCENT if hb["jenis"] == "nasional" else UIKit.C_OK))
		kol2.add_child(baris)
		kol2.add_child(UIKit.muted("%s  Anggaran: %s. Muncul Rabu sekitar minggu %d tiap semester." % [
			str(hb["deskripsi"]), UIKit.rupiah(int(hb["anggaran"])), 3 + 3 * i]))
		var id_hb := str(hb["id"])
		if G.panitia.has(id_hb):
			kol2.add_child(UIKit.label("Anda terdaftar sebagai panitia (%s)." % str(G.panitia[id_hb]), 13, UIKit.C_OK))
		else:
			kol2.add_child(UIKit.button("Daftar Jadi Panitia", _daftar_panitia.bind(id_hb)))
		_body.add_child(kartu2)

func _ikuti(id: String) -> void:
	SchoolSim.mulai_kegiatan(id)
	close()

func _daftar_panitia(id_hb: String) -> void:
	G.panitia[id_hb] = "anggota"
	G.tambah_rep("pimpinan", 2)
	G.tambah_rep("guru", 1)
	G.toast("Terdaftar sebagai panitia.", "ok")
