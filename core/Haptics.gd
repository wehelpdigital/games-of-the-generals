class_name Haptics
extends RefCounted
## A short buzz at a match's big moments (your turn, two pieces clashing, the last seconds on your
## clock, the end) on phones (the Android app, the web game in a phone's browser) and on the
## controller in use (Steam Deck, a pad). Settings → Battles → Vibration turns it off.
##
##     Haptics.buzz("clash")

const SETTING := "vibration"  ## In the settings file's "ui" section: on unless turned off.
const SETTINGS_FILE := "user://settings.cfg"
const PULSES := {  ## kind -> [milliseconds, strength 0..1]
	"tick": [15, 0.25],  # Each of your turn's last three seconds.
	"turn": [30, 0.4],
	"clash": [60, 0.75],
	"win": [90, 0.6],
	"lose": [250, 1.0],
}

static var last := ""  ## The last buzz asked for (what tests check: a desktop has nothing to buzz).
static var _enabled: Variant = null  # Read from the settings file once; set_enabled() keeps it current.


static func buzz(kind: String) -> void:
	if not PULSES.has(kind) or not enabled():
		return
	last = kind
	var pulse: Array = PULSES[kind]
	if GamepadCursor.pad >= 0:
		Input.start_joy_vibration(GamepadCursor.pad, float(pulse[1]) * 0.6, float(pulse[1]), float(pulse[0]) / 1000.0)
	elif OS.has_feature("mobile") or OS.has_feature("web"):  # Browsers without vibration ignore it.
		Input.vibrate_handheld(int(pulse[0]), float(pulse[1]))


static func enabled() -> bool:
	if _enabled == null:
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS_FILE)
		_enabled = bool(cfg.get_value("ui", SETTING, true))
	return bool(_enabled)


## Settings' toggle (which saves the choice itself).
static func set_enabled(on: bool) -> void:
	_enabled = on
