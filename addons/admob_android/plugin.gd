@tool
extends EditorPlugin
## Adds AdMob to every Android export: Poing Studios' Android libraries (bin/, from their
## godot-admob-plugin v5.1.0 release, android-template-v4.7.2: the "PoingGodotAdMob*" engine
## singletons core/Ads.gd talks to, consent form included), Google's Next-Gen Mobile Ads SDK from
## Maven, and the app's AdMob app ID in the manifest (the SDK stops the app at start without one).
##
## The app ID: the environment variable SALPAKAN_ADMOB_APP_ID, else the project setting
## salpakan/android/admob_app_id, else Google's sample app ID (test ads only). A release export with
## the sample ID says so: set the real one (AdMob → Apps → App settings) before Production.
## Only Poing's runtime libraries are here, not their editor add-on (docs/android.md).

const SETTING := "salpakan/android/admob_app_id"
const SAMPLE_APP_ID := "ca-app-pub-3940256099942544~3347511713"  ## Google's sample: test ads only.
const DEPENDENCIES := [
	"com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.4.0",
	"androidx.constraintlayout:constraintlayout:2.2.0",
]

var _export: AdMobExport


func _enter_tree() -> void:
	if not ProjectSettings.has_setting(SETTING):
		ProjectSettings.set_setting(SETTING, "")
	ProjectSettings.set_initial_value(SETTING, "")
	_export = AdMobExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class AdMobExport:
	extends EditorExportPlugin

	static func app_id() -> String:
		var id := OS.get_environment("SALPAKAN_ADMOB_APP_ID").strip_edges()
		if id == "" and ProjectSettings.has_setting(SETTING):
			id = str(ProjectSettings.get_setting(SETTING)).strip_edges()
		return id if id != "" else SAMPLE_APP_ID

	func _get_name() -> String:
		return "SalpakanAdMob"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		var variant := "debug" if debug else "release"
		return PackedStringArray([
			"admob_android/bin/poing-godot-admob-ads-%s.aar" % variant,
			"admob_android/bin/poing-godot-admob-core-%s.aar" % variant,
		])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(DEPENDENCIES)

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return '\n\t\t<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s"/>\n' % app_id()

	func _export_begin(features: PackedStringArray, is_debug: bool, _path: String, _flags: int) -> void:
		if features.has("android") and not is_debug and app_id() == SAMPLE_APP_ID:
			push_warning("AdMob: this release uses Google's sample app ID (test ads only). Set SALPAKAN_ADMOB_APP_ID or %s before a Production release." % SETTING)
