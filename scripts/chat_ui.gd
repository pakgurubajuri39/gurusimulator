class_name ChatUI
extends Control
## chat_ui.gd — Kotak dialog NPC gaya RPG dengan efek ketik.

var nama_npc := ""
var baris: Array = []
var selesai: Callable

var _label: RichTextLabel
var _mengetik := false
var _tween: Tween

static func say(induk: Node, nama_npc_in: String, daftar_baris: Array, on_done: Callable = Callable()) -> ChatUI:
	var c := ChatUI.new()
	c.nama_npc = nama_npc_in
	c.baris = daftar_baris.duplicate()
	c.selesai = on_done
	induk.add_child(c)
	return c

func _init() -> void:
	theme = UIKit.theme
	name = "ChatUI"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	var tepi := MarginContainer.new()
	tepi.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tepi.offset_top = -190
	tepi.offset_bottom = -24
	tepi.offset_left = 80
	tepi.offset_right = -80
	tepi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tepi)

	var kotak := UIKit.panel(UIKit.C_PANEL, 14, true)
	kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tepi.add_child(kotak)

	var kol := UIKit.vbox(6)
	kotak.add_child(kol)
	kol.add_child(UIKit.label(nama_npc, 18, UIKit.C_AMBER))

	_label = RichTextLabel.new()
	_label.bbcode_enabled = true
	_label.fit_content = false
	_label.scroll_active = false
	_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kol.add_child(_label)

	var petunjuk := UIKit.muted("[Klik / Spasi / Enter untuk lanjut]")
	petunjuk.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kol.add_child(petunjuk)

	_berikut()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_lanjut()
		accept_event()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		_lanjut()
		get_viewport().set_input_as_handled()

func _lanjut() -> void:
	if _mengetik:
		if _tween != null and _tween.is_valid():
			_tween.kill()
		_label.visible_ratio = 1.0
		_mengetik = false
	else:
		_berikut()

func _berikut() -> void:
	if baris.is_empty():
		var cb := selesai
		queue_free()
		if cb.is_valid():
			cb.call()
		return
	var teks: String = str(baris.pop_front())
	_label.text = "[color=#e2e8f0]" + teks + "[/color]"
	_label.visible_ratio = 0.0
	_mengetik = true
	_tween = create_tween()
	_tween.tween_property(_label, "visible_ratio", 1.0, maxf(0.5, teks.length() * 0.025))
	_tween.tween_callback(func(): _mengetik = false)
