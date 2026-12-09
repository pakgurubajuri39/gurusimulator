class_name PanelBase
extends Control
## panel_base.gd — Basis panel modular. ESC / tombol X / klik area gelap menutup.
## Subclass: `extends PanelBase`, panggil super("JUDUL", Vector2(w, h)) di _init(),
## lalu implementasikan _rebuild() (dipanggil otomatis tiap G.state_changed).

const REGISTRY := {
	"jadwal": "res://scripts/panels/panel_jadwal.gd",
	"rpp": "res://scripts/panels/panel_rpp.gd",
	"kegiatan": "res://scripts/panels/panel_kegiatan.gd",
	"karir": "res://scripts/panels/panel_karir.gd",
	"wakasek": "res://scripts/panels/panel_wakasek.gd",
	"kepsek": "res://scripts/panels/panel_kepsek.gd",
	"guide": "res://scripts/panels/panel_guide.gd",
	"settings": "res://scripts/panels/panel_settings.gd",
	"slots": "res://scripts/panels/panel_slots.gd",
	"keuangan": "res://scripts/panels/panel_keuangan.gd",
	"arsip": "res://scripts/panels/panel_arsip.gd",
}

## Jumlah panel yang sedang terbuka (dipakai SchoolView untuk membekukan gerak).
static var terbuka := 0

static func buat(panel_id: String) -> PanelBase:
	if not REGISTRY.has(panel_id):
		push_warning("Panel tidak dikenal: %s" % panel_id)
		return null
	var skrip: Script = load(REGISTRY[panel_id])
	if skrip == null:
		return null
	return skrip.new() as PanelBase

var judul := ""
var _body: VBoxContainer
var _bingkai: PanelContainer
var _hitung := false
var _segar_dijadwalkan := false

func _init(judul_panel: String = "Panel", ukuran: Vector2 = Vector2(640, 480)) -> void:
	judul = judul_panel
	theme = UIKit.theme
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var latar := UIKit.backdrop()
	latar.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			close())
	add_child(latar)

	var tengah := CenterContainer.new()
	tengah.set_anchors_preset(Control.PRESET_FULL_RECT)
	tengah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tengah)

	_bingkai = UIKit.panel()
	_bingkai.custom_minimum_size = ukuran
	tengah.add_child(_bingkai)

	var kolom := UIKit.vbox(10)
	_bingkai.add_child(kolom)

	var kepala := UIKit.hbox(8)
	var judul_l := UIKit.label(judul_panel, 22, UIKit.C_AMBER)
	judul_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kepala.add_child(judul_l)
	var tutup := UIKit.button("X", close)
	tutup.custom_minimum_size = Vector2(40, 36)
	kepala.add_child(tutup)
	kolom.add_child(kepala)
	kolom.add_child(UIKit.hline())

	_body = UIKit.vbox(10)
	var gulir := UIKit.scroll(_body)
	kolom.add_child(gulir)

func _ready() -> void:
	var vp := get_viewport_rect().size
	_bingkai.custom_minimum_size = Vector2(minf(_bingkai.custom_minimum_size.x, vp.x - 20.0), minf(_bingkai.custom_minimum_size.y, vp.y - 20.0))
	if not _hitung:
		_hitung = true
		terbuka += 1
	G.state_changed.connect(_jadwalkan_segar)
	_rebuild()

func _exit_tree() -> void:
	if _hitung:
		_hitung = false
		terbuka = maxi(0, terbuka - 1)

func _jadwalkan_segar() -> void:
	if _segar_dijadwalkan:
		return
	_segar_dijadwalkan = true
	call_deferred("_segarkan")

func _segarkan() -> void:
	_segar_dijadwalkan = false
	if is_inside_tree() and not is_queued_for_deletion():
		_rebuild()

## Dioverride subclass.
func _rebuild() -> void:
	_clear_body()

func close() -> void:
	if is_queued_for_deletion():
		return
	if _hitung:
		_hitung = false
		terbuka = maxi(0, terbuka - 1)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_callback(queue_free)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- HELPER ISI
func _clear_body() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()

func _header_info(teks: String) -> Label:
	var l := UIKit.label(teks, 16, UIKit.C_AMBER)
	_body.add_child(l)
	return l

func _info(teks: String) -> Label:
	var l := UIKit.muted(teks, 14)
	_body.add_child(l)
	return l

func _sep() -> void:
	_body.add_child(UIKit.hline())

func _row(kunci: String, nilai: String, warna: Color = UIKit.C_ACCENT) -> void:
	var hb := UIKit.hbox(8)
	var k := UIKit.label(kunci, 15, UIKit.C_TEXT)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(k)
	var v := UIKit.label1(nilai, 15, warna)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(v)
	_body.add_child(hb)

func _button(teks: String, cb: Callable, aksen: bool = false, aktif: bool = true) -> Button:
	var b := UIKit.button(teks, cb, aksen)
	b.disabled = not aktif
	_body.add_child(b)
	return b

func _bar(nilai: float, maks: float, warna: Color) -> void:
	_body.add_child(UIKit.bar(nilai, maks, warna))
