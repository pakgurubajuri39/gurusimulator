extends PanelBase
## Panel Arsip: riwayat kejadian penting selama karier (terbaru di atas).

func _init() -> void:
	super("Arsip Karier", Vector2(700, 540))

func _rebuild() -> void:
	_clear_body()
	if G.riwayat.is_empty():
		_info("Belum ada peristiwa yang tercatat.")
		return
	for i in range(G.riwayat.size() - 1, -1, -1):
		var e: Variant = G.riwayat[i]
		if not (e is Dictionary):
			continue
		var d: Dictionary = e
		var teks := str(d.get("teks", ""))
		if teks == "" and d.has("jabatan"):
			teks = "SK Promosi: %s (XP %d)" % [str(d["jabatan"]), int(d.get("xp", 0))]
		var kepala := "Minggu %d" % int(d.get("minggu", 1))
		if d.has("hari"):
			kepala += " • %s • JP %d" % [str(d["hari"]), int(d.get("jp", 1))]
		_body.add_child(UIKit.label("%s — %s" % [kepala, teks], 14, UIKit.C_TEXT))
