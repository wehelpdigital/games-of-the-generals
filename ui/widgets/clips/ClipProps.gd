class_name ClipProps
extends RefCounted
## The props the Battle Clips use: original toon drawings (ink outlines, candy colours) written as
## SVG and rasterised on first use at the size a clip needs. Every prop faces right (toward the
## loser when the winner stands on the left); clips mirror them for the other side.
##
##     var tex := ClipProps.texture("bazooka", 220)

const INK := "#1d1736"
const W := "stroke=\"#1d1736\" stroke-width=\"5\" stroke-linejoin=\"round\" stroke-linecap=\"round\""

static var _cache: Dictionary = {}  # "name@px" -> Texture2D


static func texture(prop: String, px: int) -> Texture2D:
	px = clampi(px, 16, 640)
	var key := "%s@%d" % [prop, px]
	if _cache.has(key):
		return _cache[key]
	var body: String = _svg(prop)
	var image := Image.new()
	var svg := "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 100 100\" width=\"100\" height=\"100\">%s</svg>" % body
	var tex: Texture2D = null
	if image.load_svg_from_string(svg, px / 100.0) == OK:
		image.generate_mipmaps()
		tex = ImageTexture.create_from_image(image)
	_cache[key] = tex
	return tex


static func has(prop: String) -> bool:
	return _svg(prop) != ""


static func _svg(prop: String) -> String:
	match prop:
		"bazooka":
			return ("<rect x='8' y='36' width='70' height='22' rx='6' fill='#5d8a3a' %s/>" % W
				+ "<rect x='74' y='32' width='18' height='30' rx='4' fill='#3f6326' %s/>" % W
				+ "<rect x='30' y='56' width='10' height='18' rx='3' fill='#8a5a2b' %s/>" % W
				+ "<rect x='44' y='24' width='16' height='12' rx='3' fill='#2d3a4a' %s/>" % W
				+ "<rect x='14' y='40' width='50' height='5' rx='2' fill='#ffffff' opacity='0.35'/>")
		"rocket":
			return ("<path d='M10 50 L28 38 L72 38 Q92 42 96 50 Q92 58 72 62 L28 62 Z' fill='#e9e4f0' %s/>" % W
				+ "<path d='M72 38 Q92 42 96 50 Q92 58 72 62 Z' fill='#ff4f8b' %s/>" % W
				+ "<path d='M28 38 L14 24 L22 40 Z M28 62 L14 76 L22 60 Z' fill='#ff4f8b' %s/>" % W
				+ "<circle cx='52' cy='50' r='6' fill='#3d8bff' %s/>" % W)
		"cannon":
			return ("<rect x='22' y='34' width='66' height='26' rx='10' fill='#3a3f52' %s/>" % W
				+ "<rect x='84' y='30' width='10' height='34' rx='4' fill='#2a2e3d' %s/>" % W
				+ "<circle cx='36' cy='66' r='18' fill='#8a5a2b' %s/>" % W
				+ "<circle cx='36' cy='66' r='5' fill='#d9a35c' %s/>" % W
				+ "<rect x='28' y='38' width='50' height='5' rx='2' fill='#ffffff' opacity='0.3'/>")
		"cannonball":
			return ("<circle cx='50' cy='50' r='34' fill='#2a2e3d' %s/>" % W
				+ "<circle cx='38' cy='38' r='9' fill='#ffffff' opacity='0.45'/>")
		"jet":
			return ("<path d='M8 50 Q30 40 70 42 L94 50 L70 58 Q30 60 8 50 Z' fill='#b9c2d6' %s/>" % W
				+ "<path d='M40 44 L24 18 L36 18 L58 44 Z M40 56 L24 82 L36 82 L58 56 Z' fill='#8a94ad' %s/>" % W
				+ "<path d='M12 48 L6 34 L16 34 L22 46 Z' fill='#8a94ad' %s/>" % W
				+ "<path d='M64 44 Q74 44 80 48 L64 48 Z' fill='#3d8bff' %s/>" % W)
		"bomb":
			return ("<circle cx='50' cy='58' r='30' fill='#2a2e3d' %s/>" % W
				+ "<rect x='42' y='22' width='16' height='10' rx='3' fill='#6e678c' %s/>" % W
				+ "<path d='M50 22 Q56 10 66 12' fill='none' %s/>" % W
				+ "<circle cx='68' cy='11' r='5' fill='#ffcf3f' stroke='#ff7a12' stroke-width='3'/>"
				+ "<circle cx='40' cy='48' r='7' fill='#ffffff' opacity='0.4'/>")
		"satellite":
			return ("<rect x='38' y='36' width='24' height='28' rx='4' fill='#e9e4f0' %s/>" % W
				+ "<rect x='4' y='40' width='30' height='20' fill='#3d8bff' %s/>" % W
				+ "<rect x='66' y='40' width='30' height='20' fill='#3d8bff' %s/>" % W
				+ "<path d='M14 40 V60 M24 40 V60 M76 40 V60 M86 40 V60' %s/>" % W
				+ "<path d='M50 64 L50 78' %s/><circle cx='50' cy='82' r='6' fill='#ff4f8b' %s/>" % [W, W])
		"grenade":
			return ("<ellipse cx='50' cy='58' rx='26' ry='30' fill='#5d8a3a' %s/>" % W
				+ "<path d='M30 50 H70 M28 64 H72 M50 30 V88' stroke='#3f6326' stroke-width='4'/>"
				+ "<rect x='42' y='18' width='18' height='14' rx='3' fill='#6e678c' %s/>" % W
				+ "<circle cx='68' cy='22' r='8' fill='none' %s/>" % W)
		"wizard_hat":
			return ("<path d='M50 6 L74 74 L26 74 Z' fill='#8b5cf6' %s/>" % W
				+ "<ellipse cx='50' cy='76' rx='40' ry='10' fill='#6d3fd0' %s/>" % W
				+ "<path d='M42 46 L45 52 L52 53 L47 57 L48 64 L42 60 L36 64 L37 57 L32 53 L39 52 Z' fill='#ffcf3f'/>"
				+ "<circle cx='58' cy='30' r='3' fill='#ffcf3f'/>")
		"wand":
			return ("<path d='M12 88 L62 38' stroke='#1d1736' stroke-width='12' stroke-linecap='round'/>"
				+ "<path d='M12 88 L62 38' stroke='#8a5a2b' stroke-width='6' stroke-linecap='round'/>"
				+ "<path d='M72 8 L77 22 L92 23 L80 32 L84 47 L72 38 L60 47 L64 32 L52 23 L67 22 Z' fill='#ffcf3f' %s/>" % W)
		"fireball":
			return ("<path d='M8 50 Q26 30 40 34 Q30 22 52 22 Q48 30 60 28 Q86 30 92 50 Q86 72 60 74 Q46 76 40 66 Q26 70 8 50 Z' fill='#ff7a12' %s/>" % W
				+ "<circle cx='66' cy='50' r='16' fill='#ffcf3f'/><circle cx='70' cy='48' r='7' fill='#fff8ec'/>")
		"ice_block":
			return ("<rect x='6' y='6' width='88' height='88' rx='12' fill='#9fe3ff' fill-opacity='0.55' %s/>" % W
				+ "<path d='M18 20 L40 16 M16 34 L28 30 M70 80 L86 76' stroke='#ffffff' stroke-width='5' stroke-linecap='round'/>"
				+ "<path d='M50 6 L44 34 L58 48 L50 94 M6 60 L30 54 L44 34' fill='none' stroke='#ffffff' stroke-opacity='0.7' stroke-width='3'/>")
		"snowflake":
			return ("<g %s fill='none'><path d='M50 8 V92 M14 29 L86 71 M14 71 L86 29'/>" % W
				+ "<path d='M50 20 L42 12 M50 20 L58 12 M50 80 L42 88 M50 80 L58 88'/></g>"
				+ "<path d='M50 8 V92 M14 29 L86 71 M14 71 L86 29' stroke='#9fe3ff' stroke-width='3'/>")
		"raygun":
			return ("<path d='M14 46 Q14 30 34 30 L70 30 Q82 30 82 42 L82 50 Q82 58 70 58 L34 58 Q14 58 14 46 Z' fill='#27c98f' %s/>" % W
				+ "<rect x='80' y='38' width='14' height='12' rx='3' fill='#ff4f8b' %s/>" % W
				+ "<path d='M30 58 L24 84 L40 84 L44 58 Z' fill='#6e678c' %s/>" % W
				+ "<circle cx='44' cy='44' r='6' fill='#ffcf3f' %s/><circle cx='60' cy='44' r='6' fill='#ffcf3f' %s/>" % [W, W])
		"hypno":
			return ("<circle cx='50' cy='50' r='44' fill='#fff8ec' %s/>" % W
				+ "<path d='M50 50 m0 -4 a4 4 0 1 1 -4 4 a10 10 0 1 1 10 -10 a16 16 0 1 1 -16 16 a22 22 0 1 1 22 -22 a28 28 0 1 1 -28 28 a34 34 0 1 1 34 -34' fill='none' stroke='#8b5cf6' stroke-width='6'/>")
		"vortex":
			return ("<circle cx='50' cy='50' r='46' fill='#1d1736'/>"
				+ "<path d='M50 50 m0 -4 a4 4 0 1 1 -4 4 a10 10 0 1 1 10 -10 a16 16 0 1 1 -16 16 a22 22 0 1 1 22 -22 a28 28 0 1 1 -28 28 a34 34 0 1 1 34 -34 a40 40 0 1 1 -40 40' fill='none' stroke='#8b5cf6' stroke-width='5'/>"
				+ "<circle cx='50' cy='50' r='8' fill='#000000'/>")
		"katana":
			return ("<path d='M6 70 Q50 40 92 14 Q90 22 84 26 Q48 52 14 76 Z' fill='#e9eef7' %s/>" % W
				+ "<rect x='4' y='70' width='20' height='8' rx='3' transform='rotate(-34 14 74)' fill='#ffcf3f' %s/>" % W
				+ "<path d='M-6 90 L10 78' stroke='#1d1736' stroke-width='12' stroke-linecap='round'/>"
				+ "<path d='M-6 90 L10 78' stroke='#e63946' stroke-width='6' stroke-linecap='round'/>")
		"shuriken":
			return ("<path d='M50 6 L58 42 L94 50 L58 58 L50 94 L42 58 L6 50 L42 42 Z' fill='#b9c2d6' %s/>" % W
				+ "<circle cx='50' cy='50' r='8' fill='#1d1736'/>")
		"headband":
			return ("<path d='M6 44 Q50 34 94 44 L94 58 Q50 48 6 58 Z' fill='#e63946' %s/>" % W
				+ "<path d='M8 52 Q-2 68 4 86 M12 54 Q8 74 16 90' fill='none' stroke='#e63946' stroke-width='8' stroke-linecap='round'/>")
		"glove":
			return ("<path d='M10 38 Q10 22 30 22 L62 22 Q90 22 90 50 Q90 78 62 78 L30 78 Q10 78 10 62 Z' fill='#e63946' %s/>" % W
				+ "<path d='M60 30 Q72 34 72 48' fill='none' stroke='#ffffff' stroke-opacity='0.5' stroke-width='5' stroke-linecap='round'/>"
				+ "<rect x='0' y='36' width='14' height='28' rx='3' fill='#fff8ec' %s/>" % W)
		"dragon_head":
			return ("<path d='M6 34 Q20 14 46 18 L64 26 Q90 30 96 44 L70 50 L94 60 Q80 76 52 74 L30 70 Q10 66 6 34 Z' fill='#27c98f' %s/>" % W
				+ "<path d='M24 18 L18 4 L34 16 Z M40 16 L40 2 L52 18 Z' fill='#1fae6d' %s/>" % W
				+ "<circle cx='44' cy='34' r='6' fill='#ffcf3f' %s/>" % W
				+ "<path d='M70 50 L78 46 M74 56 L84 58' stroke='#ffffff' stroke-width='4' stroke-linecap='round'/>")
		"shark_jaws":
			return ("<path d='M4 70 Q50 -6 96 70 Q50 40 4 70 Z' fill='#6c8ba8' %s/>" % W
				+ "<path d='M14 64 L20 52 L26 60 L32 46 L38 56 L44 42 L50 54 L56 42 L62 56 L68 46 L74 60 L80 52 L86 64' fill='#ffffff' %s/>" % W
				+ "<circle cx='30' cy='36' r='5' fill='#1d1736'/>")
		"dino_foot":
			return ("<path d='M16 8 L84 8 L84 62 Q84 84 62 86 L38 86 Q16 84 16 62 Z' fill='#27c98f' %s/>" % W
				+ "<path d='M22 84 L16 96 L32 88 Z M44 88 L44 99 L56 88 Z M70 86 L82 96 L78 82 Z' fill='#fff8ec' %s/>" % W
				+ "<path d='M30 40 Q36 34 42 40 M56 54 Q62 48 68 54' fill='none' stroke='#1fae6d' stroke-width='5' stroke-linecap='round'/>")
		"anvil":
			return ("<path d='M8 26 L92 26 L92 38 Q70 40 66 52 L66 66 L80 66 L80 84 L20 84 L20 66 L34 66 L34 52 Q30 40 8 38 Z' fill='#4a4f64' %s/>" % W
				+ "<rect x='14' y='30' width='60' height='4' fill='#ffffff' opacity='0.3'/>"
				+ "<rect x='38' y='70' width='24' height='8' rx='2' fill='#fff8ec' opacity='0.8'/>")
		"banana":
			return ("<path d='M20 70 Q30 30 72 24 Q60 40 56 50 Q70 46 84 58 Q62 60 52 64 Q58 76 50 90 Q38 70 20 70 Z' fill='#ffcf3f' %s/>" % W
				+ "<path d='M66 24 L74 18' %s/>" % W)
		"pie":
			return ("<ellipse cx='50' cy='62' rx='44' ry='18' fill='#e0a060' %s/>" % W
				+ "<path d='M10 58 Q14 30 50 28 Q86 30 90 58 Q70 50 50 52 Q30 50 10 58 Z' fill='#fff8ec' %s/>" % W
				+ "<circle cx='50' cy='26' r='7' fill='#e63946' %s/>" % W)
		"rubber_chicken":
			return ("<path d='M30 50 Q30 28 52 28 Q74 28 74 50 Q74 70 52 74 L22 80 Q30 66 30 50 Z' fill='#ffcf3f' %s/>" % W
				+ "<path d='M74 44 L94 48 L74 54 Z' fill='#ff7a12' %s/>" % W
				+ "<path d='M50 28 Q46 14 54 12 Q56 20 60 16 Q62 24 58 30' fill='#e63946' %s/>" % W
				+ "<circle cx='60' cy='40' r='4' fill='#1d1736'/>")
		"mallet":
			return ("<rect x='44' y='40' width='12' height='56' rx='4' fill='#d9a35c' %s/>" % W
				+ "<rect x='10' y='8' width='80' height='38' rx='10' fill='#c46a2f' %s/>" % W
				+ "<path d='M20 16 H80' stroke='#ffffff' stroke-opacity='0.35' stroke-width='5' stroke-linecap='round'/>")
		"ufo":
			return ("<ellipse cx='50' cy='38' rx='20' ry='18' fill='#9fe3ff' fill-opacity='0.85' %s/>" % W
				+ "<ellipse cx='50' cy='54' rx='46' ry='16' fill='#b9c2d6' %s/>" % W
				+ "<circle cx='26' cy='56' r='4' fill='#ffcf3f'/><circle cx='50' cy='60' r='4' fill='#ff4f8b'/><circle cx='74' cy='56' r='4' fill='#27c98f'/>")
		"mech_fist":
			return ("<path d='M10 32 L54 26 Q90 26 92 50 Q90 74 54 74 L10 68 Z' fill='#8a94ad' %s/>" % W
				+ "<path d='M60 30 V70 M72 32 V68 M84 38 V62' stroke='#1d1736' stroke-width='4'/>"
				+ "<circle cx='24' cy='40' r='3' fill='#1d1736'/><circle cx='24' cy='60' r='3' fill='#1d1736'/>"
				+ "<rect x='0' y='36' width='12' height='28' fill='#ff7a12' %s/>" % W)
		"pumpkin":
			return ("<ellipse cx='50' cy='56' rx='42' ry='34' fill='#ff7a12' %s/>" % W
				+ "<path d='M30 30 Q24 56 30 86 M70 30 Q76 56 70 86 M50 22 V90' fill='none' stroke='#d85f00' stroke-width='4'/>"
				+ "<path d='M46 22 Q48 8 58 6' fill='none' stroke='#2f8f4e' stroke-width='8' stroke-linecap='round'/>"
				+ "<path d='M30 48 L40 40 L42 52 Z M70 48 L60 40 L58 52 Z M32 66 Q50 80 68 66 L62 72 L56 66 L50 74 L44 66 L38 72 Z' fill='#1d1736'/>")
		"gift_box":
			return ("<rect x='14' y='40' width='72' height='52' rx='6' fill='#e63946' %s/>" % W
				+ "<rect x='8' y='28' width='84' height='18' rx='5' fill='#ff4f8b' %s/>" % W
				+ "<rect x='44' y='28' width='12' height='64' fill='#ffcf3f'/>"
				+ "<path d='M50 28 Q30 4 22 18 Q20 28 50 28 Q80 28 78 18 Q70 4 50 28' fill='#ffcf3f' %s/>" % W)
		"firework":
			return ("<rect x='40' y='30' width='20' height='50' rx='4' fill='#3d8bff' %s/>" % W
				+ "<path d='M40 30 L50 10 L60 30 Z' fill='#ff4f8b' %s/>" % W
				+ "<path d='M50 80 L50 98' stroke='#8a5a2b' stroke-width='5'/>"
				+ "<path d='M40 46 H60 M40 62 H60' stroke='#ffcf3f' stroke-width='5'/>")
		"cupid_arrow":
			return ("<path d='M4 50 L80 50' stroke='#1d1736' stroke-width='10' stroke-linecap='round'/>"
				+ "<path d='M4 50 L80 50' stroke='#d9a35c' stroke-width='5' stroke-linecap='round'/>"
				+ "<path d='M80 38 Q92 30 96 42 Q100 50 86 62 L80 66 Q66 56 66 46 Q66 32 80 38 Z' fill='#ff4f8b' %s/>" % W
				+ "<path d='M4 50 L16 38 L22 44 Z M4 50 L16 62 L22 56 Z' fill='#fff8ec' %s/>" % W)
		"lion_head":
			return ("<path d='M8 52 Q8 14 50 12 Q92 14 92 52 Q92 86 50 88 Q8 86 8 52 Z' fill='#e63946' %s/>" % W
				+ "<path d='M14 30 Q30 4 50 10 Q70 4 86 30' fill='none' stroke='#ffcf3f' stroke-width='8' stroke-linecap='round'/>"
				+ "<circle cx='34' cy='42' r='10' fill='#fff8ec' %s/><circle cx='66' cy='42' r='10' fill='#fff8ec' %s/>" % [W, W]
				+ "<circle cx='36' cy='42' r='4' fill='#1d1736'/><circle cx='64' cy='42' r='4' fill='#1d1736'/>"
				+ "<path d='M24 66 Q50 82 76 66 Q50 74 24 66 Z' fill='#ffcf3f' %s/>" % W
				+ "<circle cx='50' cy='22' r='6' fill='#ffcf3f' %s/>" % W)
		"hay_bale":
			return ("<circle cx='50' cy='50' r='40' fill='#e8c15a' %s/>" % W
				+ "<path d='M50 50 m0 -6 a6 6 0 1 1 -6 6 a14 14 0 1 1 14 -14 a22 22 0 1 1 -22 22 a30 30 0 1 1 30 -30' fill='none' stroke='#c79a2e' stroke-width='4'/>")
		"beach_ball":
			return ("<circle cx='50' cy='50' r='40' fill='#fff8ec' %s/>" % W
				+ "<path d='M50 10 Q22 50 50 90 Q38 50 50 10 Z' fill='#e63946'/>"
				+ "<path d='M50 10 Q78 50 50 90 Q62 50 50 10 Z' fill='#3d8bff'/>"
				+ "<path d='M12 40 Q50 30 88 40 Q50 46 12 40 Z' fill='#ffcf3f'/>"
				+ "<circle cx='50' cy='50' r='40' fill='none' %s/>" % W)
		"palayok":
			return ("<path d='M26 30 L74 30 Q96 46 90 70 Q82 92 50 92 Q18 92 10 70 Q4 46 26 30 Z' fill='#c46a2f' %s/>" % W
				+ "<rect x='22' y='22' width='56' height='12' rx='5' fill='#a85a26' %s/>" % W
				+ "<path d='M16 58 Q50 70 84 58' fill='none' stroke='#ffcf3f' stroke-width='5'/>"
				+ "<circle cx='34' cy='74' r='4' fill='#ff4f8b'/><circle cx='50' cy='78' r='4' fill='#27c98f'/><circle cx='66' cy='74' r='4' fill='#3d8bff'/>")
		"wave":
			return ("<path d='M2 92 Q8 40 46 24 Q82 12 96 36 Q78 30 70 44 Q86 44 90 58 Q70 50 60 64 Q52 82 62 92 Z' fill='#2a63d8' %s/>" % W
				+ "<path d='M60 64 Q66 52 80 52 M70 44 Q76 36 88 38 M46 24 Q64 22 78 26' fill='none' stroke='#fff8ec' stroke-width='5' stroke-linecap='round'/>"
				+ "<circle cx='88' cy='32' r='4' fill='#fff8ec'/><circle cx='94' cy='54' r='3' fill='#fff8ec'/><circle cx='74' cy='40' r='3' fill='#fff8ec'/>")
		"lasso":
			return ("<ellipse cx='60' cy='40' rx='34' ry='22' fill='none' stroke='#1d1736' stroke-width='11'/>"
				+ "<ellipse cx='60' cy='40' rx='34' ry='22' fill='none' stroke='#d9a35c' stroke-width='6'/>"
				+ "<path d='M30 52 Q14 72 4 96' fill='none' stroke='#1d1736' stroke-width='11' stroke-linecap='round'/>"
				+ "<path d='M30 52 Q14 72 4 96' fill='none' stroke='#d9a35c' stroke-width='6' stroke-linecap='round'/>")
		"war_hammer":
			return ("<rect x='44' y='36' width='12' height='60' rx='4' fill='#8a5a2b' %s/>" % W
				+ "<path d='M8 12 L92 12 L92 46 L8 46 Z' fill='#9aa4bd' %s/>" % W
				+ "<path d='M24 22 L32 36 M40 22 L36 36 M60 22 L68 36 M76 22 L70 36' stroke='#3d8bff' stroke-width='4' stroke-linecap='round'/>")
		"cloud":
			return ("<path d='M18 66 Q4 66 6 52 Q8 40 22 42 Q24 22 44 24 Q56 12 70 24 Q90 22 92 42 Q100 56 86 66 Z' fill='#6e678c' %s/>" % W
				+ "<path d='M24 50 Q30 44 38 48' fill='none' stroke='#fff8ec' stroke-opacity='0.5' stroke-width='4' stroke-linecap='round'/>")
		"tnt":
			return ("<rect x='22' y='20' width='56' height='70' rx='6' fill='#e63946' %s/>" % W
				+ "<rect x='22' y='44' width='56' height='20' fill='#fff8ec' %s/>" % W
				+ "<path d='M30 54 H70' stroke='#1d1736' stroke-width='5' stroke-dasharray='6 5'/>"
				+ "<path d='M50 20 Q56 8 66 10' fill='none' %s/>" % W)
	return ""
