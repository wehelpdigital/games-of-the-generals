class_name Screen
extends Control
## Base for full-screen UI states (title, lobby, HUD...). UIRoot calls open()/close() when it
## switches screens; the 3D game keeps running underneath.

var ui: UIRoot


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Called every time the screen is shown. `args` come from UIRoot.show_screen().
func open(_args: Dictionary) -> void:
	pass


func close() -> void:
	pass


## Android's back button, when no dialog is open: does what the screen's Back button does (a
## visible button labelled "Back", or one with the meta "back_button") and returns true, or returns
## false when there's nothing to go back to here (UIRoot then goes home, or asks to quit at home).
## Screens override it for other ways back (the match's Menu, closing a panel first).
func go_back() -> bool:
	var button := UIRoot.back_button_in(self, ["Back"])
	if button == null:
		return false
	button.pressed.emit()
	return true
