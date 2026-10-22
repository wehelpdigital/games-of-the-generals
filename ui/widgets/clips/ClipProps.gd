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
		# Content wave 3.
		"tsinelas":
			return ("<path d='M8 50 Q8 33 30 31 L70 29 Q95 29 95 50 Q95 71 70 71 L30 69 Q8 67 8 50 Z' fill='#2f6bd8' %s/>" % W
				+ "<path d='M15 50 Q15 39 31 38 L70 36 Q88 37 88 50 Q88 63 70 64 L31 62 Q15 61 15 50 Z' fill='#ffffff'/>"
				+ "<path d='M78 50 L50 35 M78 50 L50 65' fill='none' stroke='#1d1736' stroke-width='12' stroke-linecap='round'/>"
				+ "<path d='M78 50 L50 35 M78 50 L50 65' fill='none' stroke='#e8344e' stroke-width='6' stroke-linecap='round'/>"
				+ "<circle cx='78' cy='50' r='5' fill='#e8344e' %s/>" % W)
		"jeepney":
			return ("<rect x='28' y='12' width='30' height='9' rx='3' fill='#ffd23f' %s/>" % W
				+ "<rect x='8' y='20' width='68' height='9' rx='3' fill='#e8344e' %s/>" % W
				+ "<path d='M8 30 L72 30 L80 46 L92 49 Q97 52 97 58 L97 70 L8 70 Z' fill='#dde1e8' %s/>" % W
				+ "<rect x='13' y='35' width='12' height='12' rx='2' fill='#9cf6ff' %s/>" % W
				+ "<rect x='29' y='35' width='12' height='12' rx='2' fill='#9cf6ff' %s/>" % W
				+ "<rect x='45' y='35' width='12' height='12' rx='2' fill='#9cf6ff' %s/>" % W
				+ "<path d='M62 35 L70 35 L76 47 L62 47 Z' fill='#9cf6ff' %s/>" % W
				+ "<rect x='9' y='52' width='87' height='5' fill='#e8344e'/><rect x='9' y='57' width='87' height='4' fill='#ffd23f'/>"
				+ "<rect x='9' y='61' width='87' height='3' fill='#2f6bd8'/>"
				+ "<path d='M84 47 L86 39 L91 41 L89 47 Z' fill='#e8b850' %s/>" % W
				+ "<circle cx='93' cy='55' r='3.5' fill='#fff1b0' %s/>" % W
				+ "<rect x='88' y='64' width='10' height='7' rx='2' fill='#9aa3b5' %s/>" % W
				+ "<circle cx='25' cy='72' r='10' fill='#1d1736'/><circle cx='25' cy='72' r='4' fill='#dde1e8'/>"
				+ "<circle cx='76' cy='72' r='10' fill='#1d1736'/><circle cx='76' cy='72' r='4' fill='#dde1e8'/>")
		"bamboo":
			return ("<rect x='2' y='42' width='96' height='16' rx='8' fill='#8fbf4a' %s/>" % W
				+ "<path d='M26 43 V57 M50 43 V57 M74 43 V57' stroke='#5f8a2a' stroke-width='4'/>"
				+ "<path d='M9 46.5 H91' stroke='#ffffff' stroke-opacity='0.4' stroke-width='3' stroke-linecap='round'/>")
		"bowling_ball":
			return ("<circle cx='50' cy='50' r='40' fill='#3a2fb8' %s/>" % W
				+ "<circle cx='38' cy='34' r='6' fill='#1d1736'/><circle cx='55' cy='30' r='6' fill='#1d1736'/><circle cx='47' cy='48' r='6' fill='#1d1736'/>"
				+ "<path d='M22 60 Q28 76 46 82' fill='none' stroke='#6f5cff' stroke-width='6' stroke-linecap='round'/>")
		"bowling_pin":
			return ("<path d='M50 6 Q60 6 60 18 Q60 28 56 34 Q72 50 70 72 Q68 94 50 94 Q32 94 30 72 Q28 50 44 34 Q40 28 40 18 Q40 6 50 6 Z' fill='#f6f4ee' %s/>" % W
				+ "<path d='M42 26 H58 M41 32 H59' stroke='#e8344e' stroke-width='4'/>"
				+ "<path d='M38 56 Q36 70 40 82' fill='none' stroke='#ffffff' stroke-width='5' stroke-linecap='round'/>")
		"trap_jaw":
			return _trap_jaw()
		"volcano":
			return ("<path d='M2 96 L32 34 Q50 26 68 34 L98 96 Z' fill='#8a5a3a' %s/>" % W
				+ "<path d='M32 34 Q50 26 68 34 Q60 44 50 41 Q40 44 32 34 Z' fill='#ff7a1a' %s/>" % W
				+ "<path d='M43 39 Q41 52 37 60 Q47 58 48 41 Z M58 39 Q62 52 67 62 Q56 56 54 41 Z' fill='#ffb020'/>"
				+ "<path d='M14 84 Q28 78 40 84 M60 76 Q72 72 84 78' fill='none' stroke='#6a4430' stroke-width='4' stroke-linecap='round'/>")
		"laser_drone":
			return ("<rect x='4' y='26' width='22' height='5' rx='2' fill='#8a8f9e' %s/>" % W
				+ "<rect x='74' y='26' width='22' height='5' rx='2' fill='#8a8f9e' %s/>" % W
				+ "<path d='M15 31 V40 M85 31 V40' stroke='#1d1736' stroke-width='4'/>"
				+ "<ellipse cx='50' cy='46' rx='40' ry='12' fill='#2a2d40' %s/>" % W
				+ "<ellipse cx='50' cy='40' rx='18' ry='13' fill='#4a4f5e' %s/>" % W
				+ "<path d='M14 47 H86' stroke='#2ef6ff' stroke-width='4'/>"
				+ "<circle cx='50' cy='60' r='8' fill='#ff2bd6' %s/>" % W)
		"tesla_coil":
			return ("<rect x='28' y='82' width='44' height='12' rx='3' fill='#4a3a2a' %s/>" % W
				+ "<rect x='40' y='40' width='20' height='44' rx='4' fill='#c8743a' %s/>" % W
				+ "<path d='M40 50 H60 M40 58 H60 M40 66 H60 M40 74 H60' stroke='#e8b850' stroke-width='4'/>"
				+ "<rect x='47' y='28' width='6' height='14' fill='#e8b850' %s/>" % W
				+ "<ellipse cx='50' cy='22' rx='27' ry='10' fill='#dde4ee' %s/>" % W
				+ "<ellipse cx='50' cy='21' rx='11' ry='4' fill='#9cf6ff'/>")
		"plunger":
			return ("<rect x='46' y='20' width='8' height='32' fill='#8a8f9e' %s/>" % W
				+ "<rect x='22' y='12' width='56' height='11' rx='5' fill='#2a2d40' %s/>" % W
				+ "<rect x='18' y='50' width='64' height='42' rx='5' fill='#a8743a' %s/>" % W
				+ "<rect x='19' y='62' width='62' height='10' fill='#e8344e'/>"
				+ "<path d='M26 84 H44' stroke='#ffffff' stroke-opacity='0.4' stroke-width='4' stroke-linecap='round'/>")
		"dynamite":
			return ("<path d='M50 26 Q54 12 66 8' fill='none' stroke='#1d1736' stroke-width='8' stroke-linecap='round'/>"
				+ "<path d='M50 26 Q54 12 66 8' fill='none' stroke='#f2ece2' stroke-width='4' stroke-linecap='round'/>"
				+ "<rect x='21' y='30' width='18' height='62' rx='7' fill='#d62f3a' %s/>" % W
				+ "<rect x='61' y='30' width='18' height='62' rx='7' fill='#d62f3a' %s/>" % W
				+ "<rect x='41' y='26' width='18' height='66' rx='7' fill='#e8404a' %s/>" % W
				+ "<rect x='17' y='56' width='66' height='10' rx='2' fill='#1d1736'/>")
		"bronze_shield":
			return ("<circle cx='50' cy='50' r='42' fill='#c8943a' %s/>" % W
				+ "<circle cx='50' cy='50' r='34' fill='none' stroke='#e8b850' stroke-width='6'/>"
				+ "<circle cx='50' cy='50' r='21' fill='#eef4ff' %s/>" % W
				+ "<path d='M39 43 L48 35' stroke='#ffffff' stroke-width='5' stroke-linecap='round'/>")
		"serpent_head":
			return ("<path d='M24 26 L13 5 L34 22 Z M40 24 L38 3 L51 24 Z' fill='#ffcf3f' %s/>" % W
				+ "<path d='M70 34 Q84 18 97 22' fill='none' stroke='#1d1736' stroke-width='8' stroke-linecap='round'/>"
				+ "<path d='M70 34 Q84 18 97 22' fill='none' stroke='#ffcf3f' stroke-width='4' stroke-linecap='round'/>"
				+ "<path d='M5 52 Q9 25 40 23 L70 29 Q95 33 97 45 L74 50 L95 58 Q80 73 50 73 Q15 75 5 52 Z' fill='#3d6bb8' %s/>" % W
				+ "<path d='M22 62 Q48 70 74 62' fill='none' stroke='#8fd0ff' stroke-width='5' stroke-linecap='round'/>"
				+ "<path d='M80 47 L84 41 L88 47 Z M82 53 L86 59 L90 53 Z' fill='#ffffff'/>"
				+ "<circle cx='46' cy='38' r='8' fill='#ffd23f' %s/>" % W
				+ "<circle cx='48' cy='38' r='3.5' fill='#1d1736'/>")
		"rainbow":
			return _rainbow()
		"speaker":
			return ("<rect x='17' y='5' width='66' height='90' rx='8' fill='#2a2d40' %s/>" % W
				+ "<circle cx='50' cy='63' r='23' fill='#4a4f5e' %s/>" % W
				+ "<circle cx='50' cy='63' r='18' fill='none' stroke='#ff4fa8' stroke-width='4'/>"
				+ "<circle cx='50' cy='63' r='8' fill='#8a8f9e' %s/>" % W
				+ "<circle cx='50' cy='25' r='12' fill='#4a4f5e' %s/>" % W
				+ "<circle cx='50' cy='25' r='7' fill='none' stroke='#3ad6ff' stroke-width='3'/>")
		"coin_pile":
			return _coin_pile()
		"cotton_cloud":
			return _cotton_cloud()
		"paper_fan":
			return _paper_fan()
		"whirlpool":
			return ("<ellipse cx='50' cy='50' rx='47' ry='24' fill='#2a63d8' %s/>" % W
				+ "<g transform='translate(50 50) scale(1 0.5) translate(-50 -50)'>"
				+ "<path d='M50 50 m0 -4 a4 4 0 1 1 -4 4 a10 10 0 1 1 10 -10 a16 16 0 1 1 -16 16 a22 22 0 1 1 22 -22 a28 28 0 1 1 -28 28 a34 34 0 1 1 34 -34 a40 40 0 1 1 -40 40' fill='none' stroke='#8fd0ff' stroke-width='5'/></g>"
				+ "<ellipse cx='50' cy='50' rx='9' ry='4.5' fill='#12306a'/>")
		"magnifier":
			return ("<path d='M62 62 L92 92' stroke='#1d1736' stroke-width='17' stroke-linecap='round'/>"
				+ "<path d='M62 62 L92 92' stroke='#8a3a1e' stroke-width='10' stroke-linecap='round'/>"
				+ "<circle cx='40' cy='40' r='32' fill='#1d1736'/><circle cx='40' cy='40' r='28' fill='#e8b850'/>"
				+ "<circle cx='40' cy='40' r='22' fill='#bfefff' %s/>" % W
				+ "<path d='M25 34 Q28 24 38 22' fill='none' stroke='#ffffff' stroke-width='5' stroke-linecap='round'/>")
		"coffin":
			return ("<path d='M36 3 L64 3 L81 30 L69 97 L31 97 L19 30 Z' fill='#5a3a4a' %s/>" % W
				+ "<path d='M40 11 L60 11 L72 32 L62 89 L38 89 L28 32 Z' fill='#120c1e'/>")
		"coffin_lid":
			return ("<path d='M36 3 L64 3 L81 30 L69 97 L31 97 L19 30 Z' fill='#7a5a72' %s/>" % W
				+ "<path d='M40 11 L60 11 L72 32 L62 89 L38 89 L28 32 Z' fill='#a888a8'/>"
				+ "<rect x='41' y='38' width='18' height='11' rx='2' fill='#e8b850' %s/>" % W)
		"jack_box":
			return ("<rect x='12' y='38' width='72' height='58' rx='6' fill='#e8344e' %s/>" % W
				+ "<rect x='8' y='32' width='80' height='12' rx='4' fill='#ffd23f' %s/>" % W
				+ "<path d='M48 52 L52 62 L63 63 L55 70 L57 81 L48 75 L39 81 L41 70 L33 63 L44 62 Z' fill='#3d8bff' %s/>" % W
				+ "<path d='M84 70 H94 V56' fill='none' stroke='#1d1736' stroke-width='8' stroke-linecap='round'/>"
				+ "<path d='M84 70 H94 V56' fill='none' stroke='#8a8f9e' stroke-width='4' stroke-linecap='round'/>"
				+ "<circle cx='94' cy='53' r='5' fill='#ffd23f' %s/>" % W)
		"jack":
			return ("<path d='M50 99 L34 92 L66 85 L34 78 L66 71 L50 64' fill='none' stroke='#1d1736' stroke-width='9' stroke-linejoin='round'/>"
				+ "<path d='M50 99 L34 92 L66 85 L34 78 L66 71 L50 64' fill='none' stroke='#c9d2de' stroke-width='4' stroke-linejoin='round'/>"
				+ "<ellipse cx='50' cy='58' rx='24' ry='8' fill='#ff9ec7' %s/>" % W
				+ "<circle cx='50' cy='38' r='19' fill='#ffe0c0' %s/>" % W
				+ "<path d='M35 23 L50 2 L65 23 Z' fill='#3d8bff' %s/>" % W
				+ "<circle cx='50' cy='4' r='4.5' fill='#ffd23f' %s/>" % W
				+ "<circle cx='43' cy='34' r='2.8' fill='#1d1736'/><circle cx='57' cy='34' r='2.8' fill='#1d1736'/>"
				+ "<path d='M41 47 Q50 54 59 47' fill='none' stroke='#1d1736' stroke-width='3' stroke-linecap='round'/>"
				+ "<circle cx='50' cy='42' r='5.5' fill='#e8344e' %s/>" % W)
		"witch_hat":
			return ("<ellipse cx='50' cy='80' rx='46' ry='11' fill='#3a2a5a' %s/>" % W
				+ "<path d='M28 80 L46 28 Q54 8 78 10 Q62 22 64 40 L72 80 Z' fill='#3a2a5a' %s/>" % W
				+ "<path d='M31 70 L69 70' stroke='#ff7a12' stroke-width='9'/>"
				+ "<rect x='44' y='64' width='12' height='12' rx='2' fill='none' stroke='#ffcf3f' stroke-width='4'/>")
		"spell_orb":
			return ("<circle cx='50' cy='50' r='26' fill='#7dff5a' %s/>" % W
				+ "<path d='M50 50 m0 -4 a4 4 0 1 1 -4 4 a10 10 0 1 1 10 -10 a16 16 0 1 1 -16 16' fill='none' stroke='#2f8f2a' stroke-width='4'/>"
				+ "<path d='M84 16 L87 24 L95 27 L87 30 L84 38 L81 30 L73 27 L81 24 Z' fill='#b05cff' %s/>" % W
				+ "<path d='M16 70 L18 75 L23 77 L18 79 L16 84 L14 79 L9 77 L14 75 Z' fill='#b05cff'/>")
		"frog":
			return ("<ellipse cx='22' cy='90' rx='13' ry='6' fill='#4caf3a' %s/>" % W
				+ "<ellipse cx='78' cy='90' rx='13' ry='6' fill='#4caf3a' %s/>" % W
				+ "<ellipse cx='50' cy='64' rx='38' ry='28' fill='#5fc84a' %s/>" % W
				+ "<ellipse cx='50' cy='73' rx='22' ry='15' fill='#c8f08a'/>"
				+ "<circle cx='31' cy='34' r='14' fill='#5fc84a' %s/>" % W
				+ "<circle cx='69' cy='34' r='14' fill='#5fc84a' %s/>" % W
				+ "<circle cx='31' cy='34' r='9' fill='#ffffff'/><circle cx='69' cy='34' r='9' fill='#ffffff'/>"
				+ "<circle cx='33' cy='35' r='4.5' fill='#1d1736'/><circle cx='67' cy='35' r='4.5' fill='#1d1736'/>"
				+ "<path d='M30 56 Q50 70 70 56' fill='none' stroke='#1d1736' stroke-width='4' stroke-linecap='round'/>"
				+ "<circle cx='24' cy='58' r='5' fill='#ff9ec7'/><circle cx='76' cy='58' r='5' fill='#ff9ec7'/>")
		"coal":
			return ("<path d='M12 72 L25 42 L50 32 L77 39 L90 66 L71 88 L30 90 Z' fill='#2a2830' %s/>" % W
				+ "<path d='M25 42 L44 58 L50 32 M44 58 L30 90 M44 58 L71 88 M44 58 L90 66' fill='none' stroke='#4a4858' stroke-width='3'/>"
				+ "<path d='M50 28 Q38 12 24 18 Q34 22 32 30 Q42 26 50 28 Z' fill='#2f8f4e' %s/>" % W
				+ "<path d='M50 28 Q62 12 76 18 Q66 22 68 30 Q58 26 50 28 Z' fill='#2f8f4e' %s/>" % W
				+ "<circle cx='44' cy='26' r='5' fill='#e8344e' %s/><circle cx='55' cy='25' r='5' fill='#e8344e' %s/>" % [W, W]
				+ "<circle cx='50' cy='18' r='5' fill='#e8344e' %s/>" % W)
		"party_horn":
			return ("<rect x='16' y='40' width='70' height='20' rx='6' fill='#ff3d7f' %s/>" % W
				+ "<path d='M30 41 V59 M44 41 V59 M58 41 V59 M72 41 V59' stroke='#ffffff' stroke-width='6'/>"
				+ "<rect x='2' y='42' width='17' height='16' rx='4' fill='#ffcf3f' %s/>" % W
				+ "<circle cx='88' cy='40' r='10' fill='none' stroke='#1d1736' stroke-width='11'/>"
				+ "<circle cx='88' cy='40' r='10' fill='none' stroke='#3d8bff' stroke-width='5'/>")
		"heart_left":
			return ("<path d='M50 30 C44 14 22 12 14 28 C6 46 20 64 50 88 L52 76 L46 66 L54 54 L44 44 Z' fill='#ff2f5f' %s/>" % W
				+ "<path d='M22 32 Q26 24 34 24' fill='none' stroke='#ffffff' stroke-width='5' stroke-linecap='round'/>")
		"heart_right":
			return "<path d='M50 30 C56 14 78 12 86 28 C94 46 80 64 50 88 L52 76 L46 66 L54 54 L44 44 Z' fill='#ff2f5f' %s/>" % W
		"water_blaster":
			return ("<path d='M20 50 L14 82 L30 82 L36 50 Z' fill='#ff8a1f' %s/>" % W
				+ "<path d='M8 40 Q8 30 22 30 L74 30 Q84 30 84 40 L84 52 L8 52 Z' fill='#27c98f' %s/>" % W
				+ "<rect x='82' y='36' width='15' height='9' rx='3' fill='#ffd23f' %s/>" % W
				+ "<circle cx='42' cy='22' r='14' fill='#ff8a1f' %s/>" % W
				+ "<ellipse cx='42' cy='23' rx='6' ry='8' fill='#6fd0ff'/>"
				+ "<path d='M42 52 Q47 63 40 66' fill='none' stroke='#1d1736' stroke-width='5' stroke-linecap='round'/>")
		"turkey":
			return _turkey()
	return ""


# --- Props drawn with a loop ----------------------------------------------------------------------

static func _n(x: float) -> String:
	return str(snappedf(x, 0.1))


## One snapping-plant jaw, a bowl opening upward: green outside, pink inside, white bristles along
## the rim (the top jaw is the same picture flipped).
static func _trap_jaw() -> String:
	var s := "<path d='M50 92 L50 100' stroke='#1d1736' stroke-width='12' stroke-linecap='round'/><path d='M50 92 L50 100' stroke='#3f9a3a' stroke-width='6'/>"
	for k in 9:
		var t := 0.06 + k * 0.11
		var x := 4.0 * pow(1.0 - t, 2.0) + 100.0 * t * (1.0 - t) + 96.0 * t * t
		var y := 30.0 + 44.0 * t * (1.0 - t)
		s += "<path d='M%s %s L%s %s L%s %s Z' fill='#ffffff' stroke='#1d1736' stroke-width='2.5' stroke-linejoin='round'/>" % [_n(x - 4.0), _n(y + 2.0), _n(x), _n(y - 13.0), _n(x + 4.0), _n(y + 2.0)]
	s += "<path d='M4 30 Q8 92 50 92 Q92 92 96 30 Q50 52 4 30 Z' fill='#4caf50' %s/>" % W
	s += "<path d='M14 37 Q50 55 86 37 Q82 70 50 74 Q18 70 14 37 Z' fill='#ff6f9f'/>"
	return s + "<path d='M20 74 Q34 86 50 86' fill='none' stroke='#8ad06a' stroke-width='5' stroke-linecap='round'/>"


## A rainbow arching over the lower edge (its feet at y 90), with a cloud at each foot.
static func _rainbow() -> String:
	var colors := ["#ff4d6d", "#ff9f1c", "#ffd23f", "#4dd16a", "#3d8bff", "#9b5cff"]
	var s := "<path d='M3 90 A47 47 0 0 1 97 90' fill='none' stroke='#1d1736' stroke-width='4'/>"
	for i in colors.size():
		var r := 44.5 - i * 5.0
		s += "<path d='M%s 90 A%s %s 0 0 1 %s 90' fill='none' stroke='%s' stroke-width='5.4'/>" % [_n(50.0 - r), _n(r), _n(r), _n(50.0 + r), colors[i]]
	s += "<path d='M23 90 A27 27 0 0 1 77 90' fill='none' stroke='#1d1736' stroke-width='3'/>"
	for x in [9.0, 91.0]:
		for b: Array in [[-7.0, 0.0, 7.0], [0.0, -4.0, 8.0], [7.0, 0.0, 7.0]]:
			s += "<circle cx='%s' cy='%s' r='%s' fill='#1d1736'/>" % [_n(x + b[0]), _n(90.0 + b[1]), _n(b[2] + 2.5)]
		for b: Array in [[-7.0, 0.0, 7.0], [0.0, -4.0, 8.0], [7.0, 0.0, 7.0]]:
			s += "<circle cx='%s' cy='%s' r='%s' fill='#ffffff'/>" % [_n(x + b[0]), _n(90.0 + b[1]), _n(b[2])]
	return s


## A mound of gold with coins and a gem on top.
static func _coin_pile() -> String:
	var s := "<path d='M3 96 Q12 44 50 34 Q88 44 97 96 Z' fill='#c88a1a' %s/>" % W
	var spots := [[30, 82], [52, 86], [74, 80], [20, 66], [42, 68], [64, 64], [82, 62], [34, 50], [58, 48], [46, 38]]
	for p: Array in spots:
		s += "<ellipse cx='%d' cy='%d' rx='9' ry='5' fill='#ffd23f' stroke='#1d1736' stroke-width='3'/>" % [p[0], p[1]]
		s += "<ellipse cx='%d' cy='%d' rx='4' ry='2' fill='#fff1a0'/>" % [p[0] - 1, p[1] - 1]
	s += "<path d='M50 34 L58 25 L66 34 L58 44 Z' fill='#e8344e' %s/>" % W
	return s + "<path d='M80 30 L82 36 L88 38 L82 40 L80 46 L78 40 L72 38 L78 36 Z' fill='#ffffff'/>"


## Pink and blue puffs of cotton candy.
static func _cotton_cloud() -> String:
	var puffs := [[22, 64, 17, "#ffb3d9"], [42, 48, 21, "#a8dcff"], [62, 46, 19, "#ffb3d9"], [80, 62, 15, "#a8dcff"], [50, 70, 21, "#fff0f8"], [32, 76, 13, "#a8dcff"], [70, 76, 13, "#ffb3d9"]]
	var s := ""
	for p: Array in puffs:
		s += "<circle cx='%d' cy='%d' r='%d' fill='#1d1736'/>" % [p[0], p[1], int(p[2]) + 3]
	for p: Array in puffs:
		s += "<circle cx='%d' cy='%d' r='%d' fill='%s'/>" % [p[0], p[1], p[2], p[3]]
	return s + "<path d='M34 40 Q40 34 48 36' fill='none' stroke='#ffffff' stroke-width='4' stroke-linecap='round'/>"


## An open folding fan (hinge at the lower left), pink paper with darker edge and wooden ribs.
static func _paper_fan() -> String:
	var hinge := Vector2(22, 86)
	var outer := ""
	var inner := ""
	var ribs := ""
	for k in 13:
		var a := deg_to_rad(lerpf(8.0, 100.0, k / 12.0))
		var p := hinge + Vector2(cos(a), -sin(a)) * 72.0
		outer += ("M%s %s" if k == 0 else " L%s %s") % [_n(p.x), _n(p.y)]
		if k % 2 == 0:
			ribs += "M%s %s L%s %s " % [_n(hinge.x), _n(hinge.y), _n(p.x), _n(p.y)]
	for k in range(12, -1, -1):
		var a := deg_to_rad(lerpf(8.0, 100.0, k / 12.0))
		var p := hinge + Vector2(cos(a), -sin(a)) * 56.0
		inner += " L%s %s" % [_n(p.x), _n(p.y)]
	var s := "<path d='M%s %s %s Z' fill='#ffd6e6' %s/>" % [_n(hinge.x), _n(hinge.y), outer.replace("M", "L"), W]
	s += "<path d='%s%s Z' fill='#ff6f9f'/>" % [outer, inner]
	s += "<path d='%s' stroke='#c8743a' stroke-width='2.5' fill='none'/>" % ribs
	s += "<path d='M%s %s %s Z' fill='none' %s/>" % [_n(hinge.x), _n(hinge.y), outer.replace("M", "L"), W]
	return s + "<circle cx='%s' cy='%s' r='5' fill='#8a5a2a' %s/>" % [_n(hinge.x), _n(hinge.y), W]


## A turkey facing right, its tail fanned out behind.
static func _turkey() -> String:
	var colors := ["#c8341c", "#ff8a1f", "#ffcf3f", "#8a5a2a", "#ffcf3f", "#ff8a1f", "#c8341c"]
	var s := ""
	for k in colors.size():
		var a := lerpf(-170.0, -20.0, k / 6.0)
		var c := Vector2(34, 62) + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * 24.0
		s += "<ellipse cx='%s' cy='%s' rx='8' ry='19' fill='%s' stroke='#1d1736' stroke-width='4' transform='rotate(%s %s %s)'/>" % [_n(c.x), _n(c.y), colors[k], _n(a + 90.0), _n(c.x), _n(c.y)]
	s += "<path d='M44 84 V97 M56 84 V97' stroke='#ffb020' stroke-width='5' stroke-linecap='round'/>"
	s += "<ellipse cx='48' cy='66' rx='26' ry='21' fill='#8a5a2a' %s/>" % W
	s += "<path d='M36 62 Q48 54 62 64 Q50 74 36 62 Z' fill='#6a4420'/>"
	s += "<path d='M64 54 Q70 32 79 27' fill='none' stroke='#1d1736' stroke-width='14' stroke-linecap='round'/>"
	s += "<path d='M64 54 Q70 32 79 27' fill='none' stroke='#a87048' stroke-width='8' stroke-linecap='round'/>"
	s += "<circle cx='81' cy='24' r='9' fill='#e8d0c0' %s/>" % W
	s += "<path d='M88 21 L98 25 L88 29 Z' fill='#ffcf3f' %s/>" % W
	s += "<path d='M86 30 Q91 41 84 43 Q80 36 86 30 Z' fill='#e8344e' %s/>" % W
	return s + "<circle cx='83' cy='21' r='2.5' fill='#1d1736'/>"
