extends PanelBase
## Panel Panduan: tips bermain dari Data.panduan.

func _init() -> void:
	super("Panduan Bermain", Vector2(700, 520))

func _rebuild() -> void:
	_clear_body()
	for i in range(Data.panduan.size()):
		var kartu := UIKit.card()
		kartu.add_child(UIKit.label("%d. %s" % [i + 1, str(Data.panduan[i])], 14, UIKit.C_TEXT))
		_body.add_child(kartu)
