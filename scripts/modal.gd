class_name DecisionModal
extends Control
## modal.gd — Kartu keputusan: pilihan memengaruhi uang/XP/energi/reputasi/akreditasi.
## skenario: {"judul": String, "teks": String, "opsi": [{"label": String, "efek": Dictionary}]}

var skenario: Dictionary = {}
var selesai: Callable

var _kol: VBoxContainer

static func tampilkan(induk: Node, sk: Dictionary, on_done: Callable = Callable()) -> DecisionModal:
	var m := DecisionModal.new()
	m.skenario = sk
	m.selesai = on_done
	induk.add_child(m)
	return m

func _init() -> void:
	theme = UIKit.theme
	name = "DecisionModal"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	add_child(UIKit.backdrop(Color(0, 0, 0, 0.65)))
	var tengah := CenterContainer.new()
	tengah.set_anchors_preset(Control.PRESET_FULL_RECT)
	tengah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tengah)

	var kotak := UIKit.panel()
	kotak.custom_minimum_size = Vector2(minf(620.0, maxf(280.0, get_viewport_rect().size.x - 40.0)), 0)
	tengah.add_child(kotak)

	_kol = UIKit.vbox(10)
	kotak.add_child(_kol)
	_tampil_pilihan()

func _tampil_pilihan() -> void:
	for c in _kol.get_children():
		_kol.remove_child(c)
		c.queue_free()
	_kol.add_child(UIKit.label(str(skenario.get("judul", "Keputusan")), 22, UIKit.C_AMBER))
	_kol.add_child(UIKit.hline())
	_kol.add_child(UIKit.label(str(skenario.get("teks", "")), 16, UIKit.C_TEXT))
	_kol.add_child(UIKit.spacer(4))
	for opsi in skenario.get("opsi", []):
		var o: Dictionary = opsi
		_kol.add_child(UIKit.button(str(o["label"]), _putuskan.bind(o)))

func _putuskan(o: Dictionary) -> void:
	var efek: Dictionary = o.get("efek", {})
	G.terapkan_efek(efek)
	G.catat("Keputusan: %s" % str(o["label"]))
	for c in _kol.get_children():
		_kol.remove_child(c)
		c.queue_free()
	_kol.add_child(UIKit.label("Keputusan diambil", 20, UIKit.C_AMBER))
	_kol.add_child(UIKit.hline())
	_kol.add_child(UIKit.label(str(o["label"]), 16, UIKit.C_TEXT))
	_kol.add_child(UIKit.label(_ringkas(efek), 14, UIKit.C_ACCENT))
	_kol.add_child(UIKit.spacer(4))
	_kol.add_child(UIKit.button("Lanjut", _tutup, true))

func _tutup() -> void:
	var cb := selesai
	var setelah: Variant = skenario.get("setelah", null)
	queue_free()
	if setelah is Callable and (setelah as Callable).is_valid():
		(setelah as Callable).call()
	if cb.is_valid():
		cb.call()

static func _ringkas(efek: Dictionary) -> String:
	var nama := {
		"uang": "Uang", "xp": "XP", "energi": "Energi", "akreditasi": "Akreditasi",
		"rep_siswa": "Rep. Siswa", "rep_guru": "Rep. Guru", "rep_pimpinan": "Rep. Pimpinan",
	}
	var bagian: Array = []
	for k in efek.keys():
		var v := int(efek[k])
		if v == 0:
			continue
		var label_k: String = str(nama.get(k, k))
		if k == "uang":
			bagian.append("%s %s" % [label_k, UIKit.rupiah(v) if v < 0 else "+" + UIKit.rupiah(v)])
		else:
			bagian.append("%s %s%d" % [label_k, "+" if v > 0 else "", v])
	if bagian.is_empty():
		return "Tidak ada perubahan."
	return " • ".join(bagian)
