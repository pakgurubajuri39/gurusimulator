extends Node
## Memuat semua skrip untuk mendeteksi error parse. Jalankan:
## godot --headless res://tests/load_all.tscn --quit-after 5

func _ready() -> void:
	var gagal := 0
	var tumpukan: Array = ["res://scripts"]
	while not tumpukan.is_empty():
		var dir_path: String = tumpukan.pop_back()
		var d := DirAccess.open(dir_path)
		if d == null:
			continue
		for sub in d.get_directories():
			tumpukan.append(dir_path + "/" + sub)
		for f in d.get_files():
			if f.ends_with(".gd"):
				var s: Script = load(dir_path + "/" + f)
				if s == null or not s.can_instantiate():
					gagal += 1
					push_error("GAGAL MUAT: %s/%s" % [dir_path, f])
	print("LOAD_ALL: %s" % ("OK" if gagal == 0 else "%d GAGAL" % gagal))
	get_tree().quit(1 if gagal > 0 else 0)
