class_name MusicThemes
extends RefCounted
## Music themes the player picks in Settings: Classic (the music in the game download, with its
## seasonal menu tunes) and themes whose tracks the website serves.
##
## Each theme has a calm track for menus, the lobby and the shop, and livelier ones that take turns
## in matches. The tracks don't ship in the game: tools/audio/build_audio.py makes them (from
## tools/audio/recipes.py, which also holds their credits: SoundIndex.THEME_TRACKS) and
## tools/publish_music.py puts them on the website next to the web build (play/music/<name>.ogg)
## and lists them in MANIFEST with a short hash. Audio downloads a track when it is needed, checks it
## against the hash, keeps it in user://music, and plays Classic until it has arrived (or for good,
## when offline). Where the built files are on disk (the editor, tests) they are read from there.
##
## "Surprise me" (SURPRISE, the default until a player picks a theme) isn't a theme: each time the
## screens' music role changes, and each new match, Audio plays a random theme's track for it
## (surprise_track()), never the one it just played.

const SURPRISE := "surprise"
const DEFAULT := SURPRISE  ## What a player who never picked hears.
const MANIFEST := "res://assets/audio/music_manifest.json"
const SETTINGS_FILE := "user://settings.cfg"
## Screens' music roles that play a theme's calm track (matches play its "match" tracks).
const CALM_ROLES := ["menu", "lobby", "shop"]

const THEMES := [
	{"id": "classic", "name": "Classic", "icon": "star",
		"mood": "Music boxes and sunny loops, with seasonal tunes on holidays.", "calm": [], "match": []},
	{"id": "chiptune", "name": "Chiptune", "icon": "robot",
		"mood": "Bleepy 8-bit tunes straight from the arcade.",
		"calm": ["chiptune_stage_select"], "match": ["chiptune_stage_1", "chiptune_stage_2"]},
	{"id": "lofi", "name": "Lo-fi Chill", "icon": "ambience",
		"mood": "Mellow beats to plan your next move to.",
		"calm": ["lofi_laundry_on_the_wire"], "match": ["lofi_poor_but_happy", "lofi_new_shoes"]},
	{"id": "jazz", "name": "Jazz Lounge", "icon": "megaphone",
		"mood": "Smooth sax, piano and vibes for a classy table.",
		"calm": ["jazz_study_and_relax"], "match": ["jazz_sidewalk_shade", "jazz_local_forecast"]},
	{"id": "orchestra", "name": "Epic Orchestra", "icon": "swords",
		"mood": "Brass, drums and strings for the battlefield.",
		"calm": ["orchestra_thaxted"], "match": ["orchestra_heroic_age", "orchestra_five_armies"]},
	{"id": "tropical", "name": "Tropical Island", "icon": "arena",
		"mood": "Steel drums and ukulele under the palm trees.",
		"calm": ["tropical_tiki_bar_mixer"], "match": ["tropical_island_meet_and_greet", "tropical_beachfront_celebration"]},
	{"id": "space", "name": "Space Synth", "icon": "planet",
		"mood": "Glowing synths drifting between the stars.",
		"calm": ["space_1990"], "match": ["space_voxel_revolution", "space_mesmerizing_galaxy"]},
	{"id": "cartoon", "name": "Silly Cartoon", "icon": "taunt",
		"mood": "Bouncy, goofy tunes for playful matches.",
		"calm": ["cartoon_sneaky_snitch"], "match": ["cartoon_quirky_dog", "cartoon_jaunty_gumption"]},
	{"id": "funk", "name": "Retro Funk", "icon": "finale",
		"mood": "Slap bass, wah guitar and a groove to strut to.",
		"calm": ["funk_sleep"], "match": ["funk_make_funk", "funk_eat"]},
	{"id": "synthwave", "name": "Neon Synthwave", "icon": "glow",
		"mood": "Eighties synths and drum machines under neon lights.",
		"calm": ["synthwave_day_dreams"], "match": ["synthwave_night_life", "synthwave_retro_synths"]},
	{"id": "gamer", "name": "Gamer Beats", "icon": "kill",
		"mood": "Punchy electronic beats for the final level.",
		"calm": ["gamer_coins"], "match": ["gamer_final_level", "gamer_hard_mode"]},
	{"id": "chill", "name": "Night Drive", "icon": "lantern",
		"mood": "Soft, dreamy instrumentals for late-night games.",
		"calm": ["chill_deja_vu"], "match": ["chill_night_driving", "chill_childhood"]},
	{"id": "celtic", "name": "Celtic Tavern", "icon": "shield",
		"mood": "Fiddles, pipes and dulcimer: a jig by the fire.",
		"calm": ["celtic_errigal"], "match": ["celtic_fiddles_mcginty", "celtic_galway"]},
	{"id": "zen", "name": "Zen Garden", "icon": "flower",
		"mood": "Koto, flutes and taiko drums.",
		"calm": ["zen_ishikari_lore"], "match": ["zen_shenyang", "zen_mountain_emperor"]},
	{"id": "western", "name": "Wild West", "icon": "territory",
		"mood": "Banjo, fiddle and harmonica out on the range.",
		"calm": ["western_fireflies_and_stardust"], "match": ["western_still_pickin", "western_hillbilly_swing"]},
	{"id": "latin", "name": "Latin Fiesta", "icon": "banderitas",
		"mood": "Bossa nova, samba and a salsa beat.",
		"calm": ["latin_bossa_antigua"], "match": ["latin_samba_isobel", "latin_peppy_pepe"]},
	{"id": "kids", "name": "Playground", "icon": "cute_star",
		"mood": "Ukulele, kazoo and silly polkas.",
		"calm": ["kids_daily_beetle"], "match": ["kids_pixel_peeker_polka", "kids_fluffing_a_duck"]},
	{"id": "swing", "name": "Swing Time", "icon": "bell",
		"mood": "Big band brass and a toe-tapping beat.",
		"calm": ["swing_in_your_arms"], "match": ["swing_hot_swing", "swing_malt_shop_bop"]},
	{"id": "rock", "name": "Arcade Rock", "icon": "bolt",
		"mood": "Crunchy guitars and pounding drums.",
		"calm": ["rock_sock_hop"], "match": ["rock_retrofuture_clean", "rock_exhilarate"]},
]
## The Surprise me row in Settings.
const SURPRISE_INFO := {"id": SURPRISE, "name": "Surprise me", "icon": "shape",
	"mood": "A random theme for every screen and match."}

## Where downloaded tracks are kept, and where the build leaves them (read straight from disk in the
## editor and tests). Tests point these elsewhere, and set url_override to their own server.
static var cache_dir := "user://music"
static var local_dir := "res://assets/audio/themes"
static var url_override := ""

static var _manifest: Variant = null  # name -> hash
static var _streams := {}  # name -> AudioStreamOggVorbis


static func ids() -> Array[String]:
	var out: Array[String] = []
	for theme: Dictionary in THEMES:
		out.append(str(theme["id"]))
	return out


## The theme with this id, or Classic (Surprise me included: it has no tracks of its own).
static func get_theme(id: String) -> Dictionary:
	for theme: Dictionary in THEMES:
		if theme["id"] == id:
			return theme
	return THEMES[0]


## Every track of a theme, the calm ones first.
static func tracks(id: String) -> Array[String]:
	var theme := get_theme(id)
	var out: Array[String] = []
	for track: String in theme["calm"] + theme["match"]:
		out.append(track)
	return out


## The theme's track for a screen's music role ("menu", "lobby", "shop" or "match"; matches take
## turns through the match tracks by `match_count`). "" for Classic, or a role it doesn't cover.
static func track_for(id: String, role: String, match_count := 0) -> String:
	var theme := get_theme(id)
	var list: Array = theme["match"] if role == "match" else (theme["calm"] if role in CALM_ROLES else [])
	return str(list[match_count % list.size()]) if not list.is_empty() else ""


## What the preview button plays: the theme's calm track ("" for Classic, whose menu music is bundled).
static func preview_track(id: String) -> String:
	return track_for(id, "menu")


## The theme a track belongs to ("" for none: Classic's own tracks).
static func theme_of(track: String) -> String:
	for theme: Dictionary in THEMES:
		if (theme["calm"] as Array).has(track) or (theme["match"] as Array).has(track):
			return str(theme["id"])
	return ""


## Surprise me: a track for a screen's music role from a random theme, Classic among them (its own
## `classic` tracks for that role). Never `avoid` (the one just played), nor a track that couldn't be
## downloaded (`skip`) or isn't published. "" for a role the themes don't cover.
static func surprise_track(role: String, classic: Array, avoid: String, skip: Dictionary, rng: RandomNumberGenerator) -> String:
	if role != "match" and not role in CALM_ROLES:
		return ""
	var choices: Array[Array] = []  # Per theme, the tracks it could play.
	for theme: Dictionary in THEMES:
		var own: Array = classic if theme["id"] == "classic" else (theme["match"] if role == "match" else theme["calm"])
		var usable := own.filter(func(track: String) -> bool:
			return track != avoid and not skip.has(track) and (theme["id"] == "classic" or version(track) != ""))
		if not usable.is_empty():
			choices.append(usable)
	if choices.is_empty():
		return str(classic[0]) if not classic.is_empty() else ""
	var tracks: Array = choices[rng.randi_range(0, choices.size() - 1)]
	return str(tracks[rng.randi_range(0, tracks.size() - 1)])


## The saved choice (Settings writes it with ui.set_setting("music_theme", id)): Surprise me until the
## player picks one. A player who picked Classic keeps it.
static func saved() -> String:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_FILE)
	var id := str(cfg.get_value("ui", "music_theme", DEFAULT))
	return SURPRISE if id == SURPRISE else str(get_theme(id)["id"])


# --- Files ------------------------------------------------------------------------------------------

## The track's hash in the manifest ("" when it isn't published).
static func version(track: String) -> String:
	return str(_manifest_data().get(track, ""))


## Where the website serves the tracks: next to the web build, else on the game's server.
static func base_url() -> String:
	if url_override != "":
		return url_override
	if OS.has_feature("web"):
		var here: Variant = JavaScriptBridge.eval("new URL('music/', document.baseURI).href", true)
		if here is String and str(here).begins_with("http"):
			return str(here)
	return ApiManager.base_url + "/play/music/"


static func url(track: String) -> String:
	return "%s%s.ogg?v=%s" % [base_url(), track, version(track)]


## The track ready to play, or null when it has to be downloaded first: already loaded, built on
## this disk, or downloaded before (the cache file's name carries the hash it was checked against).
static func cached_stream(track: String) -> AudioStream:
	if _streams.has(track):
		return _streams[track]
	var stream: AudioStreamOggVorbis = null
	var local := "%s/%s.ogg" % [local_dir, track]
	if local_dir != "" and FileAccess.file_exists(local):
		stream = stream_from_bytes(FileAccess.get_file_as_bytes(local))
	elif version(track) != "" and FileAccess.file_exists(_cache_file(track)):
		stream = stream_from_bytes(FileAccess.get_file_as_bytes(_cache_file(track)))
	if stream != null:
		_streams[track] = stream
	return stream


## Checks downloaded bytes against the manifest, keeps them in the cache (dropping older versions)
## and returns the stream; null if they aren't the published track.
static func store(track: String, bytes: PackedByteArray) -> AudioStream:
	if bytes.is_empty() or version(track) == "" or hash_of(bytes) != version(track):
		return null
	var stream := stream_from_bytes(bytes)
	if stream == null:
		return null
	DirAccess.make_dir_recursive_absolute(cache_dir)
	for old: String in DirAccess.get_files_at(cache_dir):
		if old.begins_with(track + ".") and old != _cache_file(track).get_file():
			DirAccess.remove_absolute(cache_dir.path_join(old))
	var file := FileAccess.open(_cache_file(track), FileAccess.WRITE)
	if file:
		file.store_buffer(bytes)
		file.close()
	_streams[track] = stream
	return stream


static func stream_from_bytes(bytes: PackedByteArray) -> AudioStreamOggVorbis:
	if bytes.size() < 4 or bytes.slice(0, 4).get_string_from_ascii() != "OggS":
		return null
	var stream := AudioStreamOggVorbis.load_from_buffer(bytes)
	if stream != null:
		stream.loop = true
	return stream


## The first 8 hex digits of the bytes' MD5, as tools/publish_music.py writes them.
static func hash_of(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(bytes)
	return ctx.finish().hex_encode().left(8)


## Forgets loaded tracks (tests).
static func clear() -> void:
	_streams.clear()
	_manifest = null


# --- Credits ----------------------------------------------------------------------------------------

## The credits per theme for the Credits screen: [{"theme": name, "lines": [...]}], CC0 tracks in
## one line, each CC BY track on its own line in the form its licence asks for.
static func credits() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for theme: Dictionary in THEMES:
		var free: Array[String] = []
		var author := ""
		var lines: Array[String] = []
		for track in tracks(theme["id"]):
			var info: Dictionary = SoundIndex.THEME_TRACKS.get(track, {})
			if str(info.get("licence", "")).begins_with("CC0"):
				free.append("\"%s\"" % info["title"])
				author = str(info["author"])
			elif not info.is_empty():
				lines.append(str(info["credit"]))
		if not free.is_empty():
			var titles: String = ", ".join(free.slice(0, -1)) + (" and " if free.size() > 1 else "") + str(free.back())
			lines.push_front("%s by %s, from OpenGameArt.org (CC0)." % [titles, author])
		if not lines.is_empty():
			out.append({"theme": str(theme["name"]), "lines": lines})
	return out


static func _cache_file(track: String) -> String:
	return "%s/%s.%s.ogg" % [cache_dir, track, version(track)]


static func _manifest_data() -> Dictionary:
	if _manifest == null:
		_manifest = {}
		if FileAccess.file_exists(MANIFEST):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
			if parsed is Dictionary:
				_manifest = parsed.get("files", {})
	return _manifest
