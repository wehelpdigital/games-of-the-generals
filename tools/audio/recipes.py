"""Every sound in the game: how it is built, and which shop items use it.

`SFX` and `LOOPS` map a sound name to a builder (no arguments, returns mono float32 at SR).
`MUSIC` lists the tracks. `ITEMS` maps each shop item (category -> slug) to a sound name;
`KEYWORDS` and `DEFAULTS` give later items a fitting sound without editing this file.
`THEME_MUSIC` lists the music themes' tracks, which the website serves (core/audio/MusicThemes.gd).
`SOUND_PACKS` and `VOICE_PACKS` are the free sound effect and voice packs players pick in Settings
(core/audio/SoundPacks.gd): each names the sounds it plays for the match's core moments, or for your
general's reactions, and registers their builders in `SFX`.

Kill effects start when the effect starts: action kills wind up and hit at the impact time the
effect reports (KillFX.ACTIONS[...].impact), which is the delay used for the hit layer here.
Taunts fly for 1.0 s (TauntFX.FLIGHT_TIME) before they land: the payload sits at 1.0 s.
"""

from pathlib import Path

import numpy as np

from sfxlib import *  # noqa: F401,F403 (the recipe vocabulary)
import sfxlib as S

SOURCES = Path(".")  # Set by build_audio.py: the folder with the unpacked source packs.
_index = {}


def _build_index():
    if _index:
        return
    for p in SOURCES.rglob("*"):
        if p.suffix.lower() not in (".ogg", ".wav", ".mp3"):
            continue
        parts = p.relative_to(SOURCES).parts
        packs = [q for q in parts if q.startswith("k_") or q in ("junkala", "voice_u67", "freesound")]
        if not packs:
            continue
        pack = {"voice_u67": "voice", "freesound": "fs"}.get(packs[0], packs[0].replace("k_", ""))
        key = f"j/{p.stem}" if pack == "junkala" else f"{pack}/{p.stem}"
        if pack == "voiceover":  # Kenney's Voiceover Pack says every line twice: Male/ and Female/.
            key = f"voiceover/{p.parent.name.lower()}_{p.stem}"
        _index.setdefault(key, p)


def K(key, gain=0.0, start=0.0, length=None):
    """A Kenney sound by "pack/name" (interface, impact, rpg, scifi, casino, digital, jingles)."""
    _build_index()
    x = S.load(_index[key], start, length)
    return x * (10 ** (gain / 20))


def J(name, gain=0.0, start=0.0, length=None):
    """A sound from Juhani Junkala's collection, by file name."""
    _build_index()
    x = S.load(_index[f"j/{name}"], start, length)
    return x * (10 ** (gain / 20))


def V(name, gain=0.0):
    """A line from Sadiquecat's U67 Voice Acting pack (CC0), by the name it is saved under in
    x/voice_u67 (its SOURCES.tsv lists each clip's title and page), trimmed to the words."""
    _build_index()
    return _words(S.load(_index[f"voice/{name}"])) * (10 ** (gain / 20))


def KV(line, voice="male", gain=0.0):
    """A line from Kenney's Voiceover Pack (CC0), said by its male or female voice, trimmed to the words."""
    _build_index()
    return _words(S.load(_index[f"voiceover/{voice}_{line}"])) * (10 ** (gain / 20))


def KF(line, gain=0.0):
    """A line from Kenney's Voiceover Pack: Fighter (CC0), trimmed to the words."""
    _build_index()
    return _words(S.load(_index[f"fighter/{line}"])) * (10 ** (gain / 20))


def FS(name, part=None, gain=0.0, start=0.0, length=None):
    """A CC0 sound from Freesound by the name it is saved under in x/freesound (FREESOUND below names
    each one's title, author and page). `part` picks the n-th loud event in it (parts()), else it is
    trimmed to where it is loud."""
    _build_index()
    x = S.load(_index[f"fs/{name}"], start, length)
    if part is not None:
        a, b = parts(x)[part]
        x = x[max(0, a - int(0.02 * S.SR)):b + int(0.06 * S.SR)]
        x = S.fade(x, 0.004, 0.04)
    else:
        x = _words(x, 0.01)
    return x * (10 ** (gain / 20))


def _words(x, floor=0.02):
    """A recording trimmed to where it is louder than `floor` of its peak (a little room either side)."""
    loud = np.flatnonzero(np.abs(x) > floor * np.max(np.abs(x)))
    if loud.size:
        pad = int(0.03 * S.SR)
        x = x[max(0, loud[0] - pad):loud[-1] + pad]
    return S.fade(x, 0.005, 0.04)


def parts(x, floor_db=-28.0):
    """The loud events in a recording (each quack, bark or clang): 10 ms windows above `floor_db` of the
    loudest, gaps under 80 ms joined, events under 40 ms dropped. [(start, end)] in samples."""
    hop = int(0.01 * S.SR)
    n = len(x) // hop
    rms = np.sqrt((x[:n * hop].reshape(n, hop) ** 2).mean(axis=1)) + 1e-9
    on = 20 * np.log10(rms / rms.max()) > floor_db
    found, i = [], 0
    while i < n:
        if not on[i]:
            i += 1
            continue
        j = i
        while j < n and on[j]:
            j += 1
        if found and i - found[-1][1] < 8:
            found[-1][1] = j
        else:
            found.append([i, j])
        i = j
    return [(a * hop, b * hop) for a, b in found if b - a >= 4]


def source_files_of(builder):
    """Which source files a builder reads (for CREDITS.md)."""
    _build_index()
    used = []
    real_k, real_j, real_v, real_kv, real_kf, real_fs = K, J, V, KV, KF, FS

    def k(key, *a, **kw):
        used.append(str(_index.get(key, key)))
        return real_k(key, *a, **kw)

    def j(name, *a, **kw):
        used.append(str(_index.get(f"j/{name}", name)))
        return real_j(name, *a, **kw)

    def v(name, *a, **kw):
        used.append(str(_index.get(f"voice/{name}", name)))
        return real_v(name, *a, **kw)

    def kv(line, voice="male", *a, **kw):
        used.append(str(_index.get(f"voiceover/{voice}_{line}", line)))
        return real_kv(line, voice, *a, **kw)

    def kf(line, *a, **kw):
        used.append(str(_index.get(f"fighter/{line}", line)))
        return real_kf(line, *a, **kw)

    def fs(name, *a, **kw):
        used.append(str(_index.get(f"fs/{name}", name)))
        return real_fs(name, *a, **kw)

    globals().update(K=k, J=j, V=v, KV=kv, KF=kf, FS=fs)
    try:
        builder()
    finally:
        globals().update(K=real_k, J=real_j, V=real_v, KV=real_kv, KF=real_kf, FS=real_fs)
    return used


def throw(payload, at=1.0):
    """A thrown taunt: a whoosh on launch, the payload when it lands."""
    return mix((whoosh(0.45, 600, 1800), 0, -10), (payload, at, 0))


def crowd(d=4.0):
    x = bandpass(noise(d, "pink"), 300, 2500)
    tt = seconds(d)
    lfo = 0.6 + 0.4 * np.sin(2 * np.pi * 0.7 * tt) * np.sin(2 * np.pi * 1.9 * tt + 1)
    return (x * lfo * 0.5).astype(np.float32)


def flaps(d=1.0, count=6):
    return mix(*[(lowpass(noise(0.05, "pink"), 900) * env_exp(0.05, 0.015), i * d / count, -4) for i in range(count)], length=d)


def sad_trombone():
    notes = [(392.0, 0.32), (370.0, 0.32), (349.2, 0.32), (329.6, 0.9)]
    layers, t = [], 0.0
    for f, d in notes:
        w = lowpass(vibrato_tone(f, d, 6, 0.012 if d < 0.5 else 0.03, "saw"), 1400) * env_swell(d, 0.1, 0.5, 0.6)
        layers.append((w, t, 0))
        t += d
    return mix(*layers)


# --- One-shot sounds -----------------------------------------------------------------------------

SFX = {
    # Interface.
    "ui_click": lambda: K("interface/click_002"),
    "ui_tab": lambda: K("interface/select_002"),
    "ui_open": lambda: K("interface/maximize_003"),
    "ui_close": lambda: K("interface/minimize_003"),
    "ui_back": lambda: K("interface/back_002"),
    "ui_toast": lambda: K("interface/pluck_001"),
    "ui_error": lambda: K("interface/error_004"),
    "ui_confirm": lambda: K("interface/confirmation_001"),
    "ui_toggle": lambda: K("interface/toggle_002"),
    "ui_equip": lambda: mix(K("casino/chip-lay-2"), (K("interface/switch_005"), 0.02, -8)),
    "ui_purchase": lambda: mix(J("sfx_coin_cluster3"), (K("interface/confirmation_002"), 0.12, -2)),
    "ui_notify": lambda: K("interface/bong_001"),
    "coins": lambda: J("sfx_coin_double3"),
    "daily_reward": lambda: mix(J("sfx_coin_cluster5"), (arpeggio([659.26, 783.99, 1046.5, 1318.5], 0.08), 0.1, -6)),
    "rank_up": lambda: J("sfx_sounds_fanfare3"),
    "achievement": lambda: mix(J("sfx_sounds_powerup6"), (twinkle(0.8, 8), 0.1, -8)),
    # Gameplay.
    "piece_pickup": lambda: pitch(K("casino/chip-lay-1"), 1.1),
    "piece_place": lambda: K("impact/impactWood_light_002"),
    "piece_move": lambda: mix((K("casino/card-slide-2"), 0, -8), (K("impact/impactWood_light_003"), 0.16, -2)),
    "setup_shuffle": lambda: fade(K("casino/card-shuffle", length=1.4), 0, 0.25),
    "ready": lambda: K("interface/confirmation_003"),
    "match_start": lambda: arpeggio([523.25, 659.26, 783.99, 1046.5], 0.09),
    "your_turn": lambda: arpeggio([659.26, 987.77], 0.09, 0.5),
    "clash_hit": lambda: K("impact/impactPunch_medium_001"),
    "clash_tie": lambda: mix(K("impact/impactPunch_heavy_002"), (K("impact/impactPlate_heavy_001"), 0.02, -4)),
    "flag_capture": lambda: J("sfx_sounds_fanfare2"),
    "timer_tick": lambda: K("interface/tick_001"),
    "timer_urgent": lambda: pitch(K("interface/tick_002"), 1.25),
    "timeout": lambda: J("sfx_sounds_error5"),
    "card_draw": lambda: K("casino/card-slide-5"),
    "card_flip": lambda: K("casino/card-shove-2"),
    "card_slam": lambda: mix(K("casino/card-place-3"), (K("impact/impactSoft_heavy_001"), 0, -3), (twinkle(0.5, 4, 6), 0.05, -14)),
    "card_reveal": lambda: mix(K("casino/cards-pack-open-1"), (K("digital/powerUp4"), 0.1, -6)),
    "powerup_good": lambda: J("sfx_sounds_powerup3"),
    "powerup_bad": lambda: J("sfx_sounds_negative1"),
    "chat_message": lambda: pitch(K("interface/pluck_002"), 1.2),
    "shoutout": lambda: mix((party_horn(0.5, 600), 0, -6), (J("sfx_sounds_fanfare1"), 0.1, 0)),
    "victory": lambda: mix(J("sfx_sounds_fanfare2"), (applause(2.0), 0.4, -10)),
    "defeat": lambda: sad_trombone(),
    # Voice reactions (Audio.voice): your general's "Nice!", "Oh no!" and "Woohoo!" in a match.
    "voice_nice_1": lambda: V("nice_1"),
    "voice_nice_2": lambda: V("nice_2"),
    "voice_sweet_1": lambda: V("sweet_1"),
    "voice_sweet_2": lambda: V("sweet_2"),
    "voice_sweet_3": lambda: V("sweet_3"),
    "voice_yes_1": lambda: V("yes_1"),
    "voice_yes_2": lambda: V("yes_2"),
    "voice_yes_3": lambda: V("yes_3"),
    "voice_yes_4": lambda: V("yes_4"),
    "voice_yay": lambda: V("yay"),
    "voice_woohoo": lambda: V("woohoo"),
    "voice_awesome": lambda: V("awesome"),
    "voice_easy_1": lambda: V("easy_1"),
    "voice_easy_2": lambda: V("easy_2"),
    "voice_told_ya": lambda: V("told_ya"),
    "voice_thats_right": lambda: V("thats_right"),
    "voice_oh_yeah": lambda: V("oh_yeah"),
    "voice_too_slow": lambda: V("too_slow"),
    "voice_was_easy": lambda: V("was_easy"),
    "voice_nice_try": lambda: V("nice_try"),
    "voice_oh_no": lambda: V("oh_no"),
    "voice_ohh_noo": lambda: V("ohh_noo"),
    "voice_dang": lambda: V("dang"),
    "voice_man": lambda: V("man"),
    "voice_oh_well": lambda: V("oh_well"),
    "voice_oh_well_2": lambda: V("oh_well_2"),
    "voice_why_me": lambda: V("why_me"),
    "voice_oof_1": lambda: V("oof_1"),
    "voice_oof_2": lambda: V("oof_2"),
    "voice_ow": lambda: V("ow"),
    "voice_uh_oh": lambda: V("uh_oh"),
    "voice_seriously": lambda: V("seriously"),
    "voice_come_on": lambda: V("come_on"),
    "voice_kidding_me": lambda: V("kidding_me"),
    "voice_woow": lambda: V("woow"),
    "voice_wow_2": lambda: V("wow_2"),
    "voice_whoa": lambda: V("whoa"),
    "voice_what_happened": lambda: V("what_happened"),
    "voice_wait_what": lambda: V("wait_what"),
    # Kill effects: the hit lands at the effect's impact time (see the module docstring).
    "kill_classic": lambda: mix(K("impact/impactPunch_heavy_001"), (pop(600), 0, -6), (whoosh(0.25, 800, 3000), 0, -14)),
    "kill_fire_explosion": lambda: mix(J("sfx_exp_short_soft3"), (crackle(0.8), 0.02, -8), (fire_whoosh(0.6), 0, -6)),
    "kill_ice_shatter": lambda: mix(K("impact/impactGlass_heavy_002"), (bell(2093, 0.6), 0, -10), (bell(2637, 0.5), 0.05, -12)),
    "kill_pixel_burst": lambda: mix(J("sfx_exp_short_hard8"), (chip8([1046.5, 784, 523.25], 0.04), 0, -8)),
    "kill_confetti": lambda: mix(pop(400, 0.12), (crunch(0.5, 14), 0.05, -12), (party_horn(0.5), 0.05, -8), (applause(0.9), 0.1, -14)),
    "kill_lightning_strike": lambda: thunder(1.6),
    "kill_black_hole": lambda: mix(tone((900, 40), 1.1) * env_swell(1.1, 0.7), (swirl(1.1, 1200, 200), 0, -6), (K("scifi/lowFrequency_explosion_000"), 1.0, -8)),
    "kill_sakura_burst": lambda: mix((swirl(0.9, 600, 2400), 0, -8), (twinkle(1.0, 8), 0, -2)),
    "kill_ghost": lambda: ghost_boo(1.0),
    "kill_toxic_splat": lambda: mix(splat(0.4), (bubbles(0.9, 12, 300, 900), 0.1, -4), (fade(K("scifi/slime_000", length=0.8), 0, 0.2), 0, -6)),
    "kill_star_shower": lambda: mix(twinkle(1.2, 14, 3), (arpeggio([1046.5, 1318.5, 1568, 2093], 0.06), 0, -6)),
    "kill_bazooka": lambda: mix((J("sfx_wpn_missilelaunch"), 0, -2), (J("sfx_exp_medium4"), 0.45, 0)),
    "kill_wizard_fireball": lambda: mix((K("digital/phaserUp3"), 0, -8), (fire_whoosh(0.55), 0, -4), (J("sfx_exp_short_soft5"), 0.55, 0), (crackle(0.6), 0.57, -8)),
    "kill_earth_shaman": lambda: mix(rumble(1.2, 110), (K("impact/impactMining_002"), 0.35, 0), (K("impact/impactMining_004"), 0.42, -4), (lowpass(noise(0.6, "brown"), 500) * env_exp(0.6, 0.15), 0.36, -4)),
    "kill_airstrike": lambda: mix((whoosh(0.6, 300, 1500), 0, -8), (whistle_fall(0.75, 2600, 900), 0, -4), (J("sfx_exp_medium7"), 0.75, 0)),
    "kill_ninja_slash": lambda: mix((whoosh(0.28, 1500, 6000), 0, -4), (K("rpg/knifeSlice"), 0.3, 0), (metal_ring(3200, 0.4), 0.3, -10)),
    "kill_storm_caller": lambda: mix((wind(0.6, 200, 700) * env_swell(0.6, 0.8), 0, -6), (thunder(1.6), 0.55, 0)),
    "kill_orbital_laser": lambda: mix((lowpass(zwoop(0.5, 200, 1800, "saw"), 3000), 0, -10), (K("scifi/laserLarge_002"), 0.5, 0), (J("sfx_exp_short_hard3"), 0.55, -3)),
    "kill_anvil_drop": lambda: mix((whistle_fall(0.45, 2200, 800), 0, -6), (K("impact/impactMetal_heavy_003"), 0.45, 0), (K("impact/impactBell_heavy_001"), 0.45, -6), (boing(120, 0.4), 0.5, -12)),
    "kill_pocket_wormhole": lambda: mix((K("digital/phaseJump2"), 0, -4), (swirl(0.9, 1600, 200), 0.2, -6), (tone((600, 60), 0.4) * env_exp(0.4, 0.15), 0.4, -2)),
    "kill_freeze_ray": lambda: mix((K("scifi/laserSmall_003"), 0, -4), (zwoop(0.5, 800, 2400) * 0.5, 0, -12), (K("impact/impactGlass_heavy_000"), 0.5, 0), (bell(2637, 0.5), 0.52, -10)),
    "kill_catapult": lambda: mix((K("rpg/creak2"), 0, -4), (whoosh(0.5, 250, 900), 0.08, -6), (K("impact/impactWood_heavy_002"), 0.6, 0), (K("impact/impactMining_001"), 0.62, -4)),
    "kill_pirate_cannon": lambda: mix((hiss(0.35, 2500), 0, -16), (J("sfx_wpn_cannon2"), 0.4, 0), (whoosh(0.3, 400, 1200), 0.45, -10)),
    "kill_tornado": lambda: mix(swirl(1.4, 250, 1200, 6), (zwoop(0.8, 300, 1200), 0.4, -10)),
    "kill_ufo_abduction": lambda: mix((beam_hum(1.3, 90), 0, -4), (zwoop(0.9, 300, 1800), 0.45, -4), (K("scifi/forceField_001"), 0.4, -8)),
    "kill_kraken": lambda: mix((lowpass(noise(0.6, "pink"), 900) * env_swell(0.6, 0.9), 0, -6), (bubbles(0.5, 10, 250, 700), 0, -8), (splash(0.9, 1.3), 0.47, 0), (bubbles(1.0, 14, 200, 600), 0.55, -4)),
    "kill_boxing_glove": lambda: mix((boing(220, 0.35), 0, -6), (K("impact/impactPunch_heavy_003"), 0.3, 0), (whoosh(0.3, 600, 2500), 0.32, -10)),
    "kill_dragon_breath": lambda: mix((lowpass(vibrato_tone((150, 110), 0.45, 9, 0.08, "saw"), 700) * env_swell(0.45, 0.4), 0, -8), (fire_whoosh(1.0), 0.4, 0), (crackle(0.8), 0.5, -6)),
    "kill_bubble_trap": lambda: mix((bubbles(0.35, 6), 0, -6), (boing(400, 0.4) * 0.5, 0.35, -8), (zwoop(0.6, 500, 1400), 0.4, -10), (pop(900, 0.08), 1.0, 0)),
    "kill_meteor_call": lambda: mix((whoosh(0.6, 2400, 300), 0, -2), (J("sfx_exp_medium2"), 0.6, 0)),
    "kill_ghost_pop": lambda: mix((ghost_boo(0.5, 260), 0, -2), (pop(500, 0.1), 0.45, 0), (squeak(2400, 0.08), 0.5, -8)),
    "kill_gift_box": lambda: mix((thud(110, 0.25), 0, -6), (pop(450, 0.12), 0.4, 0), (twinkle(0.8, 8), 0.42, -6), (crunch(0.4, 10), 0.45, -14)),
    "kill_firecracker": lambda: mix(*[(pop(float(f), 0.06), t, -4) for f, t in zip([420, 610, 380, 700, 520, 450, 650, 400], np.arange(0, 0.5, 0.065))], (J("sfx_exp_short_hard2"), 0.55, 0)),
    "kill_cupid_arrow": lambda: mix((whoosh(0.3, 1800, 5000), 0, -8), (K("impact/impactWood_light_001"), 0.35, -2), (arpeggio([1046.5, 1318.5, 1568, 2093, 2637], 0.05), 0.38, -6)),
    "kill_lion_dance": lambda: mix((drum(120, 0.3), 0, -2), (cymbal(0.4), 0.12, -12), (drum(140, 0.3), 0.25, -2), (drum(100, 0.4), 0.5, 0), (cymbal(0.8), 0.5, -6)),
    "kill_wave_crash": lambda: mix((lowpass(noise(0.6, "pink"), 1200) * env_swell(0.6, 0.95), 0, -4), (splash(1.0, 1.6), 0.55, 0)),
    "kill_katana_draw": lambda: mix((K("rpg/drawKnife2"), 0, -4), (whoosh(0.2, 2000, 7000), 0.22, -8), (K("rpg/knifeSlice2"), 0.32, 0), (metal_ring(3000, 0.5), 0.32, -12)),
    "kill_shuriken": lambda: mix(*[(tone((3200, 2600), 0.18) * env_swell(0.18, 0.5), i * 0.1, -10) for i in range(3)], (K("impact/impactWood_light_004"), 0.45, 0), (K("impact/impactWood_light_002"), 0.5, -4)),
    "kill_glitch_out": lambda: mix((K("interface/glitch_002"), 0, -2), (K("interface/glitch_004"), 0.3, 0), (chip8([880, 440, 220], 0.05), 0.32, -8)),
    "kill_rocket_punch": lambda: mix((K("scifi/thrusterFire_002", length=0.45), 0, -4), (K("impact/impactPunch_heavy_004"), 0.45, 0), (J("sfx_exp_short_soft2"), 0.47, -8)),
    "kill_giant_stomp": lambda: mix((thud(50, 0.3), 0, -10), (thud(40, 0.6), 0.5, 0), (rumble(0.8, 90), 0.5, -4), (K("impact/impactMining_003"), 0.52, -8)),
    "kill_plasma_blade": lambda: mix((K("scifi/laserLarge_000"), 0, -8), (whoosh(0.3, 800, 3500), 0.02, -6), (K("scifi/laserLarge_003"), 0.32, 0)),
    "kill_laser_disc": lambda: mix((lowpass(tone(220, 0.45, "saw") * (0.6 + 0.4 * np.sin(2 * np.pi * 30 * seconds(0.45))), 2500) * env_swell(0.45, 0.8), 0, -10), (K("digital/laser4"), 0.45, 0)),
    "kill_game_over": lambda: mix(chip8([784, 659.26, 523.25, 392, 329.6, 261.6], 0.09), (J("sfx_exp_short_hard9"), 0.22, -6)),
    "kill_quick_draw": lambda: mix((K("rpg/beltHandle1"), 0, -6), (J("sfx_weapon_singleshot5"), 0.4, 0), (ricochet(0.35), 0.45, -10)),
    "kill_steam_cannon": lambda: mix((hiss(0.5, 2000), 0, -6), (J("sfx_wpn_cannon4"), 0.5, 0), (hiss(0.6, 1500), 0.55, -10)),
    "kill_thunder_hammer": lambda: mix((whoosh(0.5, 300, 1000), 0, -6), (K("impact/impactMetal_heavy_001"), 0.55, 0), (thunder(1.4), 0.55, -2)),
    "kill_mummy_wrap": lambda: mix((K("rpg/cloth1"), 0, -4), (K("rpg/cloth3"), 0.2, -4), (swirl(0.6, 500, 2000), 0, -8), (hiss(0.6, 3000), 0.6, -6), (poof(0.4), 0.6, -4)),
    "kill_balete_roots": lambda: mix(rumble(1.0), (K("rpg/creak1"), 0.2, -4), (K("impact/impactWood_heavy_001"), 0.55, 0), (K("rpg/creak3"), 0.6, -6)),
    "kill_ka_boom": lambda: mix((whoosh(0.25, 500, 2000), 0, -6), (J("sfx_exp_double2"), 0.25, 0)),
    "kill_grave_grab": lambda: mix((rumble(0.6, 140), 0, -4), (K("impact/impactMining_000"), 0.3, -6), (ghost_boo(0.6, 180), 0.4, -8), (K("impact/impactSoft_heavy_002"), 0.5, 0)),
    "kill_wand_twinkle": lambda: mix((twinkle(0.45, 5), 0, -6), (K("digital/powerUp7"), 0.2, -4), (pop(800, 0.08), 0.45, 0), (twinkle(0.6, 6, 6), 0.47, -6)),
    "kill_mic_drop": lambda: mix((whistle_fall(0.5, 1500, 600) * 0.4, 0, -14), (thud(90, 0.3), 0.5, 0), (K("impact/impactMetal_light_002"), 0.5, -4), (tone(2400, 0.4) * env_swell(0.4, 0.3), 0.52, -18), (applause(1.2), 0.6, -8)),
    "kill_skate_ollie": lambda: mix((lowpass(noise(0.4, "brown"), 600) * env_swell(0.4, 0.5), 0, -6), (K("impact/impactWood_medium_002"), 0.3, -4), (K("impact/impactPlank_medium_001"), 0.4, 0), (hiss(0.4, 3000), 0.45, -8)),
    # Fallbacks for kill effects added later: a wind-up, then the hit at the effect's impact time.
    "kill_generic": lambda: mix(K("impact/impactPunch_heavy_000"), (J("sfx_exp_short_soft7"), 0.01, -6)),
    "kill_generic_windup": lambda: whoosh(0.4, 400, 2200),
    # Taunts: thrown, then the payload lands after the 1 s flight.
    "taunt_banana_peel": lambda: throw(mix((splat(0.2, 0.3), 0, -6), (slide_whistle(1600, 500, 0.45), 0.1, 0))),
    "taunt_beach_ball": lambda: throw(mix(boing(160, 0.5), (boing(200, 0.4), 0.35, -4))),
    "taunt_candy_corn": lambda: throw(crunch(0.6, 18)),
    "taunt_confetti_cannon": lambda: throw(mix(pop(350, 0.14), (crunch(0.5, 14), 0, -10), (party_horn(0.5), 0.05, -8))),
    "taunt_cream_pie": lambda: throw(splat(0.35, 1.0)),
    "taunt_egg": lambda: throw(mix(highpass(noise(0.03), 1500) * env_exp(0.03, 0.006), (splat(0.25, 0.6, 400), 0.02, -4))),
    "taunt_fruitcake": lambda: throw(thud(70, 0.4)),
    "taunt_glitter_bomb": lambda: throw(mix(pop(500, 0.12), (twinkle(1.0, 14, 5), 0, -2), (hiss(0.6, 6000), 0, -14))),
    "taunt_honk": lambda: throw(mix(honk(), (honk(), 0.32, 0))),
    "taunt_kiss": lambda: throw(mix(mwah(), (twinkle(0.6, 5, 6), 0.3, -8))),
    "taunt_love_letter": lambda: throw(mix((K("rpg/bookFlip1"), 0, -4), (mwah(), 0.15, -4), (bell(1568, 0.6), 0.3, -10))),
    "taunt_mud_ball": lambda: throw(lowpass(splat(0.4, 0.7, 150), 900)),
    "taunt_paint_bomb": lambda: throw(mix(splash(0.6, 0.9), (splat(0.3), 0.02, -4))),
    "taunt_palayok": lambda: throw(mix(K("impact/impactPlate_heavy_002"), (crunch(0.6, 16), 0.05, -6), (twinkle(0.5, 4), 0.1, -12))),
    "taunt_poop": lambda: throw(mix(plop(200), (buzz(1.0, 180), 0.15, -10))),
    "taunt_pumpkin_pie": lambda: throw(splat(0.38, 1.1, 180)),
    "taunt_red_envelope": lambda: throw(mix((K("rpg/bookFlip2"), 0, -6), (J("sfx_coin_cluster4"), 0.08, 0))),
    "taunt_rotten_tomato": lambda: throw(mix(splat(0.3, 1.2, 260), (pop(300), 0.05, -10))),
    "taunt_rubber_chicken": lambda: throw(squawk(0.55)),
    "taunt_slime": lambda: throw(mix(fade(K("scifi/slime_001", length=0.9), 0, 0.2), (boing(140, 0.5) * 0.4, 0, -10))),
    "taunt_snowball": lambda: throw(mix(poof(0.45), (crunch(0.15, 4), 0, -10))),
    "taunt_stink_cloud": lambda: throw(mix((slide_whistle(900, 300, 0.6), 0, -6), (buzz(0.8, 150), 0.1, -12), (hiss(0.6, 2500), 0, -16))),
    "taunt_torotot": lambda: throw(mix(party_horn(0.7), (party_horn(0.5, 600), 0.75, 0))),
    "taunt_water_balloon": lambda: throw(mix(splash(0.7, 1.0), (pop(900, 0.06), 0, -6))),
    "taunt_cannonball": lambda: throw(mix(J("sfx_exp_short_hard6"), (poof(0.5), 0.02, -6))),
    "taunt_smoke_bomb": lambda: throw(mix(poof(0.6), (tone((3200, 2600), 0.18) * env_swell(0.18, 0.5), 0.15, -10), (tone((3000, 2500), 0.18) * env_swell(0.18, 0.5), 0.27, -12))),
    "taunt_wave_splash": lambda: throw(splash(0.9, 1.4)),
    # The big batch (floods, missiles, drones...): all synthesized, cartoon-sized.
    "taunt_flash_flood": lambda: throw(mix((thunder(1.4), 0, -12), (splash(1.0, 1.6), 0.05, 0), (bubbles(0.9, 10), 0.4, -6))),
    "taunt_mega_missile": lambda: mix((whistle_fall(0.9, 2400, 700), 0.1, -8),
                                      (mix(J("sfx_exp_short_hard6"), (rumble(1.6, 55), 0, 0), (poof(0.8), 0.05, -4), (crackle(1.2, 40), 0.1, -10)), 1.0, 0)),
    "taunt_drone_drop": lambda: throw(mix((buzz(0.8, 230), 0, -12), (whistle_fall(0.3, 1800, 900), 0.4, -10), (splat(0.3, 1.0), 0.72, 0), (pop(600, 0.1), 0.72, -6))),
    "taunt_bird_drop": lambda: throw(mix((bird_chirp(), 0, -6), (plop(320), 0.15, 0))),
    "taunt_tomato_volley": lambda: throw(mix(splat(0.3, 1.2, 260), (splat(0.25, 1.0, 300), 0.12, -2), (splat(0.25, 1.0, 240), 0.24, -3))),
    "taunt_egg_dozen": lambda: throw(mix(crunch(0.5, 12), *[(splat(0.18, 0.6, 400), i * 0.07, -4) for i in range(5)])),
    "taunt_paper_airplane": lambda: mix((whoosh(1.0, 500, 1400), 0, -6), (pop(1400, 0.04), 1.0, -8)),
    "taunt_spitball": lambda: throw(mix(plop(520), (splat(0.15, 0.8, 600), 0, -6))),
    "taunt_foghorn": lambda: throw(mix(honk(110, 0.9), (honk(112, 0.6), 0.35, -3), (honk(108, 0.6), 0.7, -6))),
    "taunt_whoopee_cushion": lambda: throw(mix(buzz(0.75, 95), (slide_whistle(320, 140, 0.7), 0, -10))),
    "taunt_duck_shower": lambda: throw(mix(*[(honk(560 + 40 * (i % 3), 0.12), 0.12 * i, -4) for i in range(7)])),
    "taunt_fish_slap": lambda: throw(mix(highpass(noise(0.05), 1800) * env_exp(0.05, 0.01), (splat(0.2, 1.3, 500), 0, -2),
                                         *[(plop(300 + 40 * i), 0.3 + 0.24 * i, -10) for i in range(4)])),
    "taunt_ink_pot": lambda: throw(mix((crunch(0.12, 4), 0, -6), (lowpass(splat(0.45, 1.2, 160), 1200), 0.02, 0))),
    "taunt_lightning_zap": lambda: throw(mix((K("digital/zap1"), 0.25, 0), (crackle(0.4, 120), 0.25, -6), (K("digital/zap1"), 0.7, -2), (thunder(1.0), 0.3, -14))),
    "taunt_anvil_drop": lambda: mix((whistle_fall(0.9, 2200, 600), 0.1, -8), (mix(thud(60, 0.4), (metal_ring(900, 0.8), 0, -6)), 1.0, 0)),
    "taunt_piano_drop": lambda: throw(mix(thud(55, 0.5), *[(bell(f, 1.2, 0.2), 0.0, -8) for f in (196.0, 233.1, 277.2, 311.1, 370.0)])),
    "taunt_ufo_beam": lambda: throw(mix((zwoop(0.6, 1600, 500), 0, -6), (beam_hum(1.2, 120), 0.25, -8), (chip8([880.0, 660.0], 0.14), 0.4, -6))),
    "taunt_tiny_tornado": lambda: throw(mix(swirl(1.4, 300, 1200, 6.0), (whoosh(0.6, 400, 1600), 0, -6))),
    "taunt_bee_swarm": lambda: throw(mix(buzz(1.4, 240), (buzz(1.4, 262), 0.05, -3))),
    "taunt_slime_bucket": lambda: throw(mix((thud(80, 0.3), 0, -4), (fade(K("scifi/slime_001", length=0.9), 0, 0.2), 0.05, 0), (splat(0.4, 1.4, 180), 0.02, -4))),
    "taunt_gum_splat": lambda: throw(mix((zwoop(0.6, 200, 500), 0, -12), (pop(1100, 0.08), 0.7, 0), (splat(0.2, 0.8, 500), 0.71, -6))),
    "taunt_jelly_wobble": lambda: throw(mix(boing(240, 0.7), (boing(200, 0.5), 0.3, -6), (plop(260), 0, -6))),
    "taunt_popcorn_pop": lambda: throw(mix(*[(pop(500 + 90 * (i % 5), 0.05), 0.1 + 0.12 * i, -2 - (i % 3)) for i in range(12)])),
    "taunt_generic": lambda: throw(splat(0.3, 0.8)),
    # Deploy entrances (about 1.4 s: a whole army arriving, a little sound per piece).
    "entrance_drop": lambda: mix(*[(pop(380 + 25 * (k % 4), 0.06), 0.1 + k * 0.11, -4 - (k % 3)) for k in range(12)]),
    "entrance_rise": lambda: mix(rumble(1.3, 70) * env_swell(1.3, 0.4), (crunch(1.0, 8), 0.2, -10)),
    "entrance_party": lambda: mix(*[(pop(600 + 60 * (k % 5), 0.06), 0.1 + k * 0.11, -3) for k in range(12)], (party_horn(0.5, 560), 0.1, -10)),
    "entrance_march": lambda: march_bed(1.5, 132, 0.1),
    "entrance_spin": lambda: mix(swirl(1.3, 500, 1800, 7.0), (twinkle(1.0, 8, 6), 0.3, -8)),
    "entrance_parachute": lambda: mix(fade(whoosh(1.3, 250, 800), 0.1, 0.3), (flaps(1.2, 10), 0.1, -6)),
    "entrance_dig": lambda: mix(crunch(1.3, 12), *[(thud(80, 0.12), 0.15 + k * 0.12, -10) for k in range(9)]),
    "entrance_stamp": lambda: mix(*[(drum(95, 0.14, 0.8), 0.12 + k * 0.11, -3) for k in range(12)]),
    "entrance_beam": lambda: mix(beam_hum(1.4, 130) * env_swell(1.4, 0.5), (zwoop(0.6, 1600, 500), 0.0, -10), (twinkle(1.0, 6, 6), 0.4, -10)),
    "entrance_warp": lambda: mix(chip8([523.25, 659.26, 783.99, 1046.5, 1318.5, 1567.98], 0.12), (K("digital/phaserUp2"), 0.0, -8)),
    "entrance_comet": lambda: mix(whoosh(0.9, 300, 2600), *[(thud(70, 0.15), 0.4 + k * 0.1, -8) for k in range(8)], (arpeggio([1568, 2093, 2637], 0.08, 0.5), 0.6, -8)),
    "entrance_snow": lambda: mix(sleigh_bells(1.5, rate=6.0), (bell(1568, 0.8, 0.4), 0.2, -10)),
    "entrance_bats": lambda: mix(flaps(1.3, 14), (ghost_boo(0.8, 260), 0.2, -8)),
    "entrance_hearts": lambda: mix(arpeggio([1046.5, 1318.5, 1568, 2093], 0.16, 1.2), *[(pop(900, 0.06), 0.2 + k * 0.15, -8) for k in range(7)]),
    "entrance_lanterns": lambda: mix(bell(1046.5, 1.0, 0.4), (bell(1318.5, 1.0, 0.4), 0.3, -4), (highpass(crackle(1.2, 80), 1800), 0.2, -14)),
    # Victory finales (about 2.6 s, under the victory fanfare; the loser hears them quieter).
    "finale_cheer": lambda: mix(crowd(1.8) * env_swell(1.8, 0.3), (applause(1.6, 120), 0.2, -6)),
    "finale_confetti": lambda: mix(*[(mix(thud(90, 0.2), (crackle(0.3, 160), 0.02, -6), (party_horn(0.4, 600), 0.04, -8)), 0.3 + k * 0.6, -2) for k in range(3)]),
    "finale_balloons": lambda: mix(*[(mix(squeak(2400 + 200 * k, 0.08), (zwoop(0.5, 400, 900), 0.02, -12)), 0.1 + k * 0.22, -4) for k in range(6)], (pop(800, 0.08), 2.0, -6)),
    "finale_fireworks": lambda: mix(*[(mix((whistle_fall(0.45, 900, 2200) * 0.4, 0, -12), (lowpass(J("sfx_exp_medium5"), 1800), 0.55, -6), (highpass(crackle(0.7, 140), 2000), 0.6, -14)), 0.1 + k * 0.33, 0) for k in range(6)]),
    "finale_conga": lambda: mix(beat_bed(2.4, 128, 0.2), (party_horn(0.5, 520), 0.0, -10)),
    "finale_wave": lambda: mix(crowd(2.4) * env_swell(2.4, 0.4), (applause(2.2, 180), 0.3, -4)),
    "finale_parade": lambda: mix(march_bed(2.4, 120, 0.2), (applause(1.8, 120), 0.5, -12)),
    "finale_fizz": lambda: mix(bubbles(2.0, 24, 600, 2400), (twinkle(2.0, 14, 5), 0.1, -6)),
    "finale_trophy": lambda: mix((rumble(0.6, 90), 0, -10), (arpeggio([523.25, 659.26, 783.99, 1046.5, 1318.5], 0.11, 1.4), 0.45, 0), (shimmer(1.6), 0.6, -8)),
    "finale_rainbow": lambda: mix(shimmer(2.2), (arpeggio([783.99, 987.77, 1174.66, 1567.98, 1975.53], 0.09, 1.0), 0.3, -4)),
    "finale_supernova": lambda: mix((beam_hum(0.5, 110) * env_swell(0.5, 0.8), 0, -8), (thud(50, 0.6), 0.25, 0), (shimmer(1.8), 0.3, -4), (twinkle(1.6, 10, 6), 0.4, -6)),
    "finale_dragon": lambda: mix(*[(drum(110 if k % 2 == 0 else 150, 0.22, 0.3), k * 0.2, -2) for k in range(12)], (metal_ring(520, 1.6), 0.0, -8), (highpass(crackle(1.6, 120), 1800), 0.4, -10)),
    "finale_gifts": lambda: mix(sleigh_bells(2.2, rate=7.0), *[(pop(700 + 120 * k, 0.07), 0.2 + k * 0.18, -4) for k in range(6)]),
    "finale_ghosts": lambda: mix(ghost_boo(1.1, 220), (ghost_boo(1.0, 280), 0.6, -4), (flaps(1.6, 12), 0.4, -8)),
    "finale_hearts": lambda: mix(arpeggio([1046.5, 1318.5, 1568, 2093], 0.14, 1.4), (mwah(0.38), 0.9, -4), (twinkle(1.6, 8, 5), 0.3, -10)),
    "finale_midnight": lambda: mix(*[(mix((whistle_fall(0.45, 900, 2400) * 0.4, 0, -12), (lowpass(J("sfx_exp_medium5"), 1800), 0.55, -6), (highpass(crackle(0.7, 160), 2000), 0.6, -12)), 0.1 + k * 0.33, 0) for k in range(6)], (crowd(2.2), 0.4, -14)),
    "finale_fiesta": lambda: mix(beat_bed(2.4, 136, 0.2, snare=False), (party_horn(0.6, 560), 0.1, -6), (applause(1.8, 160), 0.6, -10)),
    # Move styles (short and quiet like trails: they replace the plain move sound on every move).
    "move_slide": lambda: mix(whoosh(0.32, 260, 1100), (bandpass(noise(0.3, "pink"), 900, 2600) * env_exp(0.3, 0.12), 0.0, -10)),
    "move_bounce": lambda: mix(boing(260, 0.28), (boing(300, 0.22), 0.26, -3)),
    "move_tiptoe": lambda: repeat_at(pop(1500, 0.035), [0.0, 0.16, 0.32], [-2, -4, -3]),
    "move_march": lambda: mix(drum(140, 0.12, 0.4), (drum(120, 0.12, 0.4), 0.2, -1)),
    "move_stomp": lambda: mix((whoosh(0.25, 300, 900), 0, -8), (thud(55, 0.35), 0.22, 0), (crunch(0.2, 5), 0.23, -8)),
    "move_spin": lambda: mix(swirl(0.45, 500, 1800, 9.0), (twinkle(0.3, 3, 6), 0.32, -8)),
    "move_flip": lambda: mix(zwoop(0.32, 380, 1500), (pop(900, 0.06), 0.36, -4)),
    "move_glide": lambda: fade(whoosh(0.6, 250, 900), 0.08, 0.2),
    "move_skate": lambda: mix(hiss(0.45, 4000) * env_swell(0.45, 0.5), (bell(2637, 0.3, 0.6), 0.32, -10)),
    "move_jelly": lambda: mix(plop(300), (boing(330, 0.35), 0.04, -2)),
    "move_zigzag": lambda: chip8([784, 1046.5, 784, 1046.5], 0.06),
    "move_swirl": lambda: mix(swirl(0.55, 600, 2000, 6.0), (arpeggio([1568, 2093, 2637], 0.06, 0.35), 0.2, -8)),
    "move_teleport": lambda: mix(poof(0.25), (zwoop(0.25, 1800, 600), 0.05, -8), (twinkle(0.3, 3, 6), 0.26, -6), (poof(0.25), 0.3, -2)),
    "move_rocket": lambda: mix(fire_whoosh(0.55), (thud(70, 0.25), 0.48, -6)),
    "move_ninja": lambda: mix(poof(0.2), (whoosh(0.18, 1500, 6000), 0.05, -2), (poof(0.2), 0.22, -4)),
    "move_zip": lambda: mix(slide_whistle(500, 1600, 0.16), (whoosh(0.2, 1500, 5000), 0.16, -2), (squeak(2600, 0.08), 0.36, -6)),
    "move_hover": lambda: mix(beam_hum(0.55, 150) * env_swell(0.55, 0.5), (zwoop(0.35, 300, 900), 0, -10)),
    "move_comet": lambda: mix(whoosh(0.5, 400, 3000), (arpeggio([1568, 2093, 2637, 3136], 0.05, 0.45), 0.36, -6)),
    "move_sleigh": lambda: sleigh_bells(0.6, rate=9.0),
    "move_broom": lambda: mix(whoosh(0.55, 350, 1400), (twinkle(0.4, 4, 5), 0.25, -6)),
    "move_heart": lambda: mix(arpeggio([1046.5, 1318.5, 1568], 0.08, 0.4), (pop(900, 0.07), 0.45, -4)),
    "move_firecracker": lambda: mix((whoosh(0.25, 600, 2400), 0, -8), (crackle(0.4, 160), 0.36, -2), (pop(700, 0.06), 0.36, 0)),
    "move_lantern": lambda: mix(fade(whoosh(0.5, 300, 900), 0.06, 0.2), (bell(1318.5, 0.5, 0.4), 0.42, -6)),
    # Move trails (short and quiet: they play on every move).
    "trail_whoosh": lambda: whoosh(0.35, 500, 2500),
    "trail_speed": lambda: whoosh(0.25, 1200, 5000),
    "trail_sparkle": lambda: twinkle(0.5, 5, 6),
    "trail_stars": lambda: arpeggio([1568, 2093, 2637], 0.05, 0.35),
    "trail_fire": lambda: fire_whoosh(0.45),
    "trail_electric": lambda: mix(K("digital/zap1"), (crackle(0.3, 120), 0, -8)),
    "trail_leaves": lambda: bandpass(noise(0.5, "pink"), 1500, 5000) * env_swell(0.5, 0.4),
    "trail_bubbles": lambda: bubbles(0.5, 6),
    "trail_coins": lambda: J("sfx_coin_single2"),
    "trail_smoke": lambda: poof(0.35),
    "trail_cogs": lambda: mix(K("impact/impactMetal_light_001"), (K("impact/impactMetal_light_003"), 0.08, -4)),
    "trail_pixels": lambda: chip8([1046.5, 1568], 0.05),
    "trail_thruster": lambda: K("scifi/thrusterFire_000", length=0.5),
    "trail_warp": lambda: K("digital/phaserUp2"),
    "trail_dust": lambda: mix(lowpass(noise(0.4, "pink"), 2500) * env_exp(0.4, 0.12), (crackle(0.3, 60), 0, -10)),
    "trail_ooze": lambda: fade(pitch(K("scifi/slime_000", length=0.6), 1.3), 0, 0.1),
    "trail_water": lambda: mix(plop(400), (bubbles(0.3, 3), 0.05, -6)),
    "trail_hearts": lambda: mix(pop(900, 0.08), (pop(1100, 0.08), 0.1, -2)),
    "trail_chime": lambda: mix(bell(1318.5, 0.5), (bell(1760, 0.5), 0.06, -3)),
    "trail_spray": lambda: hiss(0.4, 2500),
    "trail_crackle": lambda: highpass(crackle(0.5, 160), 1500),
    "trail_flutter": lambda: mix(flaps(0.5, 5), (squeak(4200, 0.06), 0.2, -8)),
    "trail_firefly": lambda: twinkle(0.5, 3, 4),
    # Auras and board glows: a soft shimmer, only when shown in the shop or on My Board.
    "aura_shimmer": lambda: shimmer(1.0),
    "aura_fire": lambda: mix(fire_whoosh(0.8), (crackle(0.8, 40), 0, -6)),
    "aura_electric": lambda: mix(K("digital/zap2"), (beam_hum(0.8, 120), 0, -10)),
    "aura_ice": lambda: mix(bell(2093, 0.8), (bell(2637, 0.8), 0.1, -4), (bell(3136, 0.8), 0.2, -8)),
    "aura_dark": lambda: mix(lowpass(vibrato_tone((110, 90), 1.0, 4, 0.05, "saw"), 600) * env_swell(1.0, 0.4), (whoosh(0.8, 200, 600), 0, -8)),
    "aura_holy": lambda: mix(pad(1.2, (523.25, 659.26, 783.99, 1046.5)) * env_swell(1.2, 0.3), (twinkle(1.0, 6, 6), 0, -10)),
    "aura_toxic": lambda: mix(bubbles(0.9, 10, 250, 800), (fade(K("scifi/slime_001", length=0.9), 0, 0.2), 0, -10)),
    "aura_love": lambda: mix(arpeggio([783.99, 987.77, 1174.66, 1567.98], 0.07, 0.5), (twinkle(0.6, 4), 0.2, -10)),
    "aura_nature": lambda: mix(bird_chirp(), (bandpass(noise(0.8, "pink"), 1500, 5000) * env_swell(0.8, 0.4), 0, -12)),
    "aura_water": lambda: mix(bubbles(0.6, 6), (plop(500), 0.1, -6)),
    # Toppers: a little sound when one is put on the table.
    "topper_pop": lambda: mix(pop(520, 0.12), (K("impact/impactWood_light_000"), 0, -8)),
    "topper_flag": lambda: mix(K("rpg/cloth2"), (K("rpg/cloth4"), 0.12, -4)),
    "topper_squeak": lambda: mix(squeak(2600, 0.12), (squeak(3000, 0.1), 0.14, -2)),
    "topper_rustle": lambda: bandpass(noise(0.45, "pink"), 1200, 5000) * env_swell(0.45, 0.3),
    "topper_clink": lambda: mix(K("impact/impactMetal_light_004"), (metal_ring(2200, 0.4), 0, -10)),
    "topper_chime": lambda: mix(bell(1318.5, 0.8), (bell(1975.5, 0.8), 0.08, -5)),
    "topper_spooky": lambda: ghost_boo(0.6, 240),
    "topper_animal": lambda: lowpass(mix(squawk(0.3), (squeak(1800, 0.08), 0.32, -6)), 3000),
    # Equipping the rest of a look.
    "equip_arena": lambda: mix((whoosh(0.6, 300, 1500), 0, -6), (bell(783.99, 0.8), 0.2, -10)),
    "equip_board": lambda: mix(K("impact/impactWood_medium_000"), (K("casino/chips-stack-2"), 0.05, -8)),
    "equip_territory": lambda: mix((whoosh(0.4, 600, 2000), 0, -8), (bell(1046.5, 0.5), 0.12, -12)),
    "equip_chip": lambda: K("casino/chips-stack-1"),
    "equip_shape": lambda: mix(pop(600), (pop(820), 0.06, -2)),
    "equip_icons": lambda: mix(K("impact/impactSoft_medium_000"), (K("rpg/bookPlace1"), 0.02, -6)),
    "equip_fire": lambda: mix(fire_whoosh(0.5), (crackle(0.4), 0.1, -8)),
    "equip_ice": lambda: mix(bell(2093, 0.6), (bell(2637, 0.6), 0.08, -5)),
    "equip_digital": lambda: mix(K("digital/zapTwoTone"), (chip8([880, 1318.5], 0.05), 0.05, -10)),
    "equip_water": lambda: mix(plop(380), (bubbles(0.4, 4), 0.05, -6)),
    "equip_space": lambda: K("digital/phaserUp5"),
    "equip_spooky": lambda: mix(ghost_boo(0.5, 230), (bell(311.13, 0.6), 0.1, -12)),
    "equip_sweet": lambda: twinkle(0.5, 5, 5),
    "equip_nature": lambda: mix(bird_chirp(), (bandpass(noise(0.4, "pink"), 1500, 5000) * env_swell(0.4, 0.4), 0, -14)),
    "equip_royal": lambda: arpeggio([523.25, 659.26, 783.99, 1046.5], 0.06, 0.6),
    "equip_military": lambda: mix(drum(140, 0.3, 0.4), (drum(140, 0.3, 0.4), 0.14, -4)),
}


# --- Sound packs and voice packs -------------------------------------------------------------------
# Free, picked in Settings > Sound (core/audio/SoundPacks.gd; never sold). A sound pack swaps the
# sounds of a match's core moments: SOUND_EVENTS below, played by Audio where the free default would
# play (shop items keep their own: move styles, kill effects, Battle Clips, trails...). A voice pack
# swaps your general's reactions. Every event or reaction may list several sounds: one is picked at
# random each time. Classic and The General are the game's own sounds; the rest register their
# builders in SFX as pack_<pack>_<event>[_n] and voice_<pack>_<reaction>_<n>.

SOUND_EVENTS = {
    "select": "you pick up a piece",
    "move": "a piece moves (without a move style)",
    "place": "a piece is placed or swapped in setup",
    "start": "the match starts",
    "turn": "your turn",
    "hit": "the Classic Clash battle clip lands",
    "clash_win": "your piece wins a clash (Comic Burst kill effect)",
    "clash_lose": "your piece loses one (the opponent's Comic Burst)",
    "clash_tie": "both pieces fall",
    "card": "you play a powerup card",
    "card_foe": "your opponent plays one",
    "power_good": "your powerup's result",
    "power_bad": "your opponent's powerup lands",
    "tick": "the clock's last ten seconds",
    "urgent": "its last three",
    "timeout": "time is up",
    "victory": "you win",
    "defeat": "you lose",
}
VOICE_KINDS = {"good": "your piece won a clash", "bad": "it lost one", "wow": "both fell",
               "win": "you won the match", "lose": "you lost it"}


def _pack(pack, **events):
    """Registers a sound pack's builders (event -> builder or [builders]) in SFX; returns its events
    as event -> [sound names]."""
    out = {}
    for event, builders in events.items():
        assert event in SOUND_EVENTS, event
        builders = builders if isinstance(builders, list) else [builders]
        out[event] = []
        for i, builder in enumerate(builders):
            name = f"pack_{pack}_{event}" + (f"_{i + 1}" if len(builders) > 1 else "")
            SFX[name] = builder
            out[event].append(name)
    return out


def _voices(pack, **kinds):
    """Registers a voice pack's lines (reaction -> [builders]) in SFX; returns reaction -> [names]."""
    out = {}
    for kind, builders in kinds.items():
        assert kind in VOICE_KINDS, kind
        out[kind] = []
        for i, builder in enumerate(builders):
            name = f"voice_{pack}_{kind}_{i + 1}"
            SFX[name] = builder
            out[kind].append(name)
    return out


def calls(x, steps, gap=0.06, gains=None):
    """A call said again at each pitch in `steps`, one after another: rising for a win, falling (and
    slowing) for a loss."""
    layers, t = [], 0.0
    for i, f in enumerate(steps):
        y = pitch(x, f)
        layers.append((y, t, gains[i] if gains else 0.0))
        t += len(y) / S.SR + gap
    return mix(*layers)


def chipmunk(x):
    return pitch(x, 1.5)


def giant(x):
    return lowpass(pitch(x, 0.7), 5000)


def robot(x):
    """Ring-modulated at 55 Hz with a short metallic comb and a little grit."""
    tt = np.arange(len(x)) / S.SR
    y = x * (0.25 + 0.75 * np.sin(2 * np.pi * 55 * tt))
    d = int(0.004 * S.SR)
    y = y + 0.55 * np.concatenate([np.zeros(d), y[:-d]])
    y = np.tanh(2.5 * y) / np.tanh(2.5)
    return bandpass(np.round(y * 40) / 40, 180, 6000).astype(np.float32)


def marimba(f, d=0.45):
    e = env_exp(d, d / 4, 0.002)
    return ((tone(f, d) + tone(f * 3.93, d) * 0.25 * env_exp(d, d / 12, 0.001) + tone(f * 2, d) * 0.1) * e).astype(np.float32)


def woodblock(f=1200, d=0.09):
    return mix(tone((f * 1.1, f), d) * env_exp(d, d / 6, 0.001), (bandpass(noise(0.02), f, f * 4) * env_exp(0.02, 0.004), 0, -10))


def notes(fs, step=0.11, d=0.5, voice=None, gains=None):
    voice = voice or marimba
    return mix(*[(voice(f, d), i * step, gains[i] if gains else 0.0) for i, f in enumerate(fs)])


def bongos(pattern, step=0.14):
    """A bongo phrase: 'h' high, 'l' low, '.' a rest."""
    hits = [(drum(330 if c == "h" else 220, 0.18, 0.15), i * step, 0 if c == "h" else -1) for i, c in enumerate(pattern) if c != "."]
    return mix(*hits)


def beep(f, d=0.06):
    return lowpass(tone(f, d, "square") * env_exp(d, d / 2, 0.001), 5000)


SEMI = 2 ** (1 / 12)
C4, D4, E4, F4, G4, A4 = 261.63, 293.66, 329.63, 349.23, 392.0, 440.0
C5, D5, E5, F5, G5, A5, C6 = 523.25, 587.33, 659.26, 698.46, 783.99, 880.0, 1046.5

_CLASSIC_EVENTS = {
    "select": [], "move": ["piece_move"], "place": ["piece_place"], "start": ["match_start"], "turn": ["your_turn"],
    "hit": ["clash_hit"], "clash_win": ["kill_classic"], "clash_lose": ["kill_classic"], "clash_tie": ["clash_tie"],
    "card": ["card_slam"], "card_foe": ["card_reveal"], "power_good": ["powerup_good"], "power_bad": ["powerup_bad"],
    "tick": ["timer_tick"], "urgent": ["timer_urgent"], "timeout": ["timeout"], "victory": ["victory"], "defeat": ["defeat"],
}

# id -> name, TileIcon glyph, blurb, credit (its sources, for Credits), events.
SOUND_PACKS = {
    "classic": {"name": "Classic", "icon": "star", "blurb": "The game's own clicks, pops and fanfares.",
                "credit": "Kenney and Juhani Junkala (CC0), and sounds made for the game.", "events": _CLASSIC_EVENTS},
    "farm": {"name": "Farmyard", "icon": "egg", "blurb": "Quacks, moos and oinks, and a rooster to start each match.",
             "credit": "Animal recordings from Freesound (CC0).", "events": _pack(
        "farm",
        select=lambda: FS("chicken", 1),
        move=[lambda: FS("pig_grunt"), lambda: FS("quack_short"), lambda: FS("chicken", 3)],
        place=lambda: mix(FS("chicken", 1), (K("impact/impactWood_light_002"), 0, -10)),
        start=lambda: FS("rooster_crow"),
        turn=lambda: mix(FS("cowbell"), (pitch(FS("cowbell"), 0.84), 0.16, -2)),
        hit=lambda: FS("goat"),
        clash_win=[lambda: FS("quack_single"), lambda: pitch(FS("pig_oink"), 1.1)],
        clash_lose=[lambda: FS("moo"), lambda: pitch(FS("baa"), 0.92)],
        clash_tie=lambda: fade(FS("donkey", start=0.25, length=1.35), 0, 0.15),
        card=lambda: FS("horse_neigh"),
        card_foe=lambda: FS("pig_squeak"),
        power_good=lambda: pitch(FS("ewe_baa"), 1.15),
        power_bad=lambda: pitch(FS("pig_grunt"), 0.8),
        tick=lambda: pitch(FS("cowbell"), 1.6),
        urgent=lambda: pitch(FS("cowbell"), 2.1),
        timeout=lambda: FS("chicken_alarm", 1),
        victory=lambda: mix(FS("rooster_crow"), (FS("cowbell"), 1.55, -4), (pitch(FS("cowbell"), 1.26), 1.75, -4), (FS("quack_single"), 2.0, -2)),
        defeat=lambda: mix(pitch(FS("moo"), 0.85), (pitch(FS("ewe_baa"), 0.85), 1.1, -4)),
    )},
    "cartoon": {"name": "Cartoon", "icon": "taunt", "blurb": "Boings, honks, bonks and slide whistles.",
                "credit": "Cartoon sounds from Freesound (CC0) and sounds made for the game.", "events": _pack(
        "cartoon",
        select=lambda: FS("pop_drip"),
        move=[lambda: FS("boink"), lambda: slide_whistle(600, 1300, 0.28)],
        place=lambda: FS("pop"),
        start=lambda: mix(FS("swanee_up"), (FS("clown_horn"), 1.05)),
        turn=lambda: FS("bike_horn"),
        hit=lambda: FS("bonk"),
        clash_win=[lambda: FS("boing_2"), lambda: FS("cork_pop")],
        clash_lose=[lambda: FS("cartoon_fall"), lambda: FS("swanee_down")],
        clash_tie=lambda: mix(FS("bonk_2"), (pitch(FS("bonk_2"), 0.8), 0.18, -2)),
        card=lambda: mix((whoosh(0.25, 800, 3000), 0, -6), (FS("pop"), 0.2)),
        card_foe=lambda: FS("clown_horn"),
        power_good=lambda: pitch(FS("boing_2"), 1.25),
        power_bad=lambda: slide_whistle(900, 380, 0.55),
        tick=lambda: woodblock(1400),
        urgent=lambda: mix(woodblock(1900), (woodblock(1900), 0.09, -3)),
        timeout=lambda: FS("vintage_horn"),
        victory=lambda: mix(FS("tada"), (FS("cork_pop"), 1.1, -4), (applause(1.2), 0.5, -12)),
        defeat=lambda: FS("failfare"),
    )},
    "arcade": {"name": "Retro Arcade", "icon": "bolt", "blurb": "Bleeps and bloops from an 8-bit console.",
               "credit": "The Essential Retro Video Game Sound Effects Collection by Juhani Junkala (CC0).", "events": _pack(
        "arcade",
        select=lambda: J("sfx_menu_move1"),
        move=[lambda: J("sfx_movement_jump1"), lambda: J("sfx_movement_jump8")],
        place=lambda: J("sfx_menu_select2"),
        start=lambda: J("sfx_sound_poweron"),
        turn=lambda: J("sfx_sounds_Blip7"),
        hit=lambda: J("sfx_damage_hit3"),
        clash_win=[lambda: J("sfx_exp_shortest_soft2"), lambda: J("sfx_sounds_impact4")],
        clash_lose=[lambda: J("sfx_sounds_falling3"), lambda: J("sfx_sounds_damage2")],
        clash_tie=lambda: J("sfx_exp_double1"),
        card=lambda: J("sfx_sounds_interaction10"),
        card_foe=lambda: J("sfx_sounds_interaction20"),
        power_good=lambda: J("sfx_sounds_powerup10"),
        power_bad=lambda: J("sfx_sounds_negative2"),
        tick=lambda: J("sfx_sounds_Blip1"),
        urgent=lambda: pitch(J("sfx_sounds_Blip3"), 1.3),
        timeout=lambda: J("sfx_sounds_error10"),
        victory=lambda: mix(J("sfx_sounds_fanfare1"), (chip8([C6, C6 * SEMI ** 4, C6 * SEMI ** 7, C6 * 2], 0.08), 0.9, -6)),
        defeat=lambda: chip8([G5, G5 / SEMI, F5 / SEMI, E5, E5 / SEMI, D5, C5], 0.16),
    )},
    "scifi": {"name": "Sci-fi", "icon": "rocket", "blurb": "Lasers, warp jumps and spaceship beeps.",
              "credit": "Kenney's Sci-fi Sounds and Digital Audio (CC0).", "events": _pack(
        "scifi",
        select=lambda: K("digital/pepSound1"),
        move=[lambda: K("digital/phaseJump1"), lambda: K("digital/phaseJump3")],
        place=lambda: K("digital/tone1"),
        start=lambda: mix(K("digital/phaserUp6"), (K("scifi/forceField_002"), 0.25, -6)),
        turn=lambda: K("digital/twoTone1"),
        hit=lambda: K("scifi/laserLarge_001"),
        clash_win=[lambda: K("scifi/laserSmall_001"), lambda: K("digital/laser6")],
        clash_lose=[lambda: K("scifi/explosionCrunch_000"), lambda: K("digital/phaserDown1")],
        clash_tie=lambda: K("scifi/lowFrequency_explosion_001"),
        card=lambda: K("digital/powerUp1"),
        card_foe=lambda: K("digital/spaceTrash1"),
        power_good=lambda: K("digital/powerUp9"),
        power_bad=lambda: K("digital/phaserDown3"),
        tick=lambda: beep(1760),
        urgent=lambda: mix(beep(2349), (beep(2349), 0.08, -2)),
        timeout=lambda: K("digital/lowDown"),
        victory=lambda: mix(K("digital/threeTone1"), (K("digital/powerUp12"), 0.45), (shimmer(1.2), 0.5, -10)),
        defeat=lambda: mix(K("digital/zapThreeToneDown"), (K("digital/lowDown"), 0.5)),
    )},
    "toys": {"name": "Toy Box", "icon": "gift", "blurb": "Squeaky toys, rattles, bike bells and a kazoo.",
             "credit": "Toy recordings from Freesound (CC0).", "events": _pack(
        "toys",
        select=lambda: FS("squeaky_toy_5"),
        move=[lambda: FS("squeaky_toy_4", 0), lambda: FS("squeaky_toy_4", 1), lambda: FS("squeeze_toy", 0)],
        place=lambda: fade(FS("toy_drum", length=0.45), 0, 0.15),
        start=lambda: mix(FS("wind_up"), (FS("toy_piano"), 0.7)),
        turn=lambda: FS("bike_bell"),
        hit=lambda: FS("squeaky_toy_1"),
        clash_win=[lambda: FS("xylophone_1"), lambda: FS("toy_piano")],
        clash_lose=[lambda: pitch(FS("squeeze_toy", 1), 0.75), lambda: FS("rubber_duck")],
        clash_tie=lambda: FS("rattle"),
        card=lambda: FS("bike_horn"),
        card_foe=lambda: FS("squeaky_toy_4", 2),
        power_good=lambda: fade(FS("xylophone_2", length=1.1), 0, 0.3),
        power_bad=lambda: pitch(FS("squeaky_toy_1"), 0.7),
        tick=lambda: FS("wind_up", 1),
        urgent=lambda: pitch(FS("wind_up", 1), 1.4),
        timeout=lambda: mix(pitch(FS("bike_bell"), 0.7), (pitch(FS("bike_bell"), 0.7), 0.3)),
        victory=lambda: FS("kazoo_fanfare"),
        defeat=lambda: calls(FS("squeaky_toy_1"), [1.0, 0.85, 0.7, 0.55]),
    )},
    "musical": {"name": "Musical", "icon": "bell", "blurb": "Marimba and bells: every move is a note.",
                "credit": "Made for the game, with a glockenspiel from Freesound (CC0).", "events": _pack(
        "musical",
        select=lambda: marimba(G5, 0.25),
        move=[lambda: marimba(C5, 0.35), lambda: marimba(D5, 0.35), lambda: marimba(E5, 0.35), lambda: marimba(G5, 0.35)],
        place=lambda: marimba(G4, 0.35),
        start=lambda: notes([C5, E5, G5, C6], 0.1, 0.6),
        turn=lambda: notes([E5 * 2, G5 * 2], 0.12, 0.6, bell),
        hit=lambda: mix(woodblock(900), (marimba(C4, 0.4), 0, -4)),
        clash_win=[lambda: notes([C5, E5, G5], 0.08, 0.45), lambda: notes([D5, F5 * SEMI, A5], 0.08, 0.45)],
        clash_lose=[lambda: notes([E5, E5 / SEMI ** 3], 0.18, 0.5), lambda: notes([G4, E4], 0.2, 0.55)],
        clash_tie=lambda: mix(marimba(C5, 0.6), marimba(C5 * SEMI, 0.6), (marimba(C4, 0.6), 0, -4)),
        card=lambda: notes([C5, D5, E5, G5, A5, C6], 0.04, 0.35),
        card_foe=lambda: notes([C6, A5, G5, E5, D5, C5], 0.04, 0.35),
        power_good=lambda: FS("glock_success"),
        power_bad=lambda: notes([A4, F4, D4], 0.12, 0.5),
        tick=lambda: woodblock(1600, 0.07),
        urgent=lambda: woodblock(2200, 0.07),
        timeout=lambda: mix(marimba(C4, 0.8), marimba(C4 * SEMI, 0.8), (marimba(G4 * SEMI, 0.8), 0, -4)),
        victory=lambda: mix(notes([C5, E5, G5, C6, G5, C6], 0.12, 0.6), (notes([C5, E5, G5, C6], 0.0, 1.4, bell), 0.72, -6)),
        defeat=lambda: notes([G4, E4, C4, A4 / 2], 0.32, 0.8),
    )},
    "kitchen": {"name": "Pots & Pans", "icon": "pie", "blurb": "Clanging pans, popping corks and the egg timer.",
                "credit": "Kitchen recordings from Freesound and Kenney's Impact Sounds and RPG Audio (CC0).", "events": _pack(
        "kitchen",
        select=lambda: K("impact/impactPlate_light_000"),
        move=[lambda: K("impact/impactPlate_light_002"), lambda: fade(K("rpg/metalPot2", length=0.5), 0, 0.2), lambda: FS("plop")],
        place=lambda: K("impact/impactPlate_medium_001"),
        start=lambda: FS("pots_clatter", 2),
        turn=lambda: FS("microwave_bell"),
        hit=lambda: FS("pan_hit"),
        clash_win=[lambda: FS("champagne_cork"), lambda: FS("pot_hit")],
        clash_lose=[lambda: FS("pan_bonk"), lambda: K("rpg/metalPot3")],
        clash_tie=lambda: FS("pan_ring"),
        card=lambda: FS("pot_lid"),
        card_foe=lambda: K("impact/impactTin_medium_002"),
        power_good=lambda: FS("ding"),
        power_bad=lambda: fade(FS("sizzle", length=0.9), 0.02, 0.3),
        tick=lambda: FS("egg_timer_tick", 0),
        urgent=lambda: pitch(FS("egg_timer_tick", 2), 1.2),
        timeout=lambda: FS("egg_timer_bell"),
        victory=lambda: mix(FS("champagne_cork"), (FS("ding"), 0.3), (pitch(FS("ding"), 1.26), 0.55), (pitch(FS("ding"), 1.5), 0.8),
                            (applause(1.2), 0.6, -12)),
        defeat=lambda: mix(FS("pots_clatter", 2), (pitch(FS("pan_ring"), 0.8), 0.6, -4)),
    )},
    "jungle": {"name": "Jungle", "icon": "flower", "blurb": "Frogs, parrots, monkeys and bongo drums.",
               "credit": "Animal recordings from Freesound (CC0) and bongos made for the game.", "events": _pack(
        "jungle",
        select=lambda: FS("frog_2"),
        move=[lambda: FS("frog"), lambda: FS("frog_quak", 0), lambda: FS("frog_quak", 1)],
        place=lambda: bongos("h"),
        start=lambda: mix(bongos("hlhhl.h"), (FS("parrot", 2), 0.5, -4)),
        turn=lambda: FS("galah"),
        hit=lambda: FS("monkey_imitation", 2),
        clash_win=[lambda: FS("parrot_coo"), lambda: pitch(FS("galah"), 1.1)],
        clash_lose=[lambda: FS("elephant_2"), lambda: pitch(FS("frog_quak", 2), 0.8)],
        clash_tie=lambda: fade(FS("monkey_scream", start=0.15, length=1.1), 0, 0.2),
        card=lambda: bongos("hhl"),
        card_foe=lambda: FS("parrot", 2),
        power_good=lambda: FS("elephant"),
        power_bad=lambda: fade(FS("lion", length=0.9), 0, 0.25),
        tick=lambda: woodblock(800, 0.06),
        urgent=lambda: woodblock(1100, 0.06),
        timeout=lambda: FS("lion"),
        victory=lambda: mix(bongos("hlhlhhl.hhl"), (FS("elephant"), 0.3, -2), (FS("parrot_coo"), 1.2, -4)),
        defeat=lambda: mix(pitch(FS("elephant_2"), 0.8), (calls(FS("frog_2"), [0.9, 0.75]), 1.2, -4)),
    )},
    "knights": {"name": "Knights", "icon": "shield", "blurb": "Clashing swords, war horns and clanking armour.",
                "credit": "Recordings from Freesound and Kenney's RPG Audio and Impact Sounds (CC0).", "events": _pack(
        "knights",
        select=lambda: K("rpg/metalClick"),
        move=[lambda: FS("armor_clank"), lambda: K("rpg/metalLatch")],
        place=lambda: K("rpg/dropLeather"),
        start=lambda: fade(FS("war_horn", length=2.0), 0, 0.4),
        turn=lambda: fade(K("impact/impactBell_heavy_000"), 0, 0.3),
        hit=lambda: FS("sword_clash"),
        clash_win=[lambda: FS("sword_clash_2"), lambda: FS("sword_clash_3", 0)],
        clash_lose=[lambda: mix(K("impact/impactMetal_heavy_002"), (K("rpg/dropLeather"), 0.1, -4)), lambda: K("impact/impactMetal_heavy_004")],
        clash_tie=lambda: mix(FS("sword_clash"), (FS("sword_clash_2"), 0.12)),
        card=lambda: K("rpg/bookOpen"),
        card_foe=lambda: K("rpg/bookFlip3"),
        power_good=lambda: FS("rpg_fanfare", 0),
        power_bad=lambda: K("rpg/doorClose_2"),
        tick=lambda: drum(180, 0.12, 0.2),
        urgent=lambda: drum(240, 0.1, 0.4),
        timeout=lambda: K("impact/impactBell_heavy_002"),
        victory=lambda: mix(FS("rpg_fanfare"), (fade(FS("gallop", start=0.2, length=1.6), 0.2, 0.4), 0.6, -10)),
        defeat=lambda: mix(fade(pitch(FS("war_horn", length=1.4), 0.8), 0, 0.4), (K("impact/impactMetal_heavy_000"), 0.0, -6)),
    )},
}

# The General's lines (Sadiquecat's U67 pack) that the Chipmunk, Giant and Robot voices remake.
_GENERAL_SET = {"good": ["nice_1", "sweet_1", "yes_2", "oh_yeah"], "bad": ["oh_no", "dang", "uh_oh"],
                "wow": ["woow", "whoa"], "win": ["yay", "woohoo"], "lose": ["oh_well", "why_me"]}


def _remade(effect):
    return {kind: [(lambda line=line: effect(V(line))) for line in lines] for kind, lines in _GENERAL_SET.items()}


def _kenney_voice(voice):
    def say(line):
        return lambda: KV(line, voice)
    return dict(
        good=[say("correct"), say("objective_achieved"), say("war_target_destroyed"), say("power_up")],
        bad=[say("wrong"), say("war_medic"), say("war_look_out"), say("war_get_down"), say("war_call_for_backup")],
        wow=[say("its_a_tie"), say("war_fire_in_the_hole")],
        win=[say("you_win"), say("mission_completed"), say("congratulations"), say("new_highscore")],
        lose=[say("you_lose"), say("mission_failed"), say("game_over")],
    )


# id -> name, TileIcon glyph, blurb, credit, lines (reaction -> [sound names]).
VOICE_PACKS = {
    "general": {"name": "The General", "icon": "megaphone", "blurb": "Your general's own cheers and groans.",
                "credit": "U67 Voice Acting by Sadiquecat (Freesound, CC0).", "lines": {
        "good": ["voice_nice_1", "voice_nice_2", "voice_sweet_1", "voice_sweet_2", "voice_sweet_3", "voice_yes_1", "voice_yes_2",
                 "voice_yes_3", "voice_yes_4", "voice_easy_1", "voice_easy_2", "voice_told_ya", "voice_thats_right", "voice_oh_yeah",
                 "voice_too_slow", "voice_nice_try"],
        "bad": ["voice_oh_no", "voice_ohh_noo", "voice_dang", "voice_oof_1", "voice_oof_2", "voice_ow", "voice_uh_oh",
                "voice_seriously", "voice_come_on", "voice_kidding_me"],
        "wow": ["voice_woow", "voice_wow_2", "voice_whoa", "voice_what_happened", "voice_wait_what"],
        "win": ["voice_yay", "voice_woohoo", "voice_awesome", "voice_was_easy"],
        "lose": ["voice_oh_well", "voice_oh_well_2", "voice_why_me", "voice_man", "voice_dang"],
    }},
    "squad": {"name": "Squad Leader", "icon": "swords", "blurb": "\"Target destroyed!\" A field officer calls it.",
              "credit": "Kenney's Voiceover Pack, male voice (CC0).", "lines": _voices("squad", **_kenney_voice("male"))},
    "control": {"name": "Mission Control", "icon": "satellite", "blurb": "\"Objective achieved!\" Reports from base.",
                "credit": "Kenney's Voiceover Pack, female voice (CC0).", "lines": _voices("control", **_kenney_voice("female"))},
    "arena": {"name": "Arena Host", "icon": "trophy", "blurb": "\"Flawless victory!\" A fighting-game announcer.",
              "credit": "Kenney's Voiceover Pack: Fighter (CC0).", "lines": _voices(
        "arena",
        good=[lambda: KF("combo"), lambda: KF("multi_kill")],
        bad=[lambda: KF("prepare_yourself"), lambda: KF("combo_breaker")],
        wow=[lambda: KF("tie"), lambda: KF("it's_a_tie"), lambda: KF("tie_breaker")],
        win=[lambda: KF("you_win"), lambda: KF("flawless_victory"), lambda: KF("winner")],
        lose=[lambda: KF("you_lose"), lambda: KF("game_over")],
    )},
    "chipmunk": {"name": "Chipmunk", "icon": "cute_star", "blurb": "The General on helium: quick and squeaky.",
                 "credit": "U67 Voice Acting by Sadiquecat (CC0), sped up.", "lines": _voices("chipmunk", **_remade(chipmunk))},
    "giant": {"name": "Giant", "icon": "crown", "blurb": "The General, slow and booming.",
              "credit": "U67 Voice Acting by Sadiquecat (CC0), slowed down.", "lines": _voices("giant", **_remade(giant))},
    "robot": {"name": "Robot", "icon": "robot", "blurb": "The General, rebuilt in metal.",
              "credit": "U67 Voice Acting by Sadiquecat (CC0), ring-modulated.", "lines": _voices("robot", **_remade(robot))},
    "duck": {"name": "Duck", "icon": "hearts", "blurb": "Quack! Quack quack QUACK!",
             "credit": "Duck recordings from Freesound (CC0).", "lines": _voices(
        "duck",
        good=[lambda: pitch(FS("quack_single"), 1.1), lambda: FS("quack_short"), lambda: FS("rubber_duck")],
        bad=[lambda: pitch(FS("quack_single"), 0.75), lambda: FS("duck_scream", 6)],
        wow=[lambda: FS("duck_scream", 4), lambda: calls(FS("quack_short"), [1.0, 1.35])],
        win=[lambda: calls(FS("quack_short"), [1.0, 1.12, 1.26, 1.5]), lambda: calls(FS("quack_single"), [1.0, 1.2, 1.5])],
        lose=[lambda: calls(FS("quack_single"), [1.0, 0.89, 0.79, 0.6]), lambda: calls(FS("quack_short"), [0.9, 0.75, 0.6])],
    )},
    "cat": {"name": "Cat", "icon": "heart_bag", "blurb": "Happy meows, grumpy hisses and a purr to win.",
            "credit": "Cat recordings from Freesound (CC0).", "lines": _voices(
        "cat",
        good=[lambda: FS("cat_meow_3"), lambda: FS("kitten_meow"), lambda: FS("cat_nya")],
        bad=[lambda: FS("cat_hiss"), lambda: pitch(FS("cat_meow_2"), 0.85)],
        wow=[lambda: pitch(FS("cat_meow_short"), 1.15), lambda: FS("cat_meowing")],
        win=[lambda: FS("cat_purr_meow"), lambda: calls(FS("cat_nya"), [1.0, 1.15, 1.3])],
        lose=[lambda: pitch(FS("cat_meow"), 0.8), lambda: pitch(FS("cat_meow_2"), 0.7)],
    )},
    "dog": {"name": "Dog", "icon": "basket", "blurb": "Woof! Happy barks and sad little whines.",
            "credit": "Dog recordings from Freesound (CC0).", "lines": _voices(
        "dog",
        good=[lambda: FS("dog_bark"), lambda: FS("puppy_bark", 0), lambda: FS("dog_barks_2")],
        bad=[lambda: FS("puppy_whine"), lambda: FS("dog_whine", 0)],
        wow=[lambda: FS("dog_alert_bark"), lambda: calls(FS("dog_bark"), [1.0, 1.3])],
        win=[lambda: FS("dog_yelp", 1), lambda: calls(FS("puppy_bark", 0), [1.0, 1.1, 1.2])],
        lose=[lambda: FS("dog_whine", 1), lambda: pitch(FS("puppy_whine"), 0.75)],
    )},
    "chicken": {"name": "Chicken", "icon": "egg", "blurb": "Clucks and squawks, and a rooster for the win.",
                "credit": "Chicken and rooster recordings from Freesound (CC0).", "lines": _voices(
        "chicken",
        good=[lambda: FS("chicken", 1), lambda: FS("chicken", 3), lambda: FS("chicken", 4)],
        bad=[lambda: pitch(FS("chicken", 4), 0.8), lambda: FS("chicken_alarm", 2)],
        wow=[lambda: FS("chicken_alarm", 1)],
        win=[lambda: FS("rooster_crow"), lambda: FS("rooster_calls", 1)],
        lose=[lambda: calls(FS("chicken", 1), [1.0, 0.85, 0.7]), lambda: pitch(FS("chicken", 4), 0.7)],
    )},
}

# The Freesound recordings in x/freesound, all CC0 1.0 (each licence read from the sound's own listing):
# name -> (title, author, Freesound id); the page is https://freesound.org/people/<author>/sounds/<id>/.
FREESOUND = {
    "quack_single": ("single quack from a duck", "Mikes-MultiMedia", 418509),
    "quack_short": ("quack", "Mari0411", 791152),
    "ducks": ("Ducks", "D4XX", 607226),
    "duck_quack_hd": ("Duck Quack - Sound Effect (HD).mp3", "Tabby+Gus.", 515408),
    "duck_scream": ("Screaming Duck", "D4XX", 607225),
    "toy_ducks": ("Toy Ducks Quacking", "nebyoolae", 348791),
    "rubber_duck": ("Rubber Duck", "Slothfully_So", 685067),
    "moo": ("z-moo01.wav", "Zozzy", 59245),
    "moo_2": ("Moo.wav", "Bird_man", 275154),
    "pig_oink": ("Pig Oink", "qubodup", 442906),
    "pig_grunt": ("Pig Grunt", "qubodup", 442907),
    "pig_squeak": ("Pig Squeak", "qubodup", 442904),
    "baa": ("Sheep baaing 5 - Norwegian sheep expressing itself concisely", "michaelperfect", 710300),
    "ewe_baa": ("Ewe baa", "satoristudios3", 677221),
    "chicken": ("Chicken", "D4XX", 607245),
    "chicken_alarm": ("Chicken Single Alarm Call", "Rudmer_Rotteveel", 316920),
    "rooster_calls": ("Rooster chicken calls_2.wav", "AGFX", 43382),
    "rooster_crow": ("Rooster Crow 1", "BenjaminNelan", 435508),
    "goat": ("Goat Sound 2.wav", "Erokia", 188182),
    "horse_neigh": ("horse neigh shortened.wav", "shadoWisp", 269571),
    "donkey": ("Jumento.wav", "rafaelpicoli", 392029),
    "cowbell": ("Cowbell_OS_4.aif", "timgormly", 159766),
    "cat_meow": ("cat meow", "tuberatanka", 110011),
    "cat_meowing": ("Cat Meowing", "lextrack", 333916),
    "cat_meow_short": ("cat meow short", "skymary", 412017),
    "cat_meow_2": ("Cat meow", "TRNGLE", 362652),
    "cat_meow_3": ("Cat Meow", "Mafon2", 436541),
    "cat_nya": ("Nya.wav", "Mike_bes", 336012),
    "kitten_meow": ("Cute Kitten Meow", "Breviceps", 448084),
    "cat_hiss": ("catHisses1.wav", "Zabuhailo", 146963),
    "cat_purr": ("Cat Purr", "Veridiansunrise", 337200),
    "cat_purr_meow": ("cat purring and meow", "skymary", 412016),
    "dog_bark": ("Single Dog Bark", "kwahmah_02", 277058),
    "dog_alert_bark": ("LBS_FX DOG Small Alert Bark001.wav", "LittleBigSounds", 163459),
    "dog_barking": ("Dog_Barking.wav", "ken788", 386766),
    "puppy_bark": ("Puppy Bark", "AntumDeluge", 583142),
    "puppy_whine": ("Chihuahua Puppy Whine", "AustinXYZ", 350593),
    "dog_whine": ("Dog Whine 5.wav", "esperri", 118970),
    "dog_yelp": ("Dog Long Greeting Yelp", "qubodup", 827539),
    "dog_barks_2": ("Barking 2.wav", "Mrthenoronha", 420449),
    "monkey_scream": ("Affen schreit.mp3", "Bidone", 67361),
    "monkey_imitation": ("Monkey Imitation 3", "AntumDeluge", 417823),
    "parrot_coo": ("Animal / Cartoon - Cooing, Curr - Parrot", "Breviceps", 445119),
    "parrot": ("Parrot.wav", "13FPanska_Machacova_Petra", 377532),
    "galah": ("galah01.wav", "ImmergoMedia", 699360),
    "frog": ("Frog.ogg", "egomassive", 536759),
    "frog_2": ("frog.mp3", "BinaryMonkFlint", 251938),
    "frog_quak": ("frog_quak.mp3", "katzlbt", 361117),
    "elephant": ("Elephant Trumpets Growls.flac", "D.jones", 527845),
    "elephant_2": ("Elephant scream.wav", "Jasher70", 139052),
    "lion": ("lion.wav", "SGAK", 467762),
    "pan_hit": ("Hit with frying pan.mp3", "Whiprealgood", 529567),
    "pot_hit": ("pot hit 1.wav", "ryancacophony", 202016),
    "pan_ring": ("pan hit.wav", "ryancacophony", 201993),
    "pots_clatter": ("Pots and Pans Clatter 1", "OwlStorm", 209002),
    "pot_lid": ("Clsoing pot lid.wav", "akennedybrewer", 389172),
    "ding": ("ding.wav", "OwlStorm", 23152),
    "egg_timer_bell": ("Bell, egg timer", "knufds", 490326),
    "microwave_bell": ("sound 5 - microwave bell.mp3", "musicboy9000", 232837),
    "champagne_cork": ("Champagne Cork", "KenRT", 392624),
    "plop": ("Plop!", "Breviceps", 447910),
    "sizzle": ("Stove Water Sizzle", "roachpowder", 170235),
    "egg_timer_tick": ("Ticking.aif", "timgormly", 142593),
    "pan_bonk": ("Frying Pan Over The Head", "AlecCorday", 169928),
    "squeaky_toy_1": ("Squeaky Toy #1", "Breviceps", 468443),
    "squeaky_toy_4": ("Squeaky Toy #4", "Breviceps", 483922),
    "squeaky_toy_5": ("Squeaky Toy 5", "qubodup", 861823),
    "squeeze_toy": ("Squeeze Toy.mp3", "survivalzombie", 240015),
    "rattle": ("Rattle Toy infant stuffet animal_2.L.wav", "AGFX", 42939),
    "wind_up": ("Wind-up sound", "Breviceps", 445966),
    "xylophone_1": ("Child's Xylophone 1", "AntumDeluge", 188040),
    "xylophone_2": ("Child's Xylophone 2", "AntumDeluge", 188045),
    "toy_piano": ("Toy Piano", "thomasjaunism", 218456),
    "bike_bell": ("bicycle bell.wav", "marcolo91", 156064),
    "bike_horn": ("Bicycle Horn", "AntumDeluge", 188039),
    "toy_drum": ("toy_drum_light_hit.wav", "felisleopard", 332389),
    "kazoo_fanfare": ("Two Kazoo Fanfare.wav", "pel2na", 321937),
    "boink": ("Boink_v3.wav", "simon.rue", 61847),
    "boing_2": ("Boing 2", "magnuswaker", 540790),
    "bonk": ("Bonk Sound effect", "thecoolcookie17", 573047),
    "bonk_2": ("bonk.wav", "SGAK", 467788),
    "slide_whistle": ("classic dizzy take slide whistle.wav", "martian", 403002),
    "swanee_up": ("FX swanee whistle up.wav", "v0idation", 497092),
    "swanee_down": ("FX swanee whistle down.wav", "v0idation", 497093),
    "cartoon_fall": ("Cartoon Fall", "plasterbrain", 395443),
    "clown_horn": ("Clown_Horn.mp3", "inplay", 251611),
    "vintage_horn": ("Honk! (Vintage Bicycle Horn)", "Breviceps", 468441),
    "pop": ("Pop sound", "deraj", 202230),
    "pop_drip": ("cartoon pop or drip", "AlaskaRobotics", 221091),
    "cork_pop": ("S24-24 Comedy cartoon cork pop.wav", "craigsmith", 676000),
    "slurp": ("Cartoon - Slurp!", "Breviceps", 445974),
    "failfare": ("failfare.mp3", "Wagna", 242208),
    "tada": ("Tada Fanfare A", "plasterbrain", 397355),
    "xylo_blink": ("Cartoon Blink (Xylophone)", "shaino123", 695547),
    "glock_success": ("Short Success Sound Glockenspiel Treasure Video Game.mp3", "FunWithSound", 456965),
    "chime": ("Chime", "schreibsel", 539915),
    "sword_clash": ("Sword Clash", "loudernoises", 334169),
    "sword_clash_2": ("Sword_Clash (7).wav", "JohnBuhr", 326868),
    "sword_clash_3": ("Sword clash 1.wav", "spycrah", 471095),
    "war_horn": ("war horn.wav", "adharca", 539956),
    "gallop": ("Horse Galloping.wav", "Max_Headroom", 175356),
    "rpg_fanfare": ("Fanfare - Rpg", "colorsCrimsonTears", 566203),
    "armor_clank": ("clank.wav", "Empiremonkey", 616492),
}


# --- Looping ambience beds ---------------------------------------------------------------------

def _fireworks(d=8.0):
    layers = [(whistle_fall(0.8, 900, 2400) * 0.3, t, -14) for t in (0.5, 3.6, 6.1)]
    for t in (1.3, 4.4, 6.9):
        layers.append((lowpass(J("sfx_exp_medium5"), 1800), t, -8))
        layers.append((highpass(crackle(0.9, 140), 2000), t + 0.1, -16))
    return mix(*layers, length=d)


def beat_bed(d, bpm, tail=0.0, kick=True, snare=True, hats=True):
    """A simple beat on a grid that divides `d` (for periodic())."""
    beat = 60.0 / bpm
    layers = []
    for i in range(int(round(d / beat))):
        t = i * beat
        if kick and i % 2 == 0:
            layers.append((drum(60, 0.35), t, 0))
        if snare and i % 2 == 1:
            layers.append((bandpass(noise(0.18), 1200, 6000) * env_exp(0.18, 0.05, 0.001), t, -4))
        if hats:
            for k in range(2):
                layers.append((highpass(noise(0.04), 7000) * env_exp(0.04, 0.012, 0.0), t + k * beat / 2, -14))
    return mix(*layers, length=d + tail)


def tile(x, d):
    """Repeats a seamless source loop to fill `d` seconds."""
    n = int(round(d * S.SR))
    return np.tile(x, int(np.ceil(n / max(1, len(x)))))[:n].astype(np.float32)


def _caws(d, count, low=False):
    calls = [(lowpass(squawk(0.32), 1600 if low else 2600), _rng_t(d, i, count), -12) for i in range(count)]
    return mix(*calls, length=d)


def _rng_t(d, i, count):
    return (i + 0.3) * d / count


LOOPS = {
    "amb_rain": lambda: bed(8, rain_bed(8.4)),
    "amb_storm": lambda: bed(8, rain_bed(8.4, True), (thunder(2.5), 2.6, -6)),
    "amb_blizzard": lambda: bed(8, wind(8.4, 300, 1500, 0.2), (hiss(8.4, 4000), 0, -18)),
    "amb_snow": lambda: bed(8, wind(8.4, 200, 700, 0.1) * 0.5, (chimes(8.4, 5), 0, -16)),
    "amb_sand": lambda: bed(8, wind(8.4, 500, 3000, 0.18), (highpass(crackle(8.4, 30), 3000), 0, -14)),
    "amb_breeze": lambda: bed(8, wind(8.4, 250, 900, 0.12) * 0.6, (bandpass(noise(8.4, "pink"), 2000, 6000) * 0.15, 0, -6)),
    "amb_clouds": lambda: bed(8, wind(8.4, 200, 650, 0.08) * 0.5),
    "amb_birds": lambda: bed(8, birds_bed(8.4)),
    "amb_butterflies": lambda: bed(8, wind(8.4, 300, 900, 0.1) * 0.4, (twinkle(8.4, 6, 6), 0, -16), (bird_chirp(), 3.0, -16)),
    "amb_night": lambda: bed(8, crickets(8.4), (wind(8.4, 150, 500, 0.08) * 0.2, 0, 0)),
    "amb_haunted": lambda: bed(8, wind(8.4, 150, 600, 0.1) * 0.7, (ghost_boo(1.4, 190), 1.8, -12), (mix(tone(420, 0.25) * env_swell(0.25, 0.3), (tone(380, 0.4) * env_swell(0.4, 0.3), 0.32, 0)), 5.2, -14), (squeak(4200, 0.06), 3.7, -18)),
    "amb_bats": lambda: bed(8, wind(8.4, 150, 500, 0.08) * 0.3, *[(mix(flaps(0.5, 5), (squeak(4300, 0.05), 0.2, -6)), t, -10) for t in (0.6, 2.3, 4.0, 6.2)]),
    "amb_ghosts": lambda: bed(8, wind(8.4, 150, 500, 0.08) * 0.4, (ghost_boo(1.5, 220), 0.8, -10), (ghost_boo(1.3, 280), 4.6, -12)),
    "amb_fireworks": lambda: bed(8, _fireworks(8.4)),
    "amb_party": lambda: bed(8, crowd(8.4), (party_horn(0.5, 650), 2.2, -18), (flaps(1.0, 8), 5.0, -16)),
    "amb_parade": lambda: periodic(8, lambda d, tail: march_bed(d, 120, tail)) + bed(8, (crowd(8.4), 0, -6), (chimes(8.4, 6), 0, -14)),
    "amb_march": lambda: periodic(8, lambda d, tail: march_bed(d, 120, tail)),
    "amb_villagers": lambda: bed(8, crowd(8.4) * 0.5, *[(K(f"impact/footstep_grass_00{i % 5}"), 0.4 + i * 0.55, -12) for i in range(13)]),
    "amb_ufo": lambda: bed(8, beam_hum(8.4, 85) * 0.7),
    "amb_balloons": lambda: bed(8, wind(8.4, 200, 700, 0.08) * 0.5, (fire_whoosh(1.2), 2.5, -12), (fire_whoosh(1.0), 6.2, -14)),
    "amb_planes": lambda: bed(8, wind(8.4, 250, 800, 0.08) * 0.3, (whoosh(1.2, 400, 1200), 1.0, -10), (whoosh(1.0, 500, 1400), 4.8, -12)),
    "amb_bubbles": lambda: bed(8, bubbles(8.4, 34, 300, 1200)),
    "amb_aurora": lambda: bed(8, pad(8.4, (196.0, 293.66, 392.0, 587.33)) * 0.5, (shimmer(8.4), 0, -12)),
    "amb_meteors": lambda: bed(8, wind(8.4, 150, 500, 0.06) * 0.3, (whoosh(1.0, 2400, 300), 1.2, -10), (thud(45, 0.6), 2.2, -14), (whoosh(0.9, 2200, 300), 5.0, -12)),
    "amb_fog": lambda: bed(8, lowpass(noise(8.4, "brown"), 300) * 0.6, (pad(8.4, (98.0, 146.83, 196.0)) * 0.25, 0, 0)),
    "amb_lanterns": lambda: bed(8, wind(8.4, 250, 800, 0.1) * 0.4, (chimes(8.4, 8), 0, -10)),
    "amb_sleigh": lambda: periodic(8, lambda d, tail: sleigh_bells(d, 4.0, tail)) + bed(8, (wind(8.4, 250, 700, 0.1) * 0.3, 0, 0)),
    "amb_sea": lambda: bed(8, waves_bed(8.4), (gull_call(), 2.0, -14), (gull_call(), 6.0, -16)),
    "amb_hearts": lambda: bed(8, pad(8.4, (523.25, 659.26, 783.99)) * 0.2, (twinkle(8.4, 8, 5), 0, -12)),
    "amb_fire": lambda: bed(8, crackle(8.4, 40), (rumble(8.4, 100), 0, -10)),
    "amb_city": lambda: bed(8, beam_hum(8.4, 60) * 0.3, (crowd(8.4), 0, -12), (rain_bed(8.4) * 0.25, 0, -6)),
    "amb_cannons": lambda: bed(8, waves_bed(8.4) * 0.6, (lowpass(J("sfx_wpn_cannon3"), 900), 1.6, -10), (lowpass(J("sfx_wpn_cannon5"), 900), 5.1, -12)),
    "amb_choppers": lambda: bed(8, tile(lowpass(J("sfx_vehicle_helicopterloop1"), 1800), 8.4), (wind(8.4, 200, 600, 0.08) * 0.3, 0, 0)),
    "amb_dragon": lambda: bed(8, wind(8.4, 150, 600, 0.1) * 0.6, (whoosh(1.4, 200, 900), 2.0, -6), (fire_whoosh(1.0), 2.8, -8), (lowpass(vibrato_tone((140, 100), 0.6, 8, 0.08, "saw"), 700) * env_swell(0.6, 0.4), 2.4, -14)),
    "amb_heavenly": lambda: bed(8, pad(8.4, (392.0, 493.88, 587.33, 783.99)) * 0.45, (twinkle(8.4, 10, 6), 0, -12)),
    "amb_lasers": lambda: bed(8, pad(8.4, (110.0, 164.81, 220.0)) * 0.3, *[(K(f"digital/laser{i}"), 0.6 + i * 0.85, -14) for i in range(1, 9)]),
    "amb_gusts": lambda: bed(8, wind(8.4, 250, 1200, 0.25), (bandpass(noise(8.4, "pink"), 2000, 6000) * 0.25, 0, -4)),
    "amb_drones": lambda: bed(8, beam_hum(8.4, 140) * 0.5, *[(tone(1760, 0.08) * env_exp(0.08, 0.03), t, -16) for t in (1.0, 1.2, 4.3, 4.5, 6.7)]),
    "amb_pixel": lambda: bed(8, rain_bed(8.4) * 0.35, *[(chip8([float(f)], 0.05), t, -16) for f, t in zip([1046.5, 1318.5, 1568, 2093, 1174.66, 1760], [0.7, 2.1, 3.4, 4.8, 6.0, 7.2])]),
    "amb_ravens": lambda: bed(8, wind(8.4, 200, 800, 0.1) * 0.6, (_caws(8.4, 3, True), 0, 0)),
    "amb_hangar": lambda: bed(8, beam_hum(8.4, 50) * 0.4, (lowpass(noise(8.4, "brown"), 250), 0, -10), (K("impact/impactMetal_light_000"), 3.0, -16), (K("impact/impactMetal_medium_001"), 6.4, -18)),
    "amb_smoke": lambda: bed(8, wind(8.4, 200, 600, 0.08) * 0.3, (poof(0.6), 1.0, -8), (poof(0.6), 4.4, -10), (tone((3200, 2600), 0.18) * env_swell(0.18, 0.5), 1.3, -16), (tone((3000, 2500), 0.18) * env_swell(0.18, 0.5), 4.7, -16)),
    "amb_comic": lambda: bed(8, (pop(500, 0.12), 0.8, -10), (boing(220, 0.5), 2.2, -12), (K("digital/zap1"), 3.7, -14), (K("impact/impactPunch_medium_000"), 5.1, -12), (pop(700, 0.1), 6.6, -10)),
    "amb_concert": lambda: periodic(8, lambda d, tail: beat_bed(d, 120, tail, snare=False)) * 0.6 + bed(8, (crowd(8.4), 0, 0), (applause(1.6), 3.0, -10)),
    "amb_dogfight": lambda: bed(8, (whoosh(1.4, 300, 1500), 0.5, -8), (K("scifi/laserSmall_000"), 1.2, -12), (K("scifi/laserSmall_002"), 1.4, -12), (whoosh(1.2, 400, 1800), 4.2, -8), (K("scifi/laserRetro_001"), 4.8, -12), (K("scifi/laserSmall_004"), 5.0, -14)),
    "amb_steam": lambda: bed(8, (hiss(0.9, 1500), 0.6, -6), (hiss(0.7, 1800), 4.0, -8), *[(K("impact/impactMetal_light_002"), t, -18) for t in (1.8, 2.3, 5.6, 6.1)]),
    "amb_beats": lambda: periodic(8, lambda d, tail: beat_bed(d, 90, tail)) * 0.7 + bed(8, (hiss(0.5, 2500), 2.0, -14), (hiss(0.5, 2500), 6.0, -16)),
    "amb_toxic": lambda: bed(8, bubbles(8.4, 30, 200, 700), (lowpass(noise(8.4, "brown"), 300) * 0.5, 0, -6)),
    "amb_desert": lambda: bed(8, wind(8.4, 400, 2500, 0.15) * 0.7, (_caws(8.4, 2), 0, -2)),
    "amb_space": lambda: bed(8, pad(8.4, (110.0, 164.81, 220.0, 329.63)) * 0.4, (beam_hum(8.4, 55) * 0.15, 0, 0), (twinkle(8.4, 4, 7), 0, -18)),
}


# --- Music ---------------------------------------------------------------------------------------
# name -> (source file relative to SOURCES, kbps, description). Loops as published.

MUSIC = {
    "menu": ("x/musicbox/musicbox2_cute_tune.ogg", 64, "Cute music box tune (menus, dashboard)"),
    "menu_spooky": ("x/musicbox/musicbox1_spooky_waltz.ogg", 64, "Spooky music box waltz (Halloween season menus)"),
    "menu_winter": ("winter_dust.ogg", 80, "Winter Dust (Christmas and New Year season menus)"),
    "lobby": ("tiggo.ogg", 80, "Menu loop 'tiggo' (rooms, ranked search, lobby)"),
    "shop": ("happy_clappy.wav", 80, "Happy Clappy Loop (shop, My Board)"),
    "shop_alt": ("swinging_sweet.ogg", 80, "Swinging Sweet (shop, alternate)"),
    "match_a": ("tigrun.ogg", 80, "Level loop 'tigrun' (matches)"),
    "match_b": ("happy_adventure.mp3", 80, "Happy Adventure (matches)"),
    "match_c": ("just_saying_tho.ogg", 80, "Just Saying Tho (matches)"),
}

MUSIC_SOURCES = {
    "menu": ("4 Music Box Tracks", "Aureolus_Omicron", "https://opengameart.org/node/136996"),
    "menu_spooky": ("4 Music Box Tracks", "Aureolus_Omicron", "https://opengameart.org/node/136996"),
    "menu_winter": ("Short Loops Background Music Pack: Winter Dust", "hernandack", "https://opengameart.org/content/short-loops-background-music-pack"),
    "lobby": ("Two Simple Game Music Loops: menumusicloop-tiggo", "qubodup", "https://opengameart.org/content/two-simple-game-music-loops"),
    "shop": ("Happy Clappy Loop", "OwlishMedia", "https://opengameart.org/content/happy-clappy-loop"),
    "shop_alt": ("Short Loops Background Music Pack: Swinging Sweet", "hernandack", "https://opengameart.org/content/short-loops-background-music-pack"),
    "match_a": ("Two Simple Game Music Loops: levelmusicloop-tigrun", "qubodup", "https://opengameart.org/content/two-simple-game-music-loops"),
    "match_b": ("Happy Adventure (Loop)", "TinyWorlds", "https://opengameart.org/content/happy-adventure-loop"),
    "match_c": ("Short Loops Background Music Pack: Just Saying Tho", "hernandack", "https://opengameart.org/content/short-loops-background-music-pack"),
}

PACK_SOURCES = {
    "interface": ("Interface Sounds", "Kenney", "https://kenney.nl/assets/interface-sounds"),
    "impact": ("Impact Sounds", "Kenney", "https://kenney.nl/assets/impact-sounds"),
    "jingles": ("Music Jingles", "Kenney", "https://kenney.nl/assets/music-jingles"),
    "scifi": ("Sci-fi Sounds", "Kenney", "https://kenney.nl/assets/sci-fi-sounds"),
    "rpg": ("RPG Audio", "Kenney", "https://kenney.nl/assets/rpg-audio"),
    "casino": ("Casino Audio", "Kenney", "https://kenney.nl/assets/casino-audio"),
    "digital": ("Digital Audio", "Kenney", "https://kenney.nl/assets/digital-audio"),
    "voice": ("U67 Voice Acting - Generic NPC sounds and words", "Sadiquecat", "https://freesound.org/people/Sadiquecat/packs/43317/"),
    "junkala": ("The Essential Retro Video Game Sound Effects Collection [512 sounds]", "Juhani Junkala (SubspaceAudio)", "https://opengameart.org/content/512-sound-effects-8-bit-style"),
    "voiceover": ("Voiceover Pack", "Kenney", "https://kenney.nl/assets/voiceover-pack"),
    "fighter": ("Voiceover Pack: Fighter", "Kenney", "https://kenney.nl/assets/voiceover-pack-fighter"),
}


# --- Music themes ----------------------------------------------------------------------------------
# The tracks of the music themes players pick in Settings (core/audio/MusicThemes.gd). They are not
# in the game download: build_audio.py writes them to assets/audio/themes (ignored by Godot and git)
# and tools/publish_music.py copies them to the website, which serves them next to the web build.
#
# name -> (source file relative to --themes-src, loop). loop is "whole" for a file that already
# loops, or (start, end) in seconds: a section whose end joins back to its start, crossfaded over a
# second at the seam (found with build_audio.py --find-loops; the build aligns it to the sample).

THEME_MUSIC = {
    "chiptune_stage_select": ("chiptune_adventures/unzipped/Juhani Junkala [Chiptune Adventures] 4. Stage Select.ogg", "whole"),
    "chiptune_stage_1": ("chiptune_adventures/unzipped/Juhani Junkala [Chiptune Adventures] 1. Stage 1.ogg", "whole"),
    "chiptune_stage_2": ("chiptune_adventures/unzipped/Juhani Junkala [Chiptune Adventures] 2. Stage 2.ogg", "whole"),
    "lofi_laundry_on_the_wire": ("holizna_lofi_chill/laundry_on_the_wire.ogg", (8.89, 92.90)),
    "lofi_poor_but_happy": ("holizna_happy_lofi/poor_but_happy.ogg", (35.29, 109.97)),
    "lofi_new_shoes": ("holizna_happy_lofi/new_shoes.ogg", (28.31, 112.31)),
    "jazz_study_and_relax": ("incompetech/Study And Relax.mp3", (19.46, 126.13)),
    "jazz_sidewalk_shade": ("incompetech/Sidewalk Shade.mp3", (3.60, 78.60)),
    "jazz_local_forecast": ("incompetech/Local Forecast - Elevator.mp3", (2.72, 84.66)),
    "orchestra_thaxted": ("incompetech/Thaxted.mp3", (58.05, 125.41)),
    "orchestra_heroic_age": ("incompetech/Heroic Age.mp3", (15.86, 82.31)),
    "orchestra_five_armies": ("incompetech/Five Armies.mp3", (59.93, 148.54)),
    "tropical_tiki_bar_mixer": ("incompetech/Tiki Bar Mixer.mp3", (56.82, 145.43)),
    "tropical_island_meet_and_greet": ("incompetech/Island Meet and Greet.mp3", (29.91, 125.90)),
    "tropical_beachfront_celebration": ("incompetech/Beachfront Celebration.mp3", (59.95, 139.95)),
    "space_1990": ("incompetech/Space 1990.mp3", (47.37, 133.86)),
    "space_voxel_revolution": ("incompetech/Voxel Revolution.mp3", (23.36, 102.05)),
    "space_mesmerizing_galaxy": ("incompetech/Mesmerizing Galaxy Loop.mp3", "whole"),
    "cartoon_sneaky_snitch": ("incompetech/Sneaky Snitch.mp3", (52.55, 118.75)),
    "cartoon_quirky_dog": ("incompetech/Quirky Dog.mp3", (28.56, 115.33)),
    "cartoon_jaunty_gumption": ("incompetech/Jaunty Gumption.mp3", (5.25, 110.46)),
    # October 2026: eleven more themes.
    "funk_sleep": ("holizna_funk/sleep.ogg", (43.54, 107.53)),
    "funk_make_funk": ("holizna_funk/make_funk.ogg", (41.05, 118.63)),
    "funk_eat": ("holizna_funk/eat.ogg", (57.59, 121.58)),
    "synthwave_day_dreams": ("holizna_retro_wave/day_dreams.ogg", (7.11, 95.71)),
    "synthwave_night_life": ("holizna_retro_wave/night_life.ogg", (36.41, 98.17)),
    "synthwave_retro_synths": ("holizna_retro_wave/retro_synths.ogg", (53.22, 133.21)),
    "gamer_coins": ("holizna_gamer_beats/coins.ogg", (27.47, 87.47)),
    "gamer_final_level": ("holizna_gamer_beats/final_level.ogg", (35.27, 123.88)),
    "gamer_hard_mode": ("holizna_gamer_beats/hard_mode.ogg", (40.50, 142.90)),
    "chill_deja_vu": ("holizna_chillout/deja_vu.ogg", (44.95, 108.95)),
    "chill_night_driving": ("holizna_chillout/night_driving.ogg", (14.65, 85.38)),
    "chill_childhood": ("holizna_chillout/childhood.ogg", (41.24, 110.57)),
    "celtic_errigal": ("incompetech_2/Errigal.mp3", (10.61, 78.81)),
    "celtic_fiddles_mcginty": ("incompetech_2/Fiddles McGinty.mp3", (24.73, 85.43)),
    "celtic_galway": ("incompetech_2/Galway.mp3", (52.76, 122.58)),
    "zen_ishikari_lore": ("incompetech_2/Ishikari Lore.mp3", (11.22, 81.46)),
    "zen_shenyang": ("incompetech_2/Shenyang.mp3", (44.81, 133.42)),
    "zen_mountain_emperor": ("incompetech_2/Mountain Emperor.mp3", (59.14, 139.13)),
    "western_fireflies_and_stardust": ("incompetech_2/Fireflies and Stardust.mp3", (34.20, 116.49)),
    "western_still_pickin": ("incompetech_2/Still Pickin.mp3", (51.50, 137.90)),
    "western_hillbilly_swing": ("incompetech_2/Hillbilly Swing.mp3", (26.82, 132.75)),
    "latin_bossa_antigua": ("incompetech/Bossa Antigua.mp3", (56.96, 166.67)),
    "latin_samba_isobel": ("incompetech_2/Samba Isobel.mp3", (53.99, 155.04)),
    "latin_peppy_pepe": ("incompetech_2/Peppy Pepe.mp3", (2.00, 106.51)),
    "kids_daily_beetle": ("incompetech_2/Daily Beetle.mp3", (8.96, 104.95)),
    "kids_pixel_peeker_polka": ("incompetech/Pixel Peeker Polka - faster.mp3", (49.90, 142.59)),
    "kids_fluffing_a_duck": ("incompetech/Fluffing a Duck.mp3", (28.44, 59.93)),
    "swing_in_your_arms": ("incompetech_2/In Your Arms.mp3", (45.79, 124.16)),
    "swing_hot_swing": ("incompetech/Hot Swing.mp3", (7.87, 34.53)),
    "swing_malt_shop_bop": ("incompetech_2/Malt Shop Bop.mp3", (10.98, 89.88)),
    "rock_sock_hop": ("incompetech_2/Sock Hop.mp3", (31.97, 93.90)),
    "rock_retrofuture_clean": ("incompetech_2/RetroFuture Clean.mp3", (38.94, 123.34)),
    "rock_exhilarate": ("incompetech_2/Exhilarate.mp3", (3.20, 65.32)),
}
THEME_KBPS = 64

_KEVIN = "Kevin MacLeod (incompetech.com)"
_INCOMPETECH = "https://incompetech.com/music/royalty-free/index.html?isrc="
_JUNKALA = ("Juhani Junkala (SubspaceAudio)", "CC0 1.0", "https://opengameart.org/content/4-chiptunes-adventure")
_LOFI_CHILL = ("HoliznaCC0", "CC0 1.0", "https://opengameart.org/content/lo-fi-and-chill-collection")
_LOFI_HAPPY = ("HoliznaCC0", "CC0 1.0", "https://opengameart.org/content/happy-lo-fi-lofi-collection")
_FUNK = ("HoliznaCC0", "CC0 1.0", "https://opengameart.org/content/funk-collection")
_RETRO_WAVE = ("HoliznaCC0", "CC0 1.0", "https://opengameart.org/content/retro-wave-collection")
_GAMER = ("HoliznaCC0", "CC0 1.0", "https://opengameart.org/content/gamer-beats-collection")
_CHILLOUT = ("HoliznaCC0", "CC0 1.0", "https://opengameart.org/content/chillout-instrumentals-collection")
_RELAXING = ("HoliznaCC0", "CC0 1.0", "https://opengameart.org/content/relaxing-instrumentals-collection")

# name -> (title, author, licence, source page). Every licence was checked on the track's own page.
THEME_SOURCES = {
    "chiptune_stage_select": ("Stage Select", *_JUNKALA),
    "chiptune_stage_1": ("Stage 1", *_JUNKALA),
    "chiptune_stage_2": ("Stage 2", *_JUNKALA),
    "lofi_laundry_on_the_wire": ("Laundry On The Wire", *_LOFI_CHILL),
    "lofi_poor_but_happy": ("Poor, But Happy", *_LOFI_HAPPY),
    "lofi_new_shoes": ("New Shoes", *_LOFI_HAPPY),
    "jazz_study_and_relax": ("Study And Relax", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1900030"),
    "jazz_sidewalk_shade": ("Sidewalk Shade", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1200103"),
    "jazz_local_forecast": ("Local Forecast - Elevator", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1300012"),
    "orchestra_thaxted": ("Thaxted (Holst)", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1100051"),
    "orchestra_heroic_age": ("Heroic Age", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1100848"),
    "orchestra_five_armies": ("Five Armies", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1100875"),
    "tropical_tiki_bar_mixer": ("Tiki Bar Mixer", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN2000006"),
    "tropical_island_meet_and_greet": ("Island Meet and Greet", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN2000004"),
    "tropical_beachfront_celebration": ("Beachfront Celebration", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1200022"),
    "space_1990": ("Space 1990", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1200108"),
    "space_voxel_revolution": ("Voxel Revolution", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN2000025"),
    "space_mesmerizing_galaxy": ("Mesmerizing Galaxy", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN2300011"),
    "cartoon_sneaky_snitch": ("Sneaky Snitch", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1100772"),
    "cartoon_quirky_dog": ("Quirky Dog", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1500053"),
    "cartoon_jaunty_gumption": ("Jaunty Gumption", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1300017"),
    "funk_sleep": ("Sleep", *_FUNK),
    "funk_make_funk": ("Make Funk", *_FUNK),
    "funk_eat": ("Eat", *_FUNK),
    "synthwave_day_dreams": ("Day Dreams", *_RETRO_WAVE),
    "synthwave_night_life": ("Night Life", *_RETRO_WAVE),
    "synthwave_retro_synths": ("Retro Synths", *_RETRO_WAVE),
    "gamer_coins": ("Coins", *_GAMER),
    "gamer_final_level": ("Final Level", *_GAMER),
    "gamer_hard_mode": ("Hard Mode", *_GAMER),
    "chill_deja_vu": ("Deja Vu", *_CHILLOUT),
    "chill_night_driving": ("Night Driving", *_RELAXING),
    "chill_childhood": ("Childhood", *_CHILLOUT),
    "celtic_errigal": ("Errigal", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1100239"),
    "celtic_fiddles_mcginty": ("Fiddles McGinty", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1400051"),
    "celtic_galway": ("Galway", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1700016"),
    "zen_ishikari_lore": ("Ishikari Lore", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1100192"),
    "zen_shenyang": ("Shenyang", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1600066"),
    "zen_mountain_emperor": ("Mountain Emperor", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1700012"),
    "western_fireflies_and_stardust": ("Fireflies and Stardust", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1600061"),
    "western_still_pickin": ("Still Pickin", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1900033"),
    "western_hillbilly_swing": ("Hillbilly Swing", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1900032"),
    "latin_bossa_antigua": ("Bossa Antigua", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1700069"),
    "latin_samba_isobel": ("Samba Isobel", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1700071"),
    "latin_peppy_pepe": ("Peppy Pepe", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1100115"),
    "kids_daily_beetle": ("Daily Beetle", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1500025"),
    "kids_pixel_peeker_polka": ("Pixel Peeker Polka - faster", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1100833"),
    "kids_fluffing_a_duck": ("Fluffing a Duck", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1100768"),
    "swing_in_your_arms": ("In Your Arms", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1500042"),
    "swing_hot_swing": ("Hot Swing", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1100202"),
    "swing_malt_shop_bop": ("Malt Shop Bop", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1100496"),
    "rock_sock_hop": ("Sock Hop", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1100495"),
    "rock_retrofuture_clean": ("RetroFuture Clean", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1200040"),
    "rock_exhilarate": ("Exhilarate", _KEVIN, "CC BY 4.0", _INCOMPETECH + "USUAN1300028"),
}

LICENCE_URLS = {"CC0 1.0": "https://creativecommons.org/publicdomain/zero/1.0/",
                "CC BY 4.0": "https://creativecommons.org/licenses/by/4.0/"}


def attribution(name):
    """The credit line for a theme track, in the form its licence asks for."""
    title, author, licence, url = THEME_SOURCES[name]
    if licence == "CC BY 4.0" and author == _KEVIN:
        return (f'"{title}" Kevin MacLeod (incompetech.com), Licensed under Creative Commons: '
                f"By Attribution 4.0, {LICENCE_URLS[licence]}")
    return f'"{title}" by {author}, {url} ({licence})'


# The sound test's names for sounds whose file name still carries an item's old name (the file
# names are ids and stay); every other sound is named after its file.
LABELS = {"kill_rocket_punch": "Kill jet fist"}


# --- Which shop item plays which sound -----------------------------------------------------------
# Explicit entries for every item at the time of writing; KEYWORDS (matched against the slug and
# the item name) and DEFAULTS cover items added later.

ITEMS = {
    "kill": {
        "classic": "kill_classic",
        **{s: s for s in [
            "kill_fire_explosion", "kill_ice_shatter", "kill_pixel_burst", "kill_confetti", "kill_lightning_strike",
            "kill_black_hole", "kill_sakura_burst", "kill_ghost", "kill_toxic_splat", "kill_star_shower",
            "kill_bazooka", "kill_wizard_fireball", "kill_earth_shaman", "kill_airstrike", "kill_ninja_slash",
            "kill_storm_caller", "kill_orbital_laser", "kill_anvil_drop", "kill_pocket_wormhole", "kill_freeze_ray",
            "kill_catapult", "kill_pirate_cannon", "kill_tornado", "kill_ufo_abduction", "kill_kraken",
            "kill_boxing_glove", "kill_dragon_breath", "kill_bubble_trap", "kill_meteor_call", "kill_ghost_pop",
            "kill_gift_box", "kill_firecracker", "kill_cupid_arrow", "kill_lion_dance", "kill_wave_crash",
            "kill_katana_draw", "kill_shuriken", "kill_glitch_out", "kill_rocket_punch", "kill_giant_stomp",
            "kill_plasma_blade", "kill_laser_disc", "kill_game_over", "kill_quick_draw", "kill_steam_cannon",
            "kill_thunder_hammer", "kill_mummy_wrap", "kill_balete_roots", "kill_ka_boom", "kill_grave_grab",
            "kill_wand_twinkle", "kill_mic_drop", "kill_skate_ollie",
        ]},
        # The Anime Power action kills share sounds with their Battle Clips.
        "kill_overdrive_beam": "kill_orbital_laser", "kill_solar_orb": "kill_meteor_call",
        "kill_energy_disc": "kill_laser_disc", "kill_rapid_barrage": "kill_boxing_glove",
        # Content wave 3: each action kill shares its Battle Clip's sound (or a close cousin).
        "kill_tsinelas": "kill_boxing_glove", "kill_jeepney_rush": "kill_rocket_punch", "kill_tinikling": "kill_lion_dance",
        "kill_bowling": "kill_skate_ollie", "kill_snap_trap": "kill_balete_roots", "kill_scarab_swarm": "kill_mummy_wrap",
        "kill_volcano_pop": "kill_earth_shaman", "kill_snowball_roll": "kill_giant_stomp", "kill_laser_grid": "kill_plasma_blade",
        "kill_tesla_coil": "kill_storm_caller", "kill_dynamite": "kill_steam_cannon", "kill_stone_gaze": "kill_freeze_ray",
        "kill_bakunawa": "kill_wave_crash", "kill_rainbow_beam": "kill_wand_twinkle", "kill_speaker_blast": "kill_mic_drop",
        "kill_gold_rush": "kill_star_shower", "kill_cotton_candy": "kill_bubble_trap", "kill_fan_gust": "kill_sakura_burst",
        "kill_whirlpool": "kill_kraken", "kill_magnifier": "kill_wizard_fireball", "kill_coffin_snap": "kill_grave_grab",
        "kill_jack_in_box": "kill_gift_box", "kill_cork_gun": "kill_shuriken", "kill_witch_hex": "kill_ghost_pop",
        "kill_lump_of_coal": "kill_anvil_drop", "kill_party_horn": "kill_confetti", "kill_heartbreaker": "kill_cupid_arrow",
        "kill_water_blaster": "kill_toxic_splat", "kill_turkey_peck": "kill_boxing_glove",
    },
    "taunt": {**{s: f"taunt_{s}" for s in [
        "banana_peel", "beach_ball", "candy_corn", "confetti_cannon", "cream_pie", "egg", "fruitcake",
        "glitter_bomb", "honk", "kiss", "love_letter", "mud_ball", "paint_bomb", "palayok", "poop", "pumpkin_pie",
        "red_envelope", "rotten_tomato", "rubber_chicken", "slime", "snowball", "stink_cloud", "torotot",
        "water_balloon", "cannonball", "smoke_bomb", "wave_splash",
        "flash_flood", "mega_missile", "drone_drop", "bird_drop", "tomato_volley", "egg_dozen", "paper_airplane",
        "spitball", "foghorn", "whoopee_cushion", "duck_shower", "fish_slap", "ink_pot", "lightning_zap", "anvil_drop",
        "piano_drop", "ufo_beam", "tiny_tornado", "bee_swarm", "slime_bucket", "gum_splat", "jelly_wobble", "popcorn_pop",
    ]},
        # Content wave 3, paired with the closest existing throw.
        "tsinelas": "taunt_fish_slap", "jeepney_joyride": "taunt_honk", "halo_halo": "taunt_cream_pie",
        "tabo_splash": "taunt_water_balloon", "hailstorm": "taunt_candy_corn", "pocket_volcano": "taunt_cannonball",
        "meteor_shower": "taunt_mega_missile", "whack_a_mole": "taunt_jelly_wobble", "crab_scuttle": "taunt_spitball",
        "spaghetti": "taunt_mud_ball", "alarm_clock": "taunt_piano_drop", "kaiju_stomp": "taunt_fruitcake",
        "message_bottle": "taunt_wave_splash", "disco_ball": "taunt_glitter_bomb", "spray_tag": "taunt_paint_bomb",
        "windup_robot": "taunt_ufo_beam", "tumbleweed": "taunt_tiny_tornado", "cuckoo_bomb": "taunt_rubber_chicken",
        "tp_prank": "taunt_paper_airplane", "rubber_stamp": "taunt_ink_pot", "zombie_wave": "taunt_slime",
        "pot_of_gold": "taunt_red_envelope", "pixel_bomb": "taunt_cannonball", "mushroom_ring": "taunt_smoke_bomb",
        "paratrooper": "taunt_paper_airplane", "chocolate_box": "taunt_love_letter", "sandcastle": "taunt_snowball",
        "snowman": "taunt_snowball", "haunted_pumpkin": "taunt_fruitcake", "firecracker_string": "taunt_popcorn_pop",
    },
    "entrance": {
        "entrance_drop": "entrance_drop", "entrance_rise": "entrance_rise", "entrance_party": "entrance_party",
        "entrance_march": "entrance_march", "entrance_spin": "entrance_spin", "entrance_parachute": "entrance_parachute",
        "entrance_dig": "entrance_dig", "entrance_stamp": "entrance_stamp", "entrance_beam": "entrance_beam",
        "entrance_warp": "entrance_warp", "entrance_comet": "entrance_comet", "entrance_snow": "entrance_snow",
        "entrance_bats": "entrance_bats", "entrance_hearts": "entrance_hearts", "entrance_lanterns": "entrance_lanterns",
    },
    "finale": {
        "finale_jump": "finale_cheer", "finale_confetti": "finale_confetti", "finale_balloons": "finale_balloons",
        "finale_fireworks": "finale_fireworks", "finale_conga": "finale_conga", "finale_wave": "finale_wave",
        "finale_parade": "finale_parade", "finale_fizz": "finale_fizz", "finale_trophy": "finale_trophy",
        "finale_rainbow": "finale_rainbow", "finale_supernova": "finale_supernova", "finale_dragon_dance": "finale_dragon",
        "finale_gift_pop": "finale_gifts", "finale_ghost_parade": "finale_ghosts", "finale_love_rain": "finale_hearts",
        "finale_midnight": "finale_midnight", "finale_banderitas": "finale_fiesta",
    },
    "move": {s: s for s in [
        "move_slide", "move_bounce", "move_tiptoe", "move_march", "move_stomp", "move_spin", "move_flip", "move_glide",
        "move_skate", "move_jelly", "move_zigzag", "move_swirl", "move_teleport", "move_rocket", "move_ninja", "move_zip",
        "move_hover", "move_comet", "move_sleigh", "move_broom", "move_heart", "move_firecracker", "move_lantern",
    ]},
    "trail": {
        "none": "",
        "trail_autumn_leaves": "trail_leaves", "trail_bat_swarm": "trail_flutter", "trail_bubbles": "trail_bubbles",
        "trail_candy_cane": "trail_chime", "trail_cogs": "trail_cogs", "trail_data_stream": "trail_electric",
        "trail_dust_kick": "trail_dust", "trail_fiesta_confetti": "trail_crackle", "trail_fire": "trail_fire",
        "trail_firefly": "trail_firefly", "trail_frost_runes": "trail_chime", "trail_gold_coins": "trail_coins",
        "trail_gold_stars": "trail_stars", "trail_golden_sand": "trail_dust", "trail_hearts": "trail_hearts",
        "trail_hibiscus": "trail_leaves", "trail_koi": "trail_water", "trail_laurel": "trail_leaves",
        "trail_light_sticks": "trail_chime", "trail_lightning": "trail_electric", "trail_maple": "trail_leaves",
        "trail_neon_streak": "trail_sparkle", "trail_ooze": "trail_ooze", "trail_petals": "trail_leaves",
        "trail_pixels": "trail_pixels", "trail_rainbow": "trail_sparkle", "trail_ribbon_stars": "trail_stars",
        "trail_rose_petals": "trail_leaves", "trail_royal_sparkle": "trail_sparkle", "trail_rubble": "trail_dust",
        "trail_sea_foam": "trail_water", "trail_smoke": "trail_smoke", "trail_smoke_bomb": "trail_smoke",
        "trail_sparkle": "trail_sparkle", "trail_sparklers": "trail_crackle", "trail_speed_lines": "trail_speed",
        "trail_spray_paint": "trail_spray", "trail_stardust": "trail_stars", "trail_thruster": "trail_thruster",
        "trail_warp": "trail_warp",
    },
    "ambience": {
        "none": "",
        "ambience_army_march": "amb_march", "ambience_aurora": "amb_aurora", "ambience_autumn_leaves": "amb_breeze",
        "ambience_balloons": "amb_balloons", "ambience_banderitas": "amb_party", "ambience_bats": "amb_bats",
        "ambience_birds": "amb_birds", "ambience_blizzard": "amb_blizzard", "ambience_bubbles": "amb_bubbles",
        "ambience_butterflies": "amb_butterflies", "ambience_cherry_blossoms": "amb_breeze", "ambience_clouds": "amb_clouds",
        "ambience_confetti": "amb_party", "ambience_fireflies": "amb_night", "ambience_fireworks": "amb_fireworks",
        "ambience_fog": "amb_fog", "ambience_ghosts": "amb_ghosts", "ambience_harvest_breeze": "amb_breeze",
        "ambience_haunted_night": "amb_haunted", "ambience_heart_balloons": "amb_hearts",
        "ambience_kalayaan_fireworks": "amb_fireworks", "ambience_meteors": "amb_meteors",
        "ambience_midnight_fireworks": "amb_fireworks", "ambience_paper_planes": "amb_planes",
        "ambience_parade": "amb_parade", "ambience_rain": "amb_rain", "ambience_red_lanterns": "amb_lanterns",
        "ambience_sandstorm": "amb_sand", "ambience_santa_sleigh": "amb_sleigh", "ambience_seaside_gulls": "amb_sea",
        "ambience_snowfall": "amb_snow", "ambience_thunderstorm": "amb_storm", "ambience_ufo": "amb_ufo",
        "ambience_villagers": "amb_villagers",
        "ambience_broadside": "amb_cannons", "ambience_choppers": "amb_choppers",
        "ambience_dragon_flyover": "amb_dragon", "ambience_heavenly_rays": "amb_heavenly",
        "ambience_laser_horizon": "amb_lasers", "ambience_maple_wind": "amb_gusts", "ambience_neon_drones": "amb_drones",
        "ambience_pixel_weather": "amb_pixel", "ambience_raven_watch": "amb_ravens", "ambience_searchlights": "amb_hangar",
        "ambience_smoke_bombs": "amb_smoke", "ambience_sound_effects": "amb_comic", "ambience_stage_lights": "amb_concert",
        "ambience_starfighters": "amb_dogfight", "ambience_steam_works": "amb_steam", "ambience_street_beats": "amb_beats",
        "ambience_toxic_mist": "amb_toxic", "ambience_tumbleweeds": "amb_desert", "ambience_twinkle_dust": "amb_hearts",
        "ambience_wave_spray": "amb_sea",
        # Content wave 3.
        "ambience_jeepney_traffic": "amb_city", "ambience_santelmo": "amb_night", "ambience_sky_koi": "amb_bubbles",
        "ambience_jellyfish": "amb_bubbles", "ambience_constellations": "amb_space", "ambience_planets": "amb_space",
        "ambience_dandelions": "amb_breeze", "ambience_sky_lanterns": "amb_lanterns", "ambience_rainbow_bridge": "amb_heavenly",
        "ambience_candy_rain": "amb_hearts", "ambience_airship": "amb_steam", "ambience_holo_billboards": "amb_city",
        "ambience_penguin_parade": "amb_snow", "ambience_ant_trail": "amb_breeze", "ambience_witch_flyby": "amb_haunted",
        "ambience_parol_lights": "amb_sleigh", "ambience_dragon_dance": "amb_parade", "ambience_love_doves": "amb_birds",
        "ambience_saranggola": "amb_breeze", "ambience_higantes": "amb_parade", "ambience_turkey_stroll": "amb_breeze",
    },
}

# Ordered [keyword, sound] rules, checked against "<slug> <item name>" in lower case.
KEYWORDS = {
    "kill": [
        ["fire", "kill_fire_explosion"], ["flame", "kill_fire_explosion"], ["ice", "kill_ice_shatter"],
        ["frost", "kill_ice_shatter"], ["pixel", "kill_pixel_burst"], ["8-bit", "kill_pixel_burst"],
        ["laser", "kill_orbital_laser"], ["lightning", "kill_lightning_strike"], ["thunder", "kill_lightning_strike"],
        ["ghost", "kill_ghost"], ["boo", "kill_ghost"], ["wave", "kill_wave_crash"], ["water", "kill_kraken"],
        ["cannon", "kill_pirate_cannon"], ["sword", "kill_katana_draw"], ["blade", "kill_plasma_blade"],
        ["star", "kill_star_shower"], ["confetti", "kill_confetti"], ["petal", "kill_sakura_burst"],
        ["toxic", "kill_toxic_splat"], ["goo", "kill_toxic_splat"], ["boom", "kill_ka_boom"], ["punch", "kill_boxing_glove"],
        ["stomp", "kill_giant_stomp"], ["magic", "kill_wand_twinkle"], ["wand", "kill_wand_twinkle"],
    ],
    "taunt": [
        ["pie", "taunt_cream_pie"], ["egg", "taunt_egg"], ["ball", "taunt_beach_ball"], ["snow", "taunt_snowball"],
        ["water", "taunt_water_balloon"], ["horn", "taunt_torotot"], ["confetti", "taunt_confetti_cannon"],
        ["glitter", "taunt_glitter_bomb"], ["kiss", "taunt_kiss"], ["heart", "taunt_kiss"], ["coin", "taunt_red_envelope"],
        ["envelope", "taunt_red_envelope"], ["slime", "taunt_slime"], ["mud", "taunt_mud_ball"], ["paint", "taunt_paint_bomb"],
        ["pot", "taunt_palayok"], ["chicken", "taunt_rubber_chicken"], ["candy", "taunt_candy_corn"],
    ],
    "trail": [
        ["fire", "trail_fire"], ["flame", "trail_fire"], ["spark", "trail_sparkle"], ["star", "trail_stars"],
        ["leaf", "trail_leaves"], ["leaves", "trail_leaves"], ["petal", "trail_leaves"], ["flower", "trail_leaves"],
        ["bubble", "trail_bubbles"], ["water", "trail_water"], ["wave", "trail_water"], ["foam", "trail_water"],
        ["coin", "trail_coins"], ["gold", "trail_coins"], ["smoke", "trail_smoke"], ["pixel", "trail_pixels"],
        ["lightning", "trail_electric"], ["neon", "trail_electric"], ["data", "trail_electric"], ["laser", "trail_electric"],
        ["warp", "trail_warp"], ["thruster", "trail_thruster"], ["jet", "trail_thruster"], ["dust", "trail_dust"],
        ["sand", "trail_dust"], ["heart", "trail_hearts"], ["ooze", "trail_ooze"], ["paint", "trail_spray"],
        ["confetti", "trail_crackle"], ["cog", "trail_cogs"], ["gear", "trail_cogs"], ["bat", "trail_flutter"],
    ],
    "ambience": [
        ["thunder", "amb_storm"], ["storm", "amb_storm"], ["rain", "amb_rain"], ["blizzard", "amb_blizzard"],
        ["snow", "amb_snow"], ["winter", "amb_snow"], ["sand", "amb_sand"], ["desert", "amb_sand"],
        ["sea", "amb_sea"], ["ocean", "amb_sea"], ["wave", "amb_sea"], ["ship", "amb_sea"], ["koi", "amb_sea"],
        ["pirate", "amb_sea"], ["firework", "amb_fireworks"], ["lantern", "amb_lanterns"], ["sleigh", "amb_sleigh"],
        ["bell", "amb_sleigh"], ["ghost", "amb_ghosts"], ["haunt", "amb_haunted"], ["zombie", "amb_haunted"],
        ["spooky", "amb_haunted"], ["grave", "amb_haunted"], ["bat", "amb_bats"], ["firefl", "amb_night"],
        ["night", "amb_night"], ["bird", "amb_birds"], ["forest", "amb_birds"], ["jungle", "amb_birds"],
        ["bamboo", "amb_birds"], ["butterfl", "amb_butterflies"], ["bubble", "amb_bubbles"], ["aurora", "amb_aurora"],
        ["space", "amb_space"], ["star", "amb_space"], ["meteor", "amb_meteors"], ["ufo", "amb_ufo"],
        ["neon", "amb_city"], ["cyber", "amb_city"], ["city", "amb_city"], ["fire", "amb_fire"], ["lava", "amb_fire"],
        ["steam", "amb_fire"], ["fog", "amb_fog"], ["mist", "amb_fog"], ["parade", "amb_parade"],
        ["march", "amb_march"], ["army", "amb_march"], ["party", "amb_party"], ["fiesta", "amb_party"],
        ["concert", "amb_party"], ["confetti", "amb_party"], ["heart", "amb_hearts"], ["balloon", "amb_balloons"],
        ["plane", "amb_planes"], ["cloud", "amb_clouds"], ["villag", "amb_villagers"], ["leaves", "amb_breeze"],
        ["petal", "amb_breeze"], ["blossom", "amb_breeze"],
    ],
    "aura": [
        ["fire", "aura_fire"], ["flame", "aura_fire"], ["lava", "aura_fire"], ["inferno", "aura_fire"], ["ember", "aura_fire"],
        ["lightning", "aura_electric"], ["electric", "aura_electric"], ["storm", "aura_electric"], ["neon", "aura_electric"],
        ["plasma", "aura_electric"], ["cyber", "aura_electric"], ["ice", "aura_ice"], ["frost", "aura_ice"], ["snow", "aura_ice"],
        ["crystal", "aura_ice"], ["shadow", "aura_dark"], ["dark", "aura_dark"], ["void", "aura_dark"], ["ghost", "aura_dark"],
        ["spooky", "aura_dark"], ["witch", "aura_dark"], ["holy", "aura_holy"], ["angel", "aura_holy"], ["divine", "aura_holy"],
        ["royal", "aura_holy"], ["gold", "aura_holy"], ["sun", "aura_holy"], ["toxic", "aura_toxic"], ["poison", "aura_toxic"],
        ["slime", "aura_toxic"], ["heart", "aura_love"], ["love", "aura_love"], ["rose", "aura_love"], ["leaf", "aura_nature"],
        ["nature", "aura_nature"], ["flower", "aura_nature"], ["petal", "aura_nature"], ["water", "aura_water"],
        ["bubble", "aura_water"], ["wave", "aura_water"], ["ocean", "aura_water"],
    ],
    "topper": [
        ["jack", "topper_spooky"], ["pumpkin", "topper_spooky"], ["treasure", "coins"], ["chest", "coins"],
        ["piggy", "coins"], ["wand", "equip_sweet"], ["boombox", "equip_digital"], ["arcade", "equip_digital"],
        ["lava_lamp", "trail_bubbles"], ["planet", "equip_space"], ["flag", "topper_flag"], ["banner", "topper_flag"], ["pennant", "topper_flag"], ["standard", "topper_flag"],
        ["duck", "topper_squeak"], ["toy", "topper_squeak"], ["plush", "topper_squeak"], ["teddy", "topper_squeak"],
        ["cactus", "topper_rustle"], ["succulent", "topper_rustle"], ["bonsai", "topper_rustle"], ["sunflower", "topper_rustle"],
        ["tree", "topper_rustle"], ["flower", "topper_rustle"], ["bouquet", "topper_rustle"], ["plant", "topper_rustle"],
        ["robot", "topper_clink"], ["mecha", "topper_clink"], ["trophy", "topper_clink"], ["rocket", "topper_clink"],
        ["statue", "topper_clink"], ["airship", "topper_clink"], ["fan", "topper_clink"], ["mug", "topper_clink"],
        ["lantern", "topper_chime"], ["parol", "topper_chime"], ["globe", "topper_chime"], ["crystal", "topper_chime"],
        ["light", "topper_chime"], ["bell", "topper_chime"], ["tomb", "topper_spooky"], ["grave", "topper_spooky"],
        ["cauldron", "topper_spooky"], ["ghost", "topper_spooky"], ["skull", "topper_spooky"], ["pumpkin", "topper_spooky"],
        ["jack", "topper_spooky"], ["parrot", "topper_animal"], ["turkey", "topper_animal"], ["bunny", "topper_animal"],
        ["cat", "topper_animal"], ["dino", "topper_animal"], ["koi", "topper_animal"],
    ],
}
# Arenas, boards, territories, chips, shapes and icon packs share the equip keywords.
_EQUIP_KEYWORDS = [
    ["lava", "equip_fire"], ["fire", "equip_fire"], ["volcano", "equip_fire"], ["inferno", "equip_fire"], ["ember", "equip_fire"],
    ["ice", "equip_ice"], ["snow", "equip_ice"], ["frost", "equip_ice"], ["winter", "equip_ice"], ["crystal", "equip_ice"],
    ["neon", "equip_digital"], ["cyber", "equip_digital"], ["synth", "equip_digital"], ["arcade", "equip_digital"],
    ["pixel", "equip_digital"], ["hologram", "equip_digital"], ["circuit", "equip_digital"], ["robot", "equip_digital"],
    ["ocean", "equip_water"], ["sea", "equip_water"], ["wave", "equip_water"], ["pirate", "equip_water"], ["beach", "equip_water"],
    ["koi", "equip_water"], ["water", "equip_water"], ["space", "equip_space"], ["star", "equip_space"], ["galaxy", "equip_space"],
    ["cosmic", "equip_space"], ["moon", "equip_space"], ["planet", "equip_space"], ["spooky", "equip_spooky"],
    ["haunt", "equip_spooky"], ["grave", "equip_spooky"], ["ghost", "equip_spooky"], ["pumpkin", "equip_spooky"],
    ["zombie", "equip_spooky"], ["candy", "equip_sweet"], ["sweet", "equip_sweet"], ["heart", "equip_sweet"],
    ["love", "equip_sweet"], ["sakura", "equip_sweet"], ["pastel", "equip_sweet"], ["jungle", "equip_nature"],
    ["forest", "equip_nature"], ["garden", "equip_nature"], ["bamboo", "equip_nature"], ["meadow", "equip_nature"],
    ["royal", "equip_royal"], ["gold", "equip_royal"], ["castle", "equip_royal"], ["olymp", "equip_royal"],
    ["army", "equip_military"], ["camo", "equip_military"], ["military", "equip_military"], ["tank", "equip_military"],
]
for _cat in ("arena", "board", "territory", "chip", "shape", "icons", "glow"):
    KEYWORDS.setdefault(_cat, list(_EQUIP_KEYWORDS))
KEYWORDS["glow"] = KEYWORDS["aura"] + KEYWORDS["glow"]

DEFAULTS = {
    "kill": "kill_generic", "taunt": "taunt_generic", "clip": "clash_hit", "trail": "trail_whoosh", "ambience": "amb_breeze",
    "move": "piece_move", "finale": "finale_cheer", "entrance": "entrance_drop",
    "aura": "aura_shimmer", "glow": "aura_shimmer", "topper": "topper_pop", "arena": "equip_arena",
    "board": "equip_board", "territory": "equip_territory", "chip": "equip_chip", "shape": "equip_shape",
    "icons": "equip_icons", "ui_theme": "equip_icons", "decor": "topper_pop",
}

# Labels for the Sound test screen.
GROUPS = [
    ("Music", list(MUSIC.keys())),
    ("Interface", [n for n in SFX if n.startswith("ui_")] + ["coins", "daily_reward", "rank_up", "achievement"]),
    ("Gameplay", ["piece_pickup", "piece_place", "piece_move", "setup_shuffle", "ready", "match_start", "your_turn",
                  "clash_hit", "clash_tie", "flag_capture", "timer_tick", "timer_urgent", "timeout", "card_draw",
                  "card_flip", "card_slam", "card_reveal", "powerup_good", "powerup_bad", "chat_message", "shoutout",
                  "victory", "defeat"]),
    ("Voices", list(dict.fromkeys(n for names in VOICE_PACKS["general"]["lines"].values() for n in names))),
    ("Sound packs", [n for pack in list(SOUND_PACKS.values())[1:] for names in pack["events"].values() for n in names]),
    ("Voice packs", [n for pack in list(VOICE_PACKS.values())[1:] for names in pack["lines"].values() for n in names]),
]
