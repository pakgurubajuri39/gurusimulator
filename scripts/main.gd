extends Node
## main.gd — Bootstrapper alur permainan: Judul > Buat Karakter > Gameplay > Ending.

enum Fase { JUDUL, BUAT, MAIN, ENDING }

var fase: int = Fase.JUDUL
var layar_judul: TitleScreen
var layar_buat: Control
var dunia: SchoolView
var hud: HUD
var lapisan_panel: CanvasLayer
var layar_ending: EndingScreen
var _hari_terakhir := -1
var latar: CoverBackdrop
var sentuh: TouchControls

func _ready() -> void:
	get_window().title = "Simulator Guru SMA"
	G.minta_judul.connect(_tampil_judul)
	G.state_changed.connect(_cek_ending)
	G.time_changed.connect(_autosimpan)
	_tampil_judul()

# ---------------------------------------------------------------- FASE
func _pasang_latar() -> void:
	if latar == null or not is_instance_valid(latar):
		latar = CoverBackdrop.new()
		add_child(latar)

func _tampil_judul() -> void:
	_bersihkan()
	_pasang_latar()
	fase = Fase.JUDUL
	layar_judul = TitleScreen.new()
	layar_judul.dipilih.connect(_on_judul_dipilih)
	add_child(layar_judul)

func _on_judul_dipilih(baru: bool) -> void:
	if baru:
		_tampil_buat()
		return
	if G.slot_terisi(0) and G.muat(0):
		_tampil_gameplay()
		return
	# Cadangan: slot manual pertama yang terisi
	for s in range(1, G.SLOT_MAKS + 1):
		if G.slot_terisi(s) and G.muat(s):
			_tampil_gameplay()
			return
	layar_judul.tampilkan_pesan("Tidak ada data simpanan.")

func _tampil_buat() -> void:
	_bersihkan()
	_pasang_latar()
	fase = Fase.BUAT
	var cc := TitleScreen.CharacterCreation.new()
	cc.selesai.connect(_on_karakter_jadi)
	cc.kembali.connect(_tampil_judul)
	layar_buat = cc
	add_child(cc)

func _on_karakter_jadi(nama: String, gender: String, mapel: String) -> void:
	G.new_game(nama, gender, mapel)
	G.simpan(0, true)
	_tampil_gameplay()

func _tampil_gameplay() -> void:
	_bersihkan()
	if latar != null and is_instance_valid(latar):
		remove_child(latar)  # keluar dari tree seketika agar WorldEnvironment/Camera lama tidak bentrok
		latar.queue_free()
		latar = null
	fase = Fase.MAIN
	_hari_terakhir = G.minggu * 10 + G.hari_idx

	dunia = SchoolView.new()
	dunia.panel_diminta.connect(_buka_panel)
	add_child(dunia)

	hud = HUD.new()
	hud.panel_diminta.connect(_buka_panel)
	add_child(hud)

	if TouchControls.perlu_sentuh() or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		sentuh = TouchControls.new()
		add_child(sentuh)

	lapisan_panel = CanvasLayer.new()
	lapisan_panel.layer = 15
	add_child(lapisan_panel)

	G.toast("Selamat datang, %s! Ikuti penanda biru. WASD/joystick untuk jalan, E untuk berinteraksi." % G.panggilan(), "info")
	_cek_ending()

func _tampil_ending() -> void:
	if fase == Fase.ENDING:
		return
	fase = Fase.ENDING
	layar_ending = EndingScreen.new()
	layar_ending.lanjut_bebas.connect(_on_lanjut_bebas)
	layar_ending.kembali_judul.connect(_tampil_judul)
	var lapis := CanvasLayer.new()
	lapis.layer = 40
	lapis.name = "LapisEnding"
	add_child(lapis)
	lapis.add_child(layar_ending)

func _on_lanjut_bebas() -> void:
	G.endless = true
	var lapis := get_node_or_null("LapisEnding")
	if lapis != null:
		lapis.queue_free()
	fase = Fase.MAIN
	G.state_changed.emit()

# ---------------------------------------------------------------- PANEL
func _buka_panel(id: String) -> void:
	if fase != Fase.MAIN or PanelBase.terbuka > 0:
		return
	var p := PanelBase.buat(id)
	if p == null:
		return
	lapisan_panel.add_child(p)

# ---------------------------------------------------------------- SINYAL
func _cek_ending() -> void:
	if fase == Fase.MAIN and G.ending_tercapai and not G.endless:
		call_deferred("_tampil_ending")

func _autosimpan() -> void:
	if fase != Fase.MAIN:
		return
	var kunci := G.minggu * 10 + G.hari_idx
	if kunci != _hari_terakhir:
		_hari_terakhir = kunci
		G.simpan(0, true)

# ---------------------------------------------------------------- BERSIH
func _bersihkan() -> void:
	for n in [layar_judul, layar_buat, dunia, hud, lapisan_panel, layar_ending, sentuh]:
		if n != null and is_instance_valid(n):
			if n.get_parent() == self:
				remove_child(n)
			n.queue_free()
	var lapis := get_node_or_null("LapisEnding")
	if lapis != null:
		lapis.queue_free()
	layar_judul = null
	layar_buat = null
	dunia = null
	hud = null
	lapisan_panel = null
	layar_ending = null
	sentuh = null
	PanelBase.terbuka = 0
