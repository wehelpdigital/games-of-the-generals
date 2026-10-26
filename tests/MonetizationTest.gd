extends SmokeTestBase
## The monetization model, offline (no server: ApiManager.mock answers):
##   - no play limits: the Commander Pass battery, upgrade dialog and pass sheet are gone, and every
##     script still compiles without them;
##   godot --headless --path . --audio-driver Dummy res://tests/MonetizationTest.tscn

const REMOVED_CLASSES := ["PlayPass", "BattleBattery", "PlayPassBadge", "UpgradeDialog", "CommanderPassSheet"]
const REMOVED_FILES := [
	"res://core/PlayPass.gd", "res://ui/widgets/BattleBattery.gd", "res://ui/widgets/PlayPassBadge.gd",
	"res://ui/widgets/UpgradeDialog.gd", "res://ui/widgets/CommanderPassSheet.gd",
]


func _ready() -> void:
	_no_battery_classes()
	_every_script_compiles()
	finish()


# --- No limits --------------------------------------------------------------------------------

func _no_battery_classes() -> void:
	var known := {}
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		known[str(entry["class"])] = true
	for name: String in REMOVED_CLASSES:
		check(not known.has(name), "no %s class" % name)
	for path: String in REMOVED_FILES:
		check(not FileAccess.file_exists(path), "%s is gone" % path)


## Every script under res:// (not addons) compiles, so nothing still names a removed class.
func _every_script_compiles() -> void:
	var bad: Array[String] = []
	var count := 0
	var stack: Array[String] = ["res://"]
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		for sub: String in DirAccess.get_directories_at(dir):
			if not sub.begins_with(".") and sub != "addons":
				stack.append(dir.path_join(sub))
		for file: String in DirAccess.get_files_at(dir):
			if not file.ends_with(".gd"):
				continue
			count += 1
			var script: Script = load(dir.path_join(file))
			if script == null or not script.can_instantiate():
				bad.append(dir.path_join(file))
	check(count > 200 and bad.is_empty(), "all %d scripts compile%s" % [count, "" if bad.is_empty() else " (not: %s)" % ", ".join(bad)])
	for path: String in bad:
		var source := FileAccess.get_file_as_string(path)
		for name: String in REMOVED_CLASSES:
			check(not source.contains(name + "."), "%s doesn't use %s" % [path, name])
