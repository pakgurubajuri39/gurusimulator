class_name ActionMenu
extends Control
## action_menu.gd — Menu aksi cepat saat berinteraksi dengan objek (tekan E).
## aksi: Array of {"label": String, "fn": Callable}

var judul := ""
var aksi: Array = []

static func buka(induk: Node, judul_menu: String, daftar_aksi: Array) -> ActionMenu:
	var m := ActionMenu.new()
	m.judul = judul_menu
	m.aksi = daftar_aksi
	induk.add_child(m)
	return m

func _init() -> void:
	theme = UIKit.theme
	name = "ActionMenu"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	var latar := UIKit.backdrop(Color(0, 0, 0, 0.35))
	latar.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			queue_free())
	add_child(latar)

	var tengah := CenterContainer.new()
	tengah.set_anchors_preset(Control.PRESET_FULL_RECT)
	tengah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tengah)

	var kotak := UIKit.panel()
	kotak.custom_minimum_size = Vector2(420, 0)
	tengah.add_child(kotak)

	var kol := UIKit.vbox(8)
	kotak.add_child(kol)
	kol.add_child(UIKit.label(judul, 20, UIKit.C_AMBER))
	kol.add_child(UIKit.hline())
	for a in aksi:
		var b := UIKit.button(str(a["label"]), _pilih.bind(a))
		kol.add_child(b)
	kol.add_child(UIKit.button("Batal", queue_free))

func _pilih(a: Dictionary) -> void:
	# Tutup dulu agar aksi (yang bisa membuka dialog/menu baru) tidak terhalang.
	var fn: Callable = a.get("fn", Callable())
	hide()
	queue_free()
	if fn.is_valid():
		fn.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		queue_free()
		get_viewport().set_input_as_handled()
