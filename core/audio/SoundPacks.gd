class_name SoundPacks
extends RefCounted
## The free sound effect packs and voice packs players pick in Settings > Sound. They are not sold:
## no shop, catalogue or Loadout entries, everyone has all of them.
##
## A sound pack swaps the sounds of a match's core moments (EVENTS: picking up, moving and placing a
## piece, the start, your turn, clashes, powerup cards, the turn clock, the end). Shop items keep
## their own sounds: a pack speaks only where the free default would (no move style, the Comic Burst
## kill effect, the Classic Clash battle clip). A voice pack swaps your general's reactions (good,
## bad, wow, win, lose). Both are built by tools/audio/build_audio.py from tools/audio/recipes.py
## (SOUND_PACKS, VOICE_PACKS) into SoundIndex.
##
## "Surprise me" (SURPRISE) is the default until a player picks: Audio draws a pack and a voice for
## each match (draw()) and keeps them until the next one.

const SURPRISE := "surprise"
const SFX_SETTING := "sound_pack"
const VOICE_SETTING := "voice_pack"
const SETTINGS_FILE := "user://settings.cfg"
## The core moments a sound pack covers (recipes.SOUND_EVENTS).
const EVENTS := ["select", "move", "place", "start", "turn", "hit", "clash_win", "clash_lose", "clash_tie",
	"card", "card_foe", "power_good", "power_bad", "tick", "urgent", "timeout", "victory", "defeat"]
const VOICE_KINDS := ["good", "bad", "wow", "win", "lose"]
## What Settings plays when a pack is previewed: [event, seconds after the start].
const DEMO := [["select", 0.0], ["move", 0.35], ["clash_win", 0.95], ["turn", 1.9], ["victory", 2.6]]
## A voice preview: a reaction, then a match won.
const VOICE_DEMO := [["good", 0.0], ["win", 1.6]]
const SURPRISE_INFO := {"name": "Surprise me", "icon": "shape",
	"blurb": "A different one every match, picked at random."}


static func sfx_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in SoundIndex.SOUND_PACKS:
		out.append(id)
	return out


static func voice_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in SoundIndex.VOICE_PACKS:
		out.append(id)
	return out


## A sound pack's name, icon, blurb and credit ({} for an unknown id).
static func sfx_pack(id: String) -> Dictionary:
	return SoundIndex.SOUND_PACKS.get(id, {})


static func voice_pack(id: String) -> Dictionary:
	return SoundIndex.VOICE_PACKS.get(id, {})


## The sounds a pack plays for an event (one is picked each time; empty: silent).
static func sounds(pack: String, event: String) -> Array:
	return (SoundIndex.SOUND_PACKS.get(pack, SoundIndex.SOUND_PACKS["classic"])["events"] as Dictionary).get(event, [])


## A voice pack's lines for a reaction.
static func lines(pack: String, kind: String) -> Array:
	return (SoundIndex.VOICE_PACKS.get(pack, SoundIndex.VOICE_PACKS["general"])["lines"] as Dictionary).get(kind, [])


## The player's choices (Settings writes them with ui.set_setting): SURPRISE until they pick one, and
## again if the pack they picked is gone.
static func saved_sfx() -> String:
	return _saved(SFX_SETTING, SoundIndex.SOUND_PACKS)


static func saved_voice() -> String:
	return _saved(VOICE_SETTING, SoundIndex.VOICE_PACKS)


## The pack a choice plays now: the choice itself, or for SURPRISE a random one that isn't `last`.
static func draw(choice: String, ids: Array[String], last: String, rng: RandomNumberGenerator) -> String:
	if choice != SURPRISE and ids.has(choice):
		return choice
	var pool := ids.filter(func(id: String) -> bool: return id != last)
	if pool.is_empty():
		pool = ids
	return str(pool[rng.randi_range(0, pool.size() - 1)])


static func _saved(key: String, packs: Dictionary) -> String:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_FILE)
	var id := str(cfg.get_value("ui", key, SURPRISE))
	return id if packs.has(id) else SURPRISE
