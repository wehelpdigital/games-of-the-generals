@tool
extends EditorPlugin
## Android exports get the animated loader (GameLoader.java here): Godot can only show a still image
## while it starts, so Android draws this over the game's view until the first frame is up.
##
## Every Android export puts it into the Gradle build template (android/build/, generated and not in
## git): the Java class, the logo layers and font it draws with, and the calls to it in GodotApp.java.

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = LoaderExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class LoaderExport:
	extends EditorExportPlugin

	const BUILD := "res://android/build/"
	const GODOT_APP := BUILD + "src/main/java/com/godot/game/GodotApp.java"
	const FILES := {
		"res://addons/android_loader/GameLoader.java": "src/main/java/com/godot/game/GameLoader.java",
		"res://assets/brand/layers/shield.png": "res/drawable-nodpi/loader_shield.png",
		"res://assets/brand/layers/star.png": "res/drawable-nodpi/loader_star.png",
		"res://assets/brand/layers/wordmark.png": "res/drawable-nodpi/loader_wordmark.png",
		"res://assets/brand/layers/ribbon.png": "res/drawable-nodpi/loader_ribbon.png",
		"res://assets/brand/layers/sparkle.png": "res/drawable-nodpi/loader_sparkle.png",
		"res://assets/fonts/LilitaOne-Regular.ttf": "res/font/loader_font.ttf",
	}
	## Lines of GodotApp.java -> the call that goes after each.
	const CALLS := {
		"super.onCreate(savedInstanceState);": "GameLoader.show(this);",
		"runOnUiThread(updateWindowAppearance);": "GameLoader.engineStarted(this);",
	}

	func _get_name() -> String:
		return "AndroidLoader"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform.get_os_name() == "Android"

	func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		if not features.has("android"):
			return
		for source: String in FILES:
			var target: String = BUILD + FILES[source]
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))
			var file := FileAccess.open(target, FileAccess.WRITE)
			file.store_buffer(FileAccess.get_file_as_bytes(source))
		var text := FileAccess.get_file_as_string(GODOT_APP)
		for line: String in CALLS:
			var call_line: String = CALLS[line]
			if text.contains(call_line):
				continue
			if not text.contains(line):
				push_error("Android loader: \"%s\" isn't in GodotApp.java any more, so the loader won't work properly." % line)
				continue
			text = text.replace(line, "%s\n\t\t%s" % [line, call_line])
		var app := FileAccess.open(GODOT_APP, FileAccess.WRITE)
		app.store_string(text)
