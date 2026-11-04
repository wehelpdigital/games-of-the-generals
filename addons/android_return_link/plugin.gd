@tool
extends EditorPlugin
## Android exports get the link the phone's browser comes back to the app on after Continue with
## Google (GoogleSignIn.APP_LINK): an exported activity-alias of the game's activity that opens it.
##
## It goes into the build template's own manifest (android/build/src/main/, generated and not in git,
## so every export checks), not through EditorExportPlugin's manifest hooks. The game's activity isn't
## exported, so an intent filter inside it can't be reached from a browser, and the application hook
## writes ahead of that activity. Android refuses to install an alias declared before its target, and
## the template's manifest is merged in after it.

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = ReturnLinkExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class ReturnLinkExport:
	extends EditorExportPlugin

	const MANIFEST := "res://android/build/src/main/AndroidManifest.xml"
	const ALIAS_NAME := ".GoogleSignInReturn"
	const ALIAS := """        <activity-alias
            android:name=".GoogleSignInReturn"
            android:targetActivity=".GodotApp"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="com.salpakan.tactics" android:host="google" />
            </intent-filter>
        </activity-alias>

    </application>"""

	func _get_name() -> String:
		return "AndroidReturnLink"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform.get_os_name() == "Android"

	func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		if not features.has("android"):
			return
		var text := FileAccess.get_file_as_string(MANIFEST)
		if text.contains(ALIAS_NAME):
			return
		if not text.contains("</application>"):
			push_error("Android return link: no <application> in %s, so Continue with Google can't come back to the app." % MANIFEST)
			return
		var file := FileAccess.open(MANIFEST, FileAccess.WRITE)
		file.store_string(text.replace("    </application>", ALIAS))
		print("Android return link: added %s to the build template's manifest." % ALIAS_NAME)
