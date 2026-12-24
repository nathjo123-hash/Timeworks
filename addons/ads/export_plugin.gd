@tool
extends EditorExportPlugin
## Adds the ad library to Android builds. Follows the exporter in Poing Studios' godot-admob-plugin 5.1.0 (MIT),
## with only the parts this game uses. See docs/THIRD_PARTY.md.

const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const BIN := "res://addons/ads/bin/poing-godot-admob-%s-%s.aar"
const GRADLE := "res://android/build/build.gradle"
const PATCH := """
// Added by addons/ads: Google's new ads library must not meet the old one.
configurations.configureEach {
    exclude group: "com.google.android.gms", module: "play-services-ads"
    exclude group: "com.google.android.gms", module: "play-services-ads-lite"
    resolutionStrategy.force "androidx.browser:browser:1.8.0"
}
"""


func _get_name() -> String:
	return "RewardAds"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
	var v := "debug" if debug else "release"
	return PackedStringArray([BIN % ["ads", v], BIN % ["core", v]])


func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	return PackedStringArray(["com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.4.0",
		"androidx.constraintlayout:constraintlayout:2.2.0"])


static func app_id(debug: bool) -> String:
	var live := str(ProjectSettings.get_setting("ads/app_id", ""))
	var unit := str(ProjectSettings.get_setting("ads/rewarded_id", ""))
	return TEST_APP_ID if debug or live == "" or unit == "" else live


func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, debug: bool) -> String:
	return "<meta-data android:name=\"com.google.android.gms.ads.APPLICATION_ID\" android:value=\"%s\"/>\n" % app_id(debug)


func _export_begin(features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
	if not features.has("android") or not FileAccess.file_exists(GRADLE):
		return
	var text := FileAccess.get_file_as_string(GRADLE)
	if text.contains("addons/ads"):
		return
	var f := FileAccess.open(GRADLE, FileAccess.WRITE)
	f.store_string(text + PATCH)
	f.close()
